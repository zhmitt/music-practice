import CoreText
import PracticeDomain
import SwiftUI

struct TargetNoteView: View {
  let pitch: MusicalPitch
  let presentation: NotePresentation

  var body: some View {
    let name = pitch.label(language: .german)
    let note = TrebleStaffNote(pitch)

    VStack(spacing: 12) {
      if presentation != .notation || note == nil || Self.clef == nil {
        Text(name)
          .font(.system(size: 64, weight: .medium, design: .rounded))
      }
      if presentation != .name, let note, let clef = Self.clef {
        staff(note, clef: clef)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Zielton \(name)")
  }

  private func staff(_ note: TrebleStaffNote, clef: Path) -> some View {
    // The middle line is B4 (step 4). Each staff space is 10 points high.
    let y = CGFloat(4 - note.step) * 5
    return ZStack {
      ForEach(0..<5, id: \.self) { line in
        Rectangle()
          .fill(.secondary)
          .frame(width: 180, height: 1)
          .offset(y: CGFloat(line - 2) * 10)
      }
      clef.fill().frame(width: 32, height: 76).offset(x: -64)
      ForEach(note.ledgerSteps, id: \.self) { step in
        Rectangle()
          .frame(width: 26, height: 1)
          .offset(x: 24, y: CGFloat(4 - step) * 5)
      }
      Text(note.accidental)
        .font(.system(size: 32))
        .offset(x: 3, y: y - (note.accidental == "♭" ? 4 : 0))
      Ellipse()
        .stroke(lineWidth: 3)
        .frame(width: 13, height: 7)
        .offset(x: 24, y: y)
    }
    .frame(height: 116)
  }

  // Use the glyph's actual outline so a font baseline cannot move the clef off the G line.
  // If the font lacks the symbol, all presentation modes fall back to the note name.
  private static let clef: Path? = {
    let font = CTFontCreateWithName("AppleSymbols" as CFString, 100, nil)
    let symbol = Array("𝄞".utf16)
    var glyphs = Array(repeating: CGGlyph(0), count: symbol.count)
    guard CTFontGetGlyphsForCharacters(font, symbol, &glyphs, symbol.count),
      let outline = CTFontCreatePathForGlyph(font, glyphs[0], nil)
    else { return nil }

    let bounds = outline.boundingBoxOfPath
    let scale = 76 / bounds.height
    let transform = CGAffineTransform(translationX: 16, y: 38)
      .scaledBy(x: scale, y: -scale)
      .translatedBy(x: -bounds.midX, y: -bounds.midY)
    return Path(outline).applying(transform)
  }()
}
