//
//  FolderKindTests.swift
//  StudyForgeTests
//
//  F08 — the course kind, the role that may create one, and the study group it can start.
//
//  A NEW file rather than an addition to `FolderStoreTests` / `FolderViewModelTests`: those two exist in
//  nobody's lane, so `tools/check-lane.sh` refuses every one of them (NEW only admits files that do not
//  exist at BASE). The coverage lives here instead.
//

import Foundation
import Testing
@testable import StudyForge

// MARK: - The kind itself

@Suite("Folder kind (F08)")
struct FolderKindTests {

    @Test("A record stored before the kind existed still decodes, as an ordinary folder")
    func legacyFolderDecodesAsFolder() throws {
        // Exactly what an earlier build wrote: none of `color`, `icon`, `linkedCourseId`, `visibility`,
        // `activity` — and no `kind` at all.
        let legacy = Data("""
        {
          "id": "f1",
          "name": "Database revision",
          "members": [],
          "items": [],
          "createdAt": 0,
          "updatedAt": 0
        }
        """.utf8)

        let folder = try JSONDecoder().decode(SharedFolder.self, from: legacy)

        #expect(folder.kind == .folder, "the only safe default: what every folder was before this field")
        #expect(folder.kind == FolderKind.default)
    }

    @Test("A course survives a round trip, and a plain folder still writes its kind")
    func courseRoundTrips() throws {
        let course = SharedFolder(id: "c1", name: "IT8108", kind: .course)
        let folder = SharedFolder(id: "f1", name: "Database revision")

        let decodedCourse = try JSONDecoder().decode(SharedFolder.self, from: JSONEncoder().encode(course))
        let decodedFolder = try JSONDecoder().decode(SharedFolder.self, from: JSONEncoder().encode(folder))

        #expect(decodedCourse.kind == .course)
        #expect(decodedFolder.kind == .folder, "encode(to:) stays synthesized, so the field is always written")
        #expect(decodedCourse != decodedFolder)
    }

    @Test("An unknown kind falls back to an ordinary folder rather than failing the read")
    func unknownKindFallsBack() throws {
        let odd = Data("""
        {
          "id": "f1",
          "name": "Whatever this was",
          "createdAt": 0,
          "updatedAt": 0,
          "kind": "seminar"
        }
        """.utf8)

        let folder = try JSONDecoder().decode(SharedFolder.self, from: odd)

        #expect(folder.kind == .folder)
    }

    @Test("The Firestore mapper writes the kind only when it is not the default, and reads it back")
    func mapperCarriesTheKind() {
        let member = FolderMember(name: "Dr Ali", permission: .edit, isOwner: true, uid: "uid_tutor")
        let course = SharedFolder(name: "IT8108", members: [member], kind: .course)
        let folder = SharedFolder(name: "Database revision", members: [member])

        // A plain folder's document keeps the shape it had before this field existed…
        let folderDocument = FolderFirestoreMapper.newFolderDocument(folder, ownerUid: "uid_tutor")
        #expect(folderDocument["kind"] == nil)

        // …and a course says so, and reads back as one.
        let courseDocument = FolderFirestoreMapper.newFolderDocument(course, ownerUid: "uid_tutor")
        #expect(courseDocument["kind"] as? String == "course")

        #expect(FolderFirestoreMapper.folder(from: courseDocument, id: "c1")?.kind == .course)
        #expect(FolderFirestoreMapper.folder(from: folderDocument, id: "f1")?.kind == .folder,
                "an absent key is an ordinary folder")
    }
}

// MARK: - Who may create a course

@Suite("Course creation role gate (F08)")
struct CourseCreationPolicyTests {

    @Test("A tutor and an admin may create a course; a student may not")
    func roleMatrix() {
        #expect(CourseCreationPolicy.canCreate(role: .student) == false)
        #expect(CourseCreationPolicy.canCreate(role: .tutor))
        #expect(CourseCreationPolicy.canCreate(role: .admin),
                "an admin is a tutor for every teaching surface — AppRole.isTutor and the rules agree")
    }
}

// MARK: - The view model's gate, and the course's study group

@Suite("Courses beside folders (F08)")
@MainActor
struct CourseCreationTests {

    private func course(owner: String = "Dr Ali", ownerUid: String? = "uid_tutor") -> SharedFolder {
        SharedFolder(
            name: "IT8108",
            members: [FolderMember(name: owner, permission: .edit, isOwner: true, uid: ownerUid)],
            kind: .course
        )
    }

