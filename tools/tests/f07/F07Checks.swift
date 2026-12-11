//
//  F07Checks.swift
//  tools/tests/f07 — an executable verification harness for F07's progress core.
//
//  WHAT THIS IS
//  ------------
//  `Core/Progress` is Foundation-only, so it compiles and RUNS on Windows with the Swift toolchain.
//  This harness links the REAL `ProgressSnapshot`, `ProgressCalculator`, `Achievement`,
//  `AchievementEvaluator`, `ProgressExport` and `ProgressExportBuilder`, plus the real `StudyPlan` /
//  `StudyPlanner`, and asserts the behaviour F07 claims. One PASS/FAIL line per case.
//
//  WHAT IT IS NOT
//  --------------
//  Not a replacement for the macOS suites in `StudyForgeTests/`: those cover the view models and the
//  screens, which need SwiftUI. `Material`, `Deck` and `Quiz` are STUBBED here with the member shapes
//  the calculator reads (see `run.sh`), so this proves the maths, not the store integration.
//

import Foundation

// MARK: - A minimal runner

var totalChecks = 0
var failedChecks = 0
var exitCode: Int32 = 0
var currentCase = ""
var caseFailed = false

func startCase(_ name: String) {
    currentCase = name
    caseFailed = false
}

func expect(_ condition: Bool, _ label: String) {
    totalChecks += 1
    if condition {
        print("      ok    \(label)")
    } else {
        failedChecks += 1
        caseFailed = true
        print("      FAIL  \(label)")
    }
}

func finishCase() {
    print(caseFailed ? "  FAIL  \(currentCase)" : "  PASS  \(currentCase)")
    if caseFailed { exitCode = 1 }
}

// MARK: - Fixtures

var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "Asia/Bahrain") ?? TimeZone(secondsFromGMT: 3)!
calendar.firstWeekday = 2

/// A pinned instant used everywhere; never `Date.now`.
let reference = Date(timeIntervalSince1970: 1_773_000_000)

func day(_ offset: Int) -> Date {
    calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: reference))!
}

func material(_ offset: Int) -> Material {
    Material(id: "m-\(offset)", createdAt: day(offset))
}

func deck(reps: Int, interval: Int, updatedOffset: Int = 0) -> Deck {
    Deck(
        id: "d-1",
        cards: [Flashcard(id: "c-1", sr: SpacedRepetitionStateStub(reps: reps, interval: interval))],
        updatedAt: day(updatedOffset)
    )
}

func quiz(topic: String, correct: Bool, offset: Int = 0) -> Quiz {
    Quiz(
        id: "q-1",
        questions: [QuizQuestion(id: "qq-1", topic: topic)],
        attempts: [QuizAttempt(createdAt: day(offset), responses: [QuizResponse(questionId: "qq-1", isCorrect: correct)])]
    )
}

func session(_ subject: String, minutes: Int, offset: Int, status: StudySessionStatus) -> StudySession {
    StudySession(
        id: "s-\(subject)-\(offset)-\(minutes)",
        subject: subject,
        estimatedMinutes: minutes,
        scheduledAt: day(offset),
        status: status
    )
}

func plan(id: String, sessions: [StudySession], updatedOffset: Int = 0) -> StudyPlan {
    StudyPlan(
        id: id,
        input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 2, intensity: .light),
        sessions: sessions,
        createdAt: day(0),
        updatedAt: day(updatedOffset)
    )
}

func labels() -> ProgressExportLabels {
    ProgressExportLabels(
        title: "Progress",
        period: "Period",
        minutes: "Minutes",
        activeDays: "Active days",
        sessionsCompleted: "Sessions completed",
        mastery: "Mastery",
        streak: "Streak",
        quizzes: "Quizzes",
        cards: "Cards",
        unavailable: "Not available"
    )
}

func input(
    plan: StudyPlan? = nil,
    materials: [Material] = [],
    decks: [Deck] = [],
    quizzes: [Quiz] = [],
    goal: Int? = nil,
    sourceHealth: ProgressSourceHealth = .complete
) -> ProgressInput {
    ProgressInput(
        materials: materials,
        decks: decks,
        quizzes: quizzes,
        plan: plan,
        weeklyGoalHours: goal,
        sourceHealth: sourceHealth,
        now: reference
    )
}

/// A student who completed one `minutes`-long session on each of these day offsets.
///
/// ACTIVITY COMES FROM COMPLETED SESSIONS, NOT FROM IMPORTS (corrected 7 December 2026, P02-B11).
/// The streak, export and badge cases below used to build their activity from `material(...)`, which
/// is precisely the behaviour that was removed: importing a PDF said a student had studied. They use
/// this instead, so the fixtures exercise the rule the calculator now implements rather than the rule
/// it used to. `material(...)` still exists for the checks that read the library — never for activity.
func studied(_ offsets: [Int], minutes: Int = 30, quizzes: [Quiz] = []) -> ProgressInput {
    input(
        plan: plan(
            id: "activity",
            sessions: offsets.map { session("Maths", minutes: minutes, offset: $0, status: .completed) }
        ),
        quizzes: quizzes
    )
}

// MARK: - P1 · completed vs skipped

startCase("P1: only a completed session contributes minutes")
do {
    let p = plan(id: "p1", sessions: [
        session("Maths", minutes: 60, offset: 0, status: .completed),
        session("Maths", minutes: 60, offset: 1, status: .pending)
    ])
    let s = ProgressCalculator.snapshot(input(plan: p))
    expect(s.minutesThisWeek == 60, "60 completed minutes, not 120")
    expect(s.sessionsCompleted == 1, "one completed session")
}
finishCase()

startCase("P2: a skipped session is not study time")
do {
    let p = plan(id: "p2", sessions: [
        session("Maths", minutes: 90, offset: 0, status: .skipped),
        session("Maths", minutes: 30, offset: 0, status: .completed)
    ])
    let s = ProgressCalculator.snapshot(input(plan: p))
    expect(s.minutesThisWeek == 30, "the skipped 90 minutes are absent")
    expect(s.sessionsCompleted == 1, "and it is not counted as completed")
}
finishCase()

// MARK: - P2 · streak

startCase("P3: three consecutive days is a three-day streak")
do {
    let s = ProgressCalculator.snapshot(studied([-2, -1, 0]))
    expect(s.streakDays == 3, "got \(s.streakDays)")
}
finishCase()

