import PracticeDomain

public protocol AttemptRepository: Sendable {
  func save(_ attempt: PracticeAttempt) async throws
  func attempts() async throws -> [PracticeAttempt]
}

public actor InMemoryAttemptRepository: AttemptRepository {
  private var storage: [PracticeAttempt] = []

  public init() {}

  public func save(_ attempt: PracticeAttempt) {
    storage.append(attempt)
  }

  public func attempts() -> [PracticeAttempt] {
    storage
  }
}
