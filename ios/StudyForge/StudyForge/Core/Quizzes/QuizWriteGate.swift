import Foundation
import Synchronization

enum QuizWriteOutcome: Equatable, Sendable {
    case confirmed
    case queued
}

final class QuizWriteGate: Sendable {

    typealias Pending = CheckedContinuation<QuizWriteOutcome, any Error>

    private let pending: Mutex<Pending?>

    private init(_ continuation: Pending) {
        pending = Mutex(continuation)
    }

    func confirm() {
        resume(with: .success(.confirmed))
    }

    func fail(_ error: any Error) {
        resume(with: .failure(error))
    }

    func queue() {
        resume(with: .success(.queued))
    }

    private func resume(with result: Result<QuizWriteOutcome, any Error>) {
        let continuation: Pending? = pending.withLock { value in
            let current = value
            value = nil
            return current
        }
        continuation?.resume(with: result)
    }

    static func run(
        deadline: Duration,
        isolation: isolated (any Actor)? = #isolation,
        _ start: (QuizWriteGate) -> Void
    ) async throws -> QuizWriteOutcome {
        try await withCheckedThrowingContinuation(isolation: isolation) { (continuation: Pending) in
            let gate = QuizWriteGate(continuation)
            start(gate)
            Task {
                try? await Task.sleep(for: deadline)
                gate.queue()
            }
        }
    }
}
