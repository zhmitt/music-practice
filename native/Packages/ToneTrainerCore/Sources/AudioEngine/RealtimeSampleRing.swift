import AVFoundation
import Dispatch
import Synchronization

struct RawSampleSlot {
  var generation: UInt64 = 0
  var hostTime: UInt64 = 0
  var sampleTime: Int64 = 0
  var sampleRate: Double = 0
  var frameCount: Int = 0
}

final class RealtimeSampleRing: @unchecked Sendable {
  private let acceptedGeneration: UInt64
  private let slotCount: Int
  private let frameCapacity: Int
  private let samples: UnsafeMutablePointer<Float>
  private let slots: UnsafeMutablePointer<RawSampleSlot>
  private let writeSequence = Atomic<Int>(0)
  private let readSequence = Atomic<Int>(0)
  private let isFinished = Atomic<Bool>(false)
  private let dataAvailable = DispatchSemaphore(value: 0)

  init(
    generation: UInt64,
    slotCount: Int = 8,
    frameCapacity: Int = CapturedSamples.maximumFrameCount
  ) {
    precondition(slotCount > 1)
    precondition(frameCapacity > 0)
    self.acceptedGeneration = generation
    self.slotCount = slotCount
    self.frameCapacity = frameCapacity
    self.samples = .allocate(capacity: slotCount * frameCapacity)
    self.samples.initialize(repeating: 0, count: slotCount * frameCapacity)
    self.slots = .allocate(capacity: slotCount)
    self.slots.initialize(repeating: RawSampleSlot(), count: slotCount)
  }

  deinit {
    samples.deinitialize(count: slotCount * frameCapacity)
    samples.deallocate()
    slots.deinitialize(count: slotCount)
    slots.deallocate()
  }

  /// Single-producer entry point used by the AVAudioEngine tap.
  /// It copies into preallocated memory and drops the incoming chunk if full.
  func enqueue(
    channel: UnsafePointer<Float>,
    frameCount: Int,
    generation: UInt64,
    hostTime: UInt64,
    sampleTime: Int64,
    sampleRate: Double
  ) {
    guard !isFinished.load(ordering: .relaxed) else { return }
    guard generation == acceptedGeneration else { return }

    // AVAudioEngine can deliver more than the requested tap size. Preserve
    // adjacent chunks with their original clocks instead of trimming each tap.
    guard sampleRate > 0 else { return }
    var offset = 0
    while offset < frameCount {
      let write = writeSequence.load(ordering: .relaxed)
      let read = readSequence.load(ordering: .acquiring)
      guard write - read < slotCount else { return }
      let count = min(frameCount - offset, frameCapacity)
      let slotIndex = write % slotCount
      let destination = samples.advanced(by: slotIndex * frameCapacity)
      destination.update(from: channel.advanced(by: offset), count: count)
      slots[slotIndex] = RawSampleSlot(
        generation: generation,
        hostTime: AudioHostClock.advancing(hostTime, by: Double(offset) / sampleRate),
        sampleTime: sampleTime + Int64(offset),
        sampleRate: sampleRate,
        frameCount: count
      )
      writeSequence.store(write + 1, ordering: .releasing)
      dataAvailable.signal()
      offset += count
    }
  }

  /// Single-consumer operation. Allocation happens here, never in the tap.
  func dequeue() -> CapturedSamples? {
    let read = readSequence.load(ordering: .relaxed)
    let write = writeSequence.load(ordering: .acquiring)
    guard read < write else { return nil }

    let slotIndex = read % slotCount
    let slot = slots[slotIndex]
    let source = samples.advanced(by: slotIndex * frameCapacity)
    let values = Array(UnsafeBufferPointer(start: source, count: slot.frameCount))
    readSequence.store(read + 1, ordering: .releasing)

    return CapturedSamples(
      generation: slot.generation,
      hostTime: slot.hostTime,
      sampleTime: slot.sampleTime,
      sampleRate: slot.sampleRate,
      values: values
    )
  }

  func drain(into continuation: AsyncStream<CapturedSamples>.Continuation) {
    DispatchQueue(label: "de.tonetrainer.audio.sample-drain", qos: .userInitiated)
      .async { [self] in
        while true {
          dataAvailable.wait()
          while let batch = dequeue() {
            continuation.yield(batch)
          }
          if isFinished.load(ordering: .acquiring) {
            continuation.finish()
            return
          }
        }
      }
  }

  func finish() {
    isFinished.store(true, ordering: .releasing)
    dataAvailable.signal()
  }
}
