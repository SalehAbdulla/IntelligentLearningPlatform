//
//  FolderCopy.swift
//  StudyForge
//
//  F08 — the folder screens' visibility and appearance copy, held in a FEATURE-LOCAL table
//  (`Folders.strings`) rather than the shared `L10n` catalogue.
//
//  TEMPORARY, AND DELIBERATELY SO
//  ------------------------------
//  The words "Private", "Public", "Visibility", "Edit appearance", "Colour" and "Icon" do not exist
//  in the shared catalogue, and `L10n.swift` / `Localizable.strings` are M1's files. This mirrors
//  `Features/Summaries/SummaryCopy.swift`, which is the precedent in this repo for a feature-local
//  table resolved the same way `L10n` resolves its own.
//
//  NOTHING HERE IS HARD-CODED: the strings live in `Features/Folders/en.lproj/Folders.strings`, and
//  this enum is the one typed accessor in front of them, so no screen holds a bare key or a literal.
//
//  M1 SHOULD MIGRATE THESE to `L10n` + `Localizable.strings` as
//  `folder.visibilityPrivate` / `folder.visibilityPublic` / `folder.visibilityLabel` /
//  `folder.visibilityPublicHelper` / `folder.visibilityPrivateHelper` / `folder.editAppearance` /
//  `folder.colorLabel` / `folder.iconLabel` / `folder.searchPlaceholder` / `folder.searchEmpty` /
//  `folder.sectionMine` / `folder.sectionPublic` / `folder.readOnly`, and this file should then be
//  deleted and the call sites pointed at `L10n`.
//

import Foundation

/// The folder screens' feature-local copy, resolved from the `Folders` table in the main bundle.
///
/// Mirrors `SummaryCopy`: a `text(_:)` resolver plus one typed accessor per key, so a screen names a
/// member rather than passing a raw key around.
enum FolderCopy {

    /// Resolves a key from the feature-local `Folders` table in the main bundle.
    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Folders")
    }

    /// The owner-only visibility, shown as an option on the visibility picker and in the header line.
    static var visibilityPrivate: String { text("folder.visibility.private") }

    /// The shared visibility, shown as an option on the visibility picker and in the header line.
    static var visibilityPublic: String { text("folder.visibility.public") }

    /// The visibility picker's label — "Visibility", not a "Permission".
    static var visibilityLabel: String { text("folder.visibility.label") }

    /// The edit-appearance entry point and its sheet title.
    static var editAppearance: String { text("folder.editAppearance") }

    /// The colour row's label, shared by the create sheet and the edit-appearance sheet.
    static var colourLabel: String { text("folder.colourLabel") }

    /// The icon row's label, shared by the create sheet and the edit-appearance sheet.
    static var iconLabel: String { text("folder.iconLabel") }

    /// The helper line shown UNDER the visibility picker, for the option currently selected.
    ///
    /// Public explains what discoverability actually means; Private explains that it is invisible.
    /// Both name the owner rule ("only you can add or remove members") once, so a student does not
    /// have to infer who manages a folder's people from the visibility alone.
    static var publicHelper: String { text("folder.visibility.publicHelper") }
    static var privateHelper: String { text("folder.visibility.privateHelper") }

    /// The folder-search field's placeholder — search reaches PUBLIC folders only.
    static var searchPlaceholder: String { text("folder.search.placeholder") }

    /// Shown when a search matches no public folder (as opposed to "no folders at all").
    static var noSearchResults: String { text("folder.search.empty") }

    /// The list's two section headers: the student's own folders, then the public results.
    static var myFoldersSection: String { text("folder.section.mine") }
    static var publicFoldersSection: String { text("folder.section.public") }

    /// The chip a NON-member sees on a Public folder they opened from search — read-only.
    static var readOnly: String { text("folder.readOnly") }

    /// A folder item's kind, for the muted line under an item's title on the Items tab.
    ///
    /// `FolderItemKind` lives in `Core/` and is copy-free, so the mapping from its cases to words
    /// lives here with the rest of the feature's wording.
    static func itemKindTitle(_ kind: FolderItemKind) -> String {
        switch kind {
        case .material: text("folder.kind.material")
        case .deck:     text("folder.kind.deck")
        case .summary:  text("folder.kind.summary")
        case .quiz:     text("folder.kind.quiz")
        }
    }

    /// The empty list's primary action.
    static var createFolderAction: String { text("folder.empty.createAction") }

    // MARK: Courses (a folder with `kind == .course`)

    /// The `Folders | Courses` filter: its label, and the two side names.
    static var kindFilterLabel: String { text("folder.kindFilter.label") }
    static var kindFolder: String { text("folder.kindFilter.folder") }
    static var kindCourse: String { text("folder.kindFilter.course") }

    /// The action that opens the create sheet on the Courses side, and the sheet's own primary button.
    static var newCourseAction: String { text("folder.course.new") }
    static var createCourseAction: String { text("folder.course.create") }

    /// The create sheet's field, for a course.
    static var courseNameLabel: String { text("folder.course.nameLabel") }
    static var courseNamePlaceholder: String { text("folder.course.namePlaceholder") }

    /// The Courses empty state. Two bodies, because the honest sentence differs: a tutor can create one,
    /// a student is waiting for theirs.
    static var coursesEmptyTitle: String { text("folder.course.emptyTitle") }
    static var coursesEmptyBodyTutor: String { text("folder.course.emptyBodyTutor") }
    static var coursesEmptyBodyStudent: String { text("folder.course.emptyBodyStudent") }

    /// The course's study-group action, and the three sentences that can follow it.
    static var courseGroupAction: String { text("folder.course.group.action") }

    /// What to say about a group-creation outcome.
    ///
    /// The mapping from the collaborator's result to words lives here with the rest of the feature's
    /// wording, so `CourseGroupCreator` stays a pure rule and no screen holds a bare key.
    static func courseGroupMessage(for outcome: CourseGroupOutcome) -> String {
        switch outcome {
        case .created: text("folder.course.group.created")
        case .alreadyOwns: text("folder.course.group.exists")
        // Not a course, not the owner, or the store failed: three causes, one honest sentence — the
        // student can act on none of them differently, and a screen that guessed which one it was would
        // be inventing a reason.
        case .notACourse, .notTheOwner, .failed: text("folder.course.group.failed")
        }
    }

    /// The Items tab's empty-state help line.
    static var itemsEmptyHelp: String { text("folder.items.emptyHelp") }
}