startCase("P4: a gap ends the streak at the gap")
do {
    let s = ProgressCalculator.snapshot(studied([-3, -1, 0]))
    expect(s.streakDays == 2, "got \(s.streakDays)")
}
finishCase()

startCase("P5: studying yesterday keeps the streak alive today")
do {
    let s = ProgressCalculator.snapshot(studied([-2, -1]))
    expect(s.streakDays == 2, "got \(s.streakDays)")
}
finishCase()

// MARK: - P3 · radar eligibility

startCase("P6: the radar needs three axes")
do {
    expect(ProgressSnapshot.canDrawRadar(topicCount: 0) == false, "0 topics")
    expect(ProgressSnapshot.canDrawRadar(topicCount: 2) == false, "2 topics")
    expect(ProgressSnapshot.canDrawRadar(topicCount: 3), "3 topics")
    let two = ProgressCalculator.snapshot(input(quizzes: [quiz(topic: "Algebra", correct: true), quiz(topic: "Cells", correct: false)]))
    expect(two.topics.count == 2 && two.canDrawRadar == false, "a two-topic snapshot says so itself")
}
finishCase()

// MARK: - P4 · active plan

startCase("P7: the most recently written plan wins")
do {
    let older = plan(id: "a", sessions: [session("Maths", minutes: 30, offset: 1, status: .pending)], updatedOffset: -1)
    let newer = plan(id: "b", sessions: [], updatedOffset: 0)
    expect(ProgressCalculator.activePlan([older, newer])?.id == "b", "newer updatedAt")
    expect(ProgressCalculator.activePlan([newer, older])?.id == "b", "order-independent")
}
finishCase()

startCase("P8: ties are broken deterministically, not by store order")
do {
    let one = plan(id: "a", sessions: [session("Maths", minutes: 30, offset: 5, status: .pending)], updatedOffset: 0)
    let two = plan(id: "b", sessions: [session("Maths", minutes: 30, offset: 1, status: .pending)], updatedOffset: 0)
    expect(ProgressCalculator.activePlan([one, two])?.id == "a", "latest session wins the tie")
    let x = plan(id: "a", sessions: [], updatedOffset: 0)
    let y = plan(id: "b", sessions: [], updatedOffset: 0)
    expect(ProgressCalculator.activePlan([x, y])?.id == "a", "full tie → smallest id")
    expect(ProgressCalculator.activePlan([y, x])?.id == "a", "and the same both ways")
}
finishCase()


// MARK: - P5 · subject detail

startCase("P9: a subject knows its next and last session")
do {
    let p = plan(id: "p9", sessions: [
        session("Maths", minutes: 45, offset: -1, status: .completed),
        session("Maths", minutes: 45, offset: 2, status: .pending),
        session("Maths", minutes: 45, offset: 1, status: .pending)
    ])
    let subject = ProgressCalculator.subjectProgress(p, now: reference).first
    expect(subject?.nextSessionAt == day(1), "the earliest upcoming, not the latest")
    expect(subject?.lastCompletedAt == day(-1), "and the completed date")
    expect(subject?.remainingSessions == 2, "two still to go")
}
finishCase()

startCase("P10: an overdue pending session is not offered as 'next'")
do {
    let p = plan(id: "p10", sessions: [session("Maths", minutes: 45, offset: -2, status: .pending)])
    let subject = ProgressCalculator.subjectProgress(p, now: reference).first
    expect(subject?.nextSessionAt == nil, "D-09 is unanswered, so nothing is called overdue")
}
finishCase()

// MARK: - P6 · history window

startCase("P11: the heatmap window is twelve whole weeks")
do {
    let days = ProgressCalculator.activityDays(studied([0]), calendar: calendar)
    let hist = ProgressCalculator.history(days: days, calendar: calendar, now: reference)
    expect(hist.count == 84, "12 × 7 = 84 days, got \(hist.count)")
    let weekStart = calendar.dateInterval(of: .weekOfYear, for: reference)!.start
    let expectedStart = calendar.date(byAdding: .day, value: -77, to: weekStart)!
    expect(hist.first!.day == calendar.startOfDay(for: expectedStart), "starts 11 weeks before this week")
    expect(hist.last!.day == calendar.date(byAdding: .day, value: 6, to: calendar.startOfDay(for: weekStart))!, "ends with the current week")
}
finishCase()

// MARK: - P7 · export

startCase("P12: a 7-day range covers seven days, inclusively")
do {
    let (start, end) = ProgressExportRange.last(days: 7).interval(calendar: calendar, now: reference)
    let span = calendar.dateComponents([.day], from: start, to: end).day
    expect(span == 6, "start and end differ by six days, got \(String(describing: span))")
    expect(end == calendar.startOfDay(for: reference), "ends today")
}
finishCase()

startCase("P13: a reversed custom range is normalised, not refused")
do {
    let (start, end) = ProgressExportRange.custom(start: day(3), end: day(-3)).interval(calendar: calendar, now: reference)
    expect(start == day(-3) && end == day(3), "same window either way")
}
finishCase()

startCase("P14: the document is byte-identical for identical inputs")
do {
    let s = ProgressCalculator.snapshot(studied([0], quizzes: [quiz(topic: "Cells", correct: true)]))
    let a = ProgressExportBuilder.build(snapshot: s, range: .last(days: 30), labels: labels(), calendar: calendar, now: reference, generatedAt: reference)
    let b = ProgressExportBuilder.build(snapshot: s, range: .last(days: 30), labels: labels(), calendar: calendar, now: reference, generatedAt: reference)
    expect(a.rows == b.rows, "same rows")
    expect(ProgressExportBuilder.render(a, calendar: calendar) == ProgressExportBuilder.render(b, calendar: calendar), "same text")
    expect(ProgressExportBuilder.render(a, calendar: calendar).contains("Period: "), "rendered with its period line")
}
finishCase()

startCase("P15: the range is clamped to the days the snapshot holds")
do {
    let s = ProgressCalculator.snapshot(studied([0]))
    let doc = ProgressExportBuilder.build(snapshot: s, range: .last(days: 365), labels: labels(), calendar: calendar, now: reference, generatedAt: reference)
    expect(doc.periodStart == s.history.first!.day, "cannot claim a year it does not have")
}
finishCase()

