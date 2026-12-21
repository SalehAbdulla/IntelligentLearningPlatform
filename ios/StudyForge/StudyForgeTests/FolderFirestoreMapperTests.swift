//
//  FolderFirestoreMapperTests.swift
//  StudyForgeTests
//
//  Tests for FolderFirestoreMapper: the field layout of `folders/{id}`,
//  `folders/{id}/items/{itemId}` and `folders/{id}/members/{uid}` (docs/05 §2.4).
//
//  These are pure Foundation tests — the mapper imports no Firebase and reads no
//  authentication, so they run with no project, no emulator and no Firebase SDK in the
//  test target (docs/23 D34, docs/04 §8).
//
//  WHAT THE TESTS PIN, BEYOND FIELD LAYOUT
//  ---------------------------------------
//  Two contracts that are easy to misread, and expensive to misread:
//    · `newFolderDocument(_:ownerUid:)` is CREATE-ONLY. Its key set is asserted exactly, so
//      a new key appearing there fails a test rather than silently becoming behaviour.
//    · `memberUids` names only the owner, because a member added by display name has no
//      Firebase uid. The tests prove no uid is invented for one — which is why an update
//      must carry the stored array forward instead of rebuilding it from the model.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Folder Firestore mapper (F08)")
struct FolderFirestoreMapperTests {

    // MARK: - Fixes

    private let ownerUid = "uid-sara"

