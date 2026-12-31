//
//  FolderStoreTests.swift
//  StudyForgeTests
//
//  Tests for the shared-folder models and their store.
//

import Foundation
import Testing
@testable import StudyForge

// MARK: - Model

@Suite("Shared folder model")
struct SharedFolderModelTests {

    private func folder() -> SharedFolder {
        SharedFolder(
            id: "f1",
            name: "Database revision",
            members: [FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)],
            items: [FolderItem(kind: .material, referenceId: "m1", title: "Lecture 4")]
        )
    }

    @Test("A folder round-trips through JSON without losing members or items")
    func codableRoundTrip() throws {
        let original = folder()
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SharedFolder.self, from: data)

        #expect(decoded == original)
        #expect(decoded.owner?.name == "Sara Ali")
        #expect(decoded.items.first?.kind == .material)
    }

    @Test("Only edit may add items")
    func permissionCapabilities() {
        #expect(FolderPermission.edit.canAddItems)
        #expect(FolderPermission.comment.canAddItems == false)
        #expect(FolderPermission.view.canAddItems == false)
    }

    @Test("A folder knows what it already contains")
    func duplicateDetection() {
        let folder = folder()
        #expect(folder.contains(referenceId: "m1", kind: .material))
        #expect(folder.contains(referenceId: "m1", kind: .deck) == false)
        #expect(folder.contains(memberNamed: "sara ali"), "matching ignores case")
        #expect(folder.contains(memberNamed: "Omar") == false)
    }
}

// MARK: - Store

@Suite("Shared folder store")
struct FolderStoreTests {

    private func folder(id: String, updatedAt: Date) -> SharedFolder {
        SharedFolder(id: id, name: "Folder", createdAt: .now, updatedAt: updatedAt)
    }

    @Test("The in-memory store returns folders most recently updated first")
    func inMemoryOrdersNewestFirst() async throws {
        let store = InMemoryFolderStore(seededWith: [
            folder(id: "old", updatedAt: .now.addingTimeInterval(-3600)),
            folder(id: "new", updatedAt: .now),
        ])
        #expect(try await store.all().map(\.id) == ["new", "old"])
    }

    @Test("The in-memory store adds, looks up and deletes")
    func inMemoryCRUD() async throws {
        let store = InMemoryFolderStore()
        let record = folder(id: "f1", updatedAt: .now)

        try await store.add(record)
        #expect(try await store.folder(id: "f1") == record)

        try await store.delete(id: "f1")
        #expect(try await store.folder(id: "f1") == nil)
    }

