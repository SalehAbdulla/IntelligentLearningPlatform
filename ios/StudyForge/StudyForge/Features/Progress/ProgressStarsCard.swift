//
//  ProgressStarsCard.swift
//  StudyForge
//
//  F13 — the stars card on the progress dashboard: the balance, what this month earned, how many
//  contributions are still waiting for ratings, and the way into the stars screen.
//
//  WHY IT READS THE CONTAINER ITSELF
//  ---------------------------------
//  `ProgressDashboardView` is edited by another branch, so this card is added to it with ONE line and
//  takes no parameters. It reads `AppContainer` from the environment (already injected once, in
//  `RootView`) and draws nothing when there is none — which is exactly the case in that view's
//  previews, where no container is in scope.
//
//  WHY THE NUMBERS COME FROM THE RULE, NOT FROM HERE
//  -------------------------------------------------
//  "Balance" is earned minus what used coupons consumed (`StarRedemption`), and "Earned this month" is
//  the star rule applied to the month (`StarRewards.stars(from:earnedInMonthOf:)`). Both are read, not
//  recomputed, so this card cannot disagree with the stars screen it links to.
//

import SwiftUI

struct ProgressStarsCard: View {

    /// The container `RootView` injects. Optional because a preview may not have one.
    @Environment(AppContainer.self) private var container: AppContainer?

    @State private var content: Content?

    /// What the card draws once it has read the account's stars.
    struct Content: Equatable {
        let uid: String
        let model: ProgressStarsCardModel
    }

    var body: some View {
        // `VStack(spacing: 0)` rather than a `Group`: a Group whose children are all absent is an
        // EMPTY view, and an empty view is never installed — so `.task` below would never run and the
        // card would never appear at all. A container keeps the view in the hierarchy while it is
        // still nothing, which is what lets the load happen.
        VStack(spacing: 0) {
            // Nothing to say without a container: a card that guessed a balance would be the invented
            // star data this feature must never show.
            if let content, let container {
                card(content, container: container)
            }
        }
        .task { await load() }
    }

    // MARK: Card

    private func card(_ content: Content, container: AppContainer) -> some View {
        let model = content.model

        return VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "star.fill")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.accentText)
                    .accessibilityHidden(true)

                Text(model.title)
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)

                // A balance built even partly from invented rows says so, once, on the heading.
                if model.isSample {
                    SFBadge(
                        title: model.sampleLabel,
                        systemImage: "flask",
                        tint: ColorTokens.warningText
                    )
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            HStack(alignment: .top, spacing: Spacing.s3) {
                stat(model.balanceValue, label: model.balanceLabel)
                stat(model.earnedThisMonthValue, label: model.earnedThisMonthLabel)
                stat(model.pendingValue, label: model.pendingLabel)
            }

            NavigationLink {
                RewardCouponsView(
                    uid: content.uid,
                    items: container.rewardItems,
                    store: container.rewardCoupons
                )
            } label: {
                HStack(spacing: Spacing.s2) {
                    // The STARS SCREEN's own title, reused so the row and the screen it opens cannot
                    // drift apart.
                    Text(model.linkTitle)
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
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    /// One figure and its label. The three read together as one statement per figure, so a VoiceOver
    /// user hears "Balance, 50" rather than two unrelated stops.
    private func stat(_ value: String, label: String) -> some View {
        VStack(spacing: Spacing.s1) {
            Text(value)
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.accentText)
                .monospacedDigit()

            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    // MARK: Loading

    /// Reads the account's items and coupons, then asks the model for the three figures.
    ///
    /// Both reads are failure-tolerant: a card that blanked the dashboard because a store could not be
    /// read would be worse than a card showing zeroes, and the stars screen it links to reports the
    /// failure properly.
    private func load() async {
        guard let container, let uid = container.session?.id else {
            content = nil
            return
        }

        let items = (try? await container.rewardItems.rewardItems(for: uid)) ?? []
        let coupons = (try? await container.rewardCoupons.coupons(for: uid)) ?? []

        content = Content(
            uid: uid,
            model: ProgressStarsCardModel(items: items, coupons: coupons, at: .now)
        )
    }
}

// MARK: - The model

/// The three figures the card shows, computed once so they can be asserted without a screen.
struct ProgressStarsCardModel: Equatable, Sendable {

    /// Stars the account has earned, before anything was spent.
    let earned: Int

    /// What used coupons have consumed, kept apart so `balance` is a subtraction and not a second
    /// rule that could drift from `StarRedemption`.
    let spent: Int

    /// Stars attributed to the current calendar month.
    let earnedThisMonth: Int

    /// Contributions published but still waiting for their quorum.
    let pending: Int

    /// Whether the data behind these figures is the labelled sample.
    let isSample: Bool

    init(earned: Int, spent: Int, earnedThisMonth: Int, pending: Int, isSample: Bool = false) {
        self.earned = earned
        self.spent = spent
        self.earnedThisMonth = earnedThisMonth
        self.pending = pending
        self.isSample = isSample
    }

    /// The figures for one account's items and coupons.
    init(items: [RewardItem], coupons: [RewardCoupon], at now: Date, calendar: Calendar = .current) {
        self.earned = StarRewards.stars(from: items, at: now, calendar: calendar)
        self.spent = StarRedemption.spentStars(coupons)
        self.earnedThisMonth = StarRewards.stars(
            from: items, earnedInMonthOf: now, calendar: calendar
        )
        self.pending = items.filter {
            StarRewards.state(of: $0, at: now, calendar: calendar) == .pending
        }.count
        // One sample in the list is enough: a balance built even partly from invented rows must not
        // read as a real one.
        self.isSample = items.contains { $0.isSample }
    }

    /// The spendable balance — never negative, whatever the ledger says.
    var balance: Int { max(0, earned - spent) }

    var title: String { L10n.progressStarsTitle.string }
    var sampleLabel: String { L10n.rewardSample.string }
    var linkTitle: String { L10n.rewardTitle.string }

    var balanceLabel: String { L10n.progressStarsBalance.string }
    var earnedThisMonthLabel: String { L10n.progressStarsEarnedThisMonth.string }
    var pendingLabel: String { L10n.progressStarsPending.string }

    var balanceValue: String { "\(balance)" }
    var earnedThisMonthValue: String { "\(earnedThisMonth)" }
    var pendingValue: String { "\(pending)" }
}

// MARK: - Previews

/// No container in scope, which is the case in `ProgressDashboardView`'s own preview: the card draws
/// nothing rather than inventing a balance.
#Preview("Progress stars — no container") {
    ProgressStarsCard()
}
