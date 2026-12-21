import Foundation
import PracticeDomain

public protocol LongToneSummaryRepository: Sendable {
  func save(_ summary: LongToneAttemptSummary) async throws
  func summaries() async throws -> [LongToneAttemptSummary]
}

public enum LongToneSummaryRepositoryError: Error, Equatable {
  case unsupportedSchemaVersion(Int)
}

public actor JSONLongToneSummaryRepository: LongToneSummaryRepository {
  private let fileURL: URL
  private let encoder: JSONEncoder
  private let decoder: JSONDecoder

  public init(fileURL: URL) {
    self.fileURL = fileURL
    self.encoder = JSONEncoder()
    self.decoder = JSONDecoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    encoder.dateEncodingStrategy = .iso8601
    decoder.dateDecodingStrategy = .iso8601
  }

  public func save(_ summary: LongToneAttemptSummary) throws {
    var stored = try read()
    if let index = stored.firstIndex(where: { $0.id == summary.id }) {
      stored[index] = summary
    } else {
      stored.append(summary)
    }
    stored.sort { $0.startedAt < $1.startedAt }

    try FileManager.default.createDirectory(
      at: fileURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    try encoder.encode(stored).write(to: fileURL, options: .atomic)
  }

  public func summaries() throws -> [LongToneAttemptSummary] {
    try read()
  }

  private func read() throws -> [LongToneAttemptSummary] {
    guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
    let summaries = try decoder.decode(
      [LongToneAttemptSummary].self,
      from: Data(contentsOf: fileURL)
    )
    if let unsupported = summaries.first(where: {
      $0.schemaVersion != LongToneAttemptSummary.currentSchemaVersion
    }) {
      throw LongToneSummaryRepositoryError.unsupportedSchemaVersion(
        unsupported.schemaVersion
      )
    }
    return summaries
  }
}
