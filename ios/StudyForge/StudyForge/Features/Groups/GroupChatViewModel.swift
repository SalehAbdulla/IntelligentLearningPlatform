
//
//  GroupChatViewModel.swift
//  StudyForge
//
//  Presentation logic for I11 (`91_GroupSpace_Chat_{M4}`) — the group's message list and input bar.
//
//  WHY SENDING RELOADS
//  -------------------
//  A message is appended to the group and the group rewritten, so the screen shows what was stored
//  rather than an optimistic copy that could disagree with the next launch. The cost is one read on
//  a local store; the benefit is one source of truth for the conversation.
//

import Foundation

@MainActor
@Observable
final class GroupChatViewModel {

    private(set) var state: LoadState<StudyGroup> = .idle
    private(set) var error: AppError?

    /// The message being typed.
    var draft = ""

    private(set) var isSending = false

    private let groupId: String
    private let store: any GroupStore
    private let me: String
    private var moderationStore: (any GroupModerationStore)?

    private(set) var currentUserID: String = ""
    private(set) var currentUserRole: AppRole = .student
    private(set) var moderationState: ChatModerationState?
    private(set) var isModerating = false

    init(groupId: String, store: any GroupStore, me: String, moderationStore: (any GroupModerationStore)? = nil) {
        self.groupId = groupId
        self.store = store
        self.me = me
        self.moderationStore = moderationStore
    }

    /// Supplies the authenticated identity without assuming that every admin
    /// is automatically the moderator of every group.
    func configureCurrentUser(id: String, role: AppRole) {
        currentUserID = id
        currentUserRole = role
    }

    /// Loads an explicitly assigned moderator for this group.
    /// A missing assignment leaves moderation unavailable (fail closed).
    func configureModerator(_ moderator: GroupModerator?) {
        guard let moderator else {
            moderationState = nil
            return
        }
        moderationState = ChatModerationState(moderator: moderator)
    }

    func configureModerationStore(_ store: any GroupModerationStore) {
        moderationStore = store
    }

    var canModerate: Bool {
        guard let moderationState else { return false }
        return ModerationPolicy.mayModerate(
            uid: currentUserID,
            role: currentUserRole,
            state: moderationState
        )
    }

    @discardableResult
    func moderate(
        messageId: String,
        kind: ModerationActionKind,
        reason: ModerationReason,
        note: String? = nil
    ) async throws -> ModerationAction {
        guard !isModerating else { throw ChatModerationError.actionInProgress }
        guard let currentState = moderationState else {
            throw ChatModerationError.notTheModerator
        }
        guard ModerationPolicy.mayModerate(
            uid: currentUserID,
            role: currentUserRole,
            state: currentState
        ) else {
            throw ChatModerationError.notTheModerator
        }

        var proposedState = currentState
        let action = try proposedState.apply(
            kind,
            to: messageId,
            reason: reason,
            note: note,
            by: currentUserID
        )

        guard let moderationStore else { throw GroupModerationError.storageFailed }

        // Do not publish the visible effect until the server confirms the append-only write.
        isModerating = true
        defer { isModerating = false }
        let confirmedAction = try await moderationStore.record(action, for: groupId)
        guard confirmedAction.moderatorUid == currentUserID else {
            throw ChatModerationError.notTheModerator
        }

        var committedState = currentState
        try committedState.apply(confirmedAction)
        moderationState = committedState
        return confirmedAction
    }

    func visibleBody(of message: GroupMessage) -> String? {
        guard let moderationState else { return message.text }
        return moderationState.visibleBody(of: message)
    }

    func hiddenReason(for message: GroupMessage) -> ModerationReason? {
        moderationState?.hiddenReason(for: message.id)
    }

    func deletedReason(for message: GroupMessage) -> ModerationReason? {
        moderationState?.deletedReason(for: message.id)
    }

    // MARK: Derived

    var group: StudyGroup? { state.value }

    /// Oldest first, which is how a conversation reads.
    var messages: [GroupMessage] {
        state.value?.messages.sorted { $0.sentAt < $1.sentAt } ?? []
    }

    var isEmpty: Bool { messages.isEmpty }
    var isLoading: Bool { state.isLoading }

    /// Whether the draft is worth sending — the send button's enablement.
    var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    // MARK: Copy

    var title: String { L10n.groupChatTitle.string }
    var placeholder: String { L10n.groupChatPlaceholder.string }
    var sendTitle: String { L10n.groupChatSend.string }
    var emptyTitle: String { L10n.groupChatEmpty.string }

    /// Whether a message was written by the student themselves — I11 draws their own lines
    /// differently from everyone else's.
    func isMine(_ message: GroupMessage) -> Bool { message.senderName == me }

    // MARK: Actions

    func load() async {
        state = .loading
        error = nil
        moderationState = nil
        do {
            guard let group = try await store.group(id: groupId) else {
                state = .empty
                return
            }
            state = .loaded(group)

            // Load saved moderation state when reopening a group chat.
            // The moderator is read from Firestore — never inferred from the
            // current user's role (not every admin is the moderator).
            if let moderationStore {
                do {
                    if let moderator = try await moderationStore.moderator(for: groupId) {
                        let storedActions = try await moderationStore.moderationActions(for: groupId)
                        moderationState = try ChatModerationState(
                            moderator: moderator,
                            actions: storedActions
                        )
                    } else {
                        // No moderator assigned — moderation is unavailable, fail closed.
                        moderationState = nil
                    }
                } catch {
                    // Moderation is an extra on top of the chat. When it cannot be read (no
                    // moderator service, rules, or no connection) the conversation still opens and
                    // moderation stays unavailable, which is the fail-closed state.
                    moderationState = nil
                }
            }
        } catch {
            self.error = Self.appError(error)
        }
    }

    private static func appError(_ error: any Error) -> AppError {
        if let moderationError = error as? GroupModerationError {
            return moderationError.asAppError
        }
        return AppError.from(error)
    }

    func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        isSending = true
        defer { isSending = false }

        do {
            guard var group = try await store.group(id: groupId) else { return }
            group.messages.append(GroupMessage(senderName: me, text: text))
            group.updatedAt = .now
            try await store.add(group)
            draft = ""
            state = .loaded(group)
        } catch {
            self.error = AppError.from(error)
        }
    }
}
