//
//  CourseGroupCreator.swift
//  StudyForge
//
//  F08 — the course's "Create study group" button, as a collaborator with one job.
//
//  A COURSE AND A STUDY GROUP ARE DIFFERENT RECORDS, AND THIS IS THE ONLY BRIDGE
//  ---------------------------------------------------------------------------
//  A course is a `SharedFolder` with `kind == .course`; a study group is F09's `StudyGroup`, kept by a
//  `GroupStore` that is a different seam entirely. Nothing else in the folder feature touches a group, so
//  the crossing lives in one type with one method, where it can be read and tested on its own.
//
//  WHY IT REFUSES RATHER THAN TRUSTS
//  --------------------------------
//  The button is drawn only for the course's owner, but a visible control is not authorisation: this
//  method re-checks the KIND and the caller's ROLE through `SharedFolder.role(forMemberUid:name:)` — the
//  same owner rule the rest of F08 uses — so a caller that skipped the UI is refused.
//
//  AND WHY IT WILL NOT MAKE A SECOND GROUP
//  ---------------------------------------
//  Pressing the button twice must not leave a course with two groups that differ only by their invite
//  codes. An existing group with this course's name, OWNED by this person, is reported instead of
//  duplicated. (`StudyGroup`/`GroupMember` carry no uid on this branch — the uid arrives with F09's
//  member-identity work — so the owner is matched by name, exactly as `SharedFolder.contains(memberNamed:)`
//  does for a legacy member.)
//

import Foundation

/// What happened when a course tried to start its study group.
///
/// A result rather than a thrown error, because every case is something the screen SAYS: "created",
/// "already there", or "not allowed" are three different sentences, and only the last is a failure.
enum CourseGroupOutcome: Equatable {

    /// The group was created, named after the course.
    case created(groupName: String)

    /// This person already made the course's group, so nothing was created.
    case alreadyOwns(groupName: String)

    /// The record is not a course — an ordinary folder has no cohort to gather.
    case notACourse

    /// The caller is not the course's owner.
    case notTheOwner

    /// The store refused the write.
    case failed
}

/// Creates ONE default study group for a course.
struct CourseGroupCreator {

    private let groups: any GroupStore

    /// - Parameter groups: where the group is written. Defaulted to the on-device store, the same seam
    ///   `AppContainer` wires for the group screens, so a course's group appears in the group list beside
    ///   every other group. A test passes its own.
    init(groups: any GroupStore = FileGroupStore()) {
        self.groups = groups
    }

    /// Creates the course's study group, owned by the course's owner, or explains why it did not.
    ///
    /// The group carries the course's NAME, and exactly one member: the owner, marked `isOwner` so the
    /// group board knows whose it is. Nobody else is added — a course's members are not a group's members
    /// until someone invites them, and inventing that membership here would put classmates in a group
    /// they never joined.
    func createGroup(
        for folder: SharedFolder,
        ownerName: String,
        ownerUid: String?
    ) async -> CourseGroupOutcome {
        guard folder.kind == .course else { return .notACourse }
        guard folder.role(forMemberUid: ownerUid, name: ownerName) == .owner else { return .notTheOwner }

        do {
            let existing = try await groups.all()
            if let already = existing.first(where: { $0.name == folder.name && isOwned($0, by: ownerName) }) {
                return .alreadyOwns(groupName: already.name)
            }

            let group = StudyGroup(
                name: folder.name,
                members: [GroupMember(name: ownerName, isOwner: true, isOnline: true)]
            )
            try await groups.add(group)
            return .created(groupName: group.name)
        } catch {
            return .failed
        }
    }

    /// Whether `group` is already the one this person owns, matched on the owner MEMBER by name.
    ///
    /// Trimmed and case-insensitive, the rule `SharedFolder.contains(memberNamed:)` uses. An empty name
    /// matches nothing: a search for "" must not find the first group it looks at and call it a duplicate.
    private func isOwned(_ group: StudyGroup, by name: String) -> Bool {
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return false }
        return group.members.contains { $0.isOwner && $0.name.lowercased() == needle }
    }
}
