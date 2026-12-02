//
//  GroupFirestoreMapperTests.swift
//  StudyForgeTests
//
//  The `groups/{id}` + `members/{uid}` + `messages/{id}` layout, proved without Firebase.
//
//  WHY THE AUTHOR CASE MATTERS
//  ---------------------------
//  A message carries the author's uid, and the rules refuse one whose uid is not the caller's. The mapper
//  takes that uid from the caller rather than deriving it from the model, because `GroupMessage` has no
//  uid: inventing one would post every message under the student's own name even when it belonged to
//  somebody else, and impersonation would look like normal behaviour.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Group Firestore mapper")
struct GroupFirestoreMapperTests {

    private let ownerUid = "uid_saleh"

    private func group(
        members: [GroupMember] = [],
        resources: [GroupResource] = [],
        nextSessionAt: Date? = Date(timeIntervalSince1970: 1_766_000_000)
    ) -> StudyGroup {
        StudyGroup(
            id: "g1",
            name: "IT8108 revision",
            coverSeed: 3,
            inviteCode: "AB12CD",
            members: members,
            messages: [],
            resources: resources,
            nextSessionAt: nextSessionAt,
            createdAt: Date(timeIntervalSince1970: 1_765_900_000),
            updatedAt: Date(timeIntervalSince1970: 1_766_010_000)
        )
    }

    @Test("A group round-trips with its pinned resources and next session")
    func groupRoundTrip() throws {
        let resource = GroupResource(
            kind: .material,
            referenceId: "m1",
            title: "Lecture 4",
            pinnedBy: "Saleh",
            pinnedAt: Date(timeIntervalSince1970: 1_765_950_000)
        )
        let original = group(resources: [resource])
        let document = GroupFirestoreMapper.groupDocument(
            for: original,
            ownerUid: ownerUid,
            resolvedMemberUids: []
        )

        let restored = try #require(
            GroupFirestoreMapper.group(id: "g1", document: document, members: [], messages: [])
        )
        #expect(restored.name == original.name)
        #expect(restored.inviteCode == "AB12CD")
        #expect(restored.resources.count == 1)
        #expect(restored.resources.first?.referenceId == "m1")
        #expect(restored.nextSessionAt == original.nextSessionAt)
    }

    @Test("The owner is in memberUids and their membership says owner")
    func ownerMembership() {
        let document = GroupFirestoreMapper.groupDocument(
            for: group(),
            ownerUid: ownerUid,
            resolvedMemberUids: []
        )
        #expect(document[GroupDocumentLayout.ownerUid] as? String == ownerUid)
        #expect(document[GroupDocumentLayout.memberUids] as? [String] == [ownerUid])

        let member = GroupFirestoreMapper.member(
            uid: ownerUid,
            document: GroupFirestoreMapper.ownerMemberDocument(name: "Saleh")
        )
        #expect(member.isOwner)
        #expect(member.name == "Saleh")
    }

    @Test("Invited members stay names and read back as non-owners")
    func invitesStayNames() {
        let document = GroupFirestoreMapper.groupDocument(
            for: group(members: [GroupMember(name: "Fatema", isOwner: false)]),
            ownerUid: ownerUid,
            resolvedMemberUids: []
        )

        #expect(document[GroupDocumentLayout.memberUids] as? [String] == [ownerUid])
        let invites = GroupFirestoreMapper.invitedMembers(document)
        #expect(invites.count == 1)
        #expect(invites.first?.isOwner == false)
    }

    @Test("A group with no invite code or no date is not a group")
    func malformedGroupIsRejected() {
        var noCode = GroupFirestoreMapper.groupDocument(
            for: group(), ownerUid: ownerUid, resolvedMemberUids: []
        )
        noCode.removeValue(forKey: GroupDocumentLayout.inviteCode)
        #expect(GroupFirestoreMapper.group(id: "x", document: noCode, members: [], messages: []) == nil)

        var noDate = GroupFirestoreMapper.groupDocument(
            for: group(), ownerUid: ownerUid, resolvedMemberUids: []
        )
        noDate.removeValue(forKey: GroupDocumentLayout.createdAt)
        #expect(GroupFirestoreMapper.group(id: "x", document: noDate, members: [], messages: []) == nil)
    }

    // MARK: - Messages

    @Test("A message carries the AUTHOR uid the rules check")
    func messageCarriesAuthorUid() throws {
        let message = GroupMessage(
            id: "msg1",
            senderName: "Saleh",
            text: "Anyone started 3NF?",
            sentAt: Date(timeIntervalSince1970: 1_765_970_000)
        )
        let document = GroupFirestoreMapper.messageDocument(for: message, authorUid: ownerUid)

        #expect(document[GroupDocumentLayout.uid] as? String == ownerUid)
        let restored = try #require(GroupFirestoreMapper.message(id: "msg1", document: document))
        #expect(restored == message)
    }

    @Test("A system line round-trips as a system line")
    func systemMessageRoundTrips() throws {
        let system = GroupMessage(
            id: "sys1",
            senderName: "StudyForge",
            text: "Sara joined the group",
            sentAt: Date(timeIntervalSince1970: 1_765_980_000),
            isSystem: true
        )
        let document = GroupFirestoreMapper.messageDocument(for: system, authorUid: ownerUid)
        let restored = try #require(GroupFirestoreMapper.message(id: "sys1", document: document))
        #expect(restored.isSystem)
    }

    @Test("A message with no timestamp is dropped, so the conversation keeps its order")
    func malformedMessageIsRejected() {
        var document = GroupFirestoreMapper.messageDocument(
            for: GroupMessage(senderName: "Saleh", text: "hi"),
            authorUid: ownerUid
        )
        document.removeValue(forKey: GroupDocumentLayout.sentAt)
        #expect(GroupFirestoreMapper.message(id: "x", document: document) == nil)
    }
}
