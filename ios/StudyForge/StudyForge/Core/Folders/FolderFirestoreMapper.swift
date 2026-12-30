//
//  FolderFirestoreMapper.swift
//  StudyForge
//
//  Converts SharedFolder, FolderItem and FolderMember to and from their Firestore
//  document representations for `folders/{id}`, `folders/{id}/items` and
//  `folders/{id}/members` (docs/05 §2.4, docs/23 D34).
//
//  WHY A SEPARATE MAPPER
//  ---------------------
//  The Firestore store (Stage 2) owns reachability, retries and the offline queue.
//  This mapper owns one thing only: which document field holds which model property,
//  and how Dates become storable values and back. Splitting them means a unit test can
//  prove the field layout is correct without a Firebase project, an emulator, or even
//  the Firebase SDK imported into the test target (docs/04 §8: the test target never
//  imports FirebaseFirestore).
//
//  WHY DATES ARE STORED AS TIMEINTERVAL, NOT TIMESTAMP
//  ---------------------------------------------------
//  Firestore natively stores dates as Timestamp, and the app target can write a `Date`
//  directly because the SDK bridges it. But `Timestamp` is a Firebase type, so a test
//  that asserted on it would have to import FirebaseFirestore, which the test target
//  does not (docs/04 §306). Writing `timeIntervalSince1970` as a `Double` keeps every
//  field a plain Foundation type, so the mapper round-trips in a pure unit test
//  (docs/23 D34: dates follow `BookmarkFirestoreMapper`).
//
//  MEMBERS ARE KEYED BY UID — AND THAT IS THE WHOLE DIFFICULTY
//  -----------------------------------------------------------
//  docs/05 §2.4 files a member at `folders/{id}/members/{uid}`: the uid IS the document
//  id, and `backend/firestore.rules` authorises a reader through
//  `exists(folders/$(folderId)/members/$(uid()))`. So a member can only be written when
//  its uid is KNOWN. Two sources of uid exist, and no third: the folder owner's, which
//  arrives as the explicit `ownerUid` parameter, and a member's own `FolderMember.uid`,
//  recorded when the person was chosen from the classmate picker (which is why that picker
//  exists — a typed display name is not an identity).
//
//  A member added by typed display name still has no uid, and this mapper will not invent
//  one: neither the model's UUID nor the name may stand in for an identity the rules would
//  honour. Those members come back through `nameOnlyMembers(of:)` so a caller keeps them
//  locally. That is a known limitation of the approved schema for a name-only member,
//  recorded for the F08 Firebase review; it is NOT worked around here (docs/23: no invented
//  schema, no invented uid).
//
//  ONE DOCUMENT PER THING, AND SUBCOLLECTIONS ARE READ SEPARATELY
//  -------------------------------------------------------------
//  `folders/{id}` holds only the folder's own fields. Items and members live in their own
//  subcollections (docs/05 §2.4, and the `folders(memberUids CONTAINS, updatedAt DESC)`
//  index in `backend/firestore.indexes.json` proves `memberUids` belongs on the parent),
//  so `folder(from:)` deliberately returns a folder with no members and no items: the
//  store fetches the two subcollections and re-attaches them.
//
//  THE FOLDER WRITER IS CREATE-ONLY, AND IT DOES NOT OWN THE OWNER
//  ---------------------------------------------------------------
//  `newFolderDocument(_:ownerUid:)` builds the document for a folder being CREATED. It
//  writes `ownerUid` verbatim from its parameter and derives `memberUids` from the
//  folder's owner member, so it is NOT a safe update payload: on an update, replacing
//  `ownerUid` transfers the folder, and replacing `memberUids` erases every member the
//  app cannot represent. There is no update entry point here on purpose — an update must
//  carry the stored `ownerUid` and the stored `memberUids` forward, and `SharedFolder`
//  holds neither, so pretending to support it would be the bug.
//

import Foundation

/// Converts `SharedFolder`, `FolderItem` and `FolderMember` to and from Firestore
/// document dictionaries for `folders/{id}`, `folders/{id}/items/{itemId}` and
/// `folders/{id}/members/{uid}`.
///
/// All conversion is pure Foundation: dates are `Double` (`timeIntervalSince1970`),
/// nothing here imports Firebase, and no authentication is read — the owner's uid is
/// passed in. This keeps the mapper testable without a Firebase project or emulator.
struct FolderFirestoreMapper {

    /// Cannot be instantiated: this is a namespace for static conversion functions,
    /// mirroring `BookmarkFirestoreMapper`.
    private init() {}

    // MARK: - Field names

    /// The folder's display name, and a member's display name.
    private static let nameField = "name"

