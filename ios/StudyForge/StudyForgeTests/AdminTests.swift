//
//  AdminTests.swift
//  StudyForgeTests
//
//  Tests for F12's routing policy, AI configuration, store and the K07 admin screen.
//

import Foundation
import Testing
@testable import StudyForge

// MARK: - Policy

@Suite("AI routing policy (F12)")
struct AIRoutingPolicyTests {

    private let summarizePreference = AITask.summarize.tierPreference  // [onDevice, firebaseAI, cloudFunction]

    @Test("On-device first puts the device ahead of every cloud tier")
    func onDeviceFirst() {
        let ordered = AIRoutingPolicy.onDeviceFirst.ordered(summarizePreference)
        #expect(ordered.first == .onDevice)
        #expect(ordered == [.onDevice, .firebaseAI, .cloudFunction])
    }

    @Test("Cloud first moves the device behind the cloud tiers, keeping their order")
    func cloudFirst() {
        let ordered = AIRoutingPolicy.cloudFirst.ordered(summarizePreference)
        #expect(ordered == [.firebaseAI, .cloudFunction, .onDevice])
    }

    @Test("On-device only drops every cloud tier")
    func offlineOnly() {
        let ordered = AIRoutingPolicy.offlineOnly.ordered(summarizePreference)
        #expect(ordered == [.onDevice])
    }

    @Test("A task that cannot run on-device has no candidates under on-device only")
    func offlineOnlyDropsEverythingForCloudOnlyTasks() {
        // `coachAnswer` leads with the cloud but keeps the device as a fallback, so it survives; a
        // task whose preference has NO on-device tier would not. This asserts the filter's edge.
        let ordered = AIRoutingPolicy.offlineOnly.ordered([.firebaseAI, .cloudFunction])
        #expect(ordered.isEmpty)
    }

    @Test("The policy never invents a tier the task did not ask for")
    func policyDoesNotAddTiers() {
        for policy in AIRoutingPolicy.allCases {
            let ordered = policy.ordered([.firebaseAI])
            #expect(ordered.allSatisfy { $0 == .firebaseAI })
        }
    }
}

// MARK: - Configuration

@Suite("AI configuration (F12)")
struct AIConfigurationTests {

    @Test("The default is the shipped behaviour")
    func defaults() {
        #expect(AIConfiguration.default.policy == .onDeviceFirst)
        #expect(AIConfiguration.default.monthlyQuotaOverride == nil)
        #expect(AIConfiguration.default.isDefault)
    }

    @Test("An override wins, and no override falls back to the plan")
    func effectiveQuota() {
        #expect(AIConfiguration().effectiveQuota(planLimit: 20) == 20)
        #expect(AIConfiguration(policy: .cloudFirst, monthlyQuotaOverride: 50).effectiveQuota(planLimit: 20) == 50)
    }

    @Test("A configuration round-trips through JSON")
    func codableRoundTrip() throws {
        let original = AIConfiguration(policy: .offlineOnly, monthlyQuotaOverride: 5)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(AIConfiguration.self, from: data)
        #expect(decoded == original)
    }
}

// MARK: - Store

@Suite("AI configuration store (F12)")
struct AIConfigurationStoreTests {

    @Test("An untouched store reports the shipped defaults")
    func defaultsBeforeAnySave() async throws {
        let store = InMemoryAIConfigurationStore()
        #expect(try await store.configuration() == .default)
        #expect(try await store.auditLog().isEmpty)
    }

    @Test("Saving the configuration reads back")
    func saveReadsBack() async throws {
        let store = InMemoryAIConfigurationStore()
        try await store.save(AIConfiguration(policy: .cloudFirst, monthlyQuotaOverride: 10))
        #expect(try await store.configuration().policy == .cloudFirst)
        #expect(try await store.configuration().monthlyQuotaOverride == 10)
    }

    @Test("The audit trail grows and reads newest first")
    func auditTrailIsAppendOnlyAndNewestFirst() async throws {
        let store = InMemoryAIConfigurationStore()
        let older = AuditEntry(
            action: .aiConfigChanged, actorName: "A", detail: "first",
            createdAt: .now.addingTimeInterval(-60)
        )
        let newer = AuditEntry(action: .aiConfigChanged, actorName: "A", detail: "second")

        try await store.record(older)
        try await store.record(newer)

        #expect(try await store.auditLog().map(\.detail) == ["second", "first"])
    }

    @Test("The in-memory store surfaces a forced failure")
    func inMemoryFailureIsReported() async {
        let store = InMemoryAIConfigurationStore()
        await store.forceFailure(.storageFailed)
        await #expect(throws: AdminError.self) {
            try await store.configuration()
        }
    }

    @Test("The file store persists the settings and the trail across instances")
    func fileStorePersists() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("admin-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let writer = FileAIConfigurationStore(directory: directory)
        try await writer.save(AIConfiguration(policy: .offlineOnly, monthlyQuotaOverride: 5))
        try await writer.record(AuditEntry(action: .aiConfigChanged, actorName: "A", detail: "changed"))

        let reader = FileAIConfigurationStore(directory: directory)
        #expect(try await reader.configuration().policy == .offlineOnly)
        #expect(try await reader.configuration().monthlyQuotaOverride == 5)
        #expect(try await reader.auditLog().count == 1)
    }

    @Test("Admin failures map to the app's single user-facing error")
    func errorMapsToAppError() {
        let expected = AppError.server(reference: "admin-store-failed")
        #expect(AdminError.storageFailed.asAppError == expected)
        #expect(AppError.from(AdminError.storageFailed) == expected)
    }
}

// MARK: - K07 screen

@Suite("Admin AI settings (F12)")
@MainActor
struct AIAdminViewModelTests {

    /// A router with both engines available, so the policy's effect is observable.
    private func router(governor: AICostGovernor) -> AIRouter {
        AIRouter(
            providers: [
                .onDevice: MockProvider(tier: .onDevice, latency: .zero),
                .firebaseAI: MockProvider(tier: .firebaseAI, latency: .zero),
            ],
            governor: governor
        )
    }

    private func model(
        store: any AIConfigurationStore = InMemoryAIConfigurationStore()
    ) -> (AIAdminViewModel, AIRouter, AICostGovernor) {
        let governor = AICostGovernor(plan: .free)
        let router = router(governor: governor)
        let viewModel = AIAdminViewModel(
            store: store,
            router: router,
            governor: governor,
            actorName: "Shahad Ashoor"
        )
        return (viewModel, router, governor)
    }

    @Test("Loading an untouched store shows the shipped defaults and no changes to save")
    func loadDefaults() async {
        let (viewModel, _, _) = model()

        await viewModel.load()

        #expect(viewModel.policy == .onDeviceFirst)
        #expect(viewModel.usesPlanDefaultQuota)
        #expect(viewModel.hasChanges == false)
        #expect(viewModel.auditLog.isEmpty)
    }

    @Test("Changing the policy offers a save")
    func changingPolicyOffersSave() async {
        let (viewModel, _, _) = model()
        await viewModel.load()

        viewModel.policy = .cloudFirst

        #expect(viewModel.hasChanges)
    }

    @Test("Saving persists the settings, applies them to the live router, and records the change")
    func saveAppliesAndRecords() async throws {
        let store = InMemoryAIConfigurationStore()
        let (viewModel, router, governor) = model(store: store)
        await viewModel.load()

        viewModel.policy = .cloudFirst
        viewModel.usesPlanDefaultQuota = false
        viewModel.quotaOverride = 10
        await viewModel.save()

        #expect(viewModel.didSave)
        #expect(viewModel.hasChanges == false, "the saved settings are now the loaded ones")

        // Persisted.
        #expect(try await store.configuration().policy == .cloudFirst)
        #expect(try await store.configuration().monthlyQuotaOverride == 10)

        // Applied to the objects that actually enforce them.
        #expect(router.policy == .cloudFirst)
        #expect(governor.limitOverride == 10)
        #expect(governor.limit == 10, "the override moves the real ceiling, not just the screen")

        // And recorded.
        let trail = try await store.auditLog()
        #expect(trail.count == 1)
        #expect(trail.first?.actorName == "Shahad Ashoor")
        #expect(trail.first?.action == .aiConfigChanged)
        #expect(viewModel.auditLog.count == 1)
    }

    @Test("The plan default clears the override rather than freezing today's number")
    func planDefaultClearsTheOverride() async throws {
        let store = InMemoryAIConfigurationStore(configuration: AIConfiguration(monthlyQuotaOverride: 50))
        let (viewModel, _, governor) = model(store: store)
        await viewModel.load()
        #expect(viewModel.usesPlanDefaultQuota == false)

        viewModel.usesPlanDefaultQuota = true
        await viewModel.save()

        #expect(try await store.configuration().monthlyQuotaOverride == nil)
        #expect(governor.limitOverride == nil)
        #expect(governor.limit == governor.plan.monthlyAIGenerationLimit)
    }

    @Test("The cost readout follows the ceiling that would apply")
    func costReadoutFollowsTheCeiling() async {
        let (viewModel, _, governor) = model()
        await viewModel.load()

        #expect(viewModel.effectiveQuota == governor.plan.monthlyAIGenerationLimit)
        #expect(viewModel.usedThisMonth == 0)

        viewModel.usesPlanDefaultQuota = false
        viewModel.quotaOverride = 5
        #expect(viewModel.effectiveQuota == 5)
    }

    @Test("A store that refuses the write is reported rather than swallowed")
    func storeFailureIsReported() async {
        let store = InMemoryAIConfigurationStore()
        let (viewModel, _, _) = model(store: store)
        await viewModel.load()
        await store.forceFailure(.storageFailed)

        viewModel.policy = .offlineOnly
        await viewModel.save()

        #expect(viewModel.error == AppError.server(reference: "admin-store-failed"))
        #expect(viewModel.didSave == false)
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() async {
        let (viewModel, _, _) = model()
        await viewModel.load()

        #expect(viewModel.title == L10n.adminTitle.string)
        #expect(viewModel.policyLabel == L10n.adminPolicyLabel.string)
        #expect(viewModel.saveTitle == L10n.adminSave.string)
        #expect(viewModel.quotaValueTitle(20) == L10n.adminQuotaValue.string(20))
        #expect(AIRoutingPolicy.cloudFirst.title == L10n.adminPolicyCloudFirst.string)
        #expect(AuditAction.aiConfigChanged.title == L10n.adminAuditConfigChanged.string)
    }
}

// MARK: - Directory

@Suite("Admin directory (F12)")
@MainActor
struct AdminDirectoryTests {

    private func student(id: String, lastLoginDaysAgo: Int, mastery: Int = 70) -> PlatformUser {
        PlatformUser(
            id: id,
            displayName: "Student \(id)",
            email: "\(id)@example.test",
            role: .student,
            masteryPercent: mastery,
            lastLoginAt: .now.addingTimeInterval(-Double(lastLoginDaysAgo) * 86_400)
        )
    }

    @Test("The store returns accounts most recently active first")
    func ordersByActivity() async throws {
        let store = InMemoryAdminDirectoryStore(seededWith: [
            student(id: "old", lastLoginDaysAgo: 9),
            student(id: "new", lastLoginDaysAgo: 1),
        ])
        #expect(try await store.users().map(\.id) == ["new", "old"])
    }

    @Test("The store saves and looks up an account")
    func saveAndLookUp() async throws {
        let store = InMemoryAdminDirectoryStore()
        try await store.save(student(id: "a", lastLoginDaysAgo: 1))
        #expect(try await store.user(id: "a")?.id == "a")
        #expect(try await store.user(id: "nope") == nil)
    }

    @Test("The file store persists the directory across instances")
    func fileStorePersists() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("directory-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        try await FileAdminDirectoryStore(directory: directory).save(student(id: "a", lastLoginDaysAgo: 1))
        #expect(try await FileAdminDirectoryStore(directory: directory).user(id: "a")?.id == "a")
    }

    @Test("Risk is a stated rule, not a hidden score")
    func riskRule() {
        // Recent and mastering.
        #expect(student(id: "a", lastLoginDaysAgo: 1, mastery: 80).isAtRisk == false)
        // Gone quiet for a fortnight.
        #expect(student(id: "b", lastLoginDaysAgo: 20, mastery: 80).isAtRisk)
        // Mastery under half.
        #expect(student(id: "c", lastLoginDaysAgo: 1, mastery: 40).isAtRisk)
        // A tutor is not "at risk": the flag is about students.
        let tutor = PlatformUser(displayName: "Dr", email: "d@example.test", role: .tutor, masteryPercent: 0)
        #expect(tutor.isAtRisk == false)
    }

    @Test("Active this week counts only recent sign-ins")
    func activeThisWeek() {
        #expect(student(id: "a", lastLoginDaysAgo: 3).isActive())
        #expect(student(id: "b", lastLoginDaysAgo: 10).isActive() == false)
    }
}

@Suite("Admin accounts screen (F12)")
@MainActor
struct AdminUsersViewModelTests {

    private func model() -> (AdminUsersViewModel, InMemoryAdminDirectoryStore, InMemoryAIConfigurationStore) {
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Shahad Ashoor",
            actorRole: .admin
        )
        return (viewModel, store, audit)
    }

