//
//  RewardCouponsView.swift
//  StudyForge
//
//  F13 — "My stars & coupons": the stars this account has earned, how far the next reward is, and the
//  simulated coupons those rewards issued.
//
//  WHY IT IS A SCREEN AND NOT A PANEL ON L10
//  ----------------------------------------
//  L10 is about money that has already moved. A coupon is the opposite: something not yet spent, with
//  an expiry date, that the student may never use. Mixing the two would put a "20% off Pro" badge
//  beside a receipt and invite the reading that the discount was already applied.
//
//  WHAT THIS SCREEN CANNOT DO
//  --------------------------
//  It does not issue a coupon the account has not earned, and it does not claim a coupon is real: the
//  closing note says they are simulated, because they discount this app's own simulated checkout and
//  nowhere else.
//

import SwiftUI

struct RewardCouponsView: View {

    @State private var viewModel: RewardCouponsViewModel

    init(uid: String, items: any RewardItemProviding, store: any RewardCouponStore) {
        _viewModel = State(initialValue: RewardCouponsViewModel(uid: uid, items: items, store: store))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                if viewModel.isEmpty && !viewModel.isLoading {
                    emptyState
                } else {
                    starsPanel
                    couponsPanel
                }

                Text(viewModel.simulatedNote)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .task { await viewModel.load() }
    }

    // MARK: Stars

    /// The count, the band being climbed and what is left of it.
    ///
    /// The bar is `accent` — an Ember FILL, which the design system allows for a graphic and forbids
    /// as text — so the star bar is distinguishable from the money-shaped progress elsewhere without
    /// inventing a colour.
    private var starsPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "star.fill")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.accentText)
                    .accessibilityHidden(true)

                Text(viewModel.starsLabel)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .accessibilityElement(children: .combine)

            Text("\(viewModel.stars)")
                .font(.sfDisplayL)
                .foregroundStyle(ColorTokens.textPrimary)

            SFProgressBar(
                value: viewModel.progress.fraction,
                label: viewModel.progressText,
                tint: ColorTokens.accent
            )

            Text(viewModel.progressText)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let remaining = viewModel.progressRemaining {
                Text(remaining)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(viewModel.allUnlocked)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.successText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Coupons

    private var couponsPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.couponsTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            if viewModel.listedCoupons.isEmpty {
                Text(viewModel.noCoupons)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textTertiary)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(viewModel.listedCoupons.enumerated()), id: \.element.id) { index, coupon in
                        if index > 0 {
                            Divider()
                                .overlay(ColorTokens.outline)
                        }
                        couponRow(coupon)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    /// One coupon: the discount, the date it lapses, and — once it is over — why.
    ///
    /// The text block is ONE VoiceOver element and the badge is its own stop, the same shape
    /// `SavedCardsView` uses: combining the whole row would swallow the state a student needs to hear.
    private func couponRow(_ coupon: RewardCoupon) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: "ticket.fill")
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.couponLine(coupon))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(viewModel.expiryLine(coupon))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(viewModel.rowAccessibilityLabel(coupon))

            Spacer(minLength: Spacing.s2)

            if let status = viewModel.statusLabel(coupon) {
                SFBadge(
                    title: status,
                    systemImage: coupon.isUsed ? "checkmark.seal.fill" : "clock.badge.xmark",
                    tint: coupon.isUsed ? ColorTokens.secondaryText : ColorTokens.warningText
                )
            }
        }
        .frame(minHeight: Layout.minTouchTarget)
        .padding(.vertical, Spacing.s2)
    }

    // MARK: Empty state

    /// Zero stars: what the screen is for, and what earns a star.
    private var emptyState: some View {
        VStack(spacing: Spacing.s3) {
            Image(systemName: "star")
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)

            Text(viewModel.emptyTitle)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)

            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(Spacing.s6)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#if DEBUG
/// PREVIEW ONLY — a provider that hands back fixed items so the screen can be drawn with stars.
///
/// `AppContainer` wires `EmptyRewardItemProvider`, so no fabricated star data can reach a real build:
/// this type exists to render the populated states, which is why it is inside `#if DEBUG` and marked
/// private to this file.
private struct PreviewRewardItemProvider: RewardItemProviding {

    let items: [RewardItem]

    func rewardItems(for uid: String) async throws -> [RewardItem] {
        items
    }
}

/// One preview item whose every rating is `stars`, with the quorum set to the number of ratings so it
/// counts — so a sum of `stars × count` is exactly the account's total.
private func previewItem(_ key: String, stars: Int, raters: Int) -> RewardItem {
    RewardItem(
        key: key,
        ownerUID: "preview",
        requiredRaters: raters,
        ratings: (0..<raters).map { RewardItem.Rating(raterUID: "\(key)-rater-\($0)", stars: stars) }
    )
}
#endif

/// Zero stars, which is what the shipping build shows: the empty state, and no coupons.
#Preview("My stars & coupons — no stars") {
    NavigationStack {
        RewardCouponsView(
            uid: "preview",
            items: EmptyRewardItemProvider(),
            store: InMemoryRewardCouponStore()
        )
    }
}

/// 49 of 50: the bar is nearly full and nothing has been issued yet.
#Preview("My stars & coupons — 49 stars") {
    NavigationStack {
        RewardCouponsView(
            uid: "preview",
            items: PreviewRewardItemProvider(items: [
                previewItem("essay", stars: 5, raters: 9),
                previewItem("quiz", stars: 4, raters: 1),
            ]),
            store: InMemoryRewardCouponStore()
        )
    }
}

/// 100 stars: both tiers earned on load, so both coupons appear — one of them already spent.
#Preview("My stars & coupons — 100 stars, one used") {
    NavigationStack {
        RewardCouponsView(
            uid: "preview",
            items: PreviewRewardItemProvider(items: [
                previewItem("essay", stars: 5, raters: 10),
                previewItem("quiz", stars: 5, raters: 10),
            ]),
            store: InMemoryRewardCouponStore(seededWith: [
                "preview": [
                    RewardCoupon(
                        code: RewardCoupon.code(for: .plus),
                        plan: .plus,
                        percentOff: 20,
                        issuedAt: .now.addingTimeInterval(-40 * 24 * 60 * 60),
                        expiresAt: .now.addingTimeInterval(-10 * 24 * 60 * 60)
                    ),
                ],
            ])
        )
    }
}
