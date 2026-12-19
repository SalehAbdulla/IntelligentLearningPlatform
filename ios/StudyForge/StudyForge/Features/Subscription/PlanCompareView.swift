//
//  PlanCompareView.swift
//  StudyForge
//
//  L02 — `119_Paywall_FeatureCompare_{M3}` (docs/03 §L, P1). The per-tier comparison table,
//  the "leaves out" cards under it, and the one action that returns to the plan screen.
//
//  WHY IT IS A TABLE FIRST AND NOT MORE PLAN CARDS
//  ------------------------------------------------
//  L01 answers "what does it cost?"; L02 answers "what do I get?". Those are different
//  questions and the answer to the second is a matrix — AI generations, materials, group
//  spaces and members vary independently per tier, and a card layout hides the comparison the
//  screen exists to make. The three "leaves out" cards sit UNDER the matrix for the other
//  question a student actually asks at this point — "what does the next tier add?" — and they
//  are the only place on this screen that repeats a figure, so their numbers come from the
//  catalogue through the view model rather than being typed into the view.
//
//  WHAT THIS SCREEN DOES NOT HAVE: A PRICE
//  ---------------------------------------
//  The prices stay on L01 and the footnote says so. Repeating them here would give the app two
//  places to be wrong about a number a user is asked to pay.
//

import SwiftUI

// Accessibility: this screen is a comparison table with three prose cards under it, so each ROW is
// combined into a single element a student swipes through, reading "AI generations a day, 15, 100,
// Unlimited*" per tier, and each card is combined into one element of its own.

struct PlanCompareView: View {

    let viewModel: PaywallViewModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                Grid(alignment: .leading, horizontalSpacing: Spacing.s4, verticalSpacing: Spacing.s3) {
                    GridRow {
                        Text(L10n.subscriptionCompareTitle.string)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                        ForEach(viewModel.plans, id: \.self) { plan in
                            Text(viewModel.planName(plan))
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.textPrimary)
                        }
                    }
                    .accessibilityElement(children: .combine)

                    Divider()

                    featureRow(L10n.subscriptionFeatureAI.string) { viewModel.compareAIText($0) }
                    featureRow(L10n.subscriptionFeatureMaterials.string) { limitText($0.includedMaterials) }
                    featureRow(L10n.subscriptionFeatureGroups.string) { limitText($0.includedGroupSpaces) }
                    featureRow(L10n.subscriptionFeatureMembers.string) {
                        "\(viewModel.proposedMemberCap($0))"
                    }
                }

                // L02 deliberately has NO price row: the prices live on L01, and repeating them
                // here invites the two screens to disagree. The footnote says where they are, and
                // owns the asterisk on Pro's AI cell.
                Text(L10n.subscriptionCompareNote.string)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: Spacing.s3) {
                    ForEach(viewModel.plans, id: \.self) { plan in
                        leavesOutCard(plan)
                    }
                }

                // What is actually checked today, and what is still a proposal. `SFBadge` is the
                // static pill — `SFChoiceChip` is a control and these are not choices — wrapped in
                // `SFChipFlow` so a large Dynamic Type setting wraps instead of clipping.
                SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                    SFBadge(
                        title: L10n.subscriptionChipAILimitOnly.string,
                        systemImage: "checkmark.circle",
                        tint: ColorTokens.secondaryText
                    )
                    SFBadge(
                        title: L10n.subscriptionChipMembersProposed.string,
                        systemImage: "flag",
                        tint: ColorTokens.warningText
                    )
                }

                // ONE action, and it always means Plus. It does exactly what the two "Choose …"
                // buttons it replaces did: select Plus on the plan screen and return to it, where
                // the primary button — now reading "Continue with Plus" — opens checkout. This
                // screen holds no `AppContainer`, so it has no way to push checkout itself, and
                // inventing a second path into payment from here would be a second checkout.
                SFPrimaryButton(
                    title: viewModel.continueWithTitle(PaymentCatalogue.recommendedPlan),
                    action: {
                        viewModel.selectedPlan = PaymentCatalogue.recommendedPlan
                        dismiss()
                    }
                )
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.compareTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Rows

    @ViewBuilder
    private func featureRow(
        _ title: String,
        _ value: @escaping (SubscriptionPlan) -> String
    ) -> some View {
        GridRow {
            Text(title)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            ForEach(viewModel.plans, id: \.self) { plan in
                Text(value(plan))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// `nil` means unlimited in the catalogue, which reads as "Unlimited" rather than "—".
    private func limitText(_ value: Int?) -> String {
        guard let value else { return L10n.subscriptionUnlimited.string }
        return "\(value)"
    }

    /// One tier's "leaves out" card: what the tier above it adds, in the student's terms.
    ///
    /// It is the counterweight to the table, not a second copy of it. A matrix says what each
    /// tier HAS; a student choosing between two neighbouring rows is really asking what the
    /// upgrade buys, and "Plus leaves out: unlimited AI generations …" answers that directly. The
    /// body comes from the view model, so its figures are the catalogue's rather than a second
    /// set typed into a view.
    private func leavesOutCard(_ plan: SubscriptionPlan) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(L10n.subscriptionLeavesOutTitle.string(viewModel.planName(plan)))
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)

            Text(viewModel.leavesOutBody(plan))
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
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
