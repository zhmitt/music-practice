import Foundation

public struct OnsetEvent: Sendable, Equatable {
  public let sampleTime: Int64
  public let energy: Float
}

public struct EnergyOnsetDetector: Sendable {
  public var riseRatio: Float
  public var minimumEnergy: Float
  public var minimumIntervalSeconds: Double

  private var previousRMS: Float = 0
  private var lastOnsetSampleTime: Int64?

  public init(
    riseRatio: Float = 3,
    minimumEnergy: Float = 0.02,
    minimumIntervalSeconds: Double = 0.1
  ) {
    self.riseRatio = riseRatio
    self.minimumEnergy = minimumEnergy
    self.minimumIntervalSeconds = minimumIntervalSeconds
  }

  public mutating func process(
    level: SignalLevel,
    sampleTime: Int64,
    sampleRate: Double
  ) -> OnsetEvent? {
    defer { previousRMS = level.rms }
    guard sampleRate > 0, level.rms >= minimumEnergy else { return nil }
    guard previousRMS == 0 || level.rms / previousRMS >= riseRatio else { return nil }

    if let lastOnsetSampleTime {
      let elapsed = Double(sampleTime - lastOnsetSampleTime) / sampleRate
      guard elapsed >= minimumIntervalSeconds else { return nil }
    }

    lastOnsetSampleTime = sampleTime
    return OnsetEvent(sampleTime: sampleTime, energy: level.rms)
  }
}

public struct StabilityMeasurement: Sendable, Equatable {
  public let meanCents: Double
  public let standardDeviationCents: Double
  public let durationSeconds: Double
}

public struct PitchStabilityTracker: Sendable {
  private let maximumReadings: Int
  private var readings: [(sampleTime: Int64, cents: Double)] = []

  public init(maximumReadings: Int = 256) {
    self.maximumReadings = maximumReadings
    self.readings.reserveCapacity(maximumReadings)
  }

  public mutating func append(sampleTime: Int64, cents: Double) {
    if readings.count == maximumReadings {
      readings.removeFirst()
    }
    readings.append((sampleTime, cents))
  }

  public mutating func reset() {
    readings.removeAll(keepingCapacity: true)
  }

  public func measurement(sampleRate: Double) -> StabilityMeasurement? {
    guard sampleRate > 0, let first = readings.first, let last = readings.last else {
      return nil
    }
    let duration = Double(last.sampleTime - first.sampleTime) / sampleRate
    guard duration >= 0.5 else { return nil }

    let mean = readings.reduce(0) { $0 + $1.cents } / Double(readings.count)
    let variance =
      readings.reduce(0) {
        $0 + pow($1.cents - mean, 2)
      } / Double(readings.count)
    return StabilityMeasurement(
      meanCents: mean,
      standardDeviationCents: sqrt(variance),
      durationSeconds: duration
    )
  }
}
