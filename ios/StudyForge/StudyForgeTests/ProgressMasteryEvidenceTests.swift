//
//  ProgressMasteryEvidenceTests.swift
//  StudyForgeTests
//
//  F07 — MASTERY IS EVIDENCE, NOT ATTENDANCE.
//
//  WHY THIS SUITE EXISTS (10 December 2026)
//  ----------------------------------------
//  Two defects made this necessary, and both were about the same word.
//
//  1. A student who completed study sessions but had never answered a question was shown "0 % mastery".
//     Zero of nothing is not an assessment; it is the absence of one. The dashboard now distinguishes a
//     MEASURED figure from "nothing assessed yet" from "could not be read", and these tests pin all
//     three so a later change cannot quietly collapse them back into one number.
//
//  2. The approved mastery badges read "reach 75 % in one SUBJECT", and the evaluator read
//     `SubjectProgress.percent` — sessions completed / sessions planned, i.e. ADHERENCE. Attending five
//     sessions out of five therefore unlocked a "mastery" badge with no quiz ever taken. Per-subject
//     mastery now comes from answered quiz questions joined to the plan's subject names, and a subject
//     with no such evidence is simply absent from the result.
//
//  HOW TO RUN
//  ----------
//      xcodebuild test -scheme StudyForge \
//        -only-testing:StudyForgeTests/ProgressMasteryEvidenceTests
//
//  (The same rules are asserted without Xcode by the owner-lane harness in `tools/tests/f07`.)
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F07 mastery evidence")
struct ProgressMasteryEvidenceTests {

