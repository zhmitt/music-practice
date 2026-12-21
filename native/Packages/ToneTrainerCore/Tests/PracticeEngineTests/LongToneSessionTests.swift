import PracticeDomain
import PracticeEngine
import SignalAnalysis
import Testing

@Suite("Long Tone session")
struct LongToneSessionTests {
  @Test("Session follows Setup Ready Running Review")
  func completeFlow() {
    var session = LongToneSession(
      target: MusicalPitch(.bFlat, octave: 3),
      requiredHoldSeconds: 1
    )
    #expect(session.phase == .setup)

    session.markAudioReady()
    #expect(session.phase == .ready)

    session.begin(generation: 4, sampleRate: 1_000)
    #expect(session.phase == .running)

    session.consume(frame(generation: 4, sampleTime: 0))
    session.consume(frame(generation: 4, sampleTime: 1_000))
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
    session.consume(frame(generation: 2, sampleTime: 500))
    #expect(session.heldSeconds == 0.5)

    session.consume(
      frame(
        generation: 2,
        sampleTime: 600,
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

  private func runningSession() -> LongToneSession {
    var session = LongToneSession(
      target: MusicalPitch(.bFlat, octave: 3),
      requiredHoldSeconds: 1
    )
    session.markAudioReady()
    session.begin(generation: 2, sampleRate: 1_000)
    return session
  }

  private func frame(
    generation: UInt64,
    sampleTime: Int64,
    pitch: MusicalPitch = MusicalPitch(.bFlat, octave: 3),
    state: DetectorState = .acceptedPitch
  ) -> AnalysisFrame {
    AnalysisFrame(
      generation: generation,
      hostTime: UInt64(max(sampleTime, 0)),
      sampleTime: sampleTime,
      state: state,
      frequencyHertz: 233.08,
      concertPitch: pitch,
      centDeviation: 0,
      confidence: 0.95,
      rms: 0.1,
      peak: 0.2,
      isClipping: false
    )
  }
}
