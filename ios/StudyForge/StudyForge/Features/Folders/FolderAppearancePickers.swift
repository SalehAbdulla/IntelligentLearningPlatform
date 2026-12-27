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
            Text(label)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            HStack(spacing: Spacing.s3) {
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
                            // The swatch stays 28 pt so eight fit a row at Dynamic Type, but the TAP
                            // TARGET is a 44 pt box around it — the accessibility minimum — so a
                            // small-looking swatch is not a small-looking hit area.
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
            Text(label)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            HStack(spacing: Spacing.s3) {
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
