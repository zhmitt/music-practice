import PracticeDomain

public enum HornKind: String, Codable, CaseIterable, Sendable {
  case bFlat
  case f
  case double
}

public enum HornSide: String, Codable, CaseIterable, Sendable {
  case bFlat
  case f
}

/// Transposition specified by the score, independent of the instrument being played.
public enum HornPart: String, Codable, CaseIterable, Sendable {
  case f
  case bFlat

  public var concertToWrittenSemitones: Int {
    switch self {
    case .f: 7
    case .bFlat: 2
    }
  }
}

public struct WrittenRange: Codable, Hashable, Sendable {
  public let comfortable: ClosedRange<Int>
  public let extended: ClosedRange<Int>

  public init(comfortable: ClosedRange<Int>, extended: ClosedRange<Int>) {
    precondition(extended.lowerBound <= comfortable.lowerBound)
    precondition(extended.upperBound >= comfortable.upperBound)
    self.comfortable = comfortable
    self.extended = extended
  }

  public func contains(_ pitch: MusicalPitch, extended useExtendedRange: Bool = false) -> Bool {
    (useExtendedRange ? extended : comfortable).contains(pitch.midiNote)
  }

  fileprivate func transposed(by semitones: Int) -> WrittenRange {
    func shift(_ range: ClosedRange<Int>) -> ClosedRange<Int> {
      (range.lowerBound + semitones)...(range.upperBound + semitones)
    }
    return WrittenRange(comfortable: shift(comfortable), extended: shift(extended))
  }
}

public struct InstrumentProfile: Codable, Hashable, Sendable {
  public let hornKind: HornKind
  public let activeSide: HornSide
  public let notationSystem: NotationSystem
  public let concertToWrittenSemitones: Int
  public let writtenRange: WrittenRange

  public init(
    hornKind: HornKind,
    activeSide: HornSide,
    notationSystem: NotationSystem = .trebleClef,
    concertToWrittenSemitones: Int,
    writtenRange: WrittenRange
  ) {
    self.hornKind = hornKind
    self.activeSide = activeSide
    self.notationSystem = notationSystem
    self.concertToWrittenSemitones = concertToWrittenSemitones
    self.writtenRange = writtenRange
  }

  public func withPart(_ part: HornPart) -> InstrumentProfile {
    // Keep the sounding range used by the detector unchanged when rewriting the part.
    let shift = part.concertToWrittenSemitones - concertToWrittenSemitones
    return InstrumentProfile(
      hornKind: hornKind,
      activeSide: activeSide,
      notationSystem: notationSystem,
      concertToWrittenSemitones: part.concertToWrittenSemitones,
      writtenRange: writtenRange.transposed(by: shift)
    )
  }

  public func displayPitch(_ concertPitch: MusicalPitch, mode: PitchDisplayMode) -> MusicalPitch {
    switch mode {
    case .concert:
      concertPitch
    case .notated:
      concertPitch.transposed(by: concertToWrittenSemitones)
    }
  }
}

extension InstrumentProfile {
  public static let bFlatHorn = InstrumentProfile(
    hornKind: .bFlat,
    activeSide: .bFlat,
    concertToWrittenSemitones: HornPart.bFlat.concertToWrittenSemitones,
    writtenRange: WrittenRange(
      comfortable: MusicalPitch(.bFlat, octave: 3).midiNote...MusicalPitch(.c, octave: 5).midiNote,
      extended: MusicalPitch(.bFlat, octave: 2).midiNote...MusicalPitch(.f, octave: 6).midiNote
    )
  )

  public static let fHorn = InstrumentProfile(
    hornKind: .f,
    activeSide: .f,
    concertToWrittenSemitones: HornPart.f.concertToWrittenSemitones,
    writtenRange: WrittenRange(
      comfortable: MusicalPitch(.f, octave: 3).midiNote...MusicalPitch(.g, octave: 4).midiNote,
      extended: MusicalPitch(.f, octave: 2).midiNote...MusicalPitch(.c, octave: 6).midiNote
    )
  )

  public static func doubleHorn(activeSide: HornSide) -> InstrumentProfile {
    InstrumentProfile(
      hornKind: .double,
      activeSide: activeSide,
      concertToWrittenSemitones: HornPart.f.concertToWrittenSemitones,
      writtenRange: WrittenRange(
        comfortable: MusicalPitch(.f, octave: 3).midiNote...MusicalPitch(.c, octave: 5).midiNote,
        extended: MusicalPitch(.bFlat, octave: 2).midiNote...MusicalPitch(.f, octave: 6).midiNote
      )
    )
  }
}