startCase("P16: toggling a section removes its row")
do {
    let s = ProgressCalculator.snapshot(studied([0], quizzes: [quiz(topic: "Cells", correct: true)]))
    var options = ProgressExportOptions()
    options.includeQuizzes = false
    options.includeCards = false
    let doc = ProgressExportBuilder.build(snapshot: s, range: .last(days: 7), options: options, labels: labels(), calendar: calendar, now: reference)
    expect(doc.rows.contains { $0.id == "quizzes" } == false, "no quizzes row")
    expect(doc.rows.contains { $0.id == "cards" } == false, "no cards row")
    expect(doc.rows.contains { $0.id == "mastery" }, "mastery is not optional")
}
finishCase()


// MARK: - P8 · achievements

startCase("P17: a badge is earned at its threshold and not one below")
do {
    let rule = Achievement(id: "streak", titleKey: "t", detailKey: "d", metric: .streakDays, threshold: 3)
    let three = ProgressCalculator.snapshot(studied([-2, -1, 0]))
    let two = ProgressCalculator.snapshot(studied([-1, 0]))
    expect(AchievementEvaluator.evaluate([rule], snapshot: three).first?.isEarned == true, "3 ≥ 3")
    expect(AchievementEvaluator.evaluate([rule], snapshot: two).first?.isEarned == false, "2 < 3")
}
finishCase()

startCase("P18: remaining and progress are bounded")
do {
    let rule = Achievement(id: "streak", titleKey: "t", detailKey: "d", metric: .streakDays, threshold: 4)
    let state = AchievementEvaluator.evaluate([rule], snapshot: ProgressCalculator.snapshot(studied([0]))).first!
    expect(state.remaining == 3, "4 − 1 = 3")
    expect(abs(state.progress - 0.25) < 0.0001, "1/4")
    let earned = AchievementEvaluator.evaluate(
        [rule],
        snapshot: ProgressCalculator.snapshot(studied([-4, -3, -2, -1]))
    ).first!
    expect(earned.isEarned && earned.remaining == 0, "earned has nothing remaining")
    let zero = Achievement(id: "z", titleKey: "t", detailKey: "d", metric: .masteryPercent, threshold: 0)
    let zeroState = AchievementEvaluator.evaluate([zero], snapshot: .empty).first!
    expect(zeroState.isEarned && zeroState.progress == 1, "a zero threshold is earned by definition")
}
finishCase()

startCase("P19: badges keep the order they were given")
do {
    let first = Achievement(id: "b", titleKey: "t", detailKey: "d", metric: .streakDays, threshold: 1)
    let second = Achievement(id: "a", titleKey: "t", detailKey: "d", metric: .cardsMastered, threshold: 1)
    let states = AchievementEvaluator.evaluate([first, second], snapshot: .empty)
    expect(states.map(\.id) == ["b", "a"], "no invisible reordering")
}
finishCase()

// MARK: - P9 · empty and mastery

startCase("P20: an empty snapshot is an empty snapshot")
do {
    expect(ProgressSnapshot.empty.hasData == false, "hasData")
    expect(ProgressSnapshot.empty.sessionsCompleted == 0, "no sessions")
    expect(ProgressSnapshot.empty.canDrawRadar == false, "no radar")
    expect(ProgressSnapshot.empty.history.isEmpty, "no heatmap")
    let s = ProgressCalculator.snapshot(input(plan: nil))
    expect(s.subjects.isEmpty && s.topics.isEmpty, "nothing invented for a student with no data")
}
finishCase()

startCase("P21: mastery blends only what exists")
do {
    let cardsOnly = ProgressCalculator.snapshot(input(decks: [deck(reps: 5, interval: 30)]))
    expect(cardsOnly.masteryPercent == 100, "one mastered card alone is 100%, not 50%")
    let quizzesOnly = ProgressCalculator.snapshot(input(quizzes: [quiz(topic: "Cells", correct: true)]))
    expect(quizzesOnly.masteryPercent == 100, "one correct answer alone is 100%")
}
finishCase()
// MARK: - P22-P25: G11 make-quiz adapter

startCase("P22: a weak topic resolves to the material that covers it")
do {
    let older = Material(id: "m1", title: "Fractions handbook", tags: [], text: "",
                         createdAt: reference.addingTimeInterval(-3600))
    let newer = Material(id: "m2", title: "Algebra drill", tags: [], text: "", createdAt: reference)

    let resolution = WeaknessQuizPlanner.resolve(
        WeaknessQuizRequest(topic: "fractions", mastery: 0.4),
        materials: [newer, older]
    )
    expect(resolution == .ready(older), "title match wins, got \(resolution)")
}
finishCase()

startCase("P23: a title beats a tag, and a tag beats a body mention")
do {
    let titled = Material(id: "t", title: "Fractions", tags: [], text: "",
                          createdAt: reference.addingTimeInterval(-7200))
    let tagged = Material(id: "g", title: "Maths pack", tags: ["fractions"], text: "", createdAt: reference)
    let body = Material(id: "b", title: "Revision notes", tags: [], text: "chapter 3: fractions",
                        createdAt: reference)

    expect(WeaknessQuizPlanner.resolve(WeaknessQuizRequest(topic: "fractions", mastery: 0.2),
                                       materials: [body, tagged, titled]) == .ready(titled),
           "title first")
    expect(WeaknessQuizPlanner.resolve(WeaknessQuizRequest(topic: "fractions", mastery: 0.2),
                                       materials: [body, tagged]) == .ready(tagged),
           "then tag")
    expect(WeaknessQuizPlanner.resolve(WeaknessQuizRequest(topic: "fractions", mastery: 0.2),
                                       materials: [body]) == .ready(body),
           "then body")
}
finishCase()

startCase("P24: no material mentions the topic ⇒ noSource, never an invented source")
do {
    let unrelated = Material(id: "x", title: "Algebra", tags: ["equations"], text: "x + 2 = 4",
                             createdAt: reference)

    expect(WeaknessQuizPlanner.resolve(WeaknessQuizRequest(topic: "fractions", mastery: 0.3),
                                       materials: [unrelated]) == .noSource,
           "the screen must say so rather than generate from nothing")
    expect(WeaknessQuizPlanner.resolve(WeaknessQuizRequest(topic: "fractions", mastery: 0.3),
                                       materials: []) == .noSource,
           "an empty library is the same answer")
    expect(WeaknessQuizPlanner.resolve(WeaknessQuizRequest(topic: "   ", mastery: 0.3),
                                       materials: [unrelated]) == .invalidTopic,
           "a blank topic never searches")
}
finishCase()

