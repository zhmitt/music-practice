import AudioEngine
import PracticeDomain
import SignalAnalysis

public struct DiagnosticFrame: Sendable {
  public let analysis: AnalysisFrame
  public let sampleRate: Double
  public let session: LongToneSession
  public let captureToAnalysisSeconds: Double?
  public let latency: CaptureAnalysisLatencySummary?
  public let measuredSeconds: Double
  public let incompleteMeasurement: Bool
  public var measurementComplete: Bool { measuredSeconds >= 60 }
}

/// The audio consumer owns the entire measurement. The UI can skip a snapshot
/// without changing hold progress or the statistics of the next snapshot.
public struct LongToneProcessor: Sendable {
  private let analyzer: SignalAnalyzer
  private var session: LongToneSession
  private var gate = PitchAcceptanceGate()
  private var windows = AnalysisWindowAccumulator()
  private var lastWindow: Int64?
  private var lastRate: Double?
  private var latency = CaptureAnalysisLatencyTracker()

  private let measureLatency: Bool
  private var firstSample: Int64?
  private var incomplete = false

  public init(target: MusicalPitch, measureLatency: Bool = false) {
    self.measureLatency = measureLatency
    self.analyzer = SignalAnalyzer()
    session = LongToneSession(target: target)
  }

  public mutating func append(_ batch: CapturedSamples, now: () -> UInt64 = AudioHostClock.now)
    -> [DiagnosticFrame]
  {
    guard batch.sampleRate.isFinite, batch.sampleRate > 0 else { return [] }
    if let generation = session.activeGeneration, batch.generation != generation { return [] }
    return windows.append(batch).map { window in
      if lastRate != window.sampleRate {
        firstSample = window.sampleTime
        latency = CaptureAnalysisLatencyTracker()
        incomplete = false
        session.stop()
        session.markAudioReady()
        session.begin(generation: window.generation, sampleRate: window.sampleRate)
        gate.reset()
      } else if let lastWindow,
        window.sampleTime != lastWindow &+ Int64(CapturedSamples.preferredCaptureFrameCount)
      {
        gate.reset()
        incomplete = true
      }
      lastRate = window.sampleRate
      lastWindow = window.sampleTime
      let frame = gate.process(analyzer.analyze(window))
      session.consume(frame, finishOnGoal: !measureLatency)
      let elapsed = AudioHostClock.elapsedSeconds(from: window.hostTime, to: now())
      let elapsedAudio =
        Double(window.sampleTime - (firstSample ?? window.sampleTime)) / window.sampleRate
      let measured = elapsedAudio - (measureLatency ? 3 : 0)
      if measured >= 0 {
        if let elapsed, window.hostTime > 0 {
          latency.append(seconds: elapsed)
        } else {
          incomplete = true
        }
      }
      return DiagnosticFrame(
        analysis: frame, sampleRate: window.sampleRate, session: session,
        captureToAnalysisSeconds: elapsed, latency: latency.summary(), measuredSeconds: measured,
        incompleteMeasurement: incomplete)
    }
  }
}

public actor DiagnosticAudioPipeline {
  private let capture: NativeAudioCapture
  private var analysisTask: Task<Void, Never>?

  public init(capture: NativeAudioCapture = NativeAudioCapture()) {
    self.capture = capture
  }

  public func start(target: MusicalPitch, measureLatency: Bool = false) async throws -> AsyncStream<
    DiagnosticFrame
  > {
    await stop()
    try Task.checkCancellation()
    try await capture.start()
    try Task.checkCancellation()
    let samples = await capture.samples()
    try Task.checkCancellation()
    let (stream, continuation) = AsyncStream.makeStream(
      of: DiagnosticFrame.self, bufferingPolicy: .bufferingNewest(128)
    )
    analysisTask = Task {
      var processor = LongToneProcessor(target: target, measureLatency: measureLatency)
      for await batch in samples {
        guard !Task.isCancelled else { break }
        for snapshot in processor.append(batch) {
          continuation.yield(snapshot)
          if (measureLatency && snapshot.measurementComplete)
            || (!measureLatency && snapshot.session.goalReached)
          {
            continuation.finish()
            return
          }
        }
      }
      continuation.finish()
    }
    return stream
  }

  public func stop() async {
    analysisTask?.cancel()
    analysisTask = nil
    await capture.stop()
  }

  public func inputRouteDescription() async -> String {
    await capture.inputRouteDescription()
  }
}
