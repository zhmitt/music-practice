import Foundation

/// One unsmoothed, derived diagnostic observation or lifecycle event. Never contains audio samples.
public struct DiagnosticTraceRecord: Codable, Sendable {
  public let event: String
  public let timestamp: Date
  public let elapsedSeconds: Double?
  public let generation: UInt64?
  public let sampleTime: Int64?
  public let sampleRate: Double?
  public let state: String?
  public let frequencyHertz: Double?
  public let detectedMIDINote: Int?
  public let detectedNoteCents: Double?
  public let targetCents: Double?
  public let confidence: Double?
  public let rms: Double?
  public let peak: Double?
  public let clipping: Bool?
  public let stabilityCents: Double?
  public let latencyMilliseconds: Double?
  public let heldSeconds: Double?
  public let route: String?
  public let instrument: String?
  public let targetMIDINote: Int?
  public let referenceA4Hertz: Double?
  public let reason: String?

  public init(
    event: String,
    timestamp: Date = Date(),
    elapsedSeconds: Double? = nil,
    generation: UInt64? = nil,
    sampleTime: Int64? = nil,
    sampleRate: Double? = nil,
    state: String? = nil,
    frequencyHertz: Double? = nil,
    detectedMIDINote: Int? = nil,
    detectedNoteCents: Double? = nil,
    targetCents: Double? = nil,
    confidence: Double? = nil,
    rms: Double? = nil,
    peak: Double? = nil,
    clipping: Bool? = nil,
    stabilityCents: Double? = nil,
    latencyMilliseconds: Double? = nil,
    heldSeconds: Double? = nil,
    route: String? = nil,
    instrument: String? = nil,
    targetMIDINote: Int? = nil,
    referenceA4Hertz: Double? = nil,
    reason: String? = nil
  ) {
    self.event = event
    self.timestamp = timestamp
    self.elapsedSeconds = elapsedSeconds
    self.generation = generation
    self.sampleTime = sampleTime
    self.sampleRate = sampleRate
    self.state = state
    self.frequencyHertz = frequencyHertz
    self.detectedMIDINote = detectedMIDINote
    self.detectedNoteCents = detectedNoteCents
    self.targetCents = targetCents
    self.confidence = confidence
    self.rms = rms
    self.peak = peak
    self.clipping = clipping
    self.stabilityCents = stabilityCents
    self.latencyMilliseconds = latencyMilliseconds
    self.heldSeconds = heldSeconds
    self.route = route
    self.instrument = instrument
    self.targetMIDINote = targetMIDINote
    self.referenceA4Hertz = referenceA4Hertz
    self.reason = reason
  }
}
