import Foundation
import InstrumentProfiles
import Observation
import Persistence
import PracticeDomain
import PracticeEngine
import SignalAnalysis

enum DiagnosticHornSelection: String, CaseIterable, Identifiable {
  case bFlat
  case f
  case double

  var id: Self { self }
}

@MainActor
@Observable
final class DiagnosticLongToneModel {
  var notePresentation: NotePresentation = .hybrid
  var hornSelection: DiagnosticHornSelection = .bFlat
  var doubleHornSide: HornSide = .bFlat

  private(set) var phase: PracticePhase = .setup
  private(set) var detectorState: DetectorState = .idle
  private(set) var frequencyHertz: Double?
  private(set) var centDeviation: Double?
  private(set) var confidence: Double = 0
  private(set) var rms: Float = 0
  private(set) var isClipping = false
  private(set) var stabilityCents: Double?
  private(set) var latencySummary: CaptureAnalysisLatencySummary?
  private(set) var heldSeconds: Double = 0
  private(set) var errorMessage: String?
  private(set) var isListening = false
  private(set) var inputRoute = "No input"
  private(set) var reviewMessages: [String] = []
  private(set) var persistenceMessage: String?
  private(set) var detectedNoteLabel = "—"
  private(set) var traceMessage = "Every listening run is saved locally; no raw audio."
  private(set) var traceFileURL: URL?

  let concertTarget = MusicalPitch(.bFlat, octave: 3)

  private let pipeline = DiagnosticAudioPipeline()
  private let summaryRepository: JSONLongToneSummaryRepository
  private var session = LongToneSession(
    target: MusicalPitch(.bFlat, octave: 3),
    requiredHoldSeconds: 2
  )
  private var consumeTask: Task<Void, Never>?
  private var runToken: UInt64 = 0
  private var resumeWhenActive = false
  private var latencyTracker = CaptureAnalysisLatencyTracker()
  private var attemptStartedAt: Date?
  private var analyzedFrameCount = 0
  private var acceptedFrameCount = 0
  private var clippingFrameCount = 0
  private var measuredConfidenceTotal = 0.0
  private var attemptEvidenceID = UUID()
  private var summaryWriteTask: Task<Void, Never>?
  private var centValues: [Double] = []
  private var latestStabilityCents: Double?
  private var persistedGeneration: UInt64?
  private var displayFilter = DiagnosticDisplayFilter()
  private let traceRepository = DiagnosticTraceRepository(
    directoryURL: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
      .first!.appendingPathComponent("ToneTrainer/Diagnostics", isDirectory: true)
  )
  private var traceRunID: UUID?
  private var traceDisplayID: UUID?
  private var failedTraceRuns: Set<UUID> = []
  private var traceStartedAt: Date?
  private var traceRecords: [DiagnosticTraceRecord] = []
  private var traceLastFlush: Double = 0
  private var traceWriteTask: Task<Void, Never>?

  init(summaryRepository: JSONLongToneSummaryRepository? = nil) {
    self.summaryRepository = summaryRepository ?? Self.liveSummaryRepository()
  }

  var profile: InstrumentProfile {
    switch hornSelection {
    case .bFlat: .bFlatHorn
    case .f: .fHorn
    case .double: .doubleHorn(activeSide: doubleHornSide)
    }
  }

  var displayedTarget: MusicalPitch {
    profile.displayPitch(concertTarget, mode: .notated)
  }

  var hornSelectionLabel: String {
    switch hornSelection {
    case .bFlat: "Bb horn"
    case .f: "F horn"
    case .double: "Double horn · \(doubleHornSide == .bFlat ? "Bb" : "F") side"
    }
  }

  func toggleListening() {
    isListening ? stop() : start()
  }

  func repeatAttempt() {
    finishTrace(reason: "repeat")
    beginTrace()
    session.repeatAttempt()
    phase = session.phase
    attemptStartedAt = Date()
    resetAttemptEvidence()
    reviewMessages = []
    persistenceMessage = nil
  }

  func instrumentConfigurationChanged() {
    stop()
    reviewMessages = []
    persistenceMessage = nil
  }

