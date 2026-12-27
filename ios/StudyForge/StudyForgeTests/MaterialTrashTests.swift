//
//  MaterialTrashTests.swift
//  StudyForgeTests
//
//  F02-g — Recently deleted: deleting a material keeps it for 14 days, where it can be restored,
//  and it is really deleted only after that. The library hides archived items; the trash screen
//  lists them with days left, restores, or deletes now.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Recently deleted — 14-day recycle bin (F02-g)")
@MainActor
struct MaterialTrashTests {

    private func material(_ id: String, title: String = "Doc", archivedAt: Date? = nil) -> Material {
        Material(id: id, title: title, source: .pdf, text: "text", archivedAt: archivedAt)
    }

    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: Pure rules

    @Test("Retention is 14 days; expiry is archivedAt + 14d")
    func retentionAndExpiry() {
        #expect(MaterialTrash.retentionDays == 14)
        let archived = now
        #expect(MaterialTrash.expiry(for: archived) == Calendar.current.date(byAdding: .day, value: 14, to: archived))
    }

    @Test("Live vs archived split, archived newest-deleted first")
    func splitAndOrder() {
        let live = material("a")
        let older = material("b", archivedAt: now.addingTimeInterval(-86_400 * 5))
        let newer = material("c", archivedAt: now.addingTimeInterval(-86_400))
        let all = [live, older, newer]
        #expect(MaterialTrash.live(all).map(\.id) == ["a"])
        #expect(MaterialTrash.archived(all).map(\.id) == ["c", "b"])
    }

    @Test("An archived material is expired only once its 14 days are up")
    func expiryBoundary() {
        let justDeleted = material("x", archivedAt: now)
        let thirteenDays = material("y", archivedAt: now.addingTimeInterval(-86_400 * 13))
        let fourteenDays = material("z", archivedAt: now.addingTimeInterval(-86_400 * 14))
        #expect(!MaterialTrash.isExpired(justDeleted, now: now))
        #expect(!MaterialTrash.isExpired(thirteenDays, now: now))
        #expect(MaterialTrash.isExpired(fourteenDays, now: now))
        #expect(MaterialTrash.expiredIds(in: [justDeleted, thirteenDays, fourteenDays], now: now) == ["z"])
        #expect(MaterialTrash.expiredIds(in: [material("live")], now: now).isEmpty)
    }

    @Test("Days left rounds up, so 12 hours left reads 1 day, not 0")
    func daysLeft() {
        let twelveHoursLeft = material("a", archivedAt: now.addingTimeInterval(-86_400 * 14 + 43_200))
        #expect(MaterialTrash.daysLeft(for: twelveHoursLeft, now: now) == 1)
        let twoDays = material("b", archivedAt: now.addingTimeInterval(-86_400 * 12))
        #expect(MaterialTrash.daysLeft(for: twoDays, now: now) == 2)
        let expired = material("c", archivedAt: now.addingTimeInterval(-86_400 * 15))
        #expect(MaterialTrash.daysLeft(for: expired, now: now) == 0)
        #expect(MaterialTrash.daysLeft(for: material("live"), now: now) == 0)
    }

    // MARK: Delete = archive; library hides it

    @Test("Delete archives the material: it leaves the library and shows in Recently deleted")
    func deleteArchivesAndLeavesLibrary() async {
        let store = InMemoryMaterialStore(seededWith: [material("a", title: "A"), material("b", title: "B")])
        let vm = MaterialLibraryViewModel(store: store)
        await vm.load()
        #expect(vm.visibleMaterials.map(\.id).sorted() == ["a", "b"])
        #expect(vm.archivedCount == 0)

        let target = vm.visibleMaterials.first { $0.id == "a" }!
        await vm.delete(target, now: now)

        #expect(vm.visibleMaterials.map(\.id) == ["b"])
        #expect(vm.archivedCount == 1)
        #expect(vm.archivedMaterials.first?.archivedAt == now)
        // Still stored (not hard-deleted yet).
        let stored = (try? await store.all()) ?? []
        #expect(stored.count == 2)
    }

