import Foundation

public struct PitchEstimate: Sendable, Equatable {
  public let frequencyHertz: Double
  public let confidence: Double
}

public struct YINPitchDetector: Sendable {
  public let threshold: Double

  public init(threshold: Double = 0.15) {
    self.threshold = threshold
  }

  public func estimate(
    samples: [Float],
    sampleRate: Double,
    frequencyRange: ClosedRange<Double>
  ) -> PitchEstimate? {
    guard samples.count >= 4, sampleRate > 0 else { return nil }

    let halfCount = samples.count / 2
    var difference = Array(repeating: 0.0, count: halfCount)
    var normalized = Array(repeating: 0.0, count: halfCount)

    for lag in 1..<halfCount {
      var sum = 0.0
      for index in 0..<(samples.count - lag) {
        let delta = Double(samples[index] - samples[index + lag])
        sum += delta * delta
      }
      difference[lag] = sum
    }

    normalized[0] = 1
    var runningSum = 0.0
    for lag in 1..<halfCount {
      runningSum += difference[lag]
      normalized[lag] =
        runningSum == 0
        ? 1
        : difference[lag] * Double(lag) / runningSum
    }

    let minimumPeriod = max(
      1,
      Int(floor(sampleRate / frequencyRange.upperBound))
    )
    let maximumPeriod = min(
      halfCount - 1,
      Int(ceil(sampleRate / frequencyRange.lowerBound))
    )
    guard minimumPeriod <= maximumPeriod else { return nil }

    var bestLag = 0
    var bestValue = 1.0
    for lag in minimumPeriod...maximumPeriod {
      let value = normalized[lag]
      if value < threshold,
        lag + 1 < halfCount,
        value <= normalized[lag + 1]
      {
        bestLag = lag
        bestValue = value
        break
      }
      if value < bestValue {
        bestLag = lag
        bestValue = value
      }
    }

    guard bestLag > 0, bestValue < 1 else { return nil }

    let refinedLag: Double
    if bestLag + 1 < halfCount {
      let previous = normalized[bestLag - 1]
      let current = normalized[bestLag]
      let next = normalized[bestLag + 1]
      let denominator = 2 * (previous - 2 * current + next)
      let adjustment = denominator == 0 ? 0 : (previous - next) / denominator
      refinedLag =
        adjustment.isFinite
        ? Double(bestLag) + adjustment
        : Double(bestLag)
    } else {
      refinedLag = Double(bestLag)
    }

    let frequency = sampleRate / refinedLag
    guard frequency.isFinite, frequencyRange.contains(frequency) else { return nil }
    return PitchEstimate(
      frequencyHertz: frequency,
      confidence: min(max(1 - bestValue, 0), 1)
    )
  }
}
