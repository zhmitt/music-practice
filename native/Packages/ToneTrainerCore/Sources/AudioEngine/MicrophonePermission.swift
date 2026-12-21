import AVFoundation

public protocol MicrophonePermissionAuthorizing: Sendable {
  func requestPermission() async -> Bool
}

public struct SystemMicrophonePermissionAuthorizer: MicrophonePermissionAuthorizing {
  public init() {}

  public func requestPermission() async -> Bool {
    switch AVCaptureDevice.authorizationStatus(for: .audio) {
    case .authorized:
      true
    case .notDetermined:
      await AVCaptureDevice.requestAccess(for: .audio)
    case .denied, .restricted:
      false
    @unknown default:
      false
    }
  }
}