    /// The uid of the folder's owner. `backend/firestore.rules` compares it with `uid()` on
    /// create (`request.resource.data.ownerUid == uid()`) and uses the STORED value to decide
    /// who may update or delete (`isOwnerFolder()`, `rules:452-453`), so nobody can claim a
    /// folder they do not already own.
    ///
    /// It is not pinned on update, though — nothing in the rules keeps it — so a writer must
    /// never rewrite it from the signed-in uid. See `newFolderDocument(_:ownerUid:)`.
    private static let ownerUidField = "ownerUid"

    /// Every member's uid as an array. The composite index
    /// `folders(memberUids CONTAINS, updatedAt DESC)` in `backend/firestore.indexes.json`
    /// is what makes "the folders I am a member of, newest first" a single query.
    private static let memberUidsField = "memberUids"

    private static let createdAtField = "createdAt"
    private static let updatedAtField = "updatedAt"

    /// The folder's accent colour — equal to `FolderColor.rawValue`. A named vocabulary rather
    /// than a hex string, so a palette change repaints every folder instead of leaving a stale
    /// colour baked into a document.
    private static let colourField = "color"

    /// The folder's icon — equal to `FolderIcon.rawValue` (an SF Symbol name).
    private static let iconField = "icon"

    /// The identifier of the course the folder is linked to. Written ONLY when a folder has a
    /// link: an unlinked folder omits the key rather than storing a null, so "no course" and "a
    /// course with an empty id" cannot be confused.
    private static let linkedCourseIdField = "linkedCourseId"

    /// Who the folder is for (`shared` / `private`) — equal to `FolderVisibility.rawValue`.
    private static let visibilityField = "visibility"

    /// What the record IS (`folder` / `course`) — equal to `FolderKind.rawValue`.
    ///
    /// A distinct Swift constant from `kindField` below even though the STRING is the same, because the
    /// two mean different things on different documents: this one is the folder's own kind, and
    /// `kindField` is a folder ITEM's kind. Naming them the same would make one shadow the other at the
    /// first reading and is exactly how the wrong field gets written.
    private static let folderKindField = "kind"


    /// A member's permission (`view` / `comment` / `edit`) — the stored vocabulary
    /// from docs/05 §2.4, equal to `FolderPermission.rawValue`.
    private static let permissionField = "permission"

    /// Whether this member is the folder's owner.
    private static let isOwnerField = "isOwner"

    /// What an item points at: a material, deck, summary or quiz — equal to
    /// `FolderItemKind.rawValue`.
    private static let kindField = "kind"

    /// The id of the artefact an item references (the Library material, deck,
    /// summary or quiz it is a reference to, never a copy).
    private static let referenceIdField = "referenceId"

    private static let titleField = "title"
    private static let addedAtField = "addedAt"

    // MARK: - folders/{id}

    /// Encodes a **newly created** folder as the document data written to `folders/{id}`.
    ///
    /// CREATE ONLY. This builds the payload for a folder that does not exist yet, and it
    /// writes exactly what a new document needs:
    ///
    /// - `ownerUid` is written verbatim from the `ownerUid` parameter.
    /// - `memberUids` is derived from the folder's owner member, so it names that one uid
    ///   (see `memberUids(of:ownerUid:)`).
    ///
    /// It is **not** an update payload. Replacing `ownerUid` on an existing document
    /// transfers the folder — `backend/firestore.rules:465` lets the current owner write
    /// any value there — and replacing `memberUids` drops every member this app cannot
    /// represent. This mapper deliberately offers no update entry point.
    ///
    /// The document id is `folder.id`; it is not written as a field because Firestore
    /// documents already carry their id in `documentID`. The members and the items are
    /// not written here either — they are separate subcollections, written from
    /// `memberDocuments(of:ownerUid:)` and `itemDocument(_:)` — so the folder's `members`
    /// and `items` arrays are dropped on purpose and must be written separately.
    ///
    /// - Parameter ownerUid: the folder owner's uid. On create that is the signed-in
    ///   student (`AuthService.currentSession()?.id`); the mapper never reads auth itself,
    ///   so it stays pure and testable. Any future update payload built elsewhere MUST pass
    ///   the uid of the folder's **existing** owner, read from `folders/{id}` — the
    ///   currently signed-in user's uid must never be substituted for an existing owner.
    /// - Returns: a dictionary of plain Foundation types ready for
    ///   `Firestore.firestore().collection("folders").document(id).setData(_:)`.
    static func newFolderDocument(_ folder: SharedFolder, ownerUid: String) -> [String: Any] {
        var document: [String: Any] = [
            nameField: folder.name,
            ownerUidField: ownerUid,
            memberUidsField: memberUids(of: folder, ownerUid: ownerUid),
            colourField: folder.color.rawValue,
            iconField: folder.icon.rawValue,
            visibilityField: folder.visibility.rawValue,
            createdAtField: folder.createdAt.timeIntervalSince1970,
            updatedAtField: folder.updatedAt.timeIntervalSince1970,
        ]

        // Written only when there IS a link. Omitting the key for an unlinked folder keeps "no
        // course" unambiguous, and keeps the document's shape identical to what it was before
        // this field existed — see `folder(from:)`, which treats an absent key as "no link".
        if let courseId = folder.linkedCourseId, !courseId.isEmpty {
            document[linkedCourseIdField] = courseId
        }

        // And the kind only when it is NOT the default, for the same reason: an ordinary folder's
        // document keeps exactly the shape it had before `kind` existed, so a reader (or a test) that
        // knows the old layout is not surprised by a new key on every folder. An absent key means
        // `.folder`, which is what `folder(from:)` assumes.
        if folder.kind != .folder {
            document[folderKindField] = folder.kind.rawValue
        }

        return document
    }