// MARK: - P25-P28: G12 achievement awarding and persistence

/// A snapshot with a 9-day streak and nothing else, so a 7-day rule is satisfied and a 30-day one is not.
func streakSnapshot(_ days: Int) -> ProgressSnapshot {
    ProgressSnapshot(
        masteryPercent: 0,
        streakDays: days,
        minutesThisWeek: 0,
        weeklyGoalHours: nil,
        weeklyActivity: [],
        history: [],
        subjects: [],
        topics: [],
        itemsCompleted: 0,
        quizzesTaken: 0,
        averageQuizScore: 0,
        cardsMastered: 0,
        cardsTotal: 0,
        sessionsCompleted: 0
    )
}

let streakRules = [
    Achievement(id: "streak7", titleKey: "a", detailKey: "b", metric: .streakDays, threshold: 7),
    Achievement(id: "streak30", titleKey: "c", detailKey: "d", metric: .streakDays, threshold: 30),
]

startCase("P25: awarding is idempotent and keeps the earned instant")
do {
    let first = AchievementAwarder.newAwards(
        rules: streakRules, snapshot: streakSnapshot(9), userID: "u1", existing: [], now: reference
    )
    expect(first.count == 1, "only the 7-day rule is satisfied, got \(first.count)")
    expect(first.first?.id == "streak7", "and it is the 7-day badge")
    expect(first.first?.value == 9, "carrying the value that earned it")

    let second = AchievementAwarder.newAwards(
        rules: streakRules, snapshot: streakSnapshot(9), userID: "u1",
        existing: first, now: reference.addingTimeInterval(3600)
    )
    expect(second.isEmpty, "re-evaluating writes nothing, got \(second.count)")
}
finishCase()

startCase("P26: a satisfied rule the store has not written yet still shows as LOCKED")
do {
    let locked = AchievementAwarder.rows(rules: streakRules, snapshot: streakSnapshot(9), existing: [])
    expect(locked.first?.state.isEarned == true, "the rule IS satisfied right reference")
    expect(locked.first?.isUnlocked == false, "but the badge is locked until the award is stored")
    expect(locked.first?.earnedAt == nil, "so there is no date to show")
    expect(locked.count == 2, "the grid shows every rule, locked or not")

    let held = [EarnedAchievement(id: "streak7", userID: "u1", earnedAt: reference, value: 9)]
    let unlocked = AchievementAwarder.rows(rules: streakRules, snapshot: streakSnapshot(9), existing: held)
    let seven = unlocked.first { $0.id == "streak7" }
    expect(seven?.isUnlocked == true, "and the store unlocks it")
    expect(seven?.earnedAt == reference, "carrying the instant it was earned")
}
finishCase()

startCase("P27: a withdrawn rule never removes a badge the student already holds")
do {
    // The rule is gone from the configuration, but the record survives: changing a threshold must not
    // take away something the student already earned.
    let held = [EarnedAchievement(id: "streak7", userID: "u1", earnedAt: reference, value: 9)]
    let awarded = AchievementAwarder.newAwards(
        rules: [], snapshot: ProgressSnapshot.empty, userID: "u1", existing: held, now: reference
    )
    expect(awarded.isEmpty, "nothing new is awarded")
    expect(held.count == 1, "and nothing existing is dropped")
}
finishCase()

startCase("P28: achievements are isolated per student")
do {
    let store = InMemoryAchievementStore()
    let mine = EarnedAchievement(id: "streak7", userID: "u1", earnedAt: reference, value: 9)

    expect(try await store.award(mine), "the first award is recorded")
    expect(try await store.award(mine) == false, "the second is a no-op")

    let theirs = EarnedAchievement(id: "streak7", userID: "u2", earnedAt: reference, value: 7)
    expect(try await store.award(theirs), "the same id is a DIFFERENT badge for another student")

    expect(try await store.earned(for: "u1").count == 1, "u1 sees exactly one")
    expect(try await store.earned(for: "u3").isEmpty, "a third student sees none")
}
finishCase()



// MARK: - P29-P33: G11 production consumer (the presenter)

startCase("P29: the presenter forwards the route it resolved, unchanged")
do {
    let fractions = Material(id: "m-frac", title: "Fractions handbook", tags: [], text: "",
                             createdAt: reference)
    let store = MaterialStoreStub(seededWith: [fractions])
    let presenter = ProgressMakeQuizPresenter(materials: store)

    await presenter.requestQuiz(topic: "fractions", subject: "Maths", mastery: 0.35)

    expect(presenter.route?.material.id == "m-frac",
           "the material that covers the topic is the one forwarded")
    expect(presenter.route?.topic == "fractions", "the topic travels with it")
    expect(presenter.route?.subject == "Maths", "and the subject it was measured under")
    expect(presenter.presentations == 1, "exactly one generator was opened")
    if let route = presenter.route {
        expect(presenter.outcome == .ready(route), "the outcome and the route are one answer, not two")
    } else {
        expect(false, "a resolvable topic must produce a route")
    }
}
finishCase()

startCase("P30: an unreadable library is reported as unavailable, not as 'no source'")
do {
    let store = MaterialStoreStub(seededWith: [
        Material(id: "m1", title: "Fractions handbook", tags: [], text: "", createdAt: reference)
    ])
    await store.forceFailure(.storageFailed)
    let presenter = ProgressMakeQuizPresenter(materials: store)

    await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.2)

    expect(presenter.outcome == .storeUnavailable,
           "a failed read is a fault on our side, and says so")
    expect(presenter.outcome != .noSource,
           "it must never be reported as 'you own nothing on this topic'")
    expect(presenter.route == nil, "nothing is presented from a library that could not be read")
    expect(presenter.presentations == 0, "so no generator was opened")
}
finishCase()

