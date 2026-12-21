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
    concertToWrittenSemitones: 2,
    writtenRange: WrittenRange(
      comfortable: MusicalPitch(.bFlat, octave: 3).midiNote...MusicalPitch(.c, octave: 5).midiNote,
      extended: MusicalPitch(.bFlat, octave: 2).midiNote...MusicalPitch(.f, octave: 6).midiNote
    )
  )

  public static let fHorn = InstrumentProfile(
    hornKind: .f,
    activeSide: .f,
    concertToWrittenSemitones: 7,
    writtenRange: WrittenRange(
      comfortable: MusicalPitch(.f, octave: 3).midiNote...MusicalPitch(.g, octave: 4).midiNote,
      extended: MusicalPitch(.f, octave: 2).midiNote...MusicalPitch(.c, octave: 6).midiNote
    )
  )

  public static func doubleHorn(activeSide: HornSide) -> InstrumentProfile {
    InstrumentProfile(
      hornKind: .double,
      activeSide: activeSide,
      concertToWrittenSemitones: activeSide == .bFlat ? 2 : 7,
      writtenRange: WrittenRange(
        comfortable: MusicalPitch(.f, octave: 3).midiNote...MusicalPitch(.c, octave: 5).midiNote,
        extended: MusicalPitch(.bFlat, octave: 2).midiNote...MusicalPitch(.f, octave: 6).midiNote
      )
    )
  }
}
