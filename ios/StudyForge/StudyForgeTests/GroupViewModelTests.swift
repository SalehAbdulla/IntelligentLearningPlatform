//
//  GroupViewModelTests.swift
//  StudyForgeTests
//
//  Tests for the group list/join, board, chat and live-quiz flows.
//

import Foundation
import SwiftUI
import Synchronization
import Testing
@testable import StudyForge

@Suite("Group list and join (F09)")
@MainActor
struct GroupListViewModelTests {

    private func group(id: String = "g1", code: String = "ABC123", members: [GroupMember] = []) -> StudyGroup {
        StudyGroup(id: id, name: "Database revision", inviteCode: code, members: members)
    }

    @Test("An empty store shows the empty state")
    func emptyStore() async {
        let viewModel = GroupListViewModel(store: InMemoryGroupStore())
        await viewModel.load()
        #expect(viewModel.isEmpty)
    }

    @Test("Creating a group makes the creator its owner")
    func createOwnsTheGroup() async throws {
        let store = InMemoryGroupStore()
        let viewModel = GroupListViewModel(store: store)
        viewModel.name = "  Database revision  "
        viewModel.subject = "Databases"

        await viewModel.create(ownerName: "Sara Ali")

        let created = try await store.all().first
        #expect(created?.name == "Database revision")
        #expect(created?.members.first?.name == "Sara Ali")
        #expect(created?.members.first?.isOwner == true)
        #expect(viewModel.name.isEmpty)
    }

    @Test("A blank name creates nothing")
    func blankNameIsRefused() async throws {
        let store = InMemoryGroupStore()
        let viewModel = GroupListViewModel(store: store)
        viewModel.name = "   "
        await viewModel.create(ownerName: "Sara Ali")
        #expect(try await store.all().isEmpty)
    }

    @Test("Joining with a valid code adds the student as a member")
    func joinSucceeds() async throws {
        let store = InMemoryGroupStore(seededWith: [group(code: "ABC123")])
        let viewModel = GroupListViewModel(store: store)
        viewModel.code = " abc123 "

        await viewModel.join(as: "Sara Ali")

        #expect(viewModel.joinError == nil)
        #expect(try await store.group(id: "g1")?.contains(memberNamed: "Sara Ali") == true)
        #expect(viewModel.code.isEmpty)
    }

    @Test("A code no group carries is refused with its own message")
    func joinInvalidCode() async throws {
        let store = InMemoryGroupStore(seededWith: [group(code: "ABC123")])
        let viewModel = GroupListViewModel(store: store)
        viewModel.code = "ZZZZZZ"

        await viewModel.join(as: "Sara Ali")

        #expect(viewModel.joinError == L10n.groupJoinCodeInvalid.string)
        #expect(try await store.group(id: "g1")?.members.isEmpty == true)
    }

    @Test("Joining a group you are already in is refused")
    func joinAlreadyMember() async {
        let store = InMemoryGroupStore(seededWith: [
            group(members: [GroupMember(name: "Sara Ali", isOwner: true)])
        ])
        let viewModel = GroupListViewModel(store: store)
        viewModel.code = "ABC123"

        await viewModel.join(as: "Sara Ali")

        #expect(viewModel.joinError == L10n.groupJoinAlreadyMember.string)
    }

    @Test("Only one private group may exist for a subject")
    func duplicateSubjectIsRefused() async throws {
        // The guard is about a student's own groups. A PUBLIC subject group is the shared space a
        // tutor's course opened, so it must not stop that student opening a private one — see
        // `GroupRulesTests`.
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(id: "g1", name: "Databases", subject: "Databases", kind: .privateRevision)
        ])
        let viewModel = GroupListViewModel(store: store)
        viewModel.name = "Second Databases"
        viewModel.subject = "databases"

        await viewModel.create(ownerName: "Sara Ali")

        #expect(try await store.all().count == 1)
    }

    @Test("Joining refuses a private group at the owner's plan limit")
    func memberLimitIsEnforced() async throws {
        // A PRIVATE group's seats are the OWNER's plan to give, so the ceiling is theirs: a Free owner
        // fills its five seats and no more. A public subject group overflows instead — see
        // `GroupRulesTests`.
        let members = (1...5).map { GroupMember(name: "Member \($0)") }
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Database revision",
                inviteCode: "ABC123",
                kind: .privateRevision,
                members: members
            )
        ])
        let viewModel = GroupListViewModel(store: store)
        viewModel.code = "ABC123"

        await viewModel.join(as: "One more")

        #expect(viewModel.joinError == "This group is full: 5 members is the limit on the owner's Free plan.")
        #expect(try await store.group(id: "g1")?.members.count == 5)
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() async throws {
        // The count is the provider's answer now, so its snapshot has to be arranged and the list loaded
        // before that string can be checked — a group built on its own no longer produces "1 online".
        // What the test is FOR is unchanged: every string the screen shows comes from `L10n`.
        let sara = GroupMember(id: "m1", name: "Sara")
        let presence = FakePresenceProvider(onlineMemberIds: ["g1": ["m1"]])
        let viewModel = GroupListViewModel(
            store: InMemoryGroupStore(seededWith: [group(members: [sara])]), presence: presence
        )

        await viewModel.load()
        let loaded = try #require(viewModel.groups.first)

        #expect(viewModel.title == L10n.groupTitle.string)
        #expect(viewModel.emptyTitle == L10n.groupEmptyTitle.string)
        #expect(viewModel.memberCount(loaded) == L10n.groupMemberCount.string(1))
        #expect(viewModel.onlineCount(loaded) == L10n.groupPresenceOnline.string(1))
    }

    @Test("Each row's online count comes from the provider, not the stored flags")
    func onlineCountComesFromTheProvider() async throws {
        // Both members are flagged online in the store. The provider reports one of them, and disagrees
        // in both directions: g1's member is flagged online and reported offline, g2's is reported online.
        let sara = GroupMember(id: "m1", name: "Sara", isOnline: true)
        let omar = GroupMember(id: "m2", name: "Omar", isOnline: true)
        let store = InMemoryGroupStore(seededWith: [
            group(id: "g1", code: "ABC123", members: [sara]),
            group(id: "g2", code: "XYZ789", members: [omar]),
        ])
        let presence = FakePresenceProvider(onlineMemberIds: ["g1": [], "g2": ["m2"]])
        let viewModel = GroupListViewModel(store: store, presence: presence)

        await viewModel.load()

        let first = try #require(viewModel.groups.first { $0.id == "g1" })
        let second = try #require(viewModel.groups.first { $0.id == "g2" })
        #expect(viewModel.onlineCount(first) == L10n.groupPresenceOnline.string(0))
        #expect(viewModel.onlineCount(second) == L10n.groupPresenceOnline.string(1))
    }

    @Test("An id a row does not list cannot inflate its online count")
    func onlineCountIgnoresIdsForMembersItDoesNotShow() async throws {
        let sara = GroupMember(id: "m1", name: "Sara")
        // "m9" has left the group: the provider still lists it, and the count must not follow it.
        let presence = FakePresenceProvider(onlineMemberIds: ["g1": ["m1", "m9"]])
        let viewModel = GroupListViewModel(
            store: InMemoryGroupStore(seededWith: [group(members: [sara])]), presence: presence
        )

        await viewModel.load()

        let loaded = try #require(viewModel.groups.first)
        #expect(
            viewModel.onlineCount(loaded) == L10n.groupPresenceOnline.string(1),
            "only the members the row actually shows are counted"
        )
    }

    @Test("A restarted create retries the same committed logical group")
    func logicalGroupRetrySurvivesViewModelRestart() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("f016-retry-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let firstStore = FileGroupStore(directory: directory)
        let caller = InMemoryGroupModeratorAssignmentCaller()
        let firstViewModel = GroupListViewModel(
            store: firstStore,
            ownerUid: "student-1",
            assignmentCaller: caller
        )
        firstViewModel.name = "Databases"
        firstViewModel.subject = "Databases"

        await caller.simulateResponseLossAfterNextCommit()
        await firstViewModel.create(ownerName: "Sara Ali")
        // No Cloud Functions on the Spark plan: the group is kept on the device and moderation stays off.
        #expect(try await firstStore.all().count == 1)

        let restartedStore = FileGroupStore(directory: directory)
        let restartedViewModel = GroupListViewModel(
            store: restartedStore,
            ownerUid: "student-1",
            assignmentCaller: caller
        )
        restartedViewModel.name = "A different retry label"
        restartedViewModel.subject = " databases "
        await restartedViewModel.create(ownerName: "Sara Ali")

        let assigned = await caller.assigned
        let attemptedGroupIDs = await caller.attemptedGroupIDs
        #expect(assigned.count == 1)
        #expect(assigned.values.first?.moderatorUid == "admin-test")
        #expect(attemptedGroupIDs.count == 2)
        #expect(attemptedGroupIDs[0] == attemptedGroupIDs[1])
        let persisted = try await restartedStore.all()
        #expect(persisted.count == 1)
        #expect(persisted[0].id == attemptedGroupIDs[0])
        #expect(persisted[0].name == "Databases")
    }

    @Test("Retrying an existing local subject preserves local members and chat data")
    func retryPreservesExistingLocalGroupData() async throws {
        let stableID = GroupLogicalIdentity.groupID(ownerUid: "student-1", subject: "Databases")
        var existing = StudyGroup(
            id: stableID,
            name: "Old local name",
            inviteCode: "OLD123",
            subject: "Databases",
            members: [
                GroupMember(name: "Sara Ali", isOwner: true),
                GroupMember(name: "Omar", isOwner: false),
            ],
            messages: [GroupMessage(id: "m1", senderName: "Omar", text: "Keep this")]
        )
        existing.resources = [GroupResource(id: "r1", kind: .summary, referenceId: "summary-1", title: "Keep resource", pinnedBy: "Sara Ali")]
        let store = InMemoryGroupStore(seededWith: [existing])
        let caller = InMemoryGroupModeratorAssignmentCaller()
        let viewModel = GroupListViewModel(
            store: store,
            ownerUid: "student-1",
            assignmentCaller: caller
        )
        viewModel.name = "Canonical name"
        viewModel.subject = " databases "

        await viewModel.create(ownerName: "Sara Ali")

        let persisted = try await store.all()
        #expect(persisted.count == 1)
        #expect(persisted[0].id == stableID)
        #expect(persisted[0].name == "Canonical name")
        #expect(persisted[0].members.count == 2)
        #expect(persisted[0].messages.count == 1)
        #expect(persisted[0].resources.count == 1)
    }
}