  func start() {
    guard consumeTask == nil else { return }
    runToken &+= 1
    let token = runToken
    errorMessage = nil
    detectorState = .buffering
    reviewMessages = []
    persistenceMessage = nil
    beginTrace()

    attemptStartedAt = Date()
    resetAttemptEvidence()

    consumeTask = Task {
      do {
        let frames = try await pipeline.start()
        guard token == runToken, !Task.isCancelled else { return }
        let route = await pipeline.inputRouteDescription()
        guard token == runToken, !Task.isCancelled else { return }
        inputRoute = route
        traceRecords.append(DiagnosticTraceRecord(event: "route", route: inputRoute))
        isListening = true
        session.markAudioReady()
        phase = session.phase
        attemptStartedAt = Date()
        resetAttemptEvidence()
        latencyTracker = CaptureAnalysisLatencyTracker()
        latencySummary = nil

        for await diagnostic in frames {
          guard !Task.isCancelled, token == runToken else { break }
          consume(diagnostic)
        }
      } catch {
        guard token == runToken else { return }
        errorMessage = String(describing: error)
        detectorState = .failed
        finishTrace(reason: "failure: \(error)")
        if analyzedFrameCount > 0 {
          persistReview(for: session.activeGeneration ?? runToken, completion: .interrupted)
        }
        isListening = false
        session.stop()
        phase = session.phase
      }
      if token == runToken {
        if analyzedFrameCount > 0 {
          persistReview(for: session.activeGeneration ?? runToken, completion: .interrupted)
        }
        finishTrace(reason: "streamEnded")
        isListening = false
        consumeTask = nil
      }
    }
  }

  func stop() {
    resumeWhenActive = false
    stopCapture()
  }

  func suspendForBackgroundOrInterruption() {
    resumeWhenActive = isListening || consumeTask != nil
    stopCapture(reason: "interrupted", completion: .interrupted)
  }

  func resumeAfterBackgroundOrInterruption() {
    guard resumeWhenActive else { return }
    resumeWhenActive = false
    start()
  }

  func restartAfterRouteChange() {
    guard isListening || consumeTask != nil else {
      Task { inputRoute = await pipeline.inputRouteDescription() }
      return
    }
    resumeWhenActive = true
    stopCapture(reason: "routeChanged", completion: .interrupted)
    Task { @MainActor in
      await Task.yield()
      resumeAfterBackgroundOrInterruption()
    }
  }

  func pollForInputRouteChange() async {
    let currentRoute = await pipeline.inputRouteDescription()
    guard currentRoute != inputRoute else { return }
    inputRoute = currentRoute
    if isListening || consumeTask != nil {
      restartAfterRouteChange()
    }
  }

  private func stopCapture(
    reason: String = "stoppedByLearner", completion: AttemptCompletion = .stoppedByLearner
  ) {
    let hadActiveRun = traceRunID != nil
    finishTrace(reason: reason)
    if hadActiveRun, analyzedFrameCount > 0 {
      persistReview(for: session.activeGeneration ?? runToken, completion: completion)
    }
    runToken &+= 1
    let token = runToken
    consumeTask?.cancel()
    consumeTask = nil
    isListening = false
    detectorState = .idle
    session.stop()
    phase = session.phase
    Task {
      await pipeline.stop()
      guard token == runToken else { return }
      inputRoute = await pipeline.inputRouteDescription()
    }
  }

  private func consume(_ diagnostic: DiagnosticFrame) {
    let frame = diagnostic.analysis
    let previousPhase = session.phase
    if session.phase == .ready {
      session.begin(generation: frame.generation, sampleRate: diagnostic.sampleRate)
    }
    session.consume(frame)
    recordEvidence(from: diagnostic)
    recordTrace(diagnostic)

    phase = session.phase
    if let seconds = diagnostic.captureToAnalysisSeconds {
      latencyTracker.append(seconds: seconds)
    }
    heldSeconds = session.heldSeconds
    let elapsed = Date().timeIntervalSince(traceStartedAt ?? Date())
    if displayFilter.append(frame, elapsedSeconds: elapsed) {
      detectorState = frame.state
      frequencyHertz = displayFilter.frequencyHertz
      centDeviation = frequencyHertz.map { 1_200 * log2($0 / concertTarget.frequency()) }
      detectedNoteLabel =
        frame.concertPitch.map {
          profile.displayPitch($0, mode: .notated).label(language: .international)
            + " (concert " + $0.label(language: .international) + ")"
        } ?? "—"
      confidence = displayFilter.confidence
      rms = displayFilter.rms
      isClipping = frame.isClipping
      stabilityCents = diagnostic.stability?.standardDeviationCents
      latencySummary = latencyTracker.summary()
    }

    if previousPhase == .running, phase == .review {
      persistReview(for: frame.generation)
    }
  }

  private func recordEvidence(from diagnostic: DiagnosticFrame) {
    let frame = diagnostic.analysis
    analyzedFrameCount += 1
    measuredConfidenceTotal += frame.confidence
    clippingFrameCount += frame.isClipping ? 1 : 0
    if frame.state == .acceptedPitch {
      acceptedFrameCount += 1
    }
    if let frequency = frame.frequencyHertz, frequency > 0 {
      centValues.append(1_200 * log2(frequency / concertTarget.frequency()))
    }
    latestStabilityCents = diagnostic.stability?.standardDeviationCents
  }

