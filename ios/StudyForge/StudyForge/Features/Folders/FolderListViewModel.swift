//
//  FolderListViewModel.swift
//  StudyForge
//
//  Presentation logic for I01 — the shared folders the student manages.
//
//  WHO IS "ME"
//  -----------
//  There is no server yet, so every folder on this device was created by the signed-in student, and
//  the role pill reads "Owner". A folder the student was INVITED to — where their own role would be
//  Viewer or Editor — only exists once a real backend grants it, and the UI is already written to
//  show whatever `SharedFolder` records rather than assuming ownership.
//

import Foundation

@MainActor
@Observable
final class FolderListViewModel {

    // MARK: Bound state

    /// The new folder's name, bound to the create sheet's field.
    var name = ""

    /// The create sheet's colour, icon, visibility and optional linked course.
    ///
    /// Bound controls, defaulted to the safe value, so a student who changes nothing gets a folder
    /// with the app's default look. Visibility defaults to PRIVATE (owner-only): a new folder is not
    /// shared with anybody until the student chooses to share it — and it can be shared afterwards
    /// whatever its visibility.
    var newFolderColor: FolderColor = .default
    var newFolderIcon: FolderIcon = .default
    var newFolderVisibility: FolderVisibility = .privateToOwner
    var newFolderCourseId: String? = nil

    /// What the create sheet is making: an ordinary folder, or a course.
    ///
    /// Bound to the same `kind` the screen's filter is on, so opening "New course" from the Courses side
    /// cannot create a folder by accident. Defaulted to `.folder`, the only kind a student may create.
    var newFolderKind: FolderKind = .folder

    /// Whether this student may create a COURSE: a tutor or an admin, and nobody else.
    ///
    /// The button reads this, and `create(ownerName:)` re-checks it — presentation and authorisation are
    /// not the same thing.
    var canCreateCourse: Bool { CourseCreationPolicy.canCreate(role: role) }

    /// The folder-search field's text. A non-empty query turns the list into "My folders" plus a
    /// "Public folders" results section.
    var searchQuery = ""

    /// The PUBLIC folders a search found — always excluding the student's own. Empty until a search
    /// runs, and empty again when the query is cleared.
    private(set) var publicResults: [SharedFolder] = []

    /// Whether a search is in flight, so the view can show a spinner in the results section.
    private(set) var isSearching = false

    /// The courses on offer for the create sheet's optional link.
    ///
    /// Empty is a complete state, not a failure: the app has no student-facing course list (see
    /// `FolderCourseProvider`), so a build with no source simply offers no link.
    private(set) var courseOptions: [FolderCourse] = []

    private(set) var isCreating = false

    private(set) var state: LoadState<[SharedFolder]> = .idle

    private let store: any FolderStore

    /// Where the linked-course options come from. Defaults to the provider that offers nothing.
    private let courseProvider: any FolderCourseProvider

    /// The signed-in student's ROLE, for the course-creation rule.
    ///
    /// Defaulted to `.student` — the role that may NOT create a course — so a screen that passes no role
    /// fails closed rather than granting a student a tutor's record. The rule itself is one function,
    /// `CourseCreationPolicy.canCreate(role:)`.
    private let role: AppRole

    /// The signed-in student, by display name. Renaming and deleting a folder resolve THIS member's
    /// role — see `canManage(_:)`.
    private let me: String

    /// The signed-in student's Firebase uid, when the app knows it.
    ///
    /// Optional on purpose: a preview, a test or a very old session may have no uid, and the
    /// uid-less path is the legacy name match rather than a made-up identifier. When it IS known,
    /// `role(for:)` matches on it and never on the name.
    private let meUid: String?

    init(
        store: any FolderStore,
        me: String,
        meUid: String? = nil,
        courses: any FolderCourseProvider = UnavailableFolderCourseProvider(),
        role: AppRole = .student
    ) {
        self.store = store
        self.me = me
        self.meUid = meUid
        self.courseProvider = courses
        self.role = role
    }

    // MARK: Derived

    var folders: [SharedFolder] { state.value ?? [] }
    var isEmpty: Bool { if case .empty = state { return true }; return false }

