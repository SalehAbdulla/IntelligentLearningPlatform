//
//  AdminUsersViewModel.swift
//  StudyForge
//
//  Presentation logic for K02 (`110_Admin_Users_List_{M4}`) and K03
//  (`111_Admin_User_Detail_{M4}`) — the platform's accounts, and the two decisions an admin makes
//  about one.
//
//  WHY A ROLE CHANGE IS AUDITED
//  ----------------------------
//  K08's premise is that admin actions are provably logged, and changing somebody's role is the single
//  most consequential thing this screen does — it hands over the tutor and admin surfaces. The audit
//  line is written in the same call that saves the account, so the two cannot come apart.
//

import Foundation

@MainActor
@Observable
final class AdminUsersViewModel {

    // MARK: Bound state

    var query = ""
    var roleFilter: AppRole?

    /// The account-status filter (K02). `nil` means every status.
    var statusFilter: AccountStatus?

    /// How the roster is ordered (K02). Defaults to the order the store already returns, so the
    /// screen behaves exactly as it did before the control existed unless the admin asks for more.
    var sort: UserSort = .recentActivity

    // MARK: Derived state

    private(set) var state: LoadState<[PlatformUser]> = .idle
    private(set) var error: AppError?

    // MARK: Action feedback
    //
    // Two values, because they mean different things. `confirmation` is set when a change WAS applied;
    // `validationMessage` is set when an action was understood and deliberately NOT applied — it would
    // change nothing, or it would act on the admin's own account. A failed write goes to neither: it
    // sets `error`, which is the one failure worth offering a retry for.

    /// Shown after a change is applied, naming what changed.
    private(set) var confirmation: String?

    /// Why an action was refused before it was attempted.
    private(set) var validationMessage: String?

    private let store: any AdminDirectoryStore
    private let audit: any AIConfigurationStore

    /// The signed-in admin's id, so the screen refuses to act on the admin's OWN account.
    ///
    /// This is a consequence, not a nicety: demoting or suspending yourself is how the last admin
    /// locks the platform out of its own admin area, and nothing in the app would put it back.
    let actorId: String

    /// The signed-in admin's name, so the trail is attributable.
    let actorName: String

    /// The signed-in admin's role, so a support action can refuse a caller who is not an administrator.
    ///
    /// The AUTHORITY is the server: `firestore.rules` permits a `users/{uid}` update for an admin only,
    /// read from a custom claim the client cannot set. This is the client's own refusal, so the UI never
    /// offers an action the server would reject.
    let actorRole: AppRole

    /// The trail, read alongside the roster so one account's own history can be shown (K03).
    private(set) var auditEntries: [AuditEntry] = []

    init(
        store: any AdminDirectoryStore,
        audit: any AIConfigurationStore,
        actorId: String,
        actorName: String,
        actorRole: AppRole = .admin
    ) {
        self.store = store
        self.audit = audit
        self.actorId = actorId
        self.actorName = actorName
        self.actorRole = actorRole
    }

    // MARK: Derived

    var users: [PlatformUser] { state.value ?? [] }
    var isLoading: Bool { state.isLoading }