@Suite("Group board (F09)")
@MainActor
struct GroupDetailViewModelTests {

    @Test("Sharing a deck shares it once, and its sharer can take it back")
    func shareAndRemove() async throws {
        let deck = Deck(title: "Hashing")
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Group",
                members: [GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara")]
            )
        ])
        let viewModel = GroupDetailViewModel(
            groupId: "g1",
            store: store,
            decks: InMemoryDeckStore(seededWith: [deck])
        )
        await viewModel.load()

        await viewModel.pin(deck, by: "Sara Ali")
        await viewModel.pin(deck, by: "Sara Ali")
        #expect(viewModel.resources.count == 1, "the same deck is shared once")
        #expect(viewModel.resources.first?.pinnedBy == "Sara Ali")
        #expect(viewModel.resources.first?.kind == .deck)

        let resource = try #require(viewModel.resources.first)
        #expect(viewModel.canRemove(resource, uid: "uid_sara", name: "Sara Ali"),
                "the member who shared it may take it back")
        await viewModel.unpin(resource, uid: "uid_sara", name: "Sara Ali")
        #expect(viewModel.resources.isEmpty)
    }

    @Test("Only decks not already shared are offered")
    func availableDecksExcludeShared() async {
        let a = Deck(title: "A")
        let b = Deck(title: "B")
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Group",
                resources: [GroupResource(kind: .deck, referenceId: a.id, title: a.title, pinnedBy: "Omar")]
            )
        ])
        let viewModel = GroupDetailViewModel(
            groupId: "g1", store: store, decks: InMemoryDeckStore(seededWith: [a, b])
        )
        await viewModel.load()

        let available = await viewModel.availableDecks()
        #expect(available.map(\.title) == [b.title])
    }

    @Test("The owner is recognised as the host")
    func hostIsTheOwner() async {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(id: "g1", name: "Group", members: [GroupMember(name: "Sara", isOwner: true)])
        ])
        let viewModel = GroupDetailViewModel(
            groupId: "g1", store: store, materials: InMemoryMaterialStore()
        )
        await viewModel.load()

        #expect(viewModel.isHost(uid: nil, name: "Sara"))
        #expect(viewModel.isHost(uid: nil, name: "Omar") == false)
    }

    // MARK: Presence

    @Test("The board's presence comes from the provider, not the stored flags")
    func presenceComesFromTheProvider() async {
        // The stored flag says OFFLINE and the provider says online: the board must believe the provider.
        let sara = GroupMember(id: "m1", name: "Sara", isOnline: false)
        let presence = FakePresenceProvider(onlineMemberIds: ["g1": ["m1"]])
        let (viewModel, provider) = await board(members: [sara], presence: presence)

        await observeUntilFinished(viewModel, provider: provider, presence: presence)

        #expect(viewModel.onlineMemberIds == ["m1"])
        #expect(viewModel.isOnline(sara))
    }

    @Test("The online count is what the provider reports")
    func onlineCountComesFromTheProvider() async {
        // Both are flagged online in the store; the provider reports only one of them.
        let sara = GroupMember(id: "m1", name: "Sara", isOnline: true)
        let omar = GroupMember(id: "m2", name: "Omar", isOnline: true)
        let presence = FakePresenceProvider(onlineMemberIds: ["g1": ["m1"]])
        let (viewModel, provider) = await board(members: [sara, omar], presence: presence)

        await observeUntilFinished(viewModel, provider: provider, presence: presence)

        #expect(viewModel.onlineCount == 1)
        #expect(viewModel.isOnline(sara))
        #expect(viewModel.isOnline(omar) == false)
    }

    @Test("An id the board does not list cannot inflate its online count")
    func onlineCountIgnoresIdsForMembersItDoesNotShow() async {
        let sara = GroupMember(id: "m1", name: "Sara")
        // "m9" has left the group: the provider still lists it, and the count must not follow it.
        let presence = FakePresenceProvider(onlineMemberIds: ["g1": ["m1", "m9"]])
        let (viewModel, provider) = await board(members: [sara], presence: presence)

        await observeUntilFinished(viewModel, provider: provider, presence: presence)

        #expect(viewModel.onlineMemberIds == ["m1", "m9"], "the provider's answer is reported as given")
        #expect(viewModel.onlineCount == 1, "but only the members on screen are counted")
    }

    @Test("A presence update while the board is open changes what it shows")
    func streamUpdatesChangeTheBoard() async {
        let sara = GroupMember(id: "m1", name: "Sara")
        let omar = GroupMember(id: "m2", name: "Omar")
        let presence = FakePresenceProvider(onlineMemberIds: ["g1": []])
        let (viewModel, provider) = await board(members: [sara, omar], presence: presence)

        // Two updates AFTER the subscription exists, so they arrive as updates rather than as the
        // snapshot the subscription started with — and the board must end on the second one.
        await observeUntilFinished(
            viewModel, provider: provider, presence: presence, updates: [["m1"], ["m2"]]
        )

        #expect(viewModel.isOnline(omar))
        #expect(viewModel.isOnline(sara) == false, "the later update is the one on screen")
    }

    /// A board watching one group, with a provider the test drives.
    private func board(
        members: [GroupMember],
        presence: FakePresenceProvider
    ) async -> (GroupDetailViewModel, SubscriptionSignallingPresenceProvider) {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(id: "g1", name: "Group", members: members)
        ])
        let provider = SubscriptionSignallingPresenceProvider(wrapping: presence)
        let viewModel = GroupDetailViewModel(
            groupId: "g1", store: store, materials: InMemoryMaterialStore(), presence: provider
        )
        await viewModel.load()
        return (viewModel, provider)
    }

    /// Watches the board once, and returns only once everything it was sent has been applied.
    ///
    /// There is no sleep here and no timing assumption, which is the whole point of the order below:
    /// `waitUntilSubscribed()` returns on a REAL signal from the provider, so every update below is
    /// emitted after the subscription exists; `finishUpdates(in:)` ends the stream, which is what makes
    /// `observePresence()` return; and because the board applies each value as it receives it, returning
    /// from that call means every value sent before the finish is already in the view model.
    private func observeUntilFinished(
        _ viewModel: GroupDetailViewModel,
        provider: SubscriptionSignallingPresenceProvider,
        presence: FakePresenceProvider,
        updates: [Set<String>] = []
    ) async {
        let watching = Task { await viewModel.observePresence() }
        await provider.waitUntilSubscribed()
        for update in updates {
            presence.setOnline(update, in: "g1")
        }
        presence.finishUpdates(in: "g1")
        await watching.value
    }
}

@Suite("Group chat (F09)")
@MainActor
struct GroupChatViewModelTests {

    private func model() async -> (GroupChatViewModel, InMemoryGroupStore) {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(id: "g1", name: "Group", members: [GroupMember(name: "Sara Ali", isOwner: true)])
        ])
        let viewModel = GroupChatViewModel(groupId: "g1", store: store, me: "Sara Ali")
        await viewModel.load()
        return (viewModel, store)
    }

    @Test("Sending a message appends it, trimmed, and clears the draft")
    func sendAppends() async throws {
        let (viewModel, store) = await model()
        viewModel.draft = "  Anyone free at 6?  "

        await viewModel.send()

        #expect(viewModel.draft.isEmpty)
        #expect(viewModel.messages.count == 1)
        #expect(viewModel.messages.first?.text == "Anyone free at 6?")
        #expect(try await store.group(id: "g1")?.messages.count == 1)
    }

    @Test("A blank draft is never sent")
    func blankDraftIsRefused() async throws {
        let (viewModel, store) = await model()
        viewModel.draft = "   "
        #expect(viewModel.canSend == false)

        await viewModel.send()

        #expect(try await store.group(id: "g1")?.messages.isEmpty == true)
    }

    @Test("A message is recognised as the student's own")
    func ownMessagesAreRecognised() async {
        let (viewModel, _) = await model()
        viewModel.draft = "Mine"
        await viewModel.send()

        #expect(viewModel.isMine(viewModel.messages[0]))
        #expect(viewModel.isMine(GroupMessage(senderName: "Omar", text: "Theirs")) == false)
    }
}

@Suite("Live group quiz (F09)")
@MainActor
struct LiveQuizViewModelTests {

    private func quiz(id: String = "q1", questions: Int = 3) -> Quiz {
        Quiz(
            id: id,
            title: "Normalisation",
            questionType: .multipleChoice,
            questions: (0..<questions).map { index in
                QuizQuestion(
                    stem: "Question \(index)",
                    options: ["Correct", "Wrong 1", "Wrong 2", "Wrong 3"],
                    correctOptionIndex: 0,
                    explanation: "Because.",
                    topic: "topic-\(index)",
                    provenance: AIProvenance(materialId: "m", pageNumbers: [1], confidence: .high)
                )
            }
        )
    }

    private func model(seeded: [Quiz]) async -> LiveQuizViewModel {
        let store = InMemoryQuizStore(seededWith: seeded)
        let group = StudyGroup(
            name: "Database revision",
            members: [
                GroupMember(name: "Sara Ali", isOwner: true),
                GroupMember(name: "Omar"),
            ]
        )
        let viewModel = LiveQuizViewModel(group: group, me: "Sara Ali", quizStore: store)
        await viewModel.load()
        return viewModel
    }

    @Test("The host starts the quiz and opens the first question")
    func startOpensFirstQuestion() async {
        let viewModel = await model(seeded: [quiz()])

        viewModel.start()

        #expect(viewModel.phase == .question)
        #expect(viewModel.currentQuestion?.stem == "Question 0")
        #expect(viewModel.session?.questions.count == 3, "the whole quiz when the limit exceeds it")
    }