    @Test("The in-memory store surfaces a forced failure")
    func inMemoryFailureIsReported() async {
        let store = InMemoryFolderStore()
        await store.forceFailure(.storageFailed)
        await #expect(throws: FolderError.self) {
            try await store.all()
        }
    }

    @Test("The file store persists folders across instances")
    func fileStorePersists() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("folder-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        try await FileFolderStore(directory: directory).add(folder(id: "f1", updatedAt: .now))
        #expect(try await FileFolderStore(directory: directory).folder(id: "f1")?.id == "f1")
    }

    @Test("Folder store failures map to the app's single user-facing error")
    func errorMapsToAppError() {
        #expect(FolderError.storageFailed.asAppError == AppError.server(reference: "folder-store-failed"))
    }

    // MARK: Discovery — the public-folder search

    private func owned(_ uid: String, named name: String) -> FolderMember {
        FolderMember(name: name, permission: .edit, isOwner: true, uid: uid)
    }

    @Test("A Public folder is discoverable; a Private one never is")
    func discoveryRespectsVisibility() async throws {
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(id: "pub", name: "Databases",
                         members: [owned("uid_sara", named: "Sara")], visibility: .shared),
            SharedFolder(id: "priv", name: "Databases secret",
                         members: [owned("uid_sara", named: "Sara")], visibility: .privateToOwner),
        ])

        let found = try await store.discoverableFolders(matching: "databases", excludingOwnerUid: "uid_me")
        #expect(found.map(\.id) == ["pub"], "the Private folder is not discoverable")
    }

    @Test("Discovery matches case-insensitively and excludes the caller's own folders")
    func discoveryExcludesMineAndIgnoresCase() async throws {
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(id: "mine", name: "Databases",
                         members: [owned("uid_me", named: "Me")], visibility: .shared),
            SharedFolder(id: "theirs", name: "DATABASES revision",
                         members: [owned("uid_sara", named: "Sara")], visibility: .shared),
        ])

        let found = try await store.discoverableFolders(matching: "databases", excludingOwnerUid: "uid_me")
        #expect(found.map(\.id) == ["theirs"], "my own Public folder is not a result")
    }

    @Test("An empty query finds nothing — search is deliberate")
    func discoveryEmptyQueryIsEmpty() async throws {
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(id: "pub", name: "Databases",
                         members: [owned("uid_sara", named: "Sara")], visibility: .shared),
        ])
        #expect(try await store.discoverableFolders(matching: "   ", excludingOwnerUid: "uid_me").isEmpty)
    }

    @Test("A nil caller uid excludes nobody, so every Public match is returned")
    func discoveryNilOwnerIncludesAll() async throws {
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(id: "pub", name: "Databases",
                         members: [owned("uid_sara", named: "Sara")], visibility: .shared),
        ])
        #expect(
            try await store.discoverableFolders(matching: "databases", excludingOwnerUid: nil).map(\.id) == ["pub"]
        )
    }

    @Test("The file store answers the same discovery query as the in-memory one")
    func discoveryWorksOnFileStore() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("folder-discovery-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = FileFolderStore(directory: directory)
        try await store.add(SharedFolder(id: "pub", name: "Databases",
                                         members: [owned("uid_sara", named: "Sara")], visibility: .shared))

        let found = try await store.discoverableFolders(matching: "database", excludingOwnerUid: "uid_me")
        #expect(found.map(\.id) == ["pub"])
    }

// MARK: - Appearance, visibility and the added fields

@Suite("Shared folder appearance (F08)")
struct FolderAppearanceTests {

    @Test("Every colour is a distinct case, and the palette is the app's eight")
    func coloursAreDistinct() {
        #expect(FolderColor.allCases.count == 8)
        #expect(Set(FolderColor.allCases.map(\.rawValue)).count == 8)
        #expect(FolderColor.default == .blue)
    }

    @Test("Every icon names a non-empty SF Symbol, with a plain default")
    func iconsAreSymbols() {
        #expect(FolderIcon.allCases.count == 8)
        #expect(FolderIcon.allCases.allSatisfy { !$0.symbolName.isEmpty })
        #expect(FolderIcon.default == .folder)
        #expect(FolderIcon.default.symbolName == "folder")
    }

    @Test("A new folder gets the defaults, so an unspecified appearance is a deliberate one")
    func defaultsAreSafe() {
        let folder = SharedFolder(name: "Databases")
        #expect(folder.color == .default)
        #expect(folder.icon == .default)
        #expect(folder.linkedCourseId == nil)
        #expect(folder.visibility == .default)
        #expect(folder.activity.isEmpty)
    }

    @Test("Appearance, the course link and the visibility round-trip through JSON")
    func addedFieldsRoundTrip() throws {
        let folder = SharedFolder(
            id: "f1",
            name: "Databases",
            color: .rose,
            icon: .brain,
            linkedCourseId: "cs201",
            visibility: .privateToOwner
        )

        let data = try JSONEncoder().encode(folder)
        let decoded = try JSONDecoder().decode(SharedFolder.self, from: data)

        #expect(decoded == folder)
        #expect(decoded.color == .rose)
        #expect(decoded.icon == .brain)
        #expect(decoded.linkedCourseId == "cs201")
        #expect(decoded.visibility == .privateToOwner)
    }