    /// Which kind the screen is showing: ordinary folders, or courses.
    ///
    /// Stored here rather than in the view, so the filter, the create sheet's wording and the "what may I
    /// create" answer all read ONE value and cannot drift apart.
    var kindFilter: FolderKind = .folder

    /// The records the filter shows — the folder list, narrowed to the chosen kind.
    ///
    /// A filter over what is already loaded, so switching sides costs no read and nothing about the
    /// existing folder path changes: with `.folder` selected, this is every folder on the device.
    var visibleFolders: [SharedFolder] { folders.filter { $0.kind == kindFilter } }

    /// Whether the screen draws its empty state: nothing is stored at all, or nothing of THIS kind is.
    ///
    /// The second case is why this exists rather than reusing `isEmpty`: a tutor with three folders and
    /// no courses must see the Courses empty state, not an empty list.
    var showsEmptyState: Bool { folders.isEmpty || visibleFolders.isEmpty }

    /// Whether this student may create the kind the filter is on: any folder, but a course only as a
    /// tutor or an admin.
    var canCreateForCurrentKind: Bool { kindFilter == .folder || canCreateCourse }

    /// The filter's own label — "Show", in front of the two sides.
    var kindFilterLabel: String { FolderCopy.kindFilterLabel }

    /// The filter's own words, and the create affordance's, resolved by kind.
    func kindFilterTitle(_ kind: FolderKind) -> String {
        kind == .course ? FolderCopy.kindCourse : FolderCopy.kindFolder
    }

    func newTitle(for kind: FolderKind) -> String {
        kind == .course ? FolderCopy.newCourseAction : newFolderTitle
    }

    func createActionTitle(for kind: FolderKind) -> String {
        kind == .course ? FolderCopy.createCourseAction : createTitle
    }

    func nameFieldLabel(for kind: FolderKind) -> String {
        kind == .course ? FolderCopy.courseNameLabel : nameLabel
    }

    func nameFieldPlaceholder(for kind: FolderKind) -> String {
        kind == .course ? FolderCopy.courseNamePlaceholder : namePlaceholder
    }

    /// The toolbar's create action, named for the side the student is on.
    var currentNewTitle: String { newTitle(for: kindFilter) }

    /// The empty state's words for the side the student is on.
    var emptyStateTitle: String {
        kindFilter == .course ? FolderCopy.coursesEmptyTitle : emptyTitle
    }

    /// The empty state's body. A course's sentence differs by role because the truth does: a tutor can
    /// make one, a student is waiting for theirs — and telling a student to create a course would be
    /// offering an action the model refuses.
    var emptyStateBody: String {
        guard kindFilter == .course else { return emptyBody }
        return canCreateCourse ? FolderCopy.coursesEmptyBodyTutor : FolderCopy.coursesEmptyBodyStudent
    }

    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    // MARK: Copy

    var title: String { L10n.folderTitle.string }
    var newFolderTitle: String { L10n.folderNewFolder.string }
    var emptyTitle: String { L10n.folderEmptyTitle.string }
    var emptyBody: String { L10n.folderEmptyBody.string }
    var nameLabel: String { L10n.folderNameLabel.string }
    var namePlaceholder: String { L10n.folderNamePlaceholder.string }
    var createTitle: String { L10n.folderCreate.string }
    var creatingTitle: String { L10n.folderCreating.string }
    /// The signed-in student's role in `folder`, resolved by uid where the app knows it.
    ///
    /// The single place this screen answers "what may I do here", so the badge, the swipe actions
    /// and the write gate can never disagree. See `SharedFolder.role(forMemberUid:name:)` for the
    /// resolution rule.
    func role(for folder: SharedFolder) -> FolderRole {
        folder.role(forMemberUid: meUid, name: me)
    }

    /// The signed-in student's role in `folder`, for the row's badge.
    ///
    /// Resolved from the student's OWN membership entry through `FolderRole` — never inferred from
    /// whether they can write, and never defaulted to Owner. A folder the student is not a member of
    /// has no role to show, so this returns `nil` and the badge is simply absent rather than wrong.
    func roleTitle(for folder: SharedFolder) -> String? {
        switch role(for: folder) {
        case .owner: L10n.folderRoleOwner.string
        case .editor: L10n.folderRoleEditor.string
        case .viewer: L10n.folderRoleViewer.string
        case .commenter: L10n.folderRoleCommenter.string
        case .none: nil
        }
    }

