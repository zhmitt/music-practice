import Foundation
import PracticeDomain
import PracticeEngine
import Testing

@Suite("Long Tone attempt comparison")
struct LongToneAttemptComparisonTests {
  @Test("Improvement is described by concrete observations")
  func descriptiveImprovement() {
    let comparison = LongToneAttemptComparison(
      first: summary(cents: 12, stability: 8, confidence: 0.8, hold: 1),
      second: summary(cents: 4, stability: 3, confidence: 0.9, hold: 2, attemptIndex: 2)
    )

    #expect(comparison.hasSufficientConfidence)
    #expect(comparison.isComparable)
    #expect(
      comparison.observations.map(\.messageKey)
        == [
          "long_tone.compare.more_consistent",
          "long_tone.compare.closer_to_center",
          "long_tone.compare.longer_supported_hold",
        ]
    )
  }

  @Test("Similar attempts are not framed as failure")
  func similarAttempts() {
    let comparison = LongToneAttemptComparison(
      first: summary(cents: 4, stability: 3, confidence: 0.9, hold: 2),
      second: summary(cents: 4, stability: 3, confidence: 0.9, hold: 2, attemptIndex: 2)
    )
    #expect(comparison.observations.first?.messageKey == "long_tone.compare.similar_attempt")
  }

  @Test("Low confidence prevents a performance claim")
  func insufficientConfidence() {
    let comparison = LongToneAttemptComparison(
      first: summary(cents: 20, stability: 10, confidence: 0.2, hold: 1),
      second: summary(cents: 0, stability: 1, confidence: 0.9, hold: 3, attemptIndex: 2)
    )
    #expect(!comparison.hasSufficientConfidence)
    #expect(comparison.observations.first?.kind == .signalQuality)
  }

  @Test("Different practice contexts are not compared")
  func mismatchedContext() {
    let comparison = LongToneAttemptComparison(
      first: summary(cents: 12, stability: 8, confidence: 0.8, hold: 1),
      second: summary(
        cents: 4,
        stability: 3,
        confidence: 0.9,
        hold: 2,
        referenceA4Hertz: 440,
        attemptIndex: 2
      )
    )
    #expect(!comparison.isComparable)
    #expect(comparison.observations.first?.messageKey == "long_tone.compare.context_mismatch")
  }

  @Test("Too little accepted evidence prevents a performance claim")
  func insufficientEvidence() {
    let comparison = LongToneAttemptComparison(
      first: summary(cents: 20, stability: 10, confidence: 0.9, hold: 1),
      second: summary(
        cents: 0,
        stability: 1,
        confidence: 0.9,
        hold: 3,
        acceptedFrameCount: 2,
        attemptIndex: 2
      )
    )
    #expect(comparison.isComparable)
    #expect(!comparison.hasSufficientConfidence)
  }

  private func summary(
    cents: Double,
    stability: Double,
    confidence: Double,
    hold: Double,
    referenceA4Hertz: Double = 442,
    acceptedFrameCount: Int = 12,
    attemptIndex: Int = 1
  ) -> LongToneAttemptSummary {
    LongToneAttemptSummary(
      analysisVersion: "yin-v1",
      comparisonGroupID: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
      attemptIndex: attemptIndex,
      targetConcertPitch: MusicalPitch(.bFlat, octave: 3),
      referenceA4Hertz: referenceA4Hertz,
      instrumentContext: InstrumentContextSnapshot(
        profileID: "horn-bb",
        hornKind: "bFlat",
        activeSide: "bFlat",
        notationSystem: .trebleClef,
        concertToWrittenSemitones: 2
      ),
      startedAt: Date(timeIntervalSince1970: 100),
      endedAt: Date(timeIntervalSince1970: 103),
      completion: .completed,
      meanCentDeviation: cents,
      stabilityStandardDeviationCents: stability,
      meanConfidence: confidence,
      analyzedFrameCount: 16,
      acceptedFrameCount: acceptedFrameCount,
      clippingFrameCount: 0,
      acceptedEvidenceSeconds: 1.2,
      holdDurationSeconds: hold
    )
  }
}
