import AudioEngine
import Foundation
import InstrumentProfiles
import PracticeDomain

public struct SignalAnalysisConfiguration: Sendable, Equatable {
  public var referenceA4: Double
  public var frequencyRange: ClosedRange<Double>
  public var noiseFloor: Float
  public var acceptedConfidence: Double

  public init(
    referenceA4: Double = 442,
    frequencyRange: ClosedRange<Double> = 58...1_397,
    noiseFloor: Float = 0.01,
    acceptedConfidence: Double = 0.4
  ) {
    self.referenceA4 = referenceA4
    self.frequencyRange = frequencyRange
    self.noiseFloor = noiseFloor
    self.acceptedConfidence = acceptedConfidence
  }

  public init(
    profile: InstrumentProfile,
    tuning: ReferenceTuning = .standard,
    noiseFloor: Float = 0.01,
    acceptedConfidence: Double = 0.4
  ) {
    let concertLowerMIDI =
      profile.writtenRange.extended.lowerBound
      - profile.concertToWrittenSemitones
    let concertUpperMIDI =
      profile.writtenRange.extended.upperBound
      - profile.concertToWrittenSemitones
    self.init(
      referenceA4: tuning.a4Hertz,
      frequencyRange:
        MusicalPitch(midiNote: concertLowerMIDI).frequency(
          referenceA4: tuning.a4Hertz
        )...MusicalPitch(midiNote: concertUpperMIDI).frequency(
          referenceA4: tuning.a4Hertz
        ),
      noiseFloor: noiseFloor,
      acceptedConfidence: acceptedConfidence
    )
  }
}

public struct SignalAnalyzer: Sendable {
  public let configuration: SignalAnalysisConfiguration
  private let pitchDetector: YINPitchDetector

  public init(
    configuration: SignalAnalysisConfiguration = .init(),
    pitchDetector: YINPitchDetector = .init()
  ) {
    self.configuration = configuration
    self.pitchDetector = pitchDetector
  }

  public func analyze(_ batch: CapturedSamples) -> AnalysisFrame {
    guard batch.values.allSatisfy(\.isFinite) else {
      return frame(
        for: batch,
        state: .failed,
        level: SignalLevel(samples: [])
      )
    }

    let level = SignalLevel(samples: batch.values)
    guard level.rms >= configuration.noiseFloor else {
      return frame(
        for: batch,
        state: .noUsableSignal,
        level: level
      )
    }

    guard
      let estimate = pitchDetector.estimate(
        samples: batch.values,
        sampleRate: batch.sampleRate,
        frequencyRange: configuration.frequencyRange
      )
    else {
      return frame(
        for: batch,
        state: .lowConfidence,
        level: level
      )
    }

    guard !level.isClipping else {
      return frame(
        for: batch,
        state: .lowConfidence,
        level: level,
        confidence: estimate.confidence
      )
    }

    let mapped = map(frequency: estimate.frequencyHertz)
    let state: DetectorState =
      estimate.confidence >= configuration.acceptedConfidence
      ? .tentativePitch
      : .lowConfidence

    return frame(
      for: batch,
      state: state,
      level: level,
      frequency: estimate.frequencyHertz,
      pitch: mapped.pitch,
      cents: mapped.cents,
      confidence: estimate.confidence
    )
  }

  private func map(frequency: Double) -> (pitch: MusicalPitch, cents: Double) {
    let semitonesFromA4 = 12 * log2(frequency / configuration.referenceA4)
    let nearestSemitone = semitonesFromA4.rounded()
    let midiNote = 69 + Int(nearestSemitone)
    return (
      MusicalPitch(midiNote: midiNote),
      (semitonesFromA4 - nearestSemitone) * 100
    )
  }

  private func frame(
    for batch: CapturedSamples,
    state: DetectorState,
    level: SignalLevel,
    frequency: Double? = nil,
    pitch: MusicalPitch? = nil,
    cents: Double? = nil,
    confidence: Double = 0
  ) -> AnalysisFrame {
    AnalysisFrame(
      generation: batch.generation,
      hostTime: batch.hostTime,
      sampleTime: batch.sampleTime,
      state: state,
      frequencyHertz: frequency,
      concertPitch: pitch,
      centDeviation: cents,
      confidence: confidence,
      rms: level.rms,
      peak: level.peak,
      isClipping: level.isClipping
    )
  }
}
