import SwiftUI

struct SummarySavedList: View {

    let summaries: [Summary]
    let isLoading: Bool
    let loadFailed: Bool
    let onOpen: (Summary) -> Void
    let onRetry: () -> Void

    var body: some View {
        if !summaries.isEmpty || loadFailed {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(SummaryCopy.savedHeading)
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .accessibilityAddTraits(.isHeader)

                if loadFailed {
                    failureRow
                }

                ForEach(summaries) { saved in
                    row(saved)
                }
            }
        }
    }

    private var failureRow: some View {
        HStack(spacing: Spacing.s3) {
            Label(SummaryCopy.savedLoadFailed, systemImage: "exclamationmark.triangle.fill")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.warningText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(L10n.commonRetry.string, action: onRetry)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.primary)
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                .disabled(isLoading)
        }
        .padding(.horizontal, Spacing.s3)
        .padding(.vertical, Spacing.s1)
        .summaryGlass()
    }

    private func row(_ saved: Summary) -> some View {
        Button {
            onOpen(saved)
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: "doc.text.fill")
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(saved.title)
                        .font(.sfCallout.weight(.semibold))
                        .foregroundStyle(ColorTokens.textPrimary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                    Text(subtitle(for: saved))
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.forward")
                    .font(.sfCaption.weight(.semibold))
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.s3)
            .padding(.vertical, Spacing.s2)
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .summaryGlass()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(SummaryCopy.savedOpenHint)
    }

    private func subtitle(for saved: Summary) -> String {
        let date = saved.createdAt.formatted(date: .abbreviated, time: .omitted)
        return SummaryCopy.savedRow(settings: saved.settingsLine, date: date)
    }
}
