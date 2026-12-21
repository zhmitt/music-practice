import AudioEngine
import Testing

@testable import PracticeEngine

@Suite("Analysis window accumulation")
struct AnalysisWindowAccumulatorTests {
  @Test("Two capture callbacks produce one full analysis window")
  func combinesCallbacks() {
    var accumulator = AnalysisWindowAccumulator(windowSize: 8, hopSize: 4)

    let first = accumulator.append(batch(values: [0, 1, 2, 3], hostTime: 100, sampleTime: 20))
    let second = accumulator.append(batch(values: [4, 5, 6, 7], hostTime: 200, sampleTime: 24))

    #expect(first.isEmpty)
    #expect(second.count == 1)
    #expect(second[0].values == [0, 1, 2, 3, 4, 5, 6, 7])
    #expect(second[0].hostTime == 100)
    #expect(second[0].sampleTime == 20)
  }

  @Test("Overlapping windows advance by the hop size")
  func overlapsWindows() {
    var accumulator = AnalysisWindowAccumulator(windowSize: 8, hopSize: 4)
    _ = accumulator.append(batch(values: [0, 1, 2, 3], hostTime: 100, sampleTime: 20))
    _ = accumulator.append(batch(values: [4, 5, 6, 7], hostTime: 200, sampleTime: 24))
    let windows = accumulator.append(
      batch(values: [8, 9, 10, 11], hostTime: 300, sampleTime: 28)
    )

    #expect(windows.count == 1)
    #expect(windows[0].values == [4, 5, 6, 7, 8, 9, 10, 11])
    #expect(windows[0].sampleTime == 24)
    #expect(windows[0].hostTime > 100)
  }

  @Test("A new generation discards the previous partial window")
  func rejectsStalePartialWindow() {
    var accumulator = AnalysisWindowAccumulator(windowSize: 8, hopSize: 4)
    _ = accumulator.append(batch(values: [0, 1, 2, 3], generation: 1))
    let windows = accumulator.append(
      batch(values: [4, 5, 6, 7], generation: 2)
    )

    #expect(windows.isEmpty)
  }

  @Test("A discontinuous callback discards the previous partial window")
  func rejectsDiscontinuousPartialWindow() {
    var accumulator = AnalysisWindowAccumulator(windowSize: 8, hopSize: 4)
    _ = accumulator.append(
      batch(values: [0, 1, 2, 3], sampleTime: 20)
    )
    let windows = accumulator.append(
      batch(values: [4, 5, 6, 7], sampleTime: 40)
    )

    #expect(windows.isEmpty)
  }

  private func batch(
    values: [Float],
    generation: UInt64 = 1,
    hostTime: UInt64 = 100,
    sampleTime: Int64 = 20
  ) -> CapturedSamples {
    CapturedSamples(
      generation: generation,
      hostTime: hostTime,
      sampleTime: sampleTime,
      sampleRate: 44_100,
      values: values
    )
  }
}
