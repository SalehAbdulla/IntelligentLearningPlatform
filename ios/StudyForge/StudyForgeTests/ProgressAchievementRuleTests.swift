//
//  ProgressAchievementRuleTests.swift
//  StudyForgeTests
//
//  F07 G12 — the six APPROVED badge rules, and their boundaries.
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec) AND AMENDED on 23 December 2026
//  to the owner's decision: the two mastery badges are TOPIC badges, not subject ones. They read
//  `TopicMastery` (answered quiz questions) and ignore any topic answered fewer than
//  `AchievementEvaluator.minimumAnsweredQuestions` times.
//
//  This suite pins the exact boundary of each: one short must NOT earn a badge, the value exactly at
//  the threshold must, and a higher badge must not leak into the lower one's case.
//
//  THE MASTERY CASES ARE THE IMPORTANT ONES. The rule is "any INDIVIDUAL topic", so these include the
//  case that would pass under a blended average and must fail here, the case of a perfect score on
//  too few answers, and the case of a plan that is 100 % complete — which is ADHERENCE and must earn
//  nothing at all.
//
//  DROPPED FROM THE ORIGINAL: `persistence()` — it exercised `InMemoryAchievementStore`, and neither
//  the store nor `AchievementAwarder` is ported. Badges here are computed from the current data.
//
//  HOW TO RUN
//  ---------
//      xcodebuild test -scheme StudyForge \
//        -only-testing:StudyForgeTests/ProgressAchievementRuleTests
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Approved achievement rules")
struct ProgressAchievementRuleTests {

    private func subject(_ name: String, _ completed: Int, _ total: Int) -> SubjectProgress {
        SubjectProgress(
            subject: name,
            completedSessions: completed,
            totalSessions: total,
            minutesStudied: 0,
            skippedSessions: 0,
            missedSessions: 0,
            upcomingSessions: 0
        )
    }

    /// One topic scoring `percent` with `answered` answers — exactly the two fields the badge floor
    /// reads (`TopicMastery.percent` and `TopicMastery.total`), built the way
    /// `ProgressCalculator.topicMastery` builds them: `mastery = correct / answered`.
    private func topic(_ name: String, percent: Int, answered: Int) -> TopicMastery {
        let correct = Int((Double(answered) * Double(percent) / 100).rounded())
        return TopicMastery(
            topic: name,
            mastery: answered == 0 ? 0 : Double(correct) / Double(answered),
            correct: correct,
            total: answered
        )
    }

    private func snapshot(
        streak: Int = 0,
        cards: Int = 0,
        cardsTotal: Int = 400,
        subjects: [SubjectProgress] = [],
        topics: [TopicMastery] = [],
        blendedMastery: Int = 0,
        quizzes: Int = 0,
        planCompletion: PlanCompletion? = nil
    ) -> ProgressSnapshot {
        ProgressSnapshot(
            masteryPercent: blendedMastery,
            streakDays: streak,
            minutesThisWeek: 0,
            weeklyGoalHours: 5,
            weeklyActivity: [],
            history: [],
            subjects: subjects,
            topics: topics,
            itemsCompleted: 0,
            quizzesTaken: quizzes,
            averageQuizScore: 0,
            cardsMastered: cards,
            cardsTotal: cardsTotal,
            planCompletion: planCompletion
        )
    }

    private func earnedIDs(_ snapshot: ProgressSnapshot) -> [String] {
        AchievementEvaluator.evaluate(AchievementCatalogue.approved, snapshot: snapshot)
            .filter(\.isEarned)
            .map(\.id)
    }

