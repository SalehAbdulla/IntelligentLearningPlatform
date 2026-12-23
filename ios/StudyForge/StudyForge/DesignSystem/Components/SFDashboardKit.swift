//
//  SFDashboardKit.swift
//  StudyForge
//
//  The shared pieces both role dashboards (Tutor Studio, Administration) are built from, so the
//  two screens read as one family and as a sibling of the student Home rather than a second
//  visual language: a header with a trailing avatar button, the stat tile, the designed empty
//  state, the one grouped card + row, and the horizontal scroller.
//
//  Nothing here is new visual vocabulary: the colours, type, spacing, elevation and press
//  behaviour are the design-system tokens the student Home already uses.
//

import SwiftUI

// MARK: - Header

/// A large, left-aligned page header with the trailing avatar button.
///
/// WHY THE AVATAR IS IN THE CONTENT, NOT THE NAVIGATION BAR
/// --------------------------------------------------------
/// The role shells used to hang `ProfileToolbarLink` off the navigation bar, which meant the bar
/// showed a small inline title plus a small glyph. Putting the initials in a 44 pt circle at the
/// trailing edge of the title row gives a single, readable target and lets the title itself be
/// the large type the design asks for.
struct SFDashboardHeader<Trailing: View>: View {

    /// The main line: a greeting ("Good evening, Dr Al-Hassan") or a page name ("Administration").
    let title: String

    /// A quiet line under the title ("Platform overview"). Empty hides the line.
    var subtitle: String = ""

    /// Extra trailing controls to the LEFT of the avatar (a bell, a badge). Usually empty.
    @ViewBuilder var trailing: () -> Trailing

    /// Optional: when set, a 44 pt initials avatar button is drawn at the trailing edge. It is a
    /// plain `Button` calling `action` — NOT a `NavigationLink` — because a `NavigationLink` inside
    /// a `List` row makes the list append its own disclosure chevron to the row (the stray ">"
    /// that appeared after the avatar on the Tutor Studio header) and pushes the avatar inwards.
    var avatar: (name: String, action: () -> Void)?

    /// At accessibility sizes the title + trailing controls + avatar cannot share one line: at
    /// AX3 the greeting clipped to "Good…" and the avatar monogram to "…" (seen on the simulator).
    /// So the header stacks — the title/subtitle over the trailing row — and the title wraps.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    titleBlock(wraps: true)
                    trailingRow
                }
            } else {
                HStack(alignment: .top, spacing: Spacing.s3) {
                    titleBlock(wraps: false)
                    Spacer(minLength: Spacing.s2)
                    trailingRow
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The main line and subtitle. `wraps` is true at accessibility sizes so the greeting reads
    /// in full instead of truncating with an ellipsis.
    @ViewBuilder
    private func titleBlock(wraps: Bool) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(title)
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.textPrimary)
                // One line, shrinking to 80% before truncation — the greeting is a single
                // glanceable line and "Good evening, Abdulrahman" must still read. At AX sizes it
                // wraps instead (see the body).
                .lineLimit(wraps ? 3 : 1)
                .minimumScaleFactor(wraps ? 1 : 0.8)

            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var trailingRow: some View {
        HStack(spacing: Spacing.s2) {
            trailing()
            if let avatar {
                Button(action: avatar.action) {
                    avatarCircle(name: avatar.name)
                }
                .buttonStyle(.sfPress)
                .accessibilityLabel(L10n.tabProfile.string)
            }
        }
    }

    private func avatarCircle(name: String) -> some View {
        Text(SFMonogram.initials(from: name))
            .font(.sfFootnote.weight(.semibold))
            .foregroundStyle(ColorTokens.onPrimaryContainer)
            // The circle is a fixed 44 pt; at AX sizes the initials scaled past it and clipped to
            // a dot ("…"), so the monogram is capped at the default size. It is decorative
            // (`accessibilityHidden`), and the avatar button carries its own VoiceOver label.
            .dynamicTypeSize(...DynamicTypeSize.large)
            .lineLimit(1)
            .frame(width: 44, height: 44)
            .background(ColorTokens.primaryContainer, in: .circle)
            .overlay { Circle().strokeBorder(ColorTokens.hairline, lineWidth: 1) }
            .accessibilityHidden(true)
    }
}

