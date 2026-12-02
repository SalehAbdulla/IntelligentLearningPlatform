//
//  FolderFirestoreMapperTests.swift
//  StudyForgeTests
//
//  The `folders/{id}` + `members/{uid}` + `items/{id}` layout, proved without Firebase.
//
//  WHY THE MEMBERSHIP CASES ARE THE POINT
//  -------------------------------------
//  `firestore.rules` grants a folder read only if `folders/{id}/members/{uid}` EXISTS. So the owner's
//  own membership is not bookkeeping, it is the permission. These tests pin that the mapper produces it,
//  and that an unresolved invite is kept as a NAME rather than written as a membership document for a
//  uid that does not exist. That second case is the difference between "shared, waiting for the invite
//  flow" and "looks shared, grants nothing".
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Folder Firestore mapper")
struct FolderFirestoreMapperTests {

    private let ownerUid = "uid_saleh"

    private func folder(
        name: String = "IT8108 revision",
        members: [FolderMember] = [],
        items: [FolderItem] = []
    ) -> SharedFolder {
        SharedFolder(
            id: "f1",
            name: name,
            members: members,
            items: items,
            createdAt: Date(timeIntervalSince1970: 1_765_100_000),
            updatedAt: Date(timeIntervalSince1970: 1_765_200_000)
        )
    }

    private func ownerMember() -> FolderMember {
        FolderMember(name: "Saleh Abdulla", permission: .edit, isOwner: true)
    }

    // MARK: - Folder document

