import Testing

@testable import AudioEngine

@Suite("Captured sample batches")
struct CapturedSamplesTests {
  @Test("Permission denial fails before the audio engine starts")
  func permissionDenial() async {
    let capture = NativeAudioCapture(
      permissionAuthorizer: DeniedMicrophonePermission()
    )

    await #expect(throws: AudioCaptureFailure.permissionDenied) {
      try await capture.start()
    }
    #expect(await capture.state == .failed(.permissionDenied))
  }

  @Test("A late permission response cannot restart a stopped capture", arguments: [false, true])
  func stoppedDuringPermission(granted: Bool) async {
    let permission = DelayedPermission()
    let capture = NativeAudioCapture(permissionAuthorizer: permission)
    let request = Task { try await capture.start() }
    await permission.waitForRequest()
    await capture.stop()
    permission.reply(granted)
    await #expect(throws: CancellationError.self) { try await request.value }
    #expect(await capture.state == .idle)
  }

  @Test("Cancelling the request prevents capture even without a separate stop")
  func cancelledPermission() async {
    let permission = DelayedPermission()
    let capture = NativeAudioCapture(permissionAuthorizer: permission)
    let request = Task { try await capture.start() }
    await permission.waitForRequest()
    request.cancel()
    permission.reply(true)
    await #expect(throws: CancellationError.self) { try await request.value }
    #expect(await capture.state == .idle)
  }

  @Test("Sample batches are bounded")
  func boundedFrameCount() {
    let values = Array(
      repeating: Float(0.25),
      count: CapturedSamples.maximumFrameCount * 2
    )

    let batch = CapturedSamples(
      generation: 7,
      hostTime: 100,
      sampleTime: 1_024,
      sampleRate: 48_000,
      values: values
    )

    #expect(batch.values.count == CapturedSamples.maximumFrameCount)
    #expect(batch.generation == 7)
    #expect(batch.sampleRate == 48_000)
  }

  @Test("Generation remains attached to every batch")
  func generationIdentity() {
    let first = CapturedSamples(
      generation: 1,
      hostTime: 100,
      sampleTime: 0,
      sampleRate: 44_100,
      values: [0, 0.5, -0.5]
    )
    let restarted = CapturedSamples(
      generation: 2,
      hostTime: 200,
      sampleTime: 1_024,
      sampleRate: 44_100,
      values: [0, 0.5, -0.5]
    )

    #expect(first.generation != restarted.generation)
  }

  @Test("A 4,800-frame tap keeps every sample and both clocks across bounded slots")
  func oversizedTap() throws {
    let ring = RealtimeSampleRing(generation: 1)
    let input = (0..<4800).map { Float($0) }
    input.withUnsafeBufferPointer {
      ring.enqueue(
        channel: $0.baseAddress!, frameCount: $0.count, generation: 1,
        hostTime: 50, sampleTime: 100, sampleRate: 48_000)
    }
    var restored: [Float] = []
    for expected in [2048, 2048, 704] {
      let batch = try #require(ring.dequeue())
      #expect(batch.values.count == expected)
      #expect(batch.sampleTime == 100 + Int64(restored.count))
      let expectedHost = AudioHostClock.advancing(50, by: Double(restored.count) / 48_000)
      #expect(batch.hostTime == expectedHost)
      restored += batch.values
    }
    #expect(restored == input)
    #expect(ring.dequeue() == nil)
  }

  @Test("A full ring drops new input without overwriting unread samples")
  func boundedRingDropsIncomingSamples() {
    let ring = RealtimeSampleRing(generation: 1, slotCount: 2, frameCapacity: 4)
    let first: [Float] = [1, 1, 1, 1]
    let second: [Float] = [2, 2, 2, 2]
    let dropped: [Float] = [3, 3, 3, 3]

    first.withUnsafeBufferPointer {
      ring.enqueue(
        channel: $0.baseAddress!,
        frameCount: $0.count,
        generation: 1,
        hostTime: 10,
        sampleTime: 0,
        sampleRate: 48_000
      )
    }
    second.withUnsafeBufferPointer {
      ring.enqueue(
        channel: $0.baseAddress!,
        frameCount: $0.count,
        generation: 1,
        hostTime: 20,
        sampleTime: 4,
        sampleRate: 48_000
      )
    }
    dropped.withUnsafeBufferPointer {
      ring.enqueue(
        channel: $0.baseAddress!,
        frameCount: $0.count,
        generation: 1,
        hostTime: 30,
        sampleTime: 8,
        sampleRate: 48_000
      )
    }

    #expect(ring.dequeue()?.values == first)
    #expect(ring.dequeue()?.values == second)
    #expect(ring.dequeue() == nil)
    ring.finish()
  }

  @Test("Ring rejects samples from a stale generation")
  func staleGenerationIsRejected() {
    let ring = RealtimeSampleRing(generation: 2, slotCount: 2, frameCapacity: 4)
    let stale: [Float] = [1, 1, 1, 1]
    stale.withUnsafeBufferPointer {
      ring.enqueue(
        channel: $0.baseAddress!,
        frameCount: $0.count,
        generation: 1,
        hostTime: 10,
        sampleTime: 0,
        sampleRate: 48_000
      )
    }

    #expect(ring.dequeue() == nil)
    ring.finish()
  }
}

private struct DeniedMicrophonePermission: MicrophonePermissionAuthorizing {
  func requestPermission() async -> Bool { false }
}

private struct DelayedPermission: MicrophonePermissionAuthorizing {
  private let requested = AsyncStream<Void>.makeStream()
  private let answer = AsyncStream<Bool>.makeStream()

  func requestPermission() async -> Bool {
    requested.continuation.yield(())
    var iterator = answer.stream.makeAsyncIterator()
    return await iterator.next() ?? false
  }

  func waitForRequest() async {
    var iterator = requested.stream.makeAsyncIterator()
    _ = await iterator.next()
  }

  func reply(_ granted: Bool) {
    answer.continuation.yield(granted)
  }
}