extension SFDashboardHeader where Trailing == EmptyView {
    /// The common case: title, optional subtitle, avatar.
    init(title: String, subtitle: String = "", avatar: (name: String, action: () -> Void)?) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = { EmptyView() }
        self.avatar = avatar
    }
}

// MARK: - Stat tile

/// One number, one label, optional tint and caption — the shared stat tile.
///
/// The number uses `.numericText()` so a refreshed figure rolls rather than swapping, and the
/// tile is ONE VoiceOver element reading "Accounts: 128" rather than "128, Accounts".
struct SFTile: View {
    let value: String
    let label: String
    var caption: String? = nil
    var systemImage: String? = nil
    /// Colours the number; `nil` keeps primary text. A quota at its ceiling passes `warningText`.
    var tint: Color? = nil
    /// Reserve two label lines so a one-line label and a wrapping label ("Active this week")
    /// leave the same number of pixels under the figure on every tile in a row.
    var reserveTwoLabelLines: Bool = false
    /// Fixed tile height (nil = fit content). The admin overview uses 96.
    var minHeight: CGFloat? = nil
    /// One-line label that shrinks to 80%, so a row of tiles keeps the same single-line label
    /// height and the numbers share a baseline (the tutor Studio's tiles). The admin tiles keep
    /// the two-line label they were designed with.
    var singleLineLabel: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            if let systemImage {
                // A FIXED icon frame (24 × 24, top-leading): SF Symbols differ in height, so
                // without it the tall glyph pushed its tile's number and label down by a few
                // points and the three tiles' baselines did not line up (the "113" Students tile
                // sat ~3 pt high). The frame makes every tile's number start at the same y.
                Image(systemName: systemImage)
                    .font(.sfFootnote)
                    .foregroundStyle(tint ?? ColorTokens.primary)
                    .frame(width: 24, height: 24, alignment: .topLeading)
                    .accessibilityHidden(true)
            }

            Text(value)
                .font(.sfTitleM)
                .foregroundStyle(tint ?? ColorTokens.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
                .animation(Motion.respecting(Motion.snappy, reduceMotion: reduceMotion), value: value)

            Text(label)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(singleLineLabel ? 1 : 2)
                .minimumScaleFactor(singleLineLabel ? 0.8 : 1)
                .frame(minHeight: reserveTwoLabelLines ? 32 : 0, alignment: .topLeading)
                .fixedSize(horizontal: false, vertical: true)

            if let caption {
                Text(caption)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Spacing.s4)
        .frame(minHeight: minHeight, alignment: .topLeading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)")
        .accessibilityAddTraits(.isStaticText)
    }
}

// MARK: - Empty state

/// A designed empty state: a tinted icon disc, a title and one line of body. The caller adds its
/// own next action under it.
struct SFEmptyState: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 44, height: 44)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m, style: .continuous))
                .accessibilityHidden(true)

            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(message)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Grouped card and row

/// One grouped card: the surface with hairline dividers between the caller's rows.
struct SFGroupedCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .sfHairline(radius: Radius.l)
        .sfElevation(.card)
    }
}

/// A hairline between two grouped rows — inset to the text, not the icon.
struct SFGroupedDivider: View {
    var body: some View {
        Rectangle()
            .fill(ColorTokens.hairline)
            .frame(height: 1)
            // Starts at the TEXT, not the icon: the row's own leading inset (16) + the 28 pt icon
            // square + the 12 pt gap = 56 pt from the card's leading edge. One inset, every row.
            .padding(.leading, Spacing.s4 + 28 + Spacing.s3)
            .accessibilityHidden(true)
    }
}

