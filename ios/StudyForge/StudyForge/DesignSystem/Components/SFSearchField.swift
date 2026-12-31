//
//  SFSearchField.swift
//  StudyForge
//
//  A search field that sits in the page. `.searchable` can place its field at the bottom of the
//  screen, where the app's floating tab bar is.
//

import SwiftUI

struct SFSearchField: View {

    let prompt: String
    let clearLabel: String
    @Binding var query: String

    var body: some View {
        HStack(spacing: Spacing.s2) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)

            TextField("", text: $query, prompt: Text(prompt).foregroundStyle(ColorTokens.textSecondary))
                .foregroundStyle(ColorTokens.textPrimary)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .accessibilityLabel(prompt)
                .accessibilityAddTraits(.isSearchField)

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(ColorTokens.textSecondary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(clearLabel)
            }
        }
        .font(.sfCallout)
        .padding(.leading, Spacing.s3)
        .padding(.trailing, query.isEmpty ? Spacing.s3 : 0)
        .frame(minHeight: Layout.minTouchTarget)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                .strokeBorder(ColorTokens.outline)
        )
    }
}
