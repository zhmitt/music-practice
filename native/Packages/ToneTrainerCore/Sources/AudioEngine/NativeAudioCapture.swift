@preconcurrency import AVFoundation
import Foundation

#if os(macOS)
  import CoreAudio
#endif

public actor NativeAudioCapture: AudioCapturing {
  public private(set) var state: AudioCaptureState = .idle

  private var engine: AVAudioEngine
  private let permissionAuthorizer: any MicrophonePermissionAuthorizing
  private var generation: UInt64 = 0
  private var permissionRequest: UInt64 = 0
  private var continuation: AsyncStream<CapturedSamples>.Continuation?
  private var currentStream: AsyncStream<CapturedSamples>?
  private var sampleRing: RealtimeSampleRing?

  public init(
    engine: AVAudioEngine = AVAudioEngine(),
    permissionAuthorizer: any MicrophonePermissionAuthorizing =
      SystemMicrophonePermissionAuthorizer()
  ) {
    self.engine = engine
    self.permissionAuthorizer = permissionAuthorizer
  }

  public func samples() -> AsyncStream<CapturedSamples> {
    if let currentStream {
      return currentStream
    }

    let (stream, continuation) = AsyncStream.makeStream(
      of: CapturedSamples.self,
      bufferingPolicy: .bufferingNewest(8)
    )
    self.currentStream = stream
    self.continuation = continuation
    return stream
  }

  public func start() async throws {
    if case .running = state {
      return
    }

    try Task.checkCancellation()
    permissionRequest &+= 1
    let request = permissionRequest
    state = .requestingPermission
    let granted = await permissionAuthorizer.requestPermission()
    // A stop or newer start can run while the permission prompt is visible.
    guard request == permissionRequest else { throw CancellationError() }
    if Task.isCancelled {
      state = .idle
      throw CancellationError()
    }
    guard granted else {
      state = .failed(.permissionDenied)
      throw AudioCaptureFailure.permissionDenied
    }

    do {
      preparePlatformEngineForStart()
      try configurePlatformSession()
      try installTapAndStart()
    } catch let failure as AudioCaptureFailure {
      stopEngine()
      state = .failed(failure)
      throw failure
    } catch {
      stopEngine()
      state = .failed(.engineFailure)
      throw AudioCaptureFailure.engineFailure
    }
  }

  public func stop() async {
    permissionRequest &+= 1
    stopEngine()
    deactivatePlatformSession()
    state = .idle
  }

  public func inputRouteDescription() -> String {
    #if os(iOS)
      let inputs = AVAudioSession.sharedInstance().currentRoute.inputs
      return inputs.first?.portName ?? "No input"
    #elseif os(macOS)
      return Self.defaultInputDeviceName() ?? "System input"
    #else
      return "System input"
    #endif
  }

  public func interruptionBegan() {
    guard case .running = state else { return }
    stopEngine()
    state = .interrupted
  }

  public func restartAfterSystemChange() async throws {
    switch state {
    case .running, .interrupted: break
    default: return
    }
    try Task.checkCancellation()
    stopEngine()
    preparePlatformEngineForStart()
    try configurePlatformSession()
    do {
      try installTapAndStart()
    } catch let failure as AudioCaptureFailure {
      stopEngine()
      state = .failed(failure)
      throw failure
    } catch {
      stopEngine()
      state = .failed(.engineFailure)
      throw AudioCaptureFailure.engineFailure
    }
  }

  private func installTapAndStart() throws {
    let input = engine.inputNode
    let format = input.inputFormat(forBus: 0)
    guard format.sampleRate > 0, format.channelCount > 0 else {
      throw AudioCaptureFailure.noInputDevice
    }
    guard format.commonFormat == .pcmFormatFloat32, !format.isInterleaved else {
      throw AudioCaptureFailure.unsupportedFormat
    }

    generation &+= 1
    let activeGeneration = generation
    let sampleRate = format.sampleRate

    continuation?.finish()
    let (stream, continuation) = AsyncStream.makeStream(
      of: CapturedSamples.self,
      bufferingPolicy: .bufferingNewest(8)
    )
    currentStream = stream
    self.continuation = continuation
    let sampleRing = RealtimeSampleRing(generation: activeGeneration)
    self.sampleRing = sampleRing
    sampleRing.drain(into: continuation)

    input.removeTap(onBus: 0)
    input.installTap(
      onBus: 0,
      bufferSize: AVAudioFrameCount(CapturedSamples.preferredCaptureFrameCount),
      format: format
    ) { buffer, time in
      guard let channel = buffer.floatChannelData?.pointee else { return }
      let availableFrameCount = Int(buffer.frameLength)
      let frameCount = min(
        availableFrameCount,
        CapturedSamples.maximumFrameCount
      )
      let frameOffset = availableFrameCount - frameCount
      sampleRing.enqueue(
        channel: channel.advanced(by: frameOffset),
        frameCount: frameCount,
        generation: activeGeneration,
        hostTime: AudioHostClock.advancing(
          time.hostTime,
          by: Double(frameOffset) / sampleRate
        ),
        sampleTime: time.sampleTime + Int64(frameOffset),
        sampleRate: sampleRate,
      )
    }

    engine.prepare()
    do {
      try engine.start()
    } catch {
      input.removeTap(onBus: 0)
      continuation.finish()
      throw AudioCaptureFailure.engineFailure
    }

    state = .running(generation: activeGeneration)
  }

  private func stopEngine() {
    if sampleRing != nil {
      engine.inputNode.removeTap(onBus: 0)
      engine.stop()
    }
    sampleRing?.finish()
    sampleRing = nil
    continuation = nil
    currentStream = nil
  }

  private func configurePlatformSession() throws {
    #if os(iOS)
      let session = AVAudioSession.sharedInstance()
      do {
        try session.setCategory(
          .record,
          mode: .measurement,
          options: [.allowBluetoothHFP]
        )
        try session.setActive(true)
      } catch {
        throw AudioCaptureFailure.routeUnavailable
      }
    #endif
  }

  private func preparePlatformEngineForStart() {
    #if os(macOS)
      engine = AVAudioEngine()
    #endif
  }

  private func deactivatePlatformSession() {
    #if os(iOS)
      try? AVAudioSession.sharedInstance().setActive(
        false,
        options: [.notifyOthersOnDeactivation]
      )
    #endif
  }

  #if os(macOS)
    private static func defaultInputDeviceName() -> String? {
      var defaultInput = AudioDeviceID(kAudioObjectUnknown)
      var propertySize = UInt32(MemoryLayout<AudioDeviceID>.size)
      var address = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDefaultInputDevice,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
      )

      guard
        AudioObjectGetPropertyData(
          AudioObjectID(kAudioObjectSystemObject),
          &address,
          0,
          nil,
          &propertySize,
          &defaultInput
        ) == noErr,
        defaultInput != kAudioObjectUnknown
      else {
        return nil
      }

      let nameStorage = UnsafeMutableRawPointer.allocate(
        byteCount: MemoryLayout<UnsafeRawPointer?>.size,
        alignment: MemoryLayout<UnsafeRawPointer?>.alignment
      )
      defer { nameStorage.deallocate() }
      nameStorage.initializeMemory(
        as: UnsafeRawPointer?.self,
        repeating: nil,
        count: 1
      )
      propertySize = UInt32(MemoryLayout<UnsafeRawPointer?>.size)
      address = AudioObjectPropertyAddress(
        mSelector: kAudioObjectPropertyName,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain
      )

      guard
        AudioObjectGetPropertyData(
          defaultInput,
          &address,
          0,
          nil,
          &propertySize,
          nameStorage
        ) == noErr,
        let nameReference = nameStorage.load(as: UnsafeRawPointer?.self)
      else {
        return nil
      }

      return Unmanaged<CFString>.fromOpaque(nameReference)
        .takeUnretainedValue() as String
    }
  #endif
}
