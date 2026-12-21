import AudioEngine
import Foundation
import PracticeDomain
import SignalAnalysis

/// A contiguous run of the target note. Time on the note and time in tune
/// answer different questions. Neither clock bridges a missing observation.
private struct TargetSection: Equatable, Sendable {
  let start: Int64
  var inRangeStart: Int64?
  var duration = 0.0
  var count = 0
  var confidenceSum = 0.0
  var center = 0.0
  var squaredDistances = 0.0
  var pendingCents: Double?

  // Leave the first and final confirmed readings out of the pitch statistics.
  // Continuous timing still includes both edges of the confirmed note.
  mutating func add(
    _ cents: Double, confidence: Double, time: Int64, rate: Double,
    tolerance: Double
  ) -> Double {
    duration = Double(time - start) / rate
    count += 1
    confidenceSum += confidence
    if count > 2, let previous = pendingCents {
      let delta = previous - center
      center += delta / Double(count - 2)
      squaredDistances += delta * (previous - center)
    }
    pendingCents = cents
    guard abs(cents) <= tolerance else {
      inRangeStart = nil
      return 0
    }
    let first = inRangeStart ?? time
    inRangeStart = first
    let seconds = Double(time - first) / rate
    return seconds
  }

  var enoughEvidence: Bool { duration >= 0.5 && count >= 8 }

  var deviation: Double? {
    enoughEvidence ? sqrt(max(0, squaredDistances / Double(count - 2))) : nil
  }
}

public struct LongToneSession: Sendable, Equatable {
  public static let toleranceCents = 15.0
  public static let analysisVersion = "yin-m1-15ct"
  public let target: MusicalPitch
  public let requiredHoldSeconds: Double
  public private(set) var phase: PracticePhase = .setup
  public private(set) var activeGeneration: UInt64?
  public private(set) var latestFrame: AnalysisFrame?
  public private(set) var heldSeconds: Double = 0
  public private(set) var analyzedFrameCount = 0
  public private(set) var clippingFrameCount = 0
  public private(set) var otherPitch: MusicalPitch?
  private var previousTime: Int64?
  private var sampleRate: Double?
  private var current: TargetSection?
  private var best: TargetSection?

  public init(target: MusicalPitch, requiredHoldSeconds: Double = 2) {
    precondition(requiredHoldSeconds > 0)
    self.target = target
    self.requiredHoldSeconds = requiredHoldSeconds
  }

  public mutating func markAudioReady() {
    guard phase == .setup else { return }
    phase = .ready
  }

  public mutating func begin(generation: UInt64, sampleRate: Double) {
    guard phase == .ready, sampleRate.isFinite, sampleRate > 0 else { return }
    self = Self(target: target, requiredHoldSeconds: requiredHoldSeconds)
    activeGeneration = generation
    self.sampleRate = sampleRate
    phase = .running
  }

  public mutating func consume(_ frame: AnalysisFrame, finishOnGoal: Bool = true) {
    guard phase == .running, frame.generation == activeGeneration, let sampleRate else { return }
    // A window advances by exactly one hop in the input sample clock, independent
    // of callback scheduling. Convert to seconds only for measured durations.
    if let previousTime,
      frame.sampleTime != previousTime &+ Int64(CapturedSamples.preferredCaptureFrameCount)
    {
      endSection()
    }
    previousTime = frame.sampleTime
    latestFrame = frame
    analyzedFrameCount += 1
    if frame.isClipping { clippingFrameCount += 1 }
    guard frame.state == .acceptedPitch, !frame.isClipping,
      let pitch = frame.concertPitch, let cents = frame.centDeviation, cents.isFinite
    else {
      endSection()
      return
    }
    guard pitch == target else {
      otherPitch = pitch
      endSection()
      return
    }

    var section = current ?? TargetSection(start: frame.sampleTime)
    heldSeconds = section.add(
      cents, confidence: frame.confidence, time: frame.sampleTime,
      rate: sampleRate, tolerance: Self.toleranceCents)
    current = section
    longestHold = max(longestHold, heldSeconds)
    // The longest target section and the longest in-tune hold may be different.
    if section.duration >= (best?.duration ?? 0) {
      best = section
    }
    if finishOnGoal && heldSeconds >= requiredHoldSeconds { phase = .review }
  }

  private mutating func endSection() {
    heldSeconds = 0
    current = nil
  }

  public var stabilityCents: Double? { current?.deviation }
  public var targetDuration: Double { best?.duration ?? 0 }
  public private(set) var longestHold = 0.0
  public var goalReached: Bool { longestHold >= requiredHoldSeconds }

  public var observation: String {
    guard let best, best.enoughEvidence, let deviation = best.deviation else {
      if best == nil, let otherPitch {
        if otherPitch.pitchClass == target.pitchClass {
          return "Ich habe den Ton in einer anderen Oktave gehört."
        }
        return "Ich habe eine andere Note gehört. Probiere den Zielton noch einmal."
      }
      if clippingFrameCount > 0 {
        return "Das Signal war übersteuert. Vergrößere den Abstand zum Mikrofon."
      }
      return "Ich konnte den Zielton noch nicht lange genug hören."
    }
    if goalReached, best.start != current?.start {
      return "Du hast den Zielbereich gehalten. Wir werten den längsten Tonabschnitt aus."
    }
    let steadiness = deviation <= 5 ? "Dein Ton blieb ruhig." : "Die Tonhöhe hat geschwankt."
    if best.center > Self.toleranceCents { return steadiness + " Er lag über dem Zielton." }
    if best.center < -Self.toleranceCents { return steadiness + " Er lag unter dem Zielton." }
    return steadiness
      + (goalReached ? " Du hast den Zielbereich gehalten." : " Die Mitte lag im Zielbereich.")
  }

  public func summary(
    context: InstrumentContextSnapshot, groupID: UUID, index: Int, startedAt: Date,
    endedAt: Date, completion: AttemptCompletion
  ) -> LongToneAttemptSummary {
    LongToneAttemptSummary(
      analysisVersion: Self.analysisVersion, comparisonGroupID: groupID, attemptIndex: index,
      targetConcertPitch: target, referenceA4Hertz: ReferenceTuning.standard.a4Hertz,
      instrumentContext: context, startedAt: startedAt, endedAt: max(startedAt, endedAt),
      completion: completion,
      meanCentDeviation: best.flatMap { $0.enoughEvidence ? $0.center : nil },
      stabilityStandardDeviationCents: best?.deviation,
      meanConfidence: best.map { $0.confidenceSum / Double($0.count) } ?? 0,
      analyzedFrameCount: analyzedFrameCount, acceptedFrameCount: best?.count ?? 0,
      clippingFrameCount: clippingFrameCount, acceptedEvidenceSeconds: targetDuration,
      holdDurationSeconds: longestHold
    )
  }

  public mutating func repeatAttempt() {
    guard phase == .review, let activeGeneration, let sampleRate else { return }
    phase = .ready
    begin(generation: activeGeneration, sampleRate: sampleRate)
  }

  public mutating func stop() {
    self = Self(target: target, requiredHoldSeconds: requiredHoldSeconds)
  }
}
