//
//  StudyActivitySourceTests.swift
//  StudyForgeTests
//
//  F06 (stage 5b) — the REAL activity source: the four stores, four timestamp families, and the
//  window that decides what counts.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  Every existing suite is an existing file; `check-lane.sh` admits a NEW file under
//  `StudyForgeTests/` ("new (yours)") but flags an edit to an existing suite as OUT OF LANE.
//
//  WHY THE REAL IN-MEMORY STORES
//  -----------------------------
//  The adapter's job is to READ stores, so the test seeds the in-memory twins the app already ships
//  (`InMemoryQuizStore`, `InMemoryCoachStore`, `InMemorySummaryStore`, `InMemoryDeckStore`) rather
//  than mocking the protocols. Only the failing store is a fake, because the failure is the point.
//

import Foundation
import Testing
@testable import StudyForge

/// A store that cannot be read, so the adapter's `try?` behaviour can be observed.
private enum StoreFailure: Error { case unavailable }

private struct FailingQuizStore: QuizStore {
    func all() async throws -> [Quiz] { throw StoreFailure.unavailable }
    func quiz(id: String) async throws -> Quiz? { throw StoreFailure.unavailable }
    func add(_ quiz: Quiz) async throws { throw StoreFailure.unavailable }
    func delete(id: String) async throws { throw StoreFailure.unavailable }
}

@Suite("F06 store activity source")
struct StudyActivitySourceTests {

    /// 2001-09-09 01:46:40 UTC — a fixed day, so no expectation can drift.
    private let start = Date(timeIntervalSince1970: 1_000_000_000)

    /// The window every case asks about unless it says otherwise: a 45-minute session.
    private var window: DateInterval {
        DateInterval(start: start, end: start.addingTimeInterval(45 * 60))
    }

    private func quiz(attemptedAt date: Date) -> Quiz {
        Quiz(
            title: "Databases",
            questionType: .multipleChoice,
            questions: [],
            attempts: [QuizAttempt(createdAt: date)],
            createdAt: date
        )
    }

    private func summary(writtenAt date: Date) -> Summary {
        Summary(
            title: "Databases",
            length: .short,
            style: .bullets,
            language: .english,
            tldr: "A summary.",
            keyPoints: [],
            glossary: [],
            provenance: AIProvenance(materialId: "m1", pageNumbers: [1], confidence: .high),
            tier: .onDevice,
            createdAt: date
        )
    }

    private func deck(updatedAt date: Date) -> Deck {
        Deck(title: "Databases", createdAt: date, updatedAt: date)
    }

    private func thread(studentAt student: Date, coachAt coach: Date? = nil) -> CoachThread {
        var messages = [
            CoachMessage(role: .student, text: "What is a key?", isGrounded: true, createdAt: student),
        ]
        if let coach {
            messages.append(
                CoachMessage(role: .coach, text: "A key identifies a row.", isGrounded: true, createdAt: coach)
            )
        }
        return CoachThread(title: "Databases", messages: messages, createdAt: student, updatedAt: coach ?? student)
    }

    private func source(
        quizzes: [Quiz] = [],
        threads: [CoachThread] = [],
        summaries: [Summary] = [],
        decks: [Deck] = []
    ) -> StoreStudyActivitySource {
        StoreStudyActivitySource(
            quizzes: InMemoryQuizStore(seededWith: quizzes),
            coach: InMemoryCoachStore(threads: threads),
            summaries: InMemorySummaryStore(seededWith: summaries),
            decks: InMemoryDeckStore(seededWith: decks)
        )
    }

    // MARK: The window

    @Test("The window is inclusive at both ends")
    func windowIsInclusiveAtBothEnds() async {
        let atStart = await source(decks: [deck(updatedAt: window.start)]).latestActivity(in: window)
        #expect(atStart == window.start, "an activity exactly at the start happened inside")

        let atEnd = await source(decks: [deck(updatedAt: window.end)]).latestActivity(in: window)
        #expect(atEnd == window.end, "the session's own end is still its own time")
    }

    @Test("Activity outside the window is ignored, even by a second")
    func outsideTheWindowIsIgnored() async {
        let before = await source(decks: [deck(updatedAt: window.start.addingTimeInterval(-1))])
            .latestActivity(in: window)
        #expect(before == nil)

        let after = await source(decks: [deck(updatedAt: window.end.addingTimeInterval(1))])
            .latestActivity(in: window)
        #expect(after == nil)
    }

    // MARK: The four families

    @Test("The latest activity across the four families wins")
    func latestAcrossFamiliesWins() async {
        let attempt = start.addingTimeInterval(5 * 60)
        let question = start.addingTimeInterval(10 * 60)
        let written = start.addingTimeInterval(15 * 60)
        let reviewed = start.addingTimeInterval(20 * 60)

        let allFour = source(
            quizzes: [quiz(attemptedAt: attempt)],
            threads: [thread(studentAt: question)],
            summaries: [summary(writtenAt: written)],
            decks: [deck(updatedAt: reviewed)]
        )
        let latest = await allFour.latestActivity(in: window)
        #expect(latest == reviewed, "the deck's review is the last thing that happened")

        // Drop the deck: the summary is then the latest of what remains.
        let three = source(
            quizzes: [quiz(attemptedAt: attempt)],
            threads: [thread(studentAt: question)],
            summaries: [summary(writtenAt: written)]
        )
        let withoutDeck = await three.latestActivity(in: window)
        #expect(withoutDeck == written)
    }

    @Test("Only the student's own coach turns count, never the coach's replies")
    func coachCountsStudentTurnsOnly() async {
        let asked = start.addingTimeInterval(5 * 60)
        let replied = start.addingTimeInterval(40 * 60)
        let conversation = source(threads: [thread(studentAt: asked, coachAt: replied)])

        let latest = await conversation.latestActivity(in: window)
        #expect(latest == asked, "a coach reply is the app talking, not the student studying")
    }

    // MARK: Failures and emptiness

    @Test("A failing store contributes nothing and hides nothing")
    func failingStoreDoesNotHideTheOthers() async {
        let reviewed = start.addingTimeInterval(20 * 60)
        let mixed = StoreStudyActivitySource(
            quizzes: FailingQuizStore(),
            coach: InMemoryCoachStore(),
            summaries: InMemorySummaryStore(),
            decks: InMemoryDeckStore(seededWith: [deck(updatedAt: reviewed)])
        )

        let latest = await mixed.latestActivity(in: window)
        #expect(latest == reviewed, "the quizzes could not be read, so they say nothing — not 'nothing happened'")
    }

    @Test("Nothing recorded anywhere means no activity")
    func emptyStoresReturnNil() async {
        let latest = await source().latestActivity(in: window)
        #expect(latest == nil)
    }
}
