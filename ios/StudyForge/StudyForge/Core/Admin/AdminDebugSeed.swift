//
//  AdminDebugSeed.swift
//  StudyForge
//
//  F12 — a DEBUG-only sample dataset so the admin screens can be exercised without a backend.
//
//  WHY THIS EXISTS
//  ---------------
//  `FileAdminDirectoryStore`, `FileModerationStore` and `FileTaxonomyStore` all start EMPTY on a fresh
//  device, deliberately: `users/{uid}` is a server query no device can synthesise, and inventing a
//  roster in a shipping build would be a lie about real people. The cost is that an admin screen is
//  unreachable in development — every K-screen renders its empty state — which makes the feature
//  impossible to demonstrate or review.
//
//  This seeder is the escape hatch, and it is the same kind the app already uses for the library
//  (`-seedLibrary`) and the demo session (`-seedDemo`): a launch argument, compiled out of Release, so
//  production can never fabricate an admin roster.
//
//  WHERE THE DATA COMES FROM
//  -------------------------
//  Two of the four sets are REUSED rather than reinvented — `PlatformUser.samples` and
//  `AuditEntry.samples` already exist for previews, and a second copy of the same fixtures would drift.
//  The other two are defined here because the existing samples do not satisfy what the screens need:
//
//    · the roster has no SUSPENDED account, so the suspend/reactivate path (K03) has nothing to act on;
//    · the queue has no COPYRIGHT report and only one PENDING one, so K04's workflow cannot be walked
//      end to end from a clean state.
//
//  Nothing here claims to be real: every id is prefixed so it is obviously a fixture, and the whole file
//  disappears from a Release build.
//

#if DEBUG

import Foundation

/// The sample dataset `-seedAdmin` puts behind the admin screens.
///
/// A plain value rather than a store: the four `InMemory*` stores already accept seeded arrays, so this
/// type only has to PRODUCE them. That keeps the seeder out of everyone else's files and the injection
/// point a parameter rather than a rewrite.
struct AdminDebugSeed: Sendable {

    /// The launch argument that turns the seed on.
    static let launchArgument = "-seedAdmin"

    /// Every account the directory should hold.
    ///
    /// The four preview samples (two students, a tutor and an admin) plus a SUSPENDED student, because
    /// the existing fixtures contain no suspended account — `AccountStatus` has the case and K03 has the
    /// action, but nothing in `samples` lets an admin try it.
    let users: [PlatformUser]

    /// Three OPEN reports — one each for spam, copyright and harassment.
    ///
    /// Copyright is deliberately included because `ContentReport.samples` has none, and all three are
    /// `.pending` so the queue starts in the state its workflow begins in.
    let reports: [ContentReport]

    /// The existing preview trail, reused whole.
    let audit: [AuditEntry]

    /// Five tags, so K06's list, its counts and its merge action all have something to show.
    let taxonomy: [TaxonomyTerm]

    // MARK: Entry points

    /// Whether the app was launched with `-seedAdmin`.
    ///
    /// Read from `ProcessInfo` rather than stored, so it answers correctly however early it is asked, and
    /// it is the ONLY thing the injection point has to call.
    static var isRequested: Bool { isRequested(arguments: ProcessInfo.processInfo.arguments) }

    /// Whether `arguments` contains the flag.
    ///
    /// Takes the argument list rather than reading `ProcessInfo` itself so the parsing is testable — the
    /// test runner's own launch arguments are not ours to set, and a check that could only be exercised
    /// by relaunching the process would be a check nobody runs.
    static func isRequested(arguments: [String]) -> Bool {
        arguments.contains(launchArgument)
    }

    /// The dataset to seed with, or `nil` when the argument was not passed.
    ///
    /// `nil` is the important half: a caller that seeds only when this is non-nil leaves the stores
    /// exactly as they are today when the flag is absent, which is what keeps this a debug hatch rather
    /// than a behaviour change.
    static func current() -> AdminDebugSeed? {
        isRequested ? sample : nil
    }

    /// The dataset itself.
    static let sample = AdminDebugSeed(
        users: PlatformUser.samples + [suspendedStudent],
        reports: sampleReports,
        audit: AuditEntry.samples,
        taxonomy: sampleTags
    )

    // MARK: The added roster entry

    /// A suspended student, so K03's "Reactivate" has a real row to act on.
    ///
    /// Suspended AND at risk (mastery below half), which is the combination an admin most needs to see:
    /// the account is locked out and was struggling before it was.
    private static let suspendedStudent = PlatformUser(
        id: "u_5",
        displayName: "Layla Ibrahim",
        email: "layla.ibrahim@example.test",
        role: .student,
        status: .suspended,
        masteryPercent: 31,
        joinedAt: .now.addingTimeInterval(-86_400 * 120),
        lastLoginAt: .now.addingTimeInterval(-86_400 * 21)
    )

    // MARK: The three open reports

    /// Three PENDING reports, one per reason the brief names.
    ///
    /// Their ids are prefixed `seed_r_` so a fixture is never mistaken for a record that came from
    /// `reports/{id}`.
    private static let sampleReports: [ContentReport] = [
        ContentReport(
            id: "seed_r_spam",
            kind: .summary,
            contentTitle: "Grammar essentials, chapter 2",
            contentPreview: "Buy now. Buy now. Buy now. Best notes on the platform, DM for the full pack...",
            reporterName: "Omar Hassan",
            reason: .spam,
            note: "Repeated the same advertising line eleven times.",
            reportedAt: .now.addingTimeInterval(-3_600 * 4)
        ),
        ContentReport(
            id: "seed_r_copyright",
            kind: .deck,
            contentTitle: "Cell biology — full textbook deck",
            contentPreview: "Page images lifted from a published revision guide, including the publisher mark...",
            reporterName: "Dr Ghassan AlShajjar",
            reason: .copyright,
            note: "Appears to reproduce a commercial book without permission.",
            reportedAt: .now.addingTimeInterval(-86_400)
        ),
        ContentReport(
            id: "seed_r_harassment",
            kind: .comment,
            contentTitle: "Reply in the Algorithms group",
            contentPreview: "Nobody wants your answers. Stop posting in here.",
            reporterName: "Sara Ali",
            reason: .harassment,
            note: "Second time from this account this week.",
            reportedAt: .now.addingTimeInterval(-3_600 * 30)
        ),
    ]

    // MARK: The five tags

    /// Five tags for K06.
    ///
    /// Tags rather than subjects because the tag list is the longer, more curatable one, and the mix of
    /// counts matters: three are in use and two are UNUSED, so the merge and the "unused" affordances
    /// both have something to bite on.
    private static let sampleTags: [TaxonomyTerm] = [
        TaxonomyTerm(id: "seed_t_1", name: "Databases", kind: .tag, usageCount: 24, sortIndex: 0),
        TaxonomyTerm(id: "seed_t_2", name: "Algorithms", kind: .tag, usageCount: 17, sortIndex: 1),
        TaxonomyTerm(id: "seed_t_3", name: "Normalisation", kind: .tag, usageCount: 6, sortIndex: 2),
        TaxonomyTerm(id: "seed_t_4", name: "Revision", kind: .tag, usageCount: 0, sortIndex: 3),
        TaxonomyTerm(id: "seed_t_5", name: "Exam prep", kind: .tag, usageCount: 0, sortIndex: 4),
    ]
}

#endif