    /// The selection-mode toggle, the rename alert's title, and the confirm label.
    ///
    /// "Select"/"Done" reuse the F10 collection-list copy, and the rename action reuses the folder
    /// feature's own "Edit": there is no `folder.select` / `folder.rename` /
    /// `folder.deleteFolderTitle` key, and adding one is M1's lane (`Core/Localisation/`), so the
    /// actions borrow the closest existing strings rather than introduce off-catalogue copy. M1
    /// should add those keys and these should point at them.
    var selectTitle: String { L10n.bookmarkSelect.string }
    var doneTitle: String { L10n.commonDone.string }

    /// The rename action and its dialog title.
    ///
    /// The action reads "Rename", not "Edit". There is no `folder.rename` key in the shared
    /// catalogue (adding one is M1's lane, `Core/Localisation/`), so both reuse the nearest
    /// existing copy — `admin.taxonomy.rename` ("Rename") and `admin.taxonomy.renameTitle`
    /// ("Rename '%@'") — which say exactly what the action does. M1 should add `folder.rename`
    /// and `folder.renameTitle` and these should point at them.
    var renameTitle: String { L10n.adminTaxonomyRename.string }

    /// The rename dialog's title, naming the folder as the taxonomy rename does.
    func renameDialogTitle(for folder: SharedFolder) -> String {
        L10n.adminTaxonomyRenameTitle.string(folder.name)
    }

    /// The create sheet's colour and icon labels.
    ///
    /// "Colour" / "Icon" come from the feature-local `Folders.strings` table (see `FolderCopy`); M1
    /// should move them to the `folder.colorLabel` key / the `folder.iconLabel` key.
    var colourLabel: String { FolderCopy.colourLabel }
    var iconLabel: String { FolderCopy.iconLabel }

    /// The optional linked-course row: the label, and the "not linked" option's title.
    ///
    /// `profile.academic.courses` ("Enrolled courses") is the app's existing name for a student's
    /// course list, and `common.skip` ("Skip") is the nearest existing word for "leave it out".
    /// M1 should add `folder.courseLabel` / `folder.courseNone`.
    var courseLabel: String { L10n.profileAcademicCourses.string }
    var noCourseTitle: String { L10n.commonSkip.string }

    /// Shown where a linked course can no longer be resolved.
    ///
    /// `search.emptyTitle` ("Nothing found") is honest about a link the app cannot resolve, and says
    /// so instead of silently dropping the link. M1 should add `folder.courseUnavailable`.
    var courseUnavailableTitle: String { L10n.searchEmptyTitle.string }

    /// The visibility row and its two options.
    ///
    /// "Visibility" / "Private" / "Public" come from the feature-local `Folders.strings` table (see
    /// `FolderCopy`); M1 should move them to the `folder.visibility*` keys. Only the VISIBILITY words are
    /// changed here — the Members TAB and a member's ROLE still use the catalogue.
    var visibilityLabel: String { FolderCopy.visibilityLabel }

    func visibilityTitle(_ visibility: FolderVisibility) -> String {
        switch visibility {
        case .shared: FolderCopy.visibilityPublic
        case .privateToOwner: FolderCopy.visibilityPrivate
        }
    }

    /// The helper line for a visibility — Public explains discoverability, Private invisibility.
    func visibilityHelper(_ visibility: FolderVisibility) -> String {
        switch visibility {
        case .shared: FolderCopy.publicHelper
        case .privateToOwner: FolderCopy.privateHelper
        }
    }

    /// The folder-search field's placeholder, and the two list section headers.
    var searchPlaceholder: String { FolderCopy.searchPlaceholder }
    var noSearchResults: String { FolderCopy.noSearchResults }
    var myFoldersSection: String { FolderCopy.myFoldersSection }
    var publicFoldersSection: String { FolderCopy.publicFoldersSection }

    /// The label in front of a folder's most recent activity time.
    ///
    /// `admin.auditHeading` ("Recent changes") is the catalogue's own name for a list of recorded
    /// changes, which is exactly what the label describes. M1 should add `folder.lastActivity`.
    var lastActivityLabel: String { L10n.adminAuditHeading.string }

