import AudioEngine
import Foundation
import Persistence
import PracticeDomain
import PracticeEngine
import SignalAnalysis
import Testing

@Suite("Long Tone session")
struct LongToneSessionTests {
  @Test("Two accepted points separated by a two-second gap cannot complete a hold")
  func missingMeasurements() {
    var session = LongToneSession(target: MusicalPitch(.bFlat, octave: 3))
    session.markAudioReady()
    session.begin(generation: 2, sampleRate: 48_000)
    session.consume(frame(generation: 2, sampleTime: 0))
    session.consume(frame(generation: 2, sampleTime: 96_000))
    #expect(session.phase == .running)
    #expect(session.heldSeconds == 0)
  }

  @Test("Session follows Setup Ready Running Review")
  func completeFlow() {
    var session = LongToneSession(
      target: MusicalPitch(.bFlat, octave: 3),
      requiredHoldSeconds: 1
    )
    #expect(session.phase == .setup)

    session.markAudioReady()
    #expect(session.phase == .ready)

    session.begin(generation: 4, sampleRate: 2_048)
    #expect(session.phase == .running)

    session.consume(frame(generation: 4, sampleTime: 0))
    session.consume(frame(generation: 4, sampleTime: 1_024))
    session.consume(frame(generation: 4, sampleTime: 2_048))
    #expect(session.phase == .review)
    #expect(session.heldSeconds == 1)
  }

  @Test("Stale generation cannot advance hold progress")
  func staleGeneration() {
    var session = runningSession()
    session.consume(frame(generation: 1, sampleTime: 0))
    session.consume(frame(generation: 1, sampleTime: 2_000))

    #expect(session.phase == .running)
    #expect(session.heldSeconds == 0)
  }

  @Test("Wrong pitch resets an active hold")
  func wrongPitchReset() {
    var session = runningSession()
    session.consume(frame(generation: 2, sampleTime: 0))
    session.consume(frame(generation: 2, sampleTime: 1_024))
    #expect(session.heldSeconds == 0.5)

    session.consume(
      frame(
        generation: 2,
        sampleTime: 2_048,
        pitch: MusicalPitch(.c, octave: 4)
      )
    )
    #expect(session.heldSeconds == 0)
    #expect(session.phase == .running)
  }

  @Test("Tentative pitch never advances the hold")
  func tentativeDoesNotCount() {
    var session = runningSession()
    session.consume(
      frame(generation: 2, sampleTime: 0, state: .tentativePitch)
    )
    session.consume(
      frame(generation: 2, sampleTime: 2_000, state: .tentativePitch)
    )
    #expect(session.heldSeconds == 0)
    #expect(session.phase == .running)
  }

  @Test("The boundary is inclusive in both directions and repeat has no history")
  func boundaries() {
    for cents in [-15.0, 15.0, -15.001, 15.001] {
      var session = runningSession()
      for time in [0, 1024, 2048] {
        session.consume(frame(generation: 2, sampleTime: Int64(time), cents: cents))
      }
      let inRange = abs(cents) <= 15
      #expect(session.goalReached == inRange)
      #expect(session.targetDuration == 1)
      #expect(session.heldSeconds == (inRange ? 1 : 0))
      if inRange {
        session.repeatAttempt()
        #expect(session.phase == .running)
        #expect(session.targetDuration == 0)
        #expect(session.analyzedFrameCount == 0)
        #expect(session.latestFrame == nil)
      }
    }
  }

  @Test("A missing hop starts a new section at any sample rate")
  func oneMissingWindow() {
    for rate in [44_100.0, 48_000.0] {
      var session = LongToneSession(target: MusicalPitch(.bFlat, octave: 3))
      session.markAudioReady()
      session.begin(generation: 2, sampleRate: rate)
      for time in [0, 1024, 3072] {
        session.consume(frame(generation: 2, sampleTime: Int64(time)))
      }
      #expect(session.heldSeconds == 0)
      session.consume(frame(generation: 2, sampleTime: 4096))
      #expect(session.heldSeconds == 1024 / rate)
    }
  }

