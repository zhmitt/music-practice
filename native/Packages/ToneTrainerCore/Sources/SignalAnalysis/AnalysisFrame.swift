import Foundation
import PracticeDomain

public enum DetectorState: String, Codable, CaseIterable, Sendable {
  case idle
  case permissionUnavailable
  case noInputDevice
  case buffering
  case noUsableSignal
  case lowConfidence
  case tentativePitch
  case acceptedPitch
  case stableTarget
  case interrupted
  case failed
}

public struct AnalysisFrame: Codable, Hashable, Sendable {
  public let generation: UInt64
  public let hostTime: UInt64
  public let sampleTime: Int64
  public let state: DetectorState
  public let frequencyHertz: Double?
  public let concertPitch: MusicalPitch?
  public let centDeviation: Double?
  public let confidence: Double
  public let rms: Float
  public let peak: Float
  public let isClipping: Bool

  public init(
    generation: UInt64,
    hostTime: UInt64,
    sampleTime: Int64,
    state: DetectorState,
    frequencyHertz: Double? = nil,
    concertPitch: MusicalPitch? = nil,
    centDeviation: Double? = nil,
    confidence: Double = 0,
    rms: Float = 0,
    peak: Float = 0,
    isClipping: Bool = false
  ) {
    self.generation = generation
    self.hostTime = hostTime
    self.sampleTime = sampleTime
    self.state = state
    self.frequencyHertz = frequencyHertz
    self.concertPitch = concertPitch
    self.centDeviation = centDeviation
    self.confidence = min(max(confidence, 0), 1)
    self.rms = rms
    self.peak = peak
    self.isClipping = isClipping
  }
}
