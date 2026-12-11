//
//  StudyPlanSessionTransitionTests.swift
//  StudyForgeTests
//
//  F06 — permanent regression coverage for the guarded session lifecycle and for FD-11
//  (completed learning evidence must survive a scheduling operation).
//
//  These cases began life in a Windows harness while the Firestore layer was being corrected; they
//  live here so the behaviour is guarded by the repository's own suite rather than by a scratch
//  script that only one machine has.
//

import Foundation
import Testing

@testable import StudyForge

@Suite("F06 session transitions (FD-11)")
struct StudyPlanSessionTransitionTests {

    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    private func session(
        status: StudySessionStatus = .pending,
        startedAt: Date? = nil,
        storedStatus: String? = nil
    ) -> StudySession {
        StudySession(
            id: "session-1",
            subject: "CS201",
            estimatedMinutes: 45,
            scheduledAt: base,
            status: status,
            startedAt: startedAt,
            storedStatus: storedStatus
        )
    }

    // MARK: - FD-11: completed evidence is not erased by a move

    @Test("A completed session cannot be rescheduled, so its learning evidence survives")
    func completedCannotMove() throws {
        var done = session(status: .completed, startedAt: base)
        let before = done

        #expect(throws: StudySession.TransitionError.invalidTransition(from: .completed, to: .pending)) {
            try done.reschedule(to: base.addingTimeInterval(86_400))
        }

        // THE POINT OF THE RULE: nothing about the finished session changed, so whatever F07 derived
        // from it — completed minutes, adherence, the streak day — is still derivable.
        #expect(done.status == .completed)
        #expect(done.scheduledAt == before.scheduledAt)
        #expect(done.startedAt == before.startedAt)
    }

    @Test("A skipped session cannot be rescheduled either")
    func skippedCannotMove() {
        var skipped = session(status: .skipped)
        #expect(throws: StudySession.TransitionError.invalidTransition(from: .skipped, to: .pending)) {
            try skipped.reschedule(to: base.addingTimeInterval(86_400))
        }
        #expect(skipped.status == .skipped)
    }

    @Test("A pending session reschedules and clears its start")
    func pendingMoves() throws {
        var pending = session(status: .pending, startedAt: base)
        let destination = base.addingTimeInterval(86_400)
        try pending.reschedule(to: destination)
        #expect(pending.scheduledAt == destination)
        #expect(pending.startedAt == nil)
        #expect(pending.status == .pending)
    }

    // MARK: - Unsupported stored states

    @Test("An unsupported stored status refuses every transition and keeps the raw value")
    func lockedSessionRefusesEverything() {
        var locked = session(status: .pending, storedStatus: "missed")
        #expect(locked.hasUnsupportedStatus)
        #expect(!locked.isActionable)

        #expect(throws: StudySession.TransitionError.unsupportedStoredStatus("missed")) {
            try locked.start(at: base)
        }
        #expect(throws: StudySession.TransitionError.unsupportedStoredStatus("missed")) {
            try locked.markDone()
        }
        #expect(throws: StudySession.TransitionError.unsupportedStoredStatus("missed")) {
            try locked.skip()
        }
        #expect(throws: StudySession.TransitionError.unsupportedStoredStatus("missed")) {
            try locked.reschedule(to: base.addingTimeInterval(86_400))
        }
        #expect(locked.status == .pending)
        #expect(locked.persistedStatusValue == "missed")
    }

    @Test("A stored unknown status is written back unchanged while the session is untouched")
    func unknownStatusRoundTrips() {
        let locked = session(status: .pending, storedStatus: "missed")
        #expect(locked.persistedStatusValue == "missed")
    }

    @Test("A deliberate transition wins over the preserved raw value")
    func transitionBeatsPreservedValue() throws {
        var locked = session(status: .pending, storedStatus: "missed")
        // The transition itself must be refused, and once a build understands the state it writes
        // the new one; this asserts the second half of the rule directly on a known session.
        var known = session(status: .pending)
        try known.markDone()
        #expect(known.persistedStatusValue == "completed")
        #expect(throws: StudySession.TransitionError.unsupportedStoredStatus("missed")) {
            try locked.markDone()
        }
    }

    // MARK: - Student-facing copy

    @Test("Every refusal explains itself to the student")
    func refusalsAreExplained() {
        let locked = StudySession.TransitionError.unsupportedStoredStatus("missed")
        #expect(locked.studentMessage.contains("read-only"))
        #expect(locked.studentMessage.contains("missed"))

        let done = StudySession.TransitionError.invalidTransition(from: .completed, to: .pending)
        #expect(done.studentMessage.lowercased().contains("already marked done"))

        let skipped = StudySession.TransitionError.invalidTransition(from: .skipped, to: .pending)
        #expect(skipped.studentMessage.lowercased().contains("skipped"))
    }
}
