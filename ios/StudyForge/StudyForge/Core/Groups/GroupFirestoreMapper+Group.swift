
import Foundation

extension GroupFirestoreMapper {

    // MARK: - Group document

    /// The group's own document, with its pinned resources inline and unresolved members as invites.
    static func groupDocument(
        for group: StudyGroup,
        ownerUid: String,
        resolvedMemberUids: [String]
    ) -> [String: Any] {
        var uids = Set(resolvedMemberUids)
        uids.insert(ownerUid)

        var document: [String: Any] = [
            GroupDocumentLayout.ownerUid: ownerUid,
            GroupDocumentLayout.name: group.name,
            GroupDocumentLayout.coverSeed: group.coverSeed,
            GroupDocumentLayout.inviteCode: group.inviteCode,
            GroupDocumentLayout.memberUids: Array(uids).sorted(),
            GroupDocumentLayout.invites: group.members
                .filter { !$0.isOwner && !uids.contains($0.id) }
                .map { [GroupDocumentLayout.inviteName: $0.name] },
            GroupDocumentLayout.resources: group.resources.map { resource in
                [
                    GroupDocumentLayout.kind: resource.kind.rawValue,
                    GroupDocumentLayout.referenceId: resource.referenceId,
                    GroupDocumentLayout.title: resource.title,
                    GroupDocumentLayout.pinnedBy: resource.pinnedBy,
                    GroupDocumentLayout.pinnedAt: resource.pinnedAt.timeIntervalSince1970,
                ]
            },
            GroupDocumentLayout.createdAt: group.createdAt.timeIntervalSince1970,
            GroupDocumentLayout.updatedAt: group.updatedAt.timeIntervalSince1970,
        ]
        if let nextSessionAt = group.nextSessionAt {
            document[GroupDocumentLayout.nextSessionAt] = nextSessionAt.timeIntervalSince1970
        }
        return document
    }

    /// Rebuilds a group from its document plus the members and messages read from their subcollections.
    ///
    /// `nil` when the document cannot be a group: `name`, `inviteCode` and `createdAt` are required,
    /// because a group nobody can join and that sorts as 1970 is worse than an absent one.
    static func group(
        id: String,
        document: [String: Any],
        members: [GroupMember],
        messages: [GroupMessage]
    ) -> StudyGroup? {
        guard
            let name = document[GroupDocumentLayout.name] as? String,
            let inviteCode = document[GroupDocumentLayout.inviteCode] as? String,
            let createdSeconds = document[GroupDocumentLayout.createdAt] as? Double
        else {
            return nil
        }

        let resources = (document[GroupDocumentLayout.resources] as? [[String: Any]] ?? [])
            .compactMap { entry -> GroupResource? in
                guard
                    let kind = entry[GroupDocumentLayout.kind] as? String,
                    let referenceId = entry[GroupDocumentLayout.referenceId] as? String,
                    let pinnedSeconds = entry[GroupDocumentLayout.pinnedAt] as? Double
                else {
                    return nil
                }
                return GroupResource(
                    kind: GroupResourceKind(rawValue: kind) ?? .material,
                    referenceId: referenceId,
                    title: entry[GroupDocumentLayout.title] as? String ?? referenceId,
                    pinnedBy: entry[GroupDocumentLayout.pinnedBy] as? String ?? "",
                    pinnedAt: Date(timeIntervalSince1970: pinnedSeconds)
                )
            }

        return StudyGroup(
            id: id,
            name: name,
            coverSeed: document[GroupDocumentLayout.coverSeed] as? Int ?? 0,
            inviteCode: inviteCode,
            members: members,
            messages: messages,
            resources: resources,
            nextSessionAt: (document[GroupDocumentLayout.nextSessionAt] as? Double)
                .map { Date(timeIntervalSince1970: $0) },
            createdAt: Date(timeIntervalSince1970: createdSeconds),
            updatedAt: Date(
                timeIntervalSince1970: document[GroupDocumentLayout.updatedAt] as? Double
                    ?? createdSeconds
            )
        )
    }

    /// The membership document that makes the owner able to read their own group.
    static func ownerMemberDocument(name: String) -> [String: Any] {
        [GroupDocumentLayout.memberName: name, GroupDocumentLayout.role: GroupDocumentLayout.ownerRole]
    }

    /// Rebuilds a member from a membership document.
    ///
    /// The owner is derived from the ROLE, not from comparing ids, because the document id is what the
    /// rules use and the role is what the screen shows; deriving one from the other keeps them in step.
    static func member(uid: String, document: [String: Any]) -> GroupMember {
        GroupMember(
            id: uid,
            name: document[GroupDocumentLayout.memberName] as? String ?? uid,
            isOwner: document[GroupDocumentLayout.role] as? String == GroupDocumentLayout.ownerRole
        )
    }

    /// Invited people who have not yet joined, read back so the member list is honest.
    static func invitedMembers(_ document: [String: Any]) -> [GroupMember] {
        (document[GroupDocumentLayout.invites] as? [[String: Any]] ?? []).map {
            GroupMember(name: $0[GroupDocumentLayout.inviteName] as? String ?? "", isOwner: false)
        }
    }
}
