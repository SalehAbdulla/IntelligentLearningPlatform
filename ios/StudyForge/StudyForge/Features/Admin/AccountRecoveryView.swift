//
//  AccountRecoveryView.swift
//  StudyForge
//
//  F12 (K02) — the administrator's recovery console: open a request, record the identity checks you
//  performed, and take the ONE action this app supports.
//
//  The screen never asks for a password and has nowhere to put one. Where a remedy is not available —
//  changing the email address on an account — it says so and offers to record the request as
//  unrecoverable here, which is the honest outcome rather than a button that cannot work.
//

import SwiftUI

struct AccountRecoveryView: View {

    @State private var viewModel: AccountRecoveryViewModel

    init(
        store: any AccountRecoveryStore,
        audit: any AIConfigurationStore,
        auth: any AuthService,
        actorName: String,
        actorRole: AppRole
    ) {
        _viewModel = State(initialValue: AccountRecoveryViewModel(
            store: store,
            audit: audit,
            auth: auth,
            actorName: actorName,
            actorRole: actorRole
        ))
    }

    var body: some View {
        Group {
            if !viewModel.canRecover {
                message(title: viewModel.notAuthorizedTitle, body: "")
            } else if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else {
                content
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background { ColorTokens.surface.ignoresSafeArea() }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }

    private var content: some View {
        List {
            feedback

            newRequestSection

            if viewModel.cases.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: Spacing.s2) {
                        Text(viewModel.emptyTitle)
                            .font(.sfSubhead)
                            .foregroundStyle(ColorTokens.textPrimary)
                        Text(viewModel.emptyBody)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            } else {
                Section {
                    ForEach(viewModel.cases) { recoveryCase in
                        caseRow(recoveryCase)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    /// The result of the last attempt, shown where the admin is looking.
    @ViewBuilder
    private var feedback: some View {
        if let confirmation = viewModel.confirmation {
            feedbackRow(confirmation, systemImage: "checkmark.circle.fill", tint: ColorTokens.successText)
        }
        if let refusal = viewModel.refusal {
            feedbackRow(refusal, systemImage: "hand.raised.fill", tint: ColorTokens.warningText)
        }
    }

    private func feedbackRow(_ text: String, systemImage: String, tint: Color) -> some View {
        Label(text, systemImage: systemImage)
            .font(.sfCallout)
            .foregroundStyle(tint)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
    }

    // MARK: New request

    private var newRequestSection: some View {
        Section {
            TextField(viewModel.namePlaceholder, text: $viewModel.draftName)
                .textContentType(.name)

            TextField(viewModel.emailPlaceholder, text: $viewModel.draftEmail)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            Picker(viewModel.kindTitle(.forgotPassword), selection: $viewModel.draftKind) {
                ForEach(RecoveryRequestKind.allCases) { kind in
                    Text(viewModel.kindTitle(kind)).tag(kind)
                }
            }

            TextField(viewModel.notePlaceholder, text: $viewModel.draftNote, axis: .vertical)
                .lineLimit(2...4)

            if let formError = viewModel.formError {
                Text(formError)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.error)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // The rule the console makes visible rather than assuming.
            Text(viewModel.noPasswordNotice)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            Button(viewModel.openActionTitle) {
                Task { await viewModel.openCase() }
            }
            .font(.sfBodyEmph)
            .frame(minHeight: Layout.minTouchTarget)
        } header: {
            Text(viewModel.newHeading)
                .font(.sfSubhead)
                .textCase(nil)
        }
    }

    // MARK: One case

    /// A request, the checks recorded against it, and the actions available on it.
    ///
    /// The supported action is offered only when the app can actually perform the remedy, so the screen
    /// never presents a button that would be refused; where it cannot, it states the dependency instead.
    /// The model refuses the same action as well, so this is the affordance and not the guard.
    private func caseRow(_ recoveryCase: RecoveryCase) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                Text(viewModel.checklistNotice)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(RecoveryVerification.allCases) { verification in
                    Button {
                        Task { await viewModel.record(verification, for: recoveryCase) }
                    } label: {
                        Label(
                            viewModel.verificationTitle(verification),
                            systemImage: recoveryCase.verifications.contains(verification)
                                ? "checkmark.square.fill" : "square"
                        )
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }

                Divider()

                Text(viewModel.actionHeading)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)

                if recoveryCase.isActionableInApp {
                    Button(viewModel.sendResetTitle) {
                        Task { await viewModel.sendPasswordReset(for: recoveryCase) }
                    }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                } else {
                    Text(viewModel.blockedNotice)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.warningText)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button(viewModel.markBlockedTitle) {
                    Task { await viewModel.markUnrecoverable(recoveryCase) }
                }
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
            }
            .padding(.vertical, Spacing.s2)
        } label: {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(recoveryCase.subjectName)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(recoveryCase.subjectEmail)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)

                Text("\(viewModel.kindTitle(recoveryCase)) · \(viewModel.statusTitle(recoveryCase.status))")
                    .font(.sfCaption)
                    .foregroundStyle(recoveryCase.status.isOpen ? ColorTokens.primary : ColorTokens.textTertiary)

                Text("\(viewModel.openedLabel): \(viewModel.openedTitle(recoveryCase))")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func message(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(title)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            if !body.isEmpty {
                Text(body)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("K02 Account recovery") {
    NavigationStack {
        AccountRecoveryView(
            store: InMemoryAccountRecoveryStore(),
            audit: InMemoryAIConfigurationStore(),
            auth: MockAuthService(latency: .zero),
            actorName: "Shahad Ashoor",
            actorRole: .admin
        )
    }
}
