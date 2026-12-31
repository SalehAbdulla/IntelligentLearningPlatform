//
//  PaymentView.swift
//  StudyForge
//
//  L04 / L07 / L08 / L09 — `121_Payment_Method_Select`, `124_Payment_Processing`,
//  `125_Payment_Success_Receipt` and `126_Payment_Failed_Retry` (docs/03 §L).
//
//  WHY THE BACK BUTTON IS HIDDEN MID-TRANSACTION
//  ---------------------------------------------
//  L07's copy says "don't close the app" because a charge may be in flight. An enabled
//  back button invites exactly that gesture, so it is disabled while processing AND while a
//  receipt is on screen — the only ways out are the button the design provides.
//

import SwiftUI

struct PaymentView: View {

    let container: AppContainer

    /// Called when the flow is finished, so the whole checkout stack can be popped rather
    /// than leaving the order summary behind a completed purchase.
    let onFinish: () -> Void

    @State private var viewModel: PaymentViewModel

    /// Drives the push into "Card details" from the Card row.
    @State private var showingCards = false

    /// The reward coupon the order summary applied, if any.
    ///
    /// Carried rather than re-derived from `order.promoCode`, because a reward coupon and a typed
    /// promo code share that field: only the checkout knows which one it applied, and only a coupon
    /// is a thing this app may mark spent.
    init(
        container: AppContainer,
        order: Order,
        rewardCoupon: RewardCoupon? = nil,
        onFinish: @escaping () -> Void = {}
    ) {
        self.container = container
        self.onFinish = onFinish
        _viewModel = State(initialValue: PaymentViewModel(
            order: order,
            gateway: container.payments,
            savedCards: container.savedCards,
            rewardCoupons: container.rewardCoupons,
            rewardCoupon: rewardCoupon
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error)
                }

                switch viewModel.phase {
                case .choosing:
                    choosing
                case .processing:
                    processing
                case .succeeded(_, let subscription):
                    success(subscription: subscription)
                case .failed(let reason):
                    failure(reason: reason)
                }
            }
            .padding(Layout.screenMargin)
            // Same bottom space as the terms and the order summary, so the receipt's last row is
            // never trapped under the floating tab bar.
            .padding(.bottom, Layout.floatingBarClearance)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.loadSavedCards() }
        .navigationDestination(isPresented: $showingCards) {
            // The saved-cards screen is a STEP here, not a detour: either the card it hands back
            // (Continue, or one just saved) closes it and enables Pay with that card. Paying is
            // still a separate tap on this screen.
            SavedCardsView(uid: viewModel.order.uid, store: container.savedCards) { card in
                showingCards = false
                viewModel.selectCard(card)
            }
        }
        // A student who changes the default and comes back with the back button gets the list
        // re-read, so the Card row and Pay cannot name a card the store has stopped defaulting.
        .onChange(of: showingCards) { _, isPresented in
            guard !isPresented else { return }
            Task { await viewModel.loadSavedCards() }
        }
        .navigationBarBackButtonHidden(viewModel.isProcessing || viewModel.receipt != nil)
    }

    // MARK: L04 — method select

    private var choosing: some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {
            // A wallet that covers the order needs no method at all: the design says so, and asking
            // for a card to charge BHD 0.000 would be theatre.
            if viewModel.requiresPaymentMethod {
                Text(viewModel.methodTitle)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)

                VStack(spacing: Spacing.s3) {
                    ForEach(viewModel.methods, id: \.self) { method in
                        methodRow(method)
                    }
                }

                // The redirect note belongs to BenefitPay and KNET, so it appears only once a method
                // that redirects has been chosen. Nothing selected means nothing to explain yet.
                if viewModel.method?.isRedirect == true {
                    Text(viewModel.redirectNote)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // Which card the sandbox refuses, said before it is used rather than after.
                Text(viewModel.sandboxDeclineHint)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(viewModel.walletCoversNote)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            SFPrimaryButton(
                title: viewModel.payTitle,
                isEnabled: viewModel.canPay,
                action: pay
            )

            // Why Pay is disabled, said once. The method hint comes first — nothing can be paid before
            // a method is chosen — and the card hint only applies once Card is the choice. Both are
            // `nil` when there is nothing to fix, so neither flashes while the screen is loading; the
            // card hint additionally waits for the card read, so it never appears prematurely.
            if let hint = viewModel.chooseMethodHint ?? viewModel.cardRequiredHint {
                Text(hint)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(viewModel.secureNote)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func methodRow(_ method: PaymentMethod) -> some View {
        let isSelected = viewModel.method == method

        return Button {
            viewModel.method = method
            // The Card row is the way into "Card details": the row already names the saved card, so
            // tapping it goes to the screen that name comes from. The other methods have nothing to
            // manage, so they only select.
            if method == .card { showingCards = true }
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: method.symbolName)
                    .font(.sfTitleS)
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(viewModel.methodName(method))
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)

                    // "Visa •••• 4242 · default" or "Add a card" — the card this payment would use,
                    // on the row that selects it, so the student does not have to open Card details
                    // to find out which card is behind the button.
                    if method == .card {
                        Text(viewModel.cardRowSummary)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .multilineTextAlignment(.leading)
                    }
                }

                Spacer(minLength: 0)

                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)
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

    // MARK: L07 — processing

    private var processing: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            HStack(spacing: Spacing.s3) {
                ProgressView()
                Text(viewModel.processingTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
            }

            Text(viewModel.processingNote)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            Text(viewModel.neverDoubleTitle)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    // MARK: L08 — success receipt

    private func success(subscription: Subscription) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {
            Label {
                Text(viewModel.successTitle).font(.sfTitleM)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
            }
            // The `success` FILL hue is 2.5:1 on white, so it is not text-safe; the title uses the
            // darkened `successText` (5.5:1), which carries the checkmark at an accessible contrast too.
            .foregroundStyle(ColorTokens.successText)

            Text(viewModel.successBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let receipt = viewModel.receipt {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    Text(viewModel.receiptTitle)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)

                    ForEach(viewModel.receiptRows(receipt)) { row in
                        SFDetailRow(row: row)
                    }
                }
                .padding(Spacing.s4)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))

                EmailReceiptButton(
                    receipt: receipt,
                    name: container.session?.displayName ?? "",
                    email: container.session?.email ?? ""
                )
            }

            VStack(alignment: .leading, spacing: Spacing.s3) {
                Text(viewModel.unlockedTitle)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)

                ForEach(viewModel.unlockedRows(subscription.plan)) { row in
                    SFDetailRow(row: row)
                }
            }
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))

            SFPrimaryButton(title: viewModel.doneTitle, action: onFinish)
        }
    }

    // MARK: L09 — failure

    private func failure(reason: PaymentFailureReason) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {
            SFErrorBanner(error: reason.asAppError)

            if viewModel.canRetrySameMethod {
                SFPrimaryButton(
                    title: viewModel.retryTitle,
                    action: pay
                )
            }

            Button(viewModel.otherMethodTitle) { viewModel.chooseAnotherMethod() }
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
        }
    }

    // MARK: - Paying

    /// Charges, then re-reads the account's plan once the charge has gone through.
    ///
    /// The gateway writes the ENTITLEMENT; the session and the AI ceiling are derived from it. The
    /// claim behind `UserSession.plan` is only refreshed when the provider refreshes its token, so
    /// without this Home would keep saying Free — and the daily AI cap would stay at Free's — until
    /// that happened. Called by Pay and by the failure screen's Retry, because both can succeed.
    private func pay() {
        Task {
            await viewModel.pay()
            guard viewModel.receipt != nil else { return }
            // The plan, the AI ceiling and the wallet all move together after a purchase: the
            // entitlement is re-read from the gateway, which is the only thing that decides it.
            await container.refreshPlan()
        }
    }
}

// MARK: - Previews

#Preview("L04 Payment method") {
    NavigationStack {
        PaymentView(
            container: .previewing(),
            order: Order(
                uid: "uid_preview",
                plan: .plus,
                term: .annual,
                subtotalFils: 17_273,
                discountFils: 0,
                vatFils: 1_727,
                totalFils: 19_000,
                currency: MoneyCurrency.bhd,
                promoCode: nil
            )
        )
    }
}
