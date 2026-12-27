//
//  FolderVisibility.swift
//  StudyForge
//
//  F08 — who a folder is FOR: its owner alone, or the members it has been shared with.
//
//  ONLY WHAT THE BACKEND CAN ENFORCE
//  ---------------------------------
//  `backend/firestore.rules` (the `folders/{folderId}` block) grants read through MEMBERSHIP:
//  `allow read: if isAdmin() || isMember()`, where `isMember()` is
//  `exists(folders/{folderId}/members/$(uid()))`. A member document may only be written by the
//  folder's owner (`allow write: if isAdmin() || (isMember() && folder().ownerUid == uid())`).
//  There is therefore no rule anywhere that grants a folder to "anyone signed in" or to "anyone
//  with the link" — so this app offers no such mode. Presenting one would be a switch the server
//  does not honour, which is exactly the misleading UI this feature is told to avoid.
//
//  What the rules DO make enforceable, precisely, and what F08 now says they mean:
//    · `.shared` (Public)  — the folder is DISCOVERABLE: any student may find it by searching
//                            folders and open a READ-ONLY preview. The OWNER may add members, and
//                            each member may read it. A non-member sees it read-only.
//    · `.privateToOwner` (Private) — the folder is NOT discoverable: it appears in nobody's
//                            search, and is visible only to the owner and the members the owner
//                            has added. The OWNER may still add members.
//
//  IN BOTH CASES, ONLY THE OWNER may add or remove members, and only the owner may change the
//  visibility. That is a ROLE rule (`FolderRole.owner`), so it holds whatever the visibility is —
//  see `FolderDetailViewModel.canInvite`. (Before this change a Private folder refused every
//  invitation; it no longer does, because member management is now the owner's alone rather than
//  something a visibility switch could turn off.)
//
//  Storage note: the STORED raw values are unchanged — `"shared"` and `"private"` — so every
//  folder written by an earlier build still decodes, and no data is migrated.
//
//  SAFE DEFAULT FOR EXISTING FOLDERS
//  ---------------------------------
//  `default` is `.shared`, because that is what a folder already WAS before this field existed:
//  membership governed access and members could be invited. Defaulting to `.privateToOwner` would
//  retroactively "hide" folders that already have members, which would be a silent access change
//  to somebody else's data. A default must never narrow access a student already granted.
//

import Foundation

/// Who may see a folder: its owner alone, or the members it has been shared with.
enum FolderVisibility: String, Sendable, CaseIterable, Codable, Identifiable {

    /// The owner plus every member the folder has been shared with. What every folder was before
    /// this field existed, and therefore the default for a legacy record.
    case shared = "shared"

    /// The owner, and nobody else. The app refuses invitations, so the rules' membership check
    /// keeps everyone else out — see the note at the top of the file.
    ///
    /// The case is not spelled `private` because that is a Swift keyword; the STORED value is
    /// `"private"`, which is what a document holds and what a future query would match on.
    case privateToOwner = "private"

    var id: String { rawValue }

    /// The visibility a folder with none stored decodes to — the safe, non-narrowing one.
    static let `default`: FolderVisibility = .shared

    /// Whether a folder with this visibility may be FOUND by search.
    ///
    /// Public (`shared`) is discoverable: any student may find it and open a READ-ONLY preview.
    /// Private (`privateToOwner`) is not: it is invisible to anyone the owner has not added.
    ///
    /// Note what is NOT here any more: a per-visibility invitation gate. Under the F08 rules the
    /// OWNER may add or remove members on BOTH visibilities, so «who may be added» is decided by
    /// the caller's ROLE (`FolderRole.owner`), never by the visibility. A private folder is
    /// discoverable-by-nobody but still member-manageable by its owner.
    var isDiscoverable: Bool { self == .shared }
}