    private func owner() -> FolderMember {
        FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)
    }

    private func folder(
        name: String = "Database revision",
        members: [FolderMember]? = nil,
        color: FolderColor = .default,
        icon: FolderIcon = .default,
        linkedCourseId: String? = nil,
        visibility: FolderVisibility = .default,
        createdAt: Date = Date(timeIntervalSince1970: 1_700_000_000),
        updatedAt: Date = Date(timeIntervalSince1970: 1_700_000_500)
    ) -> SharedFolder {
        SharedFolder(
            id: "f1",
            name: name,
            members: members ?? [owner()],
            color: color,
            icon: icon,
            linkedCourseId: linkedCourseId,
            visibility: visibility,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }

    // MARK: - folders/{id}

    @Test("A new folder document carries exactly the create-time schema fields")
    func newFolderDocumentCarriesTheCreateShape() {
        let data = FolderFirestoreMapper.newFolderDocument(folder(), ownerUid: ownerUid)

        #expect(data["name"] as? String == "Database revision")
        #expect(data["ownerUid"] as? String == ownerUid)
        #expect(data["memberUids"] as? [String] == [ownerUid])
        #expect(data["createdAt"] as? Double == 1_700_000_000.0)
        #expect(data["updatedAt"] as? Double == 1_700_000_500.0)

        // It is a CREATE payload, so it carries nothing else: the members and the items belong in
        // their own subcollections, and any other key would be the beginning of an update API this
        // mapper deliberately does not have.
        //
        // `linkedCourseId` is absent here because this fixture is UNLINKED — it is written only when
        // a folder has a course, so "no course" is an omitted key rather than a null.
        #expect(Set(data.keys) == [
            "name", "ownerUid", "memberUids", "color", "icon", "visibility", "createdAt", "updatedAt"
        ])
        #expect(!data.keys.contains("members"), "members live in folders/{id}/members")
        #expect(!data.keys.contains("items"), "items live in folders/{id}/items")
    }

    @Test("A new folder document carries its colour, icon and visibility")
    func newFolderDocumentCarriesAppearance() {
        let shared = folder(
            color: .rose,
            icon: .brain,
            linkedCourseId: "cs201",
            visibility: .privateToOwner
        )
        let data = FolderFirestoreMapper.newFolderDocument(shared, ownerUid: ownerUid)

        #expect(data["color"] as? String == "rose")
        #expect(data["icon"] as? String == "brain")
        #expect(data["visibility"] as? String == "private")
        #expect(data["linkedCourseId"] as? String == "cs201")
        #expect(Set(data.keys) == [
            "name", "ownerUid", "memberUids", "color", "icon", "visibility", "linkedCourseId",
            "createdAt", "updatedAt"
        ])
    }

    @Test("An unlinked folder omits the course key rather than storing a null")
    func unlinkedFolderOmitsTheCourseKey() {
        let data = FolderFirestoreMapper.newFolderDocument(folder(), ownerUid: ownerUid)
        #expect(data["linkedCourseId"] == nil)
    }

    @Test("A folder round-trips through its document, and members/items are subcollections")
    func folderRoundTrips() throws {
        let original = folder()
        let data = FolderFirestoreMapper.newFolderDocument(original, ownerUid: ownerUid)

        let decoded = try #require(FolderFirestoreMapper.folder(from: data, id: "f1"))

        #expect(decoded.id == "f1")
        #expect(decoded.name == original.name)
        #expect(decoded.createdAt == original.createdAt)
        #expect(decoded.updatedAt == original.updatedAt)
        #expect(decoded.members.isEmpty, "members live in folders/{id}/members, fetched separately")
        #expect(decoded.items.isEmpty, "items live in folders/{id}/items, fetched separately")
    }

    @Test("A folder document missing a required field, or with a wrong type, decodes to nil")
    func folderDecodeRejectsMissingFields() {
        #expect(FolderFirestoreMapper.folder(from: [:], id: "f1") == nil)
        #expect(FolderFirestoreMapper.folder(from: ["name": "x", "createdAt": 1.0], id: "f1") == nil)
        #expect(FolderFirestoreMapper.folder(from: ["name": 42, "createdAt": 1.0, "updatedAt": 2.0], id: "f1") == nil)
    }

    @Test("A folder document with extra fields still decodes")
    func folderDecodeIgnoresUnknownFields() throws {
        let decoded = try #require(FolderFirestoreMapper.folder(from: [
            "name": "Databases",
            "ownerUid": ownerUid,
            "memberUids": [ownerUid],
            "createdAt": 1.0,
            "updatedAt": 2.0,
            "aFieldFromTheFuture": true,
        ], id: "f1"))

        #expect(decoded.name == "Databases")
    }

    // MARK: - folders/{id}/items/{itemId}

    @Test("Every item kind round-trips through its raw value", arguments: FolderItemKind.allCases)
    func everyItemKindRoundTrips(kind: FolderItemKind) throws {
        let item = FolderItem(
            kind: kind,
            referenceId: "ref-1",
            title: "Lecture 4",
            addedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        let data = FolderFirestoreMapper.itemDocument(item)

        #expect(data["kind"] as? String == kind.rawValue)
        #expect(data["referenceId"] as? String == "ref-1")
        #expect(data["title"] as? String == "Lecture 4")

        let decoded = try #require(FolderFirestoreMapper.item(from: data, id: item.id))
        #expect(decoded.id == item.id)
        #expect(decoded.kind == kind)
        #expect(decoded.referenceId == "ref-1")
        #expect(decoded.title == "Lecture 4")
        #expect(decoded.addedAt == item.addedAt)
    }

    @Test("An item document missing a field, or with an unknown kind, decodes to nil")
    func itemDecodeRejectsMissingFields() {
        #expect(FolderFirestoreMapper.item(from: [:], id: "i1") == nil)
        #expect(FolderFirestoreMapper.item(
            from: ["kind": "material", "referenceId": "r", "title": "t"], id: "i1") == nil)
        #expect(FolderFirestoreMapper.item(
            from: ["kind": "video", "referenceId": "r", "title": "t", "addedAt": 1.0], id: "i1") == nil)
        #expect(FolderFirestoreMapper.item(
            from: ["kind": "material", "referenceId": 7, "title": "t", "addedAt": 1.0], id: "i1") == nil)
    }

    // MARK: - folders/{id}/members/{uid}

    @Test("Every permission round-trips through its raw value", arguments: FolderPermission.allCases)
    func everyPermissionRoundTrips(permission: FolderPermission) throws {
        let member = FolderMember(name: "Layla", permission: permission)
        let data = FolderFirestoreMapper.memberDocument(member, uid: "uid-layla")

        #expect(data["permission"] as? String == permission.rawValue)
        #expect(data["name"] as? String == "Layla")

        let decoded = try #require(FolderFirestoreMapper.member(from: data, uid: "uid-layla"))
        #expect(decoded.permission == permission)
        #expect(decoded.isOwner == false)
    }

    @Test("A member is identified by its Firebase uid, which keys the document")
    func memberRoundTrips() throws {
        let member = FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)
        let data = FolderFirestoreMapper.memberDocument(member, uid: ownerUid)

        #expect(data["isOwner"] as? Bool == true)

        let decoded = try #require(FolderFirestoreMapper.member(from: data, uid: ownerUid))
        #expect(decoded.id == ownerUid, "the uid keys the member, not the model's own id")
        #expect(decoded.name == "Sara Ali")
        #expect(decoded.permission == .edit)
        #expect(decoded.isOwner == true)
    }

    @Test("A member document without isOwner decodes as a non-owner")
    func memberDecodeDefaultsIsOwnerFalse() throws {
        let decoded = try #require(FolderFirestoreMapper.member(
            from: ["name": "Layla", "permission": "view"], uid: "uid-layla"))

        #expect(decoded.isOwner == false)
    }

    @Test("A member document missing a field, or with an unknown permission, decodes to nil")
    func memberDecodeRejectsMissingFields() {
        #expect(FolderFirestoreMapper.member(from: [:], uid: "u") == nil)
        #expect(FolderFirestoreMapper.member(from: ["name": "Layla"], uid: "u") == nil)
        #expect(FolderFirestoreMapper.member(from: ["name": "Layla", "permission": "admin"], uid: "u") == nil)
    }

    // MARK: - Member uids and name-only members

    @Test("Only the owner has a resolvable uid, and it comes from ownerUid")
    func ownerIsTheOnlyResolvableUid() throws {
        let invited = FolderMember(name: "Layla", permission: .view)
        let shared = folder(members: [owner(), invited])

        let documents = FolderFirestoreMapper.memberDocuments(of: shared, ownerUid: ownerUid)

        #expect(documents.keys.sorted() == [ownerUid], "only the owner's uid is known")
        let ownerDocument = try #require(documents[ownerUid])
        #expect(ownerDocument["name"] as? String == "Sara Ali")
        #expect(ownerDocument["permission"] as? String == "edit")
        #expect(ownerDocument["isOwner"] as? Bool == true)

        #expect(FolderFirestoreMapper.memberUids(of: shared, ownerUid: ownerUid) == [ownerUid])
    }

    @Test("A folder with invited members still yields an owner-only memberUids array")
    func invitedMembersNeverReachTheNewFolderDocument() {
        // The limitation, pinned: "Layla" and "Omar" were added by display name, so the app
        // can resolve no uid for either, and the new folder document's `memberUids` names
        // only the owner. That is precisely why the writer is create-only — an update that
        // rebuilt this array from the model would delete their membership.
        let invited = [
            FolderMember(name: "Layla", permission: .view),
            FolderMember(name: "Omar", permission: .comment),
        ]
        let shared = folder(members: [owner()] + invited)
        let data = FolderFirestoreMapper.newFolderDocument(shared, ownerUid: ownerUid)

        let memberUids = data["memberUids"] as? [String] ?? []
        #expect(memberUids == [ownerUid], "the owner is the only member with a resolvable uid")
        #expect(memberUids.count == 1, "an invited member is never given an invented uid")
        #expect(!memberUids.contains(invited[0].id), "the model's UUID is not a Firebase uid")
        #expect(!memberUids.contains(invited[0].name), "a display name is not a Firebase uid")

        // Not lost, though — they are handed back so a caller can keep them locally.
        #expect(FolderFirestoreMapper.nameOnlyMembers(of: shared).map(\.name) == ["Layla", "Omar"])
    }

    @Test("A name-only member is reported, never given an invented uid")
    func nameOnlyMembersAreNotGivenUids() {
        let invited = FolderMember(name: "Layla", permission: .view)
        let shared = folder(members: [owner(), invited])

        #expect(FolderFirestoreMapper.nameOnlyMembers(of: shared).map(\.name) == ["Layla"])

        // The approved schema keys member documents by uid, so a name-only member has no
        // document — and neither its own UUID nor its display name may stand in for one.
        let uids = FolderFirestoreMapper.memberDocuments(of: shared, ownerUid: ownerUid).keys
        #expect(!uids.contains(invited.id), "the model's UUID must never be written as a uid")
        #expect(!uids.contains(invited.name), "the display name is not a uid")
    }

    @Test("A folder with no owner maps to an empty memberUids array")
    func noOwnerMeansNoMemberUids() {
        let shared = folder(members: [FolderMember(name: "Layla")])
        let data = FolderFirestoreMapper.newFolderDocument(shared, ownerUid: ownerUid)

        #expect((data["memberUids"] as? [String])?.isEmpty == true)
        #expect(FolderFirestoreMapper.memberDocuments(of: shared, ownerUid: ownerUid).isEmpty)
        #expect(FolderFirestoreMapper.nameOnlyMembers(of: shared).map(\.name) == ["Layla"])
    }

    // MARK: - Timestamps

    @Test("Timestamps survive a round-trip as seconds since 1970")
    func timestampRoundTrips() throws {
        // A fractional moment, so a mapper that truncated to whole seconds would fail.
        let moment = Date(timeIntervalSince1970: 1_700_000_123.456)
        let shared = folder(createdAt: moment, updatedAt: moment)
        let data = FolderFirestoreMapper.newFolderDocument(shared, ownerUid: ownerUid)

        #expect(data["createdAt"] as? Double == moment.timeIntervalSince1970)

        let decoded = try #require(FolderFirestoreMapper.folder(from: data, id: "f1"))
        // Double arithmetic through the epoch reference can round in the last bit, so the
        // comparison is to well under a millisecond rather than to the bit.
        #expect(abs(decoded.createdAt.timeIntervalSince1970 - moment.timeIntervalSince1970) < 0.001)
        #expect(decoded.createdAt != Date(timeIntervalSince1970: 1_700_000_123), "seconds are not truncated")
    }

    // MARK: - The added fields, and documents written before them

    @Test("Colour, icon, course and visibility round-trip through the folder document")
    func addedFieldsRoundTrip() throws {
        let shared = folder(
            color: .lime,
            icon: .bookmark,
            linkedCourseId: "it8108",
            visibility: .privateToOwner
        )
        let data = FolderFirestoreMapper.newFolderDocument(shared, ownerUid: ownerUid)

        let decoded = try #require(FolderFirestoreMapper.folder(from: data, id: "f1"))

        #expect(decoded.color == .lime)
        #expect(decoded.icon == .bookmark)
        #expect(decoded.linkedCourseId == "it8108")
        #expect(decoded.visibility == .privateToOwner)
    }

    @Test("A document written before the added fields existed still decodes, with safe defaults")
    func legacyDocumentDecodesWithDefaults() throws {
        let legacy: [String: Any] = [
            "name": "Databases",
            "ownerUid": ownerUid,
            "memberUids": [ownerUid],
            "createdAt": 1.0,
            "updatedAt": 2.0,
        ]

        let decoded = try #require(FolderFirestoreMapper.folder(from: legacy, id: "f1"))

        #expect(decoded.name == "Databases")
        #expect(decoded.color == .default)
        #expect(decoded.icon == .default)
        #expect(decoded.linkedCourseId == nil)
        #expect(decoded.visibility == .default, "an existing folder keeps the access it already had")
    }

    @Test("A colour or icon this build does not know falls back to the default, not to a lost folder")
    func unknownVocabularyValuesFallBack() throws {
        let data: [String: Any] = [
            "name": "Databases",
            "color": "chartreuse",
            "icon": "not.a.symbol",
            "visibility": "public",
            "createdAt": 1.0,
            "updatedAt": 2.0,
        ]

        let decoded = try #require(FolderFirestoreMapper.folder(from: data, id: "f1"))
        #expect(decoded.color == .default)
        #expect(decoded.icon == .default)
        #expect(decoded.visibility == .default)
    }

    // MARK: - Members that carry a uid

    @Test("A member with a uid gets a document of its own, keyed by that uid")
    func uidMembersAreWritten() {
        let invited = FolderMember(name: "Layla", permission: .view, uid: "uid_layla")
        let shared = folder(members: [owner(), invited])

        let documents = FolderFirestoreMapper.memberDocuments(of: shared, ownerUid: ownerUid)

        #expect(Set(documents.keys) == [ownerUid, "uid_layla"])
        #expect(documents["uid_layla"]?["name"] as? String == "Layla")
        #expect(documents["uid_layla"]?["permission"] as? String == "view")
        #expect(documents["uid_layla"]?["isOwner"] as? Bool == false)

        let uids = FolderFirestoreMapper.memberUids(of: shared, ownerUid: ownerUid)
        #expect(uids == [ownerUid, "uid_layla"].sorted(), "both uids, sorted for a stable value")
    }

    @Test("A member without a uid is still name-only, and is never given an invented uid")
    func uidlessMemberStaysNameOnly() {
        let invited = FolderMember(name: "Omar", permission: .view)
        let shared = folder(members: [owner(), invited])

        #expect(FolderFirestoreMapper.nameOnlyMembers(of: shared).map(\.name) == ["Omar"])
        #expect(
            FolderFirestoreMapper.memberDocuments(of: shared, ownerUid: ownerUid).keys.sorted() == [ownerUid],
            "the typed-name member writes no document"
        )
    }

    @Test("A member decoded from its document carries the uid that keyed it")
    func memberDecodeCarriesUid() throws {
        let data = FolderFirestoreMapper.memberDocument(
            FolderMember(name: "Layla", permission: .view),
            uid: "uid_layla"
        )
        let decoded = try #require(FolderFirestoreMapper.member(from: data, uid: "uid_layla"))

        #expect(decoded.uid == "uid_layla")
        #expect(decoded.id == "uid_layla")
    }
}