  @Test("Discard attack, release, off-note lead-in and silence in the sustained center")
  func sectionEvidence() {
    var session = LongToneSession(target: MusicalPitch(.bFlat, octave: 3))
    session.markAudioReady()
    session.begin(generation: 2, sampleRate: 16_000)
    session.consume(frame(generation: 2, sampleTime: 0, pitch: MusicalPitch(.c, octave: 4)))
    for i in 1...14 {
      session.consume(
        frame(
          generation: 2, sampleTime: Int64(i * 1024),
          cents: (i == 1 || i == 14) ? -35 : 40))
    }
    session.consume(frame(generation: 2, sampleTime: 15 * 1024, state: .noUsableSignal))
    #expect(session.observation.contains("ruhig"))
    #expect(session.observation.contains("über dem Zielton"))
    #expect(session.longestHold == 0)
    #expect(session.targetDuration == 13.0 * 1024 / 16_000)
  }

  @Test("The longest in-tune hold survives a longer out-of-tune section")
  func interruptedHold() {
    var session = LongToneSession(target: MusicalPitch(.bFlat, octave: 3))
    session.markAudioReady()
    session.begin(generation: 2, sampleRate: 16_000)
    for i in 0...70 {
      session.consume(
        frame(
          generation: 2, sampleTime: Int64(i * 1024),
          state: i == 29 ? .noUsableSignal : .acceptedPitch, cents: i > 29 ? 40 : 0))
    }
    #expect(session.longestHold == 28.0 * 1024 / 16_000)
    #expect(session.targetDuration == 40.0 * 1024 / 16_000)
    #expect(!session.goalReached)
  }

  @Test("Resuming one activity cannot override another suspension")
  func overlappingInterruptions() {
    for first in [CaptureSuspension.Cause.inactiveScene, .audioInterruption] {
      var reasons = CaptureSuspension()
      let second: CaptureSuspension.Cause =
        first == .inactiveScene ? .audioInterruption : .inactiveScene
      reasons.set(first, suspended: true)
      reasons.set(second, suspended: true)
      reasons.set(first, suspended: false)
      #expect(!reasons.canStart)
      reasons.set(second, suspended: false)
      #expect(reasons.canStart)
    }
  }

  private func runningSession() -> LongToneSession {
    var session = LongToneSession(
      target: MusicalPitch(.bFlat, octave: 3),
      requiredHoldSeconds: 1
    )
    session.markAudioReady()
    session.begin(generation: 2, sampleRate: 2_048)
    return session
  }

  private func frame(
    generation: UInt64,
    sampleTime: Int64,
    pitch: MusicalPitch = MusicalPitch(.bFlat, octave: 3),
    state: DetectorState = .acceptedPitch,
    cents: Double = 0
  ) -> AnalysisFrame {
    AnalysisFrame(
      generation: generation,
      hostTime: UInt64(max(sampleTime, 0)),
      sampleTime: sampleTime,
      state: state,
      frequencyHertz: 233.08,
      concertPitch: pitch,
      centDeviation: cents,
      confidence: 0.95,
      rms: 0.1,
      peak: 0.2,
      isClipping: false
    )
  }
}

@Suite("Long Tone from captured samples to saved observation")
struct LongToneProcessorTests {
  private let target = MusicalPitch(.bFlat, octave: 3)
  private let hop = CapturedSamples.preferredCaptureFrameCount

  @Test("The hold completes even when the display receives only the last snapshot")
  func slowDisplay() async throws {
    var processor = LongToneProcessor(target: target)
    let (display, output) = AsyncStream.makeStream(
      of: DiagnosticFrame.self, bufferingPolicy: .bufferingNewest(1)
    )
    // 36 packets give 35 overlapping windows, two tentative and 33 confirmed.
    for batch in tone(packets: 36, rate: 16_000) {
      for frame in processor.append(batch) {
        output.yield(frame)
      }
    }
    output.finish()
    var iterator = display.makeAsyncIterator()
    let latest = await iterator.next()
    let session = try #require(latest?.session)
    #expect(session.phase == .review)
    #expect(session.heldSeconds >= 2)
    let saved = try await saveAndReopen(session, completion: .completed)
    #expect(saved.analyzedFrameCount == 35)
    #expect(saved.acceptedFrameCount == 33)
    #expect(saved.holdDurationSeconds == session.heldSeconds)
    #expect(abs(saved.acceptedEvidenceSeconds - 32 * Double(hop) / 16_000) < 0.0001)
    let center = try #require(saved.meanCentDeviation)
    #expect(abs(center) < 1)
  }

