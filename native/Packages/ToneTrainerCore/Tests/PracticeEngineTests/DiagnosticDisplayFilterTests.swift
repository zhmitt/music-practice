import PracticeDomain
import PracticeEngine
import SignalAnalysis
import Testing

@Suite("Readable diagnostic display")
struct DiagnosticDisplayFilterTests {
  private func frame(_ frequency: Double?, midi: Int = 69) -> AnalysisFrame {
    AnalysisFrame(
      generation: 1, hostTime: 0, sampleTime: 0, state: .tentativePitch,
      frequencyHertz: frequency,
      concertPitch: frequency == nil ? nil : MusicalPitch(midiNote: midi),
      confidence: 0.96, rms: 0.4
    )
  }

  @Test("Rapid frames publish at most four times per second")
  func throttling() {
    var filter = DiagnosticDisplayFilter()
    var publications = 0
    for index in 0..<100 {
      if filter.append(frame(440), elapsedSeconds: Double(index) / 100) {
        publications += 1
      }
    }
    #expect(publications == 4)
  }

  @Test("Small pitch jitter is smoothed, octave changes are not averaged away")
  func smoothing() {
    var filter = DiagnosticDisplayFilter()
    _ = filter.append(frame(440), elapsedSeconds: 0)
    _ = filter.append(frame(444), elapsedSeconds: 0.02)
    #expect(filter.frequencyHertz! > 440 && filter.frequencyHertz! < 444)
    _ = filter.append(frame(880, midi: 81), elapsedSeconds: 0.26)
    #expect(filter.frequencyHertz == 880)
    _ = filter.append(frame(nil), elapsedSeconds: 0.52)
    #expect(filter.frequencyHertz == nil)
  }
}
