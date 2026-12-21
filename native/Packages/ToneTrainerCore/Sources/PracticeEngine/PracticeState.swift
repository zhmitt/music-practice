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
