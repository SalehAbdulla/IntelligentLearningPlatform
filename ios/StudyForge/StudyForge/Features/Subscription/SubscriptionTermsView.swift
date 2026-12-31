//
//  SubscriptionTermsView.swift
//  StudyForge
//
//  F13 — "Before you subscribe": the plan and its price for the chosen period, what the plan gives,
//  and the six rules the student is agreeing to.
//
//  WHY ONE SCREEN AND NOT A SHEET OF LEGAL TEXT
//  --------------------------------------------
//  A wall of terms is not read. This screen is the five facts a student actually needs before they
//  pay — what they get, that nothing is charged for real, that one discount a month is the limit,
//  that cancelling at the period end keeps the plan while cancelling now does not, that the wallet
//  never pays out, and that a star coupon lasts thirty days. Every one of those is a rule the code
//  implements, so the screen cannot promise something the app would not do.
//
//  WHY THE BUTTON DIFFERS BY ENTRY POINT
//  -------------------------------------
//  Opened from the order summary it ticks the terms box and closes, because that is the step the
//  student was on. Opened from the subscription screen it only closes — there is no purchase in
//  flight, and a button claiming to agree to terms that buy nothing would be theatre.
//

import SwiftUI

struct SubscriptionTermsView: View {

    @Environment(\.dismiss) private var dismiss

    private let viewModel: SubscriptionTermsViewModel

    /// Called when the student agrees, from the checkout. `nil` from the subscription screen, where
    /// the button only closes.
    private let onAgree: (() -> Void)?

    init(
        plan: SubscriptionPlan,
        term: BillingTerm,
        origin: SubscriptionTermsViewModel.Origin,
        onAgree: (() -> Void)? = nil
    ) {
        self.viewModel = SubscriptionTermsViewModel(plan: plan, term: term, origin: origin)
        self.onAgree = onAgree
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                header
                benefits
                whatToKnow

                SFPrimaryButton(title: viewModel.actionTitle, action: act)
            }
            .padding(Layout.screenMargin)
            // The same bottom space as every other screen inside the shell: the tab bar floats over
            // content, so the button above must be able to scroll clear of it.
            .padding(.bottom, Layout.floatingBarClearance)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The button: agree and close from the checkout, close from the subscription screen.
    private func act() {
        onAgree?()
        dismiss()
    }

    // MARK: Header

    /// The plan and the price for the period being bought — one line, above everything it qualifies.
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.planLine)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: What you get

    private var benefits: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.getTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            ForEach(viewModel.benefits, id: \.self) { line in
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                    Image(systemName: "checkmark")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.successText)
                        .accessibilityHidden(true)

                    Text(line)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: What to know

    private var whatToKnow: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.knowTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            ForEach(Array(viewModel.whatToKnow.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                    // A dot, not a tick: these are conditions, not benefits.
                    Image(systemName: "circle.fill")
                        .imageScale(.small)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .accessibilityHidden(true)

                    Text(line)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }
}

// MARK: - Previews

/// From the checkout: the button agrees.
#Preview("Before you subscribe — checkout") {
    NavigationStack {
        SubscriptionTermsView(plan: .plus, term: .annual, origin: .checkout)
    }
}

/// From the subscription screen: the button only closes.
#Preview("Before you subscribe — my plan") {
    NavigationStack {
        SubscriptionTermsView(plan: .pro, term: .monthly, origin: .plan)
    }
}