    @Test("An empty directory shows the empty state")
    func emptyDirectory() async {
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(),
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self",
            actorName: "Admin"
        )
        await viewModel.load()
        #expect(viewModel.users.isEmpty)
    }

    @Test("Search and the role filter both narrow the list, and both count as filtered-empty")
    func searchAndFilter() async {
        let (viewModel, _, _) = model()
        await viewModel.load()

        viewModel.query = "omar"
        #expect(viewModel.visibleUsers.map(\.displayName) == ["Omar Hassan"])

        viewModel.query = ""
        viewModel.roleFilter = .tutor
        #expect(viewModel.visibleUsers.allSatisfy { $0.role == .tutor })

        viewModel.query = "zzzz"
        #expect(viewModel.visibleUsers.isEmpty)
        #expect(viewModel.isFilteredEmpty, "accounts exist, the search hid them")
    }

    @Test("A role change persists and is recorded in the trail")
    func roleChangeIsAudited() async throws {
        let (viewModel, store, audit) = model()
        await viewModel.load()
        let student = try #require(viewModel.users.first { $0.role == .student })

        await viewModel.setRole(.tutor, for: student)

        #expect(try await store.user(id: student.id)?.role == .tutor)
        let trail = try await audit.auditLog()
        #expect(trail.count == 1)
        #expect(trail.first?.action == .roleChanged)
        #expect(trail.first?.actorName == "Shahad Ashoor")
    }

    @Test("Suspending flips the status and reactivating flips it back, both recorded")
    func suspensionToggles() async throws {
        let (viewModel, store, audit) = model()
        await viewModel.load()
        let student = try #require(viewModel.users.first { $0.role == .student })
        #expect(student.isSuspended == false)

        await viewModel.toggleSuspension(student)
        #expect(try await store.user(id: student.id)?.isSuspended == true)

        let suspended = try #require(viewModel.user(id: student.id))
        await viewModel.toggleSuspension(suspended)
        #expect(try await store.user(id: student.id)?.isSuspended == false)

        #expect(try await audit.auditLog().count == 2)
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() async {
        let (viewModel, _, _) = model()
        await viewModel.load()

        #expect(viewModel.title == L10n.adminUsersTitle.string)
        #expect(viewModel.emptyTitle == L10n.adminUsersEmptyTitle.string)
        #expect(viewModel.suspendTitle == L10n.adminSuspend.string)
        #expect(AuditAction.roleChanged.title == L10n.adminAuditRoleChanged.string)
        #expect(AccountStatus.suspended.title == L10n.adminStatusSuspended.string)
    }

    // MARK: Self-action protection (K03)

    @Test("An admin cannot change their own role, and nothing is written")
    func cannotChangeOwnRole() async throws {
        let me = PlatformUser(id: "admin_self", displayName: "Shahad Ashoor",
                              email: "admin@studyforge.test", role: .admin)
        let store = InMemoryAdminDirectoryStore(seededWith: [me])
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Shahad Ashoor"
        )
        await viewModel.load()

        let didChange = await viewModel.setRole(.student, for: me)

        #expect(didChange == false)
        #expect(try await store.user(id: "admin_self")?.role == .admin, "the role is untouched")
        #expect(try await audit.auditLog().isEmpty, "and nothing is recorded")
    }

    @Test("An admin cannot suspend their own account, and nothing is written")
    func cannotSuspendSelf() async throws {
        let me = PlatformUser(id: "admin_self", displayName: "Shahad Ashoor",
                              email: "admin@studyforge.test", role: .admin)
        let store = InMemoryAdminDirectoryStore(seededWith: [me])
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Shahad Ashoor"
        )
        await viewModel.load()

        let didChange = await viewModel.toggleSuspension(me)

        #expect(didChange == false)
        #expect(try await store.user(id: "admin_self")?.isSuspended == false)
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("Another account is still changeable, so the guard is not a blanket refusal")
    func anotherAccountIsStillChangeable() async throws {
        let me = PlatformUser(id: "admin_self", displayName: "Shahad Ashoor",
                              email: "admin@studyforge.test", role: .admin)
        let other = PlatformUser(id: "u_other", displayName: "Omar Hassan",
                                 email: "omar@studyforge.test", role: .student)
        let store = InMemoryAdminDirectoryStore(seededWith: [me, other])
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Shahad Ashoor"
        )
        await viewModel.load()

        let didChange = await viewModel.setRole(.tutor, for: other)

        #expect(didChange)
        #expect(try await store.user(id: "u_other")?.role == .tutor)
        #expect(try await audit.auditLog().count == 1)
    }

    // MARK: Activity log (K03)

    @Test("The activity log shows only the entries recorded against that account")
    func activityLogFiltersToTheSubject() async throws {
        // Explicit, distinct timestamps: the newest-first order asserted below must not depend on how
        // close together three `Date.now` reads happen to land.
        let first = Date(timeIntervalSince1970: 1_700_000_000)
        let audit = InMemoryAIConfigurationStore(auditLog: [
            AuditEntry(id: "a1", action: .roleChanged, actorName: "Admin",
                       detail: "Omar Hassan: Student → Tutor",
                       createdAt: first),
            AuditEntry(id: "a2", action: .accountSuspended, actorName: "Admin",
                       detail: "Sara Ali: Suspended",
                       createdAt: first.addingTimeInterval(60)),
            AuditEntry(id: "a3", action: .roleChanged, actorName: "Admin",
                       detail: "Omar Hassan: Tutor → Student",
                       createdAt: first.addingTimeInterval(120)),
        ])
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples),
            audit: audit,
            actorId: "admin_self",
            actorName: "Admin"
        )
        await viewModel.load()

        let omar = try #require(viewModel.users.first { $0.displayName == "Omar Hassan" })
        let sara = try #require(viewModel.users.first { $0.displayName == "Sara Ali" })

        // Filtered to that subject — Sara's entry is absent from Omar's log — and NEWEST first, which
        // is the order `AdminUsersViewModel.activityLog` and K03's sheet both document. The previous
        // expectation was oldest-first, which the implementation has never returned: it failed on
        // `9c6b46ba` too, before any K05 work.
        #expect(viewModel.activityLog(for: omar).map(\.id) == ["a3", "a1"])
        #expect(viewModel.activityLog(for: sara).map(\.id) == ["a2"])
    }

    @Test("An account with no recorded actions has an empty activity log")
    func activityLogIsEmptyForAnUntouchedAccount() async throws {
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples),
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self",
            actorName: "Admin"
        )
        await viewModel.load()

        let omar = try #require(viewModel.users.first { $0.displayName == "Omar Hassan" })
        #expect(viewModel.activityLog(for: omar).isEmpty)
    }

    @Test("A trail read that fails leaves the roster usable rather than blanking it")
    func trailFailureDoesNotBlankTheRoster() async {
        let audit = InMemoryAIConfigurationStore()
        await audit.forceFailure(.storageFailed)
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples),
            audit: audit,
            actorId: "admin_self",
            actorName: "Admin"
        )

        await viewModel.load()

        #expect(viewModel.users.count == PlatformUser.samples.count)
        #expect(viewModel.auditEntries.isEmpty)
    }

    // MARK: Validation before writing (K03)

    @Test("An action on an account that is no longer there is refused, and nothing is written")
    func refusesWhenTheAccountHasGone() async throws {
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()

        // The row a sheet opened with, for an account that has since gone: the id is not in the store,
        // which is precisely what the action layer has to notice for itself.
        let stale = PlatformUser(id: "ghost", displayName: "Gone",
                                 email: "gone@studyforge.test", role: .student)

        let didChange = await viewModel.setRole(.tutor, for: stale)

        #expect(didChange == false)
        #expect(viewModel.validationMessage == AdminCopy.accountGone)
        #expect(try await audit.auditLog().isEmpty, "a refused action is not an action")
        #expect(viewModel.error == nil, "a refusal is not a failure")
    }

    @Test("Setting the role an account already holds is refused, so the trail records no change")
    func refusesARoleTheAccountAlreadyHas() async throws {
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()
        let student = try #require(viewModel.users.first { $0.role == .student })

        let didChange = await viewModel.setRole(.student, for: student)

        #expect(didChange == false)
        #expect(viewModel.validationMessage == AdminCopy.roleUnchanged)
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("A successful role change announces itself and is recorded once")
    func successfulRoleChangeAnnouncesItself() async throws {
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()
        let student = try #require(viewModel.users.first { $0.role == .student })

        let didChange = await viewModel.setRole(.tutor, for: student)

        #expect(didChange)
        #expect(viewModel.confirmation == AdminCopy.roleChanged(student.displayName, AppRole.tutor.displayName))
        #expect(viewModel.validationMessage == nil)
        #expect(try await audit.auditLog().count == 1)
    }

    @Test("Suspending announces itself and names the account")
    func suspensionAnnouncesItself() async throws {
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()
        let active = try #require(viewModel.users.first { !$0.isSuspended })

        let didSuspend = await viewModel.toggleSuspension(active)

        #expect(didSuspend)
        #expect(viewModel.confirmation == AdminCopy.accountSuspended(active.displayName))
        #expect(try await audit.auditLog().count == 1)
    }

    // MARK: Failure handling (K03)

    @Test("A store that refuses is reported rather than swallowed, and nothing is recorded")
    func storeFailureIsReported() async throws {
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()
        let student = try #require(viewModel.users.first { $0.role == .student })
        await store.forceFailure(.storageFailed)

        let didChange = await viewModel.setRole(.tutor, for: student)

        #expect(didChange == false)
        #expect(viewModel.error != nil, "the failure reaches the screen instead of being swallowed")
        #expect(try await audit.auditLog().isEmpty, "nothing is recorded for a change that did not happen")
    }

    @Test("A change that cannot be recorded is reported as a failure, not as a success")
    func unrecordableChangeIsReported() async throws {
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()
        let student = try #require(viewModel.users.first { $0.role == .student })
        await audit.forceFailure(.storageFailed)

        let didChange = await viewModel.setRole(.tutor, for: student)

        // K08's premise is that an admin action is provably logged, so a change that CANNOT be logged
        // is not reported as a completed one — even though the account itself was written.
        #expect(didChange == false)
        #expect(viewModel.error != nil)
        #expect(try await store.user(id: student.id)?.role == .tutor, "the write itself did land")
        #expect(viewModel.auditEntries.isEmpty, "and nothing could be read back from the trail")
    }

    @Test("A roster read that fails is reported, not shown as an empty platform")
    func failedRosterReadIsReported() async {
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        await store.forceFailure(.storageFailed)
        let viewModel = AdminUsersViewModel(
            store: store,
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self",
            actorName: "Admin"
        )

        await viewModel.load()

        #expect(viewModel.users.isEmpty)
        #expect(viewModel.error != nil, "an empty roster and a failed read are different facts")
    }

    // MARK: List search, filters and sort (K02)

    @Test("The status filter narrows the roster to the accounts in that state")
    func statusFilterNarrowsToStatus() async throws {
        let suspended = PlatformUser(id: "u_s", displayName: "Sam Suspended",
                                     email: "sam@studyforge.test", role: .student, status: .suspended)
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples + [suspended]),
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()
        #expect(viewModel.visibleUsers.count == PlatformUser.samples.count + 1, "unfiltered")

        viewModel.statusFilter = .suspended
        #expect(viewModel.visibleUsers.map(\.id) == ["u_s"])

        viewModel.statusFilter = .active
        #expect(viewModel.visibleUsers.allSatisfy { $0.status == .active })
        #expect(viewModel.visibleUsers.contains { $0.id == "u_s" } == false)
    }

    @Test("Search, role and status narrow together rather than overruling one another")
    func searchAndFiltersCompose() async throws {
        let suspendedStudent = PlatformUser(id: "u_ss", displayName: "Sara Suspended",
                                            email: "ss@studyforge.test", role: .student, status: .suspended)
        let suspendedTutor = PlatformUser(id: "u_st", displayName: "Sara Tutor",
                                          email: "st@studyforge.test", role: .tutor, status: .suspended)
        let activeStudent = PlatformUser(id: "u_as", displayName: "Sara Active",
                                         email: "sa@studyforge.test", role: .student)
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: [suspendedStudent, suspendedTutor, activeStudent]),
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()

        // Each narrowing on its own leaves more than one match, so only the COMBINATION proves they
        // compose rather than replace one another.
        viewModel.query = "sara"
        #expect(viewModel.visibleUsers.count == 3)
        viewModel.roleFilter = .student
        #expect(viewModel.visibleUsers.count == 2)
        viewModel.statusFilter = .suspended
        #expect(viewModel.visibleUsers.map(\.id) == ["u_ss"])
        #expect(viewModel.hasActiveFilters)
    }

    @Test("Clearing the filters restores the roster, and deliberately leaves the sort alone")
    func clearFiltersRestoresTheRoster() async throws {
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples),
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()
        viewModel.query = "zzzz"
        viewModel.roleFilter = .tutor
        viewModel.statusFilter = .suspended
        viewModel.sort = .name
        #expect(viewModel.isFilteredEmpty)

        viewModel.clearFilters()

        #expect(viewModel.query.isEmpty)
        #expect(viewModel.roleFilter == nil)
        #expect(viewModel.statusFilter == nil)
        #expect(viewModel.visibleUsers.count == PlatformUser.samples.count)
        #expect(viewModel.hasActiveFilters == false)
        #expect(viewModel.sort == .name, "the sort is not a filter, so clearing the filters keeps it")
    }

    @Test("Sorting by name orders the roster alphabetically")
    func sortsByName() async throws {
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples),
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()
        viewModel.sort = .name

        let names = viewModel.visibleUsers.map(\.displayName)
        // Compared with the SAME comparator the sort uses, so this proves the order is applied rather
        // than pinning a locale's idea of alphabetical order.
        let alphabetically = names.sorted {
            $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
        }
        #expect(names == alphabetically)
        #expect(names.count == PlatformUser.samples.count)
    }

    @Test("Sorting by role groups the roster in the enum's own order")
    func sortsByRole() async throws {
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples),
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()
        viewModel.sort = .role

        let order = AppRole.allCases
        let indices = viewModel.visibleUsers.compactMap { order.firstIndex(of: $0.role) }
        #expect(indices.count == PlatformUser.samples.count)
        #expect(indices == indices.sorted(), "roles must not interleave once grouped")
    }

    @Test("The default order is the most recently active first, as the store returns")
    func defaultSortIsRecentActivity() async throws {
        let idle = PlatformUser(id: "u_old", displayName: "Idle", email: "idle@studyforge.test",
                                role: .student, lastLoginAt: .now.addingTimeInterval(-86_400 * 30))
        let fresh = PlatformUser(id: "u_fresh", displayName: "Fresh", email: "fresh@studyforge.test",
                                 role: .student, lastLoginAt: .now.addingTimeInterval(-60))
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: [idle, fresh]),
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()

        #expect(viewModel.sort == .recentActivity, "the default keeps the screen's existing order")
        #expect(viewModel.visibleUsers.map(\.id) == ["u_fresh", "u_old"])
    }

    @Test("Every K02 string resolves from the F12 table, not the raw key")
    func k02CopyResolves() async {
        let viewModel = AdminUsersViewModel(
            store: InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples),
            audit: InMemoryAIConfigurationStore(),
            actorId: "admin_self", actorName: "Admin"
        )
        await viewModel.load()

        #expect(viewModel.filteredEmptyTitle == "No accounts match")
        #expect(viewModel.clearFiltersTitle == "Clear filters")
        #expect(viewModel.allStatusesTitle == "All statuses")
        #expect(viewModel.statusFilterLabel != "admin.users.statusFilter", "resolved, not the key")
        #expect(UserSort.name.title == "Name")
        #expect(UserSort.recentActivity.title == "Recent activity")
        #expect(viewModel.statusTitle(.suspended) == AccountStatus.suspended.title)
    }
}

// MARK: - Moderation store

@Suite("Moderation store (F12)")
struct ModerationStoreTests {

    private func sample() -> ContentReport {
        ContentReport(
            id: "r_test",
            kind: .comment,
            contentTitle: "A reply",
            contentPreview: "preview",
            reporterName: "Reporter",
            reason: .harassment
        )
    }

    @Test("An untouched store has an empty queue")
    func emptyByDefault() async throws {
        let store = InMemoryModerationStore()
        #expect(try await store.reports().isEmpty)
    }

    @Test("A saved report reads back, and saving again replaces it rather than duplicating it")
    func saveReadsBack() async throws {
        let store = InMemoryModerationStore()
        var report = sample()
        try await store.save(report)
        #expect(try await store.report(id: report.id)?.status == .pending)

        report.status = .removed
        try await store.save(report)
        #expect(try await store.reports().count == 1)
        #expect(try await store.report(id: report.id)?.status == .removed)
    }

    @Test("Reports come back newest first")
    func newestFirst() async throws {
        let older = ContentReport(
            kind: .summary, contentTitle: "Old", contentPreview: "",
            reporterName: "A", reason: .spam,
            reportedAt: .now.addingTimeInterval(-86_400))
        let newer = ContentReport(
            kind: .summary, contentTitle: "New", contentPreview: "",
            reporterName: "B", reason: .spam,
            reportedAt: .now)
        let store = InMemoryModerationStore(seededWith: [older, newer])
        #expect(try await store.reports().map(\.contentTitle) == ["New", "Old"])
    }

    @Test("A forced failure surfaces as a storage error, and clearing it restores success")
    func forcedFailure() async throws {
        let store = InMemoryModerationStore(seededWith: [sample()])
        await store.forceFailure(.storageFailed)
        do {
            _ = try await store.reports()
            Issue.record("expected a storage error")
        } catch {
            #expect(error as? AdminError == .storageFailed)
        }
        await store.forceFailure(nil)
        #expect(try await store.reports().count == 1)
    }

    @Test("The on-device file store round-trips a report and keeps a decision")
    func fileStoreRoundTrips() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("moderation-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        var report = sample()
        try await FileModerationStore(directory: directory).save(report)

        report.status = .removed
        report.decisionReason = "Removed for harassment"
        try await FileModerationStore(directory: directory).save(report)

        // A FRESH instance reads from disk, proving the write was durable rather than cached — the
        // same proof `BookmarkStoreTests` uses for its file store.
        let reopened = try await FileModerationStore(directory: directory).report(id: report.id)
        #expect(reopened?.status == .removed)
        #expect(reopened?.decisionReason == "Removed for harassment")
    }
}

// MARK: - Moderation decision

@Suite("Moderation decision (F12)")
struct ModerationDecisionTests {

    @Test("Each decision maps to the status and the audit action it produces")
    func mapping() {
        #expect(ModerationDecision.keep.resultingStatus == .approved)
        #expect(ModerationDecision.remove.resultingStatus == .removed)
        #expect(ModerationDecision.escalate.resultingStatus == .escalated)

        #expect(ModerationDecision.keep.auditAction == .moderationApproved)
        #expect(ModerationDecision.remove.auditAction == .moderationRemoved)
        #expect(ModerationDecision.escalate.auditAction == .moderationEscalated)
    }

    @Test("Only removal is destructive")
    func destructive() {
        #expect(ModerationDecision.remove.isDestructive)
        #expect(ModerationDecision.keep.isDestructive == false)
        #expect(ModerationDecision.escalate.isDestructive == false)
    }
}


// MARK: - Moderation Firestore mapping

@Suite("Moderation Firestore mapping (F12)")
struct ModerationFirestoreMapperTests {

    private func sample(
        status: ReportStatus = .pending,
        decisionReason: String? = nil
    ) -> ContentReport {
        ContentReport(
            id: "r_doc_1",
            kind: .comment,
            contentTitle: "Reply in Systems Design group",
            contentPreview: "Are you actually this slow?",
            reporterName: "Omar Hassan",
            reason: .harassment,
            note: "Second time.",
            reportedAt: Date(timeIntervalSince1970: 1_700_000_000),
            status: status,
            decisionReason: decisionReason
        )
    }

    @Test("A report round-trips through its Firestore document")
    func roundTrip() {
        let report = sample()
        let document = ModerationFirestoreMapper.document(report)

        #expect(ModerationFirestoreMapper.report(from: document, id: report.id) == report)
    }

    @Test("A decided report carries its decision, a pending one does not")
    func decisionReasonRoundTrip() {
        #expect(ModerationFirestoreMapper.document(sample())["decisionReason"] == nil)

        let decided = sample(status: .removed, decisionReason: "Doxxed a classmate")
        let document = ModerationFirestoreMapper.document(decided)

        #expect(document["decisionReason"] as? String == "Doxxed a classmate")
        #expect(
            ModerationFirestoreMapper.report(from: document, id: decided.id)?.decisionReason
                == "Doxxed a classmate"
        )
    }

    @Test("A document missing a required field does not decode")
    func missingRequiredFieldFails() {
        let report = sample()

        var document = ModerationFirestoreMapper.document(report)
        document["kind"] = nil
        #expect(ModerationFirestoreMapper.report(from: document, id: report.id) == nil)

        document = ModerationFirestoreMapper.document(report)
        document["reason"] = "not-a-reason"
        #expect(ModerationFirestoreMapper.report(from: document, id: report.id) == nil)

        document = ModerationFirestoreMapper.document(report)
        document["reportedAt"] = "yesterday"
        #expect(ModerationFirestoreMapper.report(from: document, id: report.id) == nil)
    }

    @Test("A report with no status reads back as pending, not as a decided one")
    func absentStatusDefaultsToPending() {
        var document = ModerationFirestoreMapper.document(sample())
        document["status"] = nil

        #expect(ModerationFirestoreMapper.report(from: document, id: "r_doc_1")?.status == .pending)
    }

    @Test("The filing time is stored as a plain number, so the mapper needs no Firebase type")
    func reportedAtIsANumber() {
        let document = ModerationFirestoreMapper.document(sample())
        #expect(document["reportedAt"] as? Double != nil)
    }

    @Test("A decision write names only the fields the admin owns, so no producer field is rewritten")
    func decisionDocumentIsNarrowed() {
        let decided = sample(status: .removed, decisionReason: "Removed for harassment")
        let document = ModerationFirestoreMapper.decisionDocument(decided)

        #expect(document.keys.sorted() == ["decisionReason", "status"])
        #expect(document["status"] as? String == "removed")
        #expect(document["decisionReason"] as? String == "Removed for harassment")

        // The fields the PRODUCER owns are absent, so `merge: true` cannot rewrite them from the
        // admin's copy — including `reportedAt`, which a producer may store as a Firestore Timestamp.
        for producerOwned in ["reportedAt", "contentTitle", "contentPreview", "reporterName", "note"] {
            #expect(document[producerOwned] == nil, "\(producerOwned) belongs to the producer")
        }
    }

    @Test("A decision with no reason writes only the status")
    func decisionDocumentWithoutReason() {
        let pending = sample()
        let document = ModerationFirestoreMapper.decisionDocument(pending)

        #expect(document.keys.sorted() == ["status"])
        #expect(document["decisionReason"] == nil)
    }
}


