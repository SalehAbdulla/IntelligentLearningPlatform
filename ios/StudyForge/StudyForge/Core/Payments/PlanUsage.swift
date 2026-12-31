//
//  PlanUsage.swift
//  StudyForge
//
//  F13 — how much of a plan's allowance the account has actually USED, as a seam.
//
//  WHY A PROTOCOL AND NOT A COUNT IN THE VIEW MODEL
//  -----------------------------------------------
//  "1 of 3 private groups" and "4 of 10 competitions this month" are the two numbers a student
//  checks against their plan, and neither is read from a store that exists yet: groups live in
//  `GroupStore`, competitions are not modelled at all. Putting the numbers behind this protocol means
//  the subscription screen can show the SHAPE of the answer today, labelled as sample data, and
//  replacing it is one conformance — no screen changes, and no number quietly hard-coded in a view.
//
//  WHY THE SAMPLE SAYS SO
//  ----------------------
//  `isSample` is on the protocol, not a flag the screen sets, so a screen cannot accidentally present
//  invented usage as real. The real provider returns `false`; this one returns `true` and every row it
//  feeds carries the "Sample" badge.
//

import Foundation

/// How much of the plan's allowance the account has used.
///
/// Every call is scoped to the uid it acts for, like the app's other stores: one student's usage must
/// never be shown to the next person who signs in on the same device.
protocol PlanUsageProviding: Sendable {

    /// Whether these numbers are sample data rather than a real count.
    var isSample: Bool { get }

    /// Private group spaces the account currently owns.
    func privateGroups(for uid: String) async throws -> Int

    /// Competitions the account has run in the current calendar month.
    func competitionsThisMonth(for uid: String) async throws -> Int
}

/// The labelled sample the app shows until groups and competitions are counted.
///
/// One group and four competitions: the pair a Plus subscriber plausibly has, so the row demonstrates
/// a used-of-limit line rather than a zero that could equally mean "nothing works".
struct SamplePlanUsageProvider: PlanUsageProviding {

    var isSample: Bool { true }

    func privateGroups(for uid: String) async throws -> Int { 1 }

    func competitionsThisMonth(for uid: String) async throws -> Int { 4 }
}

/// Nothing used, and nothing claimed: what a caller with no counter at all gets.
///
/// Not a sample, because it asserts nothing — zero is the honest answer for "we do not know of any".
struct EmptyPlanUsageProvider: PlanUsageProviding {

    var isSample: Bool { false }

    func privateGroups(for uid: String) async throws -> Int { 0 }

    func competitionsThisMonth(for uid: String) async throws -> Int { 0 }
}

/// The real counters: the groups this student actually owns, and the competitions they have started
/// this calendar month.
///
/// WHY THESE TWO SOURCES AND NOT A NEW STORE
/// -----------------------------------------
/// Both numbers already exist. `privateGroups` is the same rule `GroupListViewModel.ownedCount` uses
/// — `StudyGroup.isHost`, resolved by uid and falling back to the display name only for legacy
/// owner members — so the subscription screen and the group list cannot disagree about how many
/// spaces the student is using. `competitionsThisMonth` is `GroupQuizUsageStore`, the store the
/// competition screen itself enforces the Plus cap with, so the row quotes the number the gate uses
/// rather than a second copy of it.
///
/// A PUBLIC subject group is not counted: it is the shared class space a tutor opened, not one of the
/// student's own private revisions spaces, and the plan's allowance is about the latter.
struct StoredPlanUsageProvider: PlanUsageProviding {

    /// The groups store the group list reads.
    let groups: any GroupStore

    /// The signed-in student's display name, used ONLY for the legacy name match in `isHost` — the
    /// same fallback `GroupListViewModel` makes for a group whose owner has no uid.
    let meName: String

    /// Where the per-account competition counter lives. `nil` uses the store's own default, which is
    /// the same directory the competition screen writes to.
    var directory: URL? = nil

    /// These are real counts, so no "Sample" badge is drawn.
    var isSample: Bool { false }

    func privateGroups(for uid: String) async throws -> Int {
        let all = try await groups.all()
        return all.filter { group in
            !group.isPublicSubject && group.isHost(uid: uid, named: meName)
        }.count
    }

    func competitionsThisMonth(for uid: String) async throws -> Int {
        try await GroupQuizUsageStore(userID: uid, directory: directory).usage().competitionsStarted
    }
}
