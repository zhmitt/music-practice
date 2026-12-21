import Foundation
import PracticeDomain

public enum DiagnosticTraceRepositoryError: Error, Equatable {
  case runAlreadyStarted(UUID)
  case runNotStarted(UUID)
}

/// Incrementally persists derived measurements, including rejected and silent frames.
public actor DiagnosticTraceRepository {
  public static let defaultMaximumRecordsPerRun = 30_000

  private struct Run {
    let handle: FileHandle
    var recordCount = 0
    var truncated = false
  }

  private let directoryURL: URL
  private let maximumRecordsPerRun: Int
  private let encoder: JSONEncoder
  private var runs: [UUID: Run] = [:]

  public init(
    directoryURL: URL,
    maximumRecordsPerRun: Int = DiagnosticTraceRepository.defaultMaximumRecordsPerRun
  ) {
    self.directoryURL = directoryURL
    self.maximumRecordsPerRun = max(0, maximumRecordsPerRun)
    encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    encoder.dateEncodingStrategy = .iso8601
  }

  public func start(runID: UUID, metadata: DiagnosticTraceRecord) throws -> URL {
    guard runs[runID] == nil else {
      throw DiagnosticTraceRepositoryError.runAlreadyStarted(runID)
    }
    try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
    let url = directoryURL.appendingPathComponent("diagnostic-\(runID.uuidString).jsonl")
    // Never replace a prior run's evidence, including after repository restart.
    try encodedLines([metadata]).write(to: url, options: .withoutOverwriting)
    let handle = try FileHandle(forWritingTo: url)
    do {
      try handle.seekToEnd()
      try handle.synchronize()
    } catch {
      try? handle.close()
      throw error
    }
    runs[runID] = Run(handle: handle)
    return url
  }

  public func append(runID: UUID, records: [DiagnosticTraceRecord]) throws {
    guard var run = runs[runID] else {
      throw DiagnosticTraceRepositoryError.runNotStarted(runID)
    }
    guard !records.isEmpty, !run.truncated else { return }
    let available = maximumRecordsPerRun - run.recordCount
    let retained = Array(records.prefix(available))
    var output = retained
    let truncating = records.count > available
    if truncating {
      output.append(
        DiagnosticTraceRecord(
          event: "truncated",
          timestamp: retained.last?.timestamp ?? records[0].timestamp,
          reason:
            "Derived record limit \(maximumRecordsPerRun) reached; subsequent measurements omitted."
        ))
    }
    try run.handle.write(contentsOf: encodedLines(output))
    try run.handle.synchronize()
    run.recordCount += retained.count
    run.truncated = truncating
    runs[runID] = run
  }

  /// The terminal reason is always written, even after the measurement cap.
  public func finish(runID: UUID, record: DiagnosticTraceRecord) throws {
    guard let run = runs.removeValue(forKey: runID) else {
      throw DiagnosticTraceRepositoryError.runNotStarted(runID)
    }
    do {
      try run.handle.write(contentsOf: encodedLines([record]))
      try run.handle.synchronize()
      try run.handle.close()
    } catch {
      try? run.handle.close()
      throw error
    }
  }

  private func encodedLines(_ records: [DiagnosticTraceRecord]) throws -> Data {
    var output = Data()
    for record in records {
      output.append(try encoder.encode(record))
      output.append(0x0A)
    }
    return output
  }
}
