//
//  ProgressSnapshotTests.swift
//  StudyForgeTests
//
//  Tests for how the snapshot is assembled from the student's artefacts.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress snapshot")
struct ProgressSnapshotTests {

    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func card(interval: Int, dueAt: Date? = nil, reps: Int = 3, lapses: Int = 0) -> Flashcard {
        Flashcard(
            front: "f", back: "b",
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high),
            sr: SpacedRepetitionState(interval: interval, dueAt: dueAt ?? now, reps: reps, lapses: lapses)
        )
    }

    private func question(id: String, topic: String) -> QuizQuestion {
        QuizQuestion(id: id, stem: "s", options: ["a", "b", "c", "d"], correctOptionIndex: 0,
                     explanation: "e", topic: topic,
                     provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high))
    }

    @Test("An empty input produces an empty snapshot")
    func emptyInput() {
        let snapshot = ProgressCalculator.snapshot(ProgressInput(now: now))
        #expect(snapshot.hasData == false)
        #expect(snapshot.masteryPercent == 0)
        #expect(snapshot.streakDays == 0)
    }

    // MARK: Active recall

    @Test("Active recall counts only cards that have been reviewed, and pools their lapses")
    func recallCounts() {
        let deck = Deck(title: "D", cards: [
            card(interval: 12, reps: 3, lapses: 2),
            card(interval: 2, reps: 1),
            // Never reviewed: no recall history, so it must not be counted as recalled. It still
            // counts towards the deck's total, which is a different question.
            card(interval: 0, reps: 0),
        ])

        let snapshot = ProgressCalculator.snapshot(ProgressInput(decks: [deck], now: now))

        #expect(snapshot.cardsTotal == 3)
        #expect(snapshot.cardsRecalled == 2)
        #expect(snapshot.cardLapses == 2)
    }

    @Test("Recalled cards and lapses are pooled across every deck")
    func recallPoolsAcrossDecks() {
        let reviewed = Deck(title: "Reviewed", cards: [card(interval: 5, reps: 1, lapses: 1)])
        let mixed = Deck(title: "Mixed", cards: [
            card(interval: 9, reps: 2, lapses: 3),
            card(interval: 0, reps: 0),
        ])

        let snapshot = ProgressCalculator.snapshot(ProgressInput(decks: [reviewed, mixed], now: now))

        #expect(snapshot.cardsRecalled == 2)
        #expect(snapshot.cardLapses == 4)
    }

    @Test("No card is recalled and nothing is forgotten when there are no decks")
    func recallEmpty() {
        let snapshot = ProgressCalculator.snapshot(ProgressInput(now: now))
        #expect(snapshot.cardsRecalled == 0)
        #expect(snapshot.cardLapses == 0)
    }

    @Test("Cards past the mastered interval count as mastered")
    func cardCounts() {
        let deck = Deck(title: "D", cards: [
            card(interval: 60),
            card(interval: 45),
            card(interval: 6),
        ])
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(materials: [Material(title: "m", source: .text, text: "x")], decks: [deck], now: now)
        )
        #expect(snapshot.cardsTotal == 3)
        #expect(snapshot.cardsMastered == 2)
        #expect(snapshot.hasData)
    }

    @Test("Cards at or past their due date count as due, ones scheduled ahead do not")
    func dueCardCount() {
        let yesterday = now.addingTimeInterval(-60 * 60 * 24)
        let tomorrow = now.addingTimeInterval(60 * 60 * 24)

        let deck = Deck(title: "D", cards: [
            card(interval: 6, dueAt: yesterday),   // overdue
            card(interval: 0, dueAt: now),         // due this instant — still due
            card(interval: 30, dueAt: tomorrow),   // scheduled ahead
        ])

        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(materials: [Material(title: "m", source: .text, text: "x")], decks: [deck], now: now)
        )

        #expect(snapshot.cardsDue == 2, "overdue and due-now, from the injected now")
        #expect(snapshot.cardsTotal == 3, "the scheduled-ahead card is still a card")
    }

    @Test("A deck whose cards are all scheduled ahead has nothing due")
    func nothingDueYet() {
        let tomorrow = now.addingTimeInterval(60 * 60 * 24)
        let deck = Deck(title: "D", cards: [
            card(interval: 30, dueAt: tomorrow),
            card(interval: 60, dueAt: tomorrow),
        ])

        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(materials: [Material(title: "m", source: .text, text: "x")], decks: [deck], now: now)
        )

        #expect(snapshot.cardsTotal == 2)
        #expect(snapshot.cardsDue == 0, "a genuine zero, not a missing answer")
    }

    @Test("Topic mastery groups answered questions and sorts weakest first")
    func topicMastery() {
        let quiz = Quiz(
            title: "Q",
            questionType: .mixed,
            questions: [question(id: "a", topic: "keys"), question(id: "b", topic: "keys"),
                        question(id: "c", topic: "joins")],
            attempts: [
                QuizAttempt(responses: [
                    QuizResponse(questionId: "a", selectedOptionIndex: 0, isCorrect: true),
                    QuizResponse(questionId: "b", selectedOptionIndex: 1, isCorrect: false),
                    QuizResponse(questionId: "c", selectedOptionIndex: 2, isCorrect: false),
                ])
            ]
        )
        let snapshot = ProgressCalculator.snapshot(ProgressInput(quizzes: [quiz], now: now))

        #expect(snapshot.topics.first?.topic == "joins", "weakest first")
        #expect(snapshot.topics.first { $0.topic == "keys" }?.correct == 1)
        #expect(snapshot.topics.first { $0.topic == "keys" }?.total == 2)
        #expect(snapshot.weakTopics.map(\.topic) == ["joins", "keys"])
    }

    @Test("A topic answered correctly every time is not flagged as weak")
    func strongTopicIsNotWeak() {
        let quiz = Quiz(
            title: "Q",
            questionType: .mixed,
            questions: [question(id: "a", topic: "keys")],
            attempts: [QuizAttempt(responses: [QuizResponse(questionId: "a", selectedOptionIndex: 0, isCorrect: true)])]
        )
        let snapshot = ProgressCalculator.snapshot(ProgressInput(quizzes: [quiz], now: now))
        #expect(snapshot.weakTopics.isEmpty)
    }

    /// A quiz can be RETAKEN, so the same question is answered in more than one attempt. Building
    /// the per-question map with `uniqueKeysWithValues:` trapped on the second answer
    /// ("Duplicate values for key: …"), which crashed the Progress tab for anyone who retook a quiz.
    /// This is the regression test: wrong first, right second.
    @Test("A question answered in two attempts counts once, by the latest answer")
    func retakeCountsLatestAnswer() {
        let quiz = Quiz(
            title: "Q",
            questionType: .mixed,
            questions: [question(id: "a", topic: "keys")],
            attempts: [
                QuizAttempt(
                    responses: [QuizResponse(questionId: "a", selectedOptionIndex: 1, isCorrect: false)],
                    createdAt: now.addingTimeInterval(-3600)
                ),
                QuizAttempt(
                    responses: [QuizResponse(questionId: "a", selectedOptionIndex: 0, isCorrect: true)],
                    createdAt: now
                ),
            ]
        )

        let mastery = ProgressCalculator.topicMastery([quiz])

        #expect(mastery.count == 1)
        #expect(mastery.first?.total == 1, "one question, counted once — not once per attempt")
        #expect(mastery.first?.correct == 1, "the retake's answer is the one that counts")
        #expect(mastery.first?.mastery == 1)
    }

    /// The same rule the other way round, with the attempts stored NEWEST FIRST: the sort — not the
    /// order the array happens to be in — is what decides which answer is "latest".
    @Test("A retake that goes the other way counts the later wrong answer")
    func retakeCountsLaterWrongAnswer() {
        let quiz = Quiz(
            title: "Q",
            questionType: .mixed,
            questions: [question(id: "a", topic: "keys")],
            attempts: [
                QuizAttempt(
                    responses: [QuizResponse(questionId: "a", selectedOptionIndex: 1, isCorrect: false)],
                    createdAt: now
                ),
                QuizAttempt(
                    responses: [QuizResponse(questionId: "a", selectedOptionIndex: 0, isCorrect: true)],
                    createdAt: now.addingTimeInterval(-3600)
                ),
            ]
        )

        let mastery = ProgressCalculator.topicMastery([quiz])

        #expect(mastery.count == 1)
        #expect(mastery.first?.total == 1)
        #expect(mastery.first?.correct == 0, "the later attempt is wrong, so the question is wrong")
        #expect(mastery.first?.mastery == 0)
    }

    @Test("Subject progress comes from the plan and counts completed sessions")
    func subjectProgress() {
        let plan = StudyPlan(
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 4, intensity: .balanced),
            sessions: [
                StudySession(subject: "Maths", estimatedMinutes: 45, scheduledAt: now, status: .completed),
                StudySession(subject: "Maths", estimatedMinutes: 45, scheduledAt: now, status: .pending),
            ]
        )
        let snapshot = ProgressCalculator.snapshot(ProgressInput(plan: plan, now: now))

        #expect(snapshot.subjects.count == 1)
        #expect(snapshot.subjects.first?.completedSessions == 1)
        #expect(snapshot.subjects.first?.totalSessions == 2)
        #expect(snapshot.subjects.first?.percent == 50)
    }

    @Test("A goal is only reported when one was set")
    func goalFraction() {
        let withoutGoal = ProgressCalculator.snapshot(ProgressInput(now: now))
        #expect(withoutGoal.goalFraction == nil)

        let withGoal = ProgressCalculator.snapshot(
            ProgressInput(
                plan: StudyPlan(
                    input: StudyPlanInput(subjects: ["M"], weeklyHours: 2, intensity: .balanced),
                    sessions: [StudySession(subject: "M", estimatedMinutes: 60,
                                            scheduledAt: now, status: .completed)]
                ),
                weeklyGoalHours: 2,
                now: now
            )
        )
        #expect(withGoal.goalFraction != nil)
    }

    // MARK: Per-subject split (A)

    /// A plan holding exactly these sessions, all under one subject.
    private func plan(_ sessions: [StudySession]) -> StudyPlan {
        StudyPlan(
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 4, intensity: .balanced),
            sessions: sessions
        )
    }

    private func session(
        _ status: StudySessionStatus,
        at date: Date,
        subject: String = "Maths",
        minutes: Int = 45
    ) -> StudySession {
        StudySession(subject: subject, estimatedMinutes: minutes, scheduledAt: date, status: status)
    }

    @Test("A subject row splits its sessions by the same four buckets as the plan ring")
    func subjectSplit() {
        let past = now.addingTimeInterval(-60 * 60 * 24)
        let future = now.addingTimeInterval(60 * 60 * 24)

        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                plan: plan(
                    Array(repeating: session(.completed, at: past), count: 4) +
                    Array(repeating: session(.skipped, at: past), count: 1) +
                    Array(repeating: session(.pending, at: past), count: 2) +
                    Array(repeating: session(.pending, at: future), count: 3)
                ),
                now: now
            )
        )

        let subject = snapshot.subjects.first
        #expect(subject?.doneSessions == 4)
        #expect(subject?.skippedSessions == 1)
        #expect(subject?.missedSessions == 2)
        #expect(subject?.upcomingSessions == 3)

        // The existing percent and the row's four counts describe the same sessions.
        #expect(subject?.totalSessions == 10)
        #expect(subject?.percent == 40)
        #expect(
            (subject?.doneSessions ?? 0) + (subject?.skippedSessions ?? 0)
                + (subject?.missedSessions ?? 0) + (subject?.upcomingSessions ?? 0)
                == subject?.totalSessions
        )
    }

    @Test("A skipped session is counted as skipped, never folded into missed")
    func skippedIsNotMissed() {
        // Both sit in the past, so a naive "pending and overdue" reading would count both as missed.
        let past = now.addingTimeInterval(-60 * 60 * 24)
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                plan: plan([
                    session(.skipped, at: past),
                    session(.pending, at: past),
                ]),
                now: now
            )
        )

        #expect(snapshot.subjects.first?.skippedSessions == 1, "the student chose to skip this one")
        #expect(snapshot.subjects.first?.missedSessions == 1, "this one was never touched")
    }

    @Test("One subject's counts do not leak into another's")
    func subjectSplitIsPerSubject() {
        let past = now.addingTimeInterval(-60 * 60 * 24)
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                plan: StudyPlan(
                    input: StudyPlanInput(
                        subjects: ["Maths", "English"], weeklyHours: 4, intensity: .balanced
                    ),
                    sessions: [
                        session(.completed, at: past, subject: "Maths"),
                        session(.skipped, at: past, subject: "English"),
                    ]
                ),
                now: now
            )
        )

        #expect(snapshot.subjects.count == 2)
        let maths = snapshot.subjects.first { $0.subject == "Maths" }
        let english = snapshot.subjects.first { $0.subject == "English" }
        #expect(maths?.doneSessions == 1)
        #expect(maths?.skippedSessions == 0)
        #expect(english?.doneSessions == 0)
        #expect(english?.skippedSessions == 1)
    }

    @Test("No plan means no subject rows at all, not one empty row")
    func noPlanHasNoSubjects() {
        let snapshot = ProgressCalculator.snapshot(ProgressInput(now: now))
        #expect(snapshot.subjects.isEmpty)
    }

    // MARK: Quiz best and the last three (B)

    private func attempt(_ correct: Int, of total: Int, at date: Date) -> QuizAttempt {
        QuizAttempt(
            responses: (0..<total).map { index in
                QuizResponse(questionId: "q\(index)", selectedOptionIndex: 0, isCorrect: index < correct)
            },
            createdAt: date
        )
    }

    private func quiz(_ attempts: [QuizAttempt]) -> Quiz {
        Quiz(title: "Q", questionType: .mixed, questions: [], attempts: attempts)
    }

    @Test("No attempts reports no best score at all, rather than a zero")
    func noAttemptsHasNoBest() {
        let snapshot = ProgressCalculator.snapshot(ProgressInput(quizzes: [quiz([])], now: now))
        #expect(snapshot.quizBestScore == nil)
        #expect(snapshot.recentQuizScores.isEmpty)
    }

    @Test("The best score is the highest single attempt, and only the last three are kept")
    func bestAndLastThree() {
        let dates = (0..<4).map { now.addingTimeInterval(Double($0 - 4) * 60 * 60 * 24) }
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                quizzes: [
                    quiz([
                        attempt(5, of: 10, at: dates[0]),   // 50%, oldest
                        attempt(6, of: 10, at: dates[1]),   // 60%
                        attempt(7, of: 10, at: dates[2]),   // 70%
                        attempt(9, of: 10, at: dates[3]),   // 90%, most recent
                    ])
                ],
                now: now
            )
        )

        #expect(snapshot.quizBestScore == 90)
        #expect(snapshot.recentQuizScores == [90, 70, 60], "newest first, capped at three")
        #expect(snapshot.quizzesTaken == 4, "the cap trims the list, not the history")
    }

    @Test("A single zero-percent attempt still reports a best of zero")
    func zeroScoreIsABest() {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(quizzes: [quiz([attempt(0, of: 10, at: now)])], now: now)
        )
        // "Scored 0" is a real result; "never sat one" is the absence the test above covers.
        #expect(snapshot.quizBestScore == 0)
        #expect(snapshot.recentQuizScores == [0])
    }

    // MARK: Spaced repetition schedule (C)

    @Test("Due cards split into overdue, today and the next seven days, disjointly")
    func dueSchedule() {
        let deck = Deck(title: "D", cards: [
            card(interval: 6, dueAt: now.addingTimeInterval(-60 * 60 * 24 * 2)),  // overdue
            card(interval: 6, dueAt: now),                                       // due today
            card(interval: 6, dueAt: now.addingTimeInterval(60 * 60 * 24 * 3)),  // next 7 days
            card(interval: 6, dueAt: now.addingTimeInterval(60 * 60 * 24 * 10)), // beyond 7 days
        ])
        let snapshot = ProgressCalculator.snapshot(ProgressInput(decks: [deck], now: now))

        #expect(snapshot.cardsOverdue == 1)
        #expect(snapshot.cardsDueToday == 1)
        #expect(snapshot.cardsDueNext7Days == 1)
        #expect(snapshot.cardsDue == 2, "only the two due NOW count as due")
        #expect(snapshot.cardsOverdue + snapshot.cardsDueToday == snapshot.cardsDue)
    }

    @Test("An empty deck reports zero everywhere rather than failing")
    func emptyDeckSchedule() {
        let snapshot = ProgressCalculator.snapshot(ProgressInput(decks: [Deck(title: "D")], now: now))

        #expect(snapshot.cardsTotal == 0)
        #expect(snapshot.cardsDue == 0)
        #expect(snapshot.cardsOverdue == 0)
        #expect(snapshot.cardsDueToday == 0)
        #expect(snapshot.cardsDueNext7Days == 0)
    }
}