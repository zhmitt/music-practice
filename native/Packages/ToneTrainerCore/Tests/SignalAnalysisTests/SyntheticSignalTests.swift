import AudioEngine
import Foundation
import InstrumentProfiles
import PracticeDomain
import SignalAnalysis
import Testing

@Suite("Synthetic signal analysis")
struct SyntheticSignalTests {
  private let sampleRate = 44_100.0

  @Test("RMS, peak, and clipping match the Rust baseline cases")
  func signalLevel() {
    let normal = SignalLevel(samples: [0.5, -0.5, 0.5, -0.5])
    #expect(abs(normal.rms - 0.5) < 0.01)
    #expect(abs(normal.peak - 0.5) < 0.01)
    #expect(!normal.isClipping)

    let clipping = SignalLevel(samples: Array(repeating: 1, count: 1_024))
    #expect(clipping.isClipping)
  }

  @Test("Silence produces no usable signal")
  func silence() {
    let frame = SignalAnalyzer().analyze(batch(values: Array(repeating: 0, count: 2_048)))
    #expect(frame.state == .noUsableSignal)
    #expect(frame.frequencyHertz == nil)
  }

  @Test("YIN detects A4 within the Rust parity tolerance")
  func detectsA4() {
    let analyzer = SignalAnalyzer(
      configuration: .init(referenceA4: 440, frequencyRange: 65...2_093)
    )
    let frame = analyzer.analyze(batch(values: sine(frequency: 440)))

    #expect(frame.state == .tentativePitch)
    #expect(abs((frame.frequencyHertz ?? 0) - 440) < 2)
    #expect(frame.concertPitch == MusicalPitch(.a, octave: 4))
    #expect(abs(frame.centDeviation ?? 100) < 5)
  }

  @Test("YIN detects Bb4 within the Rust parity tolerance")
  func detectsBFlat4() {
    let analyzer = SignalAnalyzer(
      configuration: .init(referenceA4: 440, frequencyRange: 65...2_093)
    )
    let frame = analyzer.analyze(batch(values: sine(frequency: 466.16)))

    #expect(abs((frame.frequencyHertz ?? 0) - 466.16) < 2)
    #expect(frame.concertPitch == MusicalPitch(.bFlat, octave: 4))
  }

  @Test("Onset detector applies its debounce interval")
  func onsetDebounce() {
    var detector = EnergyOnsetDetector()
    let quiet = SignalLevel(samples: Array(repeating: 0.005, count: 128))
    let attack = SignalLevel(samples: Array(repeating: 0.1, count: 128))

    #expect(detector.process(level: quiet, sampleTime: 0, sampleRate: sampleRate) == nil)
    #expect(detector.process(level: attack, sampleTime: 100, sampleRate: sampleRate) != nil)
    #expect(detector.process(level: quiet, sampleTime: 200, sampleRate: sampleRate) == nil)
    #expect(detector.process(level: attack, sampleTime: 300, sampleRate: sampleRate) == nil)
  }

  @Test("Three monotonic same-note frames are required for acceptance")
  func temporalAcceptance() {
    let analyzer = SignalAnalyzer(
      configuration: .init(referenceA4: 440, frequencyRange: 65...2_093)
    )
    var gate = PitchAcceptanceGate(requiredConsecutiveFrames: 3)
    let samples = sine(frequency: 440)

    let first = gate.process(
      analyzer.analyze(batch(values: samples, generation: 1, sampleTime: 0))
    )
    let second = gate.process(
      analyzer.analyze(batch(values: samples, generation: 1, sampleTime: 1_024))
    )
    let third = gate.process(
      analyzer.analyze(batch(values: samples, generation: 1, sampleTime: 2_048))
    )

    #expect(first.state == .tentativePitch)
    #expect(second.state == .tentativePitch)
    #expect(third.state == .acceptedPitch)
  }

  @Test("Generation change resets pitch acceptance")
  func generationReset() {
    let analyzer = SignalAnalyzer(
      configuration: .init(referenceA4: 440, frequencyRange: 65...2_093)
    )
    var gate = PitchAcceptanceGate(requiredConsecutiveFrames: 2)
    let samples = sine(frequency: 440)

    _ = gate.process(
      analyzer.analyze(batch(values: samples, generation: 1, sampleTime: 0))
    )
    let restarted = gate.process(
      analyzer.analyze(batch(values: samples, generation: 2, sampleTime: 1_024))
    )

    #expect(restarted.state == .tentativePitch)
  }

  @Test("Instrument frequency range is converted from written to concert pitch")
  func instrumentRangeConversion() {
    let configuration = SignalAnalysisConfiguration(
      profile: .bFlatHorn,
      tuning: ReferenceTuning(a4Hertz: 442)!
    )
    let writtenLower = MusicalPitch(
      midiNote: InstrumentProfile.bFlatHorn.writtenRange.extended.lowerBound
    )
    let expectedConcertLower = writtenLower.transposed(by: -2).frequency(
      referenceA4: 442
    )

    #expect(abs(configuration.frequencyRange.lowerBound - expectedConcertLower) < 0.001)
  }

  @Test("Stability requires 500ms and distinguishes stable from varying pitch")
  func stability() {
    var stable = PitchStabilityTracker()
    stable.append(sampleTime: 0, cents: 2)
    stable.append(sampleTime: 22_050, cents: 2)
    let stableMeasurement = stable.measurement(sampleRate: sampleRate)
    #expect(stableMeasurement?.standardDeviationCents == 0)

    var varying = PitchStabilityTracker()
    varying.append(sampleTime: 0, cents: -10)
    varying.append(sampleTime: 11_025, cents: 10)
    varying.append(sampleTime: 22_050, cents: -10)
    #expect((varying.measurement(sampleRate: sampleRate)?.standardDeviationCents ?? 0) > 5)
  }

  private func sine(frequency: Double, count: Int = 2_048) -> [Float] {
    let angularStep = 2 * Double.pi * frequency / sampleRate
    return (0..<count).map { index in
      Float(0.5 * sin(angularStep * Double(index)))
    }
  }

  private func batch(
    values: [Float],
    generation: UInt64 = 1,
    sampleTime: Int64 = 0
  ) -> CapturedSamples {
    CapturedSamples(
      generation: generation,
      hostTime: 100,
      sampleTime: sampleTime,
      sampleRate: sampleRate,
      values: values
    )
  }
}
