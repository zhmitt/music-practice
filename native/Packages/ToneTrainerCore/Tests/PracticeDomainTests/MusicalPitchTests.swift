import PracticeDomain
import Testing

@Suite("Musical pitch")
struct MusicalPitchTests {
  @Test("MIDI conversion survives octave boundaries")
  func midiConversion() {
    #expect(MusicalPitch(.bFlat, octave: 4).transposed(by: 2) == MusicalPitch(.c, octave: 5))
    #expect(MusicalPitch(.c, octave: 4).transposed(by: -1) == MusicalPitch(.b, octave: 3))
  }

  @Test("German and international B names remain distinct")
  func noteNames() {
    #expect(MusicalPitch(.bFlat, octave: 4).label(language: .international) == "B♭4")
    #expect(MusicalPitch(.bFlat, octave: 4).label(language: .german) == "B4")
    #expect(MusicalPitch(.b, octave: 4).label(language: .german) == "H4")
  }

  @Test("A4 follows the selected reference tuning")
  func frequency() {
    #expect(MusicalPitch(.a, octave: 4).frequency(referenceA4: 442) == 442)
  }

  @Test("Reference tuning rejects unsupported values")
  func tuningRange() {
    #expect(ReferenceTuning(a4Hertz: 430) != nil)
    #expect(ReferenceTuning(a4Hertz: 450) != nil)
    #expect(ReferenceTuning(a4Hertz: 429.9) == nil)
    #expect(ReferenceTuning(a4Hertz: 450.1) == nil)
  }
}
