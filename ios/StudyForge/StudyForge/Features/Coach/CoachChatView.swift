//
//  CoachChatView.swift
//  StudyForge
//
//  H02 + H03 + H07 + H08, `74_Coach_Chat_Conversation`, `75_Coach_ExplainLevel_Toggle`,
//  `79_Coach_RateResponse` and `80_Coach_OnDeviceUnavailable_Fallback` (docs/03 §H).
//
//  WHY H08 IS RENDERED IN PLACE
//  ----------------------------
//  Frame 80 is a screen, but it is reached by a failure INSIDE this conversation, not by
//  navigation. Pushing a new screen would lose the question the student just typed; rendering the
//  fallback where the answer would have appeared keeps the composer on screen so they can carry on
//  offline or upgrade the engine without retyping.
//

import SwiftUI

struct CoachChatView: View {

    let container: AppContainer

    @State private var viewModel: CoachChatViewModel
    @State private var initialQuestion: String?
    @State private var selectedCitation: Citation?
    @State private var isRating = false
    @FocusState private var isComposerFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let bottomID = "coach-bottom"

    init(container: AppContainer, thread: CoachThread?, initialQuestion: String?) {
        self.container = container
        self.initialQuestion = initialQuestion
        _viewModel = State(initialValue: CoachChatViewModel(
            uid: container.session?.id ?? "",
            thread: thread ?? CoachThread(),
            service: container.coachService,
            store: container.coach,
            materials: container.materials
        ))
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    if let error = viewModel.error {
                        SFErrorBanner(error: error)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    if viewModel.isUnavailable {
                        CoachUnavailableView {
                            container.coachSettings.mode = .onDevice
                            Task { await viewModel.retryUnanswered() }
                        }
                            .transition(.scale(scale: 0.96).combined(with: .opacity))
                    }

                    if viewModel.isEmpty && !viewModel.isThinking {
                        emptyState
                    }

                    ForEach(viewModel.messages) { message in
                        bubble(message)
                            .transition(messageTransition(message))
                    }

                    if viewModel.isThinking {
                        TypingIndicator(label: viewModel.thinkingTitle)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    Color.clear
                        .frame(height: 1)
                        .id(bottomID)
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
                .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.messages.count)
                .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.isThinking)
                .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: viewModel.isUnavailable)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: viewModel.messages.count) { _, _ in
                scrollToBottom(proxy)
            }
            .onChange(of: viewModel.isThinking) { _, _ in
                scrollToBottom(proxy)
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { composer }
        .task { await viewModel.startIfNeeded(question: initialQuestion) }
        .sheet(item: $selectedCitation) { citation in
            CitationSheetView(citation: citation)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $isRating) {
            FeedbackSheetView { stars, reasons, comment in
                Task { await viewModel.rate(stars: stars, reasons: reasons, comment: comment) }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sensoryFeedback(.success, trigger: viewModel.messages.count) { old, new in
            new > old && viewModel.messages.last?.role == .coach
        }
        .onChange(of: viewModel.level) { _, _ in
            Task { await viewModel.reask() }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion)) {
            proxy.scrollTo(bottomID, anchor: .bottom)
        }
    }

    private func messageTransition(_ message: CoachMessage) -> AnyTransition {
        reduceMotion
            ? .opacity
            : .move(edge: message.role == .student ? .trailing : .leading).combined(with: .opacity)
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.s3) {
            Image(systemName: "sparkles")
                .font(.sfDisplayL)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(L10n.coachEmptyTitle.string)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)

            Text(L10n.coachEmptyBody.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.s10)
        .accessibilityElement(children: .combine)
    }

    // MARK: Message bubble (H02)

    @ViewBuilder
    private func bubble(_ message: CoachMessage) -> some View {
        if message.role == .student {
            HStack {
                Spacer(minLength: Spacing.s10)
                Text(message.text)
                    .font(.sfBody)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .padding(.horizontal, Spacing.s4)
                    .padding(.vertical, Spacing.s3)
                    .background(
                        ColorTokens.primary,
                        in: UnevenRoundedRectangle(
                            topLeadingRadius: Radius.l,
                            bottomLeadingRadius: Radius.l,
                            bottomTrailingRadius: Spacing.s1,
                            topTrailingRadius: Radius.l
                        )
                    )
            }
        } else {
            HStack(alignment: .top, spacing: Spacing.s2) {
                Image(systemName: message.isGrounded ? "sparkles" : "exclamationmark.triangle.fill")
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(message.isGrounded ? ColorTokens.secondary : ColorTokens.warning, in: .circle)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s2) {
                    Text(message.text)
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Spacing.s4)
                        .background(
                            ColorTokens.surfaceVariant,
                            in: UnevenRoundedRectangle(
                                topLeadingRadius: Spacing.s1,
                                bottomLeadingRadius: Radius.l,
                                bottomTrailingRadius: Radius.l,
                                topTrailingRadius: Radius.l
                            )
                        )
                        .overlay(
                            UnevenRoundedRectangle(
                                topLeadingRadius: Spacing.s1,
                                bottomLeadingRadius: Radius.l,
                                bottomTrailingRadius: Radius.l,
                                topTrailingRadius: Radius.l
                            )
                            .strokeBorder(message.isGrounded ? ColorTokens.outline : ColorTokens.warning.opacity(0.6))
                        )

                    coachFooter(message)
                }
            }
            .padding(.trailing, Spacing.s6)
        }
    }

    @ViewBuilder
    private func coachFooter(_ message: CoachMessage) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            if !message.isGrounded {
                SFBadge(
                    title: viewModel.ungroundedBadge,
                    systemImage: "exclamationmark.triangle.fill",
                    tint: ColorTokens.warningText
                )
            }

            if !message.citations.isEmpty {
                Text(viewModel.citationsLabel)
                    .font(.sfCaption.weight(.semibold))
                    .foregroundStyle(ColorTokens.textSecondary)

                // Citation chips (H02 → H04).
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.s2) {
                        ForEach(Array(message.citations.enumerated()), id: \.element.id) { index, citation in
                            Button {
                                selectedCitation = citation
                            } label: {
                                HStack(spacing: Spacing.s1) {
                                    Text("\(index + 1)")
                                        .font(.sfCaption.weight(.bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 18, height: 18)
                                        .background(relevanceTint(citation), in: .circle)
                                    Text(citationLabel(citation))
                                        .font(.sfCaption)
                                        .foregroundStyle(ColorTokens.onPrimaryContainer)
                                        .lineLimit(1)
                                }
                                .padding(.leading, Spacing.s1)
                                .padding(.trailing, Spacing.s3)
                                .padding(.vertical, Spacing.s1)
                                .frame(minHeight: 32)
                                .background(ColorTokens.primaryContainer, in: Capsule())
                            }
                            .buttonStyle(CoachPressStyle(reduceMotion: reduceMotion))
                            .accessibilityLabel(citationLabel(citation))
                            .accessibilityValue(viewModel.relevanceLabel(citation))
                        }
                    }
                }
            }

            HStack(spacing: Spacing.s3) {
                if let engine = viewModel.engineLabel(message) {
                    Label(engine, systemImage: "cpu")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                }

                Spacer(minLength: 0)

                if viewModel.hasRated(message) {
                    Label(viewModel.thanksTitle, systemImage: "checkmark.circle.fill")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.successText)
                        .transition(.opacity)
                } else {
                    Button {
                        viewModel.ratingMessage = message
                        isRating = true
                    } label: {
                        Label(viewModel.helpfulTitle, systemImage: "hand.thumbsup")
                            .font(.sfCaption.weight(.semibold))
                            .foregroundStyle(ColorTokens.primary)
                            .frame(minHeight: Layout.minTouchTarget)
                    }
                    .buttonStyle(CoachPressStyle(reduceMotion: reduceMotion))
                }
            }
            .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: viewModel.hasRated(message))
        }
    }

    private func citationLabel(_ citation: Citation) -> String {
        [citation.materialTitle, citation.pageLabel].compactMap { $0 }.joined(separator: " · ")
    }

    private func relevanceTint(_ citation: Citation) -> Color {
        switch citation.score {
        case 0.7...: ColorTokens.success
        case 0.4..<0.7: ColorTokens.warning
        default: ColorTokens.textTertiary
        }
    }

    // MARK: Composer (H03)

    private var composer: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            // The depth control re-asks the last question at a new level (H03). The question is
            // unchanged; only the depth of the answer is.
            Picker(viewModel.levelLabel, selection: $viewModel.level) {
                ForEach(viewModel.levels, id: \.self) { level in
                    Text(viewModel.levelName(level)).tag(level)
                }
            }
            .pickerStyle(.segmented)
            .disabled(viewModel.isThinking)

            HStack(alignment: .bottom, spacing: Spacing.s2) {
                TextField(viewModel.placeholder, text: $viewModel.draft, axis: .vertical)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1...5)
                    .submitLabel(.send)
                    .focused($isComposerFocused)
                    .onSubmit { Task { await viewModel.send() } }
                    .padding(.horizontal, Spacing.s4)
                    .padding(.vertical, Spacing.s3)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.xl))
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                            .strokeBorder(isComposerFocused ? ColorTokens.primary : ColorTokens.outline, lineWidth: isComposerFocused ? 1.5 : 1)
                    )
                    .accessibilityLabel(viewModel.title)

                Button {
                    Task { await viewModel.send() }
                } label: {
                    Image(systemName: viewModel.isThinking ? "ellipsis" : "arrow.up")
                        .font(.sfBodyEmph)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(viewModel.canSend ? ColorTokens.primary : ColorTokens.textTertiary, in: .circle)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(CoachPressStyle(reduceMotion: reduceMotion))
                .disabled(!viewModel.canSend)
                .accessibilityLabel(viewModel.sendTitle)
            }
            .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: isComposerFocused)
            .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: viewModel.canSend)
        }
        .padding(.horizontal, Layout.screenMargin)
        .padding(.vertical, Spacing.s3)
        .background(.bar)
    }
}

