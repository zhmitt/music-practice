import AudioEngine

struct AnalysisWindowAccumulator {
  private let windowSize: Int
  private let hopSize: Int
  private var values: [Float] = []
  private var generation: UInt64?
  private var hostTime: UInt64 = 0
  private var sampleTime: Int64 = 0
  private var sampleRate: Double = 0
  private var expectedInputSampleTime: Int64?

  init(
    windowSize: Int = CapturedSamples.maximumFrameCount,
    hopSize: Int = CapturedSamples.preferredCaptureFrameCount
  ) {
    precondition(windowSize > 0)
    precondition(hopSize > 0 && hopSize <= windowSize)
    self.windowSize = windowSize
    self.hopSize = hopSize
    values.reserveCapacity(windowSize * 2)
  }

  mutating func append(_ batch: CapturedSamples) -> [CapturedSamples] {
    guard !batch.values.isEmpty else { return [] }
    if generation != batch.generation
      || sampleRate != batch.sampleRate
      || expectedInputSampleTime.map({ $0 != batch.sampleTime }) == true
    {
      reset(with: batch)
    } else if values.isEmpty {
      hostTime = batch.hostTime
      sampleTime = batch.sampleTime
    }

    values.append(contentsOf: batch.values)
    expectedInputSampleTime = batch.sampleTime + Int64(batch.values.count)
    var windows: [CapturedSamples] = []
    while values.count >= windowSize {
      windows.append(
        CapturedSamples(
          generation: batch.generation,
          hostTime: hostTime,
          sampleTime: sampleTime,
          sampleRate: batch.sampleRate,
          values: values.prefix(windowSize)
        )
      )
      values.removeFirst(hopSize)
      sampleTime += Int64(hopSize)
      hostTime = AudioHostClock.advancing(
        hostTime,
        by: Double(hopSize) / sampleRate
      )
    }
    return windows
  }

  private mutating func reset(with batch: CapturedSamples) {
    values.removeAll(keepingCapacity: true)
    generation = batch.generation
    hostTime = batch.hostTime
    sampleTime = batch.sampleTime
    sampleRate = batch.sampleRate
    expectedInputSampleTime = nil
  }
}
