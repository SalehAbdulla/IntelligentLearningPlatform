//
//  AdminUsersView.swift
//  StudyForge
//
//  K02 + K03, `110_Admin_Users_List_{M4}` and `111_Admin_User_Detail_{M4}` (docs/03 §K, P0/P1). The
//  roster, and the two decisions an admin makes about one account.
//
//  WHY THE DETAIL IS A SHEET THAT RE-READS
//  --------------------------------------
//  A role change rewrites the account, and a sheet holding the copy it opened with would keep showing
//  the old role until it was closed. It re-reads by id instead, exactly as the folder and collection
//  details do, so the screen shows what was stored.
//

import SwiftUI

// Accessibility: the role filter is labelled, each user row reads as one element, and the decorative glyph
// is hidden.

struct AdminUsersView: View {

    @State private var viewModel: AdminUsersViewModel

    /// The account whose detail sheet is open, by id so the sheet always reads the live row.
    @State private var selectedUserId: String?

    /// The Account Recovery console's dependencies (F12, K02), so the detail sheet's Support Actions
    /// can open it.
    ///
    /// OPTIONAL and defaulted, deliberately: the console needs a case store, an audit trail and an auth
    /// service, and a caller that has none of them — a preview, a test — gets NO Support Actions
    /// section rather than a control that cannot work. The real path always supplies them
    /// (`AdminDashboardView`).
    private let recovery: (any AccountRecoveryStore)?
    private let auth: (any AuthService)?

    /// The audit trail and the signed-in role, handed to the console.
    ///
    /// `actorRole` defaults to `.student` — least privilege — so a caller that forgets to pass it gets
    /// a section that is not offered, rather than a console that would act as an administrator.
    private let audit: any AIConfigurationStore
    private let actorRole: AppRole

    init(
        store: any AdminDirectoryStore,
        audit: any AIConfigurationStore,
        actorId: String,
        actorName: String,
        recovery: (any AccountRecoveryStore)? = nil,
        auth: (any AuthService)? = nil,
        actorRole: AppRole = .student
    ) {
        self.recovery = recovery
        self.auth = auth
        self.audit = audit
        self.actorRole = actorRole
        _viewModel = State(initialValue: AdminUsersViewModel(
            store: store,
            audit: audit,
            actorId: actorId,
            actorName: actorName
        ))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else {
                list
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.query, prompt: Text(viewModel.searchPlaceholder))
        .toolbar {
            ToolbarItem(placement: .primaryAction) { sortMenu }
            ToolbarItem(placement: .primaryAction) { filterMenu }
        }
        .task { await viewModel.load() }
        .sheet(isPresented: isShowingDetail) {
            if let userId = selectedUserId {
                AdminUserDetailSheet(
                    viewModel: viewModel,
                    userId: userId,
                    recovery: recovery,
                    auth: auth,
                    audit: audit,
                    actorRole: actorRole
                ) { selectedUserId = nil }
            }
        }
    }

    private var isShowingDetail: Binding<Bool> {
        Binding(
            get: { selectedUserId != nil },
            set: { if !$0 { selectedUserId = nil } }
        )
    }

