import AudioEngine
import SignalAnalysis

public struct DiagnosticFrame: Sendable, Equatable {
  public let analysis: AnalysisFrame
  public let sampleRate: Double
  public let stability: StabilityMeasurement?
  public let captureToAnalysisSeconds: Double?

  public init(
    analysis: AnalysisFrame,
    sampleRate: Double,
    stability: StabilityMeasurement?,
    captureToAnalysisSeconds: Double?
  ) {
    self.analysis = analysis
    self.sampleRate = sampleRate
    self.stability = stability
    self.captureToAnalysisSeconds = captureToAnalysisSeconds
  }
}

public actor DiagnosticAudioPipeline {
  private let capture: NativeAudioCapture
  private let analyzer: SignalAnalyzer
  private var analysisTask: Task<Void, Never>?

  public init(
    capture: NativeAudioCapture = NativeAudioCapture(),
    analyzer: SignalAnalyzer = SignalAnalyzer()
  ) {
    self.capture = capture
    self.analyzer = analyzer
  }

  public func start() async throws -> AsyncStream<DiagnosticFrame> {
    await stop()
    try await capture.start()
    let samples = await capture.samples()
    let (stream, continuation) = AsyncStream.makeStream(
      of: DiagnosticFrame.self,
      bufferingPolicy: .bufferingNewest(2)
    )

    analysisTask = Task { [analyzer] in
      var gate = PitchAcceptanceGate()
      var stabilityTracker = PitchStabilityTracker()
      var windowAccumulator = AnalysisWindowAccumulator()
      for await batch in samples {
        guard !Task.isCancelled else { break }
        for window in windowAccumulator.append(batch) {
          let frame = gate.process(analyzer.analyze(window))
          if frame.state == .acceptedPitch, let cents = frame.centDeviation {
            stabilityTracker.append(sampleTime: frame.sampleTime, cents: cents)
          } else if frame.state != .tentativePitch {
            stabilityTracker.reset()
          }
          continuation.yield(
            DiagnosticFrame(
              analysis: frame,
              sampleRate: window.sampleRate,
              stability: stabilityTracker.measurement(sampleRate: window.sampleRate),
              captureToAnalysisSeconds: AudioHostClock.elapsedSeconds(
                from: window.hostTime,
                to: AudioHostClock.now()
              )
            )
          )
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