    @Test("Only Public is discoverable, and the stored words are unchanged")
    func visibilityRules() {
        #expect(FolderVisibility.default == .shared)
        #expect(FolderVisibility.shared.isDiscoverable, "Public is findable in search")
        #expect(FolderVisibility.privateToOwner.isDiscoverable == false, "Private never appears in search")
        #expect(FolderVisibility.privateToOwner.rawValue == "private", "the stored word is 'private'")
        #expect(FolderVisibility.shared.rawValue == "shared", "and 'shared' means Public")
    }
}

// MARK: - Backward compatibility

@Suite("Shared folder backward compatibility (F08)")
struct FolderBackwardCompatibilityTests {

    /// A folder exactly as an earlier build wrote it: no colour, icon, course, visibility or
    /// activity, and a member with no uid.
    private let legacyJSON = """
    {
      "id": "f1",
      "name": "Database revision",
      "members": [
        { "id": "m1", "name": "Sara Ali", "permission": "edit", "isOwner": true }
      ],
      "items": [
        { "id": "i1", "kind": "material", "referenceId": "ref-1", "title": "Lecture 4", "addedAt": 0 }
      ],
      "createdAt": 0,
      "updatedAt": 1
    }
    """

    @Test("A folder stored before the added fields existed still loads, with safe defaults")
    func legacyFolderDecodes() throws {
        let folder = try JSONDecoder().decode(SharedFolder.self, from: Data(legacyJSON.utf8))

        #expect(folder.name == "Database revision")
        #expect(folder.members.count == 1)
        #expect(folder.items.count == 1)
        #expect(folder.color == .default)
        #expect(folder.icon == .default)
        #expect(folder.linkedCourseId == nil)
        #expect(folder.visibility == .default, "a legacy folder keeps the access it already had")
        #expect(folder.activity.isEmpty, "no history is invented for it")
    }

    @Test("A legacy member keeps no uid, and is not given one")
    func legacyMemberHasNoUid() throws {
        let folder = try JSONDecoder().decode(SharedFolder.self, from: Data(legacyJSON.utf8))
        #expect(folder.members.first?.uid == nil)
        #expect(folder.members.first?.isOwner == true, "the owner flag survives")
        #expect(folder.owner?.name == "Sara Ali")
    }

    @Test("A folder with an unknown added value keeps its defaults rather than failing the file")
    func unknownAddedValuesDegradeToDefaults() throws {
        let data = Data("""
        {
          "id": "f1",
          "name": "x",
          "color": "chartreuse",
          "icon": "not.a.symbol",
          "visibility": "public",
          "createdAt": 0,
          "updatedAt": 0
        }
        """.utf8)

        // A value from a vocabulary this build does not know is not a reason to lose the folder — a
        // whole file of folders has to keep loading — so each added field falls back to its default.
        let folder = try JSONDecoder().decode(SharedFolder.self, from: data)
        #expect(folder.name == "x")
        #expect(folder.color == .default)
        #expect(folder.icon == .default)
        #expect(folder.visibility == .default)
    }

    @Test("A folder stored as 'shared' or 'private' decodes to the same two cases")
    func storedVisibilityDecodesToTheSameCases() throws {
        let shared = Data("""
        { "id": "f1", "name": "x", "visibility": "shared", "createdAt": 0, "updatedAt": 0 }
        """.utf8)
        let privateToOwner = Data("""
        { "id": "f1", "name": "x", "visibility": "private", "createdAt": 0, "updatedAt": 0 }
        """.utf8)

        #expect(try JSONDecoder().decode(SharedFolder.self, from: shared).visibility == .shared)
        #expect(
            try JSONDecoder().decode(SharedFolder.self, from: privateToOwner).visibility == .privateToOwner,
            "the stored word 'private' still means the owner-only case"
        )
    }
}

// MARK: - Member identity (uid)

@Suite("Folder member identity (F08)")
struct FolderMemberIdentityTests {

