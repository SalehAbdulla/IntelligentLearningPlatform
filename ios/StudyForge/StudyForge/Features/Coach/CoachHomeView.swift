//
//  CoachHomeView.swift
//  StudyForge
//
//  H01, `73_Coach_Home_{M2}` (docs/03 §H, P0). The library-scope chip, the ask bar
//  and the student's conversations.
//

import SwiftUI

// Accessibility: the header reads as one element (subtitle and the scope chip) and the empty state is
// announced as one statement.

struct CoachHomeView: View {

    /// Whether the "Your study path" card (H05) is shown. Hidden for now; set to `true` to restore it.
    private static let showsStudyPath = false

    let container: AppContainer

    @State private var viewModel: CoachHomeViewModel
    @State private var askedQuestion: String?
    @State private var showingChat = false
    @State private var showingHistory = false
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
                if Self.showsStudyPath { pathLink }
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
        // Attached here rather than to the "Show more" row, so reloading the list cannot remove the
        // link that presented the page and pop it.
        .navigationDestination(isPresented: $showingHistory) {
            CoachHistoryView(container: container, viewModel: viewModel)
        }
        .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.threads.map(\.id))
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
            VStack(alignment: .leading, spacing: Spacing.s3) {
                if !viewModel.recentThreads.isEmpty {
                    Text(L10n.coachHistoryTitle.string)
                        .font(.sfTitleS)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }

                CoachThreadList(
                    container: container,
                    viewModel: viewModel,
                    threads: viewModel.recentThreads
                )

                if viewModel.hasMoreThreads {
                    showMoreButton
                }
            }
        }
    }

    private var showMoreButton: some View {
        Button {
            showingHistory = true
        } label: {
            HStack(spacing: Spacing.s2) {
                Text(L10n.coachHistoryShowMore.string)
                Image(systemName: "chevron.forward")
                    .font(.sfFootnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .font(.sfBodyEmph)
            .foregroundStyle(ColorTokens.primary)
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            .contentShape(.rect)
        }
        .buttonStyle(CoachPressStyle(reduceMotion: reduceMotion))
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
