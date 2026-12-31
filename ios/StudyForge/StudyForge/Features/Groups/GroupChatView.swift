import SwiftUI

struct GroupChatView: View {
    @State private var viewModel: GroupChatViewModel
    @Environment(AppContainer.self) private var container: AppContainer?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedMessage: GroupMessage?
    @State private var selectedKind: ModerationActionKind = .hide
    @State private var selectedReason: ModerationReason = .spam
    @State private var moderationNote = ""
    @State private var showingReasonSheet = false
    @State private var moderationFeedback: String?
    @State private var moderationSheetError: String?
    private let suppliedModerationStore: (any GroupModerationStore)?

    /// F14 × F09 — the chat on screen, recorded in `ChatPresence` while this view is up so a
    /// message arriving for THIS group does not raise a banner the student is already reading.
    private let groupId: String

    init(
        groupId: String,
        store: any GroupStore,
        me: String,
        moderationStore: (any GroupModerationStore)? = nil
    ) {
        self.groupId = groupId
        self.suppliedModerationStore = moderationStore
        _viewModel = State(
            initialValue: GroupChatViewModel(
                groupId: groupId,
                store: store,
                me: me
            )
        )
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(
                    error: error,
                    onRecover: { Task { await viewModel.load() } }
                )
                .padding(Layout.screenMargin)
            } else {
                conversation
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // F14 × F09 — this chat is on screen: tell the notification centre so a message in
            // THIS group does not raise a banner the student is already reading.
            container?.chatPresence.enter(groupId)
            if let session = container?.session {
                viewModel.configureCurrentUser(
                    id: session.id,
                    role: session.role
                )
            }
            if let suppliedModerationStore {
                viewModel.configureModerationStore(suppliedModerationStore)
            } else if let container {
                viewModel.configureModerationStore(
                    FirestoreGroupModerationStore(auth: container.auth)
                )
            }
            await viewModel.load()
        }
        .onDisappear {
            // Leaving the chat: a message for this group notifies again from now on.
            container?.chatPresence.leave(groupId)
        }
        .sheet(isPresented: $showingReasonSheet) {
            moderationReasonSheet
        }
    }

    private var conversation: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.s3) {
                        moderatorBanner
                        pinnedAnnouncement
                        moderationHistory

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

            if let moderationFeedback {
                Text(moderationFeedback)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .padding(.horizontal, Layout.screenMargin)
            }
        }
    }

    @ViewBuilder
    private var moderationHistory: some View {
        if let actions = viewModel.moderationState?.actions, !actions.isEmpty {
            DisclosureGroup("Moderation history") {
                ForEach(actions.reversed()) { action in
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text("\(actionTitle(action.kind)) · \(action.reason.rawValue)")
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textPrimary)
                        if let note = action.note, !note.isEmpty {
                            Text(note)
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textSecondary)
                        }
                        Text(action.at.formatted(date: .abbreviated, time: .shortened))
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textTertiary)
                    }
                    .padding(.vertical, Spacing.s1)
                }
            }
            .font(.sfCallout)
            .padding(Spacing.s3)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        }
    }

    @ViewBuilder
    private var moderatorBanner: some View {
        if let moderator = viewModel.moderationState?.moderator {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "shield.fill")
                    .foregroundStyle(ColorTokens.primary)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Group moderator")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)

                    Text(moderator.displayName)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                }

                Spacer()

                Text("ADMIN")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.primary)
            }
            .padding(Spacing.s3)
            .background(
                ColorTokens.primaryContainer,
                in: .rect(cornerRadius: Radius.m)
            )
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder
    private var pinnedAnnouncement: some View {
        if let pinnedID = viewModel.moderationState?.pinnedMessageId,
           let message = viewModel.messages.first(where: { $0.id == pinnedID }),
           let body = viewModel.visibleBody(of: message) {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Label("Pinned announcement", systemImage: "pin.fill")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.primary)

                Text(body)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s3)
            .background(
                ColorTokens.primaryContainer,
                in: .rect(cornerRadius: Radius.m)
            )
        }
    }

    private func messageRow(_ message: GroupMessage) -> some View {
        let isMine = viewModel.isMine(message)
        let body = viewModel.visibleBody(of: message)

        return HStack(alignment: .top, spacing: Spacing.s3) {
            if isMine {
                Spacer(minLength: Spacing.s10)
            } else {
                Image(systemName: "person.circle.fill")
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: Spacing.s1) {
                if !isMine {
                    Text(message.senderName)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                if let body {
                    Text(body)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Label(
                        viewModel.deletedReason(for: message).map {
                            "Deleted by a moderator · \($0.rawValue)"
                        } ?? viewModel.hiddenReason(for: message).map {
                            "Removed by a moderator · \($0.rawValue)"
                        } ?? "Removed by a moderator",
                        systemImage: "shield.lefthalf.filled"
                    )
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                }

                Text(message.sentAt.formatted(date: .omitted, time: .shortened))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
            .padding(Spacing.s3)
            .background(
                isMine ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.m)
            )
            .contextMenu {
                if viewModel.canModerate && body != nil {
                    moderationMenu(for: message)
                }
            }

            if !isMine {
                Spacer(minLength: Spacing.s10)
            }
        }
        .id(message.id)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func moderationMenu(for message: GroupMessage) -> some View {
        Button {
            beginModeration(.hide, message: message)
        } label: {
            Label("Hide for everyone", systemImage: "eye.slash")
        }

        Button(role: .destructive) {
            beginModeration(.delete, message: message)
        } label: {
            Label("Delete", systemImage: "trash")
        }

        Button {
            beginModeration(.pin, message: message)
        } label: {
            Label("Pin announcement", systemImage: "pin")
        }

        Button {
            beginModeration(.flag, message: message)
        } label: {
            Label("Flag", systemImage: "flag")
        }
    }

    private func beginModeration(
        _ kind: ModerationActionKind,
        message: GroupMessage
    ) {
        moderationFeedback = nil
        moderationSheetError = nil
        selectedKind = kind
        selectedMessage = message
        selectedReason = .spam
        moderationNote = ""
        showingReasonSheet = true
    }

    private var moderationReasonSheet: some View {
        NavigationStack {
            Form {
                Section("Action") {
                    Text(actionTitle(selectedKind))
                }

                Section("Reason") {
                    Picker("Reason", selection: $selectedReason) {
                        Text("Spam").tag(ModerationReason.spam)
                        Text("Off topic").tag(ModerationReason.offTopic)
                        Text("Unsafe content").tag(ModerationReason.unsafe)
                        Text("Other").tag(ModerationReason.other)
                    }
                }

                Section("Additional details") {
                    TextField(
                        "Add a note",
                        text: $moderationNote,
                        axis: .vertical
                    )
                    .lineLimit(2...4)
                }

                if let moderationSheetError {
                    Text(moderationSheetError)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.error)
                }
            }
            .navigationTitle("Moderation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showingReasonSheet = false
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        Task { await applyModeration() }
                    }
                    .disabled(
                        viewModel.isModerating || (
                            selectedReason == .other &&
                            moderationNote.trimmingCharacters(
                                in: .whitespacesAndNewlines
                            ).isEmpty
                        )
                    )
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func actionTitle(_ kind: ModerationActionKind) -> String {
        switch kind {
        case .hide: "Hide for everyone"
        case .delete: "Delete message"
        case .pin: "Pin announcement"
        case .flag: "Flag message"
        }
    }

    private func applyModeration() async {
        guard let message = selectedMessage else { return }
        moderationSheetError = nil

        do {
            _ = try await viewModel.moderate(
                messageId: message.id,
                kind: selectedKind,
                reason: selectedReason,
                note: moderationNote
            )

            moderationFeedback = "Moderation action recorded."
            moderationSheetError = nil
            showingReasonSheet = false
            selectedMessage = nil
        } catch let error as ChatModerationError {
            switch error {
            case .notTheModerator:
                showModerationError("Only the assigned admin moderator can do that.")
            case .reasonRequiresNote:
                showModerationError("Add a note for the other reason.")
            case .actionInProgress:
                showModerationError("A moderation action is already being saved.")
            }
        } catch let error as GroupModerationError {
            showModerationError(error.asAppError.message)
        } catch {
            showModerationError(AppError.from(error).message)
        }
    }

    private func showModerationError(_ message: String) {
        moderationFeedback = message
        moderationSheetError = message
    }

    private var inputBar: some View {
        HStack(spacing: Spacing.s3) {
            TextField(
                viewModel.placeholder,
                text: $viewModel.draft,
                axis: .vertical
            )
            .font(.sfCallout)
            .lineLimit(1...4)
            .padding(Spacing.s3)
            .background(
                ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.m)
            )

            Button {
                Task { await viewModel.send() }
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.sfBody)
                    .foregroundStyle(
                        viewModel.canSend
                            ? ColorTokens.primary
                            : ColorTokens.textTertiary
                    )
                    .frame(
                        minWidth: Layout.minTouchTarget,
                        minHeight: Layout.minTouchTarget
                    )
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

#Preview("I11 Group chat") {
    NavigationStack {
        GroupChatView(
            groupId: "g1",
            store: InMemoryGroupStore(seededWith: [
                StudyGroup(
                    id: "g1",
                    name: "Database revision",
                    members: [
                        GroupMember(name: "Sara Ali", isOwner: true)
                    ],
                    messages: [
                        GroupMessage(
                            senderName: "Omar",
                            text: "Anyone free at 6 for normalisation?"
                        ),
                        GroupMessage(
                            senderName: "Sara Ali",
                            text: "Yes — I'll bring my cards."
                        )
                    ]
                )
            ]),
            me: "Sara Ali"
        )
    }
}
