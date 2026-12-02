
import Foundation

extension FolderFirestoreMapper {

    // MARK: - Item document

    /// A shared item reference: never a copy of the artefact.
    static func itemDocument(for item: FolderItem) -> [String: Any] {
        [
            FolderDocumentLayout.kind: item.kind.rawValue,
            FolderDocumentLayout.referenceId: item.referenceId,
            FolderDocumentLayout.title: item.title,
            FolderDocumentLayout.addedAt: item.addedAt.timeIntervalSince1970,
        ]
    }

    /// Rebuilds an item, or `nil` when the document cannot be one.
    ///
    /// `referenceId` and `kind` are required: an item with no reference points at nothing, so showing it
    /// would put a row in the folder that cannot be opened.
    static func item(id: String, document: [String: Any]) -> FolderItem? {
        guard
            let kind = document[FolderDocumentLayout.kind] as? String,
            let referenceId = document[FolderDocumentLayout.referenceId] as? String,
            let addedSeconds = document[FolderDocumentLayout.addedAt] as? Double
        else {
            return nil
        }

        return FolderItem(
            id: id,
            kind: FolderItemKind(rawValue: kind) ?? .material,
            referenceId: referenceId,
            title: document[FolderDocumentLayout.title] as? String ?? referenceId,
            addedAt: Date(timeIntervalSince1970: addedSeconds)
        )
    }
}
