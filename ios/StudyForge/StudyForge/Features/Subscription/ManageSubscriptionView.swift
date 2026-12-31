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
        /// Overridable so a test or a preview can supply its own counters. The DEFAULT is the real
        /// one — the screen used to default to `SamplePlanUsageProvider` and print invented numbers
        /// under a "Sample" badge, which is what this replaces.
        planUsage: (any PlanUsageProviding)? = nil
    ) {
        self.container = container
        let uid = container.session?.id ?? ""
        _viewModel = State(initialValue: ManageSubscriptionViewModel(
            uid: uid,
            store: container.subscriptions,
            wallet: container.wallet,
            // The same providers the stars screen and the checkout read, so the balance and the
            // coupon named here are the ones those screens show — one source, three entry points.
            rewardItems: container.rewardItems,
            rewardCoupons: container.rewardCoupons,
            // The real counters: the private groups this student owns (the same `isHost` rule the
            // group list counts with) and the competitions they have started this month, from the
            // store the competition screen's own cap is enforced by.
            planUsage: planUsage ?? StoredPlanUsageProvider(
                groups: container.groups,
                meName: container.session?.displayName ?? ""
            ),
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
                sectionGrid

                // The one upgrade that exists, when the account can take it.
                if viewModel.canUpgradeToPro {
                    upgradeToPro
                }

                // Last, and alone: leaving is the one action here that is not a way IN to something,
                // so it sits at the bottom where no thumb lands by accident.
                cancelSection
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

    // MARK: The section grid

    /// The six places this account's plan has something to show, as one 2-column grid.
    ///
    /// WHY A GRID AND NOT A COLUMN OF PANELS
    /// ------------------------------------
    /// Every panel used to be stacked on this screen, so the answer to "how much credit do I have?"
    /// sat four scrolls under the plan card and the billing history sat under that. The grid makes
    /// each answer a destination, keeps the plan card as the only thing always on screen, and gives
    /// the eleven-row entitlement table room to be read on a screen of its own.
    ///
    /// Every destination REUSES the panel that used to be inline, bound to the same view model, so
    /// the move cannot change a single number or sentence.
    private var sectionGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: Spacing.s3),
                GridItem(.flexible(), spacing: Spacing.s3),
            ],
            spacing: Spacing.s3
        ) {
            ForEach(ManageSection.allCases) { section in
                NavigationLink {
                    destination(for: section)
                } label: {
                    sectionTile(section)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// One grid button: glyph over label — the shape the Home screen's quick actions already use, so
    /// this screen adds no new control to the app.
    ///
    /// The whole tile is the 44 pt target and ONE element, reading "Plan features" rather than a
    /// glyph stop followed by a label stop.
    private func sectionTile(_ section: ManageSection) -> some View {
        VStack(spacing: Spacing.s2) {
            SFTintedIconChip(symbolName: section.systemImage, tint: section.tint)

            Text(section.title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(Spacing.s3)
        .frame(minHeight: Layout.minTouchTarget)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    /// What each grid button opens.
    ///
    /// Three of the six already have a screen of their own (cards, stars, terms) and are pushed
    /// directly. The other three were inline panels here and are wrapped in `sectionScreen`, which
    /// supplies the scroll view, margin and title a destination needs — nothing about their content
    /// changes.
    @ViewBuilder
    private func destination(for section: ManageSection) -> some View {
        switch section {
        case .features:
            sectionScreen(section) { entitlementPanel }

        case .wallet:
            sectionScreen(section) { walletPanel }

        case .cards:
            // The methods that appear in this account's history, then the saved-card manager. Both
            // are "cards", so they share one destination rather than adding a seventh button the
            // design does not have.
            sectionScreen(section) {
                methodsPanel

                if let session = container.session {
                    NavigationLink {
                        SavedCardsView(uid: session.id, store: container.savedCards)
                    } label: {
                        // The saved-cards screen's own key, reused so the row and the screen it
                        // opens cannot disagree about what the place is called.
                        rowLabel(L10n.savedCardsTitle.string)
                    }
                }
            }

        case .history:
            sectionScreen(section) { historyPanel }

        case .stars:
            if let session = container.session {
                RewardCouponsView(
                    uid: session.id,
                    items: container.rewardItems,
                    store: container.rewardCoupons
                )
            } else {
                // A card belongs to one account: with no session there is nothing to show, and this
                // screen must never read or write an empty uid's list.
                sectionScreen(section) { EmptyView() }
            }

        case .terms:
            SubscriptionTermsView(
                plan: viewModel.termsPlan,
                term: viewModel.termsTerm,
                origin: .plan
            )
        }
    }

    /// A panel promoted to a screen: the same content, plus the scroll view, margin and title a
    /// destination needs. The caller passes the panel itself, so nothing inside it is copied.
    private func sectionScreen<Content: View>(
        _ section: ManageSection,
        @ViewBuilder content: () -> Content
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                content()
            }
            .padding(Layout.screenMargin)
            // The floating tab bar overlays content, so every section screen reserves the same
            // bottom space: without it the last control sits under the glass with no way to scroll
            // it clear.
            .padding(.bottom, Layout.floatingBarClearance)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(section.title)
        .navigationBarTitleDisplayMode(.inline)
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

    /// One panel: the private-group and competition counts, from the real counters.
    ///
    /// The "Sample" badge is gone — these are counted from the group store and the competition usage
    /// store, so there is nothing left to caveat. The competitions row is still absent on Free, where
    /// the feature is LOCKED rather than unused.
    @ViewBuilder
    private var usageCounters: some View {
        // One labelled bar per counter. A feature with no ceiling, or one the app cannot count, draws
        // its line and no bar — a full-width track at zero would claim "none used" from a source that
        // never looked.
        ForEach(viewModel.usageRows) { row in
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(row.title)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(row.line)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .monospacedDigit()

                if let fraction = row.fraction {
                    SFProgressBar(value: fraction, label: row.line)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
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
            // The balance leads, in its own tinted card: it is the number this panel exists to
            // show, and a label/amount pair in the same grey as the rows below did not read as one.
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.walletBalanceTitle)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)

                Text(viewModel.walletBalanceValue)
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l))
            .accessibilityElement(children: .combine)

            if viewModel.hasWalletHistory {
                ForEach(viewModel.walletHistoryRows) { entry in
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s3) {
                        // A direction glyph per row: money in and money out are not the same event,
                        // and colour alone must not be the only thing saying which is which.
                        Image(systemName: viewModel.walletIsCredit(entry)
                              ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                            .font(.sfBody)
                            .foregroundStyle(viewModel.walletIsCredit(entry)
                                             ? ColorTokens.successText : ColorTokens.textSecondary)
                            .accessibilityHidden(true)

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

                        Text(viewModel.walletAmountText(entry))
                            .font(.sfFootnote)
                            .foregroundStyle(viewModel.walletIsCredit(entry)
                                             ? ColorTokens.successText : ColorTokens.textSecondary)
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
            // Full width, filled: it is the screen's primary action, not a link at the end of a row.
            Text(viewModel.upgradeToProTitle)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.onPrimaryContainer)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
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
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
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

// MARK: - The six sections

/// The six destinations the subscription screen's grid offers, in reading order.
///
/// A `CaseIterable` enum rather than six hard-coded tiles: the grid, the tile's glyph and its label
/// then come from ONE list, so a section cannot appear in the grid with another section's icon, and
/// adding a seventh is one case rather than three edits.
///
/// The labels are the catalogue's BUTTON keys, not the panels' headings: "Wallet" leads to the
/// "Wallet" panel, while "Billing history" leads to the panel headed "Billing history". They are
/// separate keys on purpose — a button names a place, a heading states a subject.
private enum ManageSection: String, CaseIterable, Identifiable {
    case features
    case wallet
    case cards
    case history
    case stars
    case terms

    var id: String { rawValue }

    var title: String {
        switch self {
        case .features: L10n.subscriptionGridFeatures.string
        case .wallet:   L10n.subscriptionGridWallet.string
        case .cards:    L10n.subscriptionGridCards.string
        case .history:  L10n.subscriptionGridHistory.string
        case .stars:    L10n.subscriptionGridStars.string
        case .terms:    L10n.subscriptionGridTerms.string
        }
    }

    /// Decorative only: every tile is announced by its label, and the glyph is hidden from VoiceOver.
    var systemImage: String {
        switch self {
        case .features: "list.bullet.rectangle"
        case .wallet:   "banknote"
        case .cards:    "creditcard"
        case .history:  "clock.arrow.circlepath"
        case .stars:    "star.fill"
        case .terms:    "doc.text"
        }
    }

    /// The chip behind the glyph — the same `ColorTokens.Tool` fills the Progress section grid uses, so
    /// the two grids read as one family. Every one is a FILL that carries `onAccent`, never text.
    var tint: Color {
        switch self {
        case .features: ColorTokens.Tool.summaries
        case .wallet:   ColorTokens.Tool.materials
        case .cards:    ColorTokens.Tool.flashcards
        case .history:  ColorTokens.Tool.spacedRepetition
        case .stars:    ColorTokens.Tool.companion
        case .terms:    ColorTokens.Tool.quizzes
        }
    }
}

// MARK: - Previews

#Preview("B13 / L10 Subscription: free") {
    NavigationStack {
        ManageSubscriptionView(container: .previewing())
    }
}
