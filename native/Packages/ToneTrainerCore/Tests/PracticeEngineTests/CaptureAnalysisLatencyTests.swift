import PracticeEngine
import Testing

@Suite("Capture-to-analysis latency")
struct CaptureAnalysisLatencyTests {
  @Test("Interactive threshold uses p95 and maximum")
  func threshold() {
    var tracker = CaptureAnalysisLatencyTracker()
    for milliseconds in [20.0, 25, 30, 35, 40, 45, 50, 55, 60, 80] {
      tracker.append(seconds: milliseconds / 1_000)
    }

    let summary = tracker.summary()
    #expect(summary?.sampleCount == 10)
    #expect(summary?.medianMilliseconds == 45)
    #expect(summary?.p95Milliseconds == 80)
    #expect(summary?.maximumMilliseconds == 80)
    #expect(summary?.meetsInteractiveThreshold == true)
  }

  @Test("An early spike still fails the maximum threshold after a minute of fast frames")
  func spike() {
    var tracker = CaptureAnalysisLatencyTracker()
    tracker.append(seconds: 0.2)
    for _ in 0..<2_820 {
      tracker.append(seconds: 0.03)
    }

    let summary = tracker.summary()
    #expect(summary?.sampleCount == 2_821)
    #expect(summary?.p95Milliseconds == 30)
    #expect(summary?.maximumMilliseconds == 200)
    #expect(summary?.meetsInteractiveThreshold == false)
  }

  @Test("Slow early frames count toward p95 even when the maximum is acceptable")
  func sustainedDelay() {
    var tracker = CaptureAnalysisLatencyTracker()
    for _ in 0..<180 {
      tracker.append(seconds: 0.12)
    }
    for _ in 0..<2_640 {
      tracker.append(seconds: 0.03)
    }

    let summary = tracker.summary()
    #expect(summary?.medianMilliseconds == 30)
    #expect(summary?.p95Milliseconds == 120)
    #expect(summary?.maximumMilliseconds == 120)
    #expect(summary?.meetsInteractiveThreshold == false)
  }

  @Test("Both interactive thresholds are inclusive")
  func thresholdBoundaries() {
    var tracker = CaptureAnalysisLatencyTracker()
    for _ in 0..<20 {
      tracker.append(seconds: 0.1)
    }
    tracker.append(seconds: 0.15)
    #expect(tracker.summary()?.meetsInteractiveThreshold == true)
  }

  @Test("An explicit capacity evicts the oldest sample and preserves duplicates")
  func rollingWindow() {
    var tracker = CaptureAnalysisLatencyTracker(capacity: 3)
    for seconds in [0.2, 0.03, 0.03, 0.01, 0.04] {
      tracker.append(seconds: seconds)
    }

    let summary = tracker.summary()
    #expect(summary?.sampleCount == 3)
    #expect(summary?.medianMilliseconds == 30)
    #expect(summary?.maximumMilliseconds == 40)
    #expect(summary?.meetsInteractiveThreshold == true)
  }

  @Test("Invalid timing samples are ignored")
  func invalidSamples() {
    var tracker = CaptureAnalysisLatencyTracker()
    tracker.append(seconds: -.infinity)
    tracker.append(seconds: -0.01)
    tracker.append(seconds: .greatestFiniteMagnitude)
    tracker.append(seconds: .nan)
    #expect(tracker.summary() == nil)
  }
}