    @Test("Answering scores the student and reveals the answer")
    func answeringScores() async {
        let viewModel = await model(seeded: [quiz()])
        viewModel.start()

        viewModel.answer(0)   // correct

        #expect(viewModel.phase == .revealed)
        #expect(viewModel.session?.myPlayer?.score == 1)
        #expect(viewModel.session?.allAnswered == true, "the others answered too")
    }

    @Test("A wrong answer does not score")
    func wrongAnswerScoresNothing() async {
        let viewModel = await model(seeded: [quiz()])
        viewModel.start()

        viewModel.answer(1)   // wrong

        #expect(viewModel.session?.myPlayer?.score == 0)
        #expect(viewModel.phase == .revealed)
    }

    @Test("Running out of time reveals the answer without one")
    func timeoutReveals() async {
        let viewModel = await model(seeded: [quiz()])
        viewModel.start()

        // Tick past the whole question clock.
        for _ in 0..<(LiveQuizSession.questionSeconds + 1) { await viewModel.tick() }

        #expect(viewModel.phase == .revealed)
        #expect(viewModel.session?.myPlayer?.score == 0)
    }

    @Test("Advancing runs the questions and ends on the leaderboard")
    func advanceToResults() async {
        let viewModel = await model(seeded: [quiz(questions: 2)])
        viewModel.start()

        viewModel.answer(0)
        viewModel.advance()
        #expect(viewModel.phase == .question)
        #expect(viewModel.currentQuestion?.stem == "Question 1")

        viewModel.answer(0)
        viewModel.advance()
        #expect(viewModel.phase == .results)
    }

    @Test("The leaderboard ranks by score and the topic bars cover every answer")
    func leaderboardAndTopics() async {
        let viewModel = await model(seeded: [quiz(questions: 2)])
        viewModel.start()
        viewModel.answer(0)   // correct — the student scores
        viewModel.advance()
        viewModel.answer(0)   // correct again
        viewModel.advance()

        #expect(viewModel.phase == .results)
        #expect(viewModel.leaderboard.first?.id == viewModel.session?.myPlayerId, "2/2 leads")
        #expect(viewModel.topicScores.count == 2, "one bar per attempted topic")
    }

    @Test("A rematch clears the scores and returns to question one")
    func rematchResets() async {
        let viewModel = await model(seeded: [quiz(questions: 2)])
        viewModel.start()
        viewModel.answer(0)
        viewModel.advance()
        viewModel.answer(1)
        viewModel.advance()
        #expect(viewModel.session?.myPlayer?.score == 1)

        viewModel.rematch()

        #expect(viewModel.phase == .question)
        #expect(viewModel.session?.currentIndex == 0)
        #expect(viewModel.session?.myPlayer?.score == 0)
        #expect(viewModel.session?.answers.isEmpty == true)
    }

    @Test("The lobby offers no start when the student has no saved quizzes")
    func noQuizzes() async {
        let viewModel = await model(seeded: [])

        #expect(viewModel.hasQuizzes == false)
        viewModel.start()
        #expect(viewModel.session == nil, "nothing to start without a quiz")
    }

    // MARK: Disconnect and resync

    @Test("A reconnect restores the score and leaves the session exactly as it was")
    func resyncRestoresTheScore() async throws {
        let viewModel = await model(seeded: [quiz()])
        viewModel.start()

        // One RIGHT answer and one WRONG one, then on to the third question without answering it. That
        // gives the score something to be counted from (both kinds of record) and leaves `hasAnswered`
        // false on a question that HAS answered siblings — which is only correct if the derivation reads
        // the current question's record rather than any record at all.
        viewModel.answer(0)
        viewModel.advance()
        viewModel.answer(1)
        viewModel.advance()

        let before = try #require(viewModel.session)
        let myId = before.myPlayerId
        let scoreBefore = try #require(before.myPlayer).score
        let leaderboardBefore = before.leaderboard.map(\.id)
        let answersBefore = before.answers

        #expect(before.players.count >= 2, "the fixture really has a second player to compete with")
        #expect(scoreBefore == 1, "one right answer of the two attempted")
        #expect(before.myPlayer?.hasAnswered == false, "nothing has been answered on this question yet")

        viewModel.playerDisconnected(playerId: myId)

        #expect(viewModel.session?.myPlayer?.isDisconnected == true, "the player is marked as gone")
        #expect(viewModel.session?.myPlayer?.score == scoreBefore, "a disconnect does not touch the score")

        viewModel.playerRejoined(playerId: myId)

        let after = try #require(viewModel.session)
        #expect(after.myPlayer?.isDisconnected == false, "present again")
        #expect(
            after.myPlayer?.score == scoreBefore,
            "the same score — re-derived, not reset, not doubled"
        )
        #expect(
            after.myPlayer?.hasAnswered == false,
            "no record for THIS question, so nothing carries over from the earlier ones"
        )
        #expect(after.leaderboard.map(\.id) == leaderboardBefore, "the order did not move")
        #expect(after.answers == answersBefore, "the recorded answers are untouched")
        #expect(after.phase == before.phase)
        #expect(after.currentIndex == before.currentIndex)
        #expect(after.secondsRemaining == before.secondsRemaining)
        #expect(after == before, "and the session is the very value it was before the disconnect")
    }

    @Test("A player reconnecting mid-question keeps the answer they gave")
    func resyncMidQuestionKeepsTheAnswer() async throws {
        let viewModel = await model(seeded: [quiz()])
        viewModel.start()
        viewModel.answer(0)

        let before = try #require(viewModel.session)
        #expect(before.myPlayer?.hasAnswered == true)
        #expect(before.phase == .revealed)

        viewModel.playerDisconnected(playerId: before.myPlayerId)
        viewModel.playerRejoined(playerId: before.myPlayerId)

        let after = try #require(viewModel.session)
        #expect(after.myPlayer?.isDisconnected == false)
        #expect(after.myPlayer?.hasAnswered == true, "this is the question's own record being re-read")
        #expect(after.selectedOption == before.selectedOption, "a revealed answer stays revealed")
        #expect(after == before, "the session is exactly as it was")
    }

    @Test("An unknown player id is a no-op for both calls")
    func disconnectAndRejoinIgnoreAnUnknownPlayer() async throws {
        let viewModel = await model(seeded: [quiz()])
        viewModel.start()
        viewModel.answer(1)

        let before = try #require(viewModel.session)

        viewModel.playerDisconnected(playerId: "nobody-in-this-session")
        viewModel.playerRejoined(playerId: "nobody-in-this-session")

        // The whole session is compared, because "no-op" has to mean every field — not merely the one an
        // unknown id could never have matched.
        #expect(viewModel.session == before)
    }
}

// MARK: - Test doubles

/// A `PresenceProvider` that reports when a subscriber has taken out a stream.
///
/// The board takes its subscription inside a CHILD task of its own observation, and child tasks are not
/// main-actor isolated — so "the observation was started" and "the provider has been asked for a stream"
/// are two different moments, and no number of `Task.yield()`s on the test's main actor makes the second
/// one certain. Ending a stream nobody has subscribed to yet would leave the observation waiting for
/// ever, so a test that intends to end one has to be able to WAIT for the subscription instead of
/// guessing at it.
///
/// That is the only thing this wrapper adds: every presence answer still comes from the
/// `FakePresenceProvider` inside it, and the stream handed back is that provider's own.
private final class SubscriptionSignallingPresenceProvider: PresenceProvider, @unchecked Sendable {

    private struct State {
        var hasSubscribed = false
        var waiters: [CheckedContinuation<Void, Never>] = []
    }

    private let inner: any PresenceProvider
    private let state = Mutex(State())

    init(wrapping inner: any PresenceProvider) {
        self.inner = inner
    }

    func onlineMemberIds(in groupId: String) async -> Set<String> {
        await inner.onlineMemberIds(in: groupId)
    }

    func presenceChanges(in groupId: String) -> AsyncStream<Set<String>> {
        // Subscribe to the inner provider FIRST, so that by the time a waiting test is woken the
        // subscription really exists and ending the stream cannot miss it.
        let stream = inner.presenceChanges(in: groupId)

        let waiters: [CheckedContinuation<Void, Never>] = state.withLock { state in
            state.hasSubscribed = true
            let waiters = state.waiters
            state.waiters = []
            return waiters
        }
        for waiter in waiters { waiter.resume() }

        return stream
    }

    /// Suspends until the screen under test has asked for a stream; returns at once after that.
    func waitUntilSubscribed() async {
        if state.withLock({ $0.hasSubscribed }) { return }

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let alreadySubscribed: Bool = state.withLock { state in
                guard !state.hasSubscribed else { return true }
                state.waiters.append(continuation)
                return false
            }
            if alreadySubscribed { continuation.resume() }
        }
    }
}

// MARK: - Member identity (uid)

@Suite("Group member identity (F09)")
struct GroupMemberIdentityTests {

    private func group(members: [GroupMember]) -> StudyGroup {
        StudyGroup(id: "g1", name: "Database revision", members: members)
    }

    // MARK: Coding

    @Test("A member round-trips through JSON with its uid")
    func uidRoundTrips() throws {
        let member = GroupMember(name: "Sara Ali", isOwner: true, isOnline: true, uid: "uid_sara")
        let data = try JSONEncoder().encode(member)
        let decoded = try JSONDecoder().decode(GroupMember.self, from: data)

        #expect(decoded == member)
        #expect(decoded.uid == "uid_sara")
    }

    @Test("A member stored before uids existed still decodes, with no uid invented for it")
    func legacyMemberDecodes() throws {
        let legacy = Data("""
        { "id": "m1", "name": "Omar", "isOwner": false, "isOnline": true }
        """.utf8)

        let member = try JSONDecoder().decode(GroupMember.self, from: legacy)

        #expect(member.name == "Omar")
        #expect(member.isOnline)
        #expect(member.uid == nil)
    }

    @Test("A group stored before uids existed still decodes, and reports that its host is a legacy one")
    func legacyGroupDecodes() throws {
        let legacy = Data("""
        {
          "id": "g1",
          "name": "Database revision",
          "coverSeed": 12,
          "inviteCode": "ABC234",
          "members": [ { "id": "m1", "name": "Sara Ali", "isOwner": true, "isOnline": true } ],
          "messages": [],
          "resources": [],
          "createdAt": 0,
          "updatedAt": 0
        }
        """.utf8)

        let group = try JSONDecoder().decode(StudyGroup.self, from: legacy)

        #expect(group.owner?.name == "Sara Ali")
        #expect(group.owner?.uid == nil, "a legacy owner keeps no uid")
        #expect(group.hostNeedsMigration, "host rights here rest on a display name")
    }

