import SwiftUI

struct CompanionPathView: View {

    @State private var model: CompanionPathModel

    init(container: AppContainer) {
        let quizzes = container.quizzes
        _model = State(initialValue: CompanionPathModel(
            mastery: {
                await CompanionMastery.load(
                    quizzes: quizzes,
                    quizLog: FileQuizAttemptLog.shared,
                    reviewLog: FileFlashcardReviewLog.shared
                )
            },
            plans: container.studyPlans
        ))
    }

    var body: some View {
        ZStack {
            SummaryBackdrop()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.s4) {
                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            Text(CompanionCopy.pathTitle)
                                .font(.sfTitleL)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .accessibilityAddTraits(.isHeader)
                            Text(model.isBuiltFromWeakTopics ? CompanionCopy.pathSubtitle : CompanionCopy.pathNoWeakTopics)
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textSecondary)
                        }
                        .padding(.top, Spacing.s4)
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
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.load() }
        .sensoryFeedback(.success, trigger: model.added) { _, added in added }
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
                HStack(spacing: Spacing.s3) {
                    Text(item.number.formatted())
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.onError)
                        .frame(width: 32, height: 32)
                        .background(ColorTokens.primary, in: .circle)
                    Image(systemName: item.step.activity.symbolName)
                        .foregroundStyle(ColorTokens.primary)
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
                    TutorSectionHeader(title: CompanionCopy.weakTopicsTitle)
                    ForEach(model.weakTopics, id: \.topic) { topic in
                        HStack {
                            Text(topic.topic)
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textPrimary)
                            Spacer()
                            ProgressView(value: topic.mastery)
                                .tint(ColorTokens.error)
                                .frame(width: 100)
                            Text(CompanionCopy.percent(Int((topic.mastery * 100).rounded())))
                                .font(.sfFootnote.weight(.semibold))
                                .foregroundStyle(ColorTokens.textPrimary)
                                .monospacedDigit()
                                .frame(width: 44, alignment: .trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}
