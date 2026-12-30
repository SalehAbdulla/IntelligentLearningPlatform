//
//  QuizListView.swift
//  StudyForge
//
//  F01 — `51_Quizzes_List_{M2}` (docs/03 §F, P0). Quiz history with score, source and a Retake
//  entry point.
//

import SwiftUI

struct QuizListView: View {

    @State private var viewModel: QuizListViewModel
    @State private var isCreating = false
    @State private var quizToTake: Quiz?
    @State private var pendingDeletion: Quiz?
    @State private var hasAppeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let materialStore: any MaterialStore
    private let quizStore: any QuizStore
    private let router: AIRouter

    @Environment(AppContainer.self) private var container: AppContainer?

    init(
        materialStore: any MaterialStore,
        quizStore: any QuizStore,
        router: AIRouter
    ) {
        self.materialStore = materialStore
        self.quizStore = quizStore
        self.router = router
        _viewModel = State(initialValue: QuizListViewModel(store: quizStore, materials: materialStore))
    }

    var body: some View {
        ZStack {
            if viewModel.isLoading && viewModel.quizzes.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            } else if viewModel.isEmpty {
                emptyState
            } else {
                quizList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { isCreating = true } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(L10n.quizNewQuiz.string)
            }
        }
        .sheet(isPresented: $isCreating, onDismiss: {
            Task { await viewModel.load() }
        }) {
            QuizGenerateView(
                initialMaterial: nil,
                materialStore: materialStore,
                quizStore: quizStore,
                router: router,
                ownerUid: container?.session?.id
            )
        }
        .sheet(item: $quizToTake, onDismiss: {
            Task { await viewModel.load() }
        }) { quiz in
            QuizTakeView(quiz: quiz, store: quizStore)
        }
        .confirmationDialog(
            QuizCopy.deleteTitle(pendingDeletion?.title ?? ""),
            isPresented: isConfirmingDeletion,
            titleVisibility: .visible,
            presenting: pendingDeletion
        ) { quiz in
            Button(QuizCopy.deleteConfirm, role: .destructive) {
                Task { await viewModel.delete(quiz) }
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        } message: { _ in
            Text(QuizCopy.deleteMessage)
        }
        .task { await viewModel.load() }
    }

