import Foundation

public enum PitchClass: Int, CaseIterable, Codable, Hashable, Sendable {
  case c = 0
  case cSharp
  case d
  case eFlat
  case e
  case f
  case fSharp
  case g
  case aFlat
  case a
  case bFlat
  case b

  fileprivate var spelling: (letter: String, stepFromC: Int, accidental: String) {
    switch self {
    case .c: ("C", 0, "")
    case .cSharp: ("C", 0, "♯")
    case .d: ("D", 1, "")
    case .eFlat: ("E", 2, "♭")
    case .e: ("E", 2, "")
    case .f: ("F", 3, "")
    case .fSharp: ("F", 3, "♯")
    case .g: ("G", 4, "")
    case .aFlat: ("A", 5, "♭")
    case .a: ("A", 5, "")
    case .bFlat: ("B", 6, "♭")
    case .b: ("B", 6, "")
    }
  }

  public var internationalName: String {
    spelling.letter + spelling.accidental
  }

  public var germanName: String {
    switch self {
    case .cSharp: "Cis"
    case .eFlat: "Es"
    case .fSharp: "Fis"
    case .aFlat: "As"
    case .bFlat: "B"
    case .b: "H"
    default: internationalName
    }
  }
}

/// One line or space per step, with E4 on the bottom line and F5 on the top.
public struct TrebleStaffNote: Equatable, Sendable {
  public let step: Int
  public let accidental: String

  public init?(_ pitch: MusicalPitch) {
    let spelling = pitch.pitchClass.spelling
    let step = (pitch.octave - 4) * 7 + spelling.stepFromC - 2
    // The compact target staff has room for two ledger lines on either side.
    guard (-4...12).contains(step) else { return nil }
    self.step = step
    self.accidental = spelling.accidental
  }

  public var ledgerSteps: [Int] {
    if step < 0 {
      return Array(stride(from: -2, through: step, by: -2))
    }
    return Array(stride(from: 10, through: step, by: 2))
  }
}

public struct MusicalPitch: Codable, Hashable, Sendable {
  public let pitchClass: PitchClass
  public let octave: Int

  public init(_ pitchClass: PitchClass, octave: Int) {
    self.pitchClass = pitchClass
    self.octave = octave
  }

  public var midiNote: Int {
    (octave + 1) * 12 + pitchClass.rawValue
  }

  public init(midiNote: Int) {
    let normalizedClass = ((midiNote % 12) + 12) % 12
    self.pitchClass = PitchClass(rawValue: normalizedClass) ?? .c
    self.octave = Int(floor(Double(midiNote) / 12.0)) - 1
  }

  public func transposed(by semitones: Int) -> MusicalPitch {
    MusicalPitch(midiNote: midiNote + semitones)
  }

  public func frequency(referenceA4: Double = 442) -> Double {
    referenceA4 * pow(2, Double(midiNote - 69) / 12)
  }

  public func label(language: NoteNameLanguage, includeOctave: Bool = true) -> String {
    let name =
      switch language {
      case .international: pitchClass.internationalName
      case .german: pitchClass.germanName
      }
    return includeOctave ? "\(name)\(octave)" : name
  }
}

public enum NoteNameLanguage: String, Codable, CaseIterable, Sendable {
  case international
  case german
}

public enum PitchDisplayMode: String, Codable, CaseIterable, Sendable {
  case concert
  case notated
}

public struct ReferenceTuning: Codable, Hashable, Sendable {
  public static let supportedRange = 430.0...450.0
  public static let standard = ReferenceTuning(a4Hertz: 442)!

  public let a4Hertz: Double

  public init?(a4Hertz: Double) {
    guard Self.supportedRange.contains(a4Hertz) else { return nil }
    self.a4Hertz = a4Hertz
  }
}
