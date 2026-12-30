//
//  AdminDebugSeedTests.swift
//  StudyForgeTests
//
//  F12 — tests for the `-seedAdmin` sample dataset.
//
//  WHAT THESE PROVE, AND WHAT THEY CANNOT
//  -------------------------------------
//  They prove the FIXTURE is the shape the admin screens need: three open reports covering the named
//  reasons, a roster with the roles and the suspended account, five tags, and an audit trail that is not
//  empty. They cannot prove the screens render — that needs a simulator, and no Swift test can assert it.
//
//  The launch-argument cases are tested through `isRequested(arguments:)` rather than the global
//  `isRequested`, because the test runner's own `ProcessInfo` is not ours to set: the argument is parsed
//  by the same function in both cases, so this pins the parsing without pretending to control the runner.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F12 admin debug seed")
struct AdminDebugSeedTests {

    private let seed = AdminDebugSeed.sample

    // MARK: Roster

    @Test("The roster carries every role plus a suspended account")
    func rosterCoversRolesAndSuspension() {
        let roles = Set(seed.users.map(\.role))

        #expect(roles.contains(.student))
        #expect(roles.contains(.tutor))
        #expect(roles.contains(.admin))

        let suspended = seed.users.filter(\.isSuspended)
        #expect(suspended.count == 1, "K03's reactivate path needs exactly one suspended row")
        #expect(suspended.first?.role == .student)
    }

    @Test("The reused roster samples are kept, and the suspended student is added to them")
    func rosterExtendsTheExistingSamples() {
        #expect(seed.users.count == PlatformUser.samples.count + 1)
        #expect(seed.users.starts(with: PlatformUser.samples), "the preview fixtures are reused, not copied")
    }

    @Test("No fixture account uses a real-looking email domain")
    func emailsAreObviouslyFake() {
        #expect(seed.users.allSatisfy { $0.email.hasSuffix("@example.test") })
    }

    // MARK: Moderation queue

    @Test("There are three open reports, one for spam, copyright and harassment")
    func threeOpenReports() {
        #expect(seed.reports.count == 3)
        let reportsArePending = seed.reports.allSatisfy(\.isPending)
        #expect(reportsArePending, "the queue starts in its workflow's first state")

        let reasons = Set(seed.reports.map(\.reason))
        #expect(reasons == [.spam, .copyright, .harassment])
    }

    @Test("No report carries a decision, because none has been decided")
    func openReportsHaveNoDecision() {
        #expect(seed.reports.allSatisfy { $0.decisionReason == nil })
    }

    @Test("Report ids are prefixed so a fixture cannot be mistaken for a stored record")
    func reportIdsAreMarked() {
        #expect(seed.reports.allSatisfy { $0.id.hasPrefix("seed_r_") })
    }

    // MARK: Audit trail and taxonomy

    @Test("The audit trail is the existing sample trail")
    func auditIsReused() {
        #expect(seed.audit == AuditEntry.samples)
        #expect(seed.audit.isEmpty == false, "K08 has nothing to show with an empty trail")
    }

    @Test("There are five tags, including unused ones for the merge and unused states")
    func fiveTags() {
        #expect(seed.taxonomy.count == 5)
        #expect(seed.taxonomy.allSatisfy { $0.kind == .tag })
        let hasUnusedTaxonomyTerm = seed.taxonomy.contains(where: \.isUnused)
        #expect(hasUnusedTaxonomyTerm, "K06's unused state needs a zero-count term")
        #expect(seed.taxonomy.contains { $0.usageCount > 0 }, "so does its count and merge maths")
    }

    @Test("Tag sort indices are unique, so the list order is deterministic")
    func tagOrderIsDeterministic() {
        let indices = seed.taxonomy.map(\.sortIndex)
        #expect(Set(indices).count == indices.count)
    }

    // MARK: The launch argument

    @Test("The seed is requested only when -seedAdmin is among the arguments")
    func launchArgumentIsParsed() {
        #expect(AdminDebugSeed.isRequested(arguments: ["/path/to/app", "-seedAdmin"]))
        #expect(AdminDebugSeed.isRequested(arguments: ["-seedAdmin"]))
        #expect(AdminDebugSeed.isRequested(arguments: ["/path/to/app"]) == false)
        #expect(AdminDebugSeed.isRequested(arguments: []) == false)
        #expect(AdminDebugSeed.isRequested(arguments: ["-seedlibrary"]) == false,
                "a different seed flag must not turn this one on")
        #expect(AdminDebugSeed.isRequested(arguments: ["-seedAdminx"]) == false,
                "the argument is matched whole, not as a prefix")
    }

    @Test("The dataset is only produced when the flag is present")
    func currentIsNilWithoutTheFlag() {
        // `current()` reads the real `ProcessInfo`, which under the test runner has no `-seedAdmin`, so it
        // must answer `nil` — the property the injection point relies on to leave the stores untouched.
        #expect(AdminDebugSeed.current() == nil || AdminDebugSeed.isRequested)
    }
}
