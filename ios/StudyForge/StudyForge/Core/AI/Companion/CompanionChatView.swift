import SwiftUI
import UIKit

struct CompanionChatView: View {

    let container: AppContainer
    let firstQuestion: String?

    @State private var model: CompanionChatModel
    @State private var openCitation: Citation?
    @State private var ratingMessage: CoachMessage?
    @State private var copiedId: String?
    @State private var didStart = false
    @FocusState private var isDraftFocused: Bool

    init(container: AppContainer, engine: CompanionEngine, thread: CoachThread, firstQuestion: String?) {
        self.container = container
        self.firstQuestion = firstQuestion
        _model = State(initialValue: CompanionChatModel(
            thread: thread,
            engine: engine,
            store: container.coach,
            notes: FileCompanionNoteStore.shared
        ))
    }

    var body: some View {
        ZStack {
            SummaryBackdrop()
            if model.needsFallbackChoice {
                CompanionFallbackView { choice in
                    model.choose(choice)
                    startIfNeeded()
                }
            } else {
                VStack(spacing: 0) {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: Spacing.s4) {
                                ForEach(model.messages) { message in
                                    bubble(message)
                                        .id(message.id)
                                }
                                if model.isThinking {
                                    HStack(spacing: Spacing.s2) {
                                        ProgressView()
                                        Text(CompanionCopy.thinking)
                                            .font(.sfFootnote)
                                            .foregroundStyle(ColorTokens.textSecondary)
                                    }
                                    .id("thinking")
                                }
                                if let error = model.error {
                                    SFErrorBanner(error: error, onRecover: nil)
                                }
                            }
                            .padding(.horizontal, CompanionLayout.margin)
                            .padding(.vertical, Spacing.s4)
                            .frame(maxWidth: Layout.maxContentWidth)
                            .frame(maxWidth: .infinity)
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .onChange(of: model.messages.count) {
                            withAnimation { proxy.scrollTo(model.messages.last?.id ?? "thinking", anchor: .bottom) }
                        }
                    }
                    footer
                }
            }
        }
        .navigationTitle(model.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if !model.messages.isEmpty {
                    CompanionGroundedBadge(isGrounded: model.isGrounded)
                }
            }
        }
        .onAppear(perform: startIfNeeded)
        .sheet(item: $openCitation) { citation in
            CompanionSourceSheet(citation: citation, materials: container.materials)
        }
        .sheet(item: $ratingMessage) { message in
            CompanionRatingSheet { rating, reasons, comment in
                await model.submitRating(message, rating: rating, reasons: reasons, comment: comment)
            }
        }
        .sensoryFeedback(.success, trigger: model.savedIds.count)
        .sensoryFeedback(.success, trigger: copiedId) { _, new in new != nil }
        .onChange(of: model.latestAnswerId) { _, id in
            guard let id, let answer = model.messages.first(where: { $0.id == id }) else { return }
            AccessibilityNotification.Announcement(answer.text).post()
        }
    }

    private func startIfNeeded() {
        guard !didStart, !model.needsFallbackChoice else { return }
        didStart = true
        if let firstQuestion, model.messages.isEmpty {
            Task { await model.send(firstQuestion) }
        }
    }

    @ViewBuilder
    private func bubble(_ message: CoachMessage) -> some View {
        if message.role == .student {
            HStack {
                Spacer(minLength: Spacing.s10)
                Text(verbatim: message.text)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .padding(Spacing.s3)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: 18))
                    .textSelection(.enabled)
            }
        } else {
            answerBubble(message)
        }
    }

    private func answerBubble(_ message: CoachMessage) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            if model.rerenderingId == message.id {
                ProgressView().frame(maxWidth: .infinity, alignment: .leading)
            } else {
                CompanionTypewriter(text: message.text, animates: message.id == model.latestAnswerId)
            }

            if !message.citations.isEmpty {
                SFChipFlow(spacing: Spacing.s2) {
                    ForEach(message.citations) { citation in
                        CompanionCitationChip(citation: citation) { openCitation = citation }
                    }
                }
            } else if !message.isGrounded {
                Label(CompanionCopy.noSourceHint, systemImage: "exclamationmark.triangle")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.warningText)
            }

            if message.isGrounded {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(CompanionCopy.sameAnswerAnyDepth)
                        .font(.sfCaption.weight(.semibold))
                        .foregroundStyle(ColorTokens.textSecondary)
                    CompanionLevelPicker(
                        level: Binding(
                            get: { message.level },
                            set: { newLevel in Task { await model.rerender(message, at: newLevel) } }
                        ),
                        isDisabled: model.rerenderingId != nil || model.isThinking
                    )
                }
            }

            HStack(spacing: Spacing.s1) {
                actionButton(
                    model.ratedIds.contains(message.id) ? "hand.thumbsup.fill" : "hand.thumbsup",
                    label: CompanionCopy.helpful
                ) {
                    Task { await model.rateHelpful(message) }
                }
                .disabled(model.ratedIds.contains(message.id))
                actionButton("hand.thumbsdown", label: CompanionCopy.notHelpful) {
                    ratingMessage = message
                }
                .disabled(model.ratedIds.contains(message.id))
                actionButton(copiedId == message.id ? "checkmark" : "doc.on.doc", label: CompanionCopy.copy) {
                    UIPasteboard.general.string = message.text
                    copiedId = message.id
                    AccessibilityNotification.Announcement(CompanionCopy.copied).post()
                }
                if message.isGrounded {
                    actionButton(model.savedIds.contains(message.id) ? "bookmark.fill" : "bookmark", label: CompanionCopy.saveNote) {
                        Task { await model.saveNote(message) }
                    }
                    .disabled(model.savedIds.contains(message.id))
                }
                Spacer(minLength: 0)
                if let tier = message.engineTier {
                    Text(CompanionCopy.engineLabel(tier))
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                }
            }
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .summaryGlass(cornerRadius: 18, strong: true)
    }

    private func actionButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var footer: some View {
        VStack(spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                TextField(CompanionCopy.followUpPlaceholder, text: $model.draft, axis: .vertical)
                    .font(.sfCallout)
                    .lineLimit(1...4)
                    .focused($isDraftFocused)
                    .submitLabel(.send)
                    .onSubmit(send)
                    .onChange(of: model.draft) { model.limitDraft() }
                    .padding(.horizontal, Spacing.s4)
                    .padding(.vertical, Spacing.s3)
                    .background(SummaryGlass.fill.opacity(0.8), in: .rect(cornerRadius: 22))
                CompanionSendButton(isEnabled: model.canSend, action: send)
            }
            Text(CompanionCopy.disclaimer)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
        }
        .padding(.horizontal, CompanionLayout.margin)
        .padding(.vertical, Spacing.s3)
        .background(.ultraThinMaterial)
    }

    private func send() {
        guard model.canSend else { return }
        isDraftFocused = false
        Task { await model.send() }
    }
}