  @Test("A steady sharp note remains measurable when the learner ends the attempt")
  func steadySharpNote() async throws {
    var processor = LongToneProcessor(target: target)
    // Neither the preceding octave nor the silence at release belongs to the pitch center.
    let batches =
      tone(packets: 5, rate: 16_000, cents: 1_200)
      + tone(packets: 2, start: 5 * hop, rate: 16_000, amplitude: 0)
      + tone(packets: 36, start: 7 * hop, rate: 16_000, cents: 40)
      + tone(packets: 3, start: 43 * hop, rate: 16_000, amplitude: 0)
    let frames = batches.flatMap { processor.append($0) }
    let last = try #require(frames.last)
    let confirmed = frames.last { $0.analysis.state == .acceptedPitch }
    #expect(confirmed?.analysis.concertPitch == target)
    #expect(last.analysis.state == .noUsableSignal)
    #expect(last.session.phase == .running)
    #expect(last.session.heldSeconds == 0)
    let saved = try await saveAndReopen(last.session, completion: .stoppedByLearner)
    #expect(saved.completion == .stoppedByLearner)
    #expect(saved.referenceA4Hertz == 442)
    #expect(saved.acceptedEvidenceSeconds >= 2)
    #expect(saved.holdDurationSeconds == 0)
    let center = try #require(saved.meanCentDeviation)
    let spread = try #require(saved.stabilityStandardDeviationCents)
    #expect(abs(center - 40) < 1)
    #expect(spread < 1)
  }

  @Test("Missing input forces fresh pitch confirmation and a new hold")
  func droppedInput() async throws {
    var processor = LongToneProcessor(target: target)
    let before = tone(packets: 6).flatMap { processor.append($0) }
    let previous = try #require(before.last)
    #expect(previous.session.heldSeconds > 0)

    let resumed = tone(packets: 7, start: 6 * hop + 96_000).flatMap { processor.append($0) }
    #expect(resumed.first?.analysis.state == .tentativePitch)
    #expect(resumed.first?.session.heldSeconds == 0)
    let last = try #require(resumed.last)
    #expect(last.session.phase == .running)
    let expected = 3 * Double(hop) / 48_000
    #expect(abs(last.session.heldSeconds - expected) < 0.0001)
    let saved = try await saveAndReopen(last.session, completion: .stoppedByLearner)
    #expect(abs(saved.holdDurationSeconds - expected) < 0.0001)
    #expect(abs(saved.acceptedEvidenceSeconds - expected) < 0.0001)
  }

  @Test("An octave error is recognized separately from clipping and silence")
  func unusableOrWrongPitch() async throws {
    let cases: [([CapturedSamples], DetectorState, MusicalPitch?, Bool)] = [
      (tone(packets: 5, cents: 1_200), .acceptedPitch, target.transposed(by: 12), false),
      (tone(packets: 5, amplitude: 1), .lowConfidence, nil, true),
      (tone(packets: 5, amplitude: 0), .noUsableSignal, nil, false),
    ]
    for (batches, state, pitch, clipping) in cases {
      var processor = LongToneProcessor(target: target)
      let frames = batches.flatMap { processor.append($0) }
      let last = try #require(frames.last)
      #expect(last.analysis.state == state)
      #expect(last.analysis.concertPitch == pitch)
      #expect(last.analysis.isClipping == clipping)
      #expect(last.session.otherPitch == pitch)
      #expect(last.session.phase == .running)
      #expect(last.session.heldSeconds == 0)
      let saved = try await saveAndReopen(last.session, completion: .stoppedByLearner)
      #expect(saved.clippingFrameCount == (clipping ? frames.count : 0))
      #expect(saved.acceptedFrameCount == 0)
      #expect(saved.acceptedEvidenceSeconds == 0)
      #expect(saved.holdDurationSeconds == 0)
      #expect(saved.meanCentDeviation == nil)
      #expect(saved.stabilityStandardDeviationCents == nil)
    }
  }

