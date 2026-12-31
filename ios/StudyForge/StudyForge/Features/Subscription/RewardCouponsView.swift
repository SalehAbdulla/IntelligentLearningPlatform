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
//  an expiry date, that the student may never use. Mixing the two would put a "BHD 1.500 off Pro"
//  badge beside a receipt and invite the reading that the discount was already applied.
//
//  WHAT THIS SCREEN CANNOT DO
//  --------------------------
//  It does not issue a coupon the account has not earned, and it does not claim a coupon is real: the
//  "Rules" disclosure at the foot of the screen says they are simulated, because they discount this
//  app's own simulated checkout and nowhere else.
//

import SwiftUI

struct RewardCouponsView: View {

    @State private var viewModel: RewardCouponsViewModel

    /// True at the accessibility text sizes, where a card's mark goes ABOVE its copy.
    ///
    /// A step card and a ticket both lead with a mark and then say something. Side by side at AX5 the
    /// mark keeps its width and the sentence is squeezed into one word per line, so both swap layouts
    /// here — the same `AnyLayout` exchange the Flashcards and Quiz screens make.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The floating tab bar's measured height, published by `SignedInShellView`.
    ///
    /// The bar floats OVER the page rather than shortening it, and the shell applies its
    /// `contentMargins` to the five ROOT scroll views only. This screen is pushed inside Profile's
    /// stack, so it reserves the clearance itself — otherwise its last paragraph, or the rules it
    /// just expanded, ends up behind the glass.
    @Environment(\.floatingBarClearance) private var floatingBarClearance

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
                    starsCard
                    couponsSection
                    ratingsSection
                }

                // The steps and the rules come on BOTH branches: a student with no stars yet is the
                // one who most needs to know what earns them.
                howToEarnSection
                rulesSection
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .contentMargins(.bottom, bottomClearance, for: .scrollContent)
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .task { await viewModel.load() }
    }

    // MARK: Shared

    /// The wash a tinted card is drawn in: the same 14% `SFBadge` fills its pill with, so a tinted
    /// card and a badge of the same hue read as one family rather than two tints that nearly match.
    private static let wash: Double = 0.14

    private var isLargeText: Bool { dynamicTypeSize.isAccessibilitySize }

    /// The bar's measured clearance, or the design system's gutter when this screen is hosted outside
    /// the shell (a preview, a test) and there is no bar to clear.
    private var bottomClearance: CGFloat {
        floatingBarClearance > 0 ? floatingBarClearance : Spacing.s6
    }

    // MARK: Stars

    /// The balance, the band being climbed and what is left of it, on the gold wash.
    ///
    /// The wash is `accentGold` at the badge's 14%: gold is a FILL token — "decorative only" — so it
    /// tints the card and never carries text. The star keeps `accentText`, the AA amber the design
    /// system allows as text, and the bar keeps `accent`, an Ember fill the system allows for a
    /// graphic and forbids as text.
    private var starsCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "star.fill")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.accentText)
                    .accessibilityHidden(true)

                Text(viewModel.balanceLabel)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .accessibilityElement(children: .combine)

            Text("\(viewModel.stars)")
                .font(.sfDisplayL)
                .foregroundStyle(ColorTokens.textPrimary)
                // A bare numeral is read as "49"; the balance's own name gives it a subject, and the
                // figure stays the value so a rotor user can still hear just the number change.
                .accessibilityLabel(viewModel.balanceLabel)
                .accessibilityValue("\(viewModel.stars)")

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
        .background(ColorTokens.accentGold.opacity(Self.wash), in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Your rated quizzes

    /// Every quiz the star balance is built from, with the figures the rule uses.
    ///
    /// A row is shown for a REFUSED contribution too: a student whose quiz averaged 3.4 is owed the
    /// reason it earned nothing, and hiding the row would leave them wondering whether it counted.
    private var ratingsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.contributionsTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            if viewModel.hasContributions {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(viewModel.contributions.enumerated()), id: \.element.id) { index, row in
                        if index > 0 {
                            Divider()
                                .overlay(ColorTokens.outline)
                        }
                        contributionRow(row)
                    }
                }
            } else {
                Text(viewModel.noContributionsTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private func contributionRow(_ row: RewardCouponsViewModel.ContributionRow) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                Text(row.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.leading)

                // A DEBUG sample says so in the row itself: a fake contribution must never be read as
                // a real one, however plausible its numbers look.
                if row.isSample {
                    SFBadge(
                        title: viewModel.sampleLabel,
                        systemImage: "flask",
                        tint: ColorTokens.warningText
                    )
                }

                Spacer(minLength: Spacing.s2)

                Text(viewModel.stateLabel(row))
                    .font(.sfFootnote)
                    .foregroundStyle(stateTint(row.state))
            }

            Text("\(viewModel.ratingsLine(row)) · \(viewModel.averageLine(row))")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)

            Text(viewModel.starsLine(row))
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .monospacedDigit()
        }
        .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(viewModel.rowAccessibilityLabel(row))
    }

    /// Awarded earns the success tint, pending is neutral, refused is the error tint — the same
    /// meanings those colours carry everywhere else.
    private func stateTint(_ state: RewardCouponsViewModel.ContributionRow.State) -> Color {
        switch state {
        case .awarded: ColorTokens.successText
        case .pending: ColorTokens.textSecondary
        case .rejected: ColorTokens.error
        }
    }

    // MARK: My coupons

    /// One ticket card per coupon, newest first.
    ///
    /// The section has no panel of its own any more: each coupon IS the card, so wrapping them in one
    /// more surface would have drawn a box around a stack of boxes.
    private var couponsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.couponsTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            if viewModel.listedCoupons.isEmpty {
                Text(viewModel.noCoupons)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textTertiary)
            } else {
                VStack(spacing: Spacing.s3) {
                    ForEach(viewModel.listedCoupons) { coupon in
                        couponCard(coupon)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One coupon as a ticket: a dashed tear-line edge, the discount, the code it is typed as, the
    /// day it lapses, and the state it is in.
    ///
    /// The text block is ONE VoiceOver element carrying `rowAccessibilityLabel` and the badge is its
    /// own stop — the shape `SavedCardsView` uses. Combining the whole card would swallow the state,
    /// and the state is the thing a student scrolls back to check.
    private func couponCard(_ coupon: RewardCoupon) -> some View {
        let layout = isLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s2))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.s3))

        return layout {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                    Image(systemName: "ticket.fill")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.secondaryText)
                        .accessibilityHidden(true)

                    Text(viewModel.couponLine(coupon))
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // The code, before the expiry: it is what the student came here to copy.
                Text(viewModel.couponCodeLine(coupon))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .monospacedDigit()
                    .textSelection(.enabled)

                Text(viewModel.expiryLine(coupon))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(viewModel.rowAccessibilityLabel(coupon))
            // Fills the row in the side-by-side layout, which is what pushes the badge to the
            // trailing edge; in the stacked layout it just gives the text the card's full width.
            .frame(maxWidth: .infinity, alignment: .leading)

            badge(for: coupon)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .overlay { ticketEdge }
    }

    /// The tear-line edge that makes the card read as a ticket.
    ///
    /// `strokeBorder` rather than `stroke`: the dashes are drawn INSIDE the card's bounds, so two
    /// tickets stacked a gutter apart cannot bleed their lines into each other.
    private var ticketEdge: some View {
        RoundedRectangle(cornerRadius: Radius.l)
            .strokeBorder(
                ColorTokens.outline,
                style: StrokeStyle(lineWidth: 1, dash: [Spacing.s2, Spacing.s1])
            )
            .accessibilityHidden(true)
    }

    /// Ready reads as success, Used as history and Expired as a lapse — the meanings those colours
    /// carry everywhere else, and the symbol states the same thing without relying on hue alone.
    private func badge(for coupon: RewardCoupon) -> some View {
        SFBadge(
            title: viewModel.statusLabel(coupon),
            systemImage: statusSymbol(coupon),
            tint: statusTint(coupon)
        )
    }

    private func statusSymbol(_ coupon: RewardCoupon) -> String {
        switch viewModel.status(of: coupon) {
        case .ready: "checkmark.circle.fill"
        case .used: "checkmark.seal.fill"
        case .expired: "clock.badge.xmark"
        }
    }

    private func statusTint(_ coupon: RewardCoupon) -> Color {
        switch viewModel.status(of: coupon) {
        case .ready: ColorTokens.successText
        case .used: ColorTokens.secondaryText
        case .expired: ColorTokens.warningText
        }
    }

    // MARK: How to earn

    /// Three tinted steps, then one compact table — the rule a student can check their own quiz
    /// against.
    ///
    /// Every figure comes from the view model, which reads `StarRewards` and `RewardTier`: the card
    /// holds words and layout only, so it cannot promise a number the rule would not pay.
    private var howToEarnSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.howToEarnTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            ForEach(viewModel.earnSteps) { step in
                stepCard(step)
            }

            compactTable
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One step: a marked card washed in its own hue.
    ///
    /// The mark sits beside the copy on a phone and above it at the accessibility text sizes — see
    /// `isLargeText`. The card is read as one statement, because a step split into a title stop and a
    /// detail stop makes one instruction sound like two unrelated remarks.
    private func stepCard(_ step: RewardCouponsViewModel.EarnStep) -> some View {
        let layout = isLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s2))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.s3))

        return layout {
            SFTintedIconChip(symbolName: symbol(for: step), tint: tint(for: step))

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.stepTitle(step))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(viewModel.stepDetail(step))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s3)
        .background(tint(for: step).opacity(Self.wash), in: .rect(cornerRadius: Radius.m))
    }

    /// The mark each step leads with. Every fill comes from `ColorTokens.Tool`, the palette chosen to
    /// carry `onAccent` — a chip is a light fill under a dark glyph, and `primary` is far too dark for
    /// one. The glyph is decorative; the step's title says the same thing in words.
    private func symbol(for step: RewardCouponsViewModel.EarnStep) -> String {
        switch step {
        case .share: "person.2.fill"
        case .ratings: "star.bubble.fill"
        case .value: "star.fill"
        }
    }

    private func tint(for step: RewardCouponsViewModel.EarnStep) -> Color {
        switch step {
        case .share: ColorTokens.Tool.companion
        case .ratings: ColorTokens.Tool.quizzes
        case .value: ColorTokens.Tool.summaries
        }
    }

    /// Both halves of the rule in ONE card: what an average earns, and what a tier costs.
    ///
    /// Two captions rather than two cards, because the second half answers the first — "4.5 earns 23"
    /// is only useful beside "50 stars buys the Plus coupon".
    private var compactTable: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            tableHeading(viewModel.howRatingHeading)
            table(viewModel.howRatingRows)

            Divider()
                .overlay(ColorTokens.outline)
                .accessibilityHidden(true)

            tableHeading(viewModel.howCouponHeading)
            table(viewModel.howTierRows)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Rules

    /// The notes and the simulated-coupon warning, folded away.
    ///
    /// Collapsed by default: they are the small print of the tables above, and printing six paragraphs
    /// of it between the table and the bottom of the screen buried the screen's own content. This is a
    /// real `DisclosureGroup`, so VoiceOver announces it as collapsed and the chevron is the system's.
    private var rulesSection: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                ForEach(viewModel.howNotes, id: \.self) { note in
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                        // A dot, not a tick: these are rules, not benefits.
                        Image(systemName: "circle.fill")
                            .imageScale(.small)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textTertiary)
                            .accessibilityHidden(true)

                        Text(note)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }

                // The warning that used to sit under the whole screen, where it was the one paragraph
                // everybody scrolled past. It belongs with the rules that make it true.
                Text(viewModel.simulatedNote)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Spacing.s3)
        } label: {
            Text(viewModel.rulesTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    /// One of the card's two captions, in the style the sections above use for their own headings.
    private func tableHeading(_ title: String) -> some View {
        Text(title)
            .font(.sfFootnote)
            .foregroundStyle(ColorTokens.textTertiary)
            .accessibilityAddTraits(.isHeader)
    }

    /// A label/value table, drawn with the shared row component so a spoken row is one statement
    /// ("4.5, 23") rather than two fragments.
    private func table(_ rows: [DetailRow]) -> some View {
        VStack(spacing: 0) {
            ForEach(rows) { row in
                SFDetailRow(row: row)
                    .frame(minHeight: Layout.minTouchTarget)
            }
        }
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
        otherPaidMembers: raters,
        ratings: (0..<raters).map {
            RewardItem.Rating(raterUID: "\(key)-rater-\($0)", stars: stars, raterPlan: .plus)
        }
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

/// 100 stars: both tiers earned on load, so the two LIVE coupons appear Ready beside a lapsed one.
#Preview("My stars & coupons — ready and expired") {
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
                        code: "STARS-PLUS-7K3M9Q",
                        plan: .plus,
                        amountFils: RewardTier.plus.amountFils,
                        issuedAt: .now.addingTimeInterval(-40 * 24 * 60 * 60),
                        expiresAt: .now.addingTimeInterval(-10 * 24 * 60 * 60)
                    ),
                ],
            ])
        )
    }
}