    // MARK: Identity

    @Test("A member is resolved by uid, and a namesake with a different uid is not that member")
    func uidBeatsName() {
        let board = group(members: [
            GroupMember(id: "m1", name: "Omar", uid: "uid_omar"),
            GroupMember(id: "m2", name: "Layla", uid: "uid_layla"),
        ])

        #expect(board.member(uid: "uid_omar", named: "Somebody Else")?.id == "m1", "the uid decides")
        #expect(board.member(uid: "uid_stranger", named: "Omar") == nil, "another uid is not Omar")
        #expect(board.member(uid: nil, named: "Omar") == nil, "an own-uid member is not matched by name")
    }

    @Test("A legacy member with no uid is still matched by name")
    func legacyNameFallback() {
        let board = group(members: [GroupMember(id: "m1", name: "Omar")])

        #expect(board.member(uid: "uid_anyone", named: "Omar")?.id == "m1")
        #expect(board.member(uid: nil, named: "omar")?.id == "m1", "matching ignores case")
        #expect(board.member(uid: "uid_anyone", named: "Layla") == nil)
    }

    @Test("Duplicate detection uses the uid, so two classmates who share a name are two members")
    func duplicateDetectionUsesUid() {
        let board = group(members: [
            GroupMember(name: "Omar", uid: "uid_a"),
            GroupMember(name: "Omar", uid: "uid_b"),
        ])

        #expect(board.contains(memberWithUid: "uid_a", named: "Omar"))
        #expect(board.contains(memberWithUid: "uid_b", named: "Omar"))
        #expect(board.contains(memberWithUid: "uid_c", named: "Omar") == false)
        #expect(board.contains(memberNamed: "Omar"), "the name path still matches, for legacy members")
    }

    // MARK: Host authorisation

    @Test("The host is the owner resolved by uid, never by the name typed beside it")
    func hostByUid() {
        let board = group(members: [
            GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara"),
            GroupMember(name: "Omar", uid: "uid_omar"),
        ])

        #expect(board.isHost(uid: "uid_sara", named: "Whoever"))
        #expect(board.isHost(uid: "uid_omar", named: "Sara Ali") == false,
                "knowing the owner's name does not make Omar the host")
        #expect(board.isHost(uid: "uid_nobody", named: "Sara Ali") == false)
        #expect(board.isHost(uid: nil, named: "Sara Ali") == false,
                "a uid-backed owner is not matched by name")
    }

    @Test("Two users with the same display name: only the owner's uid is host")
    func sameDisplayName() {
        let board = group(members: [
            GroupMember(name: "Omar", isOwner: true, uid: "uid_owner"),
            GroupMember(name: "Omar", uid: "uid_namesake"),
        ])

        #expect(board.isHost(uid: "uid_owner", named: "Omar"))
        #expect(board.isHost(uid: "uid_namesake", named: "Omar") == false, "a namesake is not the host")
    }

    @Test("A missing uid fails safe, and a legacy group says its host rights rest on a name")
    func missingUidFailsSafe() {
        let legacy = group(members: [GroupMember(name: "Sara Ali", isOwner: true)])

        #expect(legacy.isHost(uid: nil, named: "Sara Ali"), "the legacy name path still works")
        #expect(legacy.isHost(uid: "uid_anyone", named: "Sara Ali"), "a uid-less owner falls back to the name")
        #expect(legacy.isHost(uid: "uid_anyone", named: "Stranger") == false)
        #expect(legacy.hostNeedsMigration)

        let modern = group(members: [GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara")])
        #expect(modern.isHost(uid: "uid_sara", named: "Sara Ali"))
        #expect(modern.hostNeedsMigration == false, "a uid-backed owner needs no migration")
        #expect(modern.isHost(uid: "uid_stranger", named: "Sara Ali") == false)
    }

    @Test("A group with no owner has no host")
    func noOwnerNoHost() {
        let board = group(members: [GroupMember(name: "Omar", uid: "uid_omar")])

        #expect(board.isHost(uid: "uid_omar", named: "Omar") == false)
        #expect(board.hostNeedsMigration == false, "no owner is not a migration case")
    }
}

// MARK: - Board resources

@Suite("Group board resources (F09)")
struct GroupBoardResourceTests {

    private func group(resources: [GroupResource] = []) -> StudyGroup {
        StudyGroup(id: "g1", name: "Database revision", resources: resources)
    }

    @Test("Every kind of artefact can sit on the board", arguments: GroupResourceKind.allCases)
    func everyKindPins(kind: GroupResourceKind) {
        let board = group(resources: [
            GroupResource(kind: kind, referenceId: "ref-1", title: "Whatever", pinnedBy: "Sara Ali")
        ])

        #expect(board.contains(resourceReferenceId: "ref-1", kind: kind))
    }

    @Test("Pinning the same artefact twice is refused, per kind")
    func duplicatePinningIsRefused() {
        let board = group(resources: [
            GroupResource(kind: .deck, referenceId: "d1", title: "Hashing", pinnedBy: "Sara Ali")
        ])

        #expect(board.contains(resourceReferenceId: "d1", kind: .deck))
        #expect(board.contains(resourceReferenceId: "d1", kind: .material) == false,
                "the same id under another kind is a different reference")
    }

    @Test("Each kind draws its own glyph, so one pin list can tell them apart")
    func kindsHaveDistinctSymbols() {
        let symbols = GroupResourceKind.allCases.map(\.symbolName)

        #expect(symbols.allSatisfy { !$0.isEmpty })
        #expect(Set(symbols).count == GroupResourceKind.allCases.count, "no two kinds share a glyph")
    }

    @Test("A resource keeps the kind it points at, the artefact id and who pinned it")
    func resourceKeepsItsProvenance() {
        let resource = GroupResource(kind: .quiz, referenceId: "q1", title: "Week 3", pinnedBy: "Omar")

        #expect(resource.kind == .quiz)
        #expect(resource.referenceId == "q1")
        #expect(resource.title == "Week 3")
        #expect(resource.pinnedBy == "Omar")
    }
}

// MARK: - Exam countdown

@Suite("Group exam countdown (F09)")
struct GroupExamCountdownTests {

    private let calendar = Calendar(identifier: .gregorian)

    /// A date at a chosen hour, built through the same calendar the assertion uses, so "whole calendar
    /// days" is decided by the DATE and not by the clock the suite happens to run at.
    private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))
            ?? Date(timeIntervalSince1970: 0)
    }

    private func group(examAt: Date?, title: String? = nil) -> StudyGroup {
        StudyGroup(id: "g1", name: "Database revision", examTitle: title, examAt: examAt)
    }

    @Test("A group with no exam date reports none")
    func noExam() {
        let board = group(examAt: nil)

        #expect(board.examState(from: day(2026, 5, 1), calendar: calendar) == .none)
        #expect(board.hasExam == false)
    }

    @Test("The exam is today when the date matches, whatever the time of day")
    func today() {
        let state = group(examAt: day(2026, 5, 1, hour: 9))
            .examState(from: day(2026, 5, 1, hour: 23), calendar: calendar)

        #expect(state == .today)
        #expect(state.isAhead, "today has not gone yet")
    }

    @Test("An exam tomorrow is one day away even at 23:00 the night before")
    func tomorrowIsOneDayAway() {
        let state = group(examAt: day(2026, 5, 2, hour: 9))
            .examState(from: day(2026, 5, 1, hour: 23), calendar: calendar)

        #expect(state == .upcoming(days: 1), "whole calendar days, not elapsed hours")
    }

    @Test("A distant exam counts the whole days ahead")
    func upcoming() {
        let state = group(examAt: day(2026, 5, 11))
            .examState(from: day(2026, 5, 1), calendar: calendar)

        #expect(state == .upcoming(days: 10))
        #expect(state.isAhead)
    }

    @Test("A passed exam reports how long ago it was, and never reads as ahead")
    func passed() {
        let state = group(examAt: day(2026, 4, 29))
            .examState(from: day(2026, 5, 1), calendar: calendar)

        #expect(state == .passed(days: 2))
        #expect(state.isAhead == false)
    }

    @Test("The four states are distinguishable, and only the live ones count as ahead")
    func statesAreDistinct() {
        #expect(StudyGroup.ExamState.upcoming(days: 3).isAhead)
        #expect(StudyGroup.ExamState.today.isAhead)
        #expect(StudyGroup.ExamState.passed(days: 1).isAhead == false)
        #expect(StudyGroup.ExamState.none.isAhead == false)
        #expect(StudyGroup.ExamState.upcoming(days: 1) != StudyGroup.ExamState.passed(days: 1))
    }

    @Test("The exam date and title survive a JSON round-trip")
    func examRoundTrips() throws {
        let original = group(examAt: day(2026, 5, 11), title: "Databases final")

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StudyGroup.self, from: data)

        #expect(decoded.examAt == original.examAt)
        #expect(decoded.examTitle == "Databases final")
    }

    @Test("A group stored before the exam fields existed still decodes, with no exam invented")
    func legacyGroupHasNoExam() throws {
        let legacy = Data("""
        {
          "id": "g1",
          "name": "Database revision",
          "coverSeed": 12,
          "inviteCode": "ABC234",
          "members": [],
          "messages": [],
          "resources": [],
          "createdAt": 0,
          "updatedAt": 0
        }
        """.utf8)

        let board = try JSONDecoder().decode(StudyGroup.self, from: legacy)

        #expect(board.examAt == nil)
        #expect(board.examTitle == nil)
        #expect(board.hasExam == false)
        #expect(board.examState(from: day(2026, 5, 1), calendar: calendar) == .none)
    }
}

// MARK: - Unread chat

@Suite("Group unread chat (F09)")
struct GroupUnreadChatTests {

    private let early = Date(timeIntervalSince1970: 1_000)
    private let late = Date(timeIntervalSince1970: 2_000)

