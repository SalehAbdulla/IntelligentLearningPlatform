//
//  CoachHistoryView.swift
//  StudyForge
//
//  Every previous chat with the companion, reached from "Show more" on H01, and the list of chat
//  rows both screens draw.
//

import SwiftUI

/// The full list of previous chats. Shares H01's view model, so a deletion here shows there too.
struct CoachHistoryView: View {

    let container: AppContainer
    let viewModel: CoachHomeViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.reloadThreads() } })
                }

                if viewModel.isEmpty {
                    ContentUnavailableView(
                        viewModel.emptyTitle,
                        systemImage: "bubble.left.and.text.bubble.right",
                        description: Text(viewModel.emptyBody)
                    )
                } else {
                    CoachThreadList(container: container, viewModel: viewModel, threads: viewModel.threads)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(L10n.coachHistoryTitle.string)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await viewModel.reloadThreads() }
        // Runs again on return from a chat, so a new message updates that chat's row and position.
        .task { await viewModel.reloadThreads() }
    }
}

/// Chat rows, each opening its conversation, with delete behind a confirmation.
struct CoachThreadList: View {

    let container: AppContainer
    let viewModel: CoachHomeViewModel
    let threads: [CoachThread]

    @State private var pendingDeletion: CoachThread?
    @State private var hasAppeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        LazyVStack(alignment: .leading, spacing: Spacing.s2) {
            ForEach(Array(threads.enumerated()), id: \.element.id) { index, thread in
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
                // Over the link rather than inside its label, so a tap opens the menu, not the chat.
                .overlay(alignment: .topTrailing) { rowMenu(thread) }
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
        .onAppear { hasAppeared = true }
        .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: threads.map(\.id))
        .confirmationDialog(
            pendingDeletion.map(title) ?? "",
            isPresented: isConfirmingDeletion,
            titleVisibility: .visible,
            presenting: pendingDeletion
        ) { thread in
            Button(L10n.commonDelete.string, role: .destructive) {
                Task { await viewModel.delete(thread) }
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        }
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

    private func title(_ thread: CoachThread) -> String {
        thread.title.isEmpty ? viewModel.newThreadTitle : thread.title
    }

    /// The visible way to delete a chat; the long-press menu offers the same action.
    private func rowMenu(_ thread: CoachThread) -> some View {
        Menu {
            Button(role: .destructive) {
                pendingDeletion = thread
            } label: {
                Label(L10n.commonDelete.string, systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .contentShape(.rect)
        }
        .accessibilityLabel(L10n.commonDelete.string)
        .accessibilityValue(title(thread))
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
                Text(title(thread))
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

        }
        .padding([.vertical, .leading], Spacing.s3)
        // Room for `rowMenu`, which is drawn over this edge.
        .padding(.trailing, Layout.minTouchTarget)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .strokeBorder(ColorTokens.outline)
        )
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("Previous chats") {
    let container = AppContainer.previewing()
    NavigationStack {
        CoachHistoryView(
            container: container,
            viewModel: CoachHomeViewModel(
                store: container.coach,
                materials: container.materials,
                service: container.coachService
            )
        )
    }
}
