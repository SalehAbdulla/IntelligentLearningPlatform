//
//  SFToolbarBadge.swift
//  StudyForge
//
//  The small unread-count badge on the Home bell (step 2 of the UI pass).
//
//  WHY IT IS ITS OWN COMPONENT
//  ----------------------------
//  The same little pill — a count, `9+` past nine, an error fill, top-trailing on a 44 pt
//  circular control — was drawn inline in `SignedInHomeView`. Pulling it out keeps the sizes and
//  the cap in one place, and makes it testable in a preview without a screen around it.
//
//  ACCESSIBILITY
//  -------------
//  Decorative: the control the badge sits on already carries the count as its accessibility value
//  (`"3"`), and VoiceOver reading the badge as a separate element would say the number twice.
//

import SwiftUI

struct SFToolbarBadge: View {

    /// The count. Zero hides the badge — no dot for "nothing waiting".
    let count: Int

    var body: some View {
        if count > 0 {
            Text(count > 9 ? "9+" : "\(count)")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.onError)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .padding(.horizontal, Spacing.s1)
                .frame(minWidth: Spacing.s4, minHeight: Spacing.s4)
                .background(ColorTokens.error, in: .capsule)
                .offset(x: Spacing.s1, y: -Spacing.s1)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Previews

#Preview("SFToolbarBadge") {
    HStack(spacing: Spacing.s6) {
        Image(systemName: "bell")
            .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
            .overlay(alignment: .topTrailing) { SFToolbarBadge(count: 3) }
        Image(systemName: "bell")
            .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
            .overlay(alignment: .topTrailing) { SFToolbarBadge(count: 12) }
        Image(systemName: "bell")
            .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
            .overlay(alignment: .topTrailing) { SFToolbarBadge(count: 0) }
    }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
