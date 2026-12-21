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
    #expect(
      PitchClass.allCases.map(\.germanName) == [
        "C", "Cis", "D", "Es", "E", "F", "Fis", "G", "As", "A", "B", "H",
      ])
  }

  @Test("The treble staff uses letter positions and separate accidentals")
  func staffPositions() {
    let notes = PitchClass.allCases.compactMap { TrebleStaffNote(MusicalPitch($0, octave: 4)) }
    #expect(notes.map(\.step) == [-2, -2, -1, 0, 0, 1, 1, 2, 3, 3, 4, 4])
    #expect(notes.map(\.accidental) == ["", "♯", "", "♭", "", "", "♯", "", "♭", "", "♭", ""])
  }

  @Test("Ledger lines stop at the note and remote pitches fall back to a name")
  func ledgerLines() {
    #expect(TrebleStaffNote(MusicalPitch(.g, octave: 3)) == nil)
    #expect(TrebleStaffNote(MusicalPitch(.a, octave: 3))?.ledgerSteps == [-2, -4])
    #expect(TrebleStaffNote(MusicalPitch(.bFlat, octave: 3))?.ledgerSteps == [-2])
    #expect(TrebleStaffNote(MusicalPitch(.c, octave: 4))?.ledgerSteps == [-2])
    #expect(TrebleStaffNote(MusicalPitch(.d, octave: 4))?.ledgerSteps == [])
    #expect(TrebleStaffNote(MusicalPitch(.f, octave: 4))?.ledgerSteps == [])
    #expect(TrebleStaffNote(MusicalPitch(.g, octave: 5))?.ledgerSteps == [])
    #expect(TrebleStaffNote(MusicalPitch(.a, octave: 5))?.ledgerSteps == [10])
    #expect(TrebleStaffNote(MusicalPitch(.c, octave: 6))?.ledgerSteps == [10, 12])
    #expect(TrebleStaffNote(MusicalPitch(.d, octave: 6)) == nil)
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
