//
//  PaywallView.swift
//  StudyForge
//
//  L01, `118_Paywall_Plans_{M3}` (docs/03 §L, P0). Three plan cards in BHD, a monthly /
//  annual toggle with the saving shown per plan, and the one primary action: continue to
//  the order summary.
//
//  WHY THE TOGGLE RE-PRICES EVERY CARD
//  -----------------------------------
//  The annual price is not the monthly price times twelve with a footnote, it is a
//  different number, and the "save %" badge beside it is computed from the two. Showing
//  the wrong one next to a "save 17 %" badge is the fastest way to look untrustworthy, so
//  the price, the per-month equivalent and the badge all move together with the toggle.
//

import SwiftUI

struct PaywallView: View {

    let container: AppContainer
    let completionContext: PaywallViewModel.CompletionContext

    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: PaywallViewModel
    @State private var showingCheckout = false
    @State private var showingManagement = false
    @State private var isCompleting = false

    init(container: AppContainer, completionContext: PaywallViewModel.CompletionContext = .direct) {
        self.container = container
        self.completionContext = completionContext
        _viewModel = State(initialValue: PaywallViewModel(
            uid: container.session?.id ?? "",
            store: container.subscriptions,
            gateway: container.payments
        ))
    }

    /// Checkout is only meaningful for a PAID plan the account does not already hold.
    private var canContinue: Bool {
        viewModel.selectedPlan.isPaid && viewModel.selectedPlan != viewModel.currentPlan
    }

    /// Space reserved below the paywall's scroll content for the shell's floating tab bar.
    ///
    /// A CLEARANCE BUDGET, not a measurement: `SignedInShellView` draws `SFTabBar`, whose height is
    /// intrinsic (an icon+label row plus the bar's own `Spacing.s2` padding). `DesignSystem` carries no
    /// tab-bar height constant and adding one there is outside this lane, so the value lives here and is
    /// documented as needing visual confirmation on device.
    private static let tabBarClearance = Spacing.s12 + Spacing.s5

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                header
                termToggle
                planList

                SFPrimaryButton(
                    title: viewModel.continueTitle,
                    isLoading: viewModel.isLoading,
                    isEnabled: canContinue,
                    action: { showingCheckout = true }
                )

                footer
                restoreStatus
            }
            .padding(Layout.screenMargin)
            // CLEARANCE FOR THE STUDENT SHELL'S FLOATING TAB BAR. `SignedInShellView` draws `SFTabBar`
            // as a bottom safe-area inset and the bar floats OVER content, so this screen's last
            // controls — "Restore purchases" among them — could sit under the glass when the paywall is
            // pushed inside a tab. The padding gives the scroll content room to clear it.
            //
            // 68 pt is a CLEARANCE BUDGET (the bar's icon+label row plus its own `Spacing.s2` padding,
            // doubled), NOT a measured value: confirm it on device. When `DesignSystem` grows a shared
            // tab-bar height, replace this with that constant — it is not there today, and inventing one
            // would mean editing a lane I do not own.
            .padding(.bottom, Self.tabBarClearance)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .sheet(isPresented: $showingManagement) {
            NavigationStack {
                ManageSubscriptionView(container: container)
            }
        }
        .navigationDestination(isPresented: $showingCheckout) {
            CheckoutView(
                container: container,
                plan: viewModel.selectedPlan,
                term: viewModel.term,
                onFinish: {
                    completePurchase()
                }
            )
        }
    }

    private func completePurchase() {
        guard !isCompleting else { return }
        isCompleting = true
        Task {
            defer { isCompleting = false }
            if await completionContext.complete(refresh: {
                await container.refreshAIEntitlement()
                await viewModel.load()
                showingCheckout = false
            }) {
                if container.payments is SimulatedTapGateway {
                    dismiss()
                } else {
                    showingManagement = true
                }
            }
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.title)
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.textPrimary)

            Text(viewModel.subtitle)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Term toggle (L01)

    private var termToggle: some View {
        Picker(viewModel.subtitle, selection: $viewModel.term) {
            Text(viewModel.monthlyTitle).tag(BillingTerm.monthly)
            Text(viewModel.annualTitle).tag(BillingTerm.annual)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(viewModel.subtitle)
    }

    // MARK: Footer

    private var footer: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            NavigationLink {
                PlanCompareView(viewModel: viewModel)
            } label: {
                Text(viewModel.compareTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
            }

            Button {
                Task { await viewModel.restore() }
            } label: {
                Text(viewModel.restoreTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
            }
            .disabled(viewModel.isRestoring)

            if viewModel.isPremium {
                NavigationLink {
                    ManageSubscriptionView(container: container)
                } label: {
                    Text(L10n.subscriptionTitle.string)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                }
            }
        }
    }

    @ViewBuilder
    private var restoreStatus: some View {
        switch viewModel.restoreState {
        case .idle:
            EmptyView()
        case .loading:
            ProgressView(L10n.subscriptionRestoreLoading.string)
        case .success:
            Text(L10n.subscriptionRestoreSuccess.string)
            SFPrimaryButton(title: L10n.subscriptionTitle.string, action: {
                viewModel.dismissRestore()
                completePurchase()
            })
        case .none:
            Text(L10n.subscriptionRestoreNone.string)
            Button(L10n.commonDone.string, action: viewModel.dismissRestore)
        case .error(let error):
            SFErrorBanner(error: error, onRecover: { Task { await viewModel.restore() } })
            Button(L10n.commonDone.string, action: viewModel.dismissRestore)
        }
    }

    // MARK: Plans (L01)

    private var planList: some View {
        VStack(spacing: Spacing.s3) {
            ForEach(viewModel.plans, id: \.self) { plan in
                planCard(plan)
            }
        }
    }

    private func planCard(_ plan: SubscriptionPlan) -> some View {
        let isSelected = viewModel.selectedPlan == plan

        return Button {
            viewModel.selectedPlan = plan
        } label: {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                HStack(spacing: Spacing.s2) {
                    Text(viewModel.planName(plan))
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)

                    if viewModel.isCurrent(plan) {
                        SFBadge(
                            title: viewModel.currentTitle,
                            systemImage: "checkmark.circle.fill",
                            tint: ColorTokens.secondaryText
                        )
                    }

                    Spacer(minLength: Spacing.s2)

                    if viewModel.isRecommended(plan) {
                        SFBadge(
                            title: viewModel.recommendedTitle,
                            systemImage: "star.fill"
                        )
                    }
                }

                HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                    Text(viewModel.priceLabel(plan) ?? "")
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)

                    if let perMonth = viewModel.perMonthLabel(plan) {
                        Text("\(perMonth) \(viewModel.perMonthTitle)")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                }

                if let saving = viewModel.savingLabel(plan) {
                    Text(saving)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.successText)
                }

                // WHY THIS PLAN (approved 12 Dec 2026). One sentence per card, taken from the plan's
                // own allowance; no other limit is advertised here (R25).
                Text(viewModel.whyChoose(plan))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .frame(minHeight: Layout.minTouchTarget)
            .background(
                isSelected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.l)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.l)
                    .strokeBorder(
                        isSelected ? ColorTokens.primary : ColorTokens.outline,
                        lineWidth: isSelected ? 1.5 : 1
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - Previews

#Preview("L01 Paywall: free account") {
    NavigationStack {
        PaywallView(container: .previewing())
    }
}