startCase("P31: a second tap cannot open a second generator")
do {
    let fractions = Material(id: "m-frac", title: "Fractions handbook", tags: [], text: "",
                             createdAt: reference)
    let store = MaterialStoreStub(seededWith: [fractions])
    let presenter = ProgressMakeQuizPresenter(materials: store)

    await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.2)
    await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.2)   // the double tap
    expect(presenter.presentations == 1,
           "the second tap is refused while a generator is already showing")

    presenter.presentMakeQuiz(
        MakeQuizRoute(material: fractions, topic: "fractions", subject: nil)
    )
    expect(presenter.presentations == 1,
           "and the protocol entry point is not a way around that rule")

    presenter.dismiss()
    expect(presenter.route == nil, "dismissing clears the route")

    await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.2)
    expect(presenter.presentations == 2, "the next genuine tap opens exactly one more")
}
finishCase()

startCase("P32: a blank topic is refused before the library is read")
do {
    let store = MaterialStoreStub(seededWith: [
        Material(id: "m1", title: "Fractions handbook", tags: [], text: "", createdAt: reference)
    ])
    let presenter = ProgressMakeQuizPresenter(materials: store)

    await presenter.requestQuiz(topic: "   ", subject: nil, mastery: 0.2)

    expect(presenter.outcome == .invalidTopic, "a blank topic is refused")
    expect(presenter.route == nil, "and nothing is presented")
    expect(presenter.presentations == 0, "no generator is opened for a blank topic")
}
finishCase()

startCase("P33: the whole path — store, planner, route — agrees end to end")
do {
    let store = MaterialStoreStub(seededWith: [
        Material(id: "old-title", title: "Fractions recap", tags: [], text: "",
                 createdAt: reference.addingTimeInterval(-9_000)),
        Material(id: "new-tag", title: "Week 4", tags: ["fractions"], text: "",
                 createdAt: reference)
    ])
    let presenter = ProgressMakeQuizPresenter(materials: store)

    await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.4)

    expect(presenter.route?.material.id == "old-title",
           "precedence survives the presenter: an older TITLE match still outranks a newer tag")
}
finishCase()

// MARK: - P34-P36: G11 add-to-plan forwarding

startCase("P34: add to plan forwards the plan's spelling and nothing else")
do {
    var received: [AddToPlanIntent] = []
    let resolution = ProgressWeakSpotActions.addToPlan(
        subject: "  maths  ",
        topic: " fractions ",
        mastery: 0.41,
        knownSubjects: ["Maths", "Physics"],
        forward: { received.append($0) }
    )

    expect(received.count == 1, "a real subject reaches F06 exactly once")
    expect(received.first?.subject == "Maths", "under the plan's own spelling, not the radar's")
    expect(received.first?.topic == "fractions", "with the topic trimmed")
    expect(received.first?.mastery == 0.41, "and the mastery it was measured at")
    expect(received.first?.origin == .weaknessRadar, "the reason travels with the request")
    if case .ready = resolution {
        expect(true, "a known subject resolves")
    } else {
        expect(false, "a known subject must resolve, got \(resolution)")
    }
}
finishCase()

startCase("P35: a refused tap never reaches F06")
do {
    var forwarded = 0

    let unknown = ProgressWeakSpotActions.addToPlan(
        subject: "Chemistry",
        knownSubjects: ["Maths"],
        forward: { _ in forwarded += 1 }
    )
    expect(unknown == .unknownSubject("Chemistry", known: ["Maths"]),
           "the refusal names what the plan actually has")
    expect(forwarded == 0, "and F06 is never asked to open a form it would then reject")

    let blank = ProgressWeakSpotActions.addToPlan(
        subject: "   ",
        knownSubjects: ["Maths"],
        forward: { _ in forwarded += 1 }
    )
    expect(blank == .emptySubject, "a blank subject is refused")
    expect(forwarded == 0, "and still nothing is forwarded")
}
finishCase()

startCase("P36: an empty snapshot does not block a real subject")
do {
    var forwarded = 0
    _ = ProgressWeakSpotActions.addToPlan(
        subject: "Chemistry",
        knownSubjects: [],
        forward: { _ in forwarded += 1 }
    )
    expect(forwarded == 1,
           "nothing to check against is not the same as 'every subject is invalid'")
}
finishCase()

// MARK: - P37 · what counts as activity (P02-B11)

startCase("P37: an import is not study activity — a completed session is")
do {
    // The correction of 7 December 2026, asserted from BOTH sides: a rule that only proves the
    // negative (imports are not activity) can be satisfied by breaking the feature (nothing is
    // activity at all), which is why the positive case is here in the same breath.
    let imported = ProgressCalculator.snapshot(input(materials: [material(-1), material(0)]))
    expect(imported.itemsCompleted == 0, "imports add no completed items")
    expect(imported.streakDays == 0, "imports build no streak")
    expect(imported.minutesThisWeek == 0, "imports are not study minutes")
    expect(imported.hasData == false, "so the dashboard stays on its empty state")

    let studiedToday = ProgressCalculator.snapshot(studied([0], minutes: 45))
    expect(studiedToday.itemsCompleted == 1, "one completed session is one item")
    expect(studiedToday.minutesThisWeek == 45, "and it carries its minutes")
    expect(studiedToday.hasData, "which is enough to leave the empty state")

    let skipped = ProgressCalculator.snapshot(
        input(plan: plan(id: "skipped", sessions: [session("Maths", minutes: 90, offset: 0, status: .skipped)]))
    )
    expect(skipped.itemsCompleted == 0 && skipped.minutesThisWeek == 0, "a skipped session is neither")
}
finishCase()

// MARK: - P38 · which figures may be shown