    func itemCount(_ folder: SharedFolder) -> String {
        L10n.folderItemCount.string(folder.items.count)
    }

    func memberCount(_ folder: SharedFolder) -> String {
        L10n.folderMemberCount.string(folder.members.count)
    }

    // MARK: Row extras — the avatar stack, the linked course and the last activity

    /// The members to draw in a row's avatar stack: the owner first, then everyone else, with
    /// duplicates removed.
    ///
    /// Deduplicated by UID when one is known and by name otherwise, so a folder that somehow lists
    /// the same person twice still draws one face — the requirement's "avoid duplicate avatars".
    /// Rendering is capped by the stack itself (`FolderAvatarStack`), not here, so the view decides
    /// how many fit.
    func avatarMembers(for folder: SharedFolder) -> [FolderMember] {
        var seen = Set<String>()
        var ordered: [FolderMember] = []

        // Owner first, then everyone else, by a key rather than a hand-written comparator so the
        // order is total and cannot depend on the sort algorithm's internals.
        let members = folder.members.sorted { lhs, rhs in
            (lhs.isOwner ? 0 : 1, lhs.name) < (rhs.isOwner ? 0 : 1, rhs.name)
        }

        for member in members {
            let key = member.uid ?? member.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard seen.insert(key).inserted else { continue }
            ordered.append(member)
        }

        return ordered
    }

    /// The linked course's title, or `nil` when the folder is not linked.
    ///
    /// A link whose course is no longer in the options is reported through
    /// `linkedCourseIsUnavailable(_:)` rather than by inventing a title for it.
    func linkedCourseTitle(for folder: SharedFolder) -> String? {
        guard let id = folder.linkedCourseId else { return nil }
        return courseOptions.first { $0.id == id }?.title
    }

    /// Whether the folder is linked to a course that can no longer be resolved.
    ///
    /// A deleted or unavailable course is a real state and must read as one: the row says the link
    /// is unavailable instead of silently dropping it (which would look like the folder had never
    /// been linked) or showing a stale title (which would look like it still resolved).
    func linkedCourseIsUnavailable(_ folder: SharedFolder) -> Bool {
        guard let id = folder.linkedCourseId else { return false }
        return !courseOptions.contains { $0.id == id }
    }

    /// When the folder was last touched, from its OWN activity log — or `nil` when nothing has
    /// been recorded.
    ///
    /// `nil` rather than `createdAt`: a log-less (legacy) folder has no activity to report, and
    /// showing its creation date as "last activity" would claim something the app never recorded.
    /// The row simply omits the label then.
    func lastActivity(for folder: SharedFolder) -> Date? {
        folder.activityNewestFirst.first?.timestamp
    }

    // MARK: Actions

