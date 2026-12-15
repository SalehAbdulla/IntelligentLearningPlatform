//
//  SFStudyToolsCard.swift
//  StudyForge
//
//  The "your study tools" card the card-based role shells carry.
//
//  WHY IT EXISTS
//  -------------
//  A tutor and an admin get a card-based home instead of the student tab bar (docs/03 §5), and
//  the bar was also the only route to Library, the companion and Progress. This card is that
//  route, drawn the way DARK_99 and DARK_109 navigate — as a card of rows, not a bar.
//
//  It is a component rather than two copies because both shells must offer the SAME three
//  destinations: a tutor and an admin are the same person as far as their own library is
//  concerned, and two hand-written lists would eventually disagree.
//

import SwiftUI

struct SFStudyToolsCard: View {

    /// In the order the card draws them. Empty renders nothing at all, so a caller that has no
    /// tools does not have to test for it.
    let tools: [StudyTool]

    var body: some View {
        if !tools.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                Text(L10n.sessionStudyToolsHeading.string)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .accessibilityAddTraits(.isHeader)

                VStack(spacing: 0) {
                    ForEach(Array(tools.enumerated()), id: \.element) { index, tool in
                        if index > 0 {
                            Divider().overlay(ColorTokens.outline)
                        }
                        row(tool)
                    }
                }
                .padding(.horizontal, Spacing.s4)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// One destination. A `NavigationLink(value:)` so the shell that owns the stack decides where
    /// it goes — the card never constructs another screen itself.
    private func row(_ tool: StudyTool) -> some View {
        NavigationLink(value: tool) {
            HStack(spacing: Spacing.s3) {
                Image(systemName: tool.systemImage)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(width: 30, height: 30)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                    .accessibilityHidden(true)

                Text(tool.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                Spacer(minLength: Spacing.s2)

                Image(systemName: "chevron.forward")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Previews

#Preview("SFStudyToolsCard") {
    NavigationStack {
        SFStudyToolsCard(tools: StudyTool.allCases)
            .padding(Layout.screenMargin)
    }
    .background(ColorTokens.surface)
}
