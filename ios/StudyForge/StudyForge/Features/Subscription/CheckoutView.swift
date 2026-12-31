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
            },
            // Earned and spent, read from the same two sources, so the coupon card's three figures
            // come from ONE read rather than from arithmetic the screen does for itself.
            starLedger: { [uid = container.session?.id ?? ""] in
                let items = (try? await container.rewardItems.rewardItems(for: uid)) ?? []
                let coupons = (try? await container.rewardCoupons.coupons(for: uid)) ?? []
                return CheckoutViewModel.StarLedger(
                    earned: StarRewards.stars(from: items),
                    spent: StarRedemption.spentStars(coupons)
                )
            }
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                summary
                choice
                starsCard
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
            // Same bottom space as the terms and the receipt: the summary is long, and its Pay
            // button must scroll clear of the floating tab bar.
            .padding(.bottom, Layout.floatingBarClearance)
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

            // Credit that arrives WITHOUT being spent here: the unused value of the plan being
            // moved off. Said once, under the total, because it is money the student gains after
            // this screen rather than part of what it charges.
            if let creditNote = viewModel.upgradeCreditNote {
                Text(creditNote)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.successText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: One choice (L03)

    /// How the order is settled: full price, the wallet, or a code. Exactly one, and the default
    /// takes nothing.
    ///
    /// Three radio cards rather than a chip row because each choice changes what the rest of the
    /// screen does — the wallet line, the code field, the total — and a one-word chip has no room to
    /// say so. `SFRadioCard` already carries the accessible selection state (`.isSelected` trait plus
    /// a border weight, not colour alone), so this adds no new interaction vocabulary.
    private var choice: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.choiceHeading)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            ForEach(CheckoutViewModel.CheckoutChoice.allCases) { option in
                if viewModel.isChoiceLocked(option) {
                    // The other saving is in use, so this card is not a control at all: it is drawn
                    // with a lock and the sentence that says how to reach it. Nothing about it is
                    // tappable, which is stronger than a disabled button and cannot be mistaken for one.
                    lockedChoice(option)
                } else {
                    SFRadioCard(
                        title: viewModel.choiceTitle(option),
                        detail: viewModel.choiceDetail(option),
                        isSelected: viewModel.choice == option,
                        usesCheckmark: true
                    ) {
                        // "Pay full price" IS the removal, so it takes the same path as Remove; the
                        // other two go through `select`, which refuses anything locked or empty.
                        if option == .fullPrice {
                            viewModel.removeChoice()
                        } else {
                            viewModel.select(option)
                        }
                    }
                    // The wallet is the only choice with a precondition of its own: at zero credit
                    // there is nothing to spend, so it is drawn — with the reason in its own line —
                    // but cannot be taken. Dimming plus `.disabled` states that to sight and to
                    // VoiceOver, and the card keeps its place so the three options never reorder.
                    .disabled(!viewModel.isChoiceEnabled(option))
                    .opacity(viewModel.isChoiceEnabled(option) ? 1 : 0.55)

                    // The share is a sub-decision of ONE choice, so it sits immediately under that
                    // card rather than below all three: a student who has not picked the wallet must
                    // not see percentages of a price they are paying in full.
                    if option == .wallet, viewModel.showsWalletPercentChoices {
                        walletShare
                    }

                    // The way out of the saving in use, under the saving itself.
                    if viewModel.showsRemove(for: option) {
                        removeChoice
                            .padding(.leading, Spacing.s10)
                    }
                }
            }
        }
        // `.contain`, not `.combine`: the three cards must stay THREE buttons. This only groups them
        // under the heading so a screen reader announces "How to pay" before the first one.
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(viewModel.choiceHeading))
    }

    /// How much of the price comes out of the wallet: 30 %, 50 % or 70 %, and the money it produces.
    ///
    /// WHY CHIPS AND NOT THREE MORE RADIO CARDS. This is a share of ONE decision already made, not a
    /// fourth way to pay, so it is drawn as a sub-choice: smaller, indented under the wallet card, and
    /// made of the app's existing single-select chip. `SFChoiceChip` carries `.isSelected` for
    /// VoiceOver and changes its border weight as well as its fill, so the choice is never colour alone.
    ///
    /// The sentence under the row is the important half. A percentage is an offer, and the credit can
    /// cap it — so the row states what will actually leave the wallet and what will stay in it, in
    /// money, instead of leaving the student to work out where the rest went.
    private var walletShare: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                ForEach(CheckoutViewModel.walletPercentChoices, id: \.self) { percent in
                    SFChoiceChip(
                        title: viewModel.walletPercentTitle(percent),
                        isSelected: viewModel.walletPercent == percent,
                        showsCheckmark: true
                    ) {
                        viewModel.walletPercent = percent
                    }
                }
            }

            if let split = viewModel.walletSplitNote {
                Text(split)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        // Indented to the wallet card's own text column, so the chips read as belonging to it.
        .padding(.leading, Spacing.s10)
        // `.contain`: the chips stay three separate buttons. The group exists only so the share is
        // announced as a set rather than as three unrelated percentages.
        .accessibilityElement(children: .contain)
    }

    /// A choice the other saving has locked: a lock glyph, the title, and the sentence that says how to
    /// reach it. Not a button at all — nothing here can be tapped, so a locked choice cannot be taken by
    /// accident or by VoiceOver.
    ///
    /// WHY THIS IS NOT `SFRadioCard(isLocked:)`. The shared card's leading glyph IS its selection mark,
    /// and a radio dot on a card that cannot be selected is a lie in the one place the student is
    /// looking. Rather than add a lock state to a component three other screens use, the checkout draws
    /// its own inert row from the same tokens — the radius, padding and hairline border are the ones the
    /// card uses, so the three still read as one set.
    private func lockedChoice(_ option: CheckoutViewModel.CheckoutChoice) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: "lock.fill")
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.choiceTitle(option))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)

                Text(viewModel.choiceDetail(option))
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .frame(minHeight: Layout.minTouchTarget)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.l)
                .strokeBorder(ColorTokens.outline, lineWidth: 1)
        }
        // One element, one statement: "Use wallet …, Locked. Remove your current choice to use this."
        .accessibilityElement(children: .combine)
    }

    /// The way out of the saving in use: back to "Pay full price", which unlocks both and clears
    /// everything either of them set.
    ///
    /// Its label says what it removes. "Remove" beside a money summary could otherwise be read as
    /// removing a row from it.
    private var removeChoice: some View {
        Button(viewModel.removeChoiceTitle) {
            viewModel.removeChoice()
        }
        .font(.sfBodyEmph)
        .foregroundStyle(ColorTokens.primary)
        .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
        .accessibilityLabel(viewModel.removeChoiceAccessibilityLabel)
    }

    // MARK: Reward coupon (F13)

    /// The stars card, drawn ONLY for the coupon choice, ABOVE the code field.
    ///
    /// Every figure is computed by the view model from `StarRedemption`, `RewardTier` and
    /// `PaymentCatalogue`, so the money and the star costs here cannot drift from the rule that
    /// charges them. Applying a coupon spends nothing, which the card's last line says outright.
    @ViewBuilder
    private var starsCard: some View {
        if viewModel.showsStarsCard {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                    Image(systemName: "star.fill")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.accentText)
                        .accessibilityHidden(true)

                    Text(viewModel.starsCardTitle)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)

                    Spacer(minLength: Spacing.s2)

                    // The coupon's share of THIS term's list price, so the percentage answers the
                    // order on screen rather than a plan the student is not buying.
                    if let percent = viewModel.starsPercentOffText {
                        Text(percent)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                }
                .accessibilityElement(children: .combine)

                // Earned, spent, and what that leaves — three figures read as one statement.
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s3) {
                    starFigure(viewModel.starsEarnedValue, label: viewModel.starsEarnedLabel)
                    starFigure(viewModel.starsUsedBeforeValue, label: viewModel.starsUsedBeforeLabel)
                    starFigure(viewModel.starsYouHaveValue, label: viewModel.starsYouHaveLabel,
                               emphasised: true)
                }

                Divider()
                    .overlay(ColorTokens.outline)
                    .accessibilityHidden(true)

                // The coupon, when there is one to describe — offered or already applied.
                if let used = viewModel.couponStarsUsedText,
                   let left = viewModel.couponStarsLeftText,
                   let pay = viewModel.couponPayInsteadText {
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text(used)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(left)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .monospacedDigit()

                        Text(pay)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .monospacedDigit()
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)

                    if viewModel.canApplyRewardCoupon {
                        Button(viewModel.rewardCouponApplyTitle) { viewModel.applyRewardCoupon() }
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.primary)
                            .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                            .accessibilityAddTraits(.isButton)
                    }
                } else if let shortfall = viewModel.starsShortfallText {
                    // No coupon yet: what is missing, and what it buys when it arrives.
                    Text(shortfall)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    ForEach(viewModel.starsTierExamples, id: \.self) { example in
                        Text(example)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textTertiary)
                            .monospacedDigit()
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Text(viewModel.starsAfterPaymentNote)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l))
        }
    }

    /// One of the card's three figures: the number, then what it counts.
    private func starFigure(_ value: String, label: String, emphasised: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(value)
                .font(emphasised ? .sfTitleM : .sfCallout)
                .foregroundStyle(ColorTokens.textPrimary)
                .monospacedDigit()

            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: Promo (L03)

    /// The code field — drawn ONLY for the third choice.
    ///
    /// A field cannot exist on a summary that has decided to pay in full: it would invite a code the
    /// screen has no intention of honouring, and the discount row would then contradict the choice
    /// above it. Switching away from the third choice clears the code, so the two never disagree.
    @ViewBuilder
    private var promo: some View {
        if viewModel.showsPromoField {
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
