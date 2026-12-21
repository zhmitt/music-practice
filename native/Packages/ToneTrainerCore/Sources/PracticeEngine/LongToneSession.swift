import PracticeDomain
import SignalAnalysis

public struct LongToneSession: Sendable, Equatable {
  public let target: MusicalPitch
  public let requiredHoldSeconds: Double
  public private(set) var phase: PracticePhase = .setup
  public private(set) var activeGeneration: UInt64?
  public private(set) var latestFrame: AnalysisFrame?
  public private(set) var heldSeconds: Double = 0

  private var acceptedStartSampleTime: Int64?
  private var sampleRate: Double?

  public init(target: MusicalPitch, requiredHoldSeconds: Double = 2) {
    precondition(requiredHoldSeconds > 0)
    self.target = target
    self.requiredHoldSeconds = requiredHoldSeconds
  }

  public mutating func markAudioReady() {
    guard phase == .setup else { return }
    phase = .ready
  }

  public mutating func begin(generation: UInt64, sampleRate: Double) {
    guard phase == .ready, sampleRate > 0 else { return }
    activeGeneration = generation
    self.sampleRate = sampleRate
    acceptedStartSampleTime = nil
    heldSeconds = 0
    latestFrame = nil
    phase = .running
  }

  public mutating func consume(_ frame: AnalysisFrame) {
    guard phase == .running else { return }
    guard frame.generation == activeGeneration else { return }
    guard let sampleRate else { return }
    latestFrame = frame

    guard frame.state == .acceptedPitch, frame.concertPitch == target else {
      acceptedStartSampleTime = nil
      heldSeconds = 0
      return
    }

    if let acceptedStartSampleTime {
      guard frame.sampleTime >= acceptedStartSampleTime else {
        resetAcceptedHold()
        return
      }
      heldSeconds = Double(frame.sampleTime - acceptedStartSampleTime) / sampleRate
    } else {
      acceptedStartSampleTime = frame.sampleTime
      heldSeconds = 0
    }

    if heldSeconds >= requiredHoldSeconds {
      phase = .review
    }
  }

  public mutating func repeatAttempt() {
    guard phase == .review, let activeGeneration, let sampleRate else { return }
    phase = .ready
    begin(generation: activeGeneration, sampleRate: sampleRate)
  }

  public mutating func stop() {
    activeGeneration = nil
    sampleRate = nil
    resetAcceptedHold()
    latestFrame = nil
    phase = .setup
  }

  private mutating func resetAcceptedHold() {
    acceptedStartSampleTime = nil
    heldSeconds = 0
  }
}
