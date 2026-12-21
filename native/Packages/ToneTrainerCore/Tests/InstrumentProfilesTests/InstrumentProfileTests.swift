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

  @Test("The default F part stays at F4 on either side of the double horn")
  func doubleHornSides() {
    let concert = MusicalPitch(.bFlat, octave: 3)
    let bFlatSide = InstrumentProfile.doubleHorn(activeSide: .bFlat)
    let fSide = InstrumentProfile.doubleHorn(activeSide: .f)

    #expect(bFlatSide.hornKind == .double)
    #expect(fSide.hornKind == .double)
    #expect(bFlatSide.activeSide != fSide.activeSide)
    #expect(bFlatSide.displayPitch(concert, mode: .notated) == MusicalPitch(.f, octave: 4))
    #expect(fSide.displayPitch(concert, mode: .notated) == MusicalPitch(.f, octave: 4))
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

  @Test(
    "Written parts transpose independently of physical horn and side",
    arguments: [
      InstrumentProfile.bFlatHorn, .fHorn,
      .doubleHorn(activeSide: .f), .doubleHorn(activeSide: .bFlat),
    ]
  )
  func writtenParts(profile: InstrumentProfile) {
    let concert = MusicalPitch(.bFlat, octave: 3)
    let f = profile.withPart(.f)
    let bFlat = profile.withPart(.bFlat)

    #expect(f.displayPitch(concert, mode: .notated) == MusicalPitch(.f, octave: 4))
    #expect(bFlat.displayPitch(concert, mode: .notated) == MusicalPitch(.c, octave: 4))
    #expect(bFlat.withPart(.f) == f)
    #expect(f.withPart(.bFlat) == bFlat)
    for changed in [f, bFlat] {
      #expect(changed.hornKind == profile.hornKind)
      #expect(changed.activeSide == profile.activeSide)
      #expect(changed.notationSystem == profile.notationSystem)
      #expect(changed.displayPitch(concert, mode: .concert) == concert)
      for range in [\WrittenRange.comfortable, \.extended] {
        let original = profile.writtenRange[keyPath: range]
        let shifted = changed.writtenRange[keyPath: range]
        let delta = changed.concertToWrittenSemitones - profile.concertToWrittenSemitones
        #expect(shifted.lowerBound == original.lowerBound + delta)
        #expect(shifted.upperBound == original.upperBound + delta)
      }
    }
  }
}
