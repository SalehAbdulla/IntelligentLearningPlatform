//
//  PlanCompareView.swift
//  StudyForge
//
//  L02 — `119_Paywall_FeatureCompare_{M3}` (docs/03 §L, P1). The per-tier comparison screen.
//
//  WHY IT IS CARDS AND NO LONGER A TABLE
//  -------------------------------------
//  It was a matrix because "what do I get?" used to vary three ways per tier — AI
//  generations, materials and group spaces. R25 removed the two limits the product never
//  enforced, which left the matrix with ONE row: a table of one row reads as an unfinished
//  screen, not as a comparison. The same facts fit in one card per tier, where each price
//  sits beside the allowance it buys and the only button is on the card you can move to.
//

import SwiftUI

// Accessibility: each card is a container of its own labels plus an optional action, so VoiceOver
// walks name → badge → price → allowance → button. Combining the whole card — which was correct for
// the old table's rows of values — would fold the "Choose …" button into a single label it reads but
// cannot activate.

struct PlanCompareView: View {

    let viewModel: PaywallViewModel

    @Environment(\.dismiss) private var dismiss

    /// Space reserved below the scroll content for the shell's floating tab bar.
    ///
    /// 68 pt (`Spacing.s12 + Spacing.s5`), the same clearance budget `PaywallView` uses and for the
    /// same reason: `SignedInShellView` draws `SFTabBar` as a bottom safe-area inset and the bar
    /// floats OVER content, so the last card would otherwise sit under the glass. A CLEARANCE
    /// BUDGET, not a measurement — `DesignSystem` carries no tab-bar height constant and adding one
    /// there is outside this lane, so the value is documented at both uses and needs a device check.
    private static let tabBarClearance = Spacing.s12 + Spacing.s5

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s3) {
                // NO HEADING HERE. The navigation title already says "Compare plans", and the
                // second copy of it inside the content was the first thing on the screen — which is
                // what made it look unfinished and pushed the first card below the fold.
                ForEach(viewModel.plans, id: \.self) { plan in
                    planCard(plan)
                }
            }
            .padding(Layout.screenMargin)
            .padding(.bottom, Self.tabBarClearance)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.compareTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Cards

    private func planCard(_ plan: SubscriptionPlan) -> some View {
        let isCurrent = viewModel.isCurrent(plan)

        return VStack(alignment: .leading, spacing: Spacing.s3) {
            // NAME AND PRICE SHARE ONE LINE, AND THE PRICE MAY NOT WRAP. The badge used to sit
            // between them, so on the plan you currently hold ("Pro" + "Current plan" + "BHD 4.900
            // per month") the price was squeezed until "BHD 4.900" broke across two lines — a price
            // split in half reads as a layout bug, not as a price. The badge moves to its own line
            // and the price is pinned to one line so no future amount can break it again.
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                Text(viewModel.planName(plan))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)

                Spacer(minLength: Spacing.s2)

                HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                    Text(monthlyPrice(plan))
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(1)

                    Text(L10n.subscriptionPerMonth.string)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
            }

            // The same badge, copy and tint as L01's plan card, so "current" means one thing
            // across the two screens rather than two things a student has to reconcile.
            if isCurrent {
                SFBadge(
                    title: viewModel.currentTitle,
                    systemImage: "checkmark.circle.fill",
                    tint: ColorTokens.secondaryText
                )
            }

            // R25 (docs/09 §1): AI generations per day is the ONLY compared allowance. The
            // materials and group-space rows are gone because neither limit was enforced anywhere
            // in the app, so advertising them made the paywall sell a promise the product did not
            // keep. It is also the only number here that is metered (`AICostGovernor`).
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                Text(L10n.subscriptionFeatureAI.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)

                Spacer(minLength: Spacing.s2)

                Text(aiText(plan))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
            }

            if canChoose(plan) {
                SFPrimaryButton(
                    title: L10n.subscriptionChoose.string(viewModel.planName(plan)),
                    action: {
                        // The SAME effect the text link had: select the tier on the paywall and pop
                        // back to it, so checkout is one tap away and driven by one selection
                        // (`viewModel.selectedPlan`), not by a second flow this screen would own.
                        viewModel.selectedPlan = plan
                        dismiss()
                    }
                )
                .padding(.top, Spacing.s1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.l)
                .strokeBorder(
                    isCurrent ? ColorTokens.primary : ColorTokens.outline,
                    lineWidth: isCurrent ? 1.5 : 1
                )
        }
        // NO `.accessibilityElement(children: .combine)` HERE. The old row-combining was right for a
        // matrix of labels; this card CONTAINS a button, and combining would fold the action into a
        // single label VoiceOver could read but not activate. Each card now reads name → badge →
        // price → allowance → button.
    }

    // MARK: Values

    /// The MONTHLY price, read from `PaymentCatalogue` — never a literal, and never the paywall's
    /// currently-selected term: this screen compares tiers, not billing periods, so it would be a
    /// trap for it to show an annual figure just because the student toggled before coming here.
    ///
    /// Free is not sold (`priceInFils` returns `nil`), so — exactly like L01's free card — it shows
    /// `BHD 0.000` rather than a blank, because "no price" reads as a bug, not as "free".
    private func monthlyPrice(_ plan: SubscriptionPlan) -> String {
        guard let fils = PaymentCatalogue.priceInFils(plan, .monthly) else {
            return MoneyText.price(0)
        }
        return MoneyText.price(fils)
    }

    /// `dailyAIGenerationLimit` uses `Int.max` as its "unlimited" sentinel, so it is
    /// translated here rather than compared in the view.
    private func aiText(_ plan: SubscriptionPlan) -> String {
        plan.dailyAIGenerationLimit == .max
            ? L10n.subscriptionUnlimited.string
            : "\(plan.dailyAIGenerationLimit)"
    }

    /// Only a PAID plan the account does not already hold can be chosen — the same rule that enables
    /// L01's primary action (`PaywallView.canContinue`). Free is not an action: an account without a
    /// subscription is already on it, so "Choose Free" would be a button that cannot change anything.
    private func canChoose(_ plan: SubscriptionPlan) -> Bool {
        plan.isPaid && plan != viewModel.currentPlan
    }
}

// MARK: - Previews

#Preview("L02 Compare plans") {
    NavigationStack {
        PlanCompareView(
            viewModel: PaywallViewModel(
                uid: "uid_preview",
                store: InMemorySubscriptionStore(),
                gateway: SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
            )
        )
    }
}