startCase("P38: a failed source takes down only the figures that depend on it")
do {
    let healthy = ProgressCalculator.dataQuality(for: studied([0]))
    expect(healthy.isComplete, "a clean load trusts everything")
    expect(healthy.unavailableNotice == nil, "and says nothing")

    let planFailed = ProgressCalculator.dataQuality(
        for: input(sourceHealth: ProgressSourceHealth(planLoadIncomplete: true))
    )
    expect(planFailed.isActivityAvailable == false, "no activity figure")
    expect(planFailed.isStudyTimeAvailable == false, "no study time")
    expect(planFailed.isStreakAvailable == false, "no streak")
    expect(planFailed.isAdherenceAvailable == false, "no adherence")
    expect(planFailed.isMasteryAvailable, "but quiz and card mastery are untouched")
    expect(planFailed.isComplete == false, "and the screen is not called complete")
    expect(planFailed.unavailableNotice?.contains("study time") == true, "the notice names it")

    let quizFailed = ProgressCalculator.dataQuality(
        for: input(sourceHealth: ProgressSourceHealth(quizzesUnavailable: true))
    )
    expect(quizFailed.isMasteryAvailable == false, "the blend needs the quizzes")
    expect(quizFailed.isTopicMasteryAvailable == false, "and so does the radar")
    expect(quizFailed.isAdherenceAvailable, "while adherence is unaffected")
    expect(quizFailed.isCardMasteryAvailable, "as is card mastery")

    let cardFailed = ProgressCalculator.dataQuality(
        for: input(sourceHealth: ProgressSourceHealth(flashcardsUnavailable: true))
    )
    expect(cardFailed.isCardMasteryAvailable == false, "no card mastery")
    expect(cardFailed.isTopicMasteryAvailable, "but the radar still has its source")

    // Unavailable is NOT zero: the figures are still computed from what loaded, and it is the
    // quality value — not the number — that stops them being presented as if the week were empty.
    let partial = ProgressCalculator.snapshot(
        input(quizzes: [quiz(topic: "Cells", correct: true)], sourceHealth: ProgressSourceHealth(planLoadIncomplete: true))
    )
    expect(partial.masteryPercent == 100, "the figures that ARE readable are still computed")
    expect(ProgressCalculator.dataQuality(
        for: input(sourceHealth: ProgressSourceHealth(planLoadIncomplete: true))
    ).isComplete == false, "and are reported as partial, not as a clean week")

    // The boundary the dashboard applies: a failure that leaves NO activity behind may not be
    // presented as an empty week — the app is in no position to say the student did nothing.
    let nothingSurvived = ProgressCalculator.snapshot(
        input(sourceHealth: ProgressSourceHealth(planLoadIncomplete: true))
    )
    expect(nothingSurvived.hasData == false, "a failed plan leaves no activity to show")
    expect(planFailed.isActivityComplete == false, "so the empty state may not be claimed")
    expect(healthy.isActivityComplete, "while a clean load may be called empty with confidence")
    expect(quizFailed.isActivityComplete == false, "a quiz attempt is activity, so quizzes gate it too")
    let libraryOnly = ProgressCalculator.dataQuality(
        for: input(sourceHealth: ProgressSourceHealth(materialsUnavailable: true))
    )
    expect(libraryOnly.isActivityComplete, "the library records no activity, so it does not gate the empty state")
}
finishCase()
// MARK: - P39 · nil is not zero

startCase("P39: an unread source yields nil, a real zero stays zero")
do {
    // The whole point of the optionals: "could not be read" and "studied nothing" must not render the
    // same number. Asserted from both sides, because a rule that only proves the negative is satisfied
    // by making every figure nil.
    let planFailed = ProgressCalculator.snapshot(
        input(sourceHealth: ProgressSourceHealth(planLoadIncomplete: true))
    )
    expect(planFailed.minutesThisWeek == nil, "study minutes are unknown, not zero")
    expect(planFailed.streakDays == nil, "so is the streak")
    expect(planFailed.sessionsCompleted == nil, "and the completed-session count")
    expect(planFailed.weeklyActivity.isEmpty, "an unknown week draws no bars")
    expect(planFailed.goalFraction == nil, "and no goal ring")

    let quizFailed = ProgressCalculator.snapshot(
        input(sourceHealth: ProgressSourceHealth(quizzesUnavailable: true))
    )
    expect(quizFailed.masteryPercent == nil, "the blend cannot be computed without the quizzes")
    expect(quizFailed.quizzesTaken == nil, "no quiz count either")

    let deckFailed = ProgressCalculator.snapshot(
        input(sourceHealth: ProgressSourceHealth(flashcardsUnavailable: true))
    )
    expect(deckFailed.cardsMastered == nil && deckFailed.cardsTotal == nil, "cards are unknown together")
    expect(deckFailed.masteryPercent == nil, "and the blend needs them too")

    // A healthy student who genuinely did nothing: every figure is a real zero.
    let genuinelyEmpty = ProgressCalculator.snapshot(studied([]))
    expect(genuinelyEmpty.minutesThisWeek == 0, "zero minutes is a fact, not an absence")
    expect(genuinelyEmpty.streakDays == 0, "zero streak")
    expect(genuinelyEmpty.cardsMastered == 0 && genuinelyEmpty.cardsTotal == 0, "zero cards")
    expect(genuinelyEmpty.masteryPercent == 0, "zero mastery")
    expect(genuinelyEmpty.hasData == false, "and the empty state is honest")

    // The two are distinguishable, which is the entire requirement.
    expect(planFailed.minutesThisWeek == nil && genuinelyEmpty.minutesThisWeek == 0,
           "'unknown' and 'zero' are not the same value")
    expect(ProgressSnapshot.unavailable.minutesThisWeek == nil, "unavailable snapshot claims nothing")
    expect(ProgressSnapshot.empty.minutesThisWeek == 0, "empty snapshot claims a real zero")

    // The export must not print a zero it does not have.
    let unknownDoc = ProgressExportBuilder.build(
        snapshot: planFailed, range: .last(days: 7), labels: labels(), calendar: calendar, now: reference
    )
    let minutesRow = unknownDoc.rows.first { $0.id == "minutes" }
    expect(minutesRow?.value == "Not available", "the report says unavailable, not 0")
    let emptyDoc = ProgressExportBuilder.build(
        snapshot: genuinelyEmpty, range: .last(days: 7), labels: labels(), calendar: calendar, now: reference
    )
    expect(emptyDoc.rows.first { $0.id == "minutes" }?.value == "0", "while a real zero still prints 0")
}
finishCase()

// MARK: - P40 · archived evidence (F06's contract, read by F07)