    /// One menu for both filters. Two separate filter icons beside a sort icon and a search field is
    /// three controls doing one job; role filtering is unchanged, and status filtering joins it.
    private var filterMenu: some View {
        Menu {
            Section(viewModel.roleLabel) {
                Button(viewModel.allRolesTitle) { viewModel.roleFilter = nil }
                ForEach(AppRole.allCases, id: \.self) { role in
                    Button(role.displayName) { viewModel.roleFilter = role }
                }
            }
            Section(viewModel.statusFilterLabel) {
                Button(viewModel.allStatusesTitle) { viewModel.statusFilter = nil }
                ForEach(AccountStatus.allCases) { status in
                    Button(viewModel.statusTitle(status)) { viewModel.statusFilter = status }
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel(
            "\(viewModel.roleLabel): \(viewModel.roleMenuTitle()), "
                + "\(viewModel.statusFilterLabel): \(viewModel.statusMenuTitle())"
        )
    }

    /// Sorting is a browse aid, not a filter: every option orders on a field the account record
    /// already carries, and the default is the order the store returns.
    private var sortMenu: some View {
        Menu {
            ForEach(UserSort.allCases) { option in
                Button(option.title) { viewModel.sort = option }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
        }
        .accessibilityLabel("\(viewModel.sortLabel): \(viewModel.sortMenuTitle())")
    }

    // MARK: List

    @ViewBuilder
    private var list: some View {
        if viewModel.isFilteredEmpty {
            filteredEmptyState
        } else if viewModel.users.isEmpty {
            emptyState
        } else {
            List {
                ForEach(viewModel.visibleUsers) { user in
                    Button { selectedUserId = user.id } label: { row(user) }
                        .buttonStyle(.plain)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
    }

    private func row(_ user: PlatformUser) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(user.displayName)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)

                Text(user.email)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .lineLimit(1)

                Text("\(viewModel.masteryTitle(user)) · \(viewModel.lastActiveTitle(user))")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }

            Spacer(minLength: Spacing.s2)

            VStack(alignment: .trailing, spacing: Spacing.s1) {
                pill(user.role.displayName, systemImage: roleSymbol(user.role), tinted: false)
                pill(
                    viewModel.statusTitle(user),
                    systemImage: user.status == .suspended ? "pause.circle.fill" : "checkmark.circle.fill",
                    tinted: user.isSuspended
                )
            }
        }
        .padding(.vertical, Spacing.s2)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func roleSymbol(_ role: AppRole) -> String {
        switch role {
        case .student: "person.fill"
        case .tutor:   "person.crop.rectangle.stack.fill"
        case .admin:   "person.badge.key.fill"
        }
    }

    private func pill(_ text: String, systemImage: String, tinted: Bool) -> some View {
        Label(text, systemImage: systemImage)
            .font(.sfCaption)
            .foregroundStyle(tinted ? ColorTokens.error : ColorTokens.onPrimaryContainer)
            .padding(.horizontal, Spacing.s2)
            .padding(.vertical, Spacing.s1)
            .background(
                tinted ? ColorTokens.error.opacity(0.15) : ColorTokens.primaryContainer,
                in: .capsule
            )
            .accessibilityLabel(text)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .combine)
    }

    /// "Nothing matches" is a different fact from "no accounts", and it is the one empty state that
    /// needs a way OUT of it rather than the same copy as a fresh platform.
    ///
    /// Deliberately NOT combined into one accessibility element: the clear button has to stay a
    /// reachable control, which `.combine` would swallow.
    private var filteredEmptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.filteredEmptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.filteredEmptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if viewModel.hasActiveFilters {
                Button(viewModel.clearFiltersTitle) { viewModel.clearFilters() }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
    }
}

// MARK: - K03 detail

/// One account's detail, with the two decisions an admin makes about it.
///
/// Takes the LIST's view model rather than its own: the two are one screen in two presentations, and a
/// second view model would mean a second loaded copy of the roster that could disagree with the list
/// behind it.
struct AdminUserDetailSheet: View {

    let viewModel: AdminUsersViewModel
    let userId: String

    /// Handed through to Support Actions. `nil` hides that section — see `AdminUsersView`.
    let recovery: (any AccountRecoveryStore)?
    let auth: (any AuthService)?
    let audit: any AIConfigurationStore
    let actorRole: AppRole

    let onClose: () -> Void

    @State private var pendingRole: AppRole?
    @State private var isConfirmingRole = false
    @State private var isConfirmingSuspend = false

    /// The confirmation gate for the reset email: nothing is sent until the admin has read what will
    /// happen and named the action.
    @State private var isConfirmingReset = false

    /// Re-read by id, so a saved change is reflected without reopening the sheet.
    private var user: PlatformUser? { viewModel.user(id: userId) }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let user {
                    VStack(alignment: .leading, spacing: Spacing.s6) {
                        header(user)
                        feedback

                        // An admin's own account gets no role or access controls: demoting or
                        // suspending yourself is how the last admin locks everyone out. The action
                        // layer refuses it as well, so this is the affordance, not the guard.
                        if !viewModel.isSelf(user) {
                            roleSection(user)
                            accessSection(user)
                        }

                        supportActionsSection(user)
                        activitySection(user)
                    }
                    .padding(Layout.screenMargin)
                    .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                } else {
                    // The account was removed, or the roster reloaded, while the sheet was open. A
                    // blank sheet with no explanation reads as a bug, so it says what happened —
                    // the same sentence K03's refusal uses.
                    Text(viewModel.accountGoneTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Layout.screenMargin)
                }
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.accountTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonClose.string) { onClose() }
                }
            }
            // The confirmation is required, not decorative: both actions change what this person can
            // reach, and neither is undoable by the person affected.
            .alert(viewModel.roleConfirmTitle, isPresented: $isConfirmingRole) {
                Button(L10n.commonCancel.string, role: .cancel) { pendingRole = nil }
                Button(viewModel.roleLabel) {
                    guard let pendingRole, let user else { return }
                    self.pendingRole = nil
                    Task { await viewModel.setRole(pendingRole, for: user) }
                }
            } message: {
                Text(viewModel.roleConfirmBody)
            }
            .alert(viewModel.suspendConfirmTitle, isPresented: $isConfirmingSuspend) {
                Button(L10n.commonCancel.string, role: .cancel) {}
                // The button names the action rather than saying "OK", so the confirmation cannot be
                // tapped without reading what it does.
                Button(user?.isSuspended == true ? viewModel.reactivateTitle : viewModel.suspendTitle) {
                    guard let user else { return }
                    Task { await viewModel.toggleSuspension(user) }
                }
            } message: {
                Text(viewModel.suspendConfirmBody)
            }
            .alert(viewModel.resetConfirmTitle, isPresented: $isConfirmingReset) {
                Button(L10n.commonCancel.string, role: .cancel) {}
                // The button NAMES the action rather than saying "OK", so the confirmation cannot be
                // tapped without reading what it does — the same rule the suspend dialog follows.
                Button(viewModel.sendResetTitle) {
                    guard let user, let auth else { return }
                    Task { await viewModel.sendPasswordReset(for: user, using: auth) }
                }
            } message: {
                Text(viewModel.resetConfirmBody)
            }
        }
    }

    private func header(_ user: PlatformUser) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(user.displayName)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(user.email)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
            Text(viewModel.lastActiveTitle(user))
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
            // The account's status, in words. The suspend control names the ACTION, not the state, so
            // without this the admin has to infer "is this person suspended?" from a button label.
            Label(
                viewModel.statusTitle(user),
                systemImage: user.isSuspended ? "pause.circle.fill" : "checkmark.circle.fill"
            )
            .font(.sfCaption)
            .foregroundStyle(user.isSuspended ? ColorTokens.error : ColorTokens.successText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// The result of the last action, shown IN the sheet rather than behind it.
    ///
    /// A failed write sets `viewModel.error`, which the LIST also renders — but the list sits behind
    /// this sheet, so without this the one failure the admin must see would be hidden by the very
    /// screen they are working in.
    @ViewBuilder
    private var feedback: some View {
        if let error = viewModel.error {
            SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
        }
        if let confirmation = viewModel.confirmation {
            feedbackRow(confirmation, systemImage: "checkmark.circle.fill", tint: ColorTokens.successText)
        }
        if let validationMessage = viewModel.validationMessage {
            feedbackRow(
                validationMessage,
                systemImage: "exclamationmark.triangle.fill",
                tint: ColorTokens.warningText
            )
        }
    }

    private func feedbackRow(_ message: String, systemImage: String, tint: Color) -> some View {
        Label(message, systemImage: systemImage)
            .font(.sfCallout)
            .foregroundStyle(tint)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
    }

    private func roleSection(_ user: PlatformUser) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.roleLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            ForEach(AppRole.allCases, id: \.self) { role in
                Button {
                    pendingRole = role
                    isConfirmingRole = true
                } label: {
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: role == user.role ? "checkmark.circle.fill" : "circle")
                            .font(.sfTitleM)
                            .foregroundStyle(ColorTokens.primary)
                            .accessibilityHidden(true)
                        Text(role.displayName)
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.textPrimary)
                        Spacer(minLength: 0)
                    }
                    .padding(Spacing.s3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                }
                .buttonStyle(.plain)
                .disabled(role == user.role)
            }
        }
    }

    private func accessSection(_ user: PlatformUser) -> some View {
        Button(role: user.isSuspended ? nil : .destructive) {
            isConfirmingSuspend = true
        } label: {
            Text(user.isSuspended ? viewModel.reactivateTitle : viewModel.suspendTitle)
                .font(.sfBodyEmph)
                .foregroundStyle(user.isSuspended ? ColorTokens.primary : ColorTokens.error)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        }
        .buttonStyle(.plain)
    }

    /// K03's Support Actions.
    ///
    /// Two things, and only two, because they are the only two this app can actually do:
    ///  · a way into the K02 Account Recovery console — REUSED, not reimplemented;
    ///  · a re-send of Firebase's own reset link to the address on the account.
    ///
    /// The section is offered only when the console's dependencies were supplied AND the caller is an
    /// administrator, so it never presents a control the server would refuse. Nothing here reads, sets
    /// or asks for a password, and the copy says plainly that a reset link does NOT reach a user who has
    /// lost access to their inbox — that case belongs to the console, and to the dependency it documents.
    @ViewBuilder
    private func supportActionsSection(_ user: PlatformUser) -> some View {
        if let recovery, let auth, actorRole == .admin, !viewModel.isSelf(user) {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                Text(viewModel.supportHeading)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)

                Text(viewModel.supportScopeNotice)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)

                // REUSE: the existing recovery console, opened for this user.
                NavigationLink {
                    AccountRecoveryView(
                        store: recovery,
                        audit: audit,
                        auth: auth,
                        actorName: viewModel.actorName,
                        actorRole: actorRole
                    )
                } label: {
                    Text(viewModel.openRecoveryTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                }
                .buttonStyle(.plain)

                Button {
                    isConfirmingReset = true
                } label: {
                    HStack(spacing: Spacing.s2) {
                        if viewModel.isSendingReset(for: user) {
                            ProgressView()
                            Text(viewModel.sendingResetTitle)
                        } else {
                            Text(viewModel.sendResetTitle)
                        }
                    }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isSendingReset(for: user))

                if let outcome = viewModel.resetOutcome(for: user) {
                    Label(outcome, systemImage: viewModel.resetOutcomeSymbol(for: user))
                        .font(.sfCaption)
                        .foregroundStyle(
                            viewModel.resetOutcomeFailed(for: user)
                                ? ColorTokens.error : ColorTokens.successText
                        )
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// K03's activity log: the admin actions recorded against this account, newest first.
    private func activitySection(_ user: PlatformUser) -> some View {
        let entries = viewModel.activityLog(for: user)
        return VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.activityHeading)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            if entries.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(viewModel.activityEmptyTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                    Text(viewModel.activityEmptyBody)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                ForEach(entries) { entry in
                    activityRow(entry)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func activityRow(_ entry: AuditEntry) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(viewModel.activityEntryTitle(entry))
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(entry.detail)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(viewModel.activityTimestampTitle(entry))
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s3)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("K02 Accounts") {
    NavigationStack {
        AdminUsersView(
            store: InMemoryAdminDirectoryStore(seededWith: PlatformUser.samples),
            audit: InMemoryAIConfigurationStore(),
            actorId: "u_4",
            actorName: "Shahad Ashoor",
            recovery: InMemoryAccountRecoveryStore(),
            auth: MockAuthService(latency: .zero),
            actorRole: .admin
        )
    }
}