    @Test("A member is matched by uid, and a namesake with a different uid inherits nothing")
    func uidBeatsName() {
        let folder = SharedFolder(id: "f1", name: "Databases", members: [
            FolderMember(id: "m1", name: "Omar", permission: .edit, uid: "uid_omar"),
            FolderMember(id: "m2", name: "Layla", permission: .view, uid: "uid_layla"),
        ])

        #expect(folder.role(forMemberUid: "uid_omar", name: "Somebody Else") == .editor,
                "the uid decides, not the name beside it")
        #expect(folder.role(forMemberUid: "uid_stranger", name: "Omar") == .none,
                "a namesake with a DIFFERENT uid is not Omar")
        #expect(folder.role(forMemberUid: nil, name: "Omar") == .editor,
                "a session with no uid of its own falls back to the name")
    }

    @Test("A legacy member with no uid is still matched by name")
    func legacyNameFallback() {
        let folder = SharedFolder(id: "f1", name: "Databases", members: [
            FolderMember(name: "Omar", permission: .edit),
        ])

        #expect(folder.role(forMemberUid: "uid_anyone", name: "Omar") == .editor)
        #expect(folder.role(forMemberUid: "uid_anyone", name: "Layla") == .none)
        #expect(folder.role(forMemberUid: nil, name: "Omar") == .editor)
    }

    @Test("The owner is resolved by uid, falling back to the owner flag")
    func ownerByUid() {
        let withUids = SharedFolder(id: "f1", name: "x", members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
            FolderMember(name: "Omar", permission: .edit, uid: "uid_omar"),
        ])
        #expect(withUids.owner(uid: "uid_omar")?.name == "Omar")
        #expect(withUids.owner(uid: "uid_nobody")?.name == "Sara Ali", "the flag is the fallback")

        let legacy = SharedFolder(id: "f2", name: "y", members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true),
        ])
        #expect(legacy.owner(uid: "uid_unknown")?.name == "Sara Ali")
    }

    @Test("Duplicate detection uses the uid, so two classmates who share a name are two members")
    func duplicateDetectionUsesUid() {
        let folder = SharedFolder(id: "f1", name: "x", members: [
            FolderMember(name: "Omar", permission: .view, uid: "uid_a"),
            FolderMember(name: "Omar", permission: .view, uid: "uid_b"),
        ])

        #expect(folder.contains(memberWithUid: "uid_a"))
        #expect(folder.contains(memberWithUid: "uid_b"))
        #expect(folder.contains(memberWithUid: "uid_c") == false)
        #expect(folder.contains(memberNamed: "Omar"), "the name path still matches, for legacy members")
    }

    @Test("A member with no uid never matches a uid, so it cannot stand in for the signed-in user")
    func uidlessMemberNeverMatches() {
        let member = FolderMember(name: "Omar", permission: .edit)
        #expect(member.matches(uid: "uid_omar") == false)
        #expect(member.matches(uid: nil) == false)
    }
}

// MARK: - Activity

@Suite("Folder activity (F08)")
struct FolderActivityTests {

    @Test("Activity is appended as it happens and read newest first")
    func ordering() {
        var folder = SharedFolder(id: "f1", name: "x")
        let early = Date(timeIntervalSince1970: 1_000)
        let late = Date(timeIntervalSince1970: 2_000)

        folder.record(.created, actorName: "Sara", at: early)
        folder.record(.itemAdded, actorName: "Sara", detail: "Lecture 4", at: late)

        #expect(folder.activity.map(\.kind) == [.created, .itemAdded], "stored in the order they happened")
        #expect(folder.activityNewestFirst.map(\.kind) == [.itemAdded, .created], "read newest first")
        #expect(folder.hasActivity)
    }

    @Test("Two events in the same instant keep a stable order, last written first")
    func tiesKeepOrder() {
        let moment = Date(timeIntervalSince1970: 5)
        let events = [
            FolderActivityEvent(kind: .created, actorName: "Sara", timestamp: moment),
            FolderActivityEvent(kind: .renamed, actorName: "Sara", timestamp: moment),
        ]

        #expect(FolderActivityEvent.newestFirst(events).map(\.kind) == [.renamed, .created])
    }

    @Test("A folder with no recorded activity reports none, and is not back-filled")
    func noFabricatedHistory() {
        let folder = SharedFolder(id: "f1", name: "x", createdAt: Date(timeIntervalSince1970: 1))

        #expect(folder.activity.isEmpty)
        #expect(folder.hasActivity == false)
        #expect(folder.activityNewestFirst.isEmpty, "the creation date is never dressed up as activity")
    }