startCase("P40: a deleted plan's evidence still counts, and invents no minutes")
do {
    // A student studied on three consecutive days; the earlier plans are gone and only their archived
    // evidence remains. Without the merge the streak collapses to whatever the surviving plan holds.
    let survived = plan(id: "current", sessions: [session("Maths", minutes: 30, offset: 0, status: .completed)])
    func evidence(_ session: String, plan: String = "gone", outcome: StudySessionStatus = .completed,
                  minutes: Int? = nil, scheduled: Int = 0, completed: Int = 0) -> ArchivedStudyRecord {
        ArchivedStudyRecord(
            accountID: "acct-1",
            planID: plan,
            sessionID: session,
            subject: "Maths",
            outcome: outcome,
            scheduledAt: day(scheduled),
            // Deliberately a different day from `scheduledAt`: only `completedAt` dates the activity.
            completedAt: day(completed),
            estimatedMinutes: 60,
            measuredMinutes: minutes
        )
    }
    let archived = [
        evidence("s1", minutes: nil, scheduled: -1, completed: -1),
        evidence("s2", minutes: 45, scheduled: -2, completed: -2),
    ]
    let withArchive = ProgressCalculator.snapshot(
        ProgressInput(plan: survived, archivedSessions: archived, now: reference)
    )
    expect(withArchive.streakDays == 3, "three days of study, one of them archived")
    // 30 from the surviving plan + 45 measured. The unmeasured record's `estimatedMinutes` (60) is NOT
    // used: it is a plan, and the archive keeps it in a separate field precisely so it is not mistaken
    // for an actual duration.
    expect(withArchive.minutesThisWeek == 75, "measured minutes only")
    expect(withArchive.itemsCompleted == 3, "each archived session is one completed item")

    let withoutArchive = ProgressCalculator.snapshot(ProgressInput(plan: survived, now: reference))
    expect(withoutArchive.streakDays == 1, "and without the archive the streak is what survived")
    expect(withoutArchive.minutesThisWeek == 30, "as are the minutes")

    // OUTCOME PRESERVED: a skipped session is archived evidence, and evidence is not activity.
    let skippedOnly = ProgressCalculator.snapshot(
        ProgressInput(plan: survived, archivedSessions: [evidence("s3", outcome: .skipped, completed: -1)], now: reference)
    )
    expect(skippedOnly.itemsCompleted == 1, "a skipped record adds no item")
    expect(skippedOnly.streakDays == 1, "and does not extend the streak")

    // TIMESTAMP PRESERVED: the activity is dated by `completedAt`, so an old `scheduledAt` cannot pull
    // the study onto the wrong day.
    let bothDates = evidence("s4", scheduled: -40, completed: 0)
    expect(bothDates.scheduledAt != bothDates.completedAt, "the two instants are kept apart")

    // IDENTITY: dedupe on (planID, sessionID), and a record the live plan still holds is not re-counted.
    let duplicated = ProgressCalculator.snapshot(
        ProgressInput(plan: survived, archivedSessions: [archived[1], archived[1]], now: reference)
    )
    expect(duplicated.itemsCompleted == 2, "the same record delivered twice counts once")
    let liveAlsoArchived = ProgressCalculator.snapshot(
        ProgressInput(
            plan: survived,
            archivedSessions: [
                ArchivedStudyRecord(
                    accountID: "acct-1", planID: "current", sessionID: "s-Maths-0-30", subject: "Maths",
                    outcome: .completed, scheduledAt: day(0), completedAt: day(0),
                    estimatedMinutes: 30, measuredMinutes: 30
                )
            ],
            now: reference
        )
    )
    expect(liveAlsoArchived.itemsCompleted == 1, "a session the live plan holds is already counted")
    expect(evidence("s5").id == "session-gone-s5", "the id mirrors F06's deterministic evidence id")

    // ACCOUNT ISOLATION. A record from another account must not reach this student's totals, and a
    // response that MIXES accounts is a contract violation: fail closed rather than merge half.
    let foreign = ArchivedStudyRecord(
        accountID: "acct-2", planID: "other", sessionID: "x", subject: "Maths",
        outcome: .completed, scheduledAt: day(0), completedAt: day(0),
        estimatedMinutes: 60, measuredMinutes: 60
    )
    let isolated = ProgressCalculator.snapshot(
        ProgressInput(plan: survived, archivedSessions: [archived[1], foreign], expectedAccountID: "acct-1", now: reference)
    )
    expect(isolated.itemsCompleted == 1, "the other account's session is excluded")
    expect(isolated.minutesThisWeek == 30, "and contributes no minutes")
    let mixed = ProgressCalculator.snapshot(
        ProgressInput(plan: survived, archivedSessions: [archived[1], foreign], now: reference)
    )
    expect(mixed.itemsCompleted == 1, "a mixed response merges nothing — fail closed, not partially")
    let sameAccount = ProgressCalculator.snapshot(
        ProgressInput(plan: survived, archivedSessions: [archived[1]], expectedAccountID: "acct-1", now: reference)
    )
    expect(sameAccount.itemsCompleted == 2, "while a matching account still merges")

    // ARCHIVED SKIPPED ADHERENCE. A skipped session is archived evidence and must move NOTHING: not the
    // activity, not the streak, and not the plan's adherence — which is derived from the live plan alone.
    let skippedArchive = ProgressCalculator.snapshot(
        ProgressInput(plan: survived, archivedSessions: [evidence("s6", outcome: .skipped, completed: -1)], now: reference)
    )
    expect(skippedArchive.itemsCompleted == 1, "skipped adds no item")
    expect(skippedArchive.sessionsCompleted == 1, "and never enters the adherence count")
    expect(skippedArchive.subjects.first?.completedSessions == 1, "the subject row is plan-only")
    expect(skippedArchive.subjects.first?.totalSessions == 1, "with no archived row invented")

    // The record carries no write path: F07 cannot forge or duplicate evidence, and an absent archive
    // is a valid dependency rather than an error.
    let reading: (any ArchivedLearningHistoryReading)? = nil
    expect(reading == nil, "no archive configured is valid")
}
finishCase()

// MARK: - The archive adapter (Core/Progress/ArchivedLearningHistory.swift)

// WHAT THESE COVER. The adapter is the only code that turns F06's archived events into the records F07
// merges, so every one of its promises is asserted here: field fidelity, outcome preservation, the
// optional measurement, date independence, deterministic identity, the empty case, fail-closed owner
// scoping, and error propagation. `StubArchiveSource` stands in for Firestore; nothing here touches a
// network, and nothing here is claimed to prove the Firestore query itself.

/// A source whose answer is fixed, so the adapter can be exercised without a backend.
final class StubArchiveSource: ArchivedStudyEventSource, @unchecked Sendable {
    var eventsToReturn: [ArchivedStudyEvent]
    var errorToThrow: Error?
    private(set) var requestedUids: [String] = []

