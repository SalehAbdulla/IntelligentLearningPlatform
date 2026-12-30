//
//  CheckoutView.swift
//  StudyForge
//
//  L03 — `120_Checkout_OrderSummary_BHD_{M3}` (docs/03 §L, P0). The order summary: plan and
//  term, the list price, the applied code's discount, the total with the VAT portion stated
//  under it, a promo-code field, the terms checkbox and the one primary action that opens
//  payment.
//
//  WHY THE PRICE ROW IS THE GROSS, AND THE VAT IS A SENTENCE
//  --------------------------------------------------------
//  The design's summary reads Price (list) 19.000 → Promo code (STUDY20) −3.800 → Total 15.200,
//  and that is exactly what `Order.build` computes from the same two numbers, so it adds up on
//  screen. The VAT is not a row between them because it is INCLUDED in the total, not added to
//  it; drawing it as a line item made the four numbers look like a sum that does not reconcile
//  (13.818 − 3.800 + 1.382 is not 15.200). It is now a sentence under the total, which is what
//  "Includes VAT" means.
//
//  WHY TERMS GATE THE BUTTON
//  -------------------------
//  A subscription is a commitment, and the design asks for an explicit agreement. Making
//  it a real gate rather than a decorative checkbox is a one-line change here and an
//  honest one to describe in the VIVA: the payment cannot start until it is ticked.
//

import SwiftUI

// Accessibility: the order-summary rows and the pay button are already covered by the shared
// components (`SFDetailRow` announces a label and a value; `SFPrimaryButton` announces its working
// state), so this screen only has to hide the decorative divider between the discount and the
// total, and give the bare "Remove" control the label that says WHAT it removes.

struct CheckoutView: View {

    let container: AppContainer

    /// Called when the payment flow finishes, so the checkout itself pops too.
    let onFinish: () -> Void

    @State private var viewModel: CheckoutViewModel
    @State private var showingPayment = false

    init(
        container: AppContainer,
        plan: SubscriptionPlan,
        term: BillingTerm,
        onFinish: @escaping () -> Void = {}
    ) {
        self.container = container
        self.onFinish = onFinish
        _viewModel = State(initialValue: CheckoutViewModel(
            uid: container.session?.id ?? "",
            plan: plan,
            term: term,
            rewardCoupons: container.rewardCoupons,
            store: container.subscriptions,
            wallet: container.wallet,
            // The stars this account may still spend: earned, minus whatever used coupons consumed.
            // Without it a coupon could be offered for stars that were already spent on another tier.
            starBalance: { [uid = container.session?.id ?? ""] in
                let items = (try? await container.rewardItems.rewardItems(for: uid)) ?? []
                let coupons = (try? await container.rewardCoupons.coupons(for: uid)) ?? []
                return StarRedemption.availableStars(
                    earned: StarRewards.stars(from: items),
                    coupons: coupons
                )
            }
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                summary
                rewardCoupon
                promo
                terms

                // Where the money goes and what it is, said before the button that starts it.
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    Text(viewModel.paymentChoiceNote)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(viewModel.simulatedChargeNote)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                SFPrimaryButton(
                    title: viewModel.proceedTitle,
                    isEnabled: viewModel.canProceed,
                    action: { showingPayment = true }
                )
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        // The account's own coupon, this month's discount usage, its wallet balance and the plan it
        // currently holds. Read once: none of them changes while the summary is open, and every
        // failure here simply means full price and no credit.
        .task { await viewModel.load() }
        .navigationDestination(isPresented: $showingPayment) {
            if let order = viewModel.order {
                PaymentView(
                    container: container,
                    order: order,
                    rewardCoupon: viewModel.appliedRewardCoupon,
                    onFinish: onFinish
                )
            }
        }
    }

    // MARK: Order summary

    private var summary: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            SFDetailRow(row: DetailRow(id: "plan", label: viewModel.planLabel, value: viewModel.planValue))
            SFDetailRow(row: DetailRow(id: "term", label: viewModel.termLabel, value: viewModel.termValue))

            // The GROSS list price, so the discount below it subtracts from a number that is on
            // screen: 19.000 − 3.800 = 15.200 is the arithmetic the student can check.
            SFDetailRow(row: DetailRow(
                id: "listPrice",
                label: viewModel.listPriceLabel,
                value: viewModel.listPriceValue
            ))

            if let discount = viewModel.appliedDiscountRow {
                SFDetailRow(row: discount)
            }

            // The wallet line sits between the discount and the total because that is the order the
            // money is applied in, and the design's summary reads Price → Discount → Wallet →
            // Total to pay.
            if let wallet = viewModel.walletRow {
                SFDetailRow(row: wallet)
            }

            Divider()
                .accessibilityHidden(true)

            SFDetailRow(row: DetailRow(id: "total", label: viewModel.totalToPayLabel, value: viewModel.totalValue))

            // The tax is INSIDE the total, so it is stated under it rather than summed above it.
            Text(viewModel.includesVatNote)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Reward coupon (F13)

    /// The account's own discount, offered ABOVE the code field.
    ///
    /// Above rather than beside, because the two are mutually exclusive: sitting them together would
    /// suggest they can be combined, and the only way to apply the coupon is to take the slot the
    /// typed code would otherwise hold. The panel disappears once a coupon is applied — the discount
    /// row in the summary is then the single statement of what was applied.
    @ViewBuilder
    private var rewardCoupon: some View {
        if let offer = viewModel.rewardCouponOffer {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(offer)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button(viewModel.rewardCouponApplyTitle) { viewModel.applyRewardCoupon() }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                    .accessibilityAddTraits(.isButton)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l))
        }
    }

