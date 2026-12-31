//
//  AdminUI.swift
//  StudyForge
//
//  F12's own presentation pieces, shared across the admin screens.
//
//  WHY THESE LIVE IN THE FEATURE, NOT IN DesignSystem
//  --------------------------------------------------
//  The restyle composes a handful of arrangements (a section label, a stat tile, a manage
//  row, a status chip, a count chip, a segmented filter) that more than one admin screen
//  reuses. Keeping them beside the screens they serve — the precedent `FolderAppearancePickers`
//  set for the folder screens — means the four admin screens cannot drift apart, and no
//  DesignSystem file (which is not this lane) has to change.
//
//  Everything here is drawn ENTIRELY from existing tokens (colours, spacing, radii, fonts).
//  No mockup hex value is copied in, and no new token is introduced.
//
//  THE BOTTOM CLEARANCE CONSTANT
//  -----------------------------
//  The custom tab bar (`SFTabBar`, mounted with `.safeAreaInset(edge: .bottom)` in
//  `SignedInShellView`) floats over pushed content and covers the last rows of a scroll
//  view. There is NO shared tab-bar-height / bottom-inset constant anywhere in the
//  repository — `tabBarHeight`, `bottomInset` and `safeAreaPadding` find nothing — so
//  `AdminMetrics.tabBarClearance` is a FEATURE-LOCAL stand-in. Every admin screen ends with
//  `AdminBottomClearance()` so its last real row can scroll fully above the bar. This should
//  become a `Layout` token so no other screen has to carry its own number.
//

import SwiftUI

// MARK: - Metrics

/// Feature-local layout constants for the admin screens.
enum AdminMetrics {

    /// Trailing clearance so the last row of an admin scroll view clears the floating tab bar.
    /// The bar is roughly 52 pt tall plus its own padding and shadow; 88 clears it with a little air.
    static let tabBarClearance: CGFloat = 88

    /// The rounded icon tile at the leading edge of a manage row.
    static let manageIconTile: CGFloat = 36

    /// The minimum height of a manage row.
    static let manageRowMinHeight: CGFloat = 56

    /// The status-chip height.
    static let chipHeight: CGFloat = 24

    /// The segmented filter's track height.
    static let segmentedHeight: CGFloat = 40

    /// The height of a bar chart inside an admin card.
    static let chartHeight: CGFloat = 160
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
    /// A second muted line, e.g. the moderation queue's "Oldest: 3 days ago".
    var caption: String?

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

            if let caption {
                Text(caption)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Manage row

/// A "Manage" destination: a tinted icon tile, a title, a muted subtitle, an optional count
/// chip and a chevron.
struct AdminManageRow: View {

    let title: String
    let subtitle: String
    let systemImage: String
    var count: Int?

    var body: some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: AdminMetrics.manageIconTile, height: AdminMetrics.manageIconTile)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(title)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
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
        .frame(minHeight: AdminMetrics.manageRowMinHeight)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Chips

/// A status chip: a tinted wash with the matching foreground.
///
/// - Note: This is deliberately not `SFBadge`. The design calls for a 24 pt chip with a
///   12 pt corner, and `SFBadge` is a 28 pt capsule — a different shape. Pass a *Text* token
///   for the hue (`successText`, `warningText`, `error`, `onPrimaryContainer`): the raw fill
///   tokens fail AA as small text, the same discipline `SFBadge` documents.
struct AdminChip: View {

    let text: String
    let tint: Color
    var systemImage: String?

    var body: some View {
        label
            .font(.sfCaption.weight(.bold))
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, Spacing.s2)
            .padding(.vertical, Spacing.s1)
            .frame(minHeight: AdminMetrics.chipHeight)
            .background(tint.opacity(0.15), in: .rect(cornerRadius: Radius.m))
            .accessibilityLabel(text)
    }

    @ViewBuilder
    private var label: some View {
        if let systemImage {
            Label(text, systemImage: systemImage)
        } else {
            Text(text)
        }
    }
}

/// A count shown beside a manage row's title.
struct AdminCountChip: View {

