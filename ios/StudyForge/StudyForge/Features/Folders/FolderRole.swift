//
//  FolderRole.swift
//  StudyForge
//
//  F08 — the signed-in student's ROLE in a shared folder, resolved from their OWN membership.
//
//  WHY A ROLE, SEPARATE FROM A PERMISSION
//  --------------------------------------
//  `FolderPermission` (view / comment / edit) is the stored vocabulary a member carries. The UI needs
//  the student's ROLE — Owner, Editor, Viewer or Commenter — and, crucially, it has to be the role of
//  the CURRENT USER. "Does this folder have an owner?" and "can anyone here edit?" are different
//  questions from "what may the student do?", and answering the wrong one is exactly what let a
//  Viewer see a working "Add item".
//
//  One resolver, in one place, so the detail screen's Add-item gate and I01's role pill can never
//  disagree about who the student is in a given folder.
//

import Foundation

/// The signed-in student's role in a folder, derived only from THEIR OWN membership entry.
enum FolderRole: Equatable {
    case owner
    case editor
    case viewer
    case commenter
    /// The student is not a member of this folder at all.
    case none

    /// Whether this role may add items to the folder.
    ///
    /// Owner and Editor may; Viewer, Commenter and a non-member may not. This is a capability of the
    /// ROLE, not of `FolderPermission` — that type's own `canAddItems` is unchanged and still means
    /// what it always did for the stored vocabulary.
    var canAddItems: Bool { self == .owner || self == .editor }

    /// Whether this role may WRITE to the folder.
    ///
    /// The same predicate as `canAddItems`, named for what the screens ask when the subject is the
    /// FOLDER rather than one of its items: an owner or editor may rename or delete it. Viewer,
    /// Commenter and a non-member may not. This is the rule the backend calls `canWrite`.
    var canWrite: Bool { canAddItems }
}

extension FolderRole {

    /// Maps one membership entry onto the role it represents. The owner is the owner whatever
    /// permission they carry; everyone else is named by their stored permission.
    init(member: FolderMember) {
        if member.isOwner {
            self = .owner
        } else {
            switch member.permission {
            case .edit: self = .editor
            case .comment: self = .commenter
            case .view: self = .viewer
            }
        }
    }
}

extension SharedFolder {

    /// The role `name` holds in this folder, resolved by matching THEIR membership entry.
    ///
    /// Returns `.none` when no member carries that name — the safe default, because a student who is
    /// not a member is not an editor and must not be able to add items. Matching trims surrounding
    /// whitespace and ignores case, the same rule `contains(memberNamed:)` already uses.
    func role(forMemberNamed name: String) -> FolderRole {
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty,
              let member = members.first(where: { $0.name.lowercased() == needle })
        else {
            return .none
        }
        return FolderRole(member: member)
    }
}