    /// The accounts the current search, filters and sort leave visible.
    ///
    /// All three narrowings compose, and each matches on a field the account record actually carries —
    /// name and email for the search, role and status for the filters. Nothing is matched on private
    /// data, because the roster does not hold any.
    var visibleUsers: [PlatformUser] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = users.filter { user in
            let matchesRole = roleFilter == nil || user.role == roleFilter
            let matchesStatus = statusFilter == nil || user.status == statusFilter
            let matchesQuery = needle.isEmpty
                || user.displayName.lowercased().contains(needle)
                || user.email.lowercased().contains(needle)
            return matchesRole && matchesStatus && matchesQuery
        }
        return sorted(filtered)
    }

    /// The order the roster is shown in.
    ///
    /// Written with an explicit `return` in EVERY branch rather than leaning on Swift's switch
    /// EXPRESSION form. The `.role` branch needs two statements (it reads the role order once), so
    /// the body is not a switch expression at all — and a switch expression only works when every
    /// branch is a single expression. With one branch returning explicitly and the others relying on
    /// an implicit return, the other two returned nothing, which is the "missing return" the compiler
    /// reported (and the cascade of parse errors that came with it).
    ///
    /// The two closures over more than one statement also name their parameters instead of using
    /// `$0`/`$1`: a multi-statement closure gives the type checker nothing to infer the shorthand
    /// arguments from, and naming them removes the question.
    private func sorted(_ accounts: [PlatformUser]) -> [PlatformUser] {
        switch sort {
        case .recentActivity:
            // The store already returns most-recently-active first. Re-applying it keeps the order
            // predictable once a filter has shortened the list.
            return accounts.sorted { $0.lastLoginAt > $1.lastLoginAt }
        case .name:
            return accounts.sorted { first, second in
                first.displayName.localizedCaseInsensitiveCompare(second.displayName) == .orderedAscending
            }
        case .role:
            // Grouped by role in the enum's own order — student first, which is where almost every
            // account sits — and alphabetical inside a group so it reads as a list, not a jumble.
            let order = AppRole.allCases
            return accounts.sorted { first, second in
                let left = order.firstIndex(of: first.role) ?? 0
                let right = order.firstIndex(of: second.role) ?? 0
                if left != right { return left < right }
                return first.displayName.localizedCaseInsensitiveCompare(second.displayName) == .orderedAscending
            }
        }
    }

    /// True when there are accounts but the search or filters hid them all — a different state from
    /// an empty platform, and the one that needs different copy AND a way out of it.
    var isFilteredEmpty: Bool { !users.isEmpty && visibleUsers.isEmpty }

    /// Whether anything is narrowing the roster, so the empty state only offers to clear what is set.
    var hasActiveFilters: Bool {
        roleFilter != nil
            || statusFilter != nil
            || !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Resets the search and both filters. The sort is deliberately NOT reset: it is not a filter, so
    /// clearing the filters should not silently reorder the list the admin just arranged.
    func clearFilters() {
        query = ""
        roleFilter = nil
        statusFilter = nil
    }

    /// One account by id, re-read so the detail sheet reflects a change the moment it is saved.
    func user(id: String) -> PlatformUser? { users.first { $0.id == id } }

    /// Whether this account is the signed-in admin's own.
    ///
    /// Used by BOTH the action layer, which refuses to act on it, and the view, which does not offer
    /// the controls — so the protection does not depend on the screen behaving.
    func isSelf(_ user: PlatformUser) -> Bool {
        !actorId.isEmpty && user.id == actorId
    }

    /// The trail entries that concern one account, newest first — K03's activity log.
    ///
    /// Every writer records the SUBJECT at the front of `detail` as "<name>: ..." (K03's role-change
    /// and suspension lines both do), so an account's own history is the entries whose detail begins
    /// with its display name. It matches on the recorded subject NAME, not on an id, because
    /// `AuditEntry` carries no subject id and inventing one for entries already written would be a
    /// claim the stored data cannot support.
    func activityLog(for user: PlatformUser) -> [AuditEntry] {
        let prefix = "\(user.displayName): "
        return auditEntries.filter { $0.detail.hasPrefix(prefix) }
    }

    // MARK: Copy

    var title: String { L10n.adminUsersTitle.string }
    var searchPlaceholder: String { L10n.adminUsersSearchPlaceholder.string }
    var emptyTitle: String { L10n.adminUsersEmptyTitle.string }
    var emptyBody: String { L10n.adminUsersEmptyBody.string }
    var allRolesTitle: String { L10n.adminFilterAll.string }
    var accountTitle: String { L10n.adminAccountTitle.string }
    var roleLabel: String { L10n.adminRoleLabel.string }
    var suspendTitle: String { L10n.adminSuspend.string }
    var reactivateTitle: String { L10n.adminReactivate.string }
    var suspendConfirmTitle: String { L10n.adminSuspendConfirmTitle.string }
    var suspendConfirmBody: String { L10n.adminSuspendConfirmBody.string }
    var roleConfirmTitle: String { L10n.adminRoleConfirmTitle.string }
    var roleConfirmBody: String { L10n.adminRoleConfirmBody.string }
    var noMasteryTitle: String { L10n.adminNoMastery.string }

    // MARK: K02 list copy (search, filters, sort)

    var statusFilterLabel: String { AdminCopy.statusFilterLabel }
    var allStatusesTitle: String { AdminCopy.allStatusesTitle }
    var sortLabel: String { AdminCopy.sortLabel }
    var filteredEmptyTitle: String { AdminCopy.filteredEmptyTitle }
    var filteredEmptyBody: String { AdminCopy.filteredEmptyBody }
    var clearFiltersTitle: String { AdminCopy.clearFilters }

    /// The account-gone message, reused from K03: the sheet and the refusal say the same thing.
    var accountGoneTitle: String { AdminCopy.accountGone }

    func roleMenuTitle() -> String { roleFilter?.displayName ?? allRolesTitle }
    func statusMenuTitle() -> String { statusFilter?.title ?? allStatusesTitle }
    func sortMenuTitle() -> String { sort.title }
    func statusTitle(_ status: AccountStatus) -> String { status.title }

    // MARK: Activity copy (K03)
    //
    // Reused from the K08 audit log rather than given new keys: the section IS the account's slice of
    // that same trail, so naming it the same way is accurate rather than a shortcut.

    var activityHeading: String { L10n.adminAuditLogTitle.string }
    var activityEmptyTitle: String { L10n.adminAuditLogEmptyTitle.string }
    var activityEmptyBody: String { L10n.adminAuditLogEmptyBody.string }

    func activityEntryTitle(_ entry: AuditEntry) -> String {
        L10n.adminAuditLogEntry.string(entry.action.title, entry.actorName)
    }

    func activityTimestampTitle(_ entry: AuditEntry) -> String {
        entry.createdAt.formatted(date: .abbreviated, time: .shortened)
    }

    func masteryTitle(_ user: PlatformUser) -> String {
        user.role == .student ? L10n.adminMasteryValue.string(user.masteryPercent) : noMasteryTitle
    }

    func lastActiveTitle(_ user: PlatformUser) -> String {
        L10n.adminLastActive.string(user.lastLoginAt.formatted(date: .abbreviated, time: .omitted))
    }

    func statusTitle(_ user: PlatformUser) -> String { user.status.title }

    /// The accounts with a reset email in flight, so a double-tap cannot send twice.
    private(set) var sendingResetForIDs: Set<String> = []

    /// The result of the last reset attempt, keyed by account id.
    private(set) var resetOutcomes: [String: String] = [:]

    /// The accounts whose last reset attempt FAILED, so the view can colour it.
    private(set) var failedResetIDs: Set<String> = []

    /// Whether a reset email for this account is in flight.
    func isSendingReset(for user: PlatformUser) -> Bool { sendingResetForIDs.contains(user.id) }

    func resetOutcome(for user: PlatformUser) -> String? { resetOutcomes[user.id] }
    func resetOutcomeFailed(for user: PlatformUser) -> Bool { failedResetIDs.contains(user.id) }

    func resetOutcomeSymbol(for user: PlatformUser) -> String {
        failedResetIDs.contains(user.id) ? "xmark.circle" : "checkmark.circle.fill"
    }

    /// Sends Firebase's own password-reset link to the address ON THE ACCOUNT.
    ///
    /// WHAT THIS IS: the same flow `AccountRecoveryViewModel` uses, reached from the account it concerns
    /// — not a second recovery system. WHAT IT IS NOT: a fix for lost EMAIL access. The link goes to the
    /// inbox, so a user who cannot open that inbox gets nothing from it, and the support copy says so.
    ///
    /// Guards, in order, all before the provider is called:
    ///  · the caller must be an administrator — the server enforces the same on `users/{uid}`;
    ///  · the admin's OWN account is refused, matching the role and suspend guards;
    ///  · one send per account at a time, so a double-tap cannot send two emails;
    ///  · the account must still exist and carry a plausible address — a row re-read from the store, so
    ///    the action never runs against the copy the sheet opened with.
    ///
    /// The primary operation here IS the email, so there is nothing to reconcile afterwards: it is
    /// audited in the same call, and an audit failure is reported as a failure because nothing else
    /// happened that the admin could see.
    @discardableResult
    func sendPasswordReset(for user: PlatformUser, using auth: any AuthService) async -> Bool {
        clearActionFeedback()
        resetOutcomes[user.id] = nil
        failedResetIDs.remove(user.id)

        guard canManageAccounts else {
            validationMessage = supportRefusedNotAuthorized
            return false
        }
        guard let current = await currentAccount(for: user) else { return false }
        guard !isSelf(current) else {
            validationMessage = supportRefusedSelf
            return false
        }

        guard !sendingResetForIDs.contains(current.id) else { return false }
        sendingResetForIDs.insert(current.id)
        defer { sendingResetForIDs.remove(current.id) }

        guard AuthInput.isPlausibleEmail(current.email) else {
            validationMessage = supportRefusedNotAuthorized
            return false
        }

        do {
            try await auth.sendPasswordReset(to: current.email)
        } catch {
            let appError = AppError.from(error)
            resetOutcomes[current.id] = resetFailedTitle
            failedResetIDs.insert(current.id)
            self.error = appError
            return false
        }

        do {
            try await audit.record(AuditEntry(
                action: .accountRecoveryActioned,
                actorName: actorName,
                detail: "\(current.displayName) <\(current.email)>: \(resetSentTitle)",
                target: current.id
            ))
        } catch {
            let appError = AppError.from(error)
            await load()
            self.error = appError
            return false
        }

        resetOutcomes[current.id] = resetSentTitle
        await load()
        return true
    }

    // MARK: Support actions (K03)

    /// The Support Actions section heading.
    var supportHeading: String { AdminCopy.userSupportHeading }

    /// States what this app can and cannot do, so a button is never mistaken for more than it is.
    var supportScopeNotice: String { AdminCopy.userSupportScopeNotice }

    /// The way into the reused K02 recovery console.
    var openRecoveryTitle: String { AdminCopy.userSupportOpenRecovery }

    var sendResetTitle: String { AdminCopy.userSupportSendReset }
    var sendingResetTitle: String { AdminCopy.userSupportSendingReset }
    var resetConfirmTitle: String { AdminCopy.userSupportResetConfirmTitle }
    var resetConfirmBody: String { AdminCopy.userSupportResetConfirmBody }
    var resetSentTitle: String { AdminCopy.userSupportResetSent }
    var resetFailedTitle: String { AdminCopy.userSupportResetFailed }
    var supportRefusedSelf: String { AdminCopy.userSupportRefusedSelf }
    var supportRefusedNotAuthorized: String { AdminCopy.userSupportRefusedNotAuthorized }

    // MARK: Authorization

    /// Whether this session may read or change platform accounts.
    ///
    /// The AUTHORITY is the server: `firestore.rules` grants an admin the `users` read and update, read
    /// from a custom claim the client cannot set. This is the client's own refusal, so an unauthorised
    /// session never reaches the store at all — the view hiding its controls is the affordance, not the
    /// protection, which is why the guard is repeated on every protected path below rather than trusted
    /// at one entry point.
    var canManageAccounts: Bool { actorRole == .admin }

    /// The single refusal, so every path says the same thing rather than inventing its own wording.
    @discardableResult
    private func refuseUnlessAdmin() -> Bool {
        guard canManageAccounts else {
            validationMessage = AdminCopy.userSupportRefusedNotAuthorized
            return false
        }
        return true
    }

    // MARK: Actions

    /// Clears the action feedback, so a fresh attempt starts clean rather than showing the previous
    /// result while the admin lines up the next one.
    func clearActionFeedback() {
        confirmation = nil
        validationMessage = nil
    }

    func load() async {
        // REFUSED BEFORE THE READ. A session that is not an administrator must not reach the roster
        // store at all, so this is checked before `state` is even set to loading.
        guard canManageAccounts else {
            validationMessage = AdminCopy.userSupportRefusedNotAuthorized
            state = .failed(.notPermitted)
            error = .notPermitted
            return
        }

        state = .loading
        error = nil
        do {
            let accounts = try await store.users()
            state = accounts.isEmpty ? .empty : .loaded(accounts)
        } catch {
            let appError = AppError.from(error)
            state = .failed(appError)
            // Set BOTH. The screen renders `error`, and a roster read that FAILED must say so rather
            // than fall through to the "no accounts" empty state, which is a different fact entirely.
            self.error = appError
            return
        }

        // The trail is read separately: a failure here must not hide the roster, which is the
        // screen's primary content.
        auditEntries = (try? await audit.auditLog()) ?? []
    }

    /// Changes an account's role and records it.
    ///
    /// Every guard lives HERE, in the action layer, so no caller and no screen state can route around
    /// them — the view hiding the controls is the affordance, not the protection:
    ///  · the account is re-read from the store first, so a change is never applied to the row the
    ///    sheet happened to open with, nor to an account that has since gone;
    ///  · the admin's own account is refused;
    ///  · a role the account already holds is refused, so the trail can never record a change that did
    ///    not happen.
    ///
    /// - Returns: `true` only when the role was written AND the trail recorded it.
    @discardableResult
    func setRole(_ role: AppRole, for user: PlatformUser) async -> Bool {
        clearActionFeedback()
        guard refuseUnlessAdmin() else { return false }

        guard let current = await currentAccount(for: user) else { return false }
        guard !isSelf(current) else {
            validationMessage = AdminCopy.selfActionRefused
            return false
        }
        guard role != current.role else {
            validationMessage = AdminCopy.roleUnchanged
            return false
        }

        var updated = current
        updated.role = role

        guard await persist(
            updated,
            action: .roleChanged,
            detail: "\(current.displayName): \(current.role.displayName) → \(role.displayName)",
            target: current.id
        ) else { return false }

        confirmation = AdminCopy.roleChanged(current.displayName, role.displayName)
        return true
    }

    /// Suspends or reactivates an account, and records it. Refused for the admin's own account.
    ///
    /// The suspension TOGGLE always changes something, so it carries no no-op guard — only the
    /// exists-check and the self-check, which are the same two the role change uses.
    @discardableResult
    func toggleSuspension(_ user: PlatformUser) async -> Bool {
        clearActionFeedback()
        guard refuseUnlessAdmin() else { return false }

        guard let current = await currentAccount(for: user) else { return false }
        guard !isSelf(current) else {
            validationMessage = AdminCopy.selfActionRefused
            return false
        }

        var updated = current
        updated.status = current.isSuspended ? .active : .suspended

        guard await persist(
            updated,
            action: .accountSuspended,
            detail: "\(current.displayName): \(updated.status.title)",
            target: current.id
        ) else { return false }

        confirmation = current.isSuspended
            ? AdminCopy.accountReactivated(current.displayName)
            : AdminCopy.accountSuspended(current.displayName)
        return true
    }

    /// Re-reads the account from the STORE, not from the loaded roster, so an action cannot be applied
    /// to a stale row. Returns `nil` — after saying why — when the account has gone or the store could
    /// not be read.
    private func currentAccount(for user: PlatformUser) async -> PlatformUser? {
        do {
            guard let stored = try await store.user(id: user.id) else {
                validationMessage = AdminCopy.accountGone
                return nil
            }
            return stored
        } catch {
            self.error = AppError.from(error)
            return nil
        }
    }

    /// Writes the change, then records it.
    ///
    /// The two steps are reported APART on purpose. A failed save changes nothing, so the error is the
    /// whole story. A failed audit write leaves a change nobody can trace, which K08's premise forbids,
    /// so it is reported as a failure too — even though the account was written — and the roster is
    /// reloaded either way, so the screen shows what is actually stored rather than the stale row.
    ///
    /// The error is set AFTER `load()`, because `load()` clears `error` at the top; setting it first
    /// would have it wiped before the screen could show it.
    @discardableResult
    private func persist(
        _ user: PlatformUser,
        action: AuditAction,
        detail: String,
        target: String?
    ) async -> Bool {
        do {
            try await store.save(user)
        } catch {
            let appError = AppError.from(error)
            await load()
            self.error = appError
            return false
        }

        do {
            try await audit.record(
                AuditEntry(action: action, actorName: actorName, detail: detail, target: target)
            )
        } catch {
            let appError = AppError.from(error)
            await load()
            self.error = appError
            return false
        }

        await load()
        return true
    }
}

/// How the K02 roster is ordered.
///
/// Every case sorts on a field the account record actually carries — nothing here is invented — and
/// `recentActivity` is the order the store already returns, which is why it is the default: the
/// screen behaves exactly as it did before this control existed until the admin picks otherwise.
enum UserSort: String, Sendable, CaseIterable, Identifiable {

    case recentActivity
    case name
    case role

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recentActivity: AdminCopy.sortRecent
        case .name: AdminCopy.sortName
        case .role: AdminCopy.sortRole
        }
    }
}