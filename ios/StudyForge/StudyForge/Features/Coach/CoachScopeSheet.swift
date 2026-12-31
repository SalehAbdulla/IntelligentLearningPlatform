//
//  CoachScopeSheet.swift
//  StudyForge
//
//  H01 — the compact scope chip's picker: which of the student's materials the companion can see.
//
//  WHY IT IS READ-ONLY
//  --------------------
//  The scope FOLLOWS the library: the companion answers only from what the student has
//  imported, and every answer cites it. So this sheet lists the materials it can see and says
//  where to change that (the Library tab). A toggle here would promise a narrowing that the
//  retrieval index does not have, and a switch that does not stick is worse than no switch.
//

import SwiftUI

struct CoachScopeSheet: View {

    let materials: [Material]

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(L10n.coachScopePickerBody.string)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if materials.isEmpty {
                        Text(L10n.coachScopePickerEmpty.string)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        VStack(alignment: .leading, spacing: Spacing.s2) {
                            ForEach(materials) { material in
                                HStack(spacing: Spacing.s3) {
                                    Image(systemName: material.source.symbolName)
                                        .font(.sfFootnote)
                                        .foregroundStyle(ColorTokens.primary)
                                        .accessibilityHidden(true)

                                    Text(material.title)
                                        .font(.sfCallout)
                                        .foregroundStyle(ColorTokens.textPrimary)
                                        .lineLimit(2)

                                    Spacer(minLength: Spacing.s2)
                                }
                                .padding(Spacing.s3)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .sfElevation(.card, radius: Radius.m)
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(L10n.coachScopePickerTitle.string)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.commonDone.string) { dismiss() }
                }
            }
        }
    }
}

// MARK: - Previews

#Preview("H01 scope picker") {
    CoachScopeSheet(materials: Material.samples)
}
