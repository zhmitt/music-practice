import Foundation
import Persistence
import PracticeDomain
import Testing

@Suite("Diagnostic derived trace persistence")
struct DiagnosticTraceRepositoryTests {
  @Test("Tentative and silent samples persist without a successful tone")
  func unsuccessfulRun() async throws {
    let directory = temporaryDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let repository = DiagnosticTraceRepository(directoryURL: directory)
    let id = UUID()
    let url = try await repository.start(
      runID: id,
      metadata: DiagnosticTraceRecord(
        event: "started", route: "Built-in microphone", instrument: "horn-bb",
        targetMIDINote: 58, referenceA4Hertz: 442
      )
    )
    try await repository.append(
      runID: id,
      records: [
        DiagnosticTraceRecord(
          event: "sample", elapsedSeconds: 0.1, generation: 2, sampleTime: 1024,
          sampleRate: 48000, state: "tentative", frequencyHertz: 466.123,
          detectedMIDINote: 70, detectedNoteCents: -1.25, targetCents: 1198.75,
          confidence: 0.32, rms: 0.03, peak: 0.1, clipping: false,
          stabilityCents: 5.2, latencyMilliseconds: 30.5, heldSeconds: 0
        ),
        DiagnosticTraceRecord(event: "sample", elapsedSeconds: 0.2, state: "noSignal", rms: 0),
      ])
    // Read while the handle is open: append has already flushed evidence.
    let live = try read(url)
    #expect(live.map(\.event) == ["started", "sample", "sample"])
    #expect(live[1].frequencyHertz == 466.123)
    #expect(live[1].targetCents == 1198.75)
    #expect(live[1].confidence == 0.32)
    #expect(live[2].frequencyHertz == nil)
    try await repository.finish(
      runID: id, record: DiagnosticTraceRecord(event: "stopped", reason: "userStop")
    )
    let stored = try read(url)
    #expect(stored.last?.reason == "userStop")
    #expect(stored.map(\.state).compactMap { $0 } == ["tentative", "noSignal"])
    let json = try String(contentsOf: url, encoding: .utf8)
    #expect(!json.contains("rawAudio"))
    #expect(!json.contains("\"samples\""))
    await #expect(throws: DiagnosticTraceRepositoryError.runNotStarted(id)) {
      try await repository.append(runID: id, records: [DiagnosticTraceRecord(event: "sample")])
    }
  }

  @Test("Concurrent run handles remain isolated and prior files are preserved")
  func isolatedRuns() async throws {
    let directory = temporaryDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let repository = DiagnosticTraceRepository(directoryURL: directory)
    let first = UUID()
    let second = UUID()
    let firstURL = try await repository.start(
      runID: first, metadata: DiagnosticTraceRecord(event: "started", generation: 1)
    )
    let secondURL = try await repository.start(
      runID: second, metadata: DiagnosticTraceRecord(event: "started", generation: 2)
    )
    try await repository.append(runID: second, records: [DiagnosticTraceRecord(event: "second")])
    try await repository.append(runID: first, records: [DiagnosticTraceRecord(event: "first")])
    await #expect(throws: DiagnosticTraceRepositoryError.runAlreadyStarted(first)) {
      try await repository.start(
        runID: first, metadata: DiagnosticTraceRecord(event: "replacement"))
    }
    try await repository.finish(runID: first, record: DiagnosticTraceRecord(event: "stopped"))
    try await repository.finish(runID: second, record: DiagnosticTraceRecord(event: "failed"))
    #expect(try read(firstURL).map(\.event) == ["started", "first", "stopped"])
    #expect(try read(secondURL).map(\.event) == ["started", "second", "failed"])
    let restarted = DiagnosticTraceRepository(directoryURL: directory)
    await #expect(throws: (any Error).self) {
      try await restarted.start(runID: first, metadata: DiagnosticTraceRecord(event: "replacement"))
    }
    #expect(try read(firstURL).map(\.event) == ["started", "first", "stopped"])
  }

  @Test("The cap is explicit, emitted once, and preserves the terminal reason")
  func boundedRun() async throws {
    let directory = temporaryDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let repository = DiagnosticTraceRepository(directoryURL: directory, maximumRecordsPerRun: 2)
    let id = UUID()
    let url = try await repository.start(
      runID: id, metadata: DiagnosticTraceRecord(event: "started"))
    try await repository.append(runID: id, records: [DiagnosticTraceRecord(event: "sample")])
    try await repository.append(
      runID: id,
      records: [
        DiagnosticTraceRecord(event: "sample"), DiagnosticTraceRecord(event: "omitted"),
      ])
    try await repository.append(runID: id, records: [DiagnosticTraceRecord(event: "alsoOmitted")])
    try await repository.finish(
      runID: id, record: DiagnosticTraceRecord(event: "stopped", reason: "interruption")
    )
    let records = try read(url)
    #expect(records.map(\.event) == ["started", "sample", "sample", "truncated", "stopped"])
    #expect(records[3].reason?.contains("2") == true)
    #expect(records.last?.reason == "interruption")
  }

  private func temporaryDirectory() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent(
      UUID().uuidString, isDirectory: true)
  }

  private func read(_ url: URL) throws -> [DiagnosticTraceRecord] {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return try Data(contentsOf: url).split(separator: 0x0A).map {
      try decoder.decode(DiagnosticTraceRecord.self, from: Data($0))
    }
  }
}