    // MARK: Promo (L03)

    private var promo: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(alignment: .bottom, spacing: Spacing.s3) {
                SFTextField(
                    label: viewModel.promoLabel,
                    text: $viewModel.promoInput,
                    placeholder: viewModel.promoPlaceholder,
                    submitLabel: .done,
                    onSubmit: { viewModel.applyPromo() }
                )

                Button(viewModel.promoApplyTitle) { viewModel.applyPromo() }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)
            }

            // Which codes work, said plainly and without a claim the model cannot support: there
            // is no expiry and no single-use rule behind a `PromoCode`, so neither is mentioned.
            Text(viewModel.promoSandboxNote)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            // The month's one discount, already taken. Stated up front so the field is not a trap.
            if let blocked = viewModel.discountBlockedNote {
                Text(blocked)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // The applied/rejected feedback, with Remove beside it: the code it removes is the one
            // named in the sentence, and removing is the only thing to do at that point.
            if viewModel.promoMessage != nil || viewModel.canRemovePromo {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s3) {
                    if let message = viewModel.promoMessage {
                        Text(message)
                            .font(.sfFootnote)
                            .foregroundStyle(viewModel.promoIsError ? ColorTokens.error : ColorTokens.successText)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: Spacing.s2)

                    if viewModel.canRemovePromo {
                        Button(viewModel.promoRemoveTitle) { viewModel.clearPromo() }
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.primary)
                            .frame(minHeight: Layout.minTouchTarget)
                            // "Remove" alone does not say what it removes.
                            .accessibilityLabel(viewModel.promoRemoveAccessibilityLabel)
                    }
                }
            }
        }
    }

    // MARK: Terms

    /// The tick box, and — under it — the terms it refers to.
    ///
    /// The box alone was a consent with nothing behind it. The line below opens "Before you
    /// subscribe", whose button ticks this box and closes, so reading the terms and agreeing to them
    /// are one gesture rather than two screens apart.
    private var terms: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Toggle(viewModel.termsTitle, isOn: $viewModel.termsAccepted)
                .font(.sfCallout)
                .tint(ColorTokens.primary)

            NavigationLink {
                SubscriptionTermsView(
                    plan: viewModel.plan,
                    term: viewModel.term,
                    origin: .checkout,
                    onAgree: { viewModel.termsAccepted = true }
                )
            } label: {
                Text(L10n.subscriptionTermsLink.string)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
            }
        }
    }
}

// MARK: - Previews

#Preview("L03 Order summary") {
    NavigationStack {
        CheckoutView(container: .previewing(), plan: .plus, term: .annual)
    }
}
