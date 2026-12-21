import Foundation
import SignalAnalysis

/// Presentation only: never feeds the detector, hold gate, or persisted trace.
public struct DiagnosticDisplayFilter: Sendable {
  public private(set) var frequencyHertz: Double?
  public private(set) var confidence: Double = 0
  public private(set) var rms: Float = 0
  private var midiNote: Int?
  private var lastTime: Double?
  private var lastPublication: Double?

  public init() {}

  public mutating func append(_ frame: AnalysisFrame, elapsedSeconds: Double) -> Bool {
    let delta = max(0, elapsedSeconds - (lastTime ?? elapsedSeconds))
    let alpha = lastTime == nil ? 1 : 1 - exp(-delta / 0.15)
    lastTime = elapsedSeconds
    confidence += alpha * (frame.confidence - confidence)
    rms += Float(alpha) * (frame.rms - rms)
    if let frequency = frame.frequencyHertz, frequency > 0 {
      if midiNote != frame.concertPitch?.midiNote || frequencyHertz == nil {
        frequencyHertz = frequency
      } else if let previous = frequencyHertz {
        frequencyHertz = exp(log(previous) + alpha * (log(frequency) - log(previous)))
      }
      midiNote = frame.concertPitch?.midiNote
    } else {
      frequencyHertz = nil
      midiNote = nil
    }
    guard lastPublication == nil || elapsedSeconds - lastPublication! >= 0.25 else {
      return false
    }
    lastPublication = elapsedSeconds
    return true
  }
}