    private var isConfirmingDeletion: Binding<Bool> {
        Binding(
            get: { pendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    pendingDeletion = nil
                }
            }
        )
    }

    private var quizList: some View {
        List {
            if let average = viewModel.averageScore {
                summaryCard(average: average)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: Spacing.s2, leading: Layout.screenMargin, bottom: Spacing.s2, trailing: Layout.screenMargin))
            }

            ForEach(Array(viewModel.quizzes.enumerated()), id: \.element.id) { index, quiz in
                row(quiz)
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared || reduceMotion ? 0 : 14)
                    .animation(
                        Motion.respecting(Motion.standard, reduceMotion: reduceMotion)
                            .delay(reduceMotion ? 0 : Double(min(index, 10)) * 0.05),
                        value: hasAppeared
                    )
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: Spacing.s1, leading: Layout.screenMargin, bottom: Spacing.s1, trailing: Layout.screenMargin))
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            pendingDeletion = quiz
                        } label: {
                            Label(L10n.commonDelete.string, systemImage: "trash")
                        }
                    }
                    .accessibilityAction(named: L10n.commonDelete.string) {
                        pendingDeletion = quiz
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .refreshable { await viewModel.load() }
        .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.quizzes.map(\.id))
        .onAppear { hasAppeared = true }
    }

    private func summaryCard(average: Int) -> some View {
        HStack(spacing: Spacing.s4) {
            scoreRing(percent: average, size: 56, lineWidth: 6)
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                Text(QuizCopy.questionCount(viewModel.quizzes.reduce(0) { $0 + $1.questions.count }))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.s4)
        .background {
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .fill(ColorTokens.surfaceVariant)
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .fill(LinearGradient(colors: [ColorTokens.primary.opacity(0.16), .clear], startPoint: .leading, endPoint: .trailing))
        }
        .overlay(
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .strokeBorder(ColorTokens.primary.opacity(0.35))
        )
        .accessibilityElement(children: .combine)
    }

    private func tint(for percent: Int) -> Color {
        switch percent {
        case 80...: ColorTokens.success
        case 50..<80: ColorTokens.warning
        default: ColorTokens.error
        }
    }

    private func scoreRing(percent: Int?, size: CGFloat, lineWidth: CGFloat) -> some View {
        let color = percent.map { tint(for: $0) } ?? ColorTokens.textTertiary
        return ZStack {
            Circle().stroke(color.opacity(0.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: hasAppeared ? Double(percent ?? 0) / 100 : 0)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion).delay(reduceMotion ? 0 : 0.2), value: hasAppeared)
            Text(percent.map { "\($0)%" } ?? "–")
                .font(.sfCaption.weight(.bold))
                .foregroundStyle(ColorTokens.textPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func row(_ quiz: Quiz) -> some View {
        let attempt = quiz.latestAttempt
        let missed = viewModel.missedTopics(quiz)
        return VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(alignment: .top, spacing: Spacing.s3) {
                scoreRing(percent: attempt?.scorePercent, size: 52, lineWidth: 5)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(quiz.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(2)

                    if let source = viewModel.sourceTitle(quiz) {
                        Label(source, systemImage: "doc.text")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .lineLimit(1)
                    }

                    HStack(spacing: Spacing.s3) {
                        Label(QuizCopy.questionCount(quiz.questions.count), systemImage: "list.number")
                        if let minutes = quiz.timerMinutes {
                            Label(L10n.quizMinutes.string(minutes), systemImage: "timer")
                        }
                        if let attempt {
                            Label(QuizCopy.relativeDate(attempt.createdAt), systemImage: "clock")
                        } else {
                            Label(QuizCopy.notTaken, systemImage: "sparkles")
                        }
                    }
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .labelStyle(.titleAndIcon)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !missed.isEmpty {
                SFChipFlow(spacing: Spacing.s1, lineSpacing: Spacing.s1) {
                    Text(QuizCopy.missed)
                        .font(.sfCaption.weight(.semibold))
                        .foregroundStyle(ColorTokens.textSecondary)
                    ForEach(missed, id: \.self) { topic in
                        Text(topic)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.error)
                            .lineLimit(1)
                            .padding(.horizontal, Spacing.s2)
                            .padding(.vertical, 2)
                            .background(ColorTokens.error.opacity(0.14), in: Capsule())
                    }
                }
            }

            Button { quizToTake = quiz } label: {
                Label(attempt == nil ? L10n.quizTakeTitle.string : viewModel.retakeTitle, systemImage: attempt == nil ? "play.fill" : "arrow.clockwise")
                    .font(.sfCallout.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                    .background(ColorTokens.primary, in: .rect(cornerRadius: Radius.m))
            }
            .buttonStyle(QuizPressStyle(reduceMotion: reduceMotion))
        }
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: Radius.l, bottomLeadingRadius: Radius.l)
                .fill(attempt.map { tint(for: $0.scorePercent) } ?? ColorTokens.primary)
                .frame(width: 4)
        }
        .overlay(
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .strokeBorder(ColorTokens.outline)
        )
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.s4) {
            Image(systemName: "checklist")
                .font(.sfDisplayL)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 88, height: 88)
                .background(ColorTokens.primaryContainer, in: .circle)
                .symbolEffect(.bounce, value: hasAppeared)
                .accessibilityHidden(true)
            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            SFPrimaryButton(title: L10n.quizNewQuiz.string) { isCreating = true }
        }
        .padding(Layout.screenMargin)
        .frame(maxWidth: Layout.maxContentWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { hasAppeared = true }
    }
}

// MARK: - Previews

#Preview("F01 Quizzes — empty") {
    NavigationStack {
        QuizListView(
            materialStore: InMemoryMaterialStore(seededWith: Material.samples),
            quizStore: InMemoryQuizStore(),
            router: AIRouter.standard(governor: AICostGovernor())
        )
    }
}
