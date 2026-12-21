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

  private let capacity: Int?
  private var insertionOrder: [Double] = []
  private var sorted: [Double] = []

  /// Retain the entire run, about 22 KiB per minute at 48 kHz with 1,024-frame hops.
  public init() {
    capacity = nil
  }

  /// Opt into a rolling window for diagnostics that only need recent measurements.
  public init(capacity: Int) {
    precondition(capacity > 0)
    self.capacity = capacity
    insertionOrder.reserveCapacity(capacity)
    sorted.reserveCapacity(capacity)
  }

  public mutating func append(seconds: Double) {
    let milliseconds = seconds * 1_000
    guard milliseconds.isFinite, milliseconds >= 0 else { return }
    if let capacity {
      if insertionOrder.count == capacity {
        let oldest = insertionOrder.removeFirst()
        sorted.remove(at: lowerBound(for: oldest))
      }
      insertionOrder.append(milliseconds)
    }
    // Keep exact percentile reads constant-time, even if published with every frame.
    sorted.insert(milliseconds, at: lowerBound(for: milliseconds))
  }

  public func summary() -> CaptureAnalysisLatencySummary? {
    guard let maximum = sorted.last else { return nil }
    let median = percentile(0.5)
    let p95 = percentile(0.95)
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

  private func lowerBound(for value: Double) -> Int {
    var low = 0
    var high = sorted.count
    while low < high {
      let middle = low + (high - low) / 2
      if sorted[middle] < value {
        low = middle + 1
      } else {
        high = middle
      }
    }
    return low
  }

  private func percentile(_ percentile: Double) -> Double {
    let index = Int((Double(sorted.count - 1) * percentile).rounded(.up))
    return sorted[index]
  }
}
