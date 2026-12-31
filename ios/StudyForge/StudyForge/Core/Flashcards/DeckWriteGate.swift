import Foundation
import Synchronization

enum DeckWriteOutcome: Equatable, Sendable {
    case confirmed
    case queued
}

final class DeckWriteGate: Sendable {

    typealias Pending = CheckedContinuation<DeckWriteOutcome, any Error>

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

    private func resume(with result: Result<DeckWriteOutcome, any Error>) {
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
        _ start: (DeckWriteGate) -> Void
    ) async throws -> DeckWriteOutcome {
        try await withCheckedThrowingContinuation(isolation: isolation) { (continuation: Pending) in
            let gate = DeckWriteGate(continuation)
            start(gate)
            Task {
                try? await Task.sleep(for: deadline)
                gate.queue()
            }
        }
    }
}