    private func message(_ text: String, at moment: Date) -> GroupMessage {
        GroupMessage(senderName: "Omar", text: text, sentAt: moment)
    }

    private func group(messages: [GroupMessage], markers: [GroupReadMarker] = []) -> StudyGroup {
        StudyGroup(id: "g1", name: "Database revision", messages: messages, readMarkers: markers)
    }

    @Test("A member who has never opened the chat has everything unread")
    func noMarkerMeansAllUnread() {
        let board = group(messages: [message("a", at: early), message("b", at: late)])

        #expect(board.unreadMessageCount(uid: "uid_sara", named: "Sara Ali") == 2)
        #expect(board.hasUnreadChat(uid: "uid_sara", named: "Sara Ali"))
    }

    @Test("A read marker clears only the messages that were already there")
    func markerClearsWhatItCovers() {
        let board = group(
            messages: [message("a", at: early), message("b", at: late)],
            markers: [GroupReadMarker(memberUid: "uid_sara", memberName: "Sara Ali", lastReadAt: early)]
        )

        #expect(board.unreadMessageCount(uid: "uid_sara", named: "Sara Ali") == 1,
                "the message sent after she read is still unread")
    }

    @Test("A group with no messages has nothing unread, marker or not")
    func emptyChatIsNeverUnread() {
        #expect(group(messages: []).hasUnreadChat(uid: "uid_sara", named: "Sara Ali") == false)
    }

    @Test("Marking the chat read clears it, and does not add a second marker")
    func markingReadIsIdempotent() {
        var board = group(
            messages: [message("a", at: early)],
            markers: [GroupReadMarker(memberUid: "uid_sara", memberName: "Sara Ali", lastReadAt: early)]
        )

        board.markChatRead(uid: "uid_sara", named: "Sara Ali", at: late)
        board.markChatRead(uid: "uid_sara", named: "Sara Ali", at: late)

        #expect(board.readMarkers.count == 1, "one marker per person, however often they read")
        #expect(board.readMarkers.first?.lastReadAt == late, "the marker moves forward")
        #expect(board.hasUnreadChat(uid: "uid_sara", named: "Sara Ali") == false)
    }

    @Test("A legacy member with no uid gets one marker under their name, matched case-insensitively")
    func legacyMarkerIsByName() {
        var board = group(messages: [message("a", at: early)])

        board.markChatRead(uid: nil, named: "Omar", at: late)
        board.markChatRead(uid: nil, named: "  omar  ", at: late)

        #expect(board.readMarkers.count == 1)
        #expect(board.readMarkers.first?.memberUid == nil, "no uid is invented for a legacy member")
        #expect(board.hasUnreadChat(uid: nil, named: "Omar") == false)
    }

    @Test("Two people with the same display name keep separate read positions when both have uids")
    func namesakesDoNotShareAReadPosition() {
        let board = group(
            messages: [message("a", at: late)],
            markers: [GroupReadMarker(memberUid: "uid_owner", memberName: "Omar", lastReadAt: early)]
        )

        #expect(board.unreadMessageCount(uid: "uid_owner", named: "Omar") == 1)
        #expect(board.readMarker(uid: "uid_namesake", named: "Omar") == nil,
                "the namesake has their own (absent) position, not the owner's")
        #expect(board.unreadMessageCount(uid: "uid_namesake", named: "Omar") == 1)
    }

    @Test("Read markers survive a JSON round-trip")
    func markersRoundTrip() throws {
        let original = group(
            messages: [message("a", at: early)],
            markers: [GroupReadMarker(memberUid: "uid_sara", memberName: "Sara Ali", lastReadAt: late)]
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StudyGroup.self, from: data)

        #expect(decoded.readMarkers == original.readMarkers)
    }

    @Test("A group stored before read markers existed still decodes, with nothing read yet")
    func legacyGroupHasNoMarkers() throws {
        let legacy = Data("""
        {
          "id": "g1",
          "name": "Database revision",
          "coverSeed": 12,
          "inviteCode": "ABC234",
          "members": [],
          "messages": [ { "id": "m1", "senderName": "Omar", "text": "Anyone free at 6?", "sentAt": 0, "isSystem": false } ],
          "resources": [],
          "createdAt": 0,
          "updatedAt": 0
        }
        """.utf8)

        let board = try JSONDecoder().decode(StudyGroup.self, from: legacy)

        #expect(board.readMarkers.isEmpty, "no read position is invented for an existing group")
        #expect(board.messages.count == 1, "the messages that were already there are kept")
        #expect(board.unreadMessageCount(uid: "uid_sara", named: "Sara Ali") == 1)
    }
}

// MARK: - Shared planner and revision streak

@Suite("Group shared planner and streak (F09)")
struct GroupPlannerTests {

    private let calendar = Calendar(identifier: .gregorian)

    private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))
            ?? Date(timeIntervalSince1970: 0)
    }

    private func task(
        _ title: String,
        completedOn: Date? = nil,
        due: Date? = nil,
        createdBy: String = "Sara Ali"
    ) -> GroupTask {
        GroupTask(
            title: title,
            dueAt: due,
            isCompleted: completedOn != nil,
            completedAt: completedOn,
            createdByName: createdBy
        )
    }

    private func group(tasks: [GroupTask]) -> StudyGroup {
        StudyGroup(id: "g1", name: "Database revision", tasks: tasks)
    }

    @Test("Open tasks come before completed ones, and the soonest due comes first")
    func ordering() {
        let board = group(tasks: [
            task("Undated"),
            task("Later", due: day(2026, 5, 20)),
            task("Done", completedOn: day(2026, 5, 1)),
            task("Sooner", due: day(2026, 5, 10)),
        ])

        #expect(board.orderedTasks.map(\.title) == ["Sooner", "Later", "Undated", "Done"],
                "dated open work first, undated next, finished last")
    }

    @Test("Completing stamps the day, and reopening clears it")
    func completionStampsAndClears() {
        var item = task("Read chapter 4")
        #expect(item.completedAt == nil)

        item.setCompleted(true, at: day(2026, 5, 3))
        #expect(item.isCompleted)
        #expect(item.completedAt == day(2026, 5, 3))

        item.setCompleted(false, at: day(2026, 5, 4))
        #expect(item.isCompleted == false)
        #expect(item.completedAt == nil, "a reopened task has no completion day")
    }

    @Test("Only an overdue, still-open task counts as overdue")
    func overdue() {
        let open = task("Open", due: day(2026, 5, 1))
        #expect(open.isOverdue(at: day(2026, 5, 2)))
        #expect(open.isOverdue(at: day(2026, 4, 30)) == false)

        let closed = task("Closed", completedOn: day(2026, 5, 1), due: day(2026, 5, 1))
        #expect(closed.isOverdue(at: day(2026, 5, 2)) == false, "finished work is not overdue")

        #expect(task("Someday").isOverdue(at: day(2026, 5, 2)) == false)
    }

    @Test("Deleting needs to be the author or the group's owner")
    func deletePermission() {
        let board = StudyGroup(
            id: "g1",
            name: "Database revision",
            members: [
                GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara"),
                GroupMember(name: "Omar", uid: "uid_omar"),
            ],
            tasks: [GroupTask(title: "By Omar", createdByUid: "uid_omar", createdByName: "Omar")]
        )
        let byOmar = board.tasks[0]

        #expect(board.canDelete(byOmar, uid: "uid_omar", name: "Omar"), "the author may")
        #expect(board.canDelete(byOmar, uid: "uid_sara", name: "Sara Ali"), "the owner may")
        #expect(board.canDelete(byOmar, uid: "uid_nobody", name: "Layla") == false)
    }

    // MARK: Streak

    // The group's streak is counted in DAYS OF DISCUSSION and has its own suite —
    // `GroupDiscussionStreakTests`. The planner's task-completion streak was deleted with
    // `StudyGroup.revisionStreakDays`: the board shows the discussion streak, so keeping a second
    // streak rule alive here — with a test asserting that chat does NOT feed it — would have left a
    // test that contradicted the feature.

    @Test("Tasks survive a JSON round-trip, and a legacy group decodes with none")
    func tasksRoundTripAndLegacyDecode() throws {
        let original = group(tasks: [
            task("Read chapter 4", completedOn: day(2026, 5, 3), due: day(2026, 5, 5))
        ])
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StudyGroup.self, from: data)

        #expect(decoded.tasks == original.tasks)

        let legacy = Data("""
        {
          "id": "g1",
          "name": "Database revision",
          "coverSeed": 12,
          "inviteCode": "ABC234",
          "members": [],
          "messages": [],
          "resources": [],
          "createdAt": 0,
          "updatedAt": 0
        }
        """.utf8)

        let board = try JSONDecoder().decode(StudyGroup.self, from: legacy)

        #expect(board.tasks.isEmpty, "no task is invented for an existing group")
    }
}

// MARK: - Board restyle copy (F09)

@Suite("Group board restyle copy (F09)")
@MainActor
struct GroupBoardCopyTests {

    /// A board with nothing loaded — the copy and countdown rules below read no state.
    private func board() -> GroupDetailViewModel {
        GroupDetailViewModel(
            groupId: "g1",
            store: InMemoryGroupStore(),
            materials: InMemoryMaterialStore()
        )
    }

    // MARK: Exam countdown

    @Test("The countdown reads 'Today' on the day, and never '0 days'")
    func countdownToday() {
        #expect(board().examCountdownTitle(for: .today) == "Today")
    }

    @Test("One day ahead is singular, and more is plural")
    func countdownAhead() {
        #expect(board().examCountdownTitle(for: .upcoming(days: 1)) == "1 day")
        #expect(board().examCountdownTitle(for: .upcoming(days: 5)) == "5 days")
    }

    @Test("A passed exam counts backwards, singular for one day")
    func countdownPassed() {
        #expect(board().examCountdownTitle(for: .passed(days: 1)) == "1 day ago")
        #expect(board().examCountdownTitle(for: .passed(days: 3)) == "3 days ago")
    }

    @Test("No exam date returns no countdown, because the card shows its own empty state")
    func countdownWithoutADate() {
        #expect(board().examCountdownTitle(for: .none) == "")
    }