// MARK: - Moderation queue screen

@Suite("Moderation queue screen (F12)")
@MainActor
struct ModerationQueueViewModelTests {

    private func model() -> (ModerationQueueViewModel, InMemoryModerationStore, InMemoryAIConfigurationStore) {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        return (viewModel, store, audit)
    }

    @Test("Only pending reports are in the queue by default")
    func pendingByDefault() async {
        let (viewModel, _, _) = model()
        await viewModel.load()
        let allPending = viewModel.visibleReports.allSatisfy { $0.isPending }
        #expect(allPending)
        #expect(viewModel.openCount == 2, "two of the three samples are pending")
    }

    @Test("Showing decided reports reveals the rest")
    func showDecided() async {
        let (viewModel, _, _) = model()
        await viewModel.load()
        viewModel.showsDecided = true
        #expect(viewModel.visibleReports.count == ContentReport.samples.count)
    }

    @Test("Removing a report takes the content down and records the attempt AND its outcome")
    func removeIsAudited() async throws {
        let (viewModel, store, audit) = model()
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)

        let didRecord = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")

        #expect(didRecord)
        #expect(try await store.report(id: report.id)?.status == .removed)

        let trail = try await audit.auditLog()
        #expect(trail.count == 2, "the attempt and its outcome are two records")
        #expect(trail.allSatisfy { $0.action == .moderationRemoved })
        #expect(trail.allSatisfy { $0.actorName == "Shahad Ashoor" })
        #expect(trail.allSatisfy { $0.detail.contains("Removed for harassment") })

        let attempted = try #require(trail.first { $0.outcome == .attempted })
        let applied = try #require(trail.first { $0.outcome == .applied })
        #expect(applied.correlationID == attempted.correlationID, "the pair shares a correlation id")
        #expect(applied.id != attempted.id, "and the two records have distinct ids")
        #expect(attempted.outcome?.claimsApplied == false)
        #expect(applied.outcome?.claimsApplied == true)
    }

    @Test("Keeping a report closes it without removing the content")
    func keepIsAudited() async throws {
        let (viewModel, store, audit) = model()
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)

        #expect(await viewModel.decide(.keep, for: report, reason: "Not a breach"))
        #expect(try await store.report(id: report.id)?.status == .approved)

        let applied = try #require(try await audit.auditLog().first { $0.outcome == .applied })
        #expect(applied.action == .moderationApproved)
    }

    @Test("A decision with no reason is refused and nothing is written")
    func reasonIsRequired() async throws {
        let (viewModel, store, audit) = model()
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)

        let didRecord = await viewModel.decide(.escalate, for: report, reason: "   ")

        #expect(didRecord == false)
        #expect(viewModel.reasonError != nil)
        #expect(try await store.report(id: report.id)?.status == .pending, "the report is untouched")
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() async {
        let (viewModel, _, _) = model()
        await viewModel.load()
        #expect(viewModel.title == L10n.adminModerationTitle.string)
        #expect(viewModel.reasonLabel == L10n.adminModerationReasonLabel.string)
        #expect(ModerationDecision.remove.title == L10n.adminModerationRemove.string)
        #expect(ReportReason.spam.title == L10n.adminReportReasonSpam.string)
        #expect(ReportStatus.removed.title == L10n.adminReportStatusRemoved.string)
    }

    @Test("An administrator is permitted to moderate")
    func adminIsPermitted() {
        let (viewModel, _, _) = model()
        #expect(viewModel.canModerate)
    }

    @Test("A non-admin cannot record a decision: the report and the trail are untouched")
    func nonAdminIsRefused() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Sara Ali", actorRole: .student
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)

        let didRecord = await viewModel.decide(.remove, for: report, reason: "Not mine to decide")

        #expect(viewModel.canModerate == false)
        #expect(didRecord == false)
        #expect(viewModel.validationMessage != nil, "the refusal is explained, not silent")
        #expect(try await store.report(id: report.id)?.status == .pending)
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("A tutor is not an administrator and is refused too")
    func tutorIsRefused() {
        let viewModel = ModerationQueueViewModel(
            store: InMemoryModerationStore(seededWith: ContentReport.samples),
            audit: InMemoryAIConfigurationStore(),
            actorName: "Dr Ghassan AlShajjar",
            actorRole: .tutor
        )
        #expect(viewModel.canModerate == false)
    }

    @Test("The refusal copy comes from F12's own table, not the raw key")
    func refusalCopyIsLocalised() {
        let (viewModel, _, _) = model()
        #expect(viewModel.notAuthorizedTitle == AdminCopy.moderationNotAuthorized)
        #expect(viewModel.reportGoneTitle == AdminCopy.moderationReportGone)
    }

    @Test("An id that is not in the queue has no report, which the sheet renders as gone")
    func missingReportIsNil() async {
        let (viewModel, _, _) = model()
        await viewModel.load()
        #expect(viewModel.report(id: "r_nope") == nil)
    }

    @Test("A queue read that fails is reported, not shown as an empty queue")
    func failedReadIsReported() async {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        await store.forceFailure(.storageFailed)
        let viewModel = ModerationQueueViewModel(
            store: store, audit: InMemoryAIConfigurationStore(),
            actorName: "Shahad Ashoor", actorRole: .admin
        )

        await viewModel.load()

        #expect(viewModel.error != nil, "a failed read must not fall through to the empty state")
        #expect(viewModel.isLoading == false)
    }

    @Test("An audit that cannot be written applies nothing: the report stays pending")
    func auditFailureAppliesNothing() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)

        await audit.forceFailure(.storageFailed)
        let didRecord = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")

        #expect(didRecord == false)
        #expect(viewModel.error != nil, "the admin is told the trail could not be written")
        #expect(
            try await store.report(id: report.id)?.status == .pending,
            "the decision is not applied when its audit line cannot be written"
        )

        await audit.forceFailure(nil)
        #expect(try await audit.auditLog().isEmpty, "and no line was left behind")
    }

    @Test("A failed report save resolves the attempt as failed, and records no applied outcome")
    func failedSaveRecordsFailedOutcomeOnly() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)

        await store.forceFailure(.storageFailed)
        let didRecord = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")

        #expect(didRecord == false)
        #expect(viewModel.error != nil, "the failed save is reported")

        let trail = try await audit.auditLog()
        let attempted = try #require(trail.first { $0.outcome == .attempted })
        let failed = try #require(trail.first { $0.outcome == .failed })
        #expect(
            trail.contains { $0.outcome == .applied } == false,
            "a decision that did not land must never have an applied record"
        )
        #expect(attempted.correlationID == failed.correlationID, "the failure resolves its own attempt")
        #expect(trail.count == 2, "one attempt and one outcome")

        await store.forceFailure(nil)
        #expect(try await store.report(id: report.id)?.status == .pending, "the report is untouched")
    }

    @Test("Retrying after a failure records a fresh attempt and does not hide the eventual outcome")
    func retryRecordsFreshAttemptAndOutcome() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)

        // 1. The first attempt fails at the report write.
        await store.forceFailure(.storageFailed)
        _ = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")
        await store.forceFailure(nil)
        await viewModel.load()

        // 2. The retry is a NEW attempt, and its outcome is a separate record.
        let stillPending = try #require(viewModel.report(id: report.id))
        #expect(await viewModel.decide(.remove, for: stillPending, reason: "Removed for harassment"))

        let trail = try await audit.auditLog()
        let attempts = trail.filter { $0.outcome == .attempted }.sorted { $0.createdAt < $1.createdAt }
        let failures = trail.filter { $0.outcome == .failed }
        let applied = trail.filter { $0.outcome == .applied }

        #expect(attempts.count == 2, "each attempt is its own record")
        #expect(failures.count == 1)
        #expect(applied.count == 1, "the completion is recorded, not suppressed by the earlier attempt")
        #expect(Set(attempts.compactMap(\.correlationID)).count == 2, "the attempts stay distinguishable")
        #expect(failures.first?.correlationID == attempts.first?.correlationID,
                "the failure belongs to the first attempt")
        #expect(applied.first?.correlationID == attempts.last?.correlationID,
                "the completion belongs to the retry")
        #expect(try await store.report(id: report.id)?.status == .removed)
    }

    @Test("An outcome that cannot be written leaves the attempt unresolved, never applied")
    func unwritableOutcomeLeavesAttemptUnresolved() async throws {
        // The report save SUCCEEDS, so the decision lands — and then the outcome append fails. The
        // attempt must stay unresolved rather than being silently promoted to a completed decision, and
        // the missing record must be preserved as a recoverable item.
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = ScriptedAuditStore(script: [true, false])
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)

        let didRecord = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")

        #expect(didRecord == false, "the decision landed but its outcome could not be recorded")
        #expect(viewModel.hasPendingAuditRecovery(report.id), "the missing record is preserved")
        #expect(
            viewModel.error == nil,
            "no generic error — the recovery panel states exactly what happened"
        )

        let trail = try await audit.auditLog()
        #expect(trail.count == 1)
        #expect(trail.first?.outcome == .attempted, "the attempt stays unresolved")
        #expect(trail.contains { $0.outcome == .applied } == false, "nothing claims it was applied")
        #expect(try await store.report(id: report.id)?.status == .removed, "the report did change")
    }

    @Test("An applied decision whose audit record failed keeps a recoverable item")
    func appliedAuditFailurePreservesRecoveryItem() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = ScriptedAuditStore(script: [true, false])
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)

        #expect(await viewModel.decide(.remove, for: report, reason: "Removed for harassment") == false)

        let pending = try #require(viewModel.pendingAuditRecovery(for: report.id))
        #expect(pending.reportID == report.id)
        #expect(pending.decision == .remove, "the original decision is preserved")
        #expect(pending.reason == "Removed for harassment", "and its reason")
        #expect(pending.contentTitle == report.contentTitle)
        #expect(pending.correlationID.isEmpty == false)
        #expect(pending.recordID == "\(pending.correlationID)-applied")
        #expect(viewModel.hasPendingAuditRecovery(report.id))
        #expect(viewModel.pendingAuditRecoveryCount == 1)
        #expect(viewModel.isRecovering(report.id) == false)
    }

    @Test("The pending recovery survives a queue reload, which is what a sheet close triggers")
    func recoverySurvivesReloadAndStaysReachable() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = ScriptedAuditStore(script: [true, false])
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)
        _ = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")

        await viewModel.load()

        #expect(viewModel.hasPendingAuditRecovery(report.id), "a reload must not discard outstanding work")
        // The row stays in the queue even though the report is decided and "show decided" is off, so
        // closing the sheet does not hide the only route back to the retry.
        #expect(viewModel.showsDecided == false)
        #expect(viewModel.visibleReports.contains { $0.id == report.id })
    }

    @Test("Retrying appends only the applied record, reusing the original correlation id")
    func retryWritesAppliedWithOriginalCorrelationID() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = ScriptedAuditStore(script: [true, false, true])
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)
        _ = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")
        let pending = try #require(viewModel.pendingAuditRecovery(for: report.id))

        #expect(await viewModel.retryAuditRecording(for: report.id))

        let trail = try await audit.auditLog()
        #expect(trail.count == 2, "no extra attempt or failure line is added by the recovery")
        let attempted = try #require(trail.first { $0.outcome == .attempted })
        let applied = try #require(trail.first { $0.outcome == .applied })
        #expect(applied.correlationID == pending.correlationID, "the original correlation id is reused")
        #expect(applied.id == pending.recordID)
        #expect(applied.action == .moderationRemoved)
        #expect(applied.actorName == "Shahad Ashoor")
        #expect(applied.detail == attempted.detail, "the record reproduces the attempt's own detail")
        #expect(trail.contains { $0.outcome == .failed } == false)
        #expect(viewModel.hasPendingAuditRecovery(report.id) == false, "cleared only after success")
        #expect(viewModel.pendingAuditRecoveryCount == 0)
    }

    @Test("Recovery never writes the report again")
    func retryDoesNotSaveTheReportAgain() async throws {
        let report = ContentReport(
            id: "r_recover",
            kind: .comment,
            contentTitle: "A reply",
            contentPreview: "…",
            reporterName: "Reporter",
            reason: .harassment
        )
        let store = CountingModerationStore(reports: [report])
        let audit = ScriptedAuditStore(script: [true, false, true])
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let loaded = try #require(viewModel.visibleReports.first)
        _ = await viewModel.decide(.remove, for: loaded, reason: "Removed for harassment")
        #expect(await store.saveCount == 1, "the decision wrote the report once")

        #expect(await viewModel.retryAuditRecording(for: loaded.id))

        #expect(await store.saveCount == 1, "the recovery appends a record and touches no report")
    }

    @Test("A failed recovery keeps the item and stays retryable")
    func recoveryFailureKeepsThePendingItem() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = ScriptedAuditStore(script: [true, false, false])
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)
        _ = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")

        #expect(await viewModel.retryAuditRecording(for: report.id) == false)

        #expect(viewModel.hasPendingAuditRecovery(report.id), "the item is retained")
        #expect(viewModel.auditRecoveryError != nil, "and the failure is reported")
        #expect(viewModel.isRecovering(report.id) == false, "the in-flight mark is released")
        #expect(try await audit.auditLog().count == 1, "nothing was appended")
    }

    @Test("Applied-but-unrecorded is a distinct state from an undecided report")
    func appliedButUnrecordedIsDistinctFromUnapplied() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = ScriptedAuditStore(script: [true, false])
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let decided = try #require(viewModel.visibleReports.first)
        let untouched = try #require(viewModel.visibleReports.first { $0.id != decided.id })

        _ = await viewModel.decide(.remove, for: decided, reason: "Removed for harassment")

        let storedDecided = try #require(try await store.report(id: decided.id))
        let storedUntouched = try #require(try await store.report(id: untouched.id))

        // Applied, and flagged as missing its record.
        #expect(storedDecided.status == .removed)
        #expect(viewModel.hasPendingAuditRecovery(decided.id))
        // Undecided, and carrying no recovery.
        #expect(storedUntouched.status == .pending)
        #expect(viewModel.hasPendingAuditRecovery(untouched.id) == false)

        // The F12 wording for the state resolves rather than showing its key, and says exactly what
        // happened — never that the decision failed.
        #expect(viewModel.auditRecoveryMessage.hasPrefix("The moderation decision was applied"))
        #expect(viewModel.auditRecoveryMessage != "admin.moderation.auditRecovery")
        #expect(viewModel.auditRecoveryRetryTitle != "admin.moderation.auditRecoveryRetry")
        #expect(viewModel.auditRecoveryFailedTitle != "admin.moderation.auditRecoveryFailed")
        #expect(viewModel.auditRecoveryQueueNoticeTitle().contains("1"))
    }

    @Test("A second recovery for the same report is refused while the first is in flight")
    func duplicateRecoveryIsRefused() async throws {
        let store = InMemoryModerationStore(seededWith: ContentReport.samples)
        let audit = ScriptedAuditStore(script: [true, false, true])
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        let report = try #require(viewModel.visibleReports.first)
        _ = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")
        #expect(viewModel.hasPendingAuditRecovery(report.id))

        // Hold the first recovery's append in flight.
        await audit.parkNextRecord()
        let first = Task { await viewModel.retryAuditRecording(for: report.id) }

        var spins = 0
        while !viewModel.isRecovering(report.id) && spins < 10_000 {
            await Task.yield()
            spins += 1
        }
        #expect(viewModel.isRecovering(report.id), "the first recovery is in flight")

        let second = await viewModel.retryAuditRecording(for: report.id)
        #expect(second == false, "a duplicate recovery is refused while one is in flight")
        #expect(viewModel.hasPendingAuditRecovery(report.id), "and it does not clear the item")
        #expect(await audit.recordCallCount == 2, "the duplicate never reached the store")

        // Safe even if the in-flight guard regressed: a release that arrives BEFORE the park is
        // remembered, so the parked append cannot outlive the test.
        await audit.release()
        #expect(await first.value, "the first recovery still completes")
        #expect(await audit.recordCallCount == 3, "exactly one append: the attempt, the failure, the record")
        #expect(viewModel.isRecovering(report.id) == false, "the in-flight mark is released")
        #expect(viewModel.hasPendingAuditRecovery(report.id) == false)
    }

    @Test("A second decision for the same report is refused while the first is in flight")
    func secondDecisionIsRefusedWhileProcessing() async throws {
        let report = ContentReport(
            id: "r_parks",
            kind: .comment,
            contentTitle: "A reply",
            contentPreview: "…",
            reporterName: "Reporter",
            reason: .harassment
        )
        let store = ParkingModerationStore(reports: [report])
        let audit = InMemoryAIConfigurationStore()
        let viewModel = ModerationQueueViewModel(
            store: store, audit: audit, actorName: "Shahad Ashoor", actorRole: .admin
        )
        await viewModel.load()
        #expect(viewModel.isProcessing(report.id) == false)

        let first = Task { await viewModel.decide(.remove, for: report, reason: "Removed for harassment") }

        // Bounded wait for the first call to mark the report in flight. Its `save` then parks.
        var spins = 0
        while !viewModel.isProcessing(report.id) && spins < 10_000 {
            await Task.yield()
            spins += 1
        }
        #expect(viewModel.isProcessing(report.id), "the first decision is in flight")

        let second = await viewModel.decide(.remove, for: report, reason: "Removed for harassment")
        #expect(second == false, "a second decision is refused while the first is in flight")
        #expect(viewModel.validationMessage == AdminCopy.moderationAlreadyProcessing)

        await store.release()
        #expect(await first.value, "the first decision still completes")
        #expect(viewModel.isProcessing(report.id) == false, "the in-flight state is released")
    }
}