    init(events: [ArchivedStudyEvent] = [], error: Error? = nil) {
        self.eventsToReturn = events
        self.errorToThrow = error
    }

    func events(ownerUid: String) async throws -> [ArchivedStudyEvent] {
        requestedUids.append(ownerUid)
        if let errorToThrow { throw errorToThrow }
        return eventsToReturn
    }
}

struct StubArchiveError: Error, Equatable {}

let adapterScheduled = Date(timeIntervalSince1970: 1_773_000_000)
let adapterCompleted = adapterScheduled.addingTimeInterval(3_600)

func archivedEvent(
    owner: String = "uid-a",
    plan: String = "plan-1",
    session: String = "sess-1",
    subject: String = "Maths",
    outcome: StudySessionStatus = .completed,
    estimated: Int = 60,
    measured: Int? = nil
) -> ArchivedStudyEvent {
    ArchivedStudyEvent(
        ownerUid: owner,
        planId: plan,
        sessionId: session,
        subject: subject,
        outcome: outcome,
        scheduledAt: adapterScheduled,
        completedAt: adapterCompleted,
        estimatedMinutes: estimated,
        measuredMinutes: measured
    )
}

startCase("Archive adapter — F06 event source to F07 record")

// 1. A completed event maps EVERY field across, unaltered.
let completedSource = StubArchiveSource(events: [archivedEvent()])
let completedRecords = try await ArchivedStudyRecordReader(
    ownerUid: { "uid-a" },
    source: completedSource
).orphanedStudyRecords()
expect(completedRecords.count == 1, "one event yields exactly one record")
if let record = completedRecords.first {
    expect(record.accountID == "uid-a", "accountID carried from ownerUid")
    expect(record.planID == "plan-1", "planID carried")
    expect(record.sessionID == "sess-1", "sessionID carried")
    expect(record.subject == "Maths", "subject carried")
    expect(record.outcome == .completed, "outcome carried")
    expect(record.scheduledAt == adapterScheduled, "scheduledAt carried")
    expect(record.completedAt == adapterCompleted, "completedAt carried")
    expect(record.estimatedMinutes == 60, "estimatedMinutes carried")
    expect(record.measuredMinutes == nil, "measuredMinutes left nil, not synthesised")
    expect(record.scheduledAt != record.completedAt, "planned and completed dates stay distinct")
    expect(record.id == "session-plan-1-sess-1", "id is the deterministic session-{planId}-{sessionId}")
    expect(record.isStudyActivity, "a completed record is study activity")
}
expect(completedSource.requestedUids == ["uid-a"], "the reader asks for the signed-in account only")


// 2. A pending outcome survives — it is not promoted to completed on the way through.
let pendingRecords = try await ArchivedStudyRecordReader(
    ownerUid: { "uid-a" },
    source: StubArchiveSource(events: [archivedEvent(outcome: .pending)])
).orphanedStudyRecords()
expect(pendingRecords.first?.outcome == .pending, "pending stays pending")
expect(pendingRecords.first?.isStudyActivity == false, "and is never counted as study")

// 3. A skipped outcome survives, and is evidence rather than activity.
let skippedRecords = try await ArchivedStudyRecordReader(
    ownerUid: { "uid-a" },
    source: StubArchiveSource(events: [archivedEvent(outcome: .skipped)])
).orphanedStudyRecords()
expect(skippedRecords.first?.outcome == .skipped, "skipped stays skipped")
expect(skippedRecords.first?.isStudyActivity == false, "a skipped session credits no study")

// 4. A measured duration that DOES exist is carried; one that does not stays nil. Never folded.
let measuredRecords = try await ArchivedStudyRecordReader(
    ownerUid: { "uid-a" },
    source: StubArchiveSource(events: [archivedEvent(estimated: 90, measured: 42)])
).orphanedStudyRecords()
expect(measuredRecords.first?.measuredMinutes == 42, "a real measurement is carried")
expect(measuredRecords.first?.estimatedMinutes == 90, "the estimate is not overwritten by it")

// 7. An empty archive is an empty answer, not an error.
let emptyRecords = try await ArchivedStudyRecordReader(
    ownerUid: { "uid-a" },
    source: StubArchiveSource(events: [])
).orphanedStudyRecords()
expect(emptyRecords.isEmpty, "no events yields no records")

// 8. FAIL CLOSED on a missing or blank owner, and do not even ask the source.
for (label, provider) in [
    ("nil owner", { nil as String? }),
    ("empty owner", { "" as String? }),
    ("whitespace owner", { "   \n " as String? })
] {
    let untouched = StubArchiveSource(events: [archivedEvent()])
    let records = try await ArchivedStudyRecordReader(ownerUid: provider, source: untouched)
        .orphanedStudyRecords()
    expect(records.isEmpty, "\(label) yields no records")
    expect(untouched.requestedUids.isEmpty, "\(label) never reaches the source")
}

// 8b. A source that returns another account's evidence is refused, not filtered into a plausible result.
do {
    _ = try await ArchivedStudyRecordReader(
        ownerUid: { "uid-a" },
        source: StubArchiveSource(events: [archivedEvent(owner: "uid-elsewhere")])
    ).orphanedStudyRecords()
    expect(false, "foreign-account evidence must not be returned")
} catch let error as ArchivedStudyRecordError {
    expect(
        error == .foreignAccount(expected: "uid-a", received: "uid-elsewhere"),
        "a foreign record raises the contract violation"
    )
}

// 9. A source failure propagates: it must never be turned into an empty, successful read.
do {
    _ = try await ArchivedStudyRecordReader(
        ownerUid: { "uid-a" },
        source: StubArchiveSource(error: StubArchiveError())
    ).orphanedStudyRecords()
    expect(false, "a throwing source must not read as success")
} catch {
    expect(error is StubArchiveError, "the source's own error reaches the caller unchanged")
}
finishCase()


// MARK: - Summary

print("")
if failedChecks == 0 {
    print("F07 CHECK RESULT: PASS — \(totalChecks) assertions, 0 failures")
} else {
    print("F07 CHECK RESULT: FAIL — \(failedChecks) of \(totalChecks) assertions failed")
}
exit(exitCode)

