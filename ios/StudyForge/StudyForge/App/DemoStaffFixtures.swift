//
//  DemoStaffFixtures.swift
//  StudyForge
//
//  DEBUG-only demo data for the two staff roles: Tutor Studio (J01) and Administration (K01).
//
//  WHY THESE ARE OFFLINE FIXTURES, NOT A SEEDER
//  ---------------------------------------------
//  Admin aggregates (accounts, moderation queue, the AI counter) cannot be seeded into a real
//  project safely — the security rules would refuse the documents and the numbers would be a
//  mixture of real and fake. So, like the student profiles, these are built as an in-memory
//  container (`AppContainer.demoOfflineStaff`) and reached with a launch argument; the picker in
//  each dashboard's Development card switches between them.
//
//  Everything is relative to `now`, so "active this week" and "at risk" stay true whenever the
//  demo is run, and the ids are deterministic so two loads can never disagree.
//

import Foundation

#if DEBUG

// MARK: - Profiles

/// The staff demo profiles: the picker in the Development card lists them.
enum DemoStaffProfile: String, CaseIterable, Identifiable, Sendable {
    case tutorEmpty
    case tutorBusy
    case tutorEdge
    case adminEmpty
    case adminBusy
    case adminEdge

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tutorEmpty: "Tutor · Empty"
        case .tutorBusy: "Tutor · Busy"
        case .tutorEdge: "Tutor · Edge"
        case .adminEmpty: "Admin · Empty"
        case .adminBusy: "Admin · Busy"
        case .adminEdge: "Admin · Edge"
        }
    }

    /// The role this profile's container is signed in as.
    var role: AppRole {
        switch self {
        case .tutorEmpty, .tutorBusy, .tutorEdge: .tutor
        case .adminEmpty, .adminBusy, .adminEdge: .admin
        }
    }
}

/// One staff profile's fixtures: the course store's seeds and the admin-side counts.
struct DemoStaffFixtureSet: Sendable {
    var courses: [Course] = []
    var enrollments: [Enrollment] = []
    var reviewItems: [ReviewItem] = []
    var accounts: [PlatformUser] = []
    var reports: [ContentReport] = []
    /// The AI governor: `usedToday` seeded and, for the ceiling case, `limitOverride`.
    var aiUsedToday: Int = 0
    var aiLimitOverride: Int? = nil

    /// The "Platform usage" row's five counts (Admin only). Zero by default.
    var libraryCount: Int = 0
    var summaryCount: Int = 0
    var flashcardCount: Int = 0
    var quizCount: Int = 0
    var groupCount: Int = 0
}

/// Builders for the six staff profiles. Pure, deterministic `demo_`-prefixed ids, dates relative
/// to `now`.
enum DemoStaffFixtures {

    static func set(for profile: DemoStaffProfile, now: Date = .now) -> DemoStaffFixtureSet {
        switch profile {
        case .tutorEmpty: .init()
        case .tutorBusy: tutorBusy(now: now)
        case .tutorEdge: tutorEdge(now: now)
        case .adminEmpty: .init()
        case .adminBusy: adminBusy(now: now)
        case .adminEdge: adminEdge(now: now)
        }
    }

    static func uids(_ prefix: String, count: Int) -> [String] {
        (0..<count).map { "\(prefix)_uid_\($0)" }
    }
}

#endif
