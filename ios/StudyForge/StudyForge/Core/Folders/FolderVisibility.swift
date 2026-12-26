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
//  What the rules DO make enforceable, precisely:
//    · `.shared`        — the owner may invite members, and each invited member may read it.
//    · `.privateToOwner` — the app refuses every invitation, so `memberUids` stays `[owner]` and
//                          no member document exists, so `isMember()` is false for everybody else
//                          and the rules deny them the read. This is real enforcement, not a
//                          label: the client is the only writer of member documents, and the
//                          rules independently refuse a non-owner's write.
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

    /// Whether members may be invited to a folder with this visibility.
    ///
    /// This is the single predicate the "Add member" control and `FolderDetailViewModel.addMember`
    /// both consult, so the button and the action can never disagree — the same discipline
    /// `FolderRole.canAddItems` follows for items.
    var allowsInvitations: Bool { self == .shared }
}
