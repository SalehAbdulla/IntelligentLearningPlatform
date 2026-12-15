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
                suggestionList
                pathLink
                threadList
                askBar
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.large)
        .task { await viewModel.load() }
        .navigationDestination(isPresented: $showingChat) {
            CoachChatView(container: container, thread: nil, initialQuestion: askedQuestion)
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.subtitle)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            scopeField
        }
        .accessibilityElement(children: .contain)
    }

    /// What the companion can see, drawn as the frame draws it: a field-shaped statement above
    /// "Try asking".
    ///
    /// It is NOT a disabled text field. "Why didn't it find my PDF?" is answered by this line, so
    /// it has to be readable — but the scope follows the library, and a control that looks
    /// editable and refuses edits is worse than a sentence that states the fact.
    private var scopeField: some View {
        HStack(spacing: Spacing.s2) {
            Image(systemName: "books.vertical")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(viewModel.scopeLabel)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.s4)
        .frame(minHeight: Layout.fieldHeight, alignment: .leading)
        .background(ColorTokens.fieldFill, in: .rect(cornerRadius: Radius.m))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.m)
                .strokeBorder(ColorTokens.outline, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Ask bar

    private var askBar: some View {
        HStack(spacing: Spacing.s2) {
            SFTextField(
                label: viewModel.title,
                text: $viewModel.askText,
                placeholder: viewModel.askPlaceholder,
                submitLabel: .send,
                autocorrectionDisabled: false,
                onSubmit: { ask() }
            )

            // The frame's circular send button beside the field, rather than a full-width CTA
            // underneath it: the composer is where a student keeps typing, so the action belongs
            // against the words, at thumb height.
            Button {
                ask()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.sfBodyEmph)
                    .foregroundStyle(
                        viewModel.canAsk ? ColorTokens.textPrimary : ColorTokens.textTertiary
                    )
                    .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                    .background(
                        viewModel.canAsk ? ColorTokens.primaryContainer : ColorTokens.fieldFill,
                        in: .circle
                    )
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.canAsk)
            .accessibilityLabel(viewModel.askTitle)
        }
    }

    // MARK: Suggestions (H01)

    private var suggestionList: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            // H01's "Try asking" heading. Without it the four rows read as a list of buttons the
            // app happens to own, rather than as four ways to start a conversation.
            Text(viewModel.tryAskingTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            ForEach(viewModel.suggestions, id: \.self) { suggestion in
                Button {
                    ask(suggestion)
                } label: {
                    HStack(spacing: Spacing.s3) {
                        Text(suggestion)
                            .font(.sfBody)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        // The frame's affordance: a row that opens something, not a bare label.
                        Image(systemName: "chevron.forward")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textTertiary)
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, Spacing.s4)
                    .frame(minHeight: Layout.fieldHeight, alignment: .leading)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Study path (H05)

    private var pathLink: some View {
        NavigationLink {
            StudyPathView(container: container)
        } label: {
            Label(viewModel.pathTitle, systemImage: "list.number")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        }
    }

    // MARK: Conversations

    @ViewBuilder
    private var threadList: some View {
        if viewModel.isLoading {
            ProgressView().frame(maxWidth: .infinity)
        } else if viewModel.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(spacing: Spacing.s2) {
                    Image(systemName: "sparkles")
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.primary)
                        .accessibilityHidden(true)

                    Text(viewModel.emptyTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                }

                Text(viewModel.emptyBody)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
            .accessibilityElement(children: .combine)
        } else {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                ForEach(viewModel.threads) { thread in
                    NavigationLink {
                        CoachChatView(container: container, thread: thread, initialQuestion: nil)
                    } label: {
                        Label(thread.title, systemImage: "bubble.left")
                            .font(.sfBody)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                    }
                }
            }
        }
    }

    // MARK: Actions

    private func ask() {
        let question = viewModel.askText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        askedQuestion = question
        viewModel.askText = ""
        showingChat = true
    }

    private func ask(_ question: String) {
        askedQuestion = question
        showingChat = true
    }
}

// MARK: - Previews

#Preview("H01 Coach home") {
    NavigationStack {
        CoachHomeView(container: .previewing())
    }
}