    func load() async {
        state = .loading
        do {
            let folders = try await store.all()
            state = folders.isEmpty ? .empty : .loaded(folders)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Whether a search query is present, so the view can show the results section.
    var hasSearchQuery: Bool {
        !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Searches the DISCOVERABLE (Public) folders, excluding the student's own.
    ///
    /// LOCAL-ONLY. Folders live in a local store, so this can only see the folders on THIS device
    /// and will not find another student's Public folder until a Firestore-backed `FolderStore`
    /// exists — the limit `FolderDiscovery` documents. A failed search leaves the results empty
    /// rather than surfacing an error: to the student, "found nothing" and "could not look" are the
    /// same answer here, and a Public folder that cannot be reached is not a fault they can fix.
    func searchPublicFolders() async {
        guard hasSearchQuery else {
            publicResults = []
            return
        }
        isSearching = true
        defer { isSearching = false }
        publicResults = (try? await store.discoverableFolders(
            matching: searchQuery,
            excludingOwnerUid: meUid
        )) ?? []
    }

    /// Loads the optional linked-course options for the create sheet.
    ///
    /// Called when the sheet opens. A failure leaves `courseOptions` as it was, which for the
    /// default provider is empty — an unlinked folder is a complete state, so a failed course read
    /// must never block creating one.
    func loadCourseOptions() async {
        courseOptions = (try? await courseProvider.linkedCourseOptions()) ?? []
    }

    /// Creates a folder owned by `ownerName`. The owner is always an `edit` member, which is what
    /// makes the permission rows below them meaningful.
    ///
    /// The owner carries the signed-in uid when the app knows it, so the folder's owner is
    /// identifiable by identity and not only by the name typed beside it. Colour, icon, visibility
    /// and the optional linked course come from the sheet's controls, and the creation is the
    /// folder's FIRST activity entry — so a folder made from now on always has a log.
    ///
    /// A DUPLICATE NAME IS ALLOWED, deliberately. Nothing requires folder names to be unique:
    /// `backend/firestore.rules` has no uniqueness rule for `folders/{id}`, and a student may
    /// legitimately keep a "Databases" folder per term. The only validation is the one the store
    /// needs — a trimmed, non-empty name — and inventing a duplicate rule here would refuse
    /// something the server would happily accept.
    func create(ownerName: String) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isCreating else { return }

        // A COURSE is a tutor's (or an admin's) record, and this gate is the rule itself — the hidden
        // button is only the presentation of it. A caller that sets `newFolderKind = .course` on a
        // student role is refused here rather than trusted, exactly as `canManage(_:)` is re-checked by
        // every write a row offers.
        guard newFolderKind != .course || canCreateCourse else { return }

        isCreating = true
        defer { isCreating = false }

        var folder = SharedFolder(
            name: trimmed,
            members: [FolderMember(name: ownerName, permission: .edit, isOwner: true, uid: meUid)],
            color: newFolderColor,
            icon: newFolderIcon,
            linkedCourseId: newFolderCourseId,
            visibility: newFolderVisibility,
            kind: newFolderKind
        )
        folder.record(.created, actorName: ownerName, actorUid: meUid)

        do {
            try await store.add(folder)
            resetCreateForm()
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Returns the create sheet's controls to their defaults, so the next folder does not inherit
    /// the last one's colour, icon, visibility or course.
    private func resetCreateForm() {
        name = ""
        newFolderColor = .default
        newFolderIcon = .default
        newFolderVisibility = .privateToOwner
        newFolderCourseId = nil
        // Back to `.folder` as well: the kind is set by whichever control OPENED the sheet, so returning
        // it to the ordinary default here means a stale `.course` can never leak into the next sheet.
        newFolderKind = .folder
    }

    /// Whether the signed-in student may write to `folder` — rename or delete it.
    ///
    /// Owner and editor may; viewer, commenter and a non-member may not. That is the same predicate
    /// the backend rules call `canWrite`, so the row's actions and the rules agree. The actions are
    /// shown only when this is true, and each action re-checks it.
    ///
    /// The role is resolved by UID where the app knows the student's uid, so a folder with a member
    /// who merely shares their name cannot hand them an editor's rights — see
    /// `SharedFolder.role(forMemberUid:name:)`.
    func canManage(_ folder: SharedFolder) -> Bool {
        role(for: folder).canWrite
    }

    /// Renames a folder the signed-in student may write to.
    ///
    /// The name is trimmed and a blank one is refused rather than stored. A rename that would not
    /// change anything is also refused: it is not a change, it would put an entry in the activity
    /// log describing nothing, and it would move the folder to the top of a list ordered by
    /// `updatedAt` for no reason. A real rename is recorded as `renamed`.
    func rename(_ folder: SharedFolder, to newName: String) async {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canManage(folder), !trimmed.isEmpty, trimmed != folder.name else { return }

        var updated = folder
        updated.name = trimmed
        updated.updatedAt = .now
        updated.record(.renamed, actorName: me, actorUid: meUid, detail: trimmed)

        do {
            try await store.add(updated)
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Deletes one folder, gated on the write permission.
    func delete(_ folder: SharedFolder) async {
        await delete([folder])
    }

    /// Deletes several folders in one pass.
    ///
    /// Each folder is gated on the same write permission, and the existing `FolderStore.delete(id:)`
    /// does the work — the protocol is unchanged. A folder this member may not write is skipped
    /// rather than deleted, so a stray selection can never widen their access.
    func delete(_ folders: [SharedFolder]) async {
        let ids = folders.filter { canManage($0) }.map(\.id)
        guard !ids.isEmpty else { return }

        do {
            for id in ids {
                try await store.delete(id: id)
            }
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }
}