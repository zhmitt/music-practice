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

  public var internationalName: String {
    switch self {
    case .c: "C"
    case .cSharp: "C♯"
    case .d: "D"
    case .eFlat: "E♭"
    case .e: "E"
    case .f: "F"
    case .fSharp: "F♯"
    case .g: "G"
    case .aFlat: "A♭"
    case .a: "A"
    case .bFlat: "B♭"
    case .b: "B"
    }
  }

  public var germanName: String {
    switch self {
    case .bFlat: "B"
    case .b: "H"
    default: internationalName
    }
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