    @Test("The countdown phrases resolve from the feature's own copy table")
    func countdownCopyIsLocalised() {
        #expect(GroupCopy.countdownToday == "Today")
        #expect(GroupCopy.countdownOneDay == "1 day")
        #expect(GroupCopy.countdownDays(4) == "4 days")
        #expect(GroupCopy.countdownDaysAgo(4) == "4 days ago")
    }

    // MARK: Exam sheet wording

    @Test("The exam sheet names the feature, and its field asks for the NAME")
    func examSheetAsksForAName() {
        let board = board()

        #expect(board.examCountdownLabel == "Exam countdown", "the sheet's navigation title")
        #expect(board.examNameLabel == "Exam or subject name",
                "the field takes a name; the date has its own row below it")
        #expect(board.examNamePlaceholder == "e.g. Database revision")
        #expect(board.examDateLabel == "Exam date", "unchanged: the date row already said what it is")

        // One string serving both is exactly the bug this pins: the sheet used to ask "When are your
        // exams?" of a field that wanted a name.
        #expect(board.examNameLabel != board.examCountdownLabel)
    }

    @Test("Every word the exam sheet is built from is the new wording, whichever route opens it")
    func examSheetCopySurface() {
        let board = board()

        // The exact set `GroupDetailView.examSheet` passes into `GroupExamSheet` — ONE view, reached from
        // the countdown card's pencil AND from its "Set date" button, so this is the whole surface both
        // routes read.
        let title = board.examCountdownLabel
        let label = board.examNameLabel
        let placeholder = board.examNamePlaceholder
        let date = board.examDateLabel

        #expect(title == "Exam countdown", "the sheet's navigation title, from any route")
        #expect(label == "Exam or subject name", "the field's label, from any route")
        #expect(placeholder == "e.g. Database revision", "the field's example")
        #expect(date == "Exam date", "unchanged: the date row already said what it is")

        // The wording this sheet used to borrow — F06's plan key, "When are your exams?" — asked for the
        // field's CONTENT as if it were the field's label, and it is exactly what a missed route showed.
        // It must not be reachable through any of the four.
        let oldQuestion = "When are your exams?"
        for value in [title, label, placeholder, date] {
            #expect(value != oldQuestion)
        }

        #expect(label.isEmpty == false && placeholder.isEmpty == false,
                "a label or example that resolved to nothing would be a missing key")
    }

    // MARK: Study plan progress

    @Test("The plan progress counts completed out of the total")
    func planProgress() async {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(id: "g1", name: "Group", tasks: [
                GroupTask(title: "Done", isCompleted: true, completedAt: .now, createdByName: "Sara Ali"),
                GroupTask(title: "Open", createdByName: "Sara Ali"),
                GroupTask(title: "Also open", createdByName: "Sara Ali"),
            ])
        ])
        let viewModel = GroupDetailViewModel(
            groupId: "g1", store: store, materials: InMemoryMaterialStore()
        )
        await viewModel.load()

        #expect(viewModel.planProgressTitle() == "1 of 3 done")
    }

    @Test("An empty plan reads '0 of 0 done'")
    func planProgressEmpty() async {
        let store = InMemoryGroupStore(seededWith: [StudyGroup(id: "g1", name: "Group")])
        let viewModel = GroupDetailViewModel(
            groupId: "g1", store: store, materials: InMemoryMaterialStore()
        )
        await viewModel.load()

        #expect(viewModel.planProgressTitle() == "0 of 0 done")
    }

    // MARK: Exam date line

    @Test("The date line carries the title when there is one")
    func examDateLineWithTitle() async throws {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Group",
                examTitle: "Trees revision",
                examAt: Date(timeIntervalSince1970: 1_767_225_600)
            )
        ])
        let viewModel = GroupDetailViewModel(
            groupId: "g1", store: store, materials: InMemoryMaterialStore()
        )
        await viewModel.load()

        let line = try #require(viewModel.examDateLine())
        #expect(line.hasSuffix("Trees revision"))
        #expect(line.contains("·"), "the date and the title are separated")
    }

    @Test("With no title the line is just the date, with no dangling separator")
    func examDateLineWithoutTitle() async throws {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(id: "g1", name: "Group", examAt: Date(timeIntervalSince1970: 1_767_225_600))
        ])
        let viewModel = GroupDetailViewModel(
            groupId: "g1", store: store, materials: InMemoryMaterialStore()
        )
        await viewModel.load()

        let line = try #require(viewModel.examDateLine())
        #expect(line.contains("·") == false)
    }

    @Test("No exam date means no date line at all")
    func examDateLineWithoutADate() async {
        let store = InMemoryGroupStore(seededWith: [StudyGroup(id: "g1", name: "Group")])
        let viewModel = GroupDetailViewModel(
            groupId: "g1", store: store, materials: InMemoryMaterialStore()
        )
        await viewModel.load()

        #expect(viewModel.examDateLine() == nil)
    }
}

// MARK: - Discussion streak

@Suite("Group discussion streak (F09)")
struct GroupDiscussionStreakTests {

    private let calendar = Calendar(identifier: .gregorian)

    private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))
            ?? Date(timeIntervalSince1970: 0)
    }

    @Test("A group that has never talked has no streak")
    func noMessages() {
        #expect(StudyGroup.discussionStreak(sentAt: [], from: day(2026, 5, 10), calendar: calendar) == 0)
    }

    @Test("One message today is a streak of one")
    func oneDay() {
        let streak = StudyGroup.discussionStreak(
            sentAt: [day(2026, 5, 10)], from: day(2026, 5, 10), calendar: calendar
        )
        #expect(streak == 1)
    }

    @Test("Three days of discussion in a row show three")
    func threeConsecutive() {
        let dates = [day(2026, 5, 8), day(2026, 5, 9), day(2026, 5, 10)]
        #expect(StudyGroup.discussionStreak(sentAt: dates, from: day(2026, 5, 10), calendar: calendar) == 3)
    }

    @Test("A missed day resets the streak to one")
    func gapResets() {
        let dates = [day(2026, 5, 6), day(2026, 5, 7), day(2026, 5, 10)]
        #expect(StudyGroup.discussionStreak(sentAt: dates, from: day(2026, 5, 10), calendar: calendar) == 1)
    }

    @Test("Today with nothing sent yet still shows the run up to yesterday")
    func todayNotYetSent() {
        let dates = [day(2026, 5, 8), day(2026, 5, 9)]
        let streak = StudyGroup.discussionStreak(
            sentAt: dates, from: day(2026, 5, 10, hour: 9), calendar: calendar
        )
        #expect(streak == 2, "the streak does not drop until a full day is missed")
    }

    @Test("A whole day missed ends the streak")
    func twoDaysMissed() {
        let dates = [day(2026, 5, 7), day(2026, 5, 8)]
        #expect(StudyGroup.discussionStreak(sentAt: dates, from: day(2026, 5, 10), calendar: calendar) == 0)
    }

    @Test("Several messages on one day count once")
    func sameDayCountsOnce() {
        let dates = [day(2026, 5, 10, hour: 9), day(2026, 5, 10, hour: 17)]
        #expect(StudyGroup.discussionStreak(sentAt: dates, from: day(2026, 5, 10), calendar: calendar) == 1)
    }

    @Test("The group's own messages are what the instance counts")
    func instanceReadsItsOwnMessages() {
        let group = StudyGroup(id: "g1", name: "Group", messages: [
            GroupMessage(senderName: "Sara Ali", text: "Ready?", sentAt: day(2026, 5, 9)),
            GroupMessage(senderName: "Omar", text: "Yes", sentAt: day(2026, 5, 10)),
        ])

        #expect(group.discussionStreakDays(from: day(2026, 5, 10), calendar: calendar) == 2)
        #expect(group.discussionStreakDays(from: day(2026, 5, 12), calendar: calendar) == 0)
    }
}

// MARK: - Leaving

@Suite("Group leaving (F09)")
struct GroupLeavingTests {

    private func group(members: [GroupMember]) -> StudyGroup {
        StudyGroup(id: "g1", name: "Database revision", members: members)
    }

    @Test("The owner cannot leave; a member can; a stranger is not leaving anything")
    func whoMayLeave() {
        let board = group(members: [
            GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara"),
            GroupMember(name: "Omar", uid: "uid_omar"),
        ])

        #expect(board.canLeave(uid: "uid_sara", named: "Sara Ali") == false, "the owner deletes instead")
        #expect(board.canLeave(uid: "uid_omar", named: "Omar"))
        #expect(board.canLeave(uid: "uid_stranger", named: "Someone") == false)
    }

    @Test("Leaving removes that member, frees the seat and touches nobody else")
    func leavingFreesTheSeat() {
        let board = group(members: [
            GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara"),
            GroupMember(name: "Omar", uid: "uid_omar"),
            GroupMember(name: "Lina", uid: "uid_lina"),
        ])

        let left = board.removingMember(uid: "uid_omar", named: "Omar")

        #expect(left.members.count == 2, "the seat is free again")
        #expect(left.contains(memberWithUid: "uid_omar", named: "Omar") == false)
        #expect(left.contains(memberWithUid: "uid_lina", named: "Lina"), "nobody else is affected")
        #expect(left.isHost(uid: "uid_sara", named: "Sara Ali"), "the owner is unchanged")
    }

    @Test("A non-member leaving changes nothing")
    func strangerLeavesNothing() {
        let board = group(members: [GroupMember(name: "Omar", uid: "uid_omar")])
        #expect(board.removingMember(uid: "uid_stranger", named: "Someone").members.count == 1)
    }
}

// MARK: - Delete cascade

@Suite("Group delete cascade (F09)")
struct GroupDeleteCascadeTests {