// MARK: - Audit log screen

@Suite("Audit log screen (F12)")
@MainActor
struct AuditLogViewModelTests {

    private func seededEntries() -> [AuditEntry] {
        [
            AuditEntry(id: "e1", action: .roleChanged, actorName: "Shahad Ashoor",
                       detail: "Omar Hassan: Student -> Tutor", createdAt: .now),
            AuditEntry(id: "e2", action: .aiConfigChanged, actorName: "Shahad Ashoor",
                       detail: "Daily limit 20 -> 50", createdAt: .now.addingTimeInterval(-60)),
            AuditEntry(id: "e3", action: .accountSuspended, actorName: "Saleh Abdulla",
                       detail: "Sara Ali: Suspended", createdAt: .now.addingTimeInterval(-120)),
        ]
    }

    private func model() -> AuditLogViewModel {
        AuditLogViewModel(audit: InMemoryAIConfigurationStore(auditLog: seededEntries()))
    }

    @Test("An empty trail loads to the empty state")
    func emptyTrail() async {
        let viewModel = AuditLogViewModel(audit: InMemoryAIConfigurationStore())
        await viewModel.load()
        #expect(viewModel.entries.isEmpty)
        #expect(viewModel.visibleEntries.isEmpty)
        #expect(viewModel.isFilteredEmpty == false, "an empty trail is not a filtered-empty trail")
    }

    @Test("Filtering by actor narrows the trail to that actor")
    func filterByActor() async {
        let viewModel = model()
        await viewModel.load()
        viewModel.actorFilter = "Saleh Abdulla"
        #expect(viewModel.visibleEntries.count == 1)
        let onlySaleh = viewModel.visibleEntries.allSatisfy { $0.actorName == "Saleh Abdulla" }
        #expect(onlySaleh)

        viewModel.actorFilter = nil
        #expect(viewModel.visibleEntries.count == 3)
    }

    @Test("Filtering by action narrows the trail to that action")
    func filterByAction() async {
        let viewModel = model()
        await viewModel.load()
        viewModel.actionFilter = .roleChanged
        #expect(viewModel.visibleEntries.count == 1)
        #expect(viewModel.visibleEntries.first?.action == .roleChanged)
    }

    @Test("Search matches the actor, the action title and the detail text")
    func search() async {
        let viewModel = model()
        await viewModel.load()

        viewModel.query = "sara"
        #expect(viewModel.visibleEntries.count == 1, "matches the detail text")

        viewModel.query = "suspended"
        #expect(viewModel.visibleEntries.count == 1, "matches the action title")

        viewModel.query = "zzzz"
        #expect(viewModel.visibleEntries.isEmpty)
        #expect(viewModel.isFilteredEmpty)
    }

    @Test("The offered filters come from the data, not a fixed list")
    func filtersComeFromData() async {
        let viewModel = model()
        await viewModel.load()
        #expect(viewModel.actors == ["Saleh Abdulla", "Shahad Ashoor"])
        #expect(viewModel.actions == [.aiConfigChanged, .roleChanged, .accountSuspended])
    }

    @Test("The export is a CSV header plus one line per visible entry")
    func export() async {
        let viewModel = model()
        await viewModel.load()
        viewModel.actionFilter = .roleChanged

        let lines = viewModel.exportText.split(separator: "\n")
        #expect(String(lines.first ?? "") == "Actor,Action,Target,Detail,Timestamp,Outcome,Correlation ID")
        #expect(lines.count == 2, "the header plus the one visible entry")
        #expect(viewModel.exportText.contains("Shahad Ashoor"))
        #expect(viewModel.exportText.contains("Omar Hassan: Student -> Tutor"))
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() async {
        let viewModel = model()
        await viewModel.load()
        #expect(viewModel.title == L10n.adminAuditLogTitle.string)
        #expect(viewModel.allActorsTitle == L10n.adminAuditLogAllActors.string)
        #expect(viewModel.exportFileName == L10n.adminAuditLogExportFileName.string)
        #expect(viewModel.exportFileName.hasSuffix(".csv"))
    }

    // MARK: Redaction metadata (K08)

    /// Decodes one raw JSON object exactly as `FileAIConfigurationStore` reads `audit-log.json`.
    private func decode(_ json: String) throws -> AuditEntry {
        try JSONDecoder().decode(AuditEntry.self, from: try #require(json.data(using: .utf8)))
    }

    @Test("An entry written before redactedFields existed still decodes, with nothing redacted")
    func decodesLegacyJSONWithoutRedactedFields() throws {
        // The exact shape the store wrote before this field existed: no `redactedFields` key at all.
        // A synthesised decoder would throw `keyNotFound`, which the store maps to
        // `AdminError.storageFailed`, so the whole trail would fail to load for the sake of a field
        // no pre-existing entry ever had.
        let entry = try decode("""
        {
          "id": "legacy",
          "action": "roleChanged",
          "actorName": "Shahad Ashoor",
          "detail": "Omar Hassan: Student -> Tutor",
          "createdAt": 771292800
        }
        """)

        #expect(entry.redactedFields.isEmpty)
        #expect(entry.action == .roleChanged)
        #expect(entry.detail == "Omar Hassan: Student -> Tutor")
    }

    @Test("An entry that records redacted fields decodes them")
    func decodesRedactedFields() throws {
        let entry = try decode("""
        {
          "id": "r1",
          "action": "moderationRemoved",
          "actorName": "Admin",
          "detail": "Removed for harassment",
          "createdAt": 771292800,
          "redactedFields": ["actorName", "detail"]
        }
        """)

        #expect(entry.redactedFields == ["actorName", "detail"])
    }

    @Test("An entry round-trips through JSON with and without redacted fields")
    func redactedFieldsRoundTrip() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        // An exactly-representable instant, so the equality assertion below cannot fail on a
        // Double's JSON rendering rather than on the field under test.
        let instant = Date(timeIntervalSinceReferenceDate: 771_292_800)

        let plain = AuditEntry(id: "p", action: .broadcastSent, actorName: "Admin",
                               detail: "Sent", createdAt: instant)
        let redacted = AuditEntry(id: "r", action: .broadcastSent, actorName: "Admin",
                                  detail: "Sent", createdAt: instant, redactedFields: ["detail"])

        let plainBack = try decoder.decode(AuditEntry.self, from: encoder.encode(plain))
        let redactedBack = try decoder.decode(AuditEntry.self, from: encoder.encode(redacted))

        #expect(plainBack == plain)
        #expect(plainBack.redactedFields.isEmpty)
        #expect(redactedBack == redacted)
        #expect(redactedBack.redactedFields == ["detail"])
    }

    @Test("The indicator helper is true only for entries carrying redacted-field metadata")
    func indicatorHelperReflectsMetadataOnly() async throws {
        let viewModel = AuditLogViewModel(audit: InMemoryAIConfigurationStore(auditLog: [
            AuditEntry(id: "plain", action: .roleChanged, actorName: "Admin", detail: "No metadata"),
            AuditEntry(id: "redacted", action: .roleChanged, actorName: "Admin",
                       detail: "Carries metadata", redactedFields: ["detail"]),
        ]))
        await viewModel.load()

        let plain = try #require(viewModel.entries.first { $0.id == "plain" })
        let redacted = try #require(viewModel.entries.first { $0.id == "redacted" })

        #expect(viewModel.hasRedactedFields(plain) == false)
        #expect(viewModel.hasRedactedFields(redacted))
    }

    @Test("The export keeps its column set and is unchanged by redaction metadata")
    func exportIsUnchangedByRedactedFields() async {
        // Redaction metadata is a MODEL capability here: it is deliberately NOT applied to the CSV,
        // so the export still carries the entry's own `detail`. The column set is fixed — the two
        // lifecycle columns were added for K05, and this asserts the shape they produced.
        let viewModel = AuditLogViewModel(audit: InMemoryAIConfigurationStore(auditLog: [
            AuditEntry(id: "x", action: .roleChanged, actorName: "Shahad Ashoor",
                       detail: "Omar Hassan: Student -> Tutor", redactedFields: ["detail"]),
        ]))
        await viewModel.load()

        let lines = viewModel.exportText.split(separator: "\n")
        #expect(String(lines.first ?? "") == "Actor,Action,Target,Detail,Timestamp,Outcome,Correlation ID")
        #expect(lines.count == 2, "the header plus the one visible entry")
        #expect(viewModel.exportText.contains("Omar Hassan: Student -> Tutor"))
    }

    @Test("The redaction indicator copy resolves from the F12 table, not the raw key")
    func redactedIndicatorCopyResolves() {
        // A missing key resolves to the KEY itself, so `!= key` is the real assertion: it proves the
        // F12 `Admin` table is bundled and the key is spelled the same in code and catalogue.
        #expect(AdminCopy.auditLogRedacted != "admin.auditLog.redacted")
        #expect(AdminCopy.auditLogRedacted == "Some fields redacted")
        #expect(AdminCopy.auditLogRedactedAccessibility != "admin.auditLog.redacted.a11y")
        #expect(!AdminCopy.auditLogRedactedAccessibility.isEmpty)
    }

    // MARK: Lifecycle metadata (K05)

    @Test("An entry written before the outcome field existed still decodes, with no outcome")
    func decodesLegacyJSONWithoutOutcome() throws {
        // The exact shape the store wrote before the field existed: no `outcome`, no `correlationID`.
        let entry = try decode("""
        {
          "id": "legacy",
          "action": "moderationRemoved",
          "actorName": "Shahad Ashoor",
          "detail": "Old decision",
          "createdAt": 771292800,
          "redactedFields": []
        }
        """)

        #expect(entry.outcome == nil, "a legacy entry carries no lifecycle state")
        #expect(entry.correlationID == nil)
        #expect(entry.action == .moderationRemoved, "and it still reads as the action it recorded")
    }

    @Test("A whole legacy trail — an array with no outcome keys — still loads")
    func decodesLegacyTrailArray() throws {
        let json = """
        [{"id":"a","action":"roleChanged","actorName":"Admin","detail":"d","createdAt":771292800}]
        """
        let data = try #require(json.data(using: .utf8))
        let trail = try JSONDecoder().decode([AuditEntry].self, from: data)

        #expect(trail.count == 1)
        #expect(trail.first?.outcome == nil)
        #expect(trail.first?.correlationID == nil)
    }

    @Test("The lifecycle fields round-trip, and write no key at all when nil")
    func outcomeAndCorrelationRoundTrip() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let lifecycle = AuditEntry(
            id: "l1", action: .moderationRemoved, actorName: "Admin", detail: "Removed",
            outcome: .attempted, correlationID: "moderation-r1-remove-abc"
        )
        let back = try decoder.decode(AuditEntry.self, from: encoder.encode(lifecycle))
        #expect(back == lifecycle)
        #expect(back.outcome == .attempted)
        #expect(back.correlationID == "moderation-r1-remove-abc")

        let plain = AuditEntry(id: "p", action: .roleChanged, actorName: "Admin", detail: "Changed")
        let json = try #require(String(data: encoder.encode(plain), encoding: .utf8))
        #expect(json.contains("\"outcome\"") == false, "a nil outcome writes no key — the legacy shape")
        #expect(json.contains("\"correlationID\"") == false)
    }

    @Test("The outcome filter narrows the trail, and offers only states that actually appear")
    func outcomeFilterNarrows() async {
        let viewModel = AuditLogViewModel(audit: InMemoryAIConfigurationStore(auditLog: [
            AuditEntry(id: "a", action: .moderationRemoved, actorName: "Admin",
                       detail: "d", outcome: .attempted, correlationID: "c1"),
            AuditEntry(id: "p", action: .moderationRemoved, actorName: "Admin",
                       detail: "d", outcome: .applied, correlationID: "c1"),
            AuditEntry(id: "legacy", action: .roleChanged, actorName: "Admin", detail: "d"),
        ]))
        await viewModel.load()

        #expect(viewModel.outcomes == [.attempted, .applied], "only the states present are offered")

        viewModel.outcomeFilter = .attempted
        #expect(viewModel.visibleEntries.count == 1)
        #expect(viewModel.visibleEntries.first?.outcome == .attempted)
        #expect(
            viewModel.visibleEntries.contains { $0.outcome == .applied } == false,
            "an unresolved attempt is never filtered in alongside the applied decision"
        )
    }

    @Test("The CSV distinguishes attempted, failed and applied, and carries the correlation id")
    func csvDistinguishesOutcomes() async {
        let correlationID = "moderation-r1-remove-abc"
        let viewModel = AuditLogViewModel(audit: InMemoryAIConfigurationStore(auditLog: [
            AuditEntry(id: "a", action: .moderationRemoved, actorName: "Admin",
                       detail: "Report: Remove - reason", outcome: .attempted, correlationID: correlationID),
            AuditEntry(id: "f", action: .moderationRemoved, actorName: "Admin",
                       detail: "Report: Remove - reason", outcome: .failed, correlationID: correlationID),
            AuditEntry(id: "p", action: .moderationRemoved, actorName: "Admin",
                       detail: "Report: Remove - reason", outcome: .applied, correlationID: correlationID),
            AuditEntry(id: "legacy", action: .roleChanged, actorName: "Admin",
                       detail: "Omar: Student -> Tutor"),
        ]))
        await viewModel.load()

        let lines = viewModel.exportText.split(separator: "\n").map(String.init)
        #expect(lines.first == "Actor,Action,Target,Detail,Timestamp,Outcome,Correlation ID")
        #expect(lines.count == 5, "the header plus four entries")

        let csv = viewModel.exportText
        #expect(csv.contains("\"\(AdminCopy.auditOutcome(.attempted))\""))
        #expect(csv.contains("\"\(AdminCopy.auditOutcome(.failed))\""))
        #expect(csv.contains("\"\(AdminCopy.auditOutcome(.applied))\""))
        #expect(csv.contains("\"\(correlationID)\""), "the correlation id is exported")

        // A legacy entry has neither, and its two trailing cells are empty rather than mislabelled.
        let legacyLine = lines.first { $0.contains("Student -> Tutor") } ?? ""
        #expect(legacyLine.hasSuffix(",\"\",\"\""), "no outcome and no correlation id")
    }
}


// MARK: - Taxonomy store

@Suite("Taxonomy store (F12)")
struct TaxonomyStoreTests {

    @Test("An untouched store is empty")
    func emptyByDefault() async throws {
        let store = InMemoryTaxonomyStore()
        #expect(try await store.terms().isEmpty)
    }

    @Test("Save, read back, and replace rather than duplicate")
    func saveReadsBack() async throws {
        let store = InMemoryTaxonomyStore()
        var term = TaxonomyTerm(name: "Biology", kind: .subject)
        try await store.save(term)
        #expect(try await store.terms().count == 1)

        term.usageCount = 9
        try await store.save(term)
        #expect(try await store.terms().count == 1)
        #expect(try await store.terms().first?.usageCount == 9)
    }

    @Test("Remove drops the term")
    func remove() async throws {
        let store = InMemoryTaxonomyStore(seededWith: TaxonomyTerm.samples)
        let target = TaxonomyTerm.samples[0]
        try await store.remove(id: target.id)
        let remaining = try await store.terms()
        #expect(remaining.contains { $0.id == target.id } == false)
        #expect(remaining.count == TaxonomyTerm.samples.count - 1)
    }

    @Test("Terms come back ordered by kind, then sort index")
    func ordering() async throws {
        let store = InMemoryTaxonomyStore(seededWith: TaxonomyTerm.samples)
        let kinds = try await store.terms().map(\.kind)
        #expect(kinds.first == .subject)
        #expect(kinds.last == .tag)
    }

    @Test("A forced failure surfaces as a storage error, and clearing restores success")
    func forcedFailure() async throws {
        let store = InMemoryTaxonomyStore(seededWith: TaxonomyTerm.samples)
        await store.forceFailure(.storageFailed)
        do {
            _ = try await store.terms()
            Issue.record("expected a storage error")
        } catch {
            #expect(error as? AdminError == .storageFailed)
        }
        await store.forceFailure(nil)
        #expect(try await store.terms().isEmpty == false)
    }
}

// MARK: - Taxonomy screen

@Suite("Taxonomy screen (F12)")
@MainActor
struct TaxonomyManageViewModelTests {

