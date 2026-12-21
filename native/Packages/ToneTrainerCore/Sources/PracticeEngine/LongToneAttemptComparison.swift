import PracticeDomain

public struct LongToneAttemptComparison: Sendable, Equatable {
  public let observations: [PracticeObservation]
  public let isComparable: Bool
  public let hasSufficientConfidence: Bool

  public init(
    first: LongToneAttemptSummary,
    second: LongToneAttemptSummary,
    minimumConfidence: Double = 0.4,
    minimumAcceptedFrames: Int = 8,
    minimumEvidenceSeconds: Double = 0.5
  ) {
    guard
      first.comparisonGroupID == second.comparisonGroupID,
      first.attemptIndex != second.attemptIndex,
      first.targetConcertPitch == second.targetConcertPitch,
      first.referenceA4Hertz == second.referenceA4Hertz,
      first.instrumentContext == second.instrumentContext,
      first.analysisVersion == second.analysisVersion
    else {
      self.observations = [
        PracticeObservation(
          kind: .signalQuality,
          messageKey: "long_tone.compare.context_mismatch",
          confidence: 1
        )
      ]
      self.isComparable = false
      self.hasSufficientConfidence = false
      return
    }

    guard
      first.meanConfidence >= minimumConfidence,
      second.meanConfidence >= minimumConfidence,
      first.acceptedFrameCount >= minimumAcceptedFrames,
      second.acceptedFrameCount >= minimumAcceptedFrames,
      first.acceptedEvidenceSeconds >= minimumEvidenceSeconds,
      second.acceptedEvidenceSeconds >= minimumEvidenceSeconds
    else {
      self.observations = [
        PracticeObservation(
          kind: .signalQuality,
          messageKey: "long_tone.compare.more_signal_needed",
          confidence: min(first.meanConfidence, second.meanConfidence)
        )
      ]
      self.isComparable = true
      self.hasSufficientConfidence = false
      return
    }

    var result: [PracticeObservation] = []
    if let firstStability = first.stabilityStandardDeviationCents,
      let secondStability = second.stabilityStandardDeviationCents,
      secondStability <= firstStability - 1
    {
      result.append(
        PracticeObservation(
          kind: .stability,
          messageKey: "long_tone.compare.more_consistent",
          confidence: second.meanConfidence
        )
      )
    }

    if let firstCents = first.meanCentDeviation,
      let secondCents = second.meanCentDeviation,
      abs(secondCents) <= abs(firstCents) - 2
    {
      result.append(
        PracticeObservation(
          kind: .pitchCenter,
          messageKey: "long_tone.compare.closer_to_center",
          confidence: second.meanConfidence
        )
      )
    }

    if second.holdDurationSeconds >= first.holdDurationSeconds + 0.25 {
      result.append(
        PracticeObservation(
          kind: .stability,
          messageKey: "long_tone.compare.longer_supported_hold",
          confidence: second.meanConfidence
        )
      )
    }

    if result.isEmpty {
      result.append(
        PracticeObservation(
          kind: .stability,
          messageKey: "long_tone.compare.similar_attempt",
          confidence: min(first.meanConfidence, second.meanConfidence)
        )
      )
    }

    self.observations = result
    self.isComparable = true
    self.hasSufficientConfidence = true
  }
}
