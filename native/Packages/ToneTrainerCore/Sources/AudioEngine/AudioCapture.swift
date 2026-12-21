import Foundation

public enum AudioCaptureState: Sendable, Equatable {
  case idle
  case requestingPermission
  case ready
  case running(generation: UInt64)
  case interrupted
  case failed(AudioCaptureFailure)
}

public enum AudioCaptureFailure: String, Error, Sendable {
  case permissionDenied
  case noInputDevice
  case unsupportedFormat
  case routeUnavailable
  case engineFailure
}

public struct CapturedSamples: Sendable, Equatable {
  public static let preferredCaptureFrameCount = 1_024
  public static let maximumFrameCount = 2_048

  public let generation: UInt64
  public let hostTime: UInt64
  public let sampleTime: Int64
  public let sampleRate: Double
  public let values: [Float]

  public init(
    generation: UInt64,
    hostTime: UInt64,
    sampleTime: Int64,
    sampleRate: Double,
    values: some Collection<Float>
  ) {
    self.generation = generation
    self.hostTime = hostTime
    self.sampleTime = sampleTime
    self.sampleRate = sampleRate
    self.values = Array(values.prefix(Self.maximumFrameCount))
  }
}

public protocol AudioCapturing: Actor {
  var state: AudioCaptureState { get }
  func start() async throws
  func stop() async
  func samples() -> AsyncStream<CapturedSamples>
}
