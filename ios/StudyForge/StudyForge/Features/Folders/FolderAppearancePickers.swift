//
//  FolderAppearancePickers.swift
//  StudyForge
//
//  F08 — the colour swatches and the icon strip a folder's appearance is chosen with, shared by the
//  create sheet (`FolderListView`) and the edit-appearance sheet (`FolderDetailView`).
//
//  WHY ONE VIEW AND NOT TWO COPIES
//  ------------------------------
//  Both screens choose the SAME thing from the SAME vocabulary, so they must draw the same control.
//  A second copy is how one screen's swatch row quietly drifts from the other's — and the icon strip
//  already has to iterate `FolderIcon.allCases`, which a copy would have to remember to keep doing.
//
//  The markup is deliberately identical to the create sheet's original private rows: this is an
//  extraction, not a redesign, so the create sheet looks and behaves exactly as it did.
//

import SwiftUI

/// The colour swatches. Each is a real button with a spoken colour name, because a swatch with no word
/// reads to VoiceOver as eight identical "button"s.
struct FolderColourPicker: View {

    /// The row's label — supplied by the caller so each screen keeps its own copy source.
    let label: String

    /// The chosen colour. A `Binding` so the same control drives the create form and the edit sheet.
    @Binding var selection: FolderColor

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            FolderSectionLabel(text: label)

            // A WRAPPING flow, not an `HStack`. Eight 44 pt tap targets plus their spacing come to more
            // than a phone's content width — 8 × 44 + 7 × 8 = 408 pt against 390 − 32 = 358 pt — and an
            // `HStack` does not wrap: it grows, which widens this VStack, which centres and CROPS the
            // whole sheet. That is the clipped "DLOUR"/"ON" labels and the bleeding swatch row seen on
            // the simulator. `SFChipFlow` is the app's own wrapping row, the one the group picker uses.
            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                ForEach(FolderColor.allCases) { colour in
                    Button {
                        selection = colour
                    } label: {
                        Circle()
                            .fill(colour.color)
                            .frame(width: 28, height: 28)
                            .overlay {
                                Circle().strokeBorder(
                                    selection == colour ? ColorTokens.textPrimary : ColorTokens.outline,
                                    lineWidth: selection == colour ? 3 : 1
                                )
                            }
                            // The swatch keeps its 28 pt circle and its 44 pt TAP TARGET — the
                            // accessibility minimum — on whichever line it lands on.
                            .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(colour.spokenName)
                    .accessibilityAddTraits(selection == colour ? .isSelected : [])
                }
            }
        }
    }
}

/// The icon strip, drawn from `FolderIcon.allCases` so the set is the model's, not the view's.
struct FolderIconPicker: View {

    /// The row's label — supplied by the caller so each screen keeps its own copy source.
    let label: String

    /// The chosen icon. A `Binding` so the same control drives the create form and the edit sheet.
    @Binding var selection: FolderIcon

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            FolderSectionLabel(text: label)

            // The same wrapping flow the swatches use, for the same arithmetic: eight 44 pt icon tiles
            // do not fit one phone row, and an `HStack` would widen the sheet instead of wrapping.
            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                ForEach(FolderIcon.allCases) { icon in
                    Button {
                        selection = icon
                    } label: {
                        Image(systemName: icon.symbolName)
                            .font(.sfBody)
                            .foregroundStyle(
                                selection == icon
                                    ? ColorTokens.primary
                                    : ColorTokens.textSecondary
                            )
                            .frame(width: 28, height: 28)
                            .background(
                                selection == icon
                                    ? ColorTokens.primaryContainer
                                    : ColorTokens.surfaceVariant,
                                in: .rect(cornerRadius: Radius.s)
                            )
                            // The glyph keeps its 28 pt tile; the tap target is a 44 pt box around it,
                            // the same rule the colour swatches follow.
                            .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(icon.spokenName)
                    .accessibilityAddTraits(selection == icon ? .isSelected : [])
                }
            }
        }
    }
}

// MARK: - Shared chrome

/// Feature-local layout constants for the folder screens.
///
/// THE BOTTOM CLEARANCE CONSTANT
/// The custom tab bar (`SFTabBar`, mounted with `.safeAreaInset(edge: .bottom)` in `SignedInShellView`)
/// floats over pushed content and covers the last rows of a scroll view. There is NO shared
/// tab-bar-height / bottom-inset constant anywhere in the repository, so this is a FEATURE-LOCAL
/// stand-in; it should become a `Layout` token so no screen carries its own number.
enum FolderLayout {

    /// Trailing clearance so the last row of a folder scroll view clears the floating tab bar.
    static let tabBarClearance: CGFloat = 88

    /// The tinted tile at the leading edge of a folder row.
    static let rowTile: CGFloat = 44

    /// The circular avatar on a member row.
    static let avatar: CGFloat = 40
}

/// The trailing spacer that clears the floating tab bar. Placed as the last element inside a scroll
/// view's content, so the last real row can scroll fully above the bar.
struct FolderBottomClearance: View {

    var body: some View {
        Color.clear
            .frame(height: FolderLayout.tabBarClearance)
            .accessibilityHidden(true)
    }
}

/// A folder's visibility as a chip: Public reads as a success tint, Private as neutral.
struct FolderVisibilityChip: View {

    /// The localised word for the visibility (the caller supplies it from its own copy source).
    let title: String
    let visibility: FolderVisibility

    var body: some View {
        SFBadge(
            title: title,
            systemImage: visibility == .shared ? "globe" : "lock",
            tint: visibility == .shared ? ColorTokens.successText : ColorTokens.textSecondary
        )
    }
}

/// An UPPERCASE grouped-section heading — "VISIBILITY", "FOLDER NAME".
struct FolderSectionLabel: View {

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