    private func model() -> (TaxonomyManageViewModel, InMemoryTaxonomyStore, InMemoryAIConfigurationStore) {
        let store = InMemoryTaxonomyStore(seededWith: TaxonomyTerm.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = TaxonomyManageViewModel(store: store, audit: audit, actorName: "Shahad Ashoor")
        return (viewModel, store, audit)
    }

    @Test("The default vocabulary is subjects, and adding one records it")
    func addRecords() async throws {
        let (viewModel, _, audit) = model()
        await viewModel.load()
        #expect(viewModel.kind == .subject)

        viewModel.newName = "Chemistry"
        #expect(await viewModel.add())

        #expect(viewModel.visibleTerms.contains { $0.name == "Chemistry" })
        #expect(viewModel.newName.isEmpty, "the field clears on success")
        let trail = try await audit.auditLog()
        #expect(trail.count == 1)
        #expect(trail.first?.action == .taxonomyChanged)
    }

    @Test("An empty or duplicate name is refused, and nothing is written")
    func refusesBadName() async throws {
        let (viewModel, _, audit) = model()
        await viewModel.load()

        viewModel.newName = "   "
        #expect(await viewModel.add() == false)
        #expect(viewModel.formError != nil)

        viewModel.newName = "biology"
        #expect(await viewModel.add() == false, "case-insensitive duplicate of an existing subject")
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("Rename changes the name and records it")
    func renameRecords() async throws {
        let (viewModel, store, audit) = model()
        await viewModel.load()
        let term = try #require(viewModel.visibleTerms.first)

        #expect(await viewModel.rename(term, to: "Life Sciences"))
        #expect(try await store.terms().contains { $0.id == term.id && $0.name == "Life Sciences" })
        #expect(try await audit.auditLog().first?.action == .taxonomyChanged)
    }

    @Test("Merge folds the counts into the target and removes the duplicate")
    func mergeAddsCounts() async throws {
        let (viewModel, store, _) = model()
        await viewModel.load()
        let bio = try #require(viewModel.visibleTerms.first { $0.name == "Bio" })
        let biology = try #require(viewModel.visibleTerms.first { $0.name == "Biology" })

        await viewModel.merge(bio, into: biology)

        let merged = try await store.terms()
        #expect(merged.contains { $0.id == bio.id } == false)
        #expect(merged.first { $0.id == biology.id }?.usageCount == biology.usageCount + bio.usageCount)
    }
}


// MARK: - Taxonomy screen, editing

@Suite("Taxonomy screen, editing (F12)")
@MainActor
struct TaxonomyEditingTests {

    private func model() -> (TaxonomyManageViewModel, InMemoryTaxonomyStore, InMemoryAIConfigurationStore) {
        let store = InMemoryTaxonomyStore(seededWith: TaxonomyTerm.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = TaxonomyManageViewModel(store: store, audit: audit, actorName: "Shahad Ashoor")
        return (viewModel, store, audit)
    }

    @Test("Delete removes the term and records it")
    func deleteRecords() async throws {
        let (viewModel, store, audit) = model()
        await viewModel.load()
        let term = try #require(viewModel.visibleTerms.first)

        await viewModel.delete(term)

        #expect(try await store.terms().contains { $0.id == term.id } == false)
        #expect(try await audit.auditLog().first?.action == .taxonomyChanged)
    }

    @Test("Reorder persists the new order")
    func reorder() async throws {
        let (viewModel, store, _) = model()
        await viewModel.load()
        var ordered = viewModel.visibleTerms
        ordered.swapAt(0, 2)

        await viewModel.persistOrder(ordered)

        let subjects = try await store.terms().filter { $0.kind == .subject }
        #expect(subjects.map(\.name) == ["Mathematics", "Bio", "Biology"])
    }

    @Test("Switching kind shows the other vocabulary")
    func switchingKind() async {
        let (viewModel, _, _) = model()
        await viewModel.load()
        viewModel.kind = .tag
        let allTags = viewModel.visibleTerms.allSatisfy { $0.kind == .tag }
        #expect(allTags)
        #expect(viewModel.visibleTerms.count == 3, "three sample tags")
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() async {
        let (viewModel, _, _) = model()
        await viewModel.load()
        #expect(viewModel.title == L10n.adminTaxonomyTitle.string)
        #expect(viewModel.addButton == L10n.adminTaxonomyAdd.string)
        #expect(TaxonomyKind.tag.title == L10n.adminTaxonomyKindTag.string)
        #expect(AuditAction.taxonomyChanged.title == L10n.adminAuditTaxonomyChanged.string)
    }
}


// MARK: - Broadcast store

@Suite("Broadcast store (F12)")
struct BroadcastStoreTests {

    @Test("An untouched store has no announcements")
    func emptyByDefault() async throws {
        let store = InMemoryBroadcastStore()
        #expect(try await store.broadcasts().isEmpty)
    }

    @Test("Save reads back, and replaces rather than duplicates")
    func saveReadsBack() async throws {
        let store = InMemoryBroadcastStore()
        let broadcast = Broadcast(segment: .everyone, title: "Hi", message: "Body", isSent: true)
        try await store.save(broadcast)
        try await store.save(broadcast)
        #expect(try await store.broadcasts().count == 1)
    }

    @Test("Announcements come back newest first")
    func newestFirst() async throws {
        let older = Broadcast(segment: .everyone, title: "Old", message: "a", createdAt: .now.addingTimeInterval(-600))
        let newer = Broadcast(segment: .everyone, title: "New", message: "b", createdAt: .now)
        let store = InMemoryBroadcastStore(seededWith: [older, newer])
        #expect(try await store.broadcasts().map(\.title) == ["New", "Old"])
    }

    @Test("A forced failure surfaces as a storage error, and clearing restores success")
    func forcedFailure() async throws {
        let store = InMemoryBroadcastStore(seededWith: [Broadcast(segment: .everyone, title: "Hi", message: "b")])
        await store.forceFailure(.storageFailed)
        do {
            _ = try await store.broadcasts()
            Issue.record("expected a storage error")
        } catch {
            #expect(error as? AdminError == .storageFailed)
        }
        await store.forceFailure(nil)
        #expect(try await store.broadcasts().isEmpty == false)
    }
}

// MARK: - Broadcast composer

@Suite("Broadcast composer (F12)")
@MainActor
struct BroadcastComposerViewModelTests {

    private func model() -> (BroadcastComposerViewModel, InMemoryBroadcastStore, InMemoryAIConfigurationStore) {
        let store = InMemoryBroadcastStore()
        let audit = InMemoryAIConfigurationStore()
        let directory = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let viewModel = BroadcastComposerViewModel(
            store: store,
            audit: audit,
            directory: directory,
            actorName: "Shahad Ashoor"
        )
        return (viewModel, store, audit)
    }

    @Test("The audience size is derived from the roster")
    func audienceSize() async {
        let (viewModel, _, _) = model()
        await viewModel.load()

        viewModel.segment = .everyone
        #expect(viewModel.audienceSize == PlatformUser.samples.count)

        viewModel.segment = .tutors
        #expect(viewModel.audienceSize == 1)

        viewModel.segment = .students
        #expect(viewModel.audienceSize == 2, "two sample students")

        viewModel.segment = .atRiskStudents
        #expect(viewModel.audienceSize == 1, "one sample student is at risk")
    }

    @Test("Sending records the announcement and the audit line, and clears the form")
    func sendRecords() async throws {
        let (viewModel, store, audit) = model()
        await viewModel.load()
        viewModel.segment = .students
        viewModel.title = "Revision clinic"
        viewModel.message = "Thursday at 4pm."

        #expect(await viewModel.send())

        let saved = try await store.broadcasts()
        #expect(saved.count == 1)
        #expect(saved.first?.isSent == true)
        #expect(saved.first?.recipientCount == 2)
        #expect(viewModel.title.isEmpty)
        #expect(viewModel.sentConfirmation == "Revision clinic")
        #expect(try await audit.auditLog().first?.action == .broadcastSent)
    }

    @Test("A scheduled announcement is not marked sent yet")
    func scheduled() async throws {
        let (viewModel, store, _) = model()
        await viewModel.load()
        viewModel.title = "Later"
        viewModel.message = "Body"
        viewModel.isScheduling = true
        viewModel.scheduledAt = .now.addingTimeInterval(86_400)

        #expect(await viewModel.send())

        let saved = try await store.broadcasts()
        #expect(saved.first?.isSent == false)
        #expect(saved.first?.isScheduled == true)
    }

    @Test("An empty title, body or audience is refused and nothing is written")
    func refusesEmpty() async throws {
        let (viewModel, store, audit) = model()
        await viewModel.load()
        viewModel.title = ""
        viewModel.message = ""

        #expect(await viewModel.send() == false)
        #expect(viewModel.formError != nil)
        #expect(try await store.broadcasts().isEmpty)
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() async {
        let (viewModel, _, _) = model()
        await viewModel.load()
        #expect(viewModel.navTitle == L10n.adminBroadcastTitle.string)
        #expect(viewModel.sendButton == L10n.adminBroadcastSend.string)
        #expect(AudienceSegment.tutors.title == L10n.adminBroadcastAudienceTutors.string)
        #expect(AuditAction.broadcastSent.title == L10n.adminAuditBroadcastSent.string)
    }
}


// MARK: - Admin dashboard

@Suite("Admin dashboard (F12)")
@MainActor
struct AdminDashboardViewModelTests {

    private func model(
        moderation: InMemoryModerationStore = InMemoryModerationStore(),
        directory: InMemoryAdminDirectoryStore = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
    ) -> AdminDashboardViewModel {
        AdminDashboardViewModel(
            directory: directory,
            materials: InMemoryMaterialStore(),
            summaries: InMemorySummaryStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            groups: InMemoryGroupStore(),
            moderation: moderation,
            governor: AICostGovernor()
        )
    }

    @Test("The reports banner counts the PENDING reports, not every report")
    func openReportCountCountsPendingOnly() async {
        let viewModel = model(moderation: InMemoryModerationStore(seededWith: ContentReport.samples))
        await viewModel.load()

        let pending = ContentReport.samples.filter(\.isPending).count
        #expect(viewModel.openReportCount == pending, "the decided sample is excluded")
        #expect(viewModel.hasOpenReports == (pending > 0))
    }

    @Test("An empty queue shows no reports banner")
    func emptyQueueHidesTheReportsBanner() async {
        let viewModel = model()
        await viewModel.load()

        #expect(viewModel.openReportCount == 0)
        #expect(viewModel.hasOpenReports == false)
    }

    @Test("A queue that cannot be read does not blank the numbers that are true")
    func queueFailureDoesNotBlankTheDashboard() async {
        let moderation = InMemoryModerationStore(seededWith: ContentReport.samples)
        await moderation.forceFailure(.storageFailed)
        let viewModel = model(moderation: moderation)

        await viewModel.load()

        #expect(viewModel.openReportCount == 0, "the banner simply does not show")
        #expect(viewModel.accountCount == PlatformUser.samples.count, "the roster still loaded")
        #expect(viewModel.error == nil, "and the dashboard is not reported as failed")
    }

    // MARK: DAU (K01)

    @Test("DAU counts the accounts active today, and creation is not activity")
    func dailyActiveCountUsesLoginNotCreation() async throws {
        let now = try #require(Calendar.current.date(from: DateComponents(
            year: 2026, month: 6, day: 15, hour: 15
        )))

        // Created a minute ago but last seen three days ago: a sign-up, not activity.
        let signedUpToday = PlatformUser(
            id: "u_new", displayName: "New Account", email: "new@studyforge.test", role: .student,
            joinedAt: now.addingTimeInterval(-60),
            lastLoginAt: now.addingTimeInterval(-86_400 * 3)
        )
        // Last seen an hour ago, on the same calendar day.
        let activeToday = PlatformUser(
            id: "u_active", displayName: "Active Account", email: "active@studyforge.test",
            role: .student, lastLoginAt: now.addingTimeInterval(-3_600)
        )
        // Last seen a full day earlier.
        let activeYesterday = PlatformUser(
            id: "u_yesterday", displayName: "Yesterday", email: "yesterday@studyforge.test",
            role: .student, lastLoginAt: now.addingTimeInterval(-86_400)
        )

        let viewModel = model(directory: InMemoryAdminDirectoryStore(
            seededWith: [signedUpToday, activeToday, activeYesterday]
        ))
        await viewModel.load()

        #expect(viewModel.accountCount == 3)
        #expect(viewModel.dailyActiveCount(now: now) == 1, "only the account seen today is active")
    }

    @Test("An empty roster has a DAU of zero rather than a fabricated number")
    func dailyActiveCountIsZeroWhenEmpty() async {
        let viewModel = model(directory: InMemoryAdminDirectoryStore())
        await viewModel.load()

        #expect(viewModel.dailyActiveCount() == 0)
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() async {
        let viewModel = model()
        await viewModel.load()
        #expect(viewModel.title == L10n.adminDashboardTitle.string)
        #expect(viewModel.openReportsTitle() == L10n.adminModerationOpenCount.string(0))
        #expect(viewModel.kpiDAU == "Active today", "the F12 Admin table resolves, not the raw key")
    }
}


// MARK: - Test doubles for the moderation lifecycle (F12)

/// A test-only `AIConfigurationStore` whose audit appends follow a SCRIPT.
///
/// `script` is consumed one flag per `record(...)` call — `true` appends, `false` throws
/// `AdminError.storageFailed` — and the LAST flag repeats for any further call. So `[true, false]` means
/// "record once, then fail for ever" and `[true, false, true]` means "fail the second record, then
/// succeed". Reads (`auditLog`) never throw, so a test can always inspect what was actually written.
///
/// The next append can also be PARKED, so a test can hold one in flight without depending on timing.
/// `release()` is safe when it arrives BEFORE the park — the pending release is remembered and the later
/// `record` returns instead of parking — so a regressed guard makes a test FAIL rather than hang.
private actor ScriptedAuditStore: AIConfigurationStore {

    private var entries: [AuditEntry] = []
    private let script: [Bool]
    private var callIndex = 0

    private var parksNextRecord = false
    private var releaseWasRequested = false
    private var parked: CheckedContinuation<Void, Never>?

    init(script: [Bool] = [true]) {
        self.script = script
    }

    func configuration() async throws -> AIConfiguration { .default }
    func save(_ configuration: AIConfiguration) async throws {}

    func auditLog() async throws -> [AuditEntry] {
        entries.sorted { $0.createdAt > $1.createdAt }
    }

    /// How many `record` calls have been received, so a test can assert that NONE was made.
    var recordCallCount: Int { callIndex }

    /// Arms the gate: the NEXT `record` parks until `release()`.
    func parkNextRecord() {
        parksNextRecord = true
        releaseWasRequested = false
    }

    /// Resumes a parked `record`, or records the intent so a later one does not park.
    func release() {
        releaseWasRequested = true
        parked?.resume()
        parked = nil
    }

    func record(_ entry: AuditEntry) async throws {
        if parksNextRecord {
            parksNextRecord = false
            if !releaseWasRequested {
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    if releaseWasRequested {
                        continuation.resume()
                    } else {
                        parked = continuation
                    }
                }
                parked = nil
            }
        }

        let succeeds = callIndex < script.count ? script[callIndex] : (script.last ?? true)
        callIndex += 1
        guard succeeds else { throw AdminError.storageFailed }
        entries.append(entry)
    }
}

/// A test-only `ModerationStore` that COUNTS its `save` calls, so a test can prove that recovering an
/// audit record never writes the report again. It never parks, so it cannot hang.
private actor CountingModerationStore: ModerationStore {

    private var reports: [ContentReport]
    private(set) var saveCount = 0

    init(reports: [ContentReport]) {
        self.reports = reports
    }

    func reports() async throws -> [ContentReport] {
        reports.sorted { $0.reportedAt > $1.reportedAt }
    }

    func report(id: String) async throws -> ContentReport? {
        reports.first { $0.id == id }
    }

    func save(_ report: ContentReport) async throws {
        saveCount += 1
        if let index = reports.firstIndex(where: { $0.id == report.id }) {
            reports[index] = report
        } else {
            reports.append(report)
        }
    }
}

/// A test-only `ModerationStore` whose `save` PARKS until the test releases it.
///
/// It exists so a decision can be held in flight — long enough to attempt a SECOND decision for the
/// same report — without depending on timing. Everything except `save` behaves like the in-memory
/// store.
private actor ParkingModerationStore: ModerationStore {

    private var reports: [ContentReport]
    private var parked: CheckedContinuation<Void, Never>?
    private var releaseWasRequested = false

    init(reports: [ContentReport]) {
        self.reports = reports
    }

    func reports() async throws -> [ContentReport] {
        reports.sorted { $0.reportedAt > $1.reportedAt }
    }

    func report(id: String) async throws -> ContentReport? {
        reports.first { $0.id == id }
    }

    func save(_ report: ContentReport) async throws {
        if !releaseWasRequested {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                if releaseWasRequested {
                    continuation.resume()
                } else {
                    parked = continuation
                }
            }
            parked = nil
        }
        if let index = reports.firstIndex(where: { $0.id == report.id }) {
            reports[index] = report
        } else {
            reports.append(report)
        }
    }

    /// Releases a parked `save`.
    ///
    /// Safe when it arrives BEFORE the park: the release is remembered and the later `save` proceeds
    /// instead of parking, so a regressed guard fails the test rather than hanging it.
    func release() {
        releaseWasRequested = true
        parked?.resume()
        parked = nil
    }
}


// MARK: - Moderation audit lifecycle

@Suite("Moderation audit lifecycle (F12)")
struct ModerationAuditLifecycleTests {

    @Test("Only `applied` claims the action happened, so an attempt cannot read as a decision")
    func onlyAppliedClaimsApplied() {
        #expect(AuditOutcome.applied.claimsApplied)
        #expect(AuditOutcome.attempted.claimsApplied == false)
        #expect(AuditOutcome.failed.claimsApplied == false)
    }

    @Test("Only `attempted` is unresolved — the one state that needs a retry")
    func onlyAttemptedIsUnresolved() {
        #expect(AuditOutcome.attempted.isUnresolved)
        #expect(AuditOutcome.applied.isUnresolved == false)
        #expect(AuditOutcome.failed.isUnresolved == false)
    }

    @Test("A legacy entry carries no outcome, and therefore claims nothing at all")
    func legacyEntryCarriesNoOutcome() {
        let legacy = AuditEntry(action: .moderationRemoved, actorName: "Admin", detail: "Old decision")

        #expect(legacy.outcome == nil, "a legacy entry carries no lifecycle state")
        // `?? false` rather than comparing the OPTIONAL to `false`: with no outcome there is nothing to
        // read, so `nil == false` is itself untrue. The assertion was wrong, not the model.
        #expect((legacy.outcome?.claimsApplied ?? false) == false, "no outcome must not read as applied")
        #expect((legacy.outcome?.isUnresolved ?? false) == false, "nor as an open attempt")
        #expect(legacy.correlationID == nil)
    }