    /// Decodes a `folders/{id}` document back into a `SharedFolder`.
    ///
    /// Returns `nil` when the document lacks a required field, so the store can
    /// distinguish "document does not exist" (snapshot missing) from "document present
    /// but malformed" (decoding failure). `ownerUid` and `memberUids` are intentionally
    /// not carried into the model: the owner is rebuilt from the members subcollection,
    /// and the signed-in uid the store needs for scoping comes from the session.
    ///
    /// Note the asymmetry: the document's stored `ownerUid` is not recoverable from the
    /// decoded model, so a writer must read it from the document itself — never assume it
    /// equals the signed-in user (see `newFolderDocument(_:ownerUid:)`).
    ///
    /// Members and items are left empty here — they live in
    /// `folders/{id}/members` and `folders/{id}/items` and are fetched separately.
    static func folder(from data: [String: Any], id: String) -> SharedFolder? {
        guard
            let name = data[nameField] as? String,
            let createdAtInterval = data[createdAtField] as? Double,
            let updatedAtInterval = data[updatedAtField] as? Double
        else { return nil }

        return SharedFolder(
            id: id,
            name: name,
            members: [],   // folders/{id}/members — fetched separately
            items: [],     // folders/{id}/items — fetched separately
            // ADDED FIELDS DECODE WITH DEFAULTS. A document written before `color`, `icon`,
            // `linkedCourseId` or `visibility` existed simply has no such key, and defaulting it
            // is what lets an older folder load instead of failing the whole read. An unknown
            // value is treated the same way — it is not a reason to drop the folder.
            color: (data[colourField] as? String).flatMap { FolderColor(rawValue: $0) } ?? .default,
            icon: (data[iconField] as? String).flatMap { FolderIcon(rawValue: $0) } ?? .default,
            linkedCourseId: (data[linkedCourseIdField] as? String).flatMap { $0.isEmpty ? nil : $0 },
            visibility: (data[visibilityField] as? String).flatMap { FolderVisibility(rawValue: $0) } ?? .default,
            // Activity is deliberately not read here: the log is local (see FolderActivity.swift)
            // and there is no `folders/{id}/activity` in the approved schema to read from.
            activity: [],
            createdAt: Date(timeIntervalSince1970: createdAtInterval),
            updatedAt: Date(timeIntervalSince1970: updatedAtInterval),
            // An absent key is an ordinary folder — see `newFolderDocument(_:ownerUid:)`, which omits
            // it for `.folder` so an old-shaped document is not rewritten with a new field.
            kind: (data[folderKindField] as? String).flatMap { FolderKind(rawValue: $0) } ?? .folder
        )
    }

    // MARK: - folders/{id}/items/{itemId}

    /// Encodes a folder item as the document data written to
    /// `folders/{id}/items/{itemId}`. The document id is `item.id` and is not written.
    static func itemDocument(_ item: FolderItem) -> [String: Any] {
        [
            kindField: item.kind.rawValue,
            referenceIdField: item.referenceId,
            titleField: item.title,
            addedAtField: item.addedAt.timeIntervalSince1970,
        ]
    }

    /// Decodes a `folders/{id}/items/{itemId}` document back into a `FolderItem`.
    ///
    /// Returns `nil` when the document lacks a required field, or when `kind` is not a
    /// known `FolderItemKind` — an unknown kind is treated as malformed rather than
    /// guessed, so a bad document never invents an item type.
    static func item(from data: [String: Any], id: String) -> FolderItem? {
        guard
            let kindRaw = data[kindField] as? String,
            let kind = FolderItemKind(rawValue: kindRaw),
            let referenceId = data[referenceIdField] as? String,
            let title = data[titleField] as? String,
            let addedAtInterval = data[addedAtField] as? Double
        else { return nil }

        return FolderItem(
            id: id,
            kind: kind,
            referenceId: referenceId,
            title: title,
            addedAt: Date(timeIntervalSince1970: addedAtInterval)
        )
    }

