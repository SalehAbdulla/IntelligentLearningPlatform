
import Foundation

extension FolderFirestoreMapper {

    // MARK: - Folder document

    /// The folder's own document, without members or items.
    ///
    /// `ownerUid` comes from the session, not from `folder.owner`, because the domain's member id is a
    /// UUID and the rules compare against `uid()`. `memberUids` lists only identities that ARE uids: the
    /// owner, plus any member whose id the invite flow has already resolved.
    static func folderDocument(
        for folder: SharedFolder,
        ownerUid: String,
        ownerName: String,
        resolvedMemberUids: [String]
    ) -> [String: Any] {
        var uids = Set(resolvedMemberUids)
        uids.insert(ownerUid)

        let invites = folder.members
            .filter { !$0.isOwner && !uids.contains($0.id) }
            .map {
                [
                    FolderDocumentLayout.inviteName: $0.name,
                    FolderDocumentLayout.invitePermission: $0.permission.rawValue,
                ]
            }

        return [
            FolderDocumentLayout.ownerUid: ownerUid,
            FolderDocumentLayout.name: folder.name,
            FolderDocumentLayout.memberUids: Array(uids).sorted(),
            FolderDocumentLayout.invites: invites,
            FolderDocumentLayout.createdAt: folder.createdAt.timeIntervalSince1970,
            FolderDocumentLayout.updatedAt: folder.updatedAt.timeIntervalSince1970,
            // Kept for the members subcollection writer, which needs the display name.
            "ownerName": ownerName,
        ]
    }

    /// Rebuilds a folder from its document plus the members and items read from their subcollections.
    ///
    /// `nil` when the document cannot be a folder. `name` and `createdAt` are required; `updatedAt` falls
    /// back to `createdAt` so a folder never sorts as 1970.
    static func folder(
        id: String,
        document: [String: Any],
        members: [FolderMember],
        items: [FolderItem]
    ) -> SharedFolder? {
        guard
            let name = document[FolderDocumentLayout.name] as? String,
            let createdSeconds = document[FolderDocumentLayout.createdAt] as? Double
        else {
            return nil
        }

        return SharedFolder(
            id: id,
            name: name,
            members: members,
            items: items,
            createdAt: Date(timeIntervalSince1970: createdSeconds),
            updatedAt: Date(
                timeIntervalSince1970: document[FolderDocumentLayout.updatedAt] as? Double
                    ?? createdSeconds
            )
        )
    }

    /// The membership document that makes the owner able to read their own folder.
    static func ownerMemberDocument(name: String) -> [String: Any] {
        [
            FolderDocumentLayout.memberName: name,
            FolderDocumentLayout.permission: FolderPermission.edit.rawValue,
            FolderDocumentLayout.isOwner: true,
        ]
    }

    /// A membership document for a member whose uid is known.
    static func memberDocument(for member: FolderMember) -> [String: Any] {
        [
            FolderDocumentLayout.memberName: member.name,
            FolderDocumentLayout.permission: member.permission.rawValue,
            FolderDocumentLayout.isOwner: member.isOwner,
        ]
    }

    /// Rebuilds a member from a membership document.
    ///
    /// An unknown permission reads as `.view`: a permission this app no longer understands must never
    /// become more powerful than the weakest one it does.
    static func member(uid: String, document: [String: Any]) -> FolderMember {
        FolderMember(
            id: uid,
            name: document[FolderDocumentLayout.memberName] as? String ?? uid,
            permission: FolderPermission(
                rawValue: document[FolderDocumentLayout.permission] as? String ?? ""
            ) ?? .view,
            isOwner: document[FolderDocumentLayout.isOwner] as? Bool ?? false
        )
    }

    /// The unresolved invitations, read back as non-owner members so the UI can still show them.
    static func invitedMembers(_ document: [String: Any]) -> [FolderMember] {
        (document[FolderDocumentLayout.invites] as? [[String: Any]] ?? []).map { invite in
            FolderMember(
                name: invite[FolderDocumentLayout.inviteName] as? String ?? "",
                permission: FolderPermission(
                    rawValue: invite[FolderDocumentLayout.invitePermission] as? String ?? ""
                ) ?? .view,
                isOwner: false
            )
        }
    }
}
