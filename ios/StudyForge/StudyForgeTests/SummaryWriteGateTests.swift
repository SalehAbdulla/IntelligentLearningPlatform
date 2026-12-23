import Foundation
import Testing
@testable import StudyForge

@Suite("Summary write gate (F03 · offline saves)")
struct SummaryWriteGateTests {

    private struct WriteRefused: Error {}

    @Test("A write the server confirms reports confirmed")
    func confirmedWrite() async throws {
        let outcome = try await SummaryWriteGate.run(deadline: .seconds(5)) { gate in
            gate.confirm()
        }

        #expect(outcome == .confirmed)
    }

    @Test("A write with no answer before the deadline reports queued instead of hanging")
    func silentWriteIsQueued() async throws {
        let outcome = try await SummaryWriteGate.run(deadline: .milliseconds(20)) { _ in }

        #expect(outcome == .queued)
    }

    @Test("A write the server refuses throws")
    func refusedWriteThrows() async {
        await #expect(throws: WriteRefused.self) {
            try await SummaryWriteGate.run(deadline: .seconds(5)) { gate in
                gate.fail(WriteRefused())
            }
        }
    }

    @Test("Only the first answer counts, so a late failure cannot undo a confirmation")
    func firstAnswerWins() async throws {
        let outcome = try await SummaryWriteGate.run(deadline: .milliseconds(20)) { gate in
            gate.confirm()
            gate.fail(WriteRefused())
            gate.queue()
        }

        #expect(outcome == .confirmed)
    }

    @Test("A confirmation that arrives later than the deadline is ignored safely")
    func lateConfirmationIsIgnored() async throws {
        let outcome = try await SummaryWriteGate.run(deadline: .milliseconds(10)) { gate in
            Task {
                try? await Task.sleep(for: .milliseconds(200))
                gate.confirm()
            }
        }

        #expect(outcome == .queued)
        try await Task.sleep(for: .milliseconds(300))
    }
}
