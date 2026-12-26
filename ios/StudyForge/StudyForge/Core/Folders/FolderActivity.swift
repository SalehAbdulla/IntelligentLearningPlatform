//
//  FolderActivity.swift
//  StudyForge
//
//  F08 — what HAPPENED in a folder: creation, renames, items in and out, members in and out, and
//  permission changes, each with who did it and when.
//
//  WHY THE EVENTS LIVE ON THE FOLDER AND NOT IN A NEW STORE
//  -------------------------------------------------------
//  A folder's members and items are already owned by `SharedFolder` and persisted by the existing
//  `FolderStore` (`FileFolderStore` writes one JSON file; `InMemoryFolderStore` holds the same
//  records in memory for previews and tests). Activity is the same kind of record — a small,
//  ordered list belonging to exactly one folder — so it goes to the same place, and persistence
//  comes for free with no new protocol, no new store to inject and nothing to keep in step.
//
//  WHAT THIS IS NOT
//  ----------------
//  It is not a Firestore-backed trail. `FolderFirestoreMapper` deliberately does not write these
//  events, because with the rules as they stand (`backend/firestore.rules`) an event would have to
//  live in a `folders/{id}/activity` subcollection that no rule yet describes, and writing one is
//  not this lane's to grant. So the record is LOCAL, exactly as a folder's members and items are
//  locally owned today, and cross-device activity is a documented backend dependency rather than
//  something quietly claimed.
//
//  NO FABRICATED HISTORY
//  ---------------------
//  A folder created before this field existed has an EMPTY log, and stays empty: nothing here
//  back-fills a creation event from `createdAt`, because inventing an actor and a timestamp for
//  something nobody recorded is the one thing an activity feed must never do. Every event in this
//  list was written by the action that caused it, at the moment it happened.
//

import Foundation

/// The kinds of thing a folder's activity log records.
///
/// One case per action the feature actually performs. The raw values are the stored vocabulary, so
/// a rename of a Swift case must not rewrite a stored log entry.
enum FolderActivityKind: String, Sendable, CaseIterable, Codable {

    /// The folder was created.
    case created

    /// The folder's name changed.
    case renamed

    /// A reference to an artefact was added.
    case itemAdded

    /// One or more references were removed.
    case itemRemoved

    /// Someone was invited.
    case memberInvited

    /// A member was removed.
    case memberRemoved

    /// A member's permission changed.
    case permissionChanged

    /// The folder's visibility changed.
    case visibilityChanged
}

/// One recorded thing that happened in a folder.
///
/// The actor is stored as a display name AND, when the app knows it, a uid — the name is what the
/// log READS (and what a legacy member without a uid can still supply), the uid is what identifies
/// the person. Neither is invented: `actorUid` is `nil` for an event recorded before a session's
/// uid was known, which is honest rather than a fabricated identifier.
///
/// `detail` is a SNAPSHOT of the thing the event is about — an item's title, a member's name — so
/// the log can be read without loading the artefact it mentions, and so it still reads correctly
/// after that artefact is gone.
struct FolderActivityEvent: Identifiable, Equatable, Sendable, Codable {

    let id: String
    var kind: FolderActivityKind
    var actorName: String
    var actorUid: String?
    var detail: String?
    let timestamp: Date

    init(
        id: String = UUID().uuidString,
        kind: FolderActivityKind,
        actorName: String,
        actorUid: String? = nil,
        detail: String? = nil,
        timestamp: Date = .now
    ) {
        self.id = id
        self.kind = kind
        self.actorName = actorName
        self.actorUid = actorUid
        self.detail = detail
        self.timestamp = timestamp
    }

    /// The events to draw, newest first.
    ///
    /// Sorted rather than trusted to be stored in order: a log written on one device and read on
    /// another, or a fixture assembled by hand, must not be able to render out of sequence. Ties
    /// keep their relative order, so two events written in the same clock tick still read in the
    /// order they happened.
    static func newestFirst(_ events: [FolderActivityEvent]) -> [FolderActivityEvent] {
        events.enumerated()
            .sorted { lhs, rhs in
                if lhs.element.timestamp == rhs.element.timestamp {
                    return lhs.offset > rhs.offset
                }
                return lhs.element.timestamp > rhs.element.timestamp
            }
            .map(\.element)
    }
}