    @Test("A student cannot create a course through the view model, even with the kind set")
    func studentCannotCreateACourse() async throws {
        let store = InMemoryFolderStore()
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali", role: .student)
        viewModel.name = "Databases"
        viewModel.newFolderKind = .course

        await viewModel.create(ownerName: "Sara Ali")

        #expect(try await store.all().isEmpty, "the model refuses it — the hidden button is not the rule")
        #expect(viewModel.canCreateCourse == false)
    }

    @Test("A student can still create an ordinary folder")
    func studentCanCreateAFolder() async throws {
        let store = InMemoryFolderStore()
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali", role: .student)
        viewModel.name = "Databases"

        await viewModel.create(ownerName: "Sara Ali")

        let created = try #require(try await store.all().first)
        #expect(created.kind == .folder)
    }

    @Test("A tutor creates a COURSE, and it is stored as one")
    func tutorCreatesACourse() async throws {
        let store = InMemoryFolderStore()
        let viewModel = FolderListViewModel(store: store, me: "Dr Ali", role: .tutor)
        viewModel.name = "  IT8108  "
        viewModel.newFolderKind = .course

        await viewModel.create(ownerName: "Dr Ali")

        let created = try #require(try await store.all().first)
        #expect(created.kind == .course)
        #expect(created.name == "IT8108", "trimmed, like every other name this feature stores")
        #expect(created.members.first?.isOwner == true)
    }

    @Test("The filter shows one kind at a time, and a student still SEES a course")
    func filterSeparatesTheTwoKinds() async throws {
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(name: "Database revision"),
            course(),
        ])

        let tutor = FolderListViewModel(store: store, me: "Dr Ali", role: .tutor)
        await tutor.load()
        tutor.kindFilter = .folder
        #expect(tutor.visibleFolders.map(\.name) == ["Database revision"])
        #expect(tutor.showsEmptyState == false)

        tutor.kindFilter = .course
        #expect(tutor.visibleFolders.map(\.name) == ["IT8108"])
        #expect(tutor.canCreateForCurrentKind, "a tutor may make another course")

        let student = FolderListViewModel(store: store, me: "Sara Ali", role: .student)
        await student.load()
        student.kindFilter = .course
        #expect(student.visibleFolders.map(\.name) == ["IT8108"],
                "the gate is on creating, not on looking")
        #expect(student.canCreateForCurrentKind == false)
    }

    @Test("The course's owner creates one group, named after the course, with only the owner in it")
    func creatorMakesTheGroup() async throws {
        let groups = InMemoryGroupStore()

        let outcome = await CourseGroupCreator(groups: groups)
            .createGroup(for: course(), ownerName: "Dr Ali", ownerUid: "uid_tutor")

        #expect(outcome == .created(groupName: "IT8108"))
        let created = try #require(try await groups.all().first)
        #expect(created.name == "IT8108")
        #expect(created.members.count == 1, "nobody is added to a group they never joined")
        #expect(created.members.first?.name == "Dr Ali")
        #expect(created.members.first?.isOwner == true)
    }

    @Test("Pressing it twice does not leave the course with two groups")
    func creatorRefusesADuplicate() async throws {
        let groups = InMemoryGroupStore()
        let creator = CourseGroupCreator(groups: groups)

        _ = await creator.createGroup(for: course(), ownerName: "Dr Ali", ownerUid: "uid_tutor")
        let second = await creator.createGroup(for: course(), ownerName: "Dr Ali", ownerUid: "uid_tutor")

        #expect(second == .alreadyOwns(groupName: "IT8108"))
        #expect(try await groups.all().count == 1)
    }

    @Test("A plain folder cannot start a group, and neither can someone who is not the owner")
    func creatorRefusesWhatItShould() async throws {
        let groups = InMemoryGroupStore()
        let creator = CourseGroupCreator(groups: groups)

        // A folder (kind defaults to .folder) has no cohort to gather.
        let folder = SharedFolder(
            name: "Database revision",
            members: [FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara")]
        )
        #expect(await creator.createGroup(for: folder, ownerName: "Sara Ali", ownerUid: "uid_sara")
                == .notACourse)

        // A member who is not the owner.
        #expect(await creator.createGroup(for: course(), ownerName: "Omar", ownerUid: "uid_omar")
                == .notTheOwner)

        #expect(try await groups.all().isEmpty, "nothing was created by either refusal")
    }
}
