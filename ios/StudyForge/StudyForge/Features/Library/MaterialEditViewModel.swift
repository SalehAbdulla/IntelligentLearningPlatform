//
//  MaterialEditViewModel.swift
//  StudyForge
//
//  Editing a material's metadata — the title, the tags and the course it is filed under — without
//  touching the text the rest of the app reads.
//
//  WHY THE EXTRACTED TEXT IS NOT EDITABLE HERE
//  -------------------------------------------
//  `Material.text` is what summaries quote, what flashcards cite and what search matches. Rewriting
//  it would silently invalidate every AI artefact generated from it. The fields a student actually
//  wants to fix after an import — the name, the tags, the course — are the ones edited here.
//
//  WHY THE SAVE REUSES `MaterialStore.add`
//  ---------------------------------------
//  The store already replaces by id (the same call the delete and restore paths use), so an edit is
//  a read-modify-write of the whole record rather than a sixth store method. Keeping one write path
//  means the file store and the in-memory store cannot disagree about what an edit is.
//

import Foundation

@MainActor
@Observable
final class MaterialEditViewModel {

    /// The record being edited. Held so every field the student did not touch is written back
    /// unchanged — an edit must never drop `storagePath`, `pageCount` or `archivedAt`.
    let original: Material

    /// Bound fields.
    var title: String
    var tagsText: String
    var courseId: String

    /// Whether a save is in flight, so the button can block a second tap.
    private(set) var isSaving = false

    /// Why the last save failed, if it did.
    private(set) var error: AppError?

    private let store: any MaterialStore

    init(material: Material, store: any MaterialStore) {
        self.original = material
        self.store = store
        self.title = material.title
        self.tagsText = material.tags.joined(separator: ", ")
        self.courseId = material.courseId ?? ""
    }

    // MARK: Validation

    /// The trimmed title. Empty is refused: a material with no name is unfindable in the library.
    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// `nil` when the title is acceptable, otherwise the message the field shows.
    var titleError: String? {
        trimmedTitle.isEmpty ? L10n.materialEditTitleRequired.string : nil
    }

    /// The trimmed course id, or `nil` when the student cleared it (a loose material).
    var trimmedCourseId: String? {
        let value = courseId.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    /// Whether anything actually changed — Save stays disabled until this is true, the same rule
    /// B07's profile editor uses.
    var hasChanges: Bool {
        trimmedTitle != original.title
            || tags != original.tags
            || trimmedCourseId != original.courseId
    }

    var canSave: Bool { titleError == nil && hasChanges && !isSaving }

    /// The parsed tag list: comma-separated, trimmed, empty segments dropped, case-insensitive
    /// duplicates collapsed — the same rules the import screen applies, so re-saving a tag list
    /// never quietly changes it.
    var tags: [String] {
        var seen = Set<String>()
        return tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .filter { seen.insert($0.lowercased()).inserted }
    }

    // MARK: Save

    /// Writes the edited record. Returns the saved material so the caller can show it without a
    /// second store read.
    @discardableResult
    func save() async -> Material? {
        guard canSave else { return nil }
        isSaving = true
        error = nil
        defer { isSaving = false }

        var edited = original
        edited.title = trimmedTitle
        edited.tags = tags
        edited.courseId = trimmedCourseId

        do {
            try await store.add(edited)
            return edited
        } catch {
            self.error = AppError.from(error)
            return nil
        }
    }

    // MARK: Copy

    var sheetTitle: String { L10n.materialEditTitle.string }
    var titleLabel: String { L10n.materialEditTitleField.string }
    var titlePlaceholder: String { L10n.materialEditTitlePlaceholder.string }
    var tagsLabel: String { L10n.materialEditTags.string }
    var tagsHint: String { L10n.materialEditTagsHint.string }
    var courseLabel: String { L10n.materialEditCourse.string }
    var coursePlaceholder: String { L10n.materialEditCoursePlaceholder.string }
    var courseHint: String { L10n.materialEditCourseHint.string }
    var saveTitle: String { L10n.materialEditSave.string }
    var savingTitle: String { L10n.materialEditSaving.string }
    var cancelTitle: String { L10n.commonCancel.string }
}