    @Test("Restore brings the material back to the library")
    func restore() async {
        let store = InMemoryMaterialStore(seededWith: [material("a", archivedAt: now)])
        let vm = MaterialLibraryViewModel(store: store)
        await vm.load()
        #expect(vm.visibleMaterials.isEmpty)
        #expect(vm.archivedCount == 1)

        await vm.restore(vm.archivedMaterials[0])
        #expect(vm.archivedCount == 0)
        #expect(vm.visibleMaterials.map(\.id) == ["a"])
        #expect(vm.visibleMaterials.first?.archivedAt == nil)
    }

    @Test("An archived material past 14 days is purged on the next load")
    func purgesExpiredOnLoad() async {
        let expired = material("old", archivedAt: now.addingTimeInterval(-86_400 * 15))
        let fresh = material("new", archivedAt: now.addingTimeInterval(-86_400 * 2))
        let live = material("live")
        let store = InMemoryMaterialStore(seededWith: [expired, fresh, live])
        let vm = RecentlyDeletedViewModel(store: store, now: { self.now })
        await vm.load()

        #expect(vm.items.map(\.id) == ["new"])
        let stored = (try? await store.all()) ?? []
        #expect(stored.map(\.id).sorted() == ["live", "new"])
    }

    @Test("Delete now really deletes an archived material")
    func deleteNow() async {
        let store = InMemoryMaterialStore(seededWith: [material("a", archivedAt: now)])
        let vm = RecentlyDeletedViewModel(store: store, now: { self.now })
        await vm.load()
        await vm.deleteNow(vm.items[0])
        #expect(vm.items.isEmpty)
        let stored = (try? await store.all()) ?? []
        #expect(stored.isEmpty)
    }

    @Test("Trash copy: the delete confirmation says 14 days and restore; days-left label")
    func copy() async {
        let store = InMemoryMaterialStore(seededWith: [material("a", title: "Notes", archivedAt: now.addingTimeInterval(-86_400 * 12))])
        let vm = RecentlyDeletedViewModel(store: store, now: { self.now })
        await vm.load()
        #expect(vm.daysLeftLabel(for: vm.items[0]) == L10n.libraryTrashDaysLeftOther.string(2))

        let lib = MaterialLibraryViewModel(store: InMemoryMaterialStore(seededWith: [material("b", title: "Notes")]))
        #expect(lib.deleteConfirmMessage(for: material("b", title: "Notes")).contains("14 days"))
    }

    // MARK: Restore against the on-device (JSON) store

    @Test("Restore on the on-device store really clears archivedAt, so it returns to the library")
    func restoreClearsArchivedAtOnDisk() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("studyforge-trash-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        // One shelf, one store — the same arrangement the app has.
        let store = FileMaterialStore(directory: directory, ownerId: { "student" })

        // Delete through the library's own path (archive), the way the row menu does.
        let library = MaterialLibraryViewModel(store: store)
        let original = Material(id: "m1", title: "Lecture 4", source: .pdf, text: "body")
        try await store.add(original)
        await library.load()
        await library.delete(library.visibleMaterials[0], now: now)

        #expect(library.archivedCount == 1)
        #expect(library.visibleMaterials.isEmpty)

        // A *fresh* store over the same directory proves the stamp was persisted, not just cached.
        let reopened = FileMaterialStore(directory: directory, ownerId: { "student" })
        let trash = RecentlyDeletedViewModel(store: reopened, now: { self.now })
        await trash.load()
        #expect(trash.items.map(\.id) == ["m1"])

        await trash.restore(trash.items[0])
        #expect(trash.items.isEmpty)

        // Restored means: back in the library on the next read, with no recycled stamp left behind.
        let afterRestore = FileMaterialStore(directory: directory, ownerId: { "student" })
        let stored = try await afterRestore.all()
        #expect(stored.map(\.id) == ["m1"])
        #expect(stored.first?.archivedAt == nil)
        #expect(MaterialTrash.live(stored).map(\.id) == ["m1"])
    }
}