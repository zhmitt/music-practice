import InstrumentProfiles
import PracticeDomain
import Testing

@Suite("Horn instrument profiles")
struct InstrumentProfileTests {
  @Test("Bb horn conversion preserves physical and written context")
  func bFlatHorn() {
    let profile = InstrumentProfile.bFlatHorn
    let concert = MusicalPitch(.bFlat, octave: 4)

    #expect(profile.hornKind == .bFlat)
    #expect(profile.activeSide == .bFlat)
    #expect(profile.displayPitch(concert, mode: .concert) == concert)
    #expect(profile.displayPitch(concert, mode: .notated) == MusicalPitch(.c, octave: 5))
  }

  @Test("F horn converts concert F to written C")
  func fHorn() {
    let concert = MusicalPitch(.f, octave: 4)
    #expect(
      InstrumentProfile.fHorn.displayPitch(concert, mode: .notated)
        == MusicalPitch(.c, octave: 5)
    )
  }

  @Test("Double horn side is explicit")
  func doubleHornSides() {
    let concert = MusicalPitch(.bFlat, octave: 3)
    let bFlatSide = InstrumentProfile.doubleHorn(activeSide: .bFlat)
    let fSide = InstrumentProfile.doubleHorn(activeSide: .f)

    #expect(bFlatSide.hornKind == .double)
    #expect(fSide.hornKind == .double)
    #expect(bFlatSide.activeSide != fSide.activeSide)
    #expect(
      bFlatSide.displayPitch(concert, mode: .notated)
        != fSide.displayPitch(concert, mode: .notated)
    )
  }

  @Test("Comfortable and extended ranges remain separate")
  func ranges() {
    let profile = InstrumentProfile.bFlatHorn
    let comfortable = MusicalPitch(.bFlat, octave: 3)
    let extendedOnly = MusicalPitch(.bFlat, octave: 2)

    #expect(profile.writtenRange.contains(comfortable))
    #expect(!profile.writtenRange.contains(extendedOnly))
    #expect(profile.writtenRange.contains(extendedOnly, extended: true))
  }
}
