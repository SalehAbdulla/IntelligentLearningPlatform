import Foundation
import Synchronization

enum SummaryWriteOutcome: Equatable, Sendable {
    case confirmed
    case queued
}

final class SummaryWriteGate: Sendable {

    typealias Pending = CheckedContinuation<SummaryWriteOutcome, any Error>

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

    private func resume(with result: Result<SummaryWriteOutcome, any Error>) {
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
        _ start: (SummaryWriteGate) -> Void
    ) async throws -> SummaryWriteOutcome {
        try await withCheckedThrowingContinuation(isolation: isolation) { (continuation: Pending) in
            let gate = SummaryWriteGate(continuation)
            start(gate)
            Task {
                try? await Task.sleep(for: deadline)
                gate.queue()
            }
        }
    }
}