    // MARK: - folders/{id}/members/{uid}

    /// Encodes a member as the document data written to `folders/{id}/members/{uid}`.
    ///
    /// - Parameter uid: the member's Firebase uid, which is the document id. It is not
    ///   written as a field (the document already carries it) and it is never derived
    ///   from the model: a member whose uid is unknown must not be given one.
    static func memberDocument(_ member: FolderMember, uid: String) -> [String: Any] {
        [
            nameField: member.name,
            permissionField: member.permission.rawValue,
            isOwnerField: member.isOwner,
        ]
    }

    /// Decodes a `folders/{id}/members/{uid}` document back into a `FolderMember`,
    /// identified by the uid that keys it.
    ///
    /// Returns `nil` when the document lacks a required field, or when `permission` is
    /// not a known `FolderPermission`. `isOwner` defaults to `false` when absent, so a
    /// document written before the flag existed still decodes.
    static func member(from data: [String: Any], uid: String) -> FolderMember? {
        guard
            let name = data[nameField] as? String,
            let permissionRaw = data[permissionField] as? String,
            let permission = FolderPermission(rawValue: permissionRaw)
        else { return nil }

        let isOwner = data[isOwnerField] as? Bool ?? false

        return FolderMember(id: uid, name: name, permission: permission, isOwner: isOwner, uid: uid)
    }

    /// The member documents to write under `folders/{id}/members` for a **new** folder,
    /// keyed by the uid that becomes each document's id.
    ///
    /// Only the owner is returned. `FolderMember` carries no Firebase uid, and the only
    /// uid this app can resolve is the folder owner's, supplied as `ownerUid`. A member
    /// added by display name has no uid — the approved schema keys member documents by uid
    /// (docs/05 §2.4), so such a member cannot be written, and this mapper will not invent
    /// a uid to place it. Those members are listed by `nameOnlyMembers(of:)` so the caller
    /// can keep them locally instead of losing them silently here.
    ///
    /// Leaving out the invited members is the whole limitation, not an oversight: it is
    /// why this is a create-time writer, and why an update must not overwrite the stored
    /// members with it.
    static func memberDocuments(
        of folder: SharedFolder,
        ownerUid: String
    ) -> [String: [String: Any]] {
        var documents: [String: [String: Any]] = [:]

        // The owner, keyed by the uid supplied by the caller — the folder document's own
        // `ownerUid`, which is the value the rules compare against.
        if let owner = folder.owner {
            documents[ownerUid] = memberDocument(owner, uid: ownerUid)
        }

        // Every OTHER member whose uid the app actually knows. Before `FolderMember.uid` existed
        // this set was always empty, which is why the writer used to be owner-only; a member
        // invited through the picker now carries a real uid and is written here, keyed by it.
        let ownerId = folder.owner?.id
        for member in folder.members where member.id != ownerId {
            guard let uid = member.uid, !uid.isEmpty else { continue }
            documents[uid] = memberDocument(member, uid: uid)
        }

        return documents
    }

    /// The uids to write into a **new** folder document's `memberUids` array, sorted for a
    /// stable value.
    ///
    /// It lists exactly the members whose Firebase uid this app can RESOLVE: the owner (whose uid
    /// is the explicit `ownerUid`) plus any member carrying a `FolderMember.uid` of its own — which
    /// today means someone invited through the classmate picker. A member added by typed display
    /// name only still has no uid and is still not listed here (see `nameOnlyMembers(of:)`).
    ///
    /// Because it is derived from the owner member and the members' own uids, and not from the
    /// document, it is only safe for a brand-new document. On an update, `memberUids` must be read
    /// from the stored document and preserved: replacing it with this value would erase every
    /// member uid the app cannot represent.
    static func memberUids(of folder: SharedFolder, ownerUid: String) -> [String] {
        memberDocuments(of: folder, ownerUid: ownerUid).keys.sorted()
    }

    /// The members the approved schema cannot store: those with no Firebase uid.
    ///
    /// A member invited through the classmate picker carries a real uid and is written by
    /// `memberDocuments(of:ownerUid:)`. A member added by TYPED DISPLAY NAME does not and cannot:
    /// `folders/{id}/members/{uid}` is keyed by uid (docs/05 §2.4), and no uid may be fabricated to
    /// place such a member — neither the model's own UUID nor the display name is an identity the
    /// rules would honour. They are returned so the caller can preserve them locally and re-attach
    /// them once they have a real uid.
    static func nameOnlyMembers(of folder: SharedFolder) -> [FolderMember] {
        let ownerId = folder.owner?.id
        return folder.members.filter { $0.id != ownerId && ($0.uid?.isEmpty ?? true) }
    }
}