    @Test("Deleting a group takes its chat, its pins and its planner with it")
    func deleteRemovesEverything() async throws {
        let doomed = StudyGroup(
            id: "g1",
            name: "Database revision",
            inviteCode: "ABC234",
            members: [GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara")],
            messages: [GroupMessage(senderName: "Omar", text: "Anyone free at 6?")],
            resources: [GroupResource(kind: .deck, referenceId: "d1", title: "Hashing", pinnedBy: "Omar")],
            readMarkers: [GroupReadMarker(memberName: "Sara Ali", lastReadAt: .now)],
            tasks: [GroupTask(title: "Read chapter 4", createdByName: "Sara Ali")]
        )
        let store = InMemoryGroupStore(seededWith: [doomed, StudyGroup(id: "g2", name: "Another group")])

        let before = try #require(try await store.group(id: "g1"))
        #expect(before.messages.count == 1 && before.resources.count == 1,
                "the group really does own the chat and the pins before the delete")

        try await store.delete(id: "g1")

        #expect(try await store.group(id: "g1") == nil, "the record is gone")
        #expect(try await store.group(withInviteCode: "ABC234") == nil, "and nothing answers by its code")
        #expect(try await store.all().map(\.id) == ["g2"], "only the other group is left")
    }
}

// MARK: - Owner-only delete, and a group deleted under a member's feet

@Suite("Owner-only delete and deleted groups (F09)")
@MainActor
struct GroupOwnerDeleteTests {

    /// A group with an owner (Sara), another member (Omar), and something of each kind to cascade.
    private func doomed() -> StudyGroup {
        StudyGroup(
            id: "g1",
            name: "Database revision",
            members: [
                GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara"),
                GroupMember(name: "Omar", uid: "uid_omar"),
            ],
            messages: [GroupMessage(senderName: "Omar", text: "Anyone free at 6?")],
            resources: [GroupResource(kind: .deck, referenceId: "d1", title: "Hashing", pinnedBy: "Omar")],
            tasks: [GroupTask(title: "Read chapter 4", createdByName: "Sara Ali")]
        )
    }

    /// Nothing bought, so the plan is Free: one group of five members. Pinned with an in-memory store
    /// rather than left to the default file store, so the usage assertions below cannot pick up a
    /// subscription file from the machine.
    private func freePlan() -> InMemorySubscriptionStore { InMemorySubscriptionStore() }

    @Test("A member's swipe delete does nothing — the MODEL refuses it, not only the hidden button")
    func memberCannotDeleteFromTheList() async throws {
        let store = InMemoryGroupStore(seededWith: [doomed()])
        let viewModel = GroupListViewModel(
            store: store, meUid: "uid_omar", me: "Omar", subscriptions: freePlan()
        )
        await viewModel.load()
        let group = try #require(viewModel.groups.first)

        let removed = await viewModel.delete(group)

        #expect(removed == false, "a non-owner's delete is refused")
        #expect(try await store.group(id: "g1") != nil, "the group is untouched")
        #expect(viewModel.groups.count == 1, "and it is still on the list")
    }

    @Test("A stranger's swipe delete does nothing either")
    func strangerCannotDeleteFromTheList() async throws {
        let store = InMemoryGroupStore(seededWith: [doomed()])
        let viewModel = GroupListViewModel(
            store: store, meUid: "uid_nobody", me: "Nobody", subscriptions: freePlan()
        )
        await viewModel.load()
        let group = try #require(viewModel.groups.first)

        #expect(await viewModel.delete(group) == false)
        #expect(try await store.group(id: "g1") != nil)
    }

    @Test("The owner's delete removes the group, its chat and its pins, and frees the slot")
    func ownerDeleteRemovesAndFreesTheSlot() async throws {
        let store = InMemoryGroupStore(seededWith: [doomed()])
        let viewModel = GroupListViewModel(
            store: store, meUid: "uid_sara", me: "Sara Ali", subscriptions: freePlan()
        )
        await viewModel.load()
        #expect(viewModel.usageTitle == "Private groups used: 1 of 1", "Free allows one, and it is used")
        let group = try #require(viewModel.groups.first)

        let removed = await viewModel.delete(group)

        #expect(removed)
        #expect(try await store.group(id: "g1") == nil,
                "the record is gone — and the chat, the pins and the planner are fields of it")
        #expect(viewModel.usageTitle == "Private groups used: 0 of 1", "the slot is free again")
    }

    @Test("The board refuses a member's delete too")
    func memberCannotDeleteFromTheBoard() async throws {
        let store = InMemoryGroupStore(seededWith: [doomed()])
        let viewModel = GroupDetailViewModel(groupId: "g1", store: store)
        await viewModel.load()

        let removed = await viewModel.deleteGroup(uid: "uid_omar", name: "Omar")

        #expect(removed == false)
        #expect(try await store.group(id: "g1") != nil)
    }

    @Test("A reload that finds the group gone reports it as deleted, so the board can pop")
    func reloadNoticesTheDelete() async throws {
        let store = InMemoryGroupStore(seededWith: [doomed()])
        let viewModel = GroupDetailViewModel(groupId: "g1", store: store)
        await viewModel.load()
        #expect(viewModel.wasDeleted == false, "it is there when the board opens")

        // The owner deletes it — this store is where that lands for everyone on the device.
        try await store.delete(id: "g1")
        await viewModel.reload()

        #expect(viewModel.wasDeleted, "the board knows to leave, and the list explains why")
    }

    @Test("A reload leaves the board on screen until the answer arrives")
    func reloadDoesNotBlankTheBoard() async throws {
        let store = InMemoryGroupStore(seededWith: [doomed()])
        let viewModel = GroupDetailViewModel(groupId: "g1", store: store)
        await viewModel.load()

        await viewModel.reload()

        #expect(viewModel.group != nil, "a reload must not flash the spinner over a board that is fine")
        #expect(viewModel.isLoading == false)
    }

    @Test("A first read that finds nothing is a stale id, NOT a deletion")
    func missingGroupIsNotADeletion() async {
        let viewModel = GroupDetailViewModel(groupId: "gone", store: InMemoryGroupStore())

        await viewModel.load()

        #expect(viewModel.wasDeleted == false,
                "\"your owner deleted it\" would be a lie about an id that never resolved")
        #expect(viewModel.error != nil, "it is the error state the board already knows how to show")
    }
}

// MARK: - Plan limits

@Suite("Group plan limits (F09)")
struct GroupLimitsTests {

    @Test("Each plan's ceilings are the brief's numbers")
    func ceilings() {
        #expect(GroupLimits(plan: .free) == GroupLimits(maxGroups: 1, maxMembers: 5))
        #expect(GroupLimits(plan: .plus) == GroupLimits(maxGroups: 3, maxMembers: 7))
        #expect(GroupLimits(plan: .pro) == GroupLimits(maxGroups: 5, maxMembers: 10))
    }

    @Test("Creating is allowed up to the ceiling and refused at it, for every plan")
    func createBoundaries() {
        #expect(GroupLimits.canCreateGroup(ownedCount: 0, plan: .free))
        #expect(GroupLimits.canCreateGroup(ownedCount: 1, plan: .free) == false)
        #expect(GroupLimits.canCreateGroup(ownedCount: 2, plan: .plus))
        #expect(GroupLimits.canCreateGroup(ownedCount: 3, plan: .plus) == false)
        #expect(GroupLimits.canCreateGroup(ownedCount: 4, plan: .pro))
        #expect(GroupLimits.canCreateGroup(ownedCount: 5, plan: .pro) == false)
    }

    @Test("Deleting a group frees a slot, because the count is CURRENT")
    func deletingFreesASlot() {
        #expect(GroupLimits.canCreateGroup(ownedCount: 3, plan: .plus) == false)
        #expect(GroupLimits.canCreateGroup(ownedCount: 2, plan: .plus),
                "one fewer group is one free slot, with no lifetime total to burn")
    }

    @Test("Joining is allowed below the ceiling and refused at it, for every plan")
    func memberBoundaries() {
        #expect(GroupLimits.canAddMember(currentCount: 4, plan: .free))
        #expect(GroupLimits.canAddMember(currentCount: 5, plan: .free) == false)
        #expect(GroupLimits.canAddMember(currentCount: 6, plan: .plus))
        #expect(GroupLimits.canAddMember(currentCount: 7, plan: .plus) == false)
        #expect(GroupLimits.canAddMember(currentCount: 9, plan: .pro))
        #expect(GroupLimits.canAddMember(currentCount: 10, plan: .pro) == false)
    }

    @Test("A member leaving frees a seat, because the count is CURRENT")
    func leavingFreesASeat() {
        #expect(GroupLimits.canAddMember(currentCount: 7, plan: .plus) == false)
        #expect(GroupLimits.canAddMember(currentCount: 6, plan: .plus),
                "one fewer member is one free seat")
    }

    @Test("Only an ENTITLED subscription hands over its plan; anything else is Free")
    func effectivePlan() {
        #expect(GroupLimits.effectivePlan(nil) == .free, "never bought anything")
        #expect(GroupLimits.effectivePlan(
            Subscription(id: "u1", plan: .pro, status: .active)
        ) == .pro)
        #expect(GroupLimits.effectivePlan(
            Subscription(id: "u1", plan: .pro, status: .expired)
        ) == .free, "a lapsed subscription is not a plan the student holds")
        #expect(GroupLimits.effectivePlan(
            Subscription(id: "u1", plan: .plus, status: .cancelled,
                         periodEnd: Date(timeIntervalSinceNow: 86_400))
        ) == .plus, "cancelled, but still inside the paid period")
        #expect(GroupLimits.effectivePlan(
            Subscription(id: "u1", plan: .plus, status: .cancelled,
                         periodEnd: Date(timeIntervalSinceNow: -86_400))
        ) == .free, "cancelled, and the period has run out")
    }
}

// MARK: - Who may remove a shared item

@Suite("Group shared-item removal (F09)")
struct GroupRemoveTests {

    private func group(resources: [GroupResource]) -> StudyGroup {
        StudyGroup(
            id: "g1",
            name: "Database revision",
            members: [
                GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara"),
                GroupMember(name: "Omar", uid: "uid_omar"),
                GroupMember(name: "Lina", uid: "uid_lina"),
            ],
            resources: resources
        )
    }

    @Test("The member who shared it may remove it")
    func sharerMayRemove() {
        let shared = GroupResource(kind: .deck, referenceId: "d1", title: "Hashing", pinnedBy: "Omar")

        #expect(group(resources: [shared]).canRemove(shared, uid: "uid_omar", named: "Omar"))
    }