  private func persistReview(
    for generation: UInt64, completion: AttemptCompletion = .completed
  ) {
    guard persistedGeneration != generation, let startedAt = attemptStartedAt else { return }
    persistedGeneration = generation

    let groupID = comparisonGroupID
    let snapshot = InstrumentContextSnapshot(
      profileID: profileID,
      hornKind: profile.hornKind.rawValue,
      activeSide: profile.activeSide.rawValue,
      notationSystem: profile.notationSystem,
      concertToWrittenSemitones: profile.concertToWrittenSemitones
    )
    let evidence = ReviewEvidence(
      startedAt: startedAt,
      endedAt: Date(),
      analyzedFrameCount: analyzedFrameCount,
      acceptedFrameCount: acceptedFrameCount,
      clippingFrameCount: clippingFrameCount,
      meanConfidence: analyzedFrameCount > 0
        ? measuredConfidenceTotal / Double(analyzedFrameCount) : 0,
      meanCentDeviation: centValues.isEmpty
        ? nil : centValues.reduce(0, +) / Double(centValues.count),
      stabilityCents: latestStabilityCents,
      acceptedEvidenceSeconds: session.heldSeconds
    )

    let evidenceID = attemptEvidenceID
    let previousSave = summaryWriteTask
    summaryWriteTask = Task {
      await previousSave?.value
      do {
        let stored = try await summaryRepository.summaries()
        let comparable =
          stored
          .filter { $0.comparisonGroupID == groupID }
          .sorted { $0.attemptIndex < $1.attemptIndex }
        let summary = makeSummary(
          evidence: evidence,
          snapshot: snapshot,
          groupID: groupID,
          attemptIndex: (comparable.last?.attemptIndex ?? 0) + 1,
          completion: completion
        )
        try await summaryRepository.save(summary)
        guard evidenceID == attemptEvidenceID else { return }
        if completion == .completed,
          let previous = comparable.last(where: { $0.completion == .completed })
        {
          reviewMessages = LongToneAttemptComparison(first: previous, second: summary)
            .observations.map { Self.reviewText(for: $0.messageKey) }
        } else if completion == .completed {
          reviewMessages = ["First comparable attempt saved. Repeat to see a comparison."]
        }
        persistenceMessage = "Saved locally · \(completion.rawValue) · no raw audio retained"
      } catch {
        guard evidenceID == attemptEvidenceID else { return }
        persistenceMessage = "Attempt could not be saved: \(error)"
      }
    }
  }

  private func makeSummary(
    evidence: ReviewEvidence,
    snapshot: InstrumentContextSnapshot,
    groupID: UUID,
    attemptIndex: Int,
    completion: AttemptCompletion
  ) -> LongToneAttemptSummary {
    LongToneAttemptSummary(
      analysisVersion: "yin-v1",
      comparisonGroupID: groupID,
      attemptIndex: attemptIndex,
      targetConcertPitch: concertTarget,
      referenceA4Hertz: 442,
      instrumentContext: snapshot,
      startedAt: evidence.startedAt,
      endedAt: evidence.endedAt,
      completion: completion,
      meanCentDeviation: evidence.meanCentDeviation,
      stabilityStandardDeviationCents: evidence.stabilityCents,
      meanConfidence: evidence.meanConfidence,
      analyzedFrameCount: evidence.analyzedFrameCount,
      acceptedFrameCount: evidence.acceptedFrameCount,
      clippingFrameCount: evidence.clippingFrameCount,
      acceptedEvidenceSeconds: evidence.acceptedEvidenceSeconds,
      holdDurationSeconds: evidence.acceptedEvidenceSeconds
    )
  }

  private var profileID: String {
    "\(profile.hornKind.rawValue)-\(profile.activeSide.rawValue)"
  }

  private var comparisonGroupID: UUID {
    switch (hornSelection, doubleHornSide) {
    case (.bFlat, _): UUID(uuidString: "11111111-1111-4111-8111-111111111111")!
    case (.f, _): UUID(uuidString: "22222222-2222-4222-8222-222222222222")!
    case (.double, .bFlat): UUID(uuidString: "33333333-3333-4333-8333-333333333333")!
    case (.double, .f): UUID(uuidString: "44444444-4444-4444-8444-444444444444")!
    }
  }

  private func resetAttemptEvidence() {
    displayFilter = DiagnosticDisplayFilter()
    attemptEvidenceID = UUID()
    analyzedFrameCount = 0
    acceptedFrameCount = 0
    clippingFrameCount = 0
    measuredConfidenceTotal = 0
    centValues.removeAll(keepingCapacity: true)
    latestStabilityCents = nil
    persistedGeneration = nil
  }

