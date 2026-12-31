//
//  SFHomeCategoryRow.swift
//  StudyForge
//
//  A titled section of Home action cards that scrolls horizontally, shows part of the next card
//  so the swipe is discoverable, and snaps so a card always comes to rest at the leading edge.
//
//  WHY A FIXED CARD WIDTH
//  ----------------------
//  The row has to peek on the small iPhone SE (375 pt) AND on the large Pro Max (440 pt), and a
//  card that is a fraction of the screen (`containerRelativeFrame`) leaves a different sliver of
//  the next card on each — at one width it can leave almost none. A fixed card width with the
//  row's own inner inset keeps the NEXT card's edge visible at every phone width: 248 pt cards
//  with a 12 pt gap put ~99 pt of the neighbour on a 375 pt screen and ~164 pt on a 440 pt one.
//
//  WHY `.viewAligned`
//  ------------------
//  `.paging` snaps by the viewport, not by card, so a row of 248 pt cards on a 375 pt viewport
//  comes to rest mid-card. `.viewAligned` with a `scrollTargetLayout` snaps to the card edges,
//  which is what "snap to cards" means, and still shows the neighbour while dragging.
//
//  ACCESSIBILITY
//  -------------
//  The row is a normal `ScrollView(.horizontal)`: VoiceOver swipes through cards in order and the
//  section title is a header (`SFSectionHeader`). Cards are full buttons with a 44 pt+ target.
//

import SwiftUI

/// Shared metrics for the Home category rows and their cards. A non-generic namespace, so the
/// card can reference the width without naming the row's `Item` type.
enum SFHomeCardMetrics {
    /// The width of one action card in a category row. 248 leaves a clear peek of the next card
    /// on every iPhone width (see `SFHomeCategoryRow`), and still fits the longest title.
    static let cardWidth: CGFloat = 248
}

struct SFHomeCategoryRow<Item: Identifiable>: View {

    /// The width of one card in the row. 248 leaves a clear peek of the next card on every iPhone
    /// width (see the file comment), and still fits the longest title with its subtitle.
    static var cardWidth: CGFloat { SFHomeCardMetrics.cardWidth }

    /// The section's title, e.g. "Create".
    let title: String

    /// The cards, in order.
    let items: [Item]

    /// Builds one card.
    @ViewBuilder let card: (Item) -> AnyView

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The id of the card at the leading edge. Seeded to the first card so the row starts aligned.
    @State private var scrolledID: Item.ID?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            SFSectionHeader(title: title)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.s3) {
                    ForEach(items) { item in
                        card(item)
                            .frame(width: Self.cardWidth)
                            .id(item.id)
                    }
                }
                .scrollTargetLayout()
            }
            // Card-edge snapping. `.viewAligned` needs the layout above; with it the row comes to
            // rest showing whole cards and a clear part of the next one.
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $scrolledID)
            // The row is FULL-BLEED inside Home's page margin — the same rule the old chip row
            // used: cancel the page margin with a negative padding, then put the margin back as the
            // scroller's content margin. The first card lines up with the cards above it, and the
            // last card can scroll fully into view.
            .contentMargins(.horizontal, Layout.screenMargin, for: .scrollContent)
            .scrollClipDisabled()
            .padding(.horizontal, -Layout.screenMargin)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Previews

private struct PreviewAction: Identifiable {
    let id: String
    let symbol: String
    let tint: Color
    let title: String
    let subtitle: String
}

#Preview("Category row: Create") {
    let actions = [
        PreviewAction(id: "upload", symbol: "square.and.arrow.up", tint: ColorTokens.Tool.summaries,
                      title: "Upload", subtitle: "Add notes, scans or links"),
        PreviewAction(id: "summarise", symbol: "doc.text", tint: ColorTokens.Tool.summaries,
                      title: "Summarise", subtitle: "Key points, a TL;DR and a glossary"),
        PreviewAction(id: "quizzes", symbol: "checklist", tint: ColorTokens.Tool.quizzes,
                      title: "Quizzes", subtitle: "Test what you know"),
    ]

    ScrollView {
        SFHomeCategoryRow(title: "Create", items: actions) { item in
            AnyView(
                SFHomeActionCard(
                    systemImage: item.symbol,
                    tint: item.tint,
                    title: item.title,
                    subtitle: item.subtitle,
                    action: {}
                )
            )
        }
        .padding(.horizontal, Layout.screenMargin)
        .padding(.vertical, Spacing.s4)
    }
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