    @Test("A folder with no invitations round-trips")
    func folderRoundTrip() throws {
        let original = folder(members: [ownerMember()])
        let document = FolderFirestoreMapper.folderDocument(
            for: original,
            ownerUid: ownerUid,
            ownerName: "Saleh Abdulla",
            resolvedMemberUids: []
        )

        let restored = try #require(
            FolderFirestoreMapper.folder(
                id: "f1",
                document: document,
                members: [FolderFirestoreMapper.member(uid: ownerUid, document: document)],
                items: []
            )
        )
        #expect(restored.name == original.name)
        #expect(restored.id == "f1")
    }

    @Test("The owner is always in memberUids, whatever the caller passes")
    func ownerIsAlwaysAMember() {
        let document = FolderFirestoreMapper.folderDocument(
            for: folder(),
            ownerUid: ownerUid,
            ownerName: "Saleh Abdulla",
            resolvedMemberUids: []
        )

        #expect(document[FolderDocumentLayout.ownerUid] as? String == ownerUid)
        #expect(document[FolderDocumentLayout.memberUids] as? [String] == [ownerUid])
    }

    @Test("The owner's membership document says edit and owner")
    func ownerMembershipDocument() {
        let document = FolderFirestoreMapper.ownerMemberDocument(name: "Saleh Abdulla")
        #expect(document[FolderDocumentLayout.permission] as? String == "edit")
        #expect(document[FolderDocumentLayout.isOwner] as? Bool == true)
        #expect(document[FolderDocumentLayout.memberName] as? String == "Saleh Abdulla")
    }

    // MARK: - Invitations

    @Test("An invite is stored as a name, never promoted to a uid or a memberUids entry")
    func inviteStaysAName() throws {
        let invited = FolderMember(name: "Fatema", permission: .view, isOwner: false)
        let document = FolderFirestoreMapper.folderDocument(
            for: folder(members: [ownerMember(), invited]),
            ownerUid: ownerUid,
            ownerName: "Saleh Abdulla",
            resolvedMemberUids: []
        )

        // The invitation must not become a membership for an id nobody can sign in with.
        #expect((document[FolderDocumentLayout.memberUids] as? [String]) == [ownerUid])

        let invites = try #require(document[FolderDocumentLayout.invites] as? [[String: Any]])
        #expect(invites.count == 1)
        #expect(invites.first?[FolderDocumentLayout.inviteName] as? String == "Fatema")
        #expect(invites.first?[FolderDocumentLayout.invitePermission] as? String == "view")
    }

    @Test("A resolved member is a memberUid and is not also stored as an invite")
    func resolvedMemberIsNotAnInvite() throws {
        let resolved = FolderMember(id: "uid_fatema", name: "Fatema", permission: .comment)
        let document = FolderFirestoreMapper.folderDocument(
            for: folder(members: [ownerMember(), resolved]),
            ownerUid: ownerUid,
            ownerName: "Saleh Abdulla",
            resolvedMemberUids: ["uid_fatema"]
        )

        #expect((document[FolderDocumentLayout.memberUids] as? [String])?.sorted() == ["uid_fatema", ownerUid])
        let invites = document[FolderDocumentLayout.invites] as? [[String: Any]] ?? []
        #expect(invites.isEmpty)
    }

    @Test("Invites read back as non-owner members, so the UI can still list them")
    func invitesReadBack() {
        var document = FolderFirestoreMapper.folderDocument(
            for: folder(),
            ownerUid: ownerUid,
            ownerName: "Saleh Abdulla",
            resolvedMemberUids: []
        )
        document[FolderDocumentLayout.invites] = [
            [FolderDocumentLayout.inviteName: "Fatema", FolderDocumentLayout.invitePermission: "comment"],
        ]

        let members = FolderFirestoreMapper.invitedMembers(document)
        #expect(members.count == 1)
        #expect(members.first?.name == "Fatema")
        #expect(members.first?.permission == .comment)
        #expect(members.first?.isOwner == false)
    }

    // MARK: - Permissions

    @Test("An unknown permission reads as view, never as edit")
    func unknownPermissionIsWeakest() {
        let member = FolderFirestoreMapper.member(
            uid: ownerUid,
            document: [
                FolderDocumentLayout.memberName: "Saleh Abdulla",
                FolderDocumentLayout.permission: "admin",
            ]
        )
        #expect(member.permission == .view)
        #expect(member.permission.canAddItems == false)
    }

    // MARK: - Items

    @Test("An item round-trips as a reference, not a copy")
    func itemRoundTrip() throws {
        let item = FolderItem(
            id: "i1",
            kind: .deck,
            referenceId: "deck-42",
            title: "Normalisation cards",
            addedAt: Date(timeIntervalSince1970: 1_765_150_000)
        )
        let document = FolderFirestoreMapper.itemDocument(for: item)
        let restored = try #require(FolderFirestoreMapper.item(id: "i1", document: document))

        #expect(restored == item)
        #expect(restored.referenceId == "deck-42")
    }

    @Test("An item with no reference or no date is not an item")
    func malformedItemIsRejected() {
        var noReference = FolderFirestoreMapper.itemDocument(
            for: FolderItem(kind: .material, referenceId: "m1", title: "Lecture")
        )
        noReference.removeValue(forKey: FolderDocumentLayout.referenceId)
        #expect(FolderFirestoreMapper.item(id: "x", document: noReference) == nil)

        var noDate = FolderFirestoreMapper.itemDocument(
            for: FolderItem(kind: .material, referenceId: "m1", title: "Lecture")
        )
        noDate.removeValue(forKey: FolderDocumentLayout.addedAt)
        #expect(FolderFirestoreMapper.item(id: "x", document: noDate) == nil)
    }

    @Test("A folder with no name or no date is not a folder")
    func malformedFolderIsRejected() {
        var noName = FolderFirestoreMapper.folderDocument(
            for: folder(), ownerUid: ownerUid, ownerName: "Saleh Abdulla", resolvedMemberUids: []
        )
        noName.removeValue(forKey: FolderDocumentLayout.name)
        #expect(FolderFirestoreMapper.folder(id: "x", document: noName, members: [], items: []) == nil)

        var noDate = FolderFirestoreMapper.folderDocument(
            for: folder(), ownerUid: ownerUid, ownerName: "Saleh Abdulla", resolvedMemberUids: []
        )
        noDate.removeValue(forKey: FolderDocumentLayout.createdAt)
        #expect(FolderFirestoreMapper.folder(id: "x", document: noDate, members: [], items: []) == nil)
    }
}
