//
//  CourseMemberDirectoryTests.swift
//  StudyForgeTests
//
//  F11 — adding a REAL student account to a course roster (J04): the directory seam and the
//  view model's add-student path.
//
//  WHY THESE EXIST
//  ---------------
//  The roster's first "invite" minted a made-up uid (`invited_<uuid>`), so the row looked enrolled
//  and no account could ever be it — a tutor had no way to add an actual student. These tests pin
//  the replacement: a picked account is added by its OWN uid, the enrolment and the course's
//  `enrolledUids` agree about it, and a duplicate cannot be added twice.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Course member directory (F11)")
@MainActor
struct CourseMemberDirectoryTests {

    private func course(mode: EnrolmentMode = .code) -> Course {
        Course(id: "c1", name: "IT8108", code: "IT8108", tutorUid: "t1", enrolmentMode: mode)
    }

    private func candidate(
        uid: String = "s1",
        name: String = "Sara Ali",
        email: String = "sara@studyforge.test"
    ) -> StudentCandidate {
        StudentCandidate(uid: uid, displayName: name, email: email)
    }

    private func viewModel(
        store: InMemoryCourseStore,
        directory: InMemoryStudentDirectory = InMemoryStudentDirectory()
    ) -> CourseDetailViewModel {
        CourseDetailViewModel(
            uid: "t1",
            courseId: "c1",
            store: store,
            materials: InMemoryMaterialStore(),
            directory: directory
        )
    }

    // MARK: Directory

    @Test("The in-memory directory matches by name and by email, case-insensitively, sorted by name")
    func directoryMatching() async throws {
        let directory = InMemoryStudentDirectory(seededWith: [
            StudentCandidate(uid: "s2", displayName: "Omar Noor", email: "omar@studyforge.test"),
            StudentCandidate(uid: "s1", displayName: "Sara Ali", email: "sara@studyforge.test"),
        ])

        #expect(try await directory.students(matching: "").map(\.displayName) == ["Omar Noor", "Sara Ali"])
        #expect(try await directory.students(matching: "sara").map(\.uid) == ["s1"])
        #expect(try await directory.students(matching: "NOOR").map(\.uid) == ["s2"])
        #expect(try await directory.students(matching: "studyforge.test").count == 2)
        #expect(try await directory.students(matching: "nobody").isEmpty)
    }

    @Test("A failing directory throws rather than answering as an empty cohort")
    func directoryFailure() async {
        let directory = InMemoryStudentDirectory(seededWith: [candidate()])
        await directory.forceFailure(.storageFailed)

        await #expect(throws: TutorError.storageFailed) {
            _ = try await directory.students(matching: "")
        }
    }

    @Test("The default directory offers nobody")
    func unavailableDirectory() async throws {
        #expect(try await UnavailableStudentDirectory().students(matching: "").isEmpty)
    }

    // MARK: View model

    @Test("Searching the directory fills the picker and excludes students already on the roster")
    func searchExcludesEnrolled() async {
        let store = InMemoryCourseStore(
            courses: [course()],
            enrollments: [
                Enrollment(courseId: "c1", uid: "s2", studentName: "Omar Noor", studentNumber: "202300002"),
            ]
        )
        let directory = InMemoryStudentDirectory(seededWith: [
            candidate(uid: "s1", name: "Sara Ali"),
            candidate(uid: "s2", name: "Omar Noor"),
        ])
        let model = viewModel(store: store, directory: directory)
        await model.load()
        await model.searchStudents()

        #expect(model.addableStudents.map(\.uid) == ["s1"])
        #expect(model.hasSearchedStudents)
    }

    @Test("Adding a student enrols the account's REAL uid on the roster and the course")
    func addStudent() async throws {
        let store = InMemoryCourseStore(courses: [course()])
        let model = viewModel(store: store)
        await model.load()

        let added = await model.addStudent(candidate())

        #expect(added)
        #expect(model.enrollments.first?.uid == "s1")
        #expect(model.enrollments.first?.studentName == "Sara Ali")
        #expect(model.enrollments.first?.status == .active)

        let stored = try await store.course(id: "c1")
        #expect(stored?.enrolledUids == ["s1"], "the course lists the real account, not a minted id")
        let storedEnrollment = try await store.enrollments(courseId: "c1").first
        #expect(storedEnrollment?.uid == "s1")
    }

    @Test("An approval course enrols the added student as pending, like the invite path")
    func addStudentRespectsTheMode() async {
        let store = InMemoryCourseStore(courses: [course(mode: .approval)])
        let model = viewModel(store: store)
        await model.load()

        _ = await model.addStudent(candidate())

        #expect(model.enrollments.first?.status == .pending)
    }

    @Test("A student already on the roster cannot be added a second time")
    func addStudentRefusesDuplicate() async {
        let store = InMemoryCourseStore(
            courses: [course()],
            enrollments: [
                Enrollment(courseId: "c1", uid: "s1", studentName: "Sara Ali", studentNumber: "sara@studyforge.test"),
            ]
        )
        let model = viewModel(store: store)
        await model.load()

        let added = await model.addStudent(candidate())

        #expect(added == false)
        #expect(model.enrollments.count == 1)
    }

    @Test("A directory failure is reported on the picker, not as a failed course load")
    func searchFailureKeepsTheRoster() async {
        let store = InMemoryCourseStore(courses: [course()])
        let directory = InMemoryStudentDirectory(seededWith: [candidate()])
        await directory.forceFailure(.storageFailed)
        let model = viewModel(store: store, directory: directory)
        await model.load()
        await model.searchStudents()

        #expect(model.studentDirectoryError != nil)
        #expect(model.addableStudents.isEmpty)
        #expect(model.error == nil, "the error belongs to the picker, not the screen behind it")
        #expect(model.course != nil)
    }
}
