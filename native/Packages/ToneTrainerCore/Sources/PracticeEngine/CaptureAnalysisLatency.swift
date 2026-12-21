public struct CaptureAnalysisLatencySummary: Sendable, Equatable {
  public let sampleCount: Int
  public let medianMilliseconds: Double
  public let p95Milliseconds: Double
  public let maximumMilliseconds: Double
  public let meetsInteractiveThreshold: Bool
}

public struct CaptureAnalysisLatencyTracker: Sendable {
  public static let p95ThresholdMilliseconds = 100.0
  public static let maximumThresholdMilliseconds = 150.0

  private let capacity: Int
  private var measurements: [Double] = []

  public init(capacity: Int = 300) {
    precondition(capacity > 0)
    self.capacity = capacity
    measurements.reserveCapacity(capacity)
  }

  public mutating func append(seconds: Double) {
    guard seconds.isFinite, seconds >= 0 else { return }
    if measurements.count == capacity {
      measurements.removeFirst()
    }
    measurements.append(seconds * 1_000)
  }

  public func summary() -> CaptureAnalysisLatencySummary? {
    guard !measurements.isEmpty else { return nil }
    let sorted = measurements.sorted()
    let median = percentile(0.5, in: sorted)
    let p95 = percentile(0.95, in: sorted)
    let maximum = sorted[sorted.count - 1]
    return CaptureAnalysisLatencySummary(
      sampleCount: sorted.count,
      medianMilliseconds: median,
      p95Milliseconds: p95,
      maximumMilliseconds: maximum,
      meetsInteractiveThreshold:
        p95 <= Self.p95ThresholdMilliseconds
        && maximum <= Self.maximumThresholdMilliseconds
    )
  }

  private func percentile(_ percentile: Double, in sorted: [Double]) -> Double {
    let index = Int((Double(sorted.count - 1) * percentile).rounded(.up))
    return sorted[index]
  }
}
