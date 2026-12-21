import Foundation

public struct SignalLevel: Sendable, Equatable {
  public let rms: Float
  public let peak: Float
  public let isClipping: Bool

  public init(samples: [Float]) {
    guard !samples.isEmpty else {
      self.rms = 0
      self.peak = 0
      self.isClipping = false
      return
    }

    var sumOfSquares = 0.0
    var peak: Float = 0
    for sample in samples {
      sumOfSquares += Double(sample) * Double(sample)
      peak = max(peak, abs(sample))
    }

    self.rms = Float(sqrt(sumOfSquares / Double(samples.count)))
    self.peak = peak
    self.isClipping = peak > 0.99
  }
}
