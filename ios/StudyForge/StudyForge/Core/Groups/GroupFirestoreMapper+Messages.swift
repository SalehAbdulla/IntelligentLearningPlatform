
import Foundation

extension GroupFirestoreMapper {

    // MARK: - Message document

    /// One chat message. `uid` is the author and comes from the session: `firestore.rules` refuses a
    /// message whose `uid` is not the caller's.
    static func messageDocument(for message: GroupMessage, authorUid: String) -> [String: Any] {
        [
            GroupDocumentLayout.uid: authorUid,
            GroupDocumentLayout.senderName: message.senderName,
            GroupDocumentLayout.text: message.text,
            GroupDocumentLayout.sentAt: message.sentAt.timeIntervalSince1970,
            GroupDocumentLayout.isSystem: message.isSystem,
        ]
    }

    /// Rebuilds a message, or `nil` when the document is not one.
    ///
    /// A message with no `sentAt` cannot be placed in the conversation and is dropped; the author's uid
    /// is not required to READ a message, because the rules already decided who may read it.
    static func message(id: String, document: [String: Any]) -> GroupMessage? {
        guard let sentSeconds = document[GroupDocumentLayout.sentAt] as? Double else {
            return nil
        }
        return GroupMessage(
            id: id,
            senderName: document[GroupDocumentLayout.senderName] as? String ?? "",
            text: document[GroupDocumentLayout.text] as? String ?? "",
            sentAt: Date(timeIntervalSince1970: sentSeconds),
            isSystem: document[GroupDocumentLayout.isSystem] as? Bool ?? false
        )
    }
}
