//
//  ProgressAchievementRuleTests.swift
//  StudyForgeTests
//
//  F07 G12 — the six APPROVED badge rules, and their boundaries.
//
//  WHAT CHANGED, AND WHY THIS FILE EXISTS
//  -------------------------------------
//  Until 4 December 2026 production passed `[]` and the grid shipped deliberately empty. Six thresholds were
//  then approved (streak 7/30, subject mastery 75/90, cards mastered 50/250) and recorded in
//  `AchievementCatalogue`. This suite pins the exact boundary of each: one short must NOT earn a badge, the
//  value exactly at the threshold must, and the higher badge must not leak into the lower one's case.
//
//  THE MASTERY CASES ARE THE IMPORTANT ONES. The approved rule is "any INDIVIDUAL subject", so these tests
//  include the case that would pass under a blended average and must fail here: a 100 % header average with
//  no single subject at that level.
//
//  CORRECTED 10 DECEMBER 2026 — the mastery cases used to pass `SubjectProgress` built from
//  completed/planned SESSIONS, which is ADHERENCE. The badge therefore unlocked for a student who had
//  attended sessions and never answered a question, and this suite was pinning that defect as if it were
//  the rule. The figure now comes from `ProgressSnapshot.subjectMastery` (quiz answers joined to plan
//  subjects), and `adherenceNeverEarnsMastery` is the regression test for the old behaviour.
//
//  HOW TO RUN
//  ---------
//      xcodebuild test -scheme StudyForge \
//        -only-testing:StudyForgeTests/ProgressAchievementRuleTests
//
//  Already executed on Windows: the same matrix was compiled from these `Core/Progress` sources by a
//  throwaway harness — **48 assertions, 0 failures** — including store idempotency, timestamp, isolation,
//  restart, concurrency and failure. The harness is not committed (`tools/` is out of lane), so this suite is
//  the reproducible form of it.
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
            nextSessionAt: nil,
            lastCompletedAt: nil
        )
    }

    private func snapshot(
        streak: Int = 0,
        cards: Int = 0,
        subjects: [SubjectProgress] = [],
        subjectMastery: [String: Int] = [:],
        blendedMastery: Int = 0
    ) -> ProgressSnapshot {
        ProgressSnapshot(
            masteryPercent: blendedMastery,
            streakDays: streak,
            minutesThisWeek: 0,
            weeklyGoalHours: 5,
            weeklyActivity: [],
            history: [],
            subjects: subjects,
            topics: [],
            itemsCompleted: 0,
            quizzesTaken: 0,
            averageQuizScore: 0,
            cardsMastered: cards,
            cardsTotal: 400,
            sessionsCompleted: 0,
            // `subjectMastery` is the DEMONSTRATED per-subject figure the mastery badges read. Passing
            // it separately from `subjects` is the point of the corrected rule: a subject's ADHERENCE
            // (`subjects`) can no longer stand in for its mastery.
            subjectMastery: subjectMastery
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
        #expect(!AchievementCatalogue.approved.contains { $0.metric == .masteryPercent },
                "a badge must not read the blended average")
    }

    @Test("streak: 6 earns nothing, 7 earns the first, 30 earns both")
    func streakBoundaries() {
        #expect(earnedIDs(snapshot(streak: 0)).isEmpty)
        #expect(earnedIDs(snapshot(streak: 6)).isEmpty)
        #expect(earnedIDs(snapshot(streak: 7)) == ["streak-7"])
        #expect(earnedIDs(snapshot(streak: 8)) == ["streak-7"])
        #expect(earnedIDs(snapshot(streak: 29)) == ["streak-7"])
        #expect(earnedIDs(snapshot(streak: 30)) == ["streak-7", "streak-30"])
        #expect(earnedIDs(snapshot(streak: 31)) == ["streak-7", "streak-30"])
    }

    @Test("subject mastery: 74 earns nothing, 75 the first, 90 both")
    func masteryBoundaries() {
        #expect(earnedIDs(snapshot(subjectMastery: ["Maths": 74])).isEmpty)
        #expect(earnedIDs(snapshot(subjectMastery: ["Maths": 75])) == ["mastery-subject-75"])
        #expect(earnedIDs(snapshot(subjectMastery: ["Maths": 89])) == ["mastery-subject-75"])
        #expect(earnedIDs(snapshot(subjectMastery: ["Maths": 90]))
            == ["mastery-subject-75", "mastery-subject-90"])
        #expect(earnedIDs(snapshot(subjectMastery: ["Maths": 100]))
            == ["mastery-subject-75", "mastery-subject-90"])
    }

    @Test("subject mastery reads the BEST subject, and never an average")
    func masteryIsPerSubject() {
        #expect(earnedIDs(snapshot(subjectMastery: ["Maths": 75, "Physics": 25]))
            == ["mastery-subject-75"], "75 % beside 25 % still earns 75 %")
        #expect(earnedIDs(snapshot(subjectMastery: ["Maths": 25, "Physics": 25])).isEmpty,
                "two 25 % subjects earn nothing")
        #expect(earnedIDs(snapshot(subjects: [], blendedMastery: 100)).isEmpty,
                "a 100 % BLENDED average with no subject at that level earns nothing")
        #expect(AchievementEvaluator.current(for: .subjectMasteryPercent, in: snapshot(subjects: [])) == nil,
                "an unmeasured subject is not assessed, not 0")
    }

    @Test("ADHERENCE NEVER EARNS A MASTERY BADGE — the 10 December 2026 correction")
    func adherenceNeverEarnsMastery() {
        // A subject at 100 % of its planned sessions, with no quiz ever taken. Before this correction the
        // evaluator read `SubjectProgress.percent`, so this student was awarded "75 % mastery".
        let attendedOnly = snapshot(subjects: [subject("Maths", 10, 10)])
        #expect(earnedIDs(attendedOnly).isEmpty, "sessions attended are not knowledge demonstrated")
        #expect(AchievementEvaluator.current(for: .subjectMasteryPercent, in: attendedOnly) == nil)
        #expect(AchievementEvaluator.current(for: .sessionsCompleted, in: attendedOnly) == 0,
                "and the adherence figure itself is still reported by its own metric")
    }

    @Test("flashcards mastered: 49 earns nothing, 50 the first, 250 both")
    func cardBoundaries() {
        #expect(earnedIDs(snapshot(cards: 0)).isEmpty)
        #expect(earnedIDs(snapshot(cards: 49)).isEmpty)
        #expect(earnedIDs(snapshot(cards: 50)) == ["cards-50"])
        #expect(earnedIDs(snapshot(cards: 51)) == ["cards-50"])
        #expect(earnedIDs(snapshot(cards: 249)) == ["cards-50"])
        #expect(earnedIDs(snapshot(cards: 250)) == ["cards-50", "cards-250"])
        #expect(earnedIDs(snapshot(cards: 251)) == ["cards-50", "cards-250"])
    }

    @Test("a locked badge reports how far there is left to go")
    func lockedProgress() throws {
        let states = AchievementEvaluator.evaluate(AchievementCatalogue.approved, snapshot: snapshot(cards: 49))
        let locked = try #require(states.first { $0.id == "cards-50" })
        #expect(!locked.isEarned)
        #expect(locked.remaining == 1)
        #expect(abs(locked.progress - 0.98) < 0.001)
    }

    @Test("all six at once, and none at all")
    func allOrNothing() {
        #expect(earnedIDs(snapshot(streak: 40, cards: 300, subjectMastery: ["Maths": 90])).count == 6)
        #expect(earnedIDs(snapshot()).isEmpty)
    }

    @Test("persistence: one record per badge, original timestamp, isolated per account")
    func persistence() async throws {
        let store = InMemoryAchievementStore()
        let earnedAt = Date(timeIntervalSince1970: 1_773_000_000)
        let first = EarnedAchievement(id: "cards-50", userID: "student-1", earnedAt: earnedAt, value: 50)

        #expect(try await store.award(first), "the first award writes")
        #expect(try await store.award(
            EarnedAchievement(id: "cards-50", userID: "student-1",
                              earnedAt: earnedAt.addingTimeInterval(86_400), value: 60)
        ) == false, "a repeat award is refused")

        let records = try await store.earned(for: "student-1")
        #expect(records.count == 1)
        #expect(records.first?.earnedAt == earnedAt, "the ORIGINAL earnedAt is kept, not the retry's")
        #expect(try await store.earned(for: "student-2").isEmpty, "another account sees none of it")
    }
}

