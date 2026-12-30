//
//  GroupAppearancePickers.swift
//  StudyForge
//
//  F09 — the icon grid and the colour swatches a group's look is chosen with, as TWO shared views.
//
//  WHY SHARED, AND NOT ONE COPY PER SHEET
//  --------------------------------------
//  The owner picks the same eight icons from the same eight palette colours in the create sheet and in
//  the edit sheet. Two copies drift — one gains a ring, the other keeps the old tint — and the icon grid
//  has to iterate `GroupAppearance.icons`, which a copy has to remember to keep doing. One view each,
//  used by both sheets, means the two screens cannot disagree about what a chosen group looks like.
//
//  WHY A FLOW AND NOT AN `HStack`
//  ------------------------------
//  `SFChipFlow` is the app's own wrapping row. Eight 44 pt tap targets plus their spacing come to more
//  than a phone's content width (8 × 44 + 7 × 8 = 408 pt against 390 − 32 = 358 pt), and an `HStack`
//  does not wrap — it grows, which widens the sheet and CROPS everything on it. The flow wraps instead,
//  on iPhone and on iPad, and every tap target stays 44 pt.
//

import SwiftUI

/// The icon grid. `selection` is the stored SYMBOL, or `nil` for "the group's own default mark".
struct GroupIconPicker: View {

    /// The grid's heading — supplied by the caller so each sheet keeps its own copy source.
    let label: String

    @Binding var selection: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            GroupPickerHeading(text: label)

            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                ForEach(GroupAppearance.icons) { option in
                    choice(option)
                }
            }
        }
    }

    private func choice(_ option: GroupAppearance.IconOption) -> some View {
        // `nil` selects the default mark, so an untouched sheet shows the group's own icon as chosen.
        let isSelected: Bool = (selection ?? GroupAppearance.defaultIcon) == option.id
        return Button {
            selection = option.id
        } label: {
            Image(systemName: option.id)
                .font(.sfBody)
                .foregroundStyle(
                    isSelected ? ColorTokens.onPrimaryContainer : ColorTokens.textPrimary
                )
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .background(
                    isSelected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                    in: .rect(cornerRadius: Radius.m)
                )
                // The primary ring is the whole highlight: it reads at a glance against both fills.
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.m)
                        .stroke(isSelected ? ColorTokens.primary : ColorTokens.outline, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(GroupCopy.iconLabel(option.labelKey))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// The colour swatches, from the design-system subject palette — no raw hex anywhere.
struct GroupColourPicker: View {

    /// The row's heading — supplied by the caller so each sheet keeps its own copy source.
    let label: String

    /// The stored colour NAME, or `nil` for "derive it from the group's name".
    @Binding var selection: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            GroupPickerHeading(text: label)

            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                ForEach(GroupAppearance.colors) { option in
                    choice(option)
                }
            }
        }
    }

    private func choice(_ option: GroupAppearance.ColorOption) -> some View {
        let isSelected: Bool = selection == option.id
        return Button {
            selection = option.id
        } label: {
            Circle()
                .fill(option.value)
                .frame(width: 28, height: 28)
                // `textPrimary`, not `primary`: a blue ring on the blue swatch would be invisible. The
                // ring is the highlight, and the palette has no hue it disappears into.
                .overlay(
                    Circle().strokeBorder(
                        isSelected ? ColorTokens.textPrimary : ColorTokens.outline,
                        lineWidth: isSelected ? 3 : 1
                    )
                )
                // The swatch keeps its 28 pt circle; the TAP TARGET is a 44 pt box around it, the
                // accessibility minimum, so a small-looking swatch is not a small-looking hit area.
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(GroupCopy.colorLabel(option.id))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A small live preview of the chosen look: the icon in the chosen colour, on the tile the list and the
/// board will draw.
///
/// `name` matters even though nothing is stored for it: with no colour chosen the tile takes the hue the
/// NAME seeds, which is exactly what a group created without touching the pickers looks like.
struct GroupAppearancePreview: View {

    let name: String
    let iconName: String?
    let colorName: String?

    var body: some View {
        let tint: Color = GroupAppearance.color(named: colorName)
            ?? GroupAppearance.seededTint(forName: name)
        let symbol: String = GroupAppearance.icon(named: iconName)
        return RoundedRectangle(cornerRadius: Radius.m)
            .fill(tint.opacity(0.18))
            .frame(width: GroupLayout.headerMark, height: GroupLayout.headerMark)
            .overlay(
                Image(systemName: symbol)
                    .font(.sfTitleS)
                    .foregroundStyle(tint)
            )
            // Decorative: the pickers below are the controls, and they carry their own labels.
            .accessibilityHidden(true)
    }
}

/// A picker's heading: the same words, type and header trait in whichever sheet draws it.
private struct GroupPickerHeading: View {

    let text: String

    var body: some View {
        Text(text)
            .font(.sfSubhead)
            .foregroundStyle(ColorTokens.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }
}
