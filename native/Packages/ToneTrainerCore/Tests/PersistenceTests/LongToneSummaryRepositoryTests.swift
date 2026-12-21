import Foundation
import Persistence
import PracticeDomain
import Testing

@Suite("Long Tone summary persistence")
struct LongToneSummaryRepositoryTests {
  @Test("Derived summary survives repository restart")
  func restartPersistence() async throws {
    let fixture = try Fixture()
    defer { fixture.cleanup() }
    let summary = makeSummary()

    let firstRepository = JSONLongToneSummaryRepository(fileURL: fixture.fileURL)
    try await firstRepository.save(summary)

    let restartedRepository = JSONLongToneSummaryRepository(fileURL: fixture.fileURL)
    let restored = try await restartedRepository.summaries()
    #expect(restored == [summary])
    #expect(restored.first?.rawAudioRetained == false)
  }

  @Test("Persisted schema contains no audio sample payload")
  func noRawAudio() async throws {
    let fixture = try Fixture()
    defer { fixture.cleanup() }
    let repository = JSONLongToneSummaryRepository(fileURL: fixture.fileURL)
    try await repository.save(makeSummary())

    let json = try String(contentsOf: fixture.fileURL, encoding: .utf8)
    #expect(!json.localizedCaseInsensitiveContains("samples"))
    #expect(!json.localizedCaseInsensitiveContains("rawAudio"))
    #expect(json.contains("\"schemaVersion\" : 1"))
    #expect(json.contains("\"retentionPolicy\" : \"derivedSummaryOnly\""))
  }

  @Test("Unsupported schemas are rejected explicitly")
  func unsupportedSchema() async throws {
    let fixture = try Fixture()
    defer { fixture.cleanup() }
    let repository = JSONLongToneSummaryRepository(fileURL: fixture.fileURL)
    let unsupported = makeSummary(schemaVersion: 2)
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    try encoder.encode([unsupported]).write(to: fixture.fileURL)

    await #expect(throws: LongToneSummaryRepositoryError.unsupportedSchemaVersion(2)) {
      try await repository.summaries()
    }
  }

  private func makeSummary(schemaVersion: Int = 1) -> LongToneAttemptSummary {
    LongToneAttemptSummary(
      schemaVersion: schemaVersion,
      analysisVersion: "yin-v1",
      comparisonGroupID: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
      attemptIndex: 1,
      targetConcertPitch: MusicalPitch(.bFlat, octave: 3),
      referenceA4Hertz: 442,
      instrumentContext: InstrumentContextSnapshot(
        profileID: "horn-bb",
        hornKind: "bFlat",
        activeSide: "bFlat",
        notationSystem: .trebleClef,
        concertToWrittenSemitones: 2
      ),
      startedAt: Date(timeIntervalSince1970: 100),
      endedAt: Date(timeIntervalSince1970: 103),
      completion: .completed,
      meanCentDeviation: 3,
      stabilityStandardDeviationCents: 2,
      meanConfidence: 0.9,
      analyzedFrameCount: 16,
      acceptedFrameCount: 12,
      clippingFrameCount: 0,
      acceptedEvidenceSeconds: 1.2,
      holdDurationSeconds: 2
    )
  }
}

private struct Fixture {
  let directory: URL
  let fileURL: URL

  init() throws {
    directory = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    fileURL = directory.appendingPathComponent("long-tone-summaries.json")
    try FileManager.default.createDirectory(
      at: directory,
      withIntermediateDirectories: true
    )
  }

  func cleanup() {
    try? FileManager.default.removeItem(at: directory)
  }
}
