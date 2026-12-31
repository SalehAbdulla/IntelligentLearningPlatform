//
//  DemoSeeder.swift
//  StudyForge
//
//  DEBUG-only: writes a demo profile into the app's OWN stores, and removes only what it wrote.
//
//  THE ONE BOUNDARY
//  ----------------
//  This is not a second data path. It calls the same `MaterialStore.add`, `DeckStore.add`,
//  `StudyPlanStore.add`, … the screens call. What makes it safe is the `demo_` id prefix: every
//  document it creates is named `demo_…`, so "Clear demo data" deletes exactly those ids and can
//  never touch a real material, deck or plan — including one the student imported between seeding
//  and clearing.
//
//  WHY IT REFUSES A NON-STUDENT
//  -----------------------------
//  The fixtures are a student's world. Writing them under a tutor or admin account would show a
//  student's plan to an account that has no student plan, which is confusing rather than helpful.
//

import Foundation

#if DEBUG

/// The outcome of one seed or clear call, for the status line.
struct DemoSeedResult: Equatable, Sendable {
    var seeded: Int
    var cleared: Int
    var message: String
}

/// Writes and removes a demo profile through the container's real stores.
@MainActor
struct DemoSeeder {

    let container: AppContainer

    /// A `demo_` id is the marker. Kept as one function so the seeder and the clearer can never
    /// disagree about what counts as demo data.
    static func isDemo(_ id: String) -> Bool { id.hasPrefix("demo_") }

    // MARK: Seed

    /// Writes the profile's fixtures. Deterministic ids make this idempotent: seeding twice
    /// rewrites the same documents, so the counts after the second run are the same as the first.
    func seed(_ profile: DemoProfile) async throws -> DemoSeedResult {
        guard let role = container.session?.role, role == .student else {
            return DemoSeedResult(seeded: 0, cleared: 0,
                                  message: "Sign in as a student to seed demo data.")
        }
        // A real Firebase project's security rules deny the seeded documents (they carry none of
        // the owner/member fields those rules check), so a seed there would silently fail half way
        // through. Refuse up front rather than pretend: demo data is for the offline/emulator
        // build, where the stores are local files and the writes simply succeed.
        guard container.firebaseSource != .realProject else {
            return DemoSeedResult(seeded: 0, cleared: 0,
                                  message: "Demo seeding is unavailable on a Firebase project: run the offline build.")
        }
        let set = DemoFixtures.set(for: profile)
        var count = 0

        for material in set.materials {
            try await container.materials.add(material)
            count += 1
        }
        if let plan = set.plan {
            try await container.studyPlans.add(plan)
            count += 1
        }
        for deck in set.decks {
            try await container.decks.add(deck)
            count += 1
        }
        for quiz in set.quizzes {
            try await container.quizzes.add(quiz)
            count += 1
        }
        for notification in set.notifications {
            try await container.notifications.add(notification)
            count += 1
        }
        for group in set.groups {
            try await container.groups.add(group)
            count += 1
        }
        for thread in set.threads {
            try await container.coach.upsert(thread)
            count += 1
        }
        for summary in set.summaries {
            try await container.summaries.add(summary)
            count += 1
        }
        for collection in set.collections {
            try await container.bookmarks.add(collection)
            count += 1
        }
        for folder in set.folders {
            try await container.folders.add(folder)
            count += 1
        }

        return DemoSeedResult(seeded: count, cleared: 0,
                              message: "Seeded \(profile.title) · \(count) items")
    }

    // MARK: Clear

    /// Deletes every item whose id carries the `demo_` marker — and nothing else.
    ///
    /// The safety property is the id check, not a "last seeded" list: a student who imported a
    /// material while a demo was active must not lose it when the demo is cleared.
    func clear() async throws -> DemoSeedResult {
        var count = 0

        for material in try await container.materials.all() where Self.isDemo(material.id) {
            try await container.materials.delete(id: material.id)
            count += 1
        }
        for plan in try await container.studyPlans.all() where Self.isDemo(plan.id) {
            try await container.studyPlans.delete(id: plan.id)
            count += 1
        }
        for deck in try await container.decks.all() where Self.isDemo(deck.id) {
            try await container.decks.delete(id: deck.id)
            count += 1
        }
        for quiz in try await container.quizzes.all() where Self.isDemo(quiz.id) {
            try await container.quizzes.delete(id: quiz.id)
            count += 1
        }
        for notification in try await container.notifications.all() where Self.isDemo(notification.id) {
            try await container.notifications.delete(id: notification.id)
            count += 1
        }
        for group in try await container.groups.all() where Self.isDemo(group.id) {
            try await container.groups.delete(id: group.id)
            count += 1
        }
        for thread in try await container.coach.threads() where Self.isDemo(thread.id) {
            try await container.coach.deleteThread(id: thread.id)
            count += 1
        }
        for summary in try await container.summaries.all() where Self.isDemo(summary.id) {
            try await container.summaries.delete(id: summary.id)
            count += 1
        }
        for collection in try await container.bookmarks.all() where Self.isDemo(collection.id) {
            try await container.bookmarks.delete(id: collection.id)
            count += 1
        }
        for folder in try await container.folders.all() where Self.isDemo(folder.id) {
            try await container.folders.delete(id: folder.id)
            count += 1
        }

        return DemoSeedResult(seeded: 0, cleared: count,
                              message: count == 0 ? "Nothing to clear" : "Cleared \(count) items")
    }

    /// The ids currently present, so the Developer section can say "Demo data active".
    func activeCount() async -> Int {
        var count = 0
        count += ((try? await container.materials.all()) ?? []).filter { Self.isDemo($0.id) }.count
        count += ((try? await container.studyPlans.all()) ?? []).filter { Self.isDemo($0.id) }.count
        count += ((try? await container.decks.all()) ?? []).filter { Self.isDemo($0.id) }.count
        count += ((try? await container.quizzes.all()) ?? []).filter { Self.isDemo($0.id) }.count
        count += ((try? await container.notifications.all()) ?? []).filter { Self.isDemo($0.id) }.count
        count += ((try? await container.groups.all()) ?? []).filter { Self.isDemo($0.id) }.count
        count += ((try? await container.coach.threads()) ?? []).filter { Self.isDemo($0.id) }.count
        count += ((try? await container.summaries.all()) ?? []).filter { Self.isDemo($0.id) }.count
        count += ((try? await container.bookmarks.all()) ?? []).filter { Self.isDemo($0.id) }.count
        count += ((try? await container.folders.all()) ?? []).filter { Self.isDemo($0.id) }.count
        return count
    }
}

#endif
