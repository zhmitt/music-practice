import PracticeDomain
import SignalAnalysis

public enum PracticePhase: String, Codable, CaseIterable, Sendable {
  case setup
  case ready
  case running
  case review
}

public struct PracticeState: Sendable, Equatable {
  public let phase: PracticePhase
  public let exercise: Exercise
  public let latestFrame: AnalysisFrame?

  public init(phase: PracticePhase, exercise: Exercise, latestFrame: AnalysisFrame? = nil) {
    self.phase = phase
    self.exercise = exercise
    self.latestFrame = latestFrame
  }
}

/// Foreground and audio notifications can overlap and arrive in either order.
public struct CaptureSuspension: Sendable {
  public enum Cause: Hashable, Sendable {
    case inactiveScene
    case audioInterruption
  }

  private var reasons: Set<Cause> = []
  public var canStart: Bool { reasons.isEmpty }

  public init() {}

  public mutating func set(_ cause: Cause, suspended: Bool) {
    if suspended { reasons.insert(cause) } else { reasons.remove(cause) }
  }
}