    @Test("The lifecycle wording resolves from the F12 table, and no two states read the same")
    func lifecycleCopyResolves() {
        let attempted = AdminCopy.auditOutcome(.attempted)
        let applied = AdminCopy.auditOutcome(.applied)
        let failed = AdminCopy.auditOutcome(.failed)

        #expect(attempted != "admin.audit.outcome.attempted")
        #expect(applied != "admin.audit.outcome.applied")
        #expect(failed != "admin.audit.outcome.failed")
        #expect(Set([attempted, applied, failed]).count == 3, "the three states are distinct in words")

        #expect(AdminCopy.moderationAlreadyProcessing != "admin.moderation.alreadyProcessing")
        #expect(AdminCopy.moderationProcessing != "admin.moderation.processing")
    }
}


// MARK: - Payment monitoring (K01)

@Suite("Payment monitor mapping (K01)")
struct AdminPaymentMonitorMapperTests {

    private func document(
        uid: String = "u_1",
        plan: String = "plus",
        term: String = "monthly",
        amountFils: Int = 1_900,
        status: String = "CAPTURED",
        createdAt: Double = 1_700_000_000
    ) -> [String: Any] {
        [
            "uid": uid,
            "plan": plan,
            "term": term,
            "amountFils": amountFils,
            "currency": "BHD",
            "status": status,
            "tapChargeId": "ch_1",
            "idempotencyKey": "k1",
            "createdAt": createdAt,
        ]
    }

    @Test("The server's status vocabulary maps onto the monitored one")
    func statusVocabulary() {
        #expect(PaymentMonitorStatus.fromStored("CAPTURED") == .succeeded)
        #expect(PaymentMonitorStatus.fromStored("succeeded") == .succeeded)
        #expect(PaymentMonitorStatus.fromStored("INITIATED") == .pending)
        #expect(PaymentMonitorStatus.fromStored("pending") == .pending)
        #expect(PaymentMonitorStatus.fromStored("refunded") == .refunded)
        #expect(PaymentMonitorStatus.fromStored("DECLINED") == .failed)
        #expect(
            PaymentMonitorStatus.fromStored(nil) == .failed,
            "a charge whose state cannot be read is never called successful"
        )
    }

    @Test("Only `pending` is open, so only it is drawn as needing attention")
    func onlyPendingIsOpen() {
        #expect(PaymentMonitorStatus.pending.isOpen)
        #expect(PaymentMonitorStatus.succeeded.isOpen == false)
        #expect(PaymentMonitorStatus.failed.isOpen == false)
        #expect(PaymentMonitorStatus.refunded.isOpen == false)
    }

    @Test("A captured charge decodes every field the monitor shows")
    func decodesACapturedCharge() throws {
        let payment = try #require(AdminPaymentMonitorMapper.payment(from: document(), id: "ch_1"))

        #expect(payment.id == "ch_1")
        #expect(payment.uid == "u_1")
        #expect(payment.status == .succeeded)
        #expect(payment.amountFils == 1_900)
        #expect(payment.currency == "BHD")
        #expect(payment.tapChargeId == "ch_1")
        #expect(payment.plan == .plus)
        #expect(payment.term == .monthly)
    }

    @Test("A charge with no owner is refused rather than shown with a blank account")
    func refusesAMissingOwner() {
        #expect(AdminPaymentMonitorMapper.payment(from: document(uid: ""), id: "ch_1") == nil)

        var withoutUid = document()
        withoutUid["uid"] = nil
        #expect(AdminPaymentMonitorMapper.payment(from: withoutUid, id: "ch_1") == nil)
    }

    @Test("An unrecognised plan is kept verbatim rather than coerced into a real tier")
    func keepsAnUnknownPlan() throws {
        let payment = try #require(
            AdminPaymentMonitorMapper.payment(from: document(plan: "enterprise"), id: "ch_1")
        )
        #expect(payment.plan == nil)
        #expect(payment.planRaw == "enterprise")
    }

    @Test("A charge with no date reads as the epoch, never as freshly filed")
    func undatedFallsBackToTheEpoch() throws {
        var data = document(status: "INITIATED")
        data["createdAt"] = nil
        let payment = try #require(AdminPaymentMonitorMapper.payment(from: data, id: "ch_1"))
        #expect(payment.createdAt == Date(timeIntervalSince1970: 0))
    }

    @Test("`paidAt` wins when the webhook has captured the charge")
    func paidAtWins() throws {
        var data = document(createdAt: 1_700_000_000)
        data["paidAt"] = 1_700_000_500 as Double
        let payment = try #require(AdminPaymentMonitorMapper.payment(from: data, id: "ch_1"))
        #expect(payment.createdAt == Date(timeIntervalSince1970: 1_700_000_500))
    }

    @Test("The projection has no field a card number could occupy")
    func carriesNoCardData() throws {
        var data = document()
        data["last4"] = "4242"
        data["cardNumber"] = "4242424242424242"
        data["cvv"] = "123"

        let payment = try #require(AdminPaymentMonitorMapper.payment(from: data, id: "ch_1"))
        // The monitor's model simply has nowhere to put them: the backend never writes card data,
        // so a monitor that displayed it would be inventing it.
        #expect(payment.amountFils == 1_900)
        #expect(payment.status == .succeeded)
    }
}


@Suite("Payment monitor screen (K01)")
@MainActor
struct PaymentMonitorViewModelTests {

    private func payment(
        id: String,
        uid: String = "u_1",
        status: PaymentMonitorStatus,
        planRaw: String = "plus",
        termRaw: String = "monthly",
        amountFils: Int = 1_900,
        daysAgo: Double = 0
    ) -> MonitoredPayment {
        MonitoredPayment(
            id: id,
            uid: uid,
            planRaw: planRaw,
            termRaw: termRaw,
            amountFils: amountFils,
            currency: "BHD",
            status: status,
            tapChargeId: "ch_\(id)",
            createdAt: Date(timeIntervalSince1970: 1_700_000_000 - daysAgo * 86_400)
        )
    }

    private func model(
        _ payments: [MonitoredPayment],
        actorRole: AppRole = .admin
    ) -> (PaymentMonitorViewModel, InMemoryAdminPaymentMonitorStore) {
        let store = InMemoryAdminPaymentMonitorStore(seededWith: payments)
        return (PaymentMonitorViewModel(store: store, actorRole: actorRole), store)
    }

    @Test("An untouched platform shows the empty state rather than a fabricated charge")
    func emptyByDefault() async {
        let (viewModel, _) = model([])
        await viewModel.load()

        #expect(viewModel.payments.isEmpty)
        #expect(viewModel.isFilteredEmpty == false, "an empty platform is not a filtered-empty one")
        #expect(viewModel.error == nil)
    }

    @Test("The K01 statuses are counted, and pending is the headline")
    func countsByStatus() async {
        let (viewModel, _) = model([
            payment(id: "a", status: .succeeded),
            payment(id: "b", status: .failed),
            payment(id: "c", status: .pending),
            payment(id: "d", status: .pending),
            payment(id: "e", status: .refunded),
        ])
        await viewModel.load()

        #expect(viewModel.count(of: .succeeded) == 1)
        #expect(viewModel.count(of: .failed) == 1)
        #expect(viewModel.count(of: .pending) == 2)
        #expect(viewModel.count(of: .refunded) == 1)
        #expect(viewModel.pendingCount == 2)
        #expect(viewModel.pendingCountTitle().contains("2"))
    }

    @Test("The status filter narrows the list while the counts keep describing the platform")
    func statusFilter() async {
        let (viewModel, _) = model([
            payment(id: "a", status: .succeeded),
            payment(id: "b", status: .pending),
        ])
        await viewModel.load()

        viewModel.statusFilter = .pending
        #expect(viewModel.visiblePayments.map(\.id) == ["b"])
        #expect(viewModel.count(of: .succeeded) == 1, "the summary still counts the hidden charge")
        #expect(viewModel.hasActiveFilters)

        viewModel.clearFilters()
        #expect(viewModel.visiblePayments.count == 2)
    }

    @Test("Search matches the account, the plan, the term and the charge reference")
    func search() async {
        let (viewModel, _) = model([
            payment(id: "a", uid: "u_alpha", status: .succeeded),
            payment(id: "b", uid: "u_beta", status: .succeeded, planRaw: "pro", termRaw: "annual"),
        ])
        await viewModel.load()

        viewModel.query = "alpha"
        #expect(viewModel.visiblePayments.map(\.id) == ["a"])

        viewModel.query = "pro"
        #expect(viewModel.visiblePayments.map(\.id) == ["b"])

        viewModel.query = "annual"
        #expect(viewModel.visiblePayments.map(\.id) == ["b"])

        viewModel.query = "ch_b"
        #expect(viewModel.visiblePayments.map(\.id) == ["b"])

        viewModel.query = "zzz"
        #expect(viewModel.visiblePayments.isEmpty)
        #expect(viewModel.isFilteredEmpty)
    }

    @Test("Newest first, as the store returns them")
    func newestFirst() async {
        let (viewModel, _) = model([
            payment(id: "old", status: .succeeded, daysAgo: 5),
            payment(id: "new", status: .succeeded, daysAgo: 1),
        ])
        await viewModel.load()
        #expect(viewModel.visiblePayments.map(\.id) == ["new", "old"])
    }

    @Test("A read that fails is reported, not shown as an empty platform")
    func failedReadIsReported() async {
        let (viewModel, store) = model([payment(id: "a", status: .succeeded)])
        await store.forceFailure(.storageFailed)

        await viewModel.load()

        #expect(viewModel.error != nil, "a failed read must not fall through to the empty state")
        #expect(viewModel.isLoading == false)
    }

    @Test("A non-admin is refused BEFORE any read, and never sees a charge")
    func nonAdminIsRefused() async {
        let (viewModel, _) = model([payment(id: "a", status: .succeeded)], actorRole: .student)

        #expect(viewModel.canMonitor == false)
        await viewModel.load()

        #expect(viewModel.payments.isEmpty, "nothing was read")
        #expect(viewModel.error == .notPermitted)
    }

    @Test("An unknown plan is shown as stored, never guessed at")
    func unknownPlanIsShownVerbatim() async throws {
        let (viewModel, _) = model([payment(id: "a", status: .succeeded, planRaw: "enterprise")])
        await viewModel.load()

        let row = try #require(viewModel.visiblePayments.first)
        #expect(viewModel.planTitle(row) == "enterprise")
    }

    @Test("The amount is rendered by the one money formatter the receipts already use")
    func amountUsesTheSharedFormatter() async throws {
        let (viewModel, _) = model([payment(id: "a", status: .succeeded, amountFils: 1_900)])
        await viewModel.load()

        let row = try #require(viewModel.visiblePayments.first)
        #expect(viewModel.amountTitle(row) == MoneyText.price(1_900))
    }

    @Test("Every K01 string comes from the F12 table, not the raw key")
    func copyIsLocalised() async {
        let (viewModel, _) = model([payment(id: "a", status: .succeeded)])
        await viewModel.load()

        #expect(viewModel.title == AdminCopy.paymentMonitorTitle)
        #expect(viewModel.statusTitle(.pending) == "Pending")
        #expect(viewModel.statusTitle(.succeeded) == "Successful")
        #expect(viewModel.statusTitle(.failed) == "Failed")
        #expect(viewModel.notAuthorizedTitle != "admin.payment.notAuthorized")
    }
}


// MARK: - Account recovery (K02)

@Suite("Account recovery (K02)")
@MainActor
struct AccountRecoveryViewModelTests {

    private func openCase() -> RecoveryCase {
        RecoveryCase(
            subjectName: "Sara Ali",
            subjectEmail: "sara@studyforge.test",
            kind: .forgotPassword
        )
    }

    private func model(
        cases: [RecoveryCase] = [],
        actorRole: AppRole = .admin
    ) -> (AccountRecoveryViewModel, InMemoryAccountRecoveryStore, InMemoryAIConfigurationStore) {
        let store = InMemoryAccountRecoveryStore(seededWith: cases)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AccountRecoveryViewModel(
            store: store,
            audit: audit,
            auth: MockAuthService(latency: .zero),
            actorName: "Shahad Ashoor",
            actorRole: actorRole
        )
        return (viewModel, store, audit)
    }

    @Test("A request needs a name and a plausible address before anything is written")
    func formIsValidated() async throws {
        let (viewModel, store, _) = model()
        viewModel.draftName = "Sara Ali"
        viewModel.draftEmail = "not-an-address"

        #expect(await viewModel.openCase() == false)

        #expect(viewModel.formError != nil)
        #expect(try await store.cases().isEmpty, "nothing was written")
    }

    @Test("Opening a request records the case and clears the form")
    func openingRecordsTheCase() async {
        let (viewModel, _, _) = model()
        viewModel.draftName = "Sara Ali"
        viewModel.draftEmail = "sara@studyforge.test"
        viewModel.draftKind = .lostEmailAccess
        viewModel.draftNote = "Called the office"

        #expect(await viewModel.openCase())

        #expect(viewModel.cases.count == 1)
        #expect(viewModel.cases.first?.kind == .lostEmailAccess)
        #expect(viewModel.draftName.isEmpty)
        #expect(viewModel.draftEmail.isEmpty)
    }

    @Test("An identity check moves the request out of awaiting verification")
    func recordingAVerificationVerifies() async throws {
        let (viewModel, _, _) = model(cases: [openCase()])
        await viewModel.load()
        let row = try #require(viewModel.cases.first)
        #expect(row.status == .awaitingVerification)

        #expect(await viewModel.record(.studentRecordMatched, for: row))

        let updated = try #require(viewModel.cases.first)
        #expect(updated.status == .verified)
        #expect(updated.isIdentityVerified)
    }

    @Test("The reset link is refused until an identity check is recorded")
    func resetRefusedBeforeVerification() async throws {
        let (viewModel, _, audit) = model(cases: [openCase()])
        await viewModel.load()
        let row = try #require(viewModel.cases.first)

        #expect(await viewModel.sendPasswordReset(for: row) == false)

        #expect(viewModel.refusal != nil)
        #expect(viewModel.cases.first?.status == .awaitingVerification, "the case is untouched")
        #expect(try await audit.auditLog().isEmpty, "and nothing is recorded, because nothing happened")
    }

    @Test("A verified forgotten-password request sends Firebase's reset link, and is audited")
    func resetIsSentAndAudited() async throws {
        let (viewModel, _, audit) = model(cases: [openCase()])
        await viewModel.load()
        let row = try #require(viewModel.cases.first)
        _ = await viewModel.record(.studentRecordMatched, for: row)

        let verified = try #require(viewModel.cases.first)
        #expect(await viewModel.sendPasswordReset(for: verified))

        #expect(viewModel.cases.first?.status == .resolved)
        let trail = try await audit.auditLog()
        #expect(trail.count == 1)
        #expect(trail.first?.action == .accountRecoveryActioned)
        #expect(trail.first?.actorName == "Shahad Ashoor")
        #expect(
            trail.first?.detail.contains("Matched the institution's record") == true,
            "the basis for the action is recorded with it"
        )
    }

    @Test("Lost email access is refused with the reason, never attempted")
    func lostEmailAccessIsBlocked() async throws {
        let lost = RecoveryCase(
            subjectName: "Omar Hassan",
            subjectEmail: "omar@studyforge.test",
            kind: .lostEmailAccess
        )
        let (viewModel, _, audit) = model(cases: [lost])
        await viewModel.load()
        let row = try #require(viewModel.cases.first)
        _ = await viewModel.record(.secondaryChannelConfirmed, for: row)

        let verified = try #require(viewModel.cases.first)
        #expect(await viewModel.sendPasswordReset(for: verified) == false)

        // The success path was never taken, so the provider was never asked: a resolved case and an
        // ACTIONED line are what a send always leaves behind, and neither is present.
        #expect(viewModel.refusal != nil, "the admin is told why")
        #expect(viewModel.cases.first?.status == .blocked)
        let trail = try await audit.auditLog()
        #expect(trail.first?.action == .accountRecoveryRefused, "the refusal is recorded, not dropped")
    }

    @Test("A case can be closed as unrecoverable here, and that is recorded")
    func unrecoverableIsRecorded() async throws {
        let (viewModel, _, audit) = model(cases: [openCase()])
        await viewModel.load()
        let row = try #require(viewModel.cases.first)

        #expect(await viewModel.markUnrecoverable(row))

        #expect(viewModel.cases.first?.status == .blocked)
        #expect(viewModel.cases.first?.resolvedAt != nil)
        #expect(try await audit.auditLog().first?.action == .accountRecoveryRefused)
    }

    @Test("A non-admin is refused and reads nothing")
    func nonAdminIsRefused() async {
        let (viewModel, _, _) = model(cases: [openCase()], actorRole: .student)

        #expect(viewModel.canRecover == false)
        await viewModel.load()

        #expect(viewModel.cases.isEmpty)
        #expect(viewModel.error == .notPermitted)
    }

    @Test("A store that fails is reported, not shown as an empty queue")
    func failedReadIsReported() async {
        let store = InMemoryAccountRecoveryStore(seededWith: [openCase()])
        await store.forceFailure(.storageFailed)
        let viewModel = AccountRecoveryViewModel(
            store: store,
            audit: InMemoryAIConfigurationStore(),
            auth: MockAuthService(latency: .zero),
            actorName: "Shahad Ashoor",
            actorRole: .admin
        )

        await viewModel.load()

        #expect(viewModel.error != nil)
    }

    @Test("Every K02 string resolves from the F12 table, not the raw key")
    func copyIsLocalised() {
        #expect(AdminCopy.recoveryTitle != "admin.recovery.title")
        #expect(AdminCopy.recoveryBlockedLostEmail != "admin.recovery.blockedLostEmail")
        #expect(AdminCopy.recoveryStatus(.verified) == "Identity checked")
        #expect(AdminCopy.recoveryKind(.lostEmailAccess) == "Lost email access")
        #expect(AdminCopy.auditActionRecoveryRefused != "admin.audit.action.recoveryRefused")
    }
}


