import Foundation

public struct InstrumentContextSnapshot: Codable, Hashable, Sendable {
  public let profileID: String
  public let hornKind: String
  public let activeSide: String
  public let notationSystem: NotationSystem
  public let concertToWrittenSemitones: Int

  public init(
    profileID: String,
    hornKind: String,
    activeSide: String,
    notationSystem: NotationSystem,
    concertToWrittenSemitones: Int
  ) {
    self.profileID = profileID
    self.hornKind = hornKind
    self.activeSide = activeSide
    self.notationSystem = notationSystem
    self.concertToWrittenSemitones = concertToWrittenSemitones
  }
}

public enum AttemptCompletion: String, Codable, Hashable, Sendable {
  case completed
  case stoppedByLearner
  case interrupted
  case insufficientSignal
}

public enum AttemptRetentionPolicy: String, Codable, Hashable, Sendable {
  case derivedSummaryOnly
}

public struct LongToneAttemptSummary: Identifiable, Codable, Hashable, Sendable {
  public static let currentSchemaVersion = 1

  public let schemaVersion: Int
  public let analysisVersion: String
  public let id: UUID
  public let comparisonGroupID: UUID
  public let attemptIndex: Int
  public let targetConcertPitch: MusicalPitch
  public let referenceA4Hertz: Double
  public let instrumentContext: InstrumentContextSnapshot
  public let startedAt: Date
  public let endedAt: Date
  public let completion: AttemptCompletion
  public let meanCentDeviation: Double?
  public let stabilityStandardDeviationCents: Double?
  public let meanConfidence: Double
  public let analyzedFrameCount: Int
  public let acceptedFrameCount: Int
  public let clippingFrameCount: Int
  public let acceptedEvidenceSeconds: Double
  public let holdDurationSeconds: Double
  public let retentionPolicy: AttemptRetentionPolicy

  /// Raw microphone audio is deliberately absent from the persisted schema.
  public var rawAudioRetained: Bool { false }

  public init(
    schemaVersion: Int = Self.currentSchemaVersion,
    analysisVersion: String,
    id: UUID = UUID(),
    comparisonGroupID: UUID,
    attemptIndex: Int,
    targetConcertPitch: MusicalPitch,
    referenceA4Hertz: Double,
    instrumentContext: InstrumentContextSnapshot,
    startedAt: Date,
    endedAt: Date,
    completion: AttemptCompletion,
    meanCentDeviation: Double?,
    stabilityStandardDeviationCents: Double?,
    meanConfidence: Double,
    analyzedFrameCount: Int,
    acceptedFrameCount: Int,
    clippingFrameCount: Int,
    acceptedEvidenceSeconds: Double,
    holdDurationSeconds: Double
  ) {
    precondition(schemaVersion > 0)
    precondition(!analysisVersion.isEmpty)
    precondition(attemptIndex > 0)
    precondition(referenceA4Hertz > 0)
    precondition(endedAt >= startedAt)
    precondition(analyzedFrameCount >= acceptedFrameCount)
    self.schemaVersion = schemaVersion
    self.analysisVersion = analysisVersion
    self.id = id
    self.comparisonGroupID = comparisonGroupID
    self.attemptIndex = attemptIndex
    self.targetConcertPitch = targetConcertPitch
    self.referenceA4Hertz = referenceA4Hertz
    self.instrumentContext = instrumentContext
    self.startedAt = startedAt
    self.endedAt = endedAt
    self.completion = completion
    self.meanCentDeviation = meanCentDeviation
    self.stabilityStandardDeviationCents = stabilityStandardDeviationCents
    self.meanConfidence = min(max(meanConfidence, 0), 1)
    self.analyzedFrameCount = max(analyzedFrameCount, 0)
    self.acceptedFrameCount = max(acceptedFrameCount, 0)
    self.clippingFrameCount = max(clippingFrameCount, 0)
    self.acceptedEvidenceSeconds = max(acceptedEvidenceSeconds, 0)
    self.holdDurationSeconds = max(holdDurationSeconds, 0)
    self.retentionPolicy = .derivedSummaryOnly
  }
}