  @Test("A shorter successful hold preserves the longer target section in storage")
  func shorterSuccess() async throws {
    var processor = LongToneProcessor(target: target)
    let first = tone(packets: 67, rate: 16_000, cents: 40)
    let pause = tone(packets: 6, start: 67 * hop, rate: 16_000, amplitude: 0)
    let before = (first + pause).flatMap { processor.append($0) }
    let previous = try #require(before.last?.session)
    #expect(previous.targetDuration > 4)
    #expect(previous.heldSeconds == 0)
    let second = tone(packets: 40, start: 73 * hop, rate: 16_000)
      .flatMap { processor.append($0) }
    let completed = try #require(second.last?.session)
    #expect(completed.phase == .review)
    #expect(completed.observation.contains("Zielbereich gehalten"))
    let saved = try await saveAndReopen(completed, completion: .completed)
    #expect(saved.holdDurationSeconds >= 2 && saved.holdDurationSeconds < 2.1)
    #expect(saved.acceptedEvidenceSeconds == previous.targetDuration)
    #expect(saved.acceptedFrameCount == Int(previous.targetDuration * 16_000 / Double(hop)) + 1)
    let center = try #require(saved.meanCentDeviation)
    #expect(abs(center - 40) < 1)
  }

  @Test("Latency measurement keeps updating pitch and hold after two seconds in tune")
  func latencyAfterHold() throws {
    var processor = LongToneProcessor(target: target, measureLatency: true)
    let sound = tone(packets: 60, rate: 16_000).flatMap { processor.append($0) }
    let playing = try #require(sound.last?.session)
    #expect(playing.heldSeconds > 3)
    let silence = tone(packets: 6, start: 60 * hop, rate: 16_000, amplitude: 0)
      .flatMap { processor.append($0) }
    let paused = try #require(silence.last)
    #expect(paused.session.phase == .running)
    #expect(paused.session.latestFrame == paused.analysis)
    #expect(paused.session.heldSeconds == 0)
    #expect(paused.session.stabilityCents == nil)
  }

  @Test("Timed diagnosis discards warmup, measures 60 seconds and flags missing input")
  func timedDiagnosis() throws {
    var processor = LongToneProcessor(target: target, measureLatency: true)
    let silence = [Float](repeating: 0, count: hop)
    var last: DiagnosticFrame?
    for index in 0...1000 {
      let stamp = AudioHostClock.advancing(1, by: Double(index * hop) / 16_000)
      let packet = CapturedSamples(
        generation: 1, hostTime: stamp,
        sampleTime: Int64(index * hop), sampleRate: 16_000, values: silence)
      last = processor.append(packet) { AudioHostClock.advancing(stamp, by: 0.02) }.last
      if index == 47 { #expect(last?.latency == nil) }
      if last?.measurementComplete == true { break }
    }
    let complete = try #require(last)
    #expect(complete.measuredSeconds >= 60)
    #expect(complete.measuredSeconds < 60.064)
    #expect(!complete.incompleteMeasurement)
    #expect(complete.latency?.sampleCount == 939)
    let resumed = tone(packets: 3, start: 1010 * hop, rate: 16_000, amplitude: 0)
      .flatMap { processor.append($0) }
    #expect(resumed.last?.incompleteMeasurement == true)
  }

  private func tone(
    packets: Int, start: Int = 0, rate: Double = 48_000, cents: Double = 0, amplitude: Double = 0.5
  ) -> [CapturedSamples] {
    let frequency = target.frequency(referenceA4: 442) * pow(2, cents / 1_200)
    let angularStep = 2 * Double.pi * frequency / rate
    return (0..<packets).map { packet in
      let offset = start + packet * hop
      let samples = (offset..<(offset + hop)).map {
        Float(amplitude * sin(angularStep * Double($0)))
      }
      return CapturedSamples(
        generation: 1, hostTime: AudioHostClock.advancing(0, by: Double(offset) / rate),
        sampleTime: Int64(offset), sampleRate: rate, values: samples
      )
    }
  }

  private func saveAndReopen(
    _ session: LongToneSession, completion: AttemptCompletion
  ) async throws -> LongToneAttemptSummary {
    let summary = session.summary(
      context: InstrumentContextSnapshot(
        profileID: "f-f", hornKind: "f", activeSide: "f", notationSystem: .trebleClef,
        concertToWrittenSemitones: 7
      ),
      groupID: UUID(), index: 1, startedAt: Date(timeIntervalSince1970: 100),
      endedAt: Date(timeIntervalSince1970: 103), completion: completion
    )
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json")
    defer { try? FileManager.default.removeItem(at: url) }
    try await JSONLongToneSummaryRepository(fileURL: url).save(summary)
    let restored = try await JSONLongToneSummaryRepository(fileURL: url).summaries()
    #expect(restored == [summary])
    return try #require(restored.first)
  }
}