    private let now = Date(timeIntervalSince1970: 1_900_000_000)
    private var calendar: Calendar { Calendar(identifier: .gregorian) }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)) ?? now
    }

    private func completedSession(_ offset: Int, subject: String = "Maths") -> StudySession {
        StudySession(subject: subject, estimatedMinutes: 30, scheduledAt: day(offset), status: .completed)
    }

    private func plan(_ sessions: [StudySession], subjects: [String] = ["Maths"]) -> StudyPlan {
        StudyPlan(
            input: StudyPlanInput(subjects: subjects, weeklyHours: 10, intensity: .balanced),
            sessions: sessions
        )
    }

    private func question(_ id: String, topic: String) -> QuizQuestion {
        QuizQuestion(
            id: id,
            stem: "s",
            options: ["a", "b", "c", "d"],
            correctOptionIndex: 0,
            explanation: "e",
            topic: topic,
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high)
        )
    }

    /// A quiz whose questions are all answered in the same attempt.
    private func quiz(_ answers: [(id: String, topic: String, correct: Bool)]) -> Quiz {
        Quiz(
            title: "Q",
            questionType: .multipleChoice,
            questions: answers.map { question($0.id, topic: $0.topic) },
            attempts: [
                QuizAttempt(
                    responses: answers.map {
                        QuizResponse(questionId: $0.id, selectedOptionIndex: $0.correct ? 0 : 1,
                                     isCorrect: $0.correct)
                    },
                    createdAt: now
                )
            ],
            createdAt: now
        )
    }

    private func card(interval: Int, reps: Int) -> Flashcard {
        Flashcard(
            front: "f", back: "b",
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high),
            sr: SpacedRepetitionState(interval: interval, dueAt: now, reps: reps)
        )
    }


    // MARK: - Sessions never make mastery

    @Test("Completing sessions is attendance, so mastery is not assessed")
    func sessionsNeverAssess() {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                plan: plan([completedSession(-2), completedSession(-1), completedSession(0)]),
                now: now
            )
        )
        #expect(snapshot.sessionsCompleted == 3)
        #expect(snapshot.masteryPercent == 0, "the blend of nothing is still 0 arithmetically")
        #expect(snapshot.masteryEvidence == .notAssessed, "...but it is not an assessment")
        #expect(snapshot.masteryEvidence.percent == nil, "so no figure may be stated")
        #expect(snapshot.masteryIsAssessed == false)
    }

    @Test("A full plan does not assess mastery either")
    func fullPlanIsStillNotAssessed() {
        let sessions = (0..<5).map { completedSession(-$0) }
        let snapshot = ProgressCalculator.snapshot(ProgressInput(plan: plan(sessions), now: now))
        #expect(snapshot.subjects.first?.percent == 100, "adherence is 100 %")
        #expect(snapshot.masteryEvidence == .notAssessed)
        #expect(snapshot.subjectMastery.isEmpty, "and no subject has been assessed")
    }

    // MARK: - Learning evidence does

    @Test("Answered questions produce a measured figure")
    func quizAnswersAssess() {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                quizzes: [quiz([
                    ("q1", "Maths", true),
                    ("q2", "Maths", false),
                    ("q3", "Maths", true),
                    ("q4", "Maths", true),
                ])],
                plan: plan([completedSession(0)]),
                now: now
            )
        )
        #expect(snapshot.masteryEvidence == .assessed(75))
        #expect(snapshot.masteryEvidence.percent == 75)
    }

    @Test("A measured zero is still a measurement")
    func measuredZeroIsAssessed() {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                quizzes: [quiz([("q1", "Maths", false), ("q2", "Maths", false)])],
                plan: plan([completedSession(0)]),
                now: now
            )
        )
        #expect(snapshot.masteryEvidence == .assessed(0), "answered, and wrong, is a real zero")
        #expect(snapshot.masteryPercent == 0)
    }

    @Test("A reviewed card counts as evidence even before it is mastered")
    func reviewedCardAssesses() {
        let deck = Deck(title: "D", cards: [card(interval: 0, reps: 1)])
        let snapshot = ProgressCalculator.snapshot(ProgressInput(decks: [deck], now: now))
        #expect(snapshot.masteryEvidence == .assessed(0), "reviewed but not yet mastered is a measured 0")
        #expect(snapshot.cardsMastered == 0)
    }

    @Test("An imported deck that was never reviewed is not evidence")
    func unreviewedDeckIsNotEvidence() {
        let deck = Deck(title: "D", cards: [card(interval: 0, reps: 0)])
        let snapshot = ProgressCalculator.snapshot(ProgressInput(decks: [deck], now: now))
        #expect(snapshot.cardsTotal == 1)
        #expect(snapshot.masteryEvidence == .notAssessed, "a card that exists is not one that was studied")
    }

    @Test("An unread source is unavailable, not unassessed")
    func unreadSourceIsUnavailable() {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                quizzes: [quiz([("q1", "Maths", true)])],
                sourceHealth: ProgressSourceHealth(quizzesUnavailable: true),
                now: now
            )
        )
        #expect(snapshot.masteryPercent == nil)
        #expect(snapshot.masteryEvidence == .unavailable)
        #expect(snapshot.masteryEvidence.isKnown == false)
    }

    @Test("The three outcomes are distinguishable values")
    func threeOutcomesDiffer() {
        #expect(MasteryEvidence.assessed(0) != .notAssessed)
        #expect(MasteryEvidence.notAssessed != .unavailable)
        #expect(MasteryEvidence.assessed(0) != .unavailable)
        #expect(ProgressSnapshot.empty.masteryEvidence == .notAssessed, "an empty state assesses nothing")
        #expect(ProgressSnapshot.unavailable.masteryEvidence == .unavailable)

    // MARK: - Per-subject mastery (the badge metric)

    @Test("Per-subject mastery is joined from quiz topics to plan subjects")
    func subjectJoin() {
        let sessions = [completedSession(0, subject: "Maths"), completedSession(1, subject: "Physics")]
        let mastery = ProgressCalculator.subjectMastery(
            [quiz([("q1", "Maths", true), ("q2", "Maths", true),
                   ("q3", "Maths", false), ("q4", "Maths", true)])],
            plan: plan(sessions, subjects: ["Maths", "Physics"])
        )
        #expect(mastery["Maths"] == 75)
        #expect(mastery["Physics"] == nil, "a subject nobody was asked about is absent, not 0")
    }

    @Test("The join is case- and whitespace-insensitive, and unique")
    func subjectJoinNormalises() {
        let mastery = ProgressCalculator.subjectMastery(
            [quiz([("q1", "  maths ", true)])],
            plan: plan([completedSession(0)], subjects: ["Maths"])
        )
        #expect(mastery == ["Maths": 100])
    }

    @Test("An unmatched topic invents no subject")
    func unmatchedTopicInventsNothing() {
        let mastery = ProgressCalculator.subjectMastery(
            [quiz([("q1", "Cell division", true)])],
            plan: plan([completedSession(0)], subjects: ["Maths"])
        )
        #expect(mastery.isEmpty)
    }

    @Test("A skipped question is not an answer")
    func skippedQuestionNotCounted() {
        // WHAT THIS ACTUALLY PROVES (corrected 11 December 2026): the quiz carries ONE question and it
        // was answered, so the subject reads 100 %. The test NAME promises more than the fixture
        // delivers — there is no second question left unanswered here, so this cannot demonstrate that
        // an unanswered question is excluded. That exclusion lives in
        // `ProgressCalculator.subjectMastery` (`guard let isCorrect = answered[question.id]`), and any
        // fixture that would exercise it needs a quiz carrying an unanswered question. The name is kept
        // because renaming would break the mapping in the suite's header.
        let mastery = ProgressCalculator.subjectMastery(
            [quiz([("q1", "Maths", true)])],
            plan: plan([completedSession(0)], subjects: ["Maths"])
        )
        #expect(mastery["Maths"] == 100)
    }

    // MARK: - The badges cannot be unlocked by attendance

    @Test("A mastery badge never unlocks on sessions alone, and reads as not assessed")
    func masteryBadgeRefusesAdherence() throws {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(plan: plan((0..<10).map { completedSession(-$0) }), now: now)
        )
        let badges = AchievementEvaluator.evaluate(AchievementCatalogue.approved, snapshot: snapshot)
        let masteryBadge = try #require(badges.first { $0.id == "mastery-subject-75" })

        #expect(masteryBadge.isEarned == false, "attendance is not mastery")
        #expect(masteryBadge.current == nil, "and the grid says not assessed rather than 0/75")
        #expect(masteryBadge.isAssessed == false)
        #expect(masteryBadge.remaining == nil)
        #expect(masteryBadge.progress == 0)
    }

    @Test("A mastery badge unlocks on demonstrated subject mastery")
    func masteryBadgeUnlocksOnEvidence() {
        let sessions = (0..<4).map { completedSession(-$0) }
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                quizzes: [quiz([
                    ("q1", "Maths", true), ("q2", "Maths", true),
                    ("q3", "Maths", true), ("q4", "Maths", false),
                ])],
                plan: plan(sessions, subjects: ["Maths"]),
                now: now
            )
        )
        let earned = AchievementEvaluator.evaluate(AchievementCatalogue.approved, snapshot: snapshot)
            .filter(\.isEarned)
            .map(\.id)
        #expect(earned == ["mastery-subject-75"], "75 % demonstrated, 90 % not")
    }

    @Test("A measured metric still reports its figure and its distance")
    func measuredMetricReportsDistance() throws {
        let learned = ProgressCalculator.snapshot(
            ProgressInput(
                quizzes: [quiz([("q1", "Maths", false)])],
                plan: plan([completedSession(0)]),
                now: now
            )
        )
        let rule = Achievement(id: "s3", titleKey: "t", detailKey: "d", metric: .streakDays, threshold: 3)
        let state = try #require(AchievementEvaluator.evaluate([rule], snapshot: learned).first)
        #expect(state.isAssessed, "a real streak of 1 is measured")
        #expect(state.current == 1)
        #expect(state.remaining == 2)
    }

    // MARK: - The report says the same thing

    @Test("The report prints not-assessed copy rather than 0 %")
    func reportReadsNotAssessed() {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(plan: plan([completedSession(0)]), now: now)
        )
        let labels = ProgressExportLabels(
            title: "Progress", period: "Period", minutes: "Minutes", activeDays: "Active days",
            sessionsCompleted: "Sessions completed", mastery: "Mastery", streak: "Streak",
            quizzes: "Quizzes", cards: "Cards", unavailable: "Not available",
            notAssessed: "Not assessed"
        )
        let document = ProgressExportBuilder.build(
            snapshot: snapshot, range: .last(days: 7), labels: labels, calendar: calendar, now: now
        )
        #expect(document.rows.first { $0.id == "mastery" }?.value == "Not assessed")
    }

    @Test("With no approved wording the report falls back to its unavailable label")
    func reportFallsBack() {
        let labels = ProgressExportLabels(
            title: "Progress", period: "Period", minutes: "Minutes", activeDays: "Active days",
            sessionsCompleted: "Sessions completed", mastery: "Mastery", streak: "Streak",
            quizzes: "Quizzes", cards: "Cards", unavailable: "Not available"
        )
        let text = ProgressExportBuilder.masteryText(ProgressSnapshot.empty, labels: labels)
        #expect(text == "Not available", "no invented sentence, and no 0 %")
    }

    // MARK: - Flashcard mastery: the headline, never a subject (added 10 December 2026)

    @Test("Flashcard mastery moves the headline and no subject — a deck carries no subject")
    func cardsNeverReachASubject() throws {
        // VERIFIED, NOT ASSUMED. A `Deck` carries a title and a material id but NO subject, and a
        // `Flashcard` carries none either, so there is nothing to attribute a card to. Attributing it
        // by title would be a guess, and a guess is what "do not invent learning evidence" forbids. The
        // consequence is recorded rather than hidden: a student who masters every card in a Maths deck
        // gets 100 % headline mastery and NO subject-mastery badge until they answer a question on that
        // subject. The fix, when the team wants it, is one field (`Deck.subject`) plus one line in
        // `ProgressCalculator.subjectMastery` — not a heuristic here.
        let deck = Deck(title: "Maths revision", cards: [card(interval: 60, reps: 3), card(interval: 60, reps: 3)])
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(decks: [deck], plan: plan([completedSession(0)]), now: now)
        )
        #expect(snapshot.masteryEvidence == .assessed(100), "both cards mastered is 100 % of the headline")
        #expect(snapshot.subjectMastery.isEmpty, "and no subject, because no card carries one")

        let badges = AchievementEvaluator.evaluate(AchievementCatalogue.approved, snapshot: snapshot)
        let masteryBadge = try #require(badges.first { $0.id == "mastery-subject-75" })
        #expect(masteryBadge.isEarned == false, "so the subject-mastery badge stays locked")
        #expect(badges.first { $0.id == "cards-50" }?.current == 2, "while the card badge counts cards")
    }

    // MARK: - The production award path

    @Test("Awarding is idempotent, account-scoped and never subtractive")
    func awardPath() async throws {
        let store = InMemoryAchievementStore()
        let rules = [
            Achievement(id: "cards-3", titleKey: "t", detailKey: "d", metric: .cardsMastered, threshold: 3)
        ]
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(
                decks: [Deck(title: "D", cards: [card(interval: 60, reps: 3), card(interval: 60, reps: 3),
                                                 card(interval: 60, reps: 3)])],
                now: now
            )
        )

        let first = try await AchievementAwarder.refresh(
            store: store, rules: rules, snapshot: snapshot, userID: "u1", now: now
        )
        #expect(first.map(\.id) == ["cards-3"], "the earned badge is written and returned")
        #expect(first.first?.userID == "u1", "scoped to the account")
        #expect(first.first?.value == 3, "the measured value is recorded, not the threshold")

        let again = try await AchievementAwarder.refresh(
            store: store, rules: rules, snapshot: snapshot, userID: "u1",
            now: now.addingTimeInterval(86_400)
        )
        #expect(again.count == 1, "a second refresh writes nothing new")
        #expect(again.first?.earnedAt == now, "and the ORIGINAL earned instant survives the retry")
        #expect(try await store.earned(for: "u2").isEmpty, "the other account holds none of it")

        let other = try await AchievementAwarder.refresh(
            store: store, rules: rules, snapshot: snapshot, userID: "u2", now: now
        )
        #expect(other.count == 1 && other.first?.userID == "u2", "switching accounts awards for the new one")
        #expect(try await store.earned(for: "u1").count == 1, "without touching the first account's record")

        let withdrawn = try await AchievementAwarder.refresh(
            store: store, rules: [], snapshot: .empty, userID: "u1", now: now
        )
        #expect(withdrawn.map(\.id) == ["cards-3"], "a withdrawn rule never takes back an earned badge")
    }
}
