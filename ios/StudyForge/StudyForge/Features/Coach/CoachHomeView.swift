//
//  CoachHomeView.swift
//  StudyForge
//
//  H01, `73_Coach_Home_{M2}` (docs/03 §H, P0). Suggestions, the library-scope chip, the ask bar
//  and the student's conversations.
//

import SwiftUI

// Accessibility: the header reads as one element (subtitle and the scope chip) and the empty state is
// announced as one statement. Each suggestion is already a button whose label is its own text.

struct CoachHomeView: View {

    let container: AppContainer

    @State private var viewModel: CoachHomeViewModel
    @State private var askedQuestion: String?
    @State private var showingChat = false
    @State private var pendingDeletion: CoachThread?
    @State private var hasAppeared = false
    @FocusState private var isAskFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(initialValue: CoachHomeViewModel(
            store: container.coach,
            materials: container.materials,
            service: container.coachService
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                header
                askBar
                suggestionList
                pathLink
                threadList
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await viewModel.load() }
        .task { await viewModel.load() }
        .onAppear {
            withAnimation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion)) {
                hasAppeared = true
            }
        }
        .navigationDestination(isPresented: $showingChat) {
            CoachChatView(container: container, thread: nil, initialQuestion: askedQuestion)
        }
        .confirmationDialog(
            pendingDeletion?.title ?? "",
            isPresented: isConfirmingDeletion,
            titleVisibility: .visible,
            presenting: pendingDeletion
        ) { thread in
            Button(L10n.commonDelete.string, role: .destructive) {
                Task { await viewModel.delete(thread) }
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        }
        .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.threads.map(\.id))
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

    // MARK: Header

    private var header: some View {
        HStack(alignment: .top, spacing: Spacing.s4) {
            Image(systemName: "sparkles")
                .font(.sfTitleM)
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(
                    LinearGradient(
                        colors: [ColorTokens.primary, ColorTokens.secondary],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: .rect(cornerRadius: Radius.l)
                )
                .shadow(color: ColorTokens.primary.opacity(0.35), radius: 12, y: 6)
                .symbolEffect(.bounce, value: hasAppeared)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(viewModel.subtitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                // The scope chip: which materials are searchable. Shown rather than implied, because
                // "why didn't it find my PDF?" is answered by this one line.
                Label(viewModel.scopeLabel, systemImage: viewModel.hasLibrary ? "books.vertical.fill" : "books.vertical")
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .padding(.horizontal, Spacing.s3)
                    .padding(.vertical, Spacing.s2)
                    .background(ColorTokens.primaryContainer, in: Capsule())
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Ask bar

    private var askBar: some View {
        HStack(spacing: Spacing.s2) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)

            TextField(viewModel.askPlaceholder, text: $viewModel.askText, axis: .vertical)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)
                .lineLimit(1...4)
                .submitLabel(.send)
                .focused($isAskFocused)
                .onSubmit { ask() }
                .accessibilityLabel(viewModel.title)

            Button {
                ask()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.sfBodyEmph)
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(viewModel.canAsk ? ColorTokens.primary : ColorTokens.textTertiary, in: .circle)
            }
            .buttonStyle(CoachPressStyle(reduceMotion: reduceMotion))
            .disabled(!viewModel.canAsk)
            .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            .accessibilityLabel(viewModel.askTitle)
        }
        .padding(.leading, Spacing.s4)
        .padding(.trailing, Spacing.s1)
        .padding(.vertical, Spacing.s1)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.xl))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                .strokeBorder(isAskFocused ? ColorTokens.primary : ColorTokens.outline, lineWidth: isAskFocused ? 1.5 : 1)
        )
        .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: isAskFocused)
        .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: viewModel.canAsk)
    }

    // MARK: Suggestions (H01)

    private var suggestionList: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            ForEach(Array(viewModel.suggestions.enumerated()), id: \.element) { index, suggestion in
                let style = suggestionStyle(index)
                Button {
                    ask(suggestion)
                } label: {
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: style.icon)
                            .font(.sfBodyEmph)
                            .foregroundStyle(style.tint)
                            .frame(width: 36, height: 36)
                            .background(style.tint.opacity(0.15), in: .rect(cornerRadius: Radius.m))
                            .accessibilityHidden(true)

                        Text(suggestion)
                            .font(.sfCallout.weight(.medium))
                            .foregroundStyle(ColorTokens.textPrimary)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Image(systemName: "arrow.up.right")
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(ColorTokens.textTertiary)
                            .accessibilityHidden(true)
                    }
                    .padding(Spacing.s3)
                    .frame(minHeight: Layout.minTouchTarget)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                            .strokeBorder(style.tint.opacity(0.3))
                    )
                    .contentShape(.rect)
                }
                .buttonStyle(CoachPressStyle(reduceMotion: reduceMotion))
                .opacity(hasAppeared ? 1 : 0)
                .offset(y: hasAppeared || reduceMotion ? 0 : 12)
                .animation(
                    Motion.respecting(Motion.standard, reduceMotion: reduceMotion)
                        .delay(reduceMotion ? 0 : Double(index) * 0.06),
                    value: hasAppeared
                )
            }
        }
    }

    private func suggestionStyle(_ index: Int) -> (icon: String, tint: Color) {
        switch index % 3 {
        case 0: ("lightbulb.fill", ColorTokens.primary)
        case 1: ("checklist", ColorTokens.success)
        default: ("arrow.left.arrow.right", ColorTokens.accent)
        }
    }

    // MARK: Study path (H05)

    private var pathLink: some View {
        NavigationLink {
            StudyPathView(container: container)
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: "point.topleft.down.to.point.bottomright.curvepath.fill")
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.secondaryText)
                    .frame(width: 44, height: 44)
                    .background(ColorTokens.secondary.opacity(0.18), in: .circle)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(viewModel.pathTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Text(viewModel.pathSubtitle)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(Spacing.s4)
            .background {
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .fill(ColorTokens.surfaceVariant)
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [ColorTokens.secondary.opacity(0.16), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }
            .overlay(
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .strokeBorder(ColorTokens.secondary.opacity(0.4))
            )
            .contentShape(.rect)
        }
        .buttonStyle(CoachPressStyle(reduceMotion: reduceMotion))
        .accessibilityElement(children: .combine)
    }

    // MARK: Conversations

    @ViewBuilder
    private var threadList: some View {
        if viewModel.isLoading && viewModel.threads.isEmpty {
            ProgressView().frame(maxWidth: .infinity)
        } else if viewModel.isEmpty {
            VStack(spacing: Spacing.s3) {
                Image(systemName: "bubble.left.and.text.bubble.right.fill")
                    .font(.sfDisplayL)
                    .foregroundStyle(ColorTokens.primary)
                    .symbolEffect(.bounce, value: hasAppeared)
                    .accessibilityHidden(true)

                Text(viewModel.emptyTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.center)

                Text(viewModel.emptyBody)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(Spacing.s6)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                    .strokeBorder(ColorTokens.outline, style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
            )
            .accessibilityElement(children: .combine)
        } else {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                ForEach(Array(viewModel.threads.enumerated()), id: \.element.id) { index, thread in
                    NavigationLink {
                        CoachChatView(container: container, thread: thread, initialQuestion: nil)
                    } label: {
                        threadRow(thread)
                    }
                    .buttonStyle(CoachPressStyle(reduceMotion: reduceMotion))
                    .contextMenu {
                        Button(role: .destructive) {
                            pendingDeletion = thread
                        } label: {
                            Label(L10n.commonDelete.string, systemImage: "trash")
                        }
                    }
                    .accessibilityAction(named: L10n.commonDelete.string) {
                        pendingDeletion = thread
                    }
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared || reduceMotion ? 0 : 12)
                    .animation(
                        Motion.respecting(Motion.standard, reduceMotion: reduceMotion)
                            .delay(reduceMotion ? 0 : Double(min(index, 8)) * 0.05 + 0.15),
                        value: hasAppeared
                    )
                    .transition(.opacity.combined(with: .move(edge: .leading)))
                }
            }
        }
    }

    private func threadRow(_ thread: CoachThread) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: thread.latestAnswer?.isGrounded == false ? "exclamationmark.bubble.fill" : "bubble.left.fill")
                .font(.sfBodyEmph)
                .foregroundStyle(thread.latestAnswer?.isGrounded == false ? ColorTokens.warning : ColorTokens.primary)
                .frame(width: 36, height: 36)
                .background(
                    (thread.latestAnswer?.isGrounded == false ? ColorTokens.warning : ColorTokens.primary).opacity(0.15),
                    in: .circle
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(thread.title.isEmpty ? viewModel.newThreadTitle : thread.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                if let preview = viewModel.preview(thread) {
                    Text(preview)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                HStack(spacing: Spacing.s3) {
                    Label(viewModel.updatedLabel(thread), systemImage: "clock")
                    Label("\(thread.messages.count)", systemImage: "text.bubble")
                    if let sources = viewModel.sourceCount(thread), sources > 0 {
                        Label("\(sources)", systemImage: "quote.opening")
                    }
                }
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .labelStyle(.titleAndIcon)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.sfFootnote.weight(.semibold))
                .foregroundStyle(ColorTokens.textTertiary)
                .padding(.top, Spacing.s2)
                .accessibilityHidden(true)
        }
        .padding(Spacing.s3)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .strokeBorder(ColorTokens.outline)
        )
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    // MARK: Actions

    private func ask() {
        let question = viewModel.askText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        askedQuestion = question
        viewModel.askText = ""
        isAskFocused = false
        showingChat = true
    }

    private func ask(_ question: String) {
        askedQuestion = question
        showingChat = true
    }
}

struct CoachPressStyle: ButtonStyle {

    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.97 : 1))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Motion.respecting(Motion.instant, reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

// MARK: - Previews

#Preview("H01 Coach home") {
    NavigationStack {
        CoachHomeView(container: .previewing())
    }
}
