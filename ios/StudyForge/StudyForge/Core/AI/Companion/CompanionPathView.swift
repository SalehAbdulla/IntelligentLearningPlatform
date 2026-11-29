import SwiftUI

struct CompanionPathView: View {

    @State private var model: CompanionPathModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var badgeSize: CGFloat = 32

    init(container: AppContainer) {
        let quizzes = container.quizzes
        let decks = container.decks
        _model = State(initialValue: CompanionPathModel(
            mastery: {
                await CompanionMastery.load(quizzes: quizzes, decks: decks)
            },
            plans: container.studyPlans
        ))
    }

    private func badgeFill(_ activity: StudyActivity) -> Color {
        switch activity {
        case .read: ColorTokens.primary
        case .flashcards: ColorTokens.secondary
        case .quiz: ColorTokens.success
        case .review: ColorTokens.warning
        }
    }

    private func badgeInk(_ activity: StudyActivity) -> Color {
        switch activity {
        case .read: CompanionInk.onPrimary
        case .flashcards, .quiz, .review: CompanionInk.onSuccess
        }
    }

    var body: some View {
        ZStack {
            SummaryBackdrop()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.s4) {
                        Text(model.isBuiltFromWeakTopics ? CompanionCopy.pathSubtitle : CompanionCopy.pathNoWeakTopics)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                        content
                    }
                    .padding(.horizontal, CompanionLayout.margin)
                    .padding(.bottom, Spacing.s6)
                    .frame(maxWidth: Layout.maxContentWidth)
                    .frame(maxWidth: .infinity)
                }
                .refreshable { await model.load() }

                if !model.steps.isEmpty {
                    VStack(spacing: Spacing.s2) {
                        if let error = model.error {
                            SFErrorBanner(error: error, onRecover: nil)
                        }
                        SFPrimaryButton(
                            title: model.added ? CompanionCopy.pathAdded : CompanionCopy.pathAddAll,
                            isLoading: model.isAdding,
                            isEnabled: !model.added
                        ) {
                            Task { await model.addAll() }
                        }
                        Text(CompanionCopy.pathTotal(model.totalMinutes))
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                    .padding(.horizontal, CompanionLayout.margin)
                    .padding(.vertical, Spacing.s3)
                }
            }
        }
        .navigationTitle(CompanionCopy.pathTitle)
        .navigationBarTitleDisplayMode(.large)
        .task { await model.load() }
        .sensoryFeedback(.success, trigger: model.added) { _, added in added }
    }

    private var stepLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s2))
            : AnyLayout(HStackLayout(spacing: Spacing.s3))
    }

    @ViewBuilder
    private var content: some View {
        if !model.hasLoaded {
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.s8)
        } else if model.isEmpty {
            Text(CompanionCopy.pathEmpty)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .padding(Spacing.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .summaryGlass(strong: true)
        } else {
            ForEach(model.steps) { item in
                stepLayout {
                    Text(item.number.formatted())
                        .font(.sfSubhead)
                        .foregroundStyle(badgeInk(item.step.activity))
                        .frame(width: badgeSize, height: badgeSize)
                        .background(badgeFill(item.step.activity), in: .rect(cornerRadius: Radius.s))
                    Image(systemName: item.step.activity.symbolName)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .accessibilityHidden(true)
                    Text(CompanionCopy.stepTitle(item.step))
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(CompanionCopy.minutes(item.step.minutes))
                        .font(.sfFootnote.weight(.semibold))
                        .foregroundStyle(ColorTokens.textSecondary)
                        .monospacedDigit()
                }
                .padding(Spacing.s4)
                .frame(minHeight: Layout.minTouchTarget + Spacing.s3)
                .summaryGlass(strong: true)
                .accessibilityElement(children: .combine)
            }
            if !model.weakTopics.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    CompanionSectionHeader(title: CompanionCopy.weakTopicsTitle)
                    ForEach(model.weakTopics, id: \.topic) { topic in
                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            HStack {
                                Text(topic.topic)
                                    .font(.sfFootnote)
                                    .foregroundStyle(ColorTokens.textPrimary)
                                Spacer()
                                Text(CompanionCopy.percent(Int((topic.mastery * 100).rounded())))
                                    .font(.sfFootnote.weight(.semibold))
                                    .foregroundStyle(ColorTokens.textPrimary)
                                    .monospacedDigit()
                            }
                            ProgressView(value: topic.mastery)
                                .tint(ColorTokens.error)
                                .accessibilityHidden(true)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}
