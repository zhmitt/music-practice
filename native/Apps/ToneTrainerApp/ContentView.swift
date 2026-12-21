import InstrumentProfiles
import PracticeDomain
import SwiftUI

#if os(iOS)
  import AVFoundation
#endif

struct ContentView: View {
  @Environment(\.scenePhase) private var scenePhase
  @State private var model = DiagnosticLongToneModel()

  var body: some View {
    GeometryReader { proxy in
      let wide = proxy.size.width >= 760
      Group {
        if wide {
          HStack(spacing: 32) {
            targetCard
            diagnostics
          }
        } else {
          ScrollView {
            VStack(spacing: 24) {
              targetCard
              diagnostics
            }
          }
        }
      }
      .padding()
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .navigationTitle("Long Tone Diagnostic")
    }
    .onDisappear {
      model.stop()
    }
    #if os(macOS)
      .task {
        while !Task.isCancelled {
          try? await Task.sleep(for: .seconds(1))
          await model.pollForInputRouteChange()
        }
      }
    #endif
    .onChange(of: scenePhase) { _, phase in
      switch phase {
      case .active:
        model.resumeAfterBackgroundOrInterruption()
      case .inactive, .background:
        model.suspendForBackgroundOrInterruption()
      @unknown default:
        model.suspendForBackgroundOrInterruption()
      }
    }
    #if os(iOS)
      .onReceive(
        NotificationCenter.default.publisher(
          for: AVAudioSession.interruptionNotification
        )
      ) { notification in
        guard
          let rawValue = notification.userInfo?[AVAudioSessionInterruptionTypeKey]
            as? UInt,
          let type = AVAudioSession.InterruptionType(rawValue: rawValue)
        else { return }
        if type == .began {
          model.suspendForBackgroundOrInterruption()
        } else {
          model.resumeAfterBackgroundOrInterruption()
        }
      }
      .onReceive(
        NotificationCenter.default.publisher(
          for: AVAudioSession.routeChangeNotification
        )
      ) { _ in
        model.restartAfterRouteChange()
      }
      .onReceive(
        NotificationCenter.default.publisher(
          for: AVAudioSession.mediaServicesWereResetNotification
        )
      ) { _ in
        model.restartAfterRouteChange()
      }
    #endif
  }

  private var targetCard: some View {
    VStack(spacing: 20) {
      Text("Target")
        .font(.headline)
        .foregroundStyle(.secondary)

      TargetNoteView(
        pitch: model.displayedTarget,
        presentation: model.notePresentation
      )

      Picker("Instrument", selection: $model.hornSelection) {
        Text("Bb horn").tag(DiagnosticHornSelection.bFlat)
        Text("F horn").tag(DiagnosticHornSelection.f)
        Text("Double horn").tag(DiagnosticHornSelection.double)
      }
      .pickerStyle(.segmented)
      .onChange(of: model.hornSelection) {
        model.instrumentConfigurationChanged()
      }

      if model.hornSelection == .double {
        Picker("Active side", selection: $model.doubleHornSide) {
          Text("Bb side").tag(HornSide.bFlat)
          Text("F side").tag(HornSide.f)
        }
        .pickerStyle(.segmented)
        .onChange(of: model.doubleHornSide) {
          model.instrumentConfigurationChanged()
        }
      }

      Picker("Note presentation", selection: $model.notePresentation) {
        Text("Name").tag(NotePresentation.name)
        Text("Notation").tag(NotePresentation.notation)
        Text("Hybrid").tag(NotePresentation.hybrid)
      }
      .pickerStyle(.segmented)

      ProgressView(
        value: min(model.heldSeconds, 2),
        total: 2
      )
      Text("\(model.heldSeconds, format: .number.precision(.fractionLength(1))) / 2.0 s")
        .monospacedDigit()

      Button(model.isListening ? "Stop listening" : "Start listening") {
        model.toggleListening()
      }
      .buttonStyle(.borderedProminent)

      if model.phase == .review {
        VStack(alignment: .leading, spacing: 8) {
          ForEach(model.reviewMessages, id: \.self) { message in
            Text(message)
          }
          if let persistenceMessage = model.persistenceMessage {
            Text(persistenceMessage)
              .font(.caption)
              .foregroundStyle(.secondary)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)

        Button("Repeat attempt") {
          model.repeatAttempt()
        }
        .buttonStyle(.bordered)
      }
    }
    .padding(28)
    .frame(maxWidth: 520)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
  }

  private var diagnostics: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("Live diagnostics")
        .font(.title2.weight(.semibold))

      diagnosticRow("Phase", model.phase.rawValue)
      diagnosticRow("Instrument", model.hornSelectionLabel)
      diagnosticRow("Detector", model.detectorState.rawValue)
      diagnosticRow("Input route", model.inputRoute)
      diagnosticRow("Frequency", formattedFrequency)
      diagnosticRow("Detected note", model.detectedNoteLabel)
      diagnosticRow("Cents from target", formattedCents)
      diagnosticRow("Stability", formattedStability)
      diagnosticRow("Latency median / p95 / max", formattedLatency)
      diagnosticRow(
        "Confidence",
        model.confidence.formatted(.percent.precision(.fractionLength(0)))
      )
      diagnosticRow(
        "Signal RMS",
        Double(model.rms).formatted(.number.precision(.fractionLength(3)))
      )
      diagnosticRow("Clipping", model.isClipping ? "Yes" : "No")

      Text("Display smoothed · 4 updates/s. Log contains unsmoothed measurements.")
        .font(.caption)
        .foregroundStyle(.secondary)
      Text(model.traceMessage)
        .font(.caption)
      if let url = model.traceFileURL {
        Text(url.path)
          .font(.caption2)
          .textSelection(.enabled)
      }
      if model.phase != .review, let message = model.persistenceMessage {
        Text(message).font(.caption)
      }

      if let errorMessage = model.errorMessage {
        Text(errorMessage)
          .foregroundStyle(.red)
          .font(.callout)
      }
    }
    .padding(28)
    .frame(maxWidth: 520, alignment: .leading)
    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
  }

  private func diagnosticRow(_ label: String, _ value: String) -> some View {
    HStack {
      Text(label)
        .foregroundStyle(.secondary)
      Spacer()
      Text(value)
        .monospacedDigit()
    }
  }

  private var formattedFrequency: String {
    model.frequencyHertz.map {
      "\($0.formatted(.number.precision(.fractionLength(1)))) Hz"
    } ?? "—"
  }

  private var formattedCents: String {
    model.centDeviation.map {
      "\($0.formatted(.number.sign(strategy: .always()).precision(.fractionLength(1)))) ct"
    } ?? "—"
  }

  private var formattedStability: String {
    model.stabilityCents.map {
      "± \($0.formatted(.number.precision(.fractionLength(1)))) ct"
    } ?? "Collecting…"
  }

  private var formattedLatency: String {
    model.latencySummary.map {
      let precision = FloatingPointFormatStyle<Double>.number
        .precision(.fractionLength(1))
      return
        "\($0.medianMilliseconds.formatted(precision)) / "
        + "\($0.p95Milliseconds.formatted(precision)) / "
        + "\($0.maximumMilliseconds.formatted(precision)) ms"
    } ?? "Collecting…"
  }
}