    @Test("An event carries its actor, its action and its moment")
    func eventCarriesItsActor() {
        var folder = SharedFolder(id: "f1", name: "x")
        folder.record(.memberInvited, actorName: "Sara Ali", actorUid: "uid_sara", detail: "Layla")

        let event = folder.activity.first
        #expect(event?.kind == .memberInvited)
        #expect(event?.actorName == "Sara Ali")
        #expect(event?.actorUid == "uid_sara")
        #expect(event?.detail == "Layla")
    }

    @Test("Activity survives a round-trip through the folder's own storage format")
    func activityRoundTrips() throws {
        var folder = SharedFolder(id: "f1", name: "x")
        folder.record(.created, actorName: "Sara", actorUid: "uid_sara")

        let data = try JSONEncoder().encode(folder)
        let decoded = try JSONDecoder().decode(SharedFolder.self, from: data)

        #expect(decoded.activity.count == 1)
        #expect(decoded.activity.first?.kind == .created)
        #expect(decoded.activity.first?.actorUid == "uid_sara")
    }

    @Test("A folder's log persists to disk, not only in memory")
    func activityPersistsToDisk() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("folder-activity-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        var folder = SharedFolder(id: "f1", name: "x")
        folder.record(.created, actorName: "Sara", actorUid: "uid_sara")

        try await FileFolderStore(directory: directory).add(folder)

        let reloaded = try await FileFolderStore(directory: directory).folder(id: "f1")
        #expect(reloaded?.activity.count == 1, "a NEW instance reads the log back from disk")
    }
}

// MARK: - Course provider and classmate directory

@Suite("Folder course provider (F08)")
struct FolderCourseProviderTests {

    @Test("The library provider offers the distinct courses the student's own material is filed under")
    func libraryCourses() async throws {
        let library = InMemoryMaterialStore(seededWith: [
            Material(title: "A", courseId: "cs201", source: .text, text: "a"),
            Material(title: "B", courseId: "cs201", source: .text, text: "b"),
            Material(title: "C", courseId: "it8108", source: .text, text: "c"),
            Material(title: "Loose", source: .text, text: "d"),
        ])

        let courses = try await LibraryFolderCourseProvider(materials: library).linkedCourseOptions()

        #expect(courses.map(\.id) == ["cs201", "it8108"], "distinct, and sorted")
        #expect(courses.allSatisfy { $0.title == $0.id }, "no name source, so the id is the title")
    }

    @Test("The unavailable provider offers nothing rather than a plausible list")
    func unavailableProvider() async throws {
        #expect(try await UnavailableFolderCourseProvider().linkedCourseOptions().isEmpty)
    }
}

@Suite("Folder classmate directory (F08)")
struct FolderMemberDirectoryTests {

    @Test("An empty query lists everybody; a query filters by name, case-insensitively")
    func search() async throws {
        let directory = InMemoryFolderMemberDirectory(seededWith: [
            FolderMemberCandidate(uid: "uid_layla", name: "Layla"),
            FolderMemberCandidate(uid: "uid_noor", name: "Noor"),
        ])

        #expect(try await directory.candidates(matching: "").count == 2)
        #expect(try await directory.candidates(matching: "lay").map(\.uid) == ["uid_layla"])
        #expect(try await directory.candidates(matching: "zzz").isEmpty)
    }

    @Test("A forced failure is thrown, so the picker can show an error rather than no results")
    func failure() async {
        let directory = InMemoryFolderMemberDirectory()
        await directory.forceFailure(.offline)

        await #expect(throws: AppError.self) {
            _ = try await directory.candidates(matching: "")
        }
    }

    @Test("The default directory offers nobody, so no classmate is ever invented")
    func unavailableDirectoryOffersNobody() async throws {
        #expect(try await UnavailableFolderMemberDirectory().candidates(matching: "").isEmpty)
    }
}

}