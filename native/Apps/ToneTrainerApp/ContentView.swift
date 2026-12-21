import InstrumentProfiles
import PracticeDomain
import SwiftUI

#if os(macOS)
  import AppKit
#endif

#if os(iOS)
  import AVFoundation
#endif

struct ContentView: View {
  @Environment(\.scenePhase) private var scenePhase
  @State private var model = DiagnosticLongToneModel()

  var body: some View {
    GeometryReader { proxy in
      let wide = proxy.size.width >= 760
      ScrollView {
        let layout =
          wide
          ? AnyLayout(HStackLayout(alignment: .top, spacing: 24))
          : AnyLayout(VStackLayout(spacing: 20))
        layout {
          targetCard
          diagnostics
        }
        .padding()
        .frame(maxWidth: .infinity)
      }
      .navigationTitle("ToneTrainer · Langer Ton")
    }
    #if os(macOS)
      .frame(minWidth: 500, idealWidth: 1020, minHeight: 540, idealHeight: 760)
    #endif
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
        model.setSuspended(.inactiveScene, false)
      case .inactive, .background:
        model.setSuspended(.inactiveScene, true)
      @unknown default:
        model.setSuspended(.inactiveScene, true)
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
          model.setSuspended(.audioInterruption, true)
        } else {
          model.setSuspended(.audioInterruption, false)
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

  private var busy: Bool { model.isListening || model.isStarting }

  private var targetCard: some View {
    VStack(spacing: 14) {
      Text("Langer Ton").font(.title2.bold())
      VStack(spacing: 10) {
        Picker("Instrument", selection: $model.hornSelection) {
          Text("B-Horn").tag(DiagnosticHornSelection.bFlat)
          Text("F-Horn").tag(DiagnosticHornSelection.f)
          Text("Doppelhorn").tag(DiagnosticHornSelection.double)
        }
        .pickerStyle(.segmented)
        .onChange(of: model.hornSelection) { model.instrumentConfigurationChanged() }

        if model.hornSelection == .double {
          Picker("Hornseite", selection: $model.doubleHornSide) {
            Text("B-Seite").tag(HornSide.bFlat)
            Text("F-Seite").tag(HornSide.f)
          }
          .pickerStyle(.segmented)
          .onChange(of: model.doubleHornSide) { model.instrumentConfigurationChanged() }
        }

        Picker("Stimme", selection: $model.part) {
          Text("Stimme in F").tag(HornPart.f)
          Text("Stimme in B").tag(HornPart.bFlat)
        }
        .pickerStyle(.segmented)
        .onChange(of: model.part) { model.instrumentConfigurationChanged() }

        Picker("Zielton", selection: $model.concertTarget) {
          ForEach(48...72, id: \.self) { midi in
            let note = MusicalPitch(midiNote: midi)
            let written = model.profile.displayPitch(note, mode: .notated)
            Text("\(written.label(language: .german)) · klingend \(note.label(language: .german))")
              .tag(note)
          }
        }
        .onChange(of: model.concertTarget) { model.instrumentConfigurationChanged() }
      }.disabled(busy)

      TargetNoteView(pitch: model.displayedTarget, presentation: model.notePresentation)
      Picker("Anzeige", selection: $model.notePresentation) {
        Text("Name").tag(NotePresentation.name)
        Text("Notenbild").tag(NotePresentation.notation)
        Text("Beides").tag(NotePresentation.hybrid)
      }.pickerStyle(.segmented)

      if model.latencyTest {
        ProgressView(value: min(60, max(0, model.measuredSeconds)), total: 60)
        Text(measurementText).font(.callout)
      } else {
        ProgressView(value: min(model.heldSeconds, 2), total: 2)
        Text(
          "Im Zielbereich ±15 ct · \(model.heldSeconds, format: .number.precision(.fractionLength(2))) / 2 s"
        )
        .monospacedDigit()
        Text(
          "Zielton erkannt · \(model.targetSeconds, format: .number.precision(.fractionLength(2))) s"
        )
        .foregroundStyle(.secondary).monospacedDigit()
      }
      ForEach(model.reviewMessages, id: \.self) { message in
        Text(message).multilineTextAlignment(.center)
      }
      if let error = model.errorMessage {
        Text(error).font(.callout).foregroundStyle(.red)
      }
      Button(buttonTitle) { model.toggleListening() }
        .buttonStyle(.borderedProminent).controlSize(.large)
      if let message = model.persistenceMessage {
        Text(message).font(.caption).foregroundStyle(.secondary)
      }
    }
    .padding(20)
    .frame(maxWidth: 520)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
  }

  private var buttonTitle: String {
    if model.isStarting { return "Abbrechen" }
    if model.isListening { return model.latencyTest ? "Messung stoppen" : "Stoppen und auswerten" }
    return model.phase == .review ? "Noch einmal spielen" : "Zuhören starten"
  }

  private var measurementText: String {
    if model.measuredSeconds < 0 { return "Die Messung startet nach 3 Sekunden Vorlauf." }
    if model.measuredSeconds < 60 {
      if !busy { return "Messung vorzeitig beendet." }
      return "Latenzmessung · \(Int(model.measuredSeconds)) / 60 s"
    }
    if model.incompleteMeasurement { return "Messlücken im Testlauf. Bitte erneut messen." }
    return model.latencySummary?.meetsInteractiveThreshold == true
      ? "60 s gemessen · Latenz innerhalb der Richtwerte."
      : "60 s gemessen · Latenz über den Richtwerten."
  }

  private var diagnostics: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("Diagnose").font(.title2.bold())
      diagnosticRow("Eingang", model.inputRoute)
      diagnosticRow("Stimmung", "A4 · 442 Hz")
      diagnosticRow("Erkennung", model.detectorState.rawValue)
      diagnosticRow("Frequenz", formattedFrequency)
      diagnosticRow("Gespielt", model.detectedNoteLabel)
      diagnosticRow("Abstand zum Ziel", formattedCents)
      diagnosticRow("Streuung", formattedStability)
      diagnosticRow(
        "Erkennungssicherheit", model.confidence.formatted(.percent.precision(.fractionLength(0))))
      diagnosticRow(
        "Pegel (RMS)", Double(model.rms).formatted(.number.precision(.fractionLength(3))))
      diagnosticRow("Übersteuert", model.isClipping ? "Ja" : "Nein")
      Divider()
      Text("Aufnahme bis Analyse").font(.headline)
      diagnosticRow("Median / p95 / max.", formattedLatency)
      if let value = model.displayLatencyMilliseconds {
        diagnosticRow("Bis zur UI-Übergabe", "\(Int(value.rounded())) ms")
      }
      Button("Latenz messen · 60 s") { model.start(measureLatency: true) }
        .buttonStyle(.bordered).disabled(busy)
      Text("3 Sekunden Vorlauf. Die Messung endet automatisch und zählt nicht als Übung.")
        .font(.caption).foregroundStyle(.secondary)
      Divider()
      Text("Anzeige geglättet · 4 Aktualisierungen/s").font(.caption)
      Text(model.traceMessage).font(.caption).foregroundStyle(.secondary)
      if let url = model.traceFileURL {
        Text(url.lastPathComponent).textSelection(.enabled).font(.caption2).foregroundStyle(
          .secondary)
        #if os(macOS)
          Button("Protokoll im Finder zeigen") {
            NSWorkspace.shared.activateFileViewerSelecting([url])
          }.buttonStyle(.link)
        #endif
      }
    }
    .padding(20)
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
    } ?? "—"
  }

  private var formattedLatency: String {
    model.latencySummary.map {
      let precision = FloatingPointFormatStyle<Double>.number
        .precision(.fractionLength(1))
      return
        "\($0.medianMilliseconds.formatted(precision)) / "
        + "\($0.p95Milliseconds.formatted(precision)) / "
        + "\($0.maximumMilliseconds.formatted(precision)) ms"
    } ?? "—"
  }
}