// MARK: - System monitoring (K03)

@Suite("System monitoring (K03)")
@MainActor
struct SystemMonitorViewModelTests {

    private func run(
        status: String = "ok",
        finishedHoursAgo: Double = 1,
        durationMs: Int = 1_500,
        usersActive: Int = 7
    ) -> RollupRun {
        // Anchored to the same `Date.now` the view model compares against. A hardcoded epoch
        // (1_700_000_000 is November 2023) made a supposedly recent run read as years stale, which is
        // what failed this suite in CI. The margins are an hour against a 36-hour threshold and
        // 48 hours against the same, so neither case can flake on a slow runner.
        let finished = Date.now.addingTimeInterval(-finishedHoursAgo * 3_600)
        return RollupRun(from: [
            "status": status,
            "lastRunStartedAt": finished.timeIntervalSince1970 - 1.5,
            "lastRunFinishedAt": finished.timeIntervalSince1970,
            "durationMs": durationMs,
            "usersActive": usersActive,
        ])!
    }

    private func model(
        run: RollupRun? = nil,
        entries: [SystemErrorEntry] = [],
        actorRole: AppRole = .admin
    ) -> (SystemMonitorViewModel, InMemorySystemHealthStore, InMemorySystemErrorLogStore) {
        let health = InMemorySystemHealthStore(seededWith: run)
        let log = InMemorySystemErrorLogStore(seededWith: entries)
        return (SystemMonitorViewModel(health: health, log: log, actorRole: actorRole), health, log)
    }

    @Test("The roll-up document decodes into the real fields")
    func rollupDecodes() throws {
        let decoded = try #require(RollupRun(from: [
            "status": "ok",
            "lastRunStartedAt": 1_700_000_000 as Double,
            "lastRunFinishedAt": 1_700_000_010 as Double,
            "durationMs": 10_000,
            "usersActive": 42,
        ]))

        #expect(decoded.didSucceed)
        #expect(decoded.durationMs == 10_000)
        #expect(decoded.usersActive == 42)
        #expect(decoded.finishedAt == Date(timeIntervalSince1970: 1_700_000_010))
    }

    @Test("A document with no status is not a run")
    func rollupWithoutStatusIsRefused() {
        #expect(RollupRun(from: ["durationMs": 5]) == nil)
    }

    @Test("A run that did not report ok is not called successful")
    func nonOkIsNotSuccess() throws {
        let decoded = try #require(RollupRun(from: ["status": "failed"]))
        #expect(decoded.didSucceed == false)
    }

    @Test("An error entry keeps the app's own title and the reference, and nothing else")
    func entryKeepsOnlySafeFields() {
        let server = SystemErrorEntry.from(.server(reference: "admin-store-failed"), source: "moderation-queue")
        #expect(server.code == AppError.server(reference: "admin-store-failed").title)
        #expect(server.reference == "admin-store-failed")
        #expect(server.source == "moderation-queue")

        // A failure with no reference carries none — and there is no field for a payload to travel in.
        let offline = SystemErrorEntry.from(.offline, source: "payment-monitor")
        #expect(offline.reference == nil)
        #expect(offline.code == AppError.offline.title)
    }

    @Test("A job that has never reported is surfaced, not hidden")
    func neverRunNeedsAttention() async {
        let (viewModel, _, _) = model(run: nil)
        await viewModel.load()

        #expect(viewModel.run == nil)
        #expect(viewModel.needsAttention, "no run is something an operator must be able to see")
        #expect(viewModel.error == nil, "an absent document is not a read failure")
    }

    @Test("A recent successful run needs no attention")
    func recentSuccessIsFine() async {
        let (viewModel, _, _) = model(run: run())
        await viewModel.load()

        #expect(viewModel.needsAttention == false)
        #expect(viewModel.isStale() == false)
    }

    @Test("A run older than the threshold is stale, and one that failed needs attention")
    func staleAndFailed() async {
        let (stale, _, _) = model(run: run(finishedHoursAgo: 48))
        await stale.load()
        #expect(stale.isStale())
        #expect(stale.needsAttention)

        let (failed, _, _) = model(run: run(status: "error"))
        await failed.load()
        #expect(failed.run?.didSucceed == false)
        #expect(failed.needsAttention)
    }

    @Test("The source filter narrows the log and offers only sources that appear")
    func sourceFilter() async {
        let (viewModel, _, _) = model(entries: [
            SystemErrorEntry.from(.offline, source: "payment-monitor"),
            SystemErrorEntry.from(.unknown, source: "moderation-queue"),
            SystemErrorEntry.from(.unknown, source: "payment-monitor"),
        ])
        await viewModel.load()

        #expect(viewModel.sources == ["moderation-queue", "payment-monitor"])
        #expect(viewModel.visibleEntries.count == 3)

        viewModel.sourceFilter = "payment-monitor"
        #expect(viewModel.visibleEntries.count == 2)
        #expect(viewModel.visibleEntries.allSatisfy { $0.source == "payment-monitor" })
    }

    @Test("An empty log is a stated empty state, not a blank screen")
    func emptyLog() async {
        let (viewModel, _, _) = model(entries: [])
        await viewModel.load()

        #expect(viewModel.entries.isEmpty)
        #expect(viewModel.isFilteredEmpty == false)
        #expect(viewModel.sources.isEmpty)
    }

    @Test("A non-admin is refused and reads nothing")
    func nonAdminIsRefused() async {
        let (viewModel, _, _) = model(run: run(), entries: [], actorRole: .student)

        #expect(viewModel.canMonitor == false)
        await viewModel.load()

        #expect(viewModel.run == nil)
        #expect(viewModel.entries.isEmpty)
        #expect(viewModel.error == .notPermitted)
    }

    @Test("A read that fails is reported rather than shown as healthy")
    func failedReadIsReported() async {
        let (viewModel, health, _) = model(run: run())
        await health.forceFailure(.storageFailed)

        await viewModel.load()

        #expect(viewModel.error != nil)
    }

    @Test("Every K03 string resolves from the F12 table, not the raw key")
    func copyIsLocalised() async {
        let (viewModel, _, _) = model(run: run(), entries: [])
        await viewModel.load()

        #expect(viewModel.title == AdminCopy.systemMonitorTitle)
        #expect(AdminCopy.systemHealthNeverRun != "admin.system.neverRun")
        #expect(AdminCopy.systemMonitorLimitation != "admin.system.limitation")
    }
}


// MARK: - Security monitoring (K04)

@Suite("Security monitoring (K04)")
@MainActor
struct SecurityMonitorViewModelTests {

    private func model(
        events: [SecurityEvent] = [],
        actorRole: AppRole = .admin
    ) -> (SecurityMonitorViewModel, InMemorySecurityEventLogStore) {
        let store = InMemorySecurityEventLogStore(seededWith: events)
        return (SecurityMonitorViewModel(store: store, actorRole: actorRole), store)
    }

    @Test("A non-admin opening the console IS the event, and is recorded before anything is shown")
    func nonAdminAttemptIsRecorded() async throws {
        let (viewModel, store) = model(events: [], actorRole: .student)

        #expect(viewModel.canMonitor == false)
        await viewModel.load()

        // Nothing was disclosed...
        #expect(viewModel.events.isEmpty)
        #expect(viewModel.error == .notPermitted)

        // ...and the attempt itself is the record.
        let recorded = try await store.events()
        #expect(recorded.count == 1)
        #expect(recorded.first?.kind == .unauthorizedAccessAttempt)
        #expect(recorded.first?.actorRole == "student")
        #expect(recorded.first?.surface == SecurityMonitorViewModel.surface)
    }

    @Test("An admin read records nothing")
    func adminReadRecordsNothing() async throws {
        let (viewModel, store) = model(events: [
            SecurityEvent(kind: .sensitiveOperationRefused, surface: "moderation-queue",
                          actorRole: "admin", detail: "Refused.")
        ])

        await viewModel.load()

        #expect(viewModel.events.count == 1)
        #expect(try await store.events().count == 1, "reading is not itself an event")
    }

    @Test("The event kind filter and the search narrow the list together")
    func filtering() async {
        let (viewModel, _) = model(events: [
            SecurityEvent(kind: .unauthorizedAccessAttempt, surface: "security-monitor",
                          actorRole: "student", detail: "Refused."),
            SecurityEvent(kind: .sensitiveOperationRefused, surface: "payment-monitor",
                          actorRole: "admin", detail: "Refused."),
        ])
        await viewModel.load()
        #expect(viewModel.visibleEvents.count == 2)

        viewModel.kindFilter = .unauthorizedAccessAttempt
        #expect(viewModel.visibleEvents.count == 1)

        viewModel.kindFilter = nil
        viewModel.query = "payment"
        #expect(viewModel.visibleEvents.count == 1)
        #expect(viewModel.visibleEvents.first?.surface == "payment-monitor")

        viewModel.query = "zzz"
        #expect(viewModel.visibleEvents.isEmpty)
        #expect(viewModel.isFilteredEmpty)
    }

    @Test("An event has no field a secret could occupy")
    func eventCarriesNoSecret() {
        // Stated as a test because the guarantee is the TYPE's shape: there is nowhere to put a token,
        // a password, a payload or file contents, so no scrubbing step can be forgotten.
        let event = SecurityEvent(
            kind: .sensitiveOperationRefused,
            surface: "moderation-queue",
            actorRole: "admin",
            detail: "Refused."
        )
        #expect(event.actorRole == "admin")
        #expect(event.detail == "Refused.")
    }

    @Test("An empty log is a stated empty state")
    func emptyLog() async {
        let (viewModel, _) = model(events: [])
        await viewModel.load()

        #expect(viewModel.events.isEmpty)
        #expect(viewModel.isFilteredEmpty == false)
        #expect(viewModel.error == nil)
    }

    @Test("A read that fails is reported, not shown as an empty log")
    func failedReadIsReported() async {
        let (viewModel, store) = model(events: [])
        await store.forceFailure(.storageFailed)

        await viewModel.load()

        #expect(viewModel.error != nil)
    }

    @Test("Every K04 string resolves from the F12 table, not the raw key")
    func copyIsLocalised() {
        #expect(AdminCopy.securityTitle != "admin.security.title")
        #expect(AdminCopy.securityKind(.unauthorizedAccessAttempt) == "Unauthorized access attempt")
        #expect(
            AdminCopy.securityCoverageNotice.contains(".env"),
            "the limit names .env explicitly rather than leaving it implied"
        )
    }
}


// MARK: - User management authorization (K03)

@Suite("Admin user management authorization (K03)")
@MainActor
struct AdminUsersAuthorizationTests {

    private func model(
        actorRole: AppRole
    ) -> (AdminUsersViewModel, InMemoryAdminDirectoryStore, InMemoryAIConfigurationStore) {
        // The ACTING admin is IN the directory, because a signed-in admin's own account is: without
        // that row `selfProtectionSurvives` has no `admin_self` to find in the roster, and the guard
        // it proves would be untestable from the list the screen actually reads.
        let me = PlatformUser(
            id: "admin_self",
            displayName: "Shahad Ashoor",
            email: "admin@studyforge.test",
            role: .admin
        )
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples + [me])
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store,
            audit: audit,
            actorId: "admin_self",
            actorName: "Shahad Ashoor",
            actorRole: actorRole
        )
        return (viewModel, store, audit)
    }

    @Test("An administrator may read the roster and manage accounts")
    func adminIsPermitted() async {
        let (viewModel, _, _) = model(actorRole: .admin)

        #expect(viewModel.canManageAccounts)
        await viewModel.load()

        #expect(viewModel.users.isEmpty == false)
        #expect(viewModel.error == nil)
    }

    @Test("A student is refused the roster read BEFORE the store is touched")
    func studentReadIsRefusedBeforeStore() async {
        let (viewModel, store, audit) = model(actorRole: .student)

        #expect(viewModel.canManageAccounts == false)
        await viewModel.load()

        #expect(viewModel.users.isEmpty, "nothing was read")
        #expect(viewModel.error == .notPermitted)
        #expect(viewModel.validationMessage != nil, "the refusal is explained")
        // The store still holds the seeded roster, proving the refusal happened on this side of it.
        #expect(try! await store.users().isEmpty == false)
        #expect(try! await audit.auditLog().isEmpty, "a refused read records nothing")
    }

    @Test("A tutor is refused the roster read too — only an administrator may")
    func tutorReadIsRefused() async {
        let (viewModel, _, _) = model(actorRole: .tutor)

        #expect(viewModel.canManageAccounts == false)
        await viewModel.load()

        #expect(viewModel.users.isEmpty)
        #expect(viewModel.error == .notPermitted)
    }

    @Test("A non-admin write is refused before the store, and nothing is written")
    func nonAdminWriteIsRefusedBeforeStore() async throws {
        let (viewModel, store, audit) = model(actorRole: .student)
        let target = try #require(await store.user(id: "u_2"))
        let originalRole = target.role
        let originalStatus = target.status

        let didChangeRole = await viewModel.setRole(.tutor, for: target)
        let didSuspend = await viewModel.toggleSuspension(target)

        #expect(didChangeRole == false)
        #expect(didSuspend == false)
        #expect(viewModel.validationMessage != nil, "the refusal is explained")

        // The store is exactly as it was: no role change, no suspension, no audit line.
        #expect(try await store.user(id: "u_2")?.role == originalRole)
        #expect(try await store.user(id: "u_2")?.status == originalStatus)
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("Self-account protection survives the authorization guard")
    func selfProtectionSurvives() async throws {
        let (viewModel, _, audit) = model(actorRole: .admin)
        await viewModel.load()
        let me = try #require(viewModel.users.first { $0.id == "admin_self" })

        #expect(await viewModel.setRole(.student, for: me) == false)
        #expect(await viewModel.toggleSuspension(me) == false)

        #expect(viewModel.validationMessage == AdminCopy.selfActionRefused)
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("An administrator can still suspend and restore an account")
    func adminWritesStillWork() async throws {
        let (viewModel, store, audit) = model(actorRole: .admin)
        await viewModel.load()
        let other = try #require(viewModel.users.first { $0.id == "u_2" })

        #expect(await viewModel.toggleSuspension(other))

        #expect(try await store.user(id: "u_2")?.status == .suspended)
        #expect(try await audit.auditLog().count == 1, "the action is recorded")
    }

    @Test("The password-reset protections from the support actions still hold")
    func resetProtectionsStillHold() async throws {
        let (viewModel, store, _) = model(actorRole: .student)
        let target = try #require(await store.user(id: "u_2"))

        #expect(await viewModel.sendPasswordReset(for: target, using: MockAuthService(latency: .zero)) == false)
        #expect(viewModel.validationMessage != nil)
    }
}


// MARK: - Audit failure surfacing (K06/K09)

@Suite("Admin audit failure surfacing (K06/K09)")
@MainActor
struct AdminAuditFailureTests {

    // MARK: Taxonomy

    private func taxonomy(
        audit: InMemoryAIConfigurationStore = InMemoryAIConfigurationStore()
    ) -> (TaxonomyManageViewModel, InMemoryTaxonomyStore, InMemoryAIConfigurationStore) {
        let store = InMemoryTaxonomyStore(seededWith: TaxonomyTerm.samples)
        let viewModel = TaxonomyManageViewModel(store: store, audit: audit, actorName: "Shahad Ashoor")
        return (viewModel, store, audit)
    }

    @Test("Both operations succeeding records the line and warns about nothing")
    func taxonomyHappyPath() async throws {
        let (viewModel, _, audit) = taxonomy()
        await viewModel.load()
        let term = try #require(viewModel.visibleTerms.first)

        await viewModel.delete(term)

        #expect(viewModel.error == nil)
        #expect(viewModel.evidenceWarning == nil)
        #expect(try await audit.auditLog().count == 1)
    }

    @Test("A failing primary operation is an error, and nothing is recorded")
    func taxonomyPrimaryFailure() async throws {
        let (viewModel, store, audit) = taxonomy()
        await viewModel.load()
        let term = try #require(viewModel.visibleTerms.first)
        await store.forceFailure(.storageFailed)

        await viewModel.delete(term)

        #expect(viewModel.error != nil, "the delete failed")
        #expect(viewModel.evidenceWarning == nil, "and it is not also reported as an audit problem")
        #expect(try await audit.auditLog().isEmpty, "nothing happened, so nothing is recorded")
    }

    @Test("An audit failure after a successful delete warns, and does NOT report the delete as failed")
    func taxonomyAuditFailureAfterSuccess() async throws {
        let audit = InMemoryAIConfigurationStore()
        let (viewModel, store, _) = taxonomy(audit: audit)
        await viewModel.load()
        let term = try #require(viewModel.visibleTerms.first)
        await audit.forceFailure(.storageFailed)

        await viewModel.delete(term)

        #expect(viewModel.error == nil, "the delete SUCCEEDED — reporting a failure would be a lie")
        #expect(viewModel.evidenceWarning != nil, "but the missing record is surfaced")
        // The term really is gone, which is why the warning must not invite a repeat.
        #expect(try await store.terms().contains { $0.id == term.id } == false)
    }

    @Test("The warning copy says nothing needs repeating, and no retry is offered")
    func taxonomyWarningCopyIsHonest() async {
        let (viewModel, _, _) = taxonomy()
        await viewModel.load()

        #expect(viewModel.evidenceWarningTitle != "admin.evidenceWarning")
        #expect(
            viewModel.evidenceWarningTitle.contains("Nothing needs repeating"),
            "the copy must not suggest re-running an operation that already landed"
        )
    }

    @Test("Merging records the surviving term as the target, and a failed audit still warns")
    func taxonomyMergeAuditFailure() async throws {
        let audit = InMemoryAIConfigurationStore()
        let (viewModel, store, _) = taxonomy(audit: audit)
        await viewModel.load()
        let source = try #require(viewModel.visibleTerms.first { $0.name == "Bio" })
        let target = try #require(viewModel.visibleTerms.first { $0.name == "Biology" })

        await viewModel.merge(source, into: target)
        let recorded = try await audit.auditLog()
        #expect(recorded.first?.target == "Biology", "the survivor is the stable target")

        // Now the audit write fails: the merge still holds, and only the warning changes.
        await audit.forceFailure(.storageFailed)
        let another = try #require(viewModel.visibleTerms.first { $0.name != "Biology" })
        await viewModel.merge(another, into: target)

        #expect(viewModel.error == nil)
        #expect(viewModel.evidenceWarning != nil)
        #expect(try await store.terms().contains { $0.id == another.id } == false)
    }

    // MARK: Broadcast

    private func composer(
        audit: InMemoryAIConfigurationStore = InMemoryAIConfigurationStore()
    ) -> (BroadcastComposerViewModel, InMemoryBroadcastStore, InMemoryAIConfigurationStore) {
        let store = InMemoryBroadcastStore()
        let directory = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let viewModel = BroadcastComposerViewModel(
            store: store, audit: audit, directory: directory, actorName: "Shahad Ashoor"
        )
        return (viewModel, store, audit)
    }

    @Test("A send that succeeds on both writes confirms and warns about nothing")
    func broadcastHappyPath() async throws {
        let (viewModel, store, audit) = composer()
        await viewModel.load()
        viewModel.title = "Exam moved"
        viewModel.message = "Now 2 November."

        #expect(await viewModel.send())

        #expect(viewModel.error == nil)
        #expect(viewModel.evidenceWarning == nil)
        #expect(viewModel.sentConfirmation == "Exam moved")
        #expect(try await store.broadcasts().count == 1)
        #expect(try await audit.auditLog().count == 1)
    }

    @Test("A failing primary write is an error, and nothing is recorded")
    func broadcastPrimaryFailure() async throws {
        let (viewModel, store, audit) = composer()
        await viewModel.load()
        viewModel.title = "Exam moved"
        viewModel.message = "Now 2 November."
        await store.forceFailure(.storageFailed)

        #expect(await viewModel.send() == false)

        #expect(viewModel.error != nil)
        #expect(viewModel.evidenceWarning == nil)
        #expect(try await audit.auditLog().isEmpty, "nothing was sent, so nothing is recorded")
    }

    @Test("An audit failure after a successful send warns, and the send is NOT reported as failed")
    func broadcastAuditFailureAfterSuccess() async throws {
        let audit = InMemoryAIConfigurationStore()
        let (viewModel, store, _) = composer(audit: audit)
        await viewModel.load()
        viewModel.title = "Exam moved"
        viewModel.message = "Now 2 November."
        await audit.forceFailure(.storageFailed)

        #expect(await viewModel.send(), "the announcement WAS saved — the send must report success")

        #expect(viewModel.error == nil, "reporting a failed send would invite a duplicate broadcast")
        #expect(viewModel.evidenceWarning != nil)
        #expect(viewModel.sentConfirmation == "Exam moved")
        #expect(try await store.broadcasts().count == 1)
    }

    @Test("The broadcast warning copy is the shared one, and says nothing needs repeating")
    func broadcastWarningCopyIsHonest() async {
        let (viewModel, _, _) = composer()
        await viewModel.load()

        #expect(viewModel.evidenceWarningTitle == AdminCopy.evidenceWarningTitle)
        #expect(viewModel.evidenceWarningTitle != "admin.evidenceWarning")
    }
}

