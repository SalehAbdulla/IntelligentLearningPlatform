//
//  SFSectionHeader.swift
//  StudyForge
//
//  The one Home section header (step 4 of the lowering pass): a title-case headline, with an
//  optional trailing action. "Due now" and "Continue studying" use it so the two sections share
//  one type scale, one gap to their content and one action style.
//
//  WHY TITLE CASE, NOT UPPERCASE
//  -----------------------------
//  "DUE NOW" in uppercase was a small overline that read as a label rather than a section; the
//  brief asks for a title-case headline ("Due now", "Continue studying") with an optional
//  trailing action ("See all"). The headline uses the same subhead style the rest of the Home
//  secondary text uses, in the secondary colour, marked as a header for VoiceOver.
//

import SwiftUI

struct SFSectionHeader<Trailing: View>: View {

    let title: String

    /// The optional trailing action ("See all"). Empty when the section has none.
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        // The header is the HStack alone; the gap AFTER it is the caller's: every section's
        // VStack uses `Spacing.s2` (8 pt) between the header and its content (step 4: 8–12 pt),
        // and the gap BETWEEN sections is the Home stack's `Spacing.s6` (24 pt).
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
            Text(title)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: Spacing.s2)

            trailing()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension SFSectionHeader where Trailing == EmptyView {

    /// A header with no trailing action.
    init(title: String) {
        self.title = title
        self.trailing = { EmptyView() }
    }
}

// MARK: - Previews

#Preview("SFSectionHeader: title only") {
    SFSectionHeader(title: "Due now")
        .padding(Layout.screenMargin)
        .background(ColorTokens.surface)
        .preferredColorScheme(.dark)
}

#Preview("SFSectionHeader: with a trailing action") {
    SFSectionHeader(title: "Continue studying") {
        Button("See all") {}
            .font(.sfFootnote.weight(.semibold))
            .foregroundStyle(ColorTokens.primary)
    }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
