import SwiftUI

struct CompanionFallbackView: View {

    let onChoose: (CompanionEngineChoice) -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var iconSize: CGFloat = 44

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s5) {
                Image(systemName: "cpu")
                    .font(.system(size: iconSize))
                    .foregroundStyle(ColorTokens.warning)
                    .accessibilityHidden(true)
                    .padding(.top, Spacing.s8)
                Text(CompanionCopy.fallbackTitle)
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(CompanionCopy.fallbackHeadline)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textPrimary)
                Text(CompanionCopy.fallbackBody)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                choice(
                    title: CompanionCopy.useCloud,
                    detail: CompanionCopy.useCloudDetail,
                    badge: CompanionCopy.recommended,
                    symbol: "icloud",
                    isPrimary: true
                ) { onChoose(.cloud) }
                choice(
                    title: CompanionCopy.continueOffline,
                    detail: CompanionCopy.continueOfflineDetail,
                    badge: nil,
                    symbol: "wifi.slash",
                    isPrimary: false
                ) { onChoose(.offline) }
                Text(CompanionCopy.fallbackFooter)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .padding(.horizontal, CompanionLayout.margin)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func choice(title: String, detail: String, badge: String?, symbol: String, isPrimary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Spacing.s3) {
                Capsule()
                    .fill(ColorTokens.success)
                    .frame(width: 4)
                    .accessibilityHidden(true)
                Image(systemName: symbol)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Text(detail)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                Spacer(minLength: 0)
                if let badge {
                    Text(badge)
                        .font(.sfCaption.weight(.semibold))
                        .foregroundStyle(ColorTokens.onPrimaryContainer)
                        .padding(.horizontal, Spacing.s3)
                        .frame(minHeight: 24)
                        .background(ColorTokens.primaryContainer, in: .capsule)
                }
            }
            .padding(Spacing.s3)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .summaryGlass(strong: isPrimary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
