import Foundation
import Testing
@testable import StudyForge

@Suite("Summary folder selection (F03 · frame 40)")
@MainActor
struct SummaryFolderSelectionTests {

    private let recentOwned = SharedFolder(
        name: "CS201 · Data Structures",
        members: [FolderMember(name: "Mohammed", permission: .edit, isOwner: true)],
        items: [
            FolderItem(kind: .material, referenceId: "m-1", title: "Lecture 4"),
            FolderItem(kind: .material, referenceId: "m-2", title: "Lecture 5"),
        ],
        updatedAt: Date(timeIntervalSince1970: 3_000)
    )

    private let olderShared = SharedFolder(
        name: "Study group, Trees",
        members: [
            FolderMember(name: "Sara", permission: .edit, isOwner: true),
            FolderMember(name: "Mohammed", permission: .edit),
            FolderMember(name: "Ali", permission: .view),
        ],
        updatedAt: Date(timeIntervalSince1970: 2_000)
    )

    private let viewOnly = SharedFolder(
        name: "Tutor handouts",
        members: [
            FolderMember(name: "Dr Ali", permission: .edit, isOwner: true),
            FolderMember(name: "Mohammed", permission: .view),
        ],
        updatedAt: Date(timeIntervalSince1970: 4_000)
    )

    private func model(_ store: InMemoryFolderStore) -> SummaryFolderPickerViewModel {
        SummaryFolderPickerViewModel(
            summaryID: "summary-1",
            summaryTitle: "Trees: Summary",
            store: store,
            userName: "Mohammed"
        )
    }

    @Test("Loading preselects the most recent folder the student can add to")
    func loadPreselectsTheFirstUsableFolder() async {
        let viewModel = model(InMemoryFolderStore(seededWith: [olderShared, viewOnly, recentOwned]))

        await viewModel.load()

        #expect(viewModel.selectedFolderID == recentOwned.id)
        #expect(viewModel.canSaveHere)
    }

    @Test("A view-only folder cannot be selected")
    func viewOnlyFolderIsNotSelectable() async throws {
        let viewModel = model(InMemoryFolderStore(seededWith: [viewOnly, recentOwned]))
        await viewModel.load()
        let locked = try #require(viewModel.rows.first { $0.id == viewOnly.id })

        viewModel.select(locked)

        #expect(locked.isSelectable == false)
        #expect(viewModel.selectedFolderID == recentOwned.id)
    }

    @Test("Saving here files the summary in the selected folder only")
    func saveHereFilesTheSummary() async throws {
        let store = InMemoryFolderStore(seededWith: [recentOwned, olderShared])
        let viewModel = model(store)
        await viewModel.load()
        let shared = try #require(viewModel.rows.first { $0.id == olderShared.id })
        viewModel.select(shared)

        let saved = await viewModel.saveToSelected()

        #expect(saved)
        #expect(viewModel.addedFolderName == olderShared.name)
        let target = try #require(try await store.folder(id: olderShared.id))
        let untouched = try #require(try await store.folder(id: recentOwned.id))
        #expect(target.contains(referenceId: "summary-1", kind: .summary))
        #expect(untouched.contains(referenceId: "summary-1", kind: .summary) == false)
        #expect(viewModel.canSaveHere == false)
    }

    @Test("Rows report how many items a folder holds and who can see a shared one")
    func rowsCarryCounts() async throws {
        let viewModel = model(InMemoryFolderStore(seededWith: [recentOwned, olderShared]))
        await viewModel.load()

        let owned = try #require(viewModel.rows.first { $0.id == recentOwned.id })
        let shared = try #require(viewModel.rows.first { $0.id == olderShared.id })

        #expect(owned.itemCount == 2)
        #expect(owned.isShared == false)
        #expect(shared.isShared)
        #expect(shared.memberCount == 3)
    }

    @Test("A folder created inline becomes the selection")
    func createdFolderIsSelected() async throws {
        let store = InMemoryFolderStore(seededWith: [recentOwned])
        let viewModel = model(store)
        await viewModel.load()
        viewModel.newFolderName = "Exam revision"

        await viewModel.createAndAdd()

        let created = try #require(try await store.all().first { $0.name == "Exam revision" })
        #expect(viewModel.selectedFolderID == created.id)
        #expect(created.contains(referenceId: "summary-1", kind: .summary))
    }

    @Test("With nothing the student can add to, Save here stays off")
    func nothingSelectableMeansNoSave() async {
        let viewModel = model(InMemoryFolderStore(seededWith: [viewOnly]))

        await viewModel.load()

        #expect(viewModel.selectedFolderID == nil)
        #expect(viewModel.canSaveHere == false)
        #expect(await viewModel.saveToSelected() == false)
    }
}
