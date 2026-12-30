import Foundation
import Testing
@testable import StudyForge

@Suite("F16 moderation persistence")
@MainActor
struct GroupModerationPersistenceTests {

    private let now = Date(timeIntervalSince1970: 3_100_000)
    private let assignedModerator = GroupModerator(id: "admin-1", displayName: "Amina")

    private func makeViewModel(
        moderator: GroupModerator? = nil,
        actions: [ModerationAction] = [],
        currentUserID: String = "admin-1",
        currentUserRole: AppRole = .admin
    ) async -> (GroupChatViewModel, InMemoryGroupModerationStore) {
        let moderationStore = InMemoryGroupModerationStore()
        if let moderator {
            await moderationStore.seed(moderator: moderator, for: "group-1")
        }
        await moderationStore.seed(actions: actions, for: "group-1")

        let viewModel = GroupChatViewModel(
            groupId: "group-1",
            store: InMemoryGroupStore(seededWith: [StudyGroup(
                id: "group-1",
                name: "Revision",
                messages: [GroupMessage(id: "m1", senderName: "Learner", text: "Original body")]
            )]),
            me: "Learner",
            moderationStore: moderationStore
        )
        viewModel.configureCurrentUser(id: currentUserID, role: currentUserRole)
        return (viewModel, moderationStore)
    }

    @Test("Reload replays persisted hide, pin and flag audit actions")
    func reloadReconstructsPersistedState() async {
        let history = [
            ModerationAction(
                id: "a-hide", kind: .hide, messageId: "m1", moderatorUid: assignedModerator.id,
                reason: .unsafe, at: now
            ),
            ModerationAction(
                id: "b-pin", kind: .pin, messageId: "m2", moderatorUid: assignedModerator.id,
                reason: .offTopic, at: now.addingTimeInterval(1)
            ),
            ModerationAction(
                id: "c-flag", kind: .flag, messageId: "m3", moderatorUid: assignedModerator.id,
                reason: .spam, at: now.addingTimeInterval(2)
            ),
            ModerationAction(
                id: "d-delete", kind: .delete, messageId: "m4", moderatorUid: assignedModerator.id,
                reason: .unsafe, at: now.addingTimeInterval(3)
            ),
        ]
        let (viewModel, _) = await makeViewModel(moderator: assignedModerator, actions: history)

        await viewModel.load()

        #expect(viewModel.moderationState?.actions.map(\.id) == ["a-hide", "b-pin", "c-flag", "d-delete"])
        #expect(viewModel.moderationState?.isHidden("m1") == true)
        #expect(viewModel.moderationState?.hiddenReason(for: "m1") == .unsafe)
        #expect(viewModel.moderationState?.pinnedMessageId == "m2")
        #expect(viewModel.moderationState?.deletedReason(for: "m4") == .unsafe)
        #expect(viewModel.error == nil)
    }

    @Test("Only the explicitly assigned moderator can create an action")
    func moderatorAssignmentAuthorizesAction() async throws {
        let (viewModel, moderationStore) = await makeViewModel(moderator: assignedModerator)
        await viewModel.load()

        let action = try await viewModel.moderate(
            messageId: "m1", kind: .hide, reason: .spam
        )
        let persisted = try await moderationStore.moderationActions(for: "group-1")

        #expect(action.moderatorUid == assignedModerator.id)
        #expect(persisted == [action])
        #expect(viewModel.moderationState?.isHidden("m1") == true)
    }

    @Test("A failed server write leaves the message visible and audit history unchanged")
    func failedWriteDoesNotPublishOptimisticState() async throws {
        let (viewModel, moderationStore) = await makeViewModel(moderator: assignedModerator)
        await viewModel.load()
        let message = try #require(viewModel.messages.first)
        await moderationStore.forceFailure(.storageFailed)

        await #expect(throws: GroupModerationError.storageFailed) {
            try await viewModel.moderate(messageId: "m1", kind: .delete, reason: .unsafe)
        }

        #expect(viewModel.visibleBody(of: message) == "Original body")
        #expect(viewModel.deletedReason(for: message) == nil)
        #expect(viewModel.moderationState?.actions.isEmpty == true)
        await moderationStore.forceFailure(nil)
        #expect(try await moderationStore.moderationActions(for: "group-1").isEmpty)
    }

    @Test("A non-admin with the assigned moderator ID is refused")
    func assignedNonAdminIsRefused() async throws {
        let (viewModel, moderationStore) = await makeViewModel(
            moderator: assignedModerator,
            currentUserRole: .student
        )
        await viewModel.load()

        #expect(viewModel.canModerate == false)
        await #expect(throws: ChatModerationError.notTheModerator) {
            try await viewModel.moderate(messageId: "m1", kind: .hide, reason: .spam)
        }
        #expect(try await moderationStore.moderationActions(for: "group-1").isEmpty)
    }

    @Test("Delete keeps a replayable audit tombstone and hides the message body")
    func deletePersistsTombstone() async throws {
        let (viewModel, moderationStore) = await makeViewModel(moderator: assignedModerator)
        await viewModel.load()
        let message = try #require(viewModel.messages.first)

        try await viewModel.moderate(messageId: message.id, kind: .delete, reason: .unsafe)

        #expect(viewModel.visibleBody(of: message) == nil)
        #expect(viewModel.deletedReason(for: message) == .unsafe)
        let history = try await moderationStore.moderationActions(for: "group-1")
        #expect(history.map(\.kind) == [.delete])
        #expect(history.first?.messageId == message.id)
    }

    @Test("An admin who is not the group's assigned moderator is refused")
    func unassignedAdminIsRefused() async {
        let otherModerator = GroupModerator(id: "admin-2", displayName: "Other admin")
        let (viewModel, _) = await makeViewModel(
            moderator: otherModerator,
            currentUserID: assignedModerator.id
        )
        await viewModel.load()

        #expect(viewModel.canModerate == false)
        await #expect(throws: ChatModerationError.notTheModerator) {
            try await viewModel.moderate(messageId: "m1", kind: .flag, reason: .spam)
        }
    }

    @Test("A missing moderator fails closed")
    func missingModeratorDisablesModeration() async {
        let (viewModel, _) = await makeViewModel()
        await viewModel.load()

        #expect(viewModel.moderationState == nil)
        #expect(viewModel.canModerate == false)
    }
}