/// The shared role-screen row label: a 28 pt tinted icon square, a title, optional detail / badge
/// and a chevron. 52 pt tall. Wrap it in a `NavigationLink` (or any button) to make it tappable.
struct SFGroupedRowLabel: View {
    let title: String
    let systemImage: String
    /// A one-line secondary subtitle under the title ("Upload and organise material").
    /// `nil` leaves the single-line row exactly as it was.
    var subtitle: String? = nil
    /// A count shown as a small badge on the trailing edge (the moderation queue's).
    var badgeCount: Int? = nil
    /// A quiet trailing value ("Tutor", "Pro") shown before the chevron.
    var detail: String? = nil

    var body: some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 28, height: 28)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                if let subtitle {
                    Text(subtitle)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }

            Spacer(minLength: Spacing.s2)

            if let detail {
                Text(detail)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .monospacedDigit()
            }

            if let badgeCount, badgeCount > 0 {
                SFBadge(
                    title: "\(badgeCount)",
                    systemImage: "exclamationmark.bubble.fill",
                    tint: ColorTokens.warningText,
                    accessibilityText: "\(badgeCount)"
                )
            }

            Image(systemName: "chevron.right")
                .font(.sfCaption.weight(.semibold))
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        // Same row metrics as `SFDetailGroupRow` (the Profile Teaching card / "Your Access"):
        // 16 pt horizontal, 14 pt vertical, 52 pt minimum. The vertical padding is what keeps a
        // two-line row (title + subtitle) off the card's edges; before it, the row was a bare
        // `minHeight: 52` and the text touched the top and bottom.
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .contentShape(.rect)
    }
}

// MARK: - Horizontal scroller

/// The horizontal scroller the briefs ask for — offset 0, the first item in line with the cards
/// above (a `screenMargin` leading inset), and the last one scrolling to a trailing margin.
///
/// One place owns this geometry, so the "first chip starts at 32 pt / is cut off" class of bug
/// cannot come back per-screen; callers only describe their items.
struct SFHScroll<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.s3, content: content)
        }
        .contentMargins(.horizontal, Layout.screenMargin, for: .scrollContent)
        .scrollClipDisabled()
        // The full-bleed cancel only — NO vertical padding. The old `.padding(.vertical, s1)`
        // silently added 4 pt above and below every scroller, so a caller's designed 10 pt
        // header-to-content / 24 pt section-to-section gap arrived as 14/28 and each caller had
        // to subtract it back out. The gap is now exactly what the caller's stack says.
        .padding(.horizontal, -Layout.screenMargin)
    }
}

// MARK: - Buttons

/// The full-width accent-gradient call to action the hero cards use: 52 pt, drawn as a label so
/// the caller wraps it in the link it needs (a `NavigationLink` or a button with `.sfPress`).
struct SFPrimaryCTA: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.sfTitleS)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Gradients.accentFill, in: .rect(cornerRadius: Radius.m, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                    .strokeBorder(.white.opacity(0.18), lineWidth: 0.75)
            }
            .shadow(color: ColorTokens.primary.opacity(0.25), radius: 10, y: 4)
    }
}

/// A quiet secondary button (outline on the surface) for a hero's second action.
struct SFSecondaryButton: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.sfBodyEmph)
            .foregroundStyle(ColorTokens.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                    .strokeBorder(ColorTokens.hairline, lineWidth: 1)
            }
    }
}

// MARK: - Previews

#Preview("Dashboard header") {
    SFDashboardHeader(title: "Good afternoon, Ali", subtitle: "Platform overview",
                      avatar: (name: "Ali Hassan", action: {}))
        .padding()
        .background(ColorTokens.surface)
}

/// The header at AX3 — proves the title stacks over the trailing row and the avatar monogram
/// is not squeezed into an ellipsis (H-5).
#Preview("Dashboard header — AX3") {
    SFDashboardHeader(title: "Good afternoon, Ali", subtitle: "Platform overview",
                      avatar: (name: "Ali Hassan", action: {}))
        .padding()
        .background(ColorTokens.surface)
        .environment(\.dynamicTypeSize, .accessibility3)
}