  private func beginTrace() {
    let id = UUID()
    traceRunID = id
    traceDisplayID = id
    traceFileURL = nil
    traceStartedAt = Date()
    traceLastFlush = 0
    traceRecords.removeAll(keepingCapacity: true)
    traceMessage = "Recording every measurement locally · no raw audio"
    let metadata = DiagnosticTraceRecord(
      event: "start", route: inputRoute, instrument: hornSelectionLabel,
      targetMIDINote: concertTarget.midiNote, referenceA4Hertz: 442
    )
    let previous = traceWriteTask
    traceWriteTask = Task {
      await previous?.value
      do {
        let url = try await traceRepository.start(runID: id, metadata: metadata)
        guard traceDisplayID == id else { return }
        traceFileURL = url
      } catch {
        failedTraceRuns.insert(id)
        guard traceDisplayID == id else { return }
        traceMessage = "Diagnostic recording failed: \(error)"
      }
    }
  }

  private func recordTrace(_ diagnostic: DiagnosticFrame) {
    guard traceRunID != nil, let startedAt = traceStartedAt else { return }
    let frame = diagnostic.analysis
    let elapsed = Date().timeIntervalSince(startedAt)
    traceRecords.append(
      DiagnosticTraceRecord(
        event: "frame", elapsedSeconds: elapsed, generation: frame.generation,
        sampleTime: frame.sampleTime, sampleRate: diagnostic.sampleRate,
        state: frame.state.rawValue, frequencyHertz: frame.frequencyHertz,
        detectedMIDINote: frame.concertPitch?.midiNote,
        detectedNoteCents: frame.centDeviation,
        targetCents: frame.frequencyHertz.map { 1_200 * log2($0 / concertTarget.frequency()) },
        confidence: frame.confidence, rms: Double(frame.rms), peak: Double(frame.peak),
        clipping: frame.isClipping, stabilityCents: diagnostic.stability?.standardDeviationCents,
        latencyMilliseconds: diagnostic.captureToAnalysisSeconds.map { $0 * 1_000 },
        heldSeconds: session.heldSeconds, route: inputRoute
      )
    )
    if elapsed - traceLastFlush >= 0.5 {
      flushTrace()
      traceLastFlush = elapsed
    }
  }

  private func flushTrace() {
    guard let id = traceRunID, !traceRecords.isEmpty else { return }
    let records = traceRecords
    traceRecords.removeAll(keepingCapacity: true)
    let previous = traceWriteTask
    traceWriteTask = Task {
      await previous?.value
      do {
        try await traceRepository.append(runID: id, records: records)
      } catch {
        failedTraceRuns.insert(id)
        guard traceDisplayID == id else { return }
        traceMessage = "Diagnostic recording failed: \(error)"
      }
    }
  }

  private func finishTrace(reason: String) {
    guard let id = traceRunID else { return }
    flushTrace()
    traceRunID = nil
    let record = DiagnosticTraceRecord(
      event: "end", elapsedSeconds: traceStartedAt.map { Date().timeIntervalSince($0) },
      heldSeconds: session.heldSeconds, reason: reason
    )
    let previous = traceWriteTask
    traceWriteTask = Task {
      await previous?.value
      do {
        try await traceRepository.finish(runID: id, record: record)
        let partial = failedTraceRuns.remove(id) != nil
        guard traceDisplayID == id else { return }
        traceMessage =
          partial
          ? "Diagnostic run partially saved · recording error · \(reason)"
          : "Diagnostic run saved · \(reason)"
      } catch {
        failedTraceRuns.remove(id)
        guard traceDisplayID == id else { return }
        traceMessage = "Diagnostic recording failed: \(error)"
      }
    }
  }

  private static func liveSummaryRepository() -> JSONLongToneSummaryRepository {
    let base =
      FileManager.default.urls(
        for: .applicationSupportDirectory,
        in: .userDomainMask
      ).first ?? FileManager.default.temporaryDirectory
    return JSONLongToneSummaryRepository(
      fileURL:
        base
        .appendingPathComponent("ToneTrainer", isDirectory: true)
        .appendingPathComponent("long-tone-summaries.json")
    )
  }

  private static func reviewText(for messageKey: String) -> String {
    switch messageKey {
    case "long_tone.compare.more_consistent": "This attempt was more consistent."
    case "long_tone.compare.closer_to_center":
      "The pitch center moved closer to the target."
    case "long_tone.compare.longer_supported_hold": "The supported hold lasted longer."
    case "long_tone.compare.similar_attempt": "The two attempts were similar."
    case "long_tone.compare.more_signal_needed":
      "More clear signal is needed for a reliable comparison."
    default: "These attempts were recorded in different practice contexts."
    }
  }
}

private struct ReviewEvidence: Sendable {
  let startedAt: Date
  let endedAt: Date
  let analyzedFrameCount: Int
  let acceptedFrameCount: Int
  let clippingFrameCount: Int
  let meanConfidence: Double
  let meanCentDeviation: Double?
  let stabilityCents: Double?
  let acceptedEvidenceSeconds: Double
}