    let count: Int

    var body: some View {
        Text("\(count)")
            .font(.sfCaption.weight(.bold))
            .foregroundStyle(ColorTokens.onPrimaryContainer)
            .lineLimit(1)
            .padding(.horizontal, Spacing.s2)
            .frame(minHeight: AdminMetrics.chipHeight)
            .background(ColorTokens.primaryContainer, in: .capsule)
            .accessibilityLabel("\(count)")
    }
}

// MARK: - Segmented filter

/// A segmented filter: a 40 pt track with the selected segment raised.
///
/// A custom control rather than a native `Picker`, because the design's track (plus a raised
/// selected segment) is not the system look. Selection is announced with `.isSelected` as well
/// as drawn, so the state is not carried by colour alone.
struct AdminFilterSegmented<Value: Hashable>: View {

    @Binding var selection: Value
    let options: [Value]
    let title: (Value) -> String

    var body: some View {
        HStack(spacing: Spacing.s1) {
            ForEach(options, id: \.self) { option in
                segment(option)
            }
        }
        .padding(Spacing.s1)
        .frame(minHeight: AdminMetrics.segmentedHeight)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .contain)
    }

    private func segment(_ option: Value) -> some View {
        let isSelected = option == selection

        return Button {
            guard !isSelected else { return }
            selection = option
        } label: {
            Text(title(option))
                .font(.sfCallout.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? ColorTokens.onPrimaryContainer : ColorTokens.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, Spacing.s2)
                .frame(
                    maxWidth: .infinity,
                    minHeight: AdminMetrics.segmentedHeight - Spacing.s1 * 2
                )
                .background(
                    isSelected ? ColorTokens.primaryContainer : Color.clear,
                    in: .rect(cornerRadius: Radius.s)
                )
                .shadow(
                    color: isSelected ? ColorTokens.primary.opacity(0.18) : .clear,
                    radius: 4,
                    y: 1
                )
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title(option))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - Card

/// A padded, rounded card container.
struct AdminCard<Content: View>: View {

    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }
}

// MARK: - Trailing clearance

/// The trailing spacer that clears the floating tab bar. Placed as the last element inside a
/// scroll view's content, so the last real row can scroll fully above the bar.
struct AdminBottomClearance: View {

    var body: some View {
        Color.clear
            .frame(height: AdminMetrics.tabBarClearance)
            .accessibilityHidden(true)
    }
}

// MARK: - Previews

#Preview("Admin pieces") {
    ScrollView {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            AdminSectionLabel(text: "Manage")

            HStack(spacing: Spacing.s3) {
                AdminStatTile(value: "1,204", label: "Accounts", systemImage: "person.3")
                AdminStatTile(
                    value: "3",
                    label: "Awaiting review",
                    systemImage: "exclamationmark.bubble",
                    caption: "Oldest: 2 days ago"
                )
            }

            AdminManageRow(
                title: "Moderation",
                subtitle: "Reported content awaiting a decision",
                systemImage: "exclamationmark.bubble",
                count: 3
            )
            AdminManageRow(
                title: "System",
                subtitle: "Job health and recorded errors",
                systemImage: "waveform.path.ecg"
            )

            AdminFilterSegmented(
                selection: .constant(0),
                options: [0, 1, 2],
                title: { ["Pending", "Resolved", "Escalated"][$0] }
            )

            HStack(spacing: Spacing.s2) {
                AdminChip(text: "Needs check", tint: ColorTokens.warningText, systemImage: "exclamationmark.triangle.fill")
                AdminChip(text: "Succeeded", tint: ColorTokens.successText)
                AdminChip(text: "Failed", tint: ColorTokens.error)
                AdminChip(text: "Info", tint: ColorTokens.onPrimaryContainer)
            }

            AdminBottomClearance()
        }
        .padding(Layout.screenMargin)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background { ColorTokens.surface.ignoresSafeArea() }
}
