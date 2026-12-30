//
//  GroupChatView.swift
//  StudyForge
//
//  I11 — `91_GroupSpace_Chat_{M4}` (docs/03 §I, P1). The group's message list with sender avatars and
//  an input bar.
//

import SwiftUI

// Accessibility: each message row reads as one element and the send button is labelled; the scroll to a new
// message answers to Reduce Motion.

struct GroupChatView: View {

    @State private var viewModel: GroupChatViewModel

    /// The scroll-to-newest on send is a motion, so it is the one thing here that answers to Reduce
    /// Motion: with it on, the list jumps to the newest message instead of gliding to it.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(groupId: String, store: any GroupStore, me: String) {
        _viewModel = State(initialValue: GroupChatViewModel(groupId: groupId, store: store, me: me))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else {
                conversation
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }

    private var conversation: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.s3) {
                        if viewModel.isEmpty {
                            Text(viewModel.emptyTitle)
                                .font(.sfCallout)
                                .foregroundStyle(ColorTokens.textSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(Layout.screenMargin)
                        } else {
                            ForEach(viewModel.messages) { message in
                                messageRow(message)
                            }
                        }
                    }
                    .padding(Layout.screenMargin)
                    .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
                // The keyboard can be dismissed by dragging the conversation — the standard gesture for a
                // chat, and the reason this sits on the list rather than on the composer.
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: viewModel.messages.count) { _, _ in
                    // A sent message should be visible without the student scrolling for it. The scroll
                    // is animated only when Reduce Motion is off; with it on, jumping to the newest
                    // message is the point, and the glide is not.
                    if let last = viewModel.messages.last {
                        withAnimation(reduceMotion ? nil : Motion.quick) {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }
            // The composer is a BOTTOM INSET of the scrolling list rather than a row underneath it, so
            // the newest message ends ABOVE it and the bar clears both the floating tab bar and the
            // keyboard.
            //
            // WHY IT HAD TO MOVE: `SFTabBar` is mounted with `.safeAreaInset(edge: .bottom)` on the
            // shell's `TabView`, and that inset does not reach a screen PUSHED inside a tab — which is
            // why every other long screen carries a `tabBarClearance` spacer. The composer was the last
            // row of this stack, so it sat UNDER the bar: no field, no send button, just the tab bar
            // drawn on top of it.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                inputBar
            }
        }
    }

    private func messageRow(_ message: GroupMessage) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            if viewModel.isMine(message) { Spacer(minLength: Spacing.s10) }

            if !viewModel.isMine(message) {
                Image(systemName: "person.circle.fill")
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: Spacing.s1) {
                if !viewModel.isMine(message) {
                    Text(message.senderName)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                Text(message.text)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(message.sentAt.formatted(date: .omitted, time: .shortened))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
            .padding(Spacing.s3)
            .background(
                viewModel.isMine(message) ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.m)
            )

            if !viewModel.isMine(message) { Spacer(minLength: Spacing.s10) }
        }
        .id(message.id)
        .accessibilityElement(children: .combine)
    }

    private var inputBar: some View {
        HStack(spacing: Spacing.s3) {
            TextField(viewModel.placeholder, text: $viewModel.draft, axis: .vertical)
                .font(.sfCallout)
                .lineLimit(1...4)
                .padding(Spacing.s3)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))

            Button {
                Task { await viewModel.send() }
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.sfBody)
                    .foregroundStyle(viewModel.canSend ? ColorTokens.primary : ColorTokens.textTertiary)
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            }
            .disabled(!viewModel.canSend)
            .accessibilityLabel(viewModel.sendTitle)
        }
        .padding(Layout.screenMargin)
        // The clearance follows the REAL keyboard, not the field's focus: with a hardware keyboard there
        // is no software keyboard to make room for, so focus alone would drop the bar under the tab bar.
        // See `KeyboardClearance.swift`.
        .composerBottomClearance()
        .background(ColorTokens.surface)
        .overlay(alignment: .top) {
            Divider()
        }
    }
}

// MARK: - Previews

#Preview("I11 Group chat") {
    NavigationStack {
        GroupChatView(
            groupId: "g1",
            store: InMemoryGroupStore(seededWith: [
                StudyGroup(
                    id: "g1",
                    name: "Database revision",
                    members: [GroupMember(name: "Sara Ali", isOwner: true)],
                    messages: [
                        GroupMessage(senderName: "Omar", text: "Anyone free at 6 for normalisation?"),
                        GroupMessage(senderName: "Sara Ali", text: "Yes — I'll bring my cards."),
                    ]
                ),
            ]),
            me: "Sara Ali"
        )
    }
}