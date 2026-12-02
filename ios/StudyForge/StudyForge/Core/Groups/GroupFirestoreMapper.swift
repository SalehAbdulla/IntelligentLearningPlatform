//
//  GroupFirestoreMapper.swift
//  StudyForge
//
//  `groups/{id}` + `members/{uid}` + `messages/{id}` ⇄ `StudyGroup`.
//
//  THREE THINGS THE RULES FORCE, WHICH THE DOMAIN DOES NOT SHOW
//  -----------------------------------------------------------
//  1. **Membership is a document again** (`exists(/groups/{id}/members/{uid()})`), so the owner needs
//     `members/{ownerUid}` written with the group, exactly as with folders.
//  2. **Messages carry the author's uid**, because `create` requires `request.resource.data.uid == uid()`.
//     `GroupMessage` has only `senderName`, so the uid comes from the session at write time and the name
//     is kept for display. A message is never rewritten: `update` is limited to the author and refuses
//     the moderation fields, so rewriting one to record a new reply would either fail or lose the history.
//     Chat is therefore append-only here.
//  3. **Resources have no collection of their own.** The rules define `members`, `messages` and
//     `moderation` under a group and nothing else, and an undeclared subcollection is denied by default.
//     A pinned resource is small and bounded, so it lives as an array ON the group document, which the
//     group's update rule already authorises.
//
//  AND ONE THING THAT CANNOT WORK FROM THE CLIENT
//  ----------------------------------------------
//  `group(withInviteCode:)` is implemented as a query, but `firestore.rules` allows a group read only to
//  a member (`isAdmin() || isMember()`). A student who is NOT yet in the group therefore cannot read it to
//  find it, so joining by code needs a callable Cloud Function that resolves the code server-side. That is
//  recorded in `FirestoreGroupStore.group(withInviteCode:)` rather than papered over with a query that
//  silently returns nil for every real invitee.
//

import Foundation

/// Field names for a group, its members and its messages.
enum GroupDocumentLayout {

    static let collection = "groups"
    static let members = "members"
    static let messages = "messages"

    // Group
    static let ownerUid = "ownerUid"
    static let name = "name"
    static let coverSeed = "coverSeed"
    static let inviteCode = "inviteCode"
    static let nextSessionAt = "nextSessionAt"
    static let memberUids = "memberUids"
    static let invites = "invites"
    static let resources = "resources"
    static let createdAt = "createdAt"
    static let updatedAt = "updatedAt"

    // Member
    static let memberName = "name"
    static let role = "role"
    static let ownerRole = "owner"

    // Message
    static let uid = "uid"
    static let senderName = "senderName"
    static let text = "text"
    static let sentAt = "sentAt"
    static let isSystem = "isSystem"

    // Resource (an array element)
    static let kind = "kind"
    static let referenceId = "referenceId"
    static let title = "title"
    static let pinnedBy = "pinnedBy"
    static let pinnedAt = "pinnedAt"

    // Invite (an array element)
    static let inviteName = "name"
}

/// The mapping between a `StudyGroup` and its documents.
enum GroupFirestoreMapper {}