private struct TypingIndicator: View {

    let label: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.s2) {
            Image(systemName: "sparkles")
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(ColorTokens.secondary, in: .circle)
                .accessibilityHidden(true)

            HStack(spacing: Spacing.s3) {
                TimelineView(.animation(minimumInterval: 0.15, paused: reduceMotion)) { context in
                    let phase = Int(context.date.timeIntervalSinceReferenceDate / 0.3) % 3
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { dot in
                            Circle()
                                .fill(ColorTokens.primary)
                                .frame(width: 7, height: 7)
                                .opacity(reduceMotion || dot == phase ? 1 : 0.35)
                                .scaleEffect(reduceMotion || dot != phase ? 1 : 1.25)
                        }
                    }
                }
                .accessibilityHidden(true)

                Text(label)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .padding(.horizontal, Spacing.s4)
            .padding(.vertical, Spacing.s3)
            .background(ColorTokens.surfaceVariant, in: Capsule())
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - H08 Graceful degradation

/// Frame 80, what the student sees when no engine could answer.
struct CoachUnavailableView: View {

    /// Switches the companion to answering on this device and asks again.
    let onAnswerOnDevice: () -> Void

    /// The fallback is dismissible, because a screen that cannot be
    /// closed turns a degradation into a dead end.
    @State private var dismissed = false

    var body: some View {
        if !dismissed {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                HStack(spacing: Spacing.s3) {
                    Image(systemName: "cpu")
                        .font(.sfTitleS)
                        .foregroundStyle(ColorTokens.warningText)
                        .frame(width: 44, height: 44)
                        .background(ColorTokens.warning.opacity(0.18), in: .circle)
                        .accessibilityHidden(true)

                    Text(L10n.coachUnavailableTitle.string)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(L10n.coachUnavailableBody.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Label {
                    Text(L10n.coachOnDevicePrivacyNote.string)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(ColorTokens.successText)
                }
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .padding(Spacing.s3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ColorTokens.success.opacity(0.1), in: .rect(cornerRadius: Radius.m))

                // Only an online failure lands here: on-device mode always has the passages to show.
                SFPrimaryButton(title: L10n.coachUseOnDevice.string) {
                    dismissed = true
                    onAnswerOnDevice()
                }

                Button(L10n.commonCancel.string) { dismissed = true }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .strokeBorder(ColorTokens.warning.opacity(0.5))
            )
        }
    }
}

// MARK: - H07 Feedback sheet

/// Frame 79, the rating sheet. Stars for the score, chips for the reason.
struct FeedbackSheetView: View {

    let onSubmit: (Int, [FeedbackReason], String?) -> Void

    @State private var stars = 5
    @State private var reasons: Set<FeedbackReason> = []
    @State private var comment = ""

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    VStack(alignment: .leading, spacing: Spacing.s3) {
                        Text(L10n.coachFeedbackHelpful.string)
                            .font(.sfSubhead)
                            .foregroundStyle(ColorTokens.textSecondary)

                        HStack(spacing: Spacing.s1) {
                            ForEach(1...5, id: \.self) { value in
                                Button {
                                    stars = value
                                } label: {
                                    Image(systemName: value <= stars ? "star.fill" : "star")
                                        .font(.sfTitleM)
                                        .foregroundStyle(value <= stars ? ColorTokens.accentGold : ColorTokens.textTertiary)
                                        .scaleEffect(value == stars && !reduceMotion ? 1.15 : 1)
                                        .symbolEffect(.bounce, value: stars == value)
                                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(Text("\(value)"))
                                .accessibilityAddTraits(value == stars ? [.isButton, .isSelected] : .isButton)
                            }
                        }
                        .animation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion), value: stars)
                        .sensoryFeedback(.selection, trigger: stars)
                    }

                    if stars < 5 {
                        VStack(alignment: .leading, spacing: Spacing.s3) {
                            Text(L10n.coachFeedbackReasons.string)
                                .font(.sfSubhead)
                                .foregroundStyle(ColorTokens.textSecondary)

                            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                                ForEach(FeedbackReason.allCases) { reason in
                                    reasonChip(reason)
                                }
                            }
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    SFTextField(
                        label: L10n.coachFeedbackCommentLabel.string,
                        text: $comment,
                        autocorrectionDisabled: false
                    )

                    SFPrimaryButton(title: L10n.coachFeedbackSubmit.string) {
                        onSubmit(stars, stars < 5 ? Array(reasons) : [], comment.isEmpty ? nil : comment)
                        dismiss()
                    }
                }
                .padding(Layout.screenMargin)
                .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: stars < 5)
            }
            .background(ColorTokens.surface)
            .navigationTitle(L10n.coachFeedbackTitle.string)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { dismiss() }
                }
            }
        }
    }

    private func reasonChip(_ reason: FeedbackReason) -> some View {
        let isOn = reasons.contains(reason)
        return Button {
            if isOn {
                reasons.remove(reason)
            } else {
                reasons.insert(reason)
            }
        } label: {
            Label(reasonName(reason), systemImage: reason.symbolName)
                .font(.sfCallout.weight(isOn ? .semibold : .regular))
                .foregroundStyle(isOn ? ColorTokens.onPrimaryContainer : ColorTokens.textPrimary)
                .padding(.horizontal, Spacing.s3)
                .padding(.vertical, Spacing.s2)
                .frame(minHeight: Layout.minTouchTarget)
                .background(isOn ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant, in: Capsule())
                .overlay(Capsule().strokeBorder(isOn ? ColorTokens.primary : ColorTokens.outline))
        }
        .buttonStyle(CoachPressStyle(reduceMotion: reduceMotion))
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: isOn)
    }

    private func reasonName(_ reason: FeedbackReason) -> String {
        switch reason {
        case .wrong: L10n.coachReasonWrong.string
        case .tooLong: L10n.coachReasonTooLong.string
        case .offTopic: L10n.coachReasonOffTopic.string
        case .notHelpful: L10n.coachReasonNotHelpful.string
        }
    }
}

// MARK: - Previews

#Preview("H02 Coach chat") {
    NavigationStack {
        CoachChatView(container: .previewing(), thread: nil, initialQuestion: nil)
    }
}
