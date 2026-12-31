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

    /// F14-g — the roster a DEBUG build seeds its directory with when it is empty, so the staff
    /// composer's audience picker has real people to pick (the seeded demo accounts + a handful of
    /// students). A live build's `FileAdminDirectoryStore` starts empty; without this the composer
    /// read "Students 0 people / Tutors 0 people" and the user search found nobody.
    static func seededDirectoryAccounts(now: Date = .now) -> [PlatformUser] {
        var accounts = DemoAccounts.all.map { account in
            PlatformUser(
                // The demo session's own uid — a "specific user" send matches on uid OR email,
                // so this makes the roster row land on the account you sign in with.
                id: DemoAccounts.sessionUid(for: account),
                displayName: account.displayName,
                email: account.email,
                role: account.role,
                lastLoginAt: now.addingTimeInterval(-3_600)
            )
        }
        for i in 0..<12 {
            accounts.append(PlatformUser(
                id: "seed_student_\(i)",
                displayName: "Student \(i + 1)",
                email: "student\(i + 1)@studyforge.test",
                role: .student,
                lastLoginAt: now.addingTimeInterval(-Double(i + 1) * 3_600)
            ))
        }
        return accounts
    }

    /// F14 — a tutor's / admin's own inbox, so opening the bell from the staff demo shows real
    /// rows instead of an empty "Nothing new". Staff do not get a student's study reminders or a
    /// quiz; what they actually get is work for them: drafts to review, a course announcement, a
    /// weekly digest. A tutor gets the review queue; an admin gets the moderation queue + digest.
    static func staffNotifications(for role: AppRole, now: Date = .now) -> [StudyNotification] {
        switch role {
        case .tutor:
            [
                StudyNotification(
                    id: "staff_demo_tutor_1", kind: .system,
                    title: "3 drafts to review",
                    body: "Your students submitted summaries and flashcards for approval.",
                    target: .group, isRead: false,
                    createdAt: now.addingTimeInterval(-12 * 60)
                ),
                StudyNotification(
                    id: "staff_demo_tutor_2", kind: .system,
                    title: "New submission",
                    body: "Sara Ali submitted a quiz for IT8108.",
                    target: .progress, isRead: false,
                    createdAt: now.addingTimeInterval(-2 * 3_600)
                ),
                StudyNotification(
                    id: "staff_demo_tutor_3", kind: .system,
                    title: "Weekly digest",
                    body: "Your courses had 128 students active this week.",
                    target: .progress, isRead: true,
                    createdAt: now.addingTimeInterval(-86_400)
                ),
            ]
        case .admin:
            [
                StudyNotification(
                    id: "staff_demo_admin_1", kind: .system,
                    title: "4 reports to moderate",
                    body: "Content reported by students is waiting in the moderation queue.",
                    target: .group, isRead: false,
                    createdAt: now.addingTimeInterval(-8 * 60)
                ),
                StudyNotification(
                    id: "staff_demo_admin_2", kind: .system,
                    title: "Weekly digest",
                    body: "128 accounts, 47 active this week, 6 at risk.",
                    target: .progress, isRead: true,
                    createdAt: now.addingTimeInterval(-86_400)
                ),
            ]
        case .student:
            []
        }
    }
}

#endif
