//
//  RecentlyDeletedViewModel.swift
//  StudyForge
//
//  F02-g — presentation logic for **Recently deleted**: the 14-day recycle bin for library materials.
//
//  WHY IT REUSES `MaterialTrash` FOR EVERY RULE
//  --------------------------------------------
//  "Is this expired", "how many days are left", "which ones are due to be purged" all live in the
//  pure type, so this screen and the library agree about them and a test can pin them at a fixed
//  `now` rather than on the day it runs.
//
//  WHY IT PURGES ON LOAD
//  ---------------------
//  Nothing runs in the background, so the moment the student opens Recently deleted (or the
//  library) is when the 14-day clock is checked: anything due is really deleted first, so what this
//  screen shows is only what is still restorable.
//

import Foundation

@MainActor
@Observable
final class RecentlyDeletedViewModel {

    /// The archived materials still restorable, newest-deleted first.
    private(set) var items: [Material] = []

    private(set) var error: AppError?

    /// The clock for "days left" — injected so a test can stand at a fixed moment.
    let now: () -> Date

    private let store: any MaterialStore
    private let covers: (any MaterialCoverStore)?

    init(
        store: any MaterialStore,
        covers: (any MaterialCoverStore)? = nil,
        now: @escaping () -> Date = { .now }
    ) {
        self.store = store
        self.covers = covers
        self.now = now
    }

    /// Covers already read, so a row does not re-hit the disk on every redraw (same rule as the
    /// library's `coversById`).
    private(set) var coversById: [String: Data] = [:]

    var isLoading: Bool { items.isEmpty && error == nil }

    /// The cover to draw for a material, or `nil` to fall back to its type icon.
    func cover(for material: Material) -> Data? {
        coversById[material.id]
    }

    // MARK: Copy

    var title: String { L10n.libraryTrashTitle.string }
    var emptyTitle: String { L10n.libraryTrashEmptyTitle.string }
    var emptyBody: String { L10n.libraryTrashEmptyBody.string }
    var restoreTitle: String { L10n.libraryTrashRestore.string }
    var deleteNowTitle: String { L10n.libraryTrashDeleteNow.string }
    var isEmpty: Bool { items.isEmpty }

    func deleteNowConfirmTitle(for material: Material) -> String {
        L10n.libraryTrashDeleteNowConfirmTitle.string(material.title)
    }

    func deleteNowConfirmMessage(for material: Material) -> String {
        L10n.libraryTrashDeleteNowConfirmMessage.string(material.title)
    }

    func deleteNowConfirmAction(for material: Material) -> String {
        L10n.libraryTrashDeleteNow.string
    }

    /// "1 day left" / "3 days left" — how long until it is really deleted.
    func daysLeftLabel(for material: Material) -> String {
        let days = MaterialTrash.daysLeft(for: material, now: now())
        if days == 1 { return L10n.libraryTrashDaysLeftOne.string }
        return L10n.libraryTrashDaysLeftOther.string(days)
    }

    // MARK: Actions

    /// Loads Recently deleted, first really deleting anything whose 14 days are up.
    func load() async {
        error = nil
        do {
            let all = try await store.all()
            for id in MaterialTrash.expiredIds(in: all, now: now()) {
                try? await store.delete(id: id)
                await covers?.deleteCover(id: id)
            }
            let fresh = try await store.all()
            items = MaterialTrash.archived(fresh)
            await loadCovers(for: items)
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Reads every cover in one pass, after the list is in hand — the library's own rule.
    private func loadCovers(for materials: [Material]) async {
        guard let covers else { return }
        var found: [String: Data] = [:]
        for material in materials {
            if let data = await covers.cover(id: material.id) {
                found[material.id] = data
            }
        }
        coversById = found
    }

    /// Brings a deleted material back to the library.
    func restore(_ material: Material) async {
        do {
            var live = material
            live.archivedAt = nil
            try await store.add(live)
            await load()
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Really deletes one now, skipping the rest of the 14 days.
    func deleteNow(_ material: Material) async {
        do {
            try await store.delete(id: material.id)
            await covers?.deleteCover(id: material.id)
            await load()
        } catch {
            self.error = AppError.from(error)
        }
    }
}