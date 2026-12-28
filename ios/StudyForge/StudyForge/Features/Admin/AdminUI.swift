//
//  AdminUI.swift
//  StudyForge
//
//  F12 — the few presentation pieces the admin restyle reuses across its screens: a section label, a
//  stat tile, a manage row, a status chip and a count chip.
//
//  WHY THEY LIVE IN THE FEATURE, NOT IN DesignSystem
//  ------------------------------------------------
//  DesignSystem is not in this lane. These are composed ENTIRELY from existing tokens (colours,
//  spacing, radii, type), so nothing new is invented — they are just the same arrangement used by
//  more than one admin screen, kept in one place so the four screens cannot drift apart. The
//  precedent is `FolderAppearancePickers`, which draws the folder screens' own controls the same way.
//
//  THE BOTTOM CLEARANCE CONSTANT
//  ----------------------------
//  The custom tab bar (`SFTabBar`, mounted with `.safeAreaInset(edge: .bottom)` in
//  `SignedInShellView`) floats over pushed content and covers the last rows of a scroll view. There is
//  NO shared constant for it anywhere in the repository — grep for `tabBarHeight`, `bottomInset` and
//  `safeAreaPadding` finds nothing — so `AdminMetrics.tabBarClearance` is a feature-local stand-in.
//  It should become a `Layout` token so every screen stops carrying its own number.
//

import SwiftUI

/// Feature-local layout constants for the admin screens.
enum AdminMetrics {

    /// Trailing clearance so the last row clears the floating tab bar.
    ///
    /// The bar is roughly 52 pt tall plus its own padding and shadow; 88 clears it with a little air.
    /// Applied as a trailing spacer INSIDE each scroll view's content, which is what makes the final
    /// row reachable rather than only the inset SwiftUI already applies.
    static let tabBarClearance: CGFloat = 88
}

// MARK: - Section label

/// An UPPERCASE grouped-section heading — "MANAGE", "VISIBILITY".
struct AdminSectionLabel: View {

    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.sfFootnote.weight(.semibold))
            .tracking(0.4)
            .foregroundStyle(ColorTokens.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Stat tile

/// A dashboard tile: a big number over its muted label, optionally with a leading glyph.
struct AdminStatTile: View {

    let value: String
    let label: String
    var systemImage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)
            }

            Text(value)
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.textPrimary)
                .lineLimit(1)
                // Shrinks rather than clipping at accessibility sizes; the tile is a fixed
                // two-column grid cell, so it cannot simply grow.
                .minimumScaleFactor(0.6)

            Text(label)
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

// MARK: - Manage row

/// A "Manage" destination: a tinted icon tile, a title, a muted subtitle, an optional count and a
/// chevron.
struct AdminManageRow: View {

    let title: String
    let subtitle: String
    let systemImage: String
    var count: Int?

    var body: some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 36, height: 36)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(title)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textPrimary)
                Text(subtitle)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: Spacing.s2)

            if let count {
                AdminCountChip(count: count)
            }

            Image(systemName: "chevron.right")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, Spacing.s3)
        .frame(minHeight: 56)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Chips

/// A status chip: a tinted wash with the matching foreground.
///
/// Pass a *Text* token for the hue (`successText`, `warningText`, `error`, `onPrimaryContainer`), the
/// same discipline `SFBadge` documents: the raw fill tokens fail AA as small text.
struct AdminChip: View {

    let text: String
    let tint: Color

    var body: some View {
        Text(text)
            .font(.sfCaption.weight(.bold))
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, Spacing.s2)
            .frame(minHeight: 24)
            .background(tint.opacity(0.15), in: .rect(cornerRadius: Radius.m))
            .accessibilityLabel(text)
    }
}

/// A count shown beside a manage row's title.
struct AdminCountChip: View {

    let count: Int

    var body: some View {
        Text("\(count)")
            .font(.sfCaption.weight(.bold))
            .foregroundStyle(ColorTokens.onPrimaryContainer)
            .padding(.horizontal, Spacing.s2)
            .frame(minHeight: 24)
            .background(ColorTokens.primaryContainer, in: .capsule)
    }
}

// MARK: - Trailing clearance

/// The trailing spacer that clears the floating tab bar. Placed as the last element inside a scroll
/// view's content, so the last real row can scroll fully above the bar.
struct AdminBottomClearance: View {

    var body: some View {
        Color.clear
            .frame(height: AdminMetrics.tabBarClearance)
            .accessibilityHidden(true)
    }
}
