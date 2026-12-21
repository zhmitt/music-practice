public struct PitchAcceptanceGate: Sendable {
  public let requiredConsecutiveFrames: Int
  private var generation: UInt64?
  private var pitchMIDI: Int?
  private var lastSampleTime: Int64?
  private var consecutiveFrames = 0

  public init(requiredConsecutiveFrames: Int = 3) {
    precondition(requiredConsecutiveFrames > 0)
    self.requiredConsecutiveFrames = requiredConsecutiveFrames
  }

  public mutating func process(_ frame: AnalysisFrame) -> AnalysisFrame {
    guard frame.state == .tentativePitch, let pitch = frame.concertPitch else {
      reset()
      return frame
    }

    let continuesSequence =
      generation == frame.generation
      && pitchMIDI == pitch.midiNote
      && lastSampleTime.map { frame.sampleTime > $0 } == true

    consecutiveFrames = continuesSequence ? consecutiveFrames + 1 : 1
    generation = frame.generation
    pitchMIDI = pitch.midiNote
    lastSampleTime = frame.sampleTime

    guard consecutiveFrames >= requiredConsecutiveFrames else { return frame }
    return frame.replacingState(with: .acceptedPitch)
  }

  public mutating func reset() {
    generation = nil
    pitchMIDI = nil
    lastSampleTime = nil
    consecutiveFrames = 0
  }
}

extension AnalysisFrame {
  func replacingState(with state: DetectorState) -> AnalysisFrame {
    AnalysisFrame(
      generation: generation,
      hostTime: hostTime,
      sampleTime: sampleTime,
      state: state,
      frequencyHertz: frequencyHertz,
      concertPitch: concertPitch,
      centDeviation: centDeviation,
      confidence: confidence,
      rms: rms,
      peak: peak,
      isClipping: isClipping
    )
  }
}
