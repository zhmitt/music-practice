import PracticeDomain
import SwiftUI

struct TargetNoteView: View {
  let pitch: MusicalPitch
  let presentation: NotePresentation

  var body: some View {
    VStack(spacing: 12) {
      if presentation != .notation {
        Text(pitch.label(language: .international))
          .font(.system(size: 64, weight: .medium, design: .rounded))
          .accessibilityLabel("Target note \(pitch.label(language: .international))")
      }

      if presentation != .name {
        ZStack {
          VStack(spacing: 8) {
            ForEach(0..<5, id: \.self) { _ in
              Rectangle()
                .fill(.secondary.opacity(0.45))
                .frame(height: 1)
            }
          }
          Text("●")
            .font(.system(size: 30))
            .offset(y: staffOffset)
        }
        .frame(width: 180, height: 80)
        .accessibilityHidden(true)
      }
    }
  }

  private var staffOffset: CGFloat {
    let position = pitch.midiNote - MusicalPitch(.bFlat, octave: 3).midiNote
    return CGFloat(-min(max(position, -8), 8) * 3)
  }
}