    @Test("The owner may remove anybody's share")
    func ownerMayRemove() {
        let shared = GroupResource(kind: .summary, referenceId: "s1", title: "Trees", pinnedBy: "Omar")
        let board = group(resources: [shared])

        #expect(board.canRemove(shared, uid: "uid_sara", named: "Sara Ali"),
                "the owner's own group, whoever shared the item")
        // UID first, so a uid-backed owner is recognised whatever name is passed.
        #expect(board.canRemove(shared, uid: "uid_sara", named: "Whoever"))
    }

    @Test("Another member may not remove a share they did not make")
    func anotherMemberMayNotRemove() {
        let shared = GroupResource(kind: .deck, referenceId: "d1", title: "Hashing", pinnedBy: "Omar")
        let board = group(resources: [shared])

        #expect(board.canRemove(shared, uid: "uid_lina", named: "Lina") == false)
        #expect(board.canRemove(shared, uid: "uid_stranger", named: "Someone") == false,
                "a non-member is not the sharer either")
    }

    @Test("An empty name is nobody, so it matches no share")
    func emptyNameMatchesNothing() {
        let byNobody = GroupResource(kind: .deck, referenceId: "d1", title: "Hashing", pinnedBy: "")
        let board = group(resources: [byNobody])

        #expect(board.canRemove(byNobody, uid: nil, named: "") == false,
                "an empty name must not match a share recorded with an empty name")
    }
}

// MARK: - Appearance

@Suite("Group appearance (F09)")
@MainActor
struct GroupAppearanceTests {

    @Test("A group stored before the icon and colour existed still decodes, with neither")
    func legacyGroupHasNoAppearance() throws {
        let legacy = Data("""
        {
          "id": "g1",
          "name": "Database revision",
          "coverSeed": 12,
          "inviteCode": "ABC234",
          "members": [],
          "messages": [],
          "resources": [],
          "createdAt": 0,
          "updatedAt": 0
        }
        """.utf8)

        let board = try JSONDecoder().decode(StudyGroup.self, from: legacy)

        #expect(board.iconName == nil)
        #expect(board.colorName == nil)
        #expect(GroupAppearance.icon(for: board) == GroupAppearance.defaultIcon,
                "nothing is invented: the group wears the default mark")
    }

    @Test("The icon and the colour survive a JSON round-trip")
    func appearanceRoundTrips() throws {
        let original = StudyGroup(
            id: "g1",
            name: "Database revision",
            iconName: "atom",
            colorName: "teal"
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StudyGroup.self, from: data)

        #expect(decoded.iconName == "atom")
        #expect(decoded.colorName == "teal")
    }

    @Test("A chosen colour is used; an unknown one falls back to the name's own hue")
    func tintResolution() {
        let chosen = StudyGroup(id: "g1", name: "Group", colorName: "rose")
        #expect(GroupAppearance.tint(for: chosen) == GroupAppearance.color(named: "rose"))

        #expect(GroupAppearance.color(named: "chartreuse") == nil, "a name outside the palette is not a colour")
        let unknown = StudyGroup(id: "g1", name: "Group", colorName: "chartreuse")
        let unstyled = StudyGroup(id: "g2", name: "Group")
        #expect(GroupAppearance.tint(for: unknown) == GroupAppearance.tint(for: unstyled),
                "an unknown name falls back to the seeded hue rather than drawing nothing")
    }

    @Test("A rename trims, and an empty name is refused")
    func renameValidation() {
        #expect(StudyGroup.normalisedName("  Database revision  ") == "Database revision")
        #expect(StudyGroup.normalisedName("") == nil)
        #expect(StudyGroup.normalisedName("   \n ") == nil)
    }

    @Test("The owner's rename trims and stores, and refuses an empty name")
    func ownerRenameStores() async {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Old name",
                members: [GroupMember(name: "Sara Ali", isOwner: true, uid: "uid_sara")]
            )
        ])
        let viewModel = GroupDetailViewModel(groupId: "g1", store: store)
        await viewModel.load()

        let saved = await viewModel.setAppearance(
            name: "  New name  ",
            iconName: "atom",
            colorName: "teal",
            byUid: "uid_sara",
            byName: "Sara Ali"
        )
        #expect(saved)
        #expect(viewModel.group?.name == "New name", "trimmed before it is stored")
        #expect(viewModel.group?.iconName == "atom")
        #expect(viewModel.group?.colorName == "teal")

        let refused = await viewModel.setAppearance(
            name: "   ",
            iconName: nil,
            colorName: nil,
            byUid: "uid_sara",
            byName: "Sara Ali"
        )
        #expect(refused == false)
        #expect(viewModel.group?.name == "New name", "an empty name is refused, not stored")
    }
}

// MARK: - Chat keyboard visibility

@Suite("Chat keyboard visibility (F09)")
struct KeyboardVisibilityTests {

    /// iPhone 15/16 Pro portrait, in points — the screen the frame is measured against.
    private let screenHeight: CGFloat = 852

    @Test("A keyboard on screen is visible")
    func onScreenKeyboard() {
        let frame = CGRect(x: 0, y: 516, width: 393, height: 336)

        #expect(KeyboardObserver.isKeyboardVisible(endFrame: frame, screenHeight: screenHeight))
    }

    @Test("A hardware keyboard's frame sits below the screen, so it is not visible")
    func offScreenFrame() {
        // What a hardware keyboard sends: a full-height frame whose origin is the screen's bottom edge.
        let frame = CGRect(x: 0, y: screenHeight, width: 393, height: 336)

        #expect(KeyboardObserver.isKeyboardVisible(endFrame: frame, screenHeight: screenHeight) == false,
                "a hardware keyboard reports a frame the screen never sees")
    }

    @Test("An accessory bar alone does not count as a keyboard")
    func accessoryBar() {
        let frame = CGRect(x: 0, y: screenHeight - 44, width: 393, height: 44)

        #expect(KeyboardObserver.isKeyboardVisible(endFrame: frame, screenHeight: screenHeight) == false)
    }

    @Test("A frame mostly off the bottom of the screen is not visible")
    func partialOverlap() {
        // Only 40 pt of the keyboard has come on screen — a dismissal caught mid-animation.
        let frame = CGRect(x: 0, y: screenHeight - 40, width: 393, height: 336)

        #expect(KeyboardObserver.isKeyboardVisible(endFrame: frame, screenHeight: screenHeight) == false)
    }

    @Test("Nothing to measure is never visible")
    func nothingVisible() {
        let real = CGRect(x: 0, y: 516, width: 393, height: 336)

        #expect(KeyboardObserver.isKeyboardVisible(endFrame: .zero, screenHeight: screenHeight) == false)
        #expect(KeyboardObserver.isKeyboardVisible(endFrame: real, screenHeight: 0) == false,
                "no screen height is no keyboard on screen")
    }
}

// MARK: - Creating a group with an appearance

@Suite("Group creation with an appearance (F09)")
@MainActor
struct GroupCreateAppearanceTests {

    @Test("Creating with an icon and a colour stores both")
    func createStoresAppearance() async throws {
        let store = InMemoryGroupStore()
        let viewModel = GroupListViewModel(store: store)
        viewModel.name = "Database revision"
        viewModel.subject = "Databases"

        await viewModel.create(ownerName: "Sara Ali", iconName: "atom", colorName: "teal")

        let created = try await store.all().first
        #expect(created?.name == "Database revision")
        #expect(created?.iconName == "atom")
        #expect(created?.colorName == "teal")
    }

    @Test("Creating without touching the pickers stores neither, and the group wears the defaults")
    func createWithoutAppearanceUsesDefaults() async throws {
        let store = InMemoryGroupStore()
        let viewModel = GroupListViewModel(store: store)
        viewModel.name = "Database revision"
        viewModel.subject = "Databases"

        // The DEFAULTED call — the shape every caller and test used before the pickers existed, which
        // must keep creating exactly the group it always did.
        await viewModel.create(ownerName: "Sara Ali")

        let created = try await store.all().first
        #expect(created != nil)
        #expect(created?.iconName == nil, "nothing is invented for a group nobody restyled")
        #expect(created?.colorName == nil)

        if let created {
            // With neither stored the group resolves to the default mark and to the hue its own name
            // seeds — the same look the list drew before an owner could choose one.
            #expect(GroupAppearance.icon(for: created) == GroupAppearance.defaultIcon)
            #expect(GroupAppearance.color(named: created.colorName) == nil)
            #expect(GroupAppearance.tint(for: created) == GroupAppearance.seededTint(forName: created.name),
                    "no chosen colour means the seeded hue, not a different one")
        }
    }

    @Test("The create sheet's preview resolves a choice exactly as the saved group does")
    func previewMatchesTheSavedGroup() {
        // The preview has no group to read, so it resolves from the name and the two choices alone. If
        // its rule ever drifted from `tint(for:)` / `icon(for:)`, the tile would change colour the
        // instant Create was tapped.
        for name in ["Database revision", "Algorithms", "Physics", ""] {
            let saved = StudyGroup(name: name)
            #expect(GroupAppearance.seededTint(forName: name) == GroupAppearance.tint(for: saved))
        }

        #expect(GroupAppearance.icon(named: nil) == GroupAppearance.defaultIcon,
                "nothing chosen is the default mark")
        #expect(GroupAppearance.icon(named: "atom") == "atom")
        #expect(GroupAppearance.icon(named: "not.a.symbol") == GroupAppearance.defaultIcon,
                "a symbol this build does not offer falls back rather than drawing nothing")
    }

    @Test("A group stored before the fields existed still decodes and creates like any other")
    func legacyDecodeIsUnaffected() throws {
        let legacy = Data("""
        {
          "id": "g1",
          "name": "Database revision",
          "coverSeed": 12,
          "inviteCode": "ABC234",
          "members": [],
          "messages": [],
          "resources": [],
          "createdAt": 0,
          "updatedAt": 0
        }
        """.utf8)

        let decoded = try JSONDecoder().decode(StudyGroup.self, from: legacy)

        #expect(decoded.iconName == nil)
        #expect(decoded.colorName == nil)
        #expect(GroupAppearance.icon(for: decoded) == GroupAppearance.defaultIcon)
        // A stored group keeps the colour of its stored seed, not one derived again from its name.
        #expect(GroupAppearance.tint(for: decoded) == ColorTokens.Subject.all[12 % ColorTokens.Subject.all.count])
    }
}
