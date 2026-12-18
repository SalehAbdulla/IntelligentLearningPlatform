//
//  SFDueNowRow.swift
//  StudyForge
//
//  The one "Due now" row card that merges the two Home due tiles (step 1 of the Home
//  simplification): two compact segments — cards and quizzes — split by a hairline divider, each
//  its own tap target, in one card.
//
//  WHY ONE ROW INSTEAD OF TWO TILES
//  --------------------------------
//  "Cards due" and "quizzes" are two halves of the same question ("what is waiting for me
//  now?"), and as two big tiles they took a whole fold of the dashboard to answer it. As one
//  row the answer is a glance, and the friendly empty copy ("All clear") still has a place.
//

import SwiftUI

struct SFDueNowRow: View {

    /// One segment: what is due, its count (`nil` = the store has not answered yet), and the
    /// words for the empty and the real state.
    struct Segment {
        let id: String
        let systemImage: String
        let count: Int?
        let label: String
        let emptyTitle: String
        let emptyBody: String
    }

    let cards: Segment
    let quizzes: Segment
    let cardsAction: () -> Void
    let quizzesAction: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Step 5 (AX): the two segments stay side by side, so at accessibility sizes the texts wrap
    /// rather than clip; at default sizes they are one line with a slight shrink floor.
    private var wraps: Bool { dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(L10n.homeDueNow.string)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 0) {
                segment(cards, action: cardsAction)
                Rectangle()
                    .fill(ColorTokens.hairline)
                    .frame(width: 1)
                    .padding(.vertical, Spacing.s2)
                segment(quizzes, action: quizzesAction)
            }
            .frame(maxWidth: .infinity)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
            .sfHairline(radius: Radius.l)
        }
    }

    private func segment(_ segment: Segment, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                HStack(spacing: Spacing.s1) {
                    Image(systemName: segment.systemImage)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(width: 24, height: 24, alignment: .leading)
                        .accessibilityHidden(true)

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.forward")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .accessibilityHidden(true)
                }

                if let count = segment.count, count > 0 {
                    Text("\(count)")
                        .font(.sfTitleL)
                        .foregroundStyle(ColorTokens.accentText)
                        .contentTransition(.numericText())
                    Text(segment.label)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(wraps ? nil : 1)
                        .minimumScaleFactor(wraps ? 1 : 0.8)
                } else {
                    Text(segment.emptyTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(wraps ? nil : 1)
                        .minimumScaleFactor(wraps ? 1 : 0.8)
                    Text(segment.emptyBody)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(wraps ? nil : 1)
                        .minimumScaleFactor(wraps ? 1 : 0.8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding(Spacing.s3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.sfPress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(segment.count == 0 ? segment.emptyTitle : segment.label)
        .accessibilityValue(segment.count.map { "\($0)" } ?? "")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Previews

#Preview("SFDueNowRow: nothing due") {
    SFDueNowRow(
        cards: .init(id: "cards", systemImage: "rectangle.stack", count: 0, label: "cards due",
                     emptyTitle: "All clear", emptyBody: "Nothing due"),
        quizzes: .init(id: "quizzes", systemImage: "checklist", count: 0, label: "quizzes",
                       emptyTitle: "No quizzes yet", emptyBody: "Make one from a material"),
        cardsAction: {}, quizzesAction: {}
    )
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}

#Preview("SFDueNowRow: something due") {
    SFDueNowRow(
        cards: .init(id: "cards", systemImage: "rectangle.stack", count: 18, label: "cards due",
                     emptyTitle: "All clear", emptyBody: "Nothing due"),
        quizzes: .init(id: "quizzes", systemImage: "checklist", count: 2, label: "quizzes",
                       emptyTitle: "No quizzes yet", emptyBody: "Make one from a material"),
        cardsAction: {}, quizzesAction: {}
    )
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
