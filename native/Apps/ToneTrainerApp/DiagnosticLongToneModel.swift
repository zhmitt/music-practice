import AudioEngine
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
  private(set) var traceMessage = "Nur Messwerte werden lokal gespeichert. Keine Tonaufnahme."
  private(set) var traceFileURL: URL?

  var concertTarget = MusicalPitch(.bFlat, octave: 3)
  var part: HornPart = .f
  private(set) var targetSeconds = 0.0
  private(set) var displayLatencyMilliseconds: Double?
  private(set) var measuredSeconds = 0.0
  private(set) var incompleteMeasurement = false
  private(set) var isStarting = false
  private(set) var latencyTest = false
  private var stopTask: Task<Void, Never>?
  private var captureContext: InstrumentContextSnapshot?
  private var captureGroupID = UUID()

  private let pipeline = DiagnosticAudioPipeline()
  private let summaryRepository: JSONLongToneSummaryRepository
  private var session = LongToneSession(
    target: MusicalPitch(.bFlat, octave: 3),
    requiredHoldSeconds: 2
  )
  private var consumeTask: Task<Void, Never>?
  private var runToken: UInt64 = 0
  private var resumeWhenActive = false
  private var suspension = CaptureSuspension()
  private var attemptStartedAt = Date()
  private var attemptEvidenceID = UUID()
  private var summaryWriteTask: Task<Void, Never>?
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
    let instrument: InstrumentProfile =
      switch hornSelection {
      case .bFlat: .bFlatHorn
      case .f: .fHorn
      case .double: .doubleHorn(activeSide: doubleHornSide)
      }
    return instrument.withPart(part)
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
    if consumeTask != nil { stop() } else { start() }
  }

  func instrumentConfigurationChanged() {
    stop()
    attemptEvidenceID = UUID()
    latencyTest = false
    phase = .setup
    clearReadings()
    reviewMessages = []
    persistenceMessage = nil
  }

  private func clearReadings() {
    session = LongToneSession(target: concertTarget)
    displayFilter = DiagnosticDisplayFilter()
    heldSeconds = 0
    targetSeconds = 0
    measuredSeconds = 0
    incompleteMeasurement = false
    latencySummary = nil
    displayLatencyMilliseconds = nil
    frequencyHertz = nil
    centDeviation = nil
    detectedNoteLabel = "—"
    confidence = 0
    rms = 0
    isClipping = false
    stabilityCents = nil
  }

  func start(measureLatency: Bool = false) {
    guard consumeTask == nil, suspension.canStart else { return }
    runToken &+= 1
    let token = runToken
    errorMessage = nil
    clearReadings()
    latencyTest = measureLatency
    isStarting = true
    phase = .setup
    detectorState = .buffering
    reviewMessages = []
    persistenceMessage = nil
    attemptEvidenceID = UUID()
    captureGroupID = comparisonGroupID
    captureContext = InstrumentContextSnapshot(
      profileID: profileID, hornKind: profile.hornKind.rawValue,
      activeSide: profile.activeSide.rawValue, notationSystem: profile.notationSystem,
      concertToWrittenSemitones: profile.concertToWrittenSemitones
    )
    beginTrace()

    consumeTask = Task {
      do {
        await stopTask?.value
        try Task.checkCancellation()
        let frames = try await pipeline.start(target: concertTarget, measureLatency: measureLatency)
        guard token == runToken, !Task.isCancelled else { return }
        let route = await pipeline.inputRouteDescription()
        guard token == runToken, !Task.isCancelled else { return }
        inputRoute = route
        traceRecords.append(DiagnosticTraceRecord(event: "route", route: inputRoute))
        isStarting = false
        isListening = true
        phase = .ready
        attemptStartedAt = Date()
        for await diagnostic in frames {
          guard !Task.isCancelled, token == runToken else { break }
          consume(diagnostic)
          if !measureLatency && diagnostic.session.goalReached {
            stopCapture(reason: "completed", completion: .completed)
            return
          }
          if measureLatency && diagnostic.measurementComplete {
            stopCapture(reason: "latencyComplete")
            return
          }
        }
        if token == runToken {
          stopCapture(reason: "streamEnded", completion: .interrupted)
        }
      } catch {
        guard token == runToken else { return }
        stopCapture(reason: "failure: \(error)", completion: .interrupted)
        errorMessage = String(describing: error)
        detectorState = .failed
      }
    }
  }

  func stop() {
    resumeWhenActive = false
    stopCapture()
  }

  func setSuspended(_ cause: CaptureSuspension.Cause, _ suspended: Bool) {
    suspension.set(cause, suspended: suspended)
    if suspended {
      resumeWhenActive = resumeWhenActive || consumeTask != nil
      stopCapture(reason: "interrupted", completion: .interrupted)
    } else if resumeWhenActive && suspension.canStart {
      resumeWhenActive = false
      start(measureLatency: latencyTest)
    }
  }

  func restartAfterRouteChange() {
    guard isListening else { return }
    stopCapture(reason: "routeChanged", completion: .interrupted)
    start(measureLatency: latencyTest)
  }

  func pollForInputRouteChange() async {
    let currentRoute = await pipeline.inputRouteDescription()
    guard currentRoute != inputRoute, !Task.isCancelled else { return }
    inputRoute = currentRoute
    if isListening || consumeTask != nil {
      restartAfterRouteChange()
    }
  }

  private func stopCapture(
    reason: String = "stoppedByLearner", completion: AttemptCompletion = .stoppedByLearner
  ) {
    guard consumeTask != nil else { return }
    finishTrace(reason: reason)
    if !latencyTest && session.analyzedFrameCount > 0 {
      persistReview(completion: completion)
    } else {
      phase = .setup
    }
    runToken &+= 1
    consumeTask?.cancel()
    consumeTask = nil
    isStarting = false
    isListening = false
    detectorState = .idle
    stopTask = Task { await pipeline.stop() }
  }

  private func consume(_ diagnostic: DiagnosticFrame) {
    let frame = diagnostic.analysis
    session = diagnostic.session
    recordTrace(diagnostic)
    latencySummary = diagnostic.latency
    measuredSeconds = diagnostic.measuredSeconds
    incompleteMeasurement = diagnostic.incompleteMeasurement
    phase = latencyTest ? .running : session.phase
    let elapsed = Date().timeIntervalSince(traceStartedAt ?? Date())
    if displayFilter.append(frame, elapsedSeconds: elapsed) {
      displayLatencyMilliseconds = AudioHostClock.elapsedSeconds(
        from: frame.hostTime, to: AudioHostClock.now()
      ).map { $0 * 1000 }
      detectorState = frame.state
      heldSeconds = session.heldSeconds
      targetSeconds = session.targetDuration
      frequencyHertz = displayFilter.frequencyHertz
      centDeviation = frequencyHertz.map { 1_200 * log2($0 / concertTarget.frequency()) }
      detectedNoteLabel =
        frame.concertPitch.map {
          profile.displayPitch($0, mode: .notated).label(language: .german)
            + " (klingend " + $0.label(language: .german) + ")"
        } ?? "—"
      confidence = displayFilter.confidence
      rms = displayFilter.rms
      isClipping = frame.isClipping
      stabilityCents = session.stabilityCents
    }
  }

  private func persistReview(completion: AttemptCompletion) {
    guard let snapshot = captureContext else { return }
    let evidence = session
    let startedAt = attemptStartedAt
    let endedAt = Date()
    let groupID = captureGroupID
    let evidenceID = attemptEvidenceID
    let previousSave = summaryWriteTask
    heldSeconds = evidence.longestHold
    targetSeconds = evidence.targetDuration
    phase = .review
    reviewMessages = [evidence.observation]
    summaryWriteTask = Task {
      await previousSave?.value
      do {
        let stored = try await summaryRepository.summaries()
        let group = stored.filter { $0.comparisonGroupID == groupID }
        let summary = evidence.summary(
          context: snapshot, groupID: groupID, index: (group.map(\.attemptIndex).max() ?? 0) + 1,
          startedAt: startedAt, endedAt: endedAt, completion: completion
        )
        try await summaryRepository.save(summary)
        guard evidenceID == attemptEvidenceID else { return }
        if completion == .completed,
          let previous = group.filter({
            $0.completion == .completed && $0.instrumentContext == snapshot
              && $0.targetConcertPitch == summary.targetConcertPitch
              && $0.analysisVersion == summary.analysisVersion
          }).max(by: { $0.attemptIndex < $1.attemptIndex })
        {
          reviewMessages += LongToneAttemptComparison(first: previous, second: summary)
            .observations.map { Self.reviewText(for: $0.messageKey) }
        }
        persistenceMessage = "Lokal gespeichert · keine Tonaufnahme"
      } catch {
        guard evidenceID == attemptEvidenceID else { return }
        persistenceMessage = "Speichern fehlgeschlagen: \(error)"
      }
    }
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

  private func beginTrace() {
    let id = UUID()
    traceRunID = id
    traceDisplayID = id
    traceFileURL = nil
    traceStartedAt = Date()
    traceLastFlush = 0
    traceRecords.removeAll(keepingCapacity: true)
    traceMessage = "Lokale Messung · keine Tonaufnahme"
    let metadata = DiagnosticTraceRecord(
      event: "start", route: inputRoute, instrument: hornSelectionLabel + " · " + part.rawValue,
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
        traceMessage = "Messung konnte nicht gespeichert werden: \(error)"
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
        clipping: frame.isClipping, stabilityCents: session.stabilityCents,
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
        traceMessage = "Messung konnte nicht gespeichert werden: \(error)"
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
          ? "Unvollständig gespeichert · Schreibfehler · \(reason)"
          : "Messung gespeichert · \(reason)"
      } catch {
        failedTraceRuns.remove(id)
        guard traceDisplayID == id else { return }
        traceMessage = "Messung konnte nicht gespeichert werden: \(error)"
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
    case "long_tone.compare.more_consistent": "Der Ton war diesmal gleichmäßiger."
    case "long_tone.compare.closer_to_center":
      "Die Tonhöhe lag näher am Ziel."
    case "long_tone.compare.longer_supported_hold": "Der Ton blieb länger im Zielbereich."
    case "long_tone.compare.similar_attempt": "Die beiden Versuche waren ähnlich."
    case "long_tone.compare.more_signal_needed":
      "Für den Vergleich brauche ich noch ein klareres Signal."
    default: "Die Bedingungen waren unterschiedlich."
    }
  }
}