    @Test("the catalogue holds the six approved thresholds and nothing else")
    func catalogue() {
        #expect(AchievementCatalogue.approved.count == 6)
        #expect(Set(AchievementCatalogue.approvedIDs).count == 6, "ids must be unique")
        #expect(AchievementCatalogue.approved.map(\.threshold) == [7, 30, 75, 90, 50, 250])
        #expect(AchievementCatalogue.approvedIDs.contains("mastery-topic-75"),
                "the mastery badges are TOPIC badges (owner decision, 23 Dec 2026)")
        #expect(AchievementCatalogue.approvedIDs.contains("mastery-topic-90"))
        #expect(!AchievementCatalogue.approved.contains { $0.metric == .masteryPercent },
                "a badge must not read the blended average")
        #expect(AchievementCatalogue.approved
            .filter { $0.metric == .topicMasteryPercent }
            .map(\.threshold) == [75, 90],
                "the mastery pair keeps its approved thresholds")
    }

    @Test("streak: below 7 earns nothing, at 7 earns the first, at 30 earns both")
    func streakBoundaries() {
        #expect(earnedIDs(snapshot(streak: 0)).isEmpty)
        #expect(earnedIDs(snapshot(streak: 6)).isEmpty)
        #expect(earnedIDs(snapshot(streak: 7)) == ["streak-7"], "exactly at the limit earns")
        #expect(earnedIDs(snapshot(streak: 8)) == ["streak-7"], "above the first limit")
        #expect(earnedIDs(snapshot(streak: 29)) == ["streak-7"], "one short of the second")
        #expect(earnedIDs(snapshot(streak: 30)) == ["streak-7", "streak-30"], "at the second limit")
        #expect(earnedIDs(snapshot(streak: 31)) == ["streak-7", "streak-30"], "above the second")
    }

    @Test("flashcards mastered: below 50 earns nothing, at 50 the first, at 250 both")
    func cardBoundaries() {
        #expect(earnedIDs(snapshot(cards: 0)).isEmpty)
        #expect(earnedIDs(snapshot(cards: 49)).isEmpty)
        #expect(earnedIDs(snapshot(cards: 50)) == ["cards-50"], "exactly at the limit earns")
        #expect(earnedIDs(snapshot(cards: 51)) == ["cards-50"], "above the first limit")
        #expect(earnedIDs(snapshot(cards: 249)) == ["cards-50"], "one short of the second")
        #expect(earnedIDs(snapshot(cards: 250)) == ["cards-50", "cards-250"], "at the second limit")
        #expect(earnedIDs(snapshot(cards: 251)) == ["cards-50", "cards-250"], "above the second")
    }


    // MARK: Topic mastery (75 % / 90 %)

    @Test("topic mastery: 74 earns nothing, 75 the first, 89 one, 90 both")
    func topicBoundaries() {
        // 100 answers, so each percentage below is exact: `TopicMastery.percent` is
        // `correct / answered` rounded, and 74 % of five answers is not a whole question.
        let exact = 100

        #expect(earnedIDs(snapshot(topics: [topic("Hashing", percent: 74, answered: exact)])).isEmpty,
                "one short of the first badge")
        #expect(earnedIDs(snapshot(topics: [topic("Hashing", percent: 75, answered: exact)]))
                == ["mastery-topic-75"], "exactly at the first limit earns")
        #expect(earnedIDs(snapshot(topics: [topic("Hashing", percent: 89, answered: exact)]))
                == ["mastery-topic-75"], "one short of the second")
        #expect(earnedIDs(snapshot(topics: [topic("Hashing", percent: 90, answered: exact)]))
                == ["mastery-topic-75", "mastery-topic-90"], "exactly at the second limit earns")
        #expect(earnedIDs(snapshot(topics: [topic("Hashing", percent: 100, answered: exact)]))
                == ["mastery-topic-75", "mastery-topic-90"], "above the second")
    }

    @Test("a topic needs 5 answered questions: 4 at 100% earns nothing, 5 at 100% earns both")
    func topicNeedsEnoughAnswers() {
        #expect(AchievementEvaluator.minimumAnsweredQuestions == 5,
                "the floor the badge copy states")

        // FOUR perfect answers is not evidence, and must not unlock 90 %.
        #expect(earnedIDs(snapshot(topics: [topic("Hashing", percent: 100, answered: 4)])).isEmpty)
        #expect(AchievementEvaluator.current(
            for: .topicMasteryPercent,
            in: snapshot(topics: [topic("Hashing", percent: 100, answered: 4)])
        ) == nil, "under the floor there is no measurement at all, not a zero")

        // FIVE is enough.
        #expect(earnedIDs(snapshot(topics: [topic("Hashing", percent: 100, answered: 5)]))
                == ["mastery-topic-75", "mastery-topic-90"])
        #expect(AchievementEvaluator.current(
            for: .topicMasteryPercent,
            in: snapshot(topics: [topic("Hashing", percent: 100, answered: 5)])
        ) == 100)
    }

    @Test("the BEST qualifying topic decides, and a thin topic cannot inflate it")
    func bestQualifyingTopicWins() {
        // A weak topic with plenty of answers and a strong one with too few: the floor wins.
        let thin = topic("Graphs", percent: 100, answered: 4)
        let solid = topic("Hashing", percent: 80, answered: 20)
        #expect(earnedIDs(snapshot(topics: [thin, solid])) == ["mastery-topic-75"],
                "the 4-answer topic is ignored even at 100 %")

        // Two qualifying topics: the higher one sets the value, never the average.
        let weak = topic("Graphs", percent: 40, answered: 10)
        let strong = topic("Hashing", percent: 90, answered: 10)
        #expect(AchievementEvaluator.current(for: .topicMasteryPercent,
                                             in: snapshot(topics: [weak, strong])) == 90)
        #expect(earnedIDs(snapshot(topics: [weak, strong]))
                == ["mastery-topic-75", "mastery-topic-90"],
                "a weak topic never drags a strong one down")
    }

    @Test("no quizzes leaves the mastery badges unassessed rather than zeroed")
    func noQuizzesIsNotZero() throws {
        let bare = snapshot(topics: [], quizzes: 0, planCompletion: nil)
        #expect(AchievementEvaluator.current(for: .topicMasteryPercent, in: bare) == nil)
        #expect(earnedIDs(bare).isEmpty)

        let states = AchievementEvaluator.evaluate(AchievementCatalogue.approved, snapshot: bare)
        let mastery = try #require(states.first { $0.id == "mastery-topic-75" })
        #expect(mastery.isAssessed == false, "the card says Not available and draws no bar")
    }

    @Test("a completed plan never unlocks a mastery badge — adherence is not mastery")
    func planCompletionNeverUnlocks() {
        // 10 of 10 sessions done: the plan is 100 % complete and the student has demonstrated
        // nothing about any topic.
        let full = PlanCompletion(done: 10, skipped: 0, missed: 0, upcoming: 0, total: 10, percent: 100)
        let s = snapshot(subjects: [subject("Maths", 10, 10)], topics: [], planCompletion: full)

        #expect(earnedIDs(s).isEmpty, "100% of the plan is not 75% of a topic")
        #expect(AchievementEvaluator.current(for: .topicMasteryPercent, in: s) == nil,
                "and it is not a measured zero either")
    }

    @Test("the blended average never earns a mastery badge")
    func blendedAverageNeverUnlocks() {
        #expect(earnedIDs(snapshot(topics: [], blendedMastery: 100, quizzes: 20)).isEmpty,
                "the header figure is an average, not a single topic")
    }


    @Test("no cards at all is 'not assessed', not 'zero mastered'")
    func noCardsIsNotZero() throws {
        let empty = snapshot(cards: 0, cardsTotal: 0)
        #expect(AchievementEvaluator.current(for: .cardsMastered, in: empty) == nil,
                "a deck store with nothing in it measured nothing")

        let rules = AchievementCatalogue.approved.filter { $0.id == "cards-50" }
        let state = try #require(AchievementEvaluator.evaluate(rules, snapshot: empty).first)
        #expect(state.isAssessed == false)
        #expect(state.isEarned == false, "an unassessed metric never earns a badge")
        #expect(earnedIDs(empty).isEmpty)
    }

    @Test("a subject the planner never scheduled is handled without a crash and earns nothing")
    func subjectWithoutSessions() {
        let unplanned = subject("Chemistry", 0, 0)
        #expect(unplanned.hasSessions == false)
        #expect(unplanned.percent == 0, "the number stays 0; the UI is what refuses to print it")

        let snapshot = snapshot(subjects: [unplanned])
        #expect(earnedIDs(snapshot).isEmpty,
                "a subject row is adherence, and adherence earns no badge")
    }

    @Test("a locked badge reports how far there is left to go")
    func lockedProgress() throws {
        let states = AchievementEvaluator.evaluate(AchievementCatalogue.approved, snapshot: snapshot(cards: 49))
        let locked = try #require(states.first { $0.id == "cards-50" })
        #expect(!locked.isEarned)
        #expect(locked.remaining == 1)
        #expect(abs(locked.progress - 0.98) < 0.001)
    }

    @Test("every badge at once — and none at all")
    func allOrNothing() {
        let all = snapshot(
            streak: 40,
            cards: 300,
            topics: [topic("Hashing", percent: 95, answered: 10)]
        )
        #expect(earnedIDs(all) == [
            "streak-7", "streak-30", "mastery-topic-75", "mastery-topic-90", "cards-50", "cards-250"
        ], "all six, in catalogue order")
        #expect(earnedIDs(snapshot()).isEmpty)
    }
}

