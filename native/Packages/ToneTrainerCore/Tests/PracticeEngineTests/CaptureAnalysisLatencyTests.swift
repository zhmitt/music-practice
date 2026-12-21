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

  @Test("A latency spike fails the maximum threshold")
  func spike() {
    var tracker = CaptureAnalysisLatencyTracker()
    for _ in 0..<19 {
      tracker.append(seconds: 0.03)
    }
    tracker.append(seconds: 0.2)

    #expect(tracker.summary()?.meetsInteractiveThreshold == false)
  }

  @Test("Invalid timing samples are ignored")
  func invalidSamples() {
    var tracker = CaptureAnalysisLatencyTracker()
    tracker.append(seconds: -.infinity)
    tracker.append(seconds: .nan)
    #expect(tracker.summary() == nil)
  }
}