@Suite("Audit entry targets (K08)")
@MainActor
struct AuditTargetTests {

    private func decode(_ json: String) throws -> AuditEntry {
        try JSONDecoder().decode(AuditEntry.self, from: try #require(json.data(using: .utf8)))
    }

    @Test("An entry written before the target field existed still decodes, with no target")
    func legacyEntryHasNoTarget() throws {
        let entry = try decode("""
        {
          "id": "legacy",
          "action": "roleChanged",
          "actorName": "Shahad Ashoor",
          "detail": "Omar Hassan: Student -> Tutor",
          "createdAt": 771292800
        }
        """)

        #expect(entry.target == nil, "a pre-target record simply has none — no migration rewrote it")
        #expect(entry.action == .roleChanged)
        #expect(entry.detail == "Omar Hassan: Student -> Tutor")
    }

    @Test("A whole legacy trail — an array with no target keys — still loads")
    func legacyTrailLoads() throws {
        let json = """
        [{"id":"a","action":"roleChanged","actorName":"Admin","detail":"d","createdAt":771292800}]
        """
        let trail = try JSONDecoder().decode([AuditEntry].self, from: try #require(json.data(using: .utf8)))
        #expect(trail.count == 1)
        #expect(trail.first?.target == nil)
    }

    @Test("A target round-trips, and a nil target writes no key at all")
    func targetRoundTrips() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        let targeted = AuditEntry(
            id: "t1", action: .roleChanged, actorName: "Admin", detail: "Changed",
            target: "u_2"
        )
        let back = try decoder.decode(AuditEntry.self, from: encoder.encode(targeted))
        #expect(back == targeted)
        #expect(back.target == "u_2")

        let plain = AuditEntry(id: "p", action: .roleChanged, actorName: "Admin", detail: "Changed")
        let json = try #require(String(data: encoder.encode(plain), encoding: .utf8))
        #expect(json.contains("\"target\"") == false, "a nil target writes no key — the legacy shape")
    }

    @Test("The CSV carries a Target column, empty for an entry that has none")
    func csvIncludesTarget() async {
        let viewModel = AuditLogViewModel(audit: InMemoryAIConfigurationStore(auditLog: [
            AuditEntry(id: "a", action: .roleChanged, actorName: "Admin",
                       detail: "Omar: Student -> Tutor", target: "u_2"),
            AuditEntry(id: "b", action: .aiConfigChanged, actorName: "Admin", detail: "Policy changed"),
        ]))
        await viewModel.load()

        let lines = viewModel.exportText.split(separator: "\n").map(String.init)
        #expect(lines.first == "Actor,Action,Target,Detail,Timestamp,Outcome,Correlation ID")
        #expect(lines.count == 3)

        #expect(viewModel.exportText.contains("\"u_2\""), "the stable identifier is exported")
        // The entry with no target still exports its row, with an empty target cell rather than a
        // fabricated one.
        let plainLine = lines.first { $0.contains("Policy changed") } ?? ""
        #expect(plainLine.contains("\"\",\"Policy changed\""), "an absent target is an empty cell")
    }

    @Test("Redaction metadata is untouched by the target field")
    func redactionStillWorks() async throws {
        let entry = AuditEntry(
            id: "r", action: .roleChanged, actorName: "Admin", detail: "Changed",
            redactedFields: ["detail"], target: "u_9"
        )
        let back = try JSONDecoder().decode(AuditEntry.self, from: JSONEncoder().encode(entry))

        #expect(back.redactedFields == ["detail"], "redaction is preserved alongside the target")
        #expect(back.target == "u_9")
    }

    @Test("A role change and a suspension record the account's stable id as their target")
    func writersRecordTheAccountId() async throws {
        let store = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let audit = InMemoryAIConfigurationStore()
        let viewModel = AdminUsersViewModel(
            store: store, audit: audit, actorId: "admin_self", actorName: "Admin", actorRole: .admin
        )
        await viewModel.load()
        let other = try #require(viewModel.users.first { $0.id == "u_2" })

        #expect(await viewModel.setRole(.tutor, for: other))
        #expect(await viewModel.toggleSuspension(other))

        let trail = try await audit.auditLog()
        #expect(trail.count == 2)
        #expect(
            trail.allSatisfy { $0.target == "u_2" },
            "both actions name the account by its id, not by its display name"
        )
    }

    @Test("The target label resolves from the F12 table, not the raw key")
    func targetCopyResolves() async {
        let viewModel = AuditLogViewModel(audit: InMemoryAIConfigurationStore())
        await viewModel.load()
        #expect(viewModel.targetLabel == "Target")
        #expect(viewModel.targetLabel != "admin.auditLog.target")
    }
}


// MARK: - Storage status (K01)

@Suite("Admin storage status (K01)")
@MainActor
struct PlatformStorageStatusTests {

    @Test("An unavailable status carries a reason, and no numbers at all")
    func unavailableHasNoNumbers() {
        let status = PlatformStorageStatus.unavailable(reason: "needs a backend aggregate")

        #expect(status.isMeasured == false)
        #expect(status.usedBytes == nil)
        #expect(status.quotaBytes == nil)
        #expect(status.fraction == nil, "no percentage can be derived from nothing")
    }

    @Test("A measured status exposes its figures and the fraction between them")
    func measuredDerivesTheFraction() {
        let status = PlatformStorageStatus.measured(usedBytes: 1_000, quotaBytes: 4_000)

        #expect(status.isMeasured)
        #expect(status.usedBytes == 1_000)
        #expect(status.quotaBytes == 4_000)
        #expect(status.fraction == 0.25)
    }

    @Test("A zero allowance yields no fraction rather than dividing by it")
    func zeroQuotaHasNoFraction() {
        #expect(PlatformStorageStatus.measured(usedBytes: 10, quotaBytes: 0).fraction == nil)
    }

    @Test("The shipped provider reports unavailability, and invents nothing")
    func shippedProviderIsHonest() async {
        let status = await UnavailableStorageAggregateProvider().storageStatus()

        guard case .unavailable(let reason) = status else {
            Issue.record("the shipped provider must not report a measurement")
            return
        }
        #expect(reason.isEmpty == false, "an unavailable status explains itself")
        #expect(status.usedBytes == nil)
    }

    @Test("A dashboard with the shipped provider shows the unavailable card, with the dependency named")
    func dashboardShowsUnavailableByDefault() async {
        let (viewModel, _) = dashboard()
        await viewModel.load()

        #expect(viewModel.isStorageMeasured == false)
        #expect(viewModel.storageValueTitle == AdminCopy.storageUnavailableValue)
        #expect(viewModel.storageValueTitle != "0 B", "an unmeasured card never reads as zero")
        #expect(viewModel.storageFraction == nil, "and draws no bar")
        #expect(viewModel.storageDetailTitle.isEmpty == false)
        #expect(viewModel.storageDetailTitle.contains("backend aggregate"))
    }

    @Test("A provider that really measured something is rendered as measured")
    func measuredProviderRenders() async {
        let provider = FixedStorageAggregateProvider(
            status: .measured(usedBytes: 2_000_000_000, quotaBytes: 10_000_000_000)
        )
        let (viewModel, _) = dashboard(storage: provider)
        await viewModel.load()

        #expect(viewModel.isStorageMeasured)
        #expect(viewModel.storageValueTitle.contains(" of "))
        #expect(viewModel.storageValueTitle != AdminCopy.storageUnavailableValue)
        #expect(viewModel.storageFraction == 0.2)
        #expect(viewModel.storageDetailTitle.isEmpty, "a measured card needs no caveat")
    }

    @Test("Every storage string resolves from the F12 table, not the raw key")
    func storageCopyResolves() {
        #expect(AdminCopy.storageLabel != "admin.storage.label")
        #expect(AdminCopy.storageUnavailableValue != "admin.storage.unavailableValue")
        #expect(AdminCopy.storageUnavailableReason != "admin.storage.unavailableReason")
        #expect(AdminCopy.storageMeasured("1 KB", "2 KB") == "1 KB of 2 KB")
    }

    // MARK: Helper

    private func dashboard(
        storage: (any StorageAggregateProvider)? = nil
    ) -> (AdminDashboardViewModel, InMemoryAdminDirectoryStore) {
        let directory = InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples)
        let viewModel = AdminDashboardViewModel(
            directory: directory,
            materials: InMemoryMaterialStore(),
            summaries: InMemorySummaryStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            groups: InMemoryGroupStore(),
            moderation: InMemoryModerationStore(),
            governor: AICostGovernor(),
            storageProvider: storage ?? UnavailableStorageAggregateProvider()
        )
        return (viewModel, directory)
    }
}


// MARK: - User detail support actions (K03)

@Suite("Admin user support actions (K03)")
@MainActor
struct AdminUserSupportActionTests {

    private func admin(
        _ id: String,
        name: String,
        email: String
    ) -> PlatformUser {
        PlatformUser(id: id, displayName: name, email: email, role: .student)
    }

    private func model(
        users: [PlatformUser],
        actorId: String = "admin_self",
        actorRole: AppRole = .admin
    ) -> (AdminUsersViewModel, InMemoryAdminDirectoryStore, InMemoryAIConfigurationStore, MockAuthService) {
        let store = InMemoryAdminDirectoryStore(seededWith: users)
        let audit = InMemoryAIConfigurationStore()
        let auth = MockAuthService(latency: .zero)
        let viewModel = AdminUsersViewModel(
            store: store,
            audit: audit,
            actorId: actorId,
            actorName: "Shahad Ashoor",
            actorRole: actorRole
        )
        return (viewModel, store, audit, auth)
    }

    @Test("An admin can send a reset link, and the action is audited")
    func adminSendsReset() async throws {
        let sara = admin("u_sara", name: "Sara Ali", email: "sara@studyforge.test")
        let (viewModel, _, audit, auth) = model(users: [sara])
        await viewModel.load()

        #expect(await viewModel.sendPasswordReset(for: sara, using: auth))

        #expect(viewModel.resetOutcome(for: sara) == AdminCopy.userSupportResetSent)
        #expect(viewModel.resetOutcomeFailed(for: sara) == false)

        let trail = try await audit.auditLog()
        #expect(trail.count == 1)
        #expect(trail.first?.action == .accountRecoveryActioned)
        #expect(trail.first?.actorName == "Shahad Ashoor")
        #expect(trail.first?.detail.contains("sara@studyforge.test") == true)
    }

    @Test("A failure from the provider is reported, and nothing is recorded as done")
    func providerFailureIsReported() async throws {
        let sara = admin("u_sara", name: "Sara Ali", email: "sara@studyforge.test")
        let (viewModel, _, audit, auth) = model(users: [sara])
        await viewModel.load()
        auth.forceFailure(.tooManyRequests)

        #expect(await viewModel.sendPasswordReset(for: sara, using: auth) == false)

        #expect(viewModel.resetOutcome(for: sara) == AdminCopy.userSupportResetFailed)
        #expect(viewModel.resetOutcomeFailed(for: sara))
        #expect(viewModel.error != nil)
        #expect(try await audit.auditLog().isEmpty, "a send that did not happen is not recorded as one")
    }

    @Test("An audit failure after a successful send is reported as a failure")
    func auditFailureIsReported() async {
        let sara = admin("u_sara", name: "Sara Ali", email: "sara@studyforge.test")
        let (viewModel, _, audit, auth) = model(users: [sara])
        await viewModel.load()
        await audit.forceFailure(.storageFailed)

        #expect(await viewModel.sendPasswordReset(for: sara, using: auth) == false)
        #expect(viewModel.error != nil)
    }

    @Test("The admin's own account is refused, and no email is sent")
    func selfAccountRefused() async throws {
        let me = admin("admin_self", name: "Shahad Ashoor", email: "shahad@studyforge.test")
        let (viewModel, _, audit, auth) = model(users: [me])
        await viewModel.load()

        #expect(await viewModel.sendPasswordReset(for: me, using: auth) == false)

        #expect(viewModel.validationMessage == AdminCopy.userSupportRefusedSelf)
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("A non-admin is refused before the provider is reached")
    func nonAdminRefused() async throws {
        let sara = admin("u_sara", name: "Sara Ali", email: "sara@studyforge.test")
        let (viewModel, _, audit, auth) = model(users: [sara], actorRole: .student)
        await viewModel.load()

        #expect(await viewModel.sendPasswordReset(for: sara, using: auth) == false)

        #expect(viewModel.validationMessage == AdminCopy.userSupportRefusedNotAuthorized)
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("An account that is no longer there is refused rather than acted on")
    func missingAccountRefused() async {
        let sara = admin("u_sara", name: "Sara Ali", email: "sara@studyforge.test")
        let gone = admin("u_gone", name: "Gone Away", email: "gone@studyforge.test")
        let (viewModel, _, _, auth) = model(users: [sara])
        await viewModel.load()

        #expect(await viewModel.sendPasswordReset(for: gone, using: auth) == false)
        #expect(viewModel.resetOutcome(for: gone) == nil)
    }

    @Test("An address that is not usable is refused rather than sent to")
    func implausibleAddressRefused() async throws {
        let broken = admin("u_broken", name: "No Address", email: "")
        let (viewModel, _, audit, auth) = model(users: [broken])
        await viewModel.load()

        #expect(await viewModel.sendPasswordReset(for: broken, using: auth) == false)
        #expect(try await audit.auditLog().isEmpty)
    }

    @Test("The support copy names the lost-inbox limit rather than implying a fix")
    func scopeNoticeIsHonest() {
        #expect(AdminCopy.userSupportScopeNotice != "admin.users.support.scope")
        #expect(
            AdminCopy.userSupportScopeNotice.contains("lost access to that inbox"),
            "the limitation is stated, not glossed"
        )
        #expect(AdminCopy.userSupportSendReset != "admin.users.support.sendReset")
    }
}


