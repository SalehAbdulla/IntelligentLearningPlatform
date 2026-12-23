import SwiftUI

struct SummaryGeneratingView: View {

    let viewModel: SummaryScreensViewModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var dotSize: CGFloat = 12
    @State private var isPulsing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(SummaryCopy.generatingHeading)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .padding(.top, Spacing.s12)

                    engineStrip
                        .padding(.bottom, Spacing.s3)

                    ForEach(0..<5, id: \.self) { _ in
                        SummarySkeletonCard()
                            .opacity(isPulsing ? 0.55 : 1)
                    }

                    HStack(spacing: Spacing.s2) {
                        ForEach(0..<3, id: \.self) { index in
                            Circle()
                                .fill(ColorTokens.primary)
                                .frame(width: dotSize, height: dotSize)
                                .scaleEffect(isPulsing ? 0.6 : 1)
                                .animation(
                                    reduceMotion ? nil : Animation.easeInOut(duration: 0.6).repeatForever().delay(Double(index) * 0.2),
                                    value: isPulsing
                                )
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, Spacing.s5)
                }
                .padding(.horizontal, Layout.screenMargin + Spacing.s3)
            }
            .scrollDisabled(true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(SummaryCopy.generatingAccessibility(engine: "\(viewModel.engine.badgeTitle), \(viewModel.settingsLine)"))
            .accessibilityAddTraits(.updatesFrequently)

            Button(L10n.commonCancel.string) {
                viewModel.cancelGeneration()
                AccessibilityNotification.Announcement(SummaryCopy.cancelledAnnouncement).post()
            }
            .buttonStyle(SummarySecondaryButtonStyle(outlined: true))
            .padding(.horizontal, Layout.screenMargin + Spacing.s3)
            .padding(.bottom, Spacing.s6)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
    }

    private var engineStrip: some View {
        let isLarge = dynamicTypeSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s1))
            : AnyLayout(HStackLayout(spacing: Spacing.s2))
        return layout {
            Label(viewModel.engine.badgeTitle, systemImage: viewModel.engine.symbolName)
                .font(.sfFootnote.weight(.semibold))
            if !isLarge {
                Spacer(minLength: Spacing.s2)
            }
            Text(viewModel.settingsLine)
                .font(.sfCaption)
                .lineLimit(isLarge ? nil : 1)
        }
        .foregroundStyle(ColorTokens.onPrimaryContainer)
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, Spacing.s1)
        .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
        .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
    }
}
