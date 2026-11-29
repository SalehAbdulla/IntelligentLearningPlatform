import SwiftUI

struct CompanionVoiceQuizView: View {

    @State private var model: CompanionVoiceQuizModel
    @State private var speaker: CompanionSpeaker
    @FocusState private var isAnswerFocused: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var waveSize: CGFloat = 72

    init(container: AppContainer) {
        let speaker = CompanionSpeaker()
        _speaker = State(initialValue: speaker)
        _model = State(initialValue: CompanionVoiceQuizModel(quizzes: container.quizzes, speak: { speaker.speak($0) }))
    }

    var body: some View {
        ZStack {
            SummaryBackdrop()
            ScrollView {
                VStack(spacing: Spacing.s5) {
                    Text(CompanionCopy.voiceSubtitle)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                    content
                }
                .padding(.horizontal, CompanionLayout.margin)
                .padding(.bottom, Spacing.s6)
                .frame(maxWidth: Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle(CompanionCopy.voiceTitle)
        .navigationBarTitleDisplayMode(.large)
        .task { await model.load() }
        .onDisappear { speaker.stop() }
    }

    @ViewBuilder
    private var content: some View {
        if !model.hasLoaded {
            ProgressView()
        } else if model.isEmpty {
            Text(CompanionCopy.voiceEmpty)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .padding(Spacing.s4)
                .summaryGlass(strong: true)
        } else {
            switch model.phase {
            case .idle:
                SFPrimaryButton(title: CompanionCopy.voiceStart) { model.start() }
            case .finished:
                VStack(spacing: Spacing.s3) {
                    Text(model.scoreText)
                        .font(.sfDisplayL)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .monospacedDigit()
                    Text(CompanionCopy.voiceDone)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                    SFPrimaryButton(title: CompanionCopy.voiceAgain) { model.start() }
                }
            case .asking, .feedback:
                session
            }
        }
    }

    private var session: some View {
        VStack(spacing: Spacing.s4) {
            Text(model.progressText)
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.textSecondary)
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: waveSize))
                .foregroundStyle(ColorTokens.primary)
                .symbolEffect(.variableColor.iterative, isActive: model.phase == .asking)
                .accessibilityHidden(true)
            if let current = model.current {
                Text(verbatim: CompanionLayout.quoted(current.prompt))
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .multilineTextAlignment(.center)
                    .padding(Spacing.s4)
                    .frame(maxWidth: .infinity)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
            }
            if case .feedback(let credit) = model.phase {
                Label(model.lastSpoken, systemImage: credit == .full ? "checkmark.circle.fill" : credit == .half ? "circle.lefthalf.filled" : "xmark.circle.fill")
                    .font(.sfCallout)
                    .foregroundStyle(credit == .full ? ColorTokens.successText : credit == .half ? ColorTokens.warningText : ColorTokens.error)
                    .multilineTextAlignment(.center)
            }
            HStack(spacing: Spacing.s2) {
                TextField(model.phase == .asking ? CompanionCopy.voiceAnswerPlaceholder : CompanionCopy.voiceCommandPlaceholder, text: $model.transcript, axis: .vertical)
                    .font(.sfCallout)
                    .lineLimit(1...3)
                    .focused($isAnswerFocused)
                    .submitLabel(.send)
                    .onSubmit(model.submit)
                    .padding(.horizontal, Spacing.s4)
                    .padding(.vertical, Spacing.s3)
                    .background(SummaryGlass.fill.opacity(0.8), in: .rect(cornerRadius: 22))
                CompanionSendButton(isEnabled: !model.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, action: model.submit)
            }
            Text(CompanionCopy.voiceHint)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.s3) { controls }
                VStack(spacing: Spacing.s2) { controls }
            }
        }
    }

    @ViewBuilder
    private var controls: some View {
        Button(CompanionCopy.voiceRepeat) { model.handle(.repeatQuestion) }
            .buttonStyle(SummarySecondaryButtonStyle(outlined: true))
        Button(CompanionCopy.voiceNext) { model.handle(.next) }
            .buttonStyle(SummarySecondaryButtonStyle(outlined: true))
        Button(CompanionCopy.voiceStop, role: .destructive) { model.stop() }
            .buttonStyle(CompanionStopButtonStyle())
    }
}
