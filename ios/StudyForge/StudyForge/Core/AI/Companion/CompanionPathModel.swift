import Foundation

@MainActor
@Observable
final class CompanionPathModel {

    private(set) var steps: [CompanionPathStep] = []
    private(set) var weakTopics: [TopicScore] = []
    private(set) var hasLoaded = false
    private(set) var isAdding = false
    private(set) var added = false
    private(set) var error: AppError? = nil

    private let masteryLoader: () async -> [TopicScore]
    private let plans: any StudyPlanStore
    private let clock: () -> Date

    init(mastery: @escaping () async -> [TopicScore], plans: any StudyPlanStore, clock: @escaping () -> Date = { .now }) {
        self.masteryLoader = mastery
        self.plans = plans
        self.clock = clock
    }

    var totalMinutes: Int { steps.reduce(0) { $0 + $1.step.minutes } }
    var isEmpty: Bool { hasLoaded && steps.isEmpty }
    var isBuiltFromWeakTopics: Bool { !weakTopics.isEmpty }

    func load() async {
        let scores = await masteryLoader()
        weakTopics = CompanionMastery.weakTopics(scores)
        steps = await CompanionPathPlanner.path(weakTopics: weakTopics, allTopics: scores)
        added = false
        hasLoaded = true
    }

    func addAll() async {
        guard !steps.isEmpty, !added, !isAdding else { return }
        isAdding = true
        defer { isAdding = false }
        let now = clock()
        let start = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now))?
            .addingTimeInterval(18 * 3_600) ?? now
        let sessions = CompanionPathPlanner.sessions(for: steps, startingAt: start)
        do {
            if var plan = try await plans.all().first {
                plan.sessions += sessions
                plan.updatedAt = now
                try await plans.add(plan)
            } else {
                try await plans.add(StudyPlan(
                    input: StudyPlanInput(subjects: steps.map(\.step.topic), weeklyHours: max(1, totalMinutes / 60), intensity: .balanced),
                    sessions: sessions,
                    createdAt: now,
                    updatedAt: now
                ))
            }
            added = true
        } catch {
            self.error = AppError.from(error)
        }
    }
}
