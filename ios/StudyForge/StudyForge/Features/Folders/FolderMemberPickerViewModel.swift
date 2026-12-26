//
//  FolderMemberPickerViewModel.swift
//  StudyForge
//
//  F08 — presentation logic for the classmate picker that replaced typed-name invitations (I04's
//  invite step).
//
//  WHY A PICKER AND NOT A TEXT FIELD
//  --------------------------------
//  A typed display name is not an identity. It cannot key `folders/{id}/members/{uid}`, it collapses
//  two students who share a name into one row, and it cannot be checked against the cohort. A picked
//  CLASSMATE carries a real uid, so the member it creates is identifiable — which is what the rest
//  of F08 now depends on.
//
//  WHO CANNOT BE OFFERED
//  ---------------------
//  Three exclusions, all resolved here rather than left to the view, so a stale list or a stale
//  selection cannot slip past them: the current user (inviting yourself is meaningless), the folder's
//  owner (already the member with the most access), and anyone already in the folder (a duplicate).
//  The last is checked twice over — by uid, and by name against the LEGACY members who have no uid —
//  so a name-only member is not invited a second time.
//
//  THE DIRECTORY MAY BE EMPTY, AND SAYS SO
//  --------------------------------------
//  `FolderMemberDirectory`'s default implementation offers nobody (see its header): the app has no
//  classmate query yet. The picker therefore shows its empty state rather than a hardcoded sample
//  roster, and this view model is the only place that decides whether "empty" means "nothing found"
//  or "there is nothing to search" — by whether a query was typed.
//

import Foundation

@MainActor
@Observable
final class FolderMemberPickerViewModel {

    // MARK: Bound state

    /// The search field's text.
    var query = ""

    /// The permission every selected classmate will be invited with.
    ///
    /// One permission for the whole selection: the design's invite step asks for the level once, and a
    /// per-person level would need a control per row for a decision the owner can change later anyway.
    /// Defaults to the least access, so an invitation nobody changed grants the least.
    var permission: FolderPermission = .view

    private(set) var state: LoadState<[FolderMemberCandidate]> = .idle

    /// The classmates chosen so far, keyed by uid.
    ///
    /// A dictionary rather than a set of ids so a selected classmate keeps their NAME even after the
    /// search moves on — a selection must not become nameless because the query changed.
    private(set) var chosen: [String: FolderMemberCandidate] = [:]

    private let directory: any FolderMemberDirectory

    /// The signed-in student's uid, when known — excluded from the results.
    private let currentUserUid: String?

    /// The folder owner's uid, when known — excluded from the results.
    private let ownerUid: String?

    /// Uids already in the folder.
    private let existingUids: Set<String>

    /// Lower-cased names of members already in the folder that carry NO uid.
    ///
    /// The legacy half of the duplicate guard: a name-only member cannot be matched by uid, so a
    /// classmate with that exact name is treated as the same person rather than invited twice.
    private let existingLegacyNames: Set<String>

    init(
        directory: any FolderMemberDirectory,
        currentUserUid: String?,
        ownerUid: String?,
        existingMembers: [FolderMember]
    ) {
        self.directory = directory
        self.currentUserUid = currentUserUid
        self.ownerUid = ownerUid
        self.existingUids = Set(existingMembers.compactMap { $0.uid })
        self.existingLegacyNames = Set(
            existingMembers
                .filter { $0.uid == nil }
                .map { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        )
    }

    // MARK: Derived

    /// The classmates to draw: the last search's inviteable matches.
    var results: [FolderMemberCandidate] { state.value ?? [] }

    var isLoading: Bool { state.isLoading }
    var isEmpty: Bool { if case .empty = state { return true }; return false }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    /// Whether the empty state means "no classmates at all" (no query typed) or "nothing matched".
    ///
    /// Two different situations that need two different sentences, and the picker cannot tell them
    /// apart from an empty list alone.
    var isUnfilteredEmpty: Bool {
        isEmpty && query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The selection, in a stable order for the confirm summary.
    var selected: [FolderMemberCandidate] {
        chosen.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var selectedCount: Int { chosen.count }

    /// Whether the invitation can be sent — at least one classmate chosen.
    var canConfirm: Bool { !chosen.isEmpty }

    func isSelected(_ candidate: FolderMemberCandidate) -> Bool {
        chosen[candidate.uid] != nil
    }

    // MARK: Copy

    var title: String { L10n.tutorInviteStudent.string }
    var searchPlaceholder: String { L10n.tutorRosterSearchPlaceholder.string }
    var permissionLabel: String { L10n.folderPermissionLabel.string }
    var confirmTitle: String { L10n.tutorInviteStudent.string }
    var cancelTitle: String { L10n.commonCancel.string }

    /// The empty state: the roster's "nothing to show" line, or its "nothing matched" line.
    var emptyTitle: String {
        isUnfilteredEmpty ? L10n.tutorRosterEmptyTitle.string : L10n.tutorRosterNoMatch.string
    }

    var emptyBody: String? {
        isUnfilteredEmpty ? L10n.tutorRosterEmptyBody.string : nil
    }

    func permissionTitle(_ permission: FolderPermission) -> String {
        switch permission {
        case .view: L10n.folderPermissionView.string
        case .comment: L10n.folderPermissionComment.string
        case .edit: L10n.folderPermissionEdit.string
        }
    }

    // MARK: Actions

    /// Runs a search and filters out everyone who may not be invited.
    ///
    /// An empty query lists the whole available directory, which is what the picker shows before the
    /// student types. A failure is shown as an error state rather than as "no results" — the two call
    /// for different words, and "we could not ask" is not "there is nobody".
    func search() async {
        state = .loading
        do {
            let matches = try await directory.candidates(matching: query)
            let inviteable = matches.filter(isInviteable)
            state = inviteable.isEmpty ? .empty : .loaded(inviteable)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Adds or removes a classmate from the selection.
    func toggle(_ candidate: FolderMemberCandidate) {
        if chosen[candidate.uid] != nil {
            chosen[candidate.uid] = nil
        } else if isInviteable(candidate) {
            chosen[candidate.uid] = candidate
        }
    }

    /// Whether this classmate may be invited: not the current user, not the owner, not already in.
    func isInviteable(_ candidate: FolderMemberCandidate) -> Bool {
        if let currentUserUid, candidate.uid == currentUserUid { return false }
        if let ownerUid, candidate.uid == ownerUid { return false }
        if existingUids.contains(candidate.uid) { return false }
        let name = candidate.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if existingLegacyNames.contains(name) { return false }
        return true
    }

    func clearSelection() { chosen.removeAll() }
}
