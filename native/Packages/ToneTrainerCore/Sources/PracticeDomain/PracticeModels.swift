import Foundation

public enum NotationSystem: String, Codable, CaseIterable, Sendable {
  case trebleClef
  case bassClef
}

public enum NotePresentation: String, Codable, CaseIterable, Sendable {
  case name
  case notation
  case hybrid
}

public enum ExerciseKind: String, Codable, CaseIterable, Sendable {
  case longTone
  case targetPitch
  case drone
  case scale
  case rhythm
}

public struct Exercise: Identifiable, Codable, Hashable, Sendable {
  public let id: UUID
  public let kind: ExerciseKind
  public let target: MusicalPitch?
  public let desiredHoldDuration: Duration?

  public init(
    id: UUID = UUID(),
    kind: ExerciseKind,
    target: MusicalPitch? = nil,
    desiredHoldDuration: Duration? = nil
  ) {
    self.id = id
    self.kind = kind
    self.target = target
    self.desiredHoldDuration = desiredHoldDuration
  }
}

public enum ObservationKind: String, Codable, CaseIterable, Sendable {
  case pitchCenter
  case stability
  case onset
  case rhythm
  case signalQuality
}

public struct PracticeObservation: Identifiable, Codable, Hashable, Sendable {
  public let id: UUID
  public let kind: ObservationKind
  public let messageKey: String
  public let confidence: Double

  public init(
    id: UUID = UUID(),
    kind: ObservationKind,
    messageKey: String,
    confidence: Double
  ) {
    self.id = id
    self.kind = kind
    self.messageKey = messageKey
    self.confidence = min(max(confidence, 0), 1)
  }
}

public struct PracticeAttempt: Identifiable, Codable, Hashable, Sendable {
  public let id: UUID
  public let exercise: Exercise
  public let startedAt: Date
  public let endedAt: Date?
  public let observations: [PracticeObservation]

  public init(
    id: UUID = UUID(),
    exercise: Exercise,
    startedAt: Date,
    endedAt: Date? = nil,
    observations: [PracticeObservation] = []
  ) {
    self.id = id
    self.exercise = exercise
    self.startedAt = startedAt
    self.endedAt = endedAt
    self.observations = observations
  }
}

public struct PracticeRecommendation: Identifiable, Codable, Hashable, Sendable {
  public let id: UUID
  public let exercise: Exercise
  public let reasonKey: String
  public let supportingObservationIDs: [PracticeObservation.ID]

  public init(
    id: UUID = UUID(),
    exercise: Exercise,
    reasonKey: String,
    supportingObservationIDs: [PracticeObservation.ID]
  ) {
    self.id = id
    self.exercise = exercise
    self.reasonKey = reasonKey
    self.supportingObservationIDs = supportingObservationIDs
  }
}
