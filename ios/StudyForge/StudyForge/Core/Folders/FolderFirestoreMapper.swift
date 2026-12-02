//
//  FolderFirestoreMapper.swift
//  StudyForge
//
//  `folders/{id}` + `folders/{id}/members/{uid}` + `folders/{id}/items/{id}` ⇄ `SharedFolder`.
//
//  THE RULES READ MEMBERSHIP FROM A SUBCOLLECTION, NOT A FIELD
//  ----------------------------------------------------------
//  `firestore.rules` decides whether a folder may be read with
//  `exists(/folders/{id}/members/{uid()})`. That has one consequence a mapper must respect: **the owner
//  needs a membership document too**, or they cannot open the folder they just created. So `add` always
//  writes `members/{ownerUid}` in the same batch as the folder, and `memberUids` on the folder document
//  exists only so the list query can use `arrayContains` (the index for it is already declared).
//
//  WHY AN INVITE IS A NAME, NOT AN INVENTED UID
//  -------------------------------------------
//  `FolderMember.id` is a UUID in the domain, because a member can be recorded before their account is
//  known. Writing that UUID as `members/{id}` would create a membership document for nobody: the rules
//  would still deny the real person, and the folder would look shared while granting nothing. A wrong
//  row is worse than an absent one. So unresolved members are stored as `invites: [{name, permission}]`
//  and become real memberships when the invite flow resolves a name to a uid (F12). That is a deliberate
//  limit, not an oversight, and it is the one place in this data layer where a feature is knowingly
//  partial.
//

import Foundation

/// Field names for a folder, its members and its items.
enum FolderDocumentLayout {

    static let collection = "folders"
    static let members = "members"
    static let items = "items"

    // Folder
    static let ownerUid = "ownerUid"
    static let name = "name"
    static let memberUids = "memberUids"
    static let invites = "invites"
    static let createdAt = "createdAt"
    static let updatedAt = "updatedAt"

    // Member
    static let memberName = "name"
    static let permission = "permission"
    static let isOwner = "isOwner"

    // Invite
    static let inviteName = "name"
    static let invitePermission = "permission"

    // Item
    static let kind = "kind"
    static let referenceId = "referenceId"
    static let title = "title"
    static let addedAt = "addedAt"
}

/// The mapping between a `SharedFolder` and its documents.
enum FolderFirestoreMapper {}
