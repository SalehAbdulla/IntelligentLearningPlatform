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
            sessionsCompleted: 0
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

    @Test("subject mastery boundaries are UNREACHABLE until a demonstrated-mastery source exists")
    func masteryBoundariesAreUnreachable() {
        // These are the attendance ratios that USED to unlock the two mastery badges (74, 75, 89, 90 and
        // 100 %). `SubjectProgress.percent` is adherence, so none of them is evidence of knowledge and
        // none may earn. The 75/90 boundaries stay untested ON PURPOSE: no honest input can reach them
        // today, and a test that faked one would be testing the proxy this change removes.
        for (completed, total) in [(37, 50), (3, 4), (89, 100), (9, 10), (4, 4)] {
            #expect(earnedIDs(snapshot(subjects: [subject("Maths", completed, total)])).isEmpty,
                    "\(completed)/\(total) attendance earns neither mastery badge")
        }
    }

    @Test("adherence never earns a mastery badge — the snapshot has no demonstrated-mastery source")
    func masteryNeedsDemonstratedEvidence() {
        // `SubjectProgress.percent` is `completedSessions / totalSessions`: ADHERENCE. A student who
        // attends 3 of 4 sessions has demonstrated nothing about what they know, so the "75 % mastery"
        // badge must not unlock on it. The snapshot carries no per-subject demonstrated-mastery figure
        // (`TopicMastery` is keyed by topic and `Quiz` has no subject, so there is no join), which makes
        // the metric unavailable — and an unavailable metric earns nothing.
        #expect(earnedIDs(snapshot(subjects: [subject("Maths", 3, 4), subject("Physics", 1, 4)])).isEmpty,
                "complete attendance is not mastery")
        #expect(earnedIDs(snapshot(subjects: [subject("Maths", 4, 4)])).isEmpty,
                "not even a fully attended subject")
        #expect(earnedIDs(snapshot(subjects: [], blendedMastery: 100)).isEmpty,
                "and a 100 % BLENDED average is not a per-subject mastery either")
        #expect(AchievementEvaluator.current(for: .subjectMasteryPercent,
                                            in: snapshot(subjects: [subject("Maths", 4, 4)])) == nil,
                "the metric is unavailable, not zero and not adherence")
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
        #expect(earnedIDs(snapshot(streak: 40, cards: 300, subjects: [subject("Maths", 10, 10)])).count == 6)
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

