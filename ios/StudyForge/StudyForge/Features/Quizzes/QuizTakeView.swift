//
//  QuizTakeView.swift
//  StudyForge
//
//  F04–F09, take a quiz: answer with immediate feedback, then a scorecard with per-topic bars and
//  an answer review.
//

import SwiftUI

struct QuizTakeView: View {

    @State private var viewModel: QuizTakeViewModel
    @State private var showsScore = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let store: any QuizStore
    private let clock = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(quiz: Quiz, store: any QuizStore) {
        self.store = store
        _viewModel = State(initialValue: QuizTakeViewModel(quiz: quiz, store: store))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                switch viewModel.phase {
                case .question, .feedback:
                    session
                        .transition(.opacity)
                case .scorecard:
                    scorecard
                        .transition(.scale(scale: 0.97).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(ColorTokens.surface)
            .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.phase == .scorecard)
            .navigationTitle(viewModel.phase == .scorecard ? viewModel.scorecardTitle : viewModel.takeTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonClose.string) { dismiss() }
                }
                if viewModel.phase != .scorecard {
                    ToolbarItem(placement: .primaryAction) {
                        Button(viewModel.submitTitle) { viewModel.requestSubmit() }
                    }
                }
            }
            .onReceive(clock) { _ in
                Task { await viewModel.tick() }
            }
            .alert(viewModel.submitConfirmTitle, isPresented: isConfirmingSubmit) {
                Button(L10n.commonCancel.string, role: .cancel) { viewModel.cancelSubmit() }
                Button(viewModel.submitTitle) { Task { await viewModel.confirmSubmit() } }
            } message: {
                Text(viewModel.submitConfirmBody)
            }
            .sensoryFeedback(trigger: viewModel.responses.count) { _, _ in
                guard viewModel.phase == .feedback else { return nil }
                return viewModel.lastResponseIsCorrect == true ? .success : .error
            }
        }
    }

    private var isConfirmingSubmit: Binding<Bool> {
        Binding(
            get: { viewModel.isConfirmingSubmit },
            set: { if !$0 { viewModel.cancelSubmit() } }
        )
    }

    // MARK: Question and feedback

    private var session: some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {
            header

            ScrollView {
                if let current = viewModel.currentQuestion {
                    VStack(alignment: .leading, spacing: Spacing.s5) {
                        questionCard(current)

                        VStack(spacing: Spacing.s2) {
                            ForEach(Array(current.options.enumerated()), id: \.offset) { index, option in
                                optionButton(index: index, text: option, question: current)
                            }
                        }

                        if viewModel.phase == .feedback {
                            feedbackPanel(current)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .id(current.id)
                    .transition(reduceMotion ? .opacity : .asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                }
            }
            .scrollIndicators(.hidden)

            footer
        }
        .padding(Layout.screenMargin)
        .frame(maxWidth: Layout.maxContentWidth)
        .frame(maxWidth: .infinity)
        .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.currentIndex)
        .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.phase)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s3) {
                Text(viewModel.progress)
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .contentTransition(.numericText())
                    .monospacedDigit()

                Spacer(minLength: Spacing.s2)

                if let time = viewModel.timeRemainingText {
                    timerChip(time)
                }

                if let current = viewModel.currentQuestion {
                    flagButton(current)
                }
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(ColorTokens.outline)
                    Capsule()
                        .fill(ColorTokens.primary)
                        .frame(width: geometry.size.width * progressFraction)
                }
            }
            .frame(height: 6)
            .accessibilityHidden(true)
        }
    }

    private var progressFraction: CGFloat {
        let total = max(viewModel.quiz.questions.count, 1)
        let done = viewModel.currentIndex + (viewModel.phase == .feedback ? 1 : 0)
        return CGFloat(min(done, total)) / CGFloat(total)
    }

    private func timerChip(_ time: String) -> some View {
        let total = Double((viewModel.quiz.timerMinutes ?? 1) * 60)
        let remaining = Double(viewModel.remainingSeconds ?? 0)
        let isLow = remaining <= 60
        let tint = isLow ? ColorTokens.error : ColorTokens.primary
        return HStack(spacing: Spacing.s1) {
            ZStack {
                Circle().stroke(tint.opacity(0.25), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: total == 0 ? 0 : remaining / total)
                    .stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 16, height: 16)

            Text(time)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(isLow ? ColorTokens.error : ColorTokens.textPrimary)
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
        }
        .padding(.horizontal, Spacing.s2)
        .padding(.vertical, Spacing.s1)
        .background(tint.opacity(0.12), in: Capsule())
        .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: viewModel.remainingSeconds)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.timeRemainingLabel ?? time)
    }

    private func flagButton(_ question: QuizQuestion) -> some View {
        Button {
            viewModel.toggleFlag(for: question)
        } label: {
            Image(systemName: viewModel.isFlagged(question) ? "flag.fill" : "flag")
                .font(.sfBody)
                .foregroundStyle(viewModel.isFlagged(question) ? ColorTokens.warning : ColorTokens.textSecondary)
                .symbolEffect(.bounce, value: viewModel.isFlagged(question))
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget, alignment: .trailing)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(viewModel.flagTitle(for: question))
    }

    private func questionCard(_ question: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Label(question.topic, systemImage: "tag.fill")
                .font(.sfCaption.weight(.semibold))
                .foregroundStyle(ColorTokens.secondaryText)
                .padding(.horizontal, Spacing.s2)
                .padding(.vertical, Spacing.s1)
                .background(ColorTokens.secondary.opacity(0.16), in: Capsule())

            Text(question.stem)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background {
            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                .fill(ColorTokens.surfaceVariant)
            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                .fill(LinearGradient(colors: [ColorTokens.primary.opacity(0.14), .clear], startPoint: .top, endPoint: .bottom))
        }
        .overlay(
            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                .strokeBorder(ColorTokens.primary.opacity(0.35))
        )
    }

    private enum OptionState {
        case neutral
        case correct
        case wrong
        case dimmed
    }

    private func optionState(_ index: Int, in question: QuizQuestion) -> OptionState {
        guard viewModel.phase == .feedback else { return .neutral }
        if index == question.correctOptionIndex { return .correct }
        if index == viewModel.selectedOption { return .wrong }
        return .dimmed
    }

    private func optionButton(index: Int, text: String, question: QuizQuestion) -> some View {
        let state = optionState(index, in: question)
        let tint: Color = switch state {
        case .neutral, .dimmed: ColorTokens.primary
        case .correct: ColorTokens.success
        case .wrong: ColorTokens.error
        }
        return Button {
            if viewModel.phase == .question { viewModel.select(index) }
        } label: {
            HStack(spacing: Spacing.s3) {
                Text(QuizCopy.optionLetter(index))
                    .font(.sfCallout.weight(.bold))
                    .foregroundStyle(state == .neutral || state == .dimmed ? ColorTokens.primary : .white)
                    .frame(width: 32, height: 32)
                    .background(
                        state == .neutral || state == .dimmed ? ColorTokens.primaryContainer : tint,
                        in: .circle
                    )

                Text(text)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)

                if state == .correct || state == .wrong {
                    Image(systemName: state == .correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.sfTitleS)
                        .foregroundStyle(tint)
                        .transition(.scale.combined(with: .opacity))
                        .accessibilityHidden(true)
                }
            }
            .padding(Spacing.s3)
            .frame(minHeight: Layout.minTouchTarget)
            .background(
                state == .correct || state == .wrong ? tint.opacity(0.14) : ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.l)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .strokeBorder(state == .correct || state == .wrong ? tint : ColorTokens.outline, lineWidth: state == .correct || state == .wrong ? 1.5 : 1)
            )
            .opacity(state == .dimmed ? 0.55 : 1)
            .contentShape(.rect)
        }
        .buttonStyle(QuizPressStyle(reduceMotion: reduceMotion))
        .disabled(viewModel.phase != .question)
        .accessibilityLabel("\(QuizCopy.optionLabel(index)), \(text)")
        .accessibilityAddTraits(state == .correct ? .isSelected : [])
    }

    private func feedbackPanel(_ question: QuizQuestion) -> some View {
        let isCorrect = viewModel.lastResponseIsCorrect == true
        let tint = isCorrect ? ColorTokens.success : ColorTokens.error
        return VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: isCorrect ? "checkmark.seal.fill" : "lightbulb.fill")
                    .font(.sfTitleS)
                    .symbolEffect(.bounce, value: viewModel.responses.count)
                Text(isCorrect ? viewModel.correctTitle : viewModel.incorrectTitle)
                    .font(.sfBodyEmph)
            }
            .foregroundStyle(isCorrect ? ColorTokens.successText : ColorTokens.error)

            if !question.explanation.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(QuizCopy.why)
                        .font(.sfCaption.weight(.semibold))
                        .foregroundStyle(ColorTokens.textSecondary)
                    Text(question.explanation)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Label(viewModel.citationLabel(for: question), systemImage: "quote.opening")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.onPrimaryContainer)
                .padding(.horizontal, Spacing.s2)
                .padding(.vertical, Spacing.s1)
                .background(ColorTokens.primaryContainer, in: .capsule)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(tint.opacity(0.10), in: .rect(cornerRadius: Radius.l))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .strokeBorder(tint.opacity(0.45))
        )
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var footer: some View {
        if viewModel.phase == .feedback {
            SFPrimaryButton(title: viewModel.isLastQuestion ? QuizCopy.finish : QuizCopy.next) {
                Task { await viewModel.next() }
            }
        } else {
            Button {
                Task { await viewModel.skip() }
            } label: {
                Label(QuizCopy.skip, systemImage: "forward.fill")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                            .strokeBorder(ColorTokens.outline)
                    )
                    .contentShape(.rect)
            }
            .buttonStyle(QuizPressStyle(reduceMotion: reduceMotion))
        }
    }

    // MARK: Scorecard

    private var scoreTint: Color {
        switch viewModel.scorePercent {
        case 80...: ColorTokens.success
        case 50..<80: ColorTokens.warning
        default: ColorTokens.error
        }
    }

    private var scorecard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                scoreRing
                    .frame(maxWidth: .infinity)
                    .padding(.top, Spacing.s4)

                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: Spacing.s2))
                    : AnyLayout(HStackLayout(spacing: Spacing.s2))
                layout {
                    statTile(value: viewModel.scoreText, label: viewModel.correctTitle, tint: ColorTokens.success, order: 0)
                    statTile(value: QuizCopy.duration(viewModel.durationSeconds ?? 0), label: QuizCopy.timeTaken, tint: ColorTokens.secondary, order: 1)
                    statTile(value: "\(viewModel.skippedCount)", label: QuizCopy.skipped, tint: ColorTokens.warning, order: 2)
                }

                if !viewModel.topicScores.isEmpty {
                    topicSection
                }

                weakCallout

                VStack(alignment: .leading, spacing: Spacing.s3) {
                    Text(viewModel.reviewAnswersTitle)
                        .font(.sfTitleS)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .accessibilityAddTraits(.isHeader)

                    ForEach(Array(viewModel.quiz.questions.enumerated()), id: \.element.id) { index, question in
                        reviewRow(question, number: index + 1)
                    }
                }

                SFPrimaryButton(title: QuizCopy.done) { dismiss() }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            showsScore = false
            withAnimation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion).delay(reduceMotion ? 0 : 0.15)) {
                showsScore = true
            }
        }
    }

    private var scoreRing: some View {
        ZStack {
            Circle()
                .stroke(scoreTint.opacity(0.18), lineWidth: 14)
            Circle()
                .trim(from: 0, to: showsScore ? Double(viewModel.scorePercent) / 100 : 0)
                .stroke(scoreTint, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: Spacing.s1) {
                Text("\(showsScore ? viewModel.scorePercent : 0)%")
                    .font(.sfDisplayL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(viewModel.scoreText)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .frame(width: 180, height: 180)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(viewModel.scorePercent)%, \(viewModel.scoreText)")
    }

    private func statTile(value: String, label: String, tint: Color, order: Int) -> some View {
        VStack(spacing: Spacing.s1) {
            Text(value)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)
                .monospacedDigit()
            Text(label)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 68)
        .padding(.vertical, Spacing.s2)
        .background(tint.opacity(0.12), in: .rect(cornerRadius: Radius.m))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                .strokeBorder(tint.opacity(0.45))
        )
        .opacity(showsScore ? 1 : 0)
        .offset(y: showsScore || reduceMotion ? 0 : 14)
        .animation(
            Motion.respecting(Motion.standard, reduceMotion: reduceMotion).delay(reduceMotion ? 0 : 0.2 + Double(order) * 0.08),
            value: showsScore
        )
        .accessibilityElement(children: .combine)
    }

    private func topicTint(_ fraction: Double) -> Color {
        switch fraction {
        case 0.8...: ColorTokens.success
        case Quiz.weakTopicThreshold..<0.8: ColorTokens.warning
        default: ColorTokens.error
        }
    }

    private var topicSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.topicHeading)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)
                .accessibilityAddTraits(.isHeader)

            ForEach(viewModel.topicScores, id: \.topic) { score in
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    HStack {
                        Text(score.topic)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                        Spacer(minLength: Spacing.s2)
                        Text("\(score.correct) / \(score.total)")
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(topicTint(score.fraction))
                            .monospacedDigit()
                    }
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(ColorTokens.outline)
                            Capsule()
                                .fill(topicTint(score.fraction))
                                .frame(width: geometry.size.width * (showsScore ? score.fraction : 0))
                        }
                    }
                    .frame(height: 8)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .animation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion).delay(reduceMotion ? 0 : 0.3), value: showsScore)
    }

    @ViewBuilder
    private var weakCallout: some View {
        if viewModel.weakTopics.isEmpty {
            Label(QuizCopy.weakNone, systemImage: "star.fill")
                .font(.sfCallout.weight(.semibold))
                .foregroundStyle(ColorTokens.successText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.s4)
                .background(ColorTokens.success.opacity(0.12), in: .rect(cornerRadius: Radius.l))
        } else {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                Label(QuizCopy.weakTitle, systemImage: "target")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.warningText)
                Text(QuizCopy.weakBody)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                    ForEach(viewModel.weakTopics, id: \.topic) { score in
                        Text("\(score.topic) · \(score.percent)%")
                            .font(.sfCaption.weight(.semibold))
                            .foregroundStyle(ColorTokens.warningText)
                            .padding(.horizontal, Spacing.s3)
                            .padding(.vertical, Spacing.s1)
                            .background(ColorTokens.warning.opacity(0.16), in: Capsule())
                    }
                }

                if let retake = viewModel.retakeWeakQuiz {
                    SFPrimaryButton(title: QuizCopy.retakeWeak) {
                        withAnimation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion)) {
                            viewModel = QuizTakeViewModel(quiz: retake, store: store)
                        }
                    }
                }
            }
            .padding(Spacing.s4)
            .background(ColorTokens.warning.opacity(0.10), in: .rect(cornerRadius: Radius.l))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .strokeBorder(ColorTokens.warning.opacity(0.45))
            )
        }
    }

    private func reviewRow(_ question: QuizQuestion, number: Int) -> some View {
        let response = viewModel.response(for: question)
        let selected = response?.selectedOptionIndex
        let isCorrect = response?.isCorrect == true
        let tint: Color = isCorrect ? ColorTokens.success : (selected == nil ? ColorTokens.warning : ColorTokens.error)
        return VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(alignment: .top, spacing: Spacing.s2) {
                Image(systemName: isCorrect ? "checkmark.circle.fill" : (selected == nil ? "minus.circle.fill" : "xmark.circle.fill"))
                    .font(.sfBodyEmph)
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
                Text("\(number). \(question.stem)")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let selected, question.options.indices.contains(selected), !isCorrect {
                answerLine(label: viewModel.yourAnswerTitle, text: question.options[selected], color: ColorTokens.error)
            } else if selected == nil {
                answerLine(label: viewModel.yourAnswerTitle, text: QuizCopy.notAnswered, color: ColorTokens.warningText)
            }

            answerLine(label: viewModel.correctAnswerTitle, text: question.options[question.correctOptionIndex], color: ColorTokens.successText)

            if !question.explanation.isEmpty {
                Text(question.explanation)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: Spacing.s2) {
                Label(question.topic, systemImage: "tag.fill")
                    .foregroundStyle(ColorTokens.secondaryText)
                Label(viewModel.citationLabel(for: question), systemImage: "quote.opening")
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
            }
            .font(.sfCaption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s3)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: Radius.m, bottomLeadingRadius: Radius.m)
                .fill(tint)
                .frame(width: 4)
        }
        .accessibilityElement(children: .combine)
    }

    private func answerLine(label: String, text: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
            Text(text)
                .font(.sfCallout.weight(.semibold))
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct QuizPressStyle: ButtonStyle {

    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.97 : 1))
            .animation(Motion.respecting(Motion.instant, reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

// MARK: - Previews

#Preview("F04 Take quiz") {
    QuizTakeView(
        quiz: Quiz(
            title: "Normalisation",
            questionType: .multipleChoice,
            questions: [
                QuizQuestion(
                    stem: "What is 3NF?",
                    options: ["No transitive dependencies", "Atomic values", "No partial dependencies", "No duplicates"],
                    correctOptionIndex: 0,
                    explanation: "3NF removes transitive dependencies.",
                    topic: "normalisation",
                    provenance: AIProvenance(materialId: "m", pageNumbers: [1], confidence: .high)
                ),
                QuizQuestion(
                    stem: "What is 1NF?",
                    options: ["Atomic values", "No transitive dependencies", "No partial dependencies", "No duplicates"],
                    correctOptionIndex: 0,
                    explanation: "1NF requires atomic values.",
                    topic: "normalisation",
                    provenance: AIProvenance(materialId: "m", pageNumbers: [1], confidence: .high)
                ),
            ]
        ),
        store: InMemoryQuizStore()
    )
}
