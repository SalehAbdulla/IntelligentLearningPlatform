//
//  ManageSubscriptionView.swift
//  StudyForge
//
//  L10 + B13, `127_Subscription_Manage_Cancel_{M3}` and `23_Settings_Subscription_{M1}`
//  (docs/03 §L / §B). The current plan panel, the payment methods on file, billing history
//  and the cancel-at-period-end action behind a retention dialog.
//
//  WHY THE ROW AND THE SCREEN ARE THE SAME VIEW
//  --------------------------------------------
//  B13 says the settings row "leads to the subscription screen", they are not two designs,
//  they are one. Rendering the same content from the same view model means a change to the
//  cancellation rules cannot land in one place and not the other.
//

import SwiftUI

struct ManageSubscriptionView: View {

    let container: AppContainer

    @State private var viewModel: ManageSubscriptionViewModel
    @State private var showingCancelConfirm = false

    init(
        container: AppContainer,
        planUsage: any PlanUsageProviding = SamplePlanUsageProvider()
    ) {
        self.container = container
        _viewModel = State(initialValue: ManageSubscriptionViewModel(
            uid: container.session?.id ?? "",
            store: container.subscriptions,
            wallet: container.wallet,
            // The same providers the stars screen and the checkout read, so the balance and the
            // coupon named here are the ones those screens show — one source, three entry points.
            rewardItems: container.rewardItems,
            rewardCoupons: container.rewardCoupons,
            // The used-of-limit counters. Sample today, and labelled as such on the screen; a real
            // counter replaces this one argument and nothing else.
            planUsage: planUsage,
            // The governor's own counter, read through the object that enforces it — the same rule
            // the AI panel follows, so the credit and the ceiling cannot disagree.
            aiUsage: {
                let governor = container.ai.governor
                return (governor.usedThisMonth, governor.limit)
            }
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                planPanel
                entitlementPanel

                // A saved card belongs to one account (every store method is uid-scoped), so this
                // row exists only for a signed-in session: there is no "empty uid" card list to
                // show, and this screen must never read or write one.
                if let session = container.session {
                    VStack(alignment: .leading, spacing: Spacing.s3) {
                        NavigationLink {
                            SavedCardsView(uid: session.id, store: container.savedCards)
                        } label: {
                            // The saved-cards screen's own key, reused so the row and the screen
                            // cannot disagree about what the place is called.
                            rowLabel(L10n.savedCardsTitle.string)
                        }

                        // The stars this account has earned, and the simulated coupons they issued.
                        // Beside the cards rather than under the receipts for the same reason: both
                        // are things the account HOLDS, not payments it has made.
                        NavigationLink {
                            RewardCouponsView(
                                uid: session.id,
                                items: container.rewardItems,
                                store: container.rewardCoupons
                            )
                        } label: {
                            rowLabel(L10n.rewardTitle.string)
                        }
                    }
                }

                // What the student is agreeing to, readable from here and from the checkout. Placed
                // between the plan and the money because it explains both.
                NavigationLink {
                    SubscriptionTermsView(
                        plan: viewModel.termsPlan,
                        term: viewModel.termsTerm,
                        origin: .plan
                    )
                } label: {
                    rowLabel(L10n.subscriptionTermsLink.string)
                }

                // The credit an account holds is worth showing on a free plan too: cancelling now
                // leaves a balance behind, and hiding it would look like the money had gone.
                walletPanel

                if viewModel.isPremium {
                    methodsPanel

                    if viewModel.canUpgradeToPro {
                        upgradeToPro
                    }

                    historyPanel
                    cancelSection
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        // Three buttons, not a sheet of two: an ALERT shows all of them at once on iPad as well as
        // iPhone, which is the requirement — a confirmation dialog collapses into a popover there
        // and hides the third choice behind a chevron.
        .alert(viewModel.cancelConfirmTitle, isPresented: $showingCancelConfirm) {
            Button(viewModel.keepPlanTitle, role: .cancel) {}

            Button(viewModel.cancelAtPeriodEndTitle, role: .destructive) {
                Task {
                    await viewModel.cancel()
                    await container.refreshPlan()
                }
            }

            Button(viewModel.cancelNowTitle, role: .destructive) {
                Task {
                    await viewModel.cancelNow()
                    await container.refreshPlan()
                }
            }
        } message: {
            // The end date and the amount "Cancel now" returns, before the student commits.
            Text("\(viewModel.cancelConfirmBody)\n\(viewModel.cancelNowCreditNote)")
        }
    }

    // MARK: Rows

    /// One row that opens a place the account holds something.
    ///
    /// The caller passes the target screen's OWN title key, so the row and the screen it opens cannot
    /// drift apart, and the whole width is tappable at the 44 pt minimum rather than only the words.
    private func rowLabel(_ title: String) -> some View {
        HStack(spacing: Spacing.s3) {
            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .multilineTextAlignment(.leading)

            Spacer(minLength: Spacing.s2)

            Image(systemName: "chevron.right")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
    }

    // MARK: Plan panel (B13)

    private var planPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.currentPlanLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            Text(viewModel.planValue)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            // The allowance the plan gives and the month's usage, on the screen a student opens to
            // check what they bought.
            Text(viewModel.aiUsageLine)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .monospacedDigit()

            // The two counters beside it, from the same entitlement table — and badged "Sample"
            // while the used numbers come from `PlanUsageProviding`'s sample.
            usageCounters

            // The star balance, and either the coupon it has earned or what is left of the next one.
            // One line, because the two halves answer the same question: "what discount do I have?".
            Text(viewModel.starsAndDiscountLine)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let renewal = viewModel.renewalText {
                Text(renewal)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            if !viewModel.isPremium {
                Text(viewModel.freeBody)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                NavigationLink {
                    PaywallView(container: container)
                } label: {
                    Text(viewModel.upgradeTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: What the plan includes

    /// What the current plan unlocks, and what it locks.
    ///
    /// Every row comes from `PlanEntitlement`, so the list is the table the app enforces rather than
    /// a second copy written for this screen. A locked feature is shown in `textTertiary` with the
    /// word "Locked" — omitting it would hide the difference between "not included" and "not
    /// mentioned", which is exactly the difference a student is checking.
    private var entitlementPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.includesTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            ForEach(viewModel.entitlements) { entitlement in
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                    Image(systemName: entitlement.isUnlocked ? "checkmark" : "lock")
                        .font(.sfFootnote)
                        .foregroundStyle(
                            entitlement.isUnlocked
                                ? ColorTokens.successText
                                : ColorTokens.textTertiary
                        )
                        .accessibilityHidden(true)

                    Text(entitlement.feature.title)
                        .font(.sfCallout)
                        .foregroundStyle(
                            entitlement.isUnlocked
                                ? ColorTokens.textPrimary
                                : ColorTokens.textTertiary
                        )
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: Spacing.s2)

                    Text(entitlement.displayValue)
                        .font(.sfCallout)
                        .foregroundStyle(
                            entitlement.isUnlocked
                                ? ColorTokens.textPrimary
                                : ColorTokens.textTertiary
                        )
                        .monospacedDigit()
                }
                .frame(minHeight: Layout.minTouchTarget)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Usage counters (F13)

    /// "Private groups: 1 of 3" and "Competitions this month: 4 of 10", with one "Sample" badge for
    /// the pair while the used numbers are sample data.
    ///
    /// One badge rather than one per row: the two numbers come from the same provider, so repeating
    /// the word twice would read as two separate caveats. The competitions row is absent on Free,
    /// where the feature is locked rather than unused.
    @ViewBuilder
    private var usageCounters: some View {
        HStack(spacing: Spacing.s2) {
            Text(viewModel.privateGroupsLine)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .monospacedDigit()

            if let sample = viewModel.usageSampleLabel {
                SFBadge(title: sample, systemImage: "flask", tint: ColorTokens.warningText)
            }
        }
        .accessibilityElement(children: .combine)

        if let competitions = viewModel.competitionsLine {
            Text(competitions)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .monospacedDigit()
                .accessibilityLabel(
                    viewModel.usageSampleLabel.map { "\(competitions), \($0)" } ?? competitions
                )
        }
    }

    // MARK: Payment methods (L10)

    private var methodsPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.paymentMethodsTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            ForEach(viewModel.methods, id: \.self) { method in
                HStack(spacing: Spacing.s3) {
                    Image(systemName: method.symbolName)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .accessibilityHidden(true)

                    Text(viewModel.methodName(method))
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Spacer(minLength: Spacing.s2)

                    if viewModel.defaultMethod == method {
                        SFBadge(
                            title: viewModel.defaultBadge,
                            systemImage: "checkmark.seal.fill"
                        )
                    } else {
                        Button(viewModel.makeDefaultTitle) {
                            viewModel.makeDefault(method)
                        }
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.primary)
                    }
                }
                .frame(minHeight: Layout.minTouchTarget)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Billing history (L10)

    private var historyPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.historyTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            if viewModel.hasHistory {
                ForEach(viewModel.billingRows) { row in
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                            // The plan's NAME, not just the amount: "one month of Plus" and "one
                            // month of Pro" can cost different money, and the history is what a
                            // student checks when a charge surprises them.
                            Text("\(row.plan) · \(row.date)")
                                .font(.sfCallout)
                                .foregroundStyle(ColorTokens.textPrimary)

                            Spacer(minLength: Spacing.s2)

                            Text(row.isDeclined ? viewModel.declinedTitle : row.amount)
                                .font(.sfCallout)
                                .foregroundStyle(row.isDeclined ? ColorTokens.error : ColorTokens.textPrimary)
                        }

                        if let wallet = row.wallet {
                            Text("\(viewModel.walletUsedTitle) \(wallet)")
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textSecondary)
                        }
                    }
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            } else {
                Text(viewModel.noHistoryTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Wallet

    /// The balance and every movement behind it.
    ///
    /// The history is the evidence for the balance: a student who reads "BHD 1.450" can see the
    /// credit that produced it and the purchase it was spent on.
    private var walletPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.walletTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                Text(viewModel.walletBalanceTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)

                Spacer(minLength: Spacing.s2)

                Text(viewModel.walletBalanceValue)
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .monospacedDigit()
            }
            .accessibilityElement(children: .combine)

            if viewModel.hasWalletHistory {
                ForEach(viewModel.walletHistoryRows) { entry in
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            Text(entry.reason.title)
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .multilineTextAlignment(.leading)

                            Text(entry.createdAt.formatted(date: .abbreviated, time: .omitted))
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textTertiary)
                        }

                        Spacer(minLength: Spacing.s2)

                        Text(entry.amountValue)
                            .font(.sfFootnote)
                            .foregroundStyle(
                                entry.kind == .debit ? ColorTokens.textSecondary : ColorTokens.successText
                            )
                            .monospacedDigit()
                    }
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            } else {
                Text(viewModel.walletEmptyTitle)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Upgrade (Plus → Pro)

    /// The one upgrade that exists: Plus to Pro, applied at once, with the unused Plus value shown
    /// as credit on the order summary.
    private var upgradeToPro: some View {
        NavigationLink {
            PaywallView(container: container)
        } label: {
            Text(viewModel.upgradeToProTitle)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        }
    }

    // MARK: Cancel (L10)

    private var cancelSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            if viewModel.canCancel {
                Button(role: .destructive) {
                    showingCancelConfirm = true
                } label: {
                    HStack {
                        Text(viewModel.cancelTitle)
                        if viewModel.isCancelling {
                            Spacer(minLength: Spacing.s2)
                            ProgressView().controlSize(.small)
                        }
                    }
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                }
                .disabled(viewModel.isCancelling)
            }

            // Cancelled, but still inside the paid period: the way back, and a sentence that says
            // access has not been cut off.
            if viewModel.canResume {
                Text(viewModel.cancelledNote)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button(viewModel.resumeTitle) {
                    Task {
                        await viewModel.resume()
                        await container.refreshPlan()
                    }
                }
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                .disabled(viewModel.isCancelling)
            }
        }
    }
}

// MARK: - Previews

#Preview("B13 / L10 Subscription: free") {
    NavigationStack {
        ManageSubscriptionView(container: .previewing())
    }
}
