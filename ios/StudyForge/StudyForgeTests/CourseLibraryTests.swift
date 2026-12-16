//
//  CourseLibraryTests.swift
//  StudyForgeTests
//
//  C01/C02 — the student's courses.
//
//  The two decisions worth pinning, because both are easy to "fix" into being wrong:
//    1. an id the catalogue does not know is shown AS THE ID, never as a guessed name;
//    2. a course with no materials stays in the list (it is a place to put something), while a
//       material with no course still appears — under "Unfiled" — so nothing becomes invisible.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("C01 course library")
@MainActor
struct CourseLibraryTests {

    private var catalogue: AcademicCatalogue {
        AcademicCatalogue(
            universities: [],
            years: [1],
            courses: [CourseOption(id: "cs201", name: "Data Structures")]
        )
    }

    private func material(_ title: String, course: String?, at date: Date) -> Material {
        Material(
            title: title,
            courseId: course,
            source: .pdf,
            text: "\(title) body",
            createdAt: date
        )
    }

    private func material(_ title: String, course: String?, daysAgo: Double = 0) -> Material {
        material(title, course: course, at: .now.addingTimeInterval(-86_400 * daysAgo))
    }

    private func loaded(
        _ materials: [Material],
        courseIds: [String]
    ) async -> CourseLibraryViewModel {
        let viewModel = CourseLibraryViewModel(
            materials: InMemoryMaterialStore(seededWith: materials),
            catalogue: catalogue,
            courseIds: courseIds
        )
        await viewModel.load()
        return viewModel
    }

    @Test("Materials group under the course the student named")
    func groupsByCourse() async {
        let viewModel = await loaded(
            [
                material("Trees", course: "cs201"),
                material("Graphs", course: "cs201"),
                material("Cheat sheet", course: nil),
            ],
            courseIds: ["cs201"]
        )

        #expect(viewModel.courses.count == 1)
        #expect(viewModel.courses.first?.title == "Data Structures")
        #expect(viewModel.courses.first?.materialCount == 2)
        // The unfiled material is still reachable, under its own heading.
        #expect(viewModel.unfiled.map(\.title) == ["Cheat sheet"])
    }

    @Test("An unknown course id is shown as the id, not as a guess")
    func unknownIdIsHonest() async {
        let viewModel = await loaded(
            [material("Notes", course: "PHYS-101")],
            courseIds: ["PHYS-101"]
        )

        let course = viewModel.courses.first
        #expect(course?.title == "PHYS-101")
        // Subtitle carries the raw id only when it DIFFERS from the title, so the card does not
        // print the same string twice.
        #expect(course?.subtitle == nil)
    }

    @Test("A catalogue course shows its id as the subtitle")
    func knownCourseShowsItsId() async {
        let viewModel = await loaded([], courseIds: ["cs201"])
        let course = viewModel.courses.first

        #expect(course?.title == "Data Structures")
        #expect(course?.subtitle == "cs201")
    }

    @Test("An empty course stays in the list")
    func emptyCourseIsVisible() async {
        // A course with nothing in it is a place to put something, so it must not be hidden by
        // an "only courses with materials" filter.
        let viewModel = await loaded([material("Trees", course: "cs201")], courseIds: ["cs201", "maths"])

        #expect(viewModel.courses.map(\.title).contains("maths"))
        #expect(viewModel.courses.first?.title == "Data Structures")
        #expect(viewModel.courses.last?.title == "maths")
    }

    @Test("A course with materials but no longer on the profile still appears")
    func orphanedCourseSurvives() async {
        // The student removed the course from their profile but the material is still in the
        // library; hiding it here would make the material look lost.
        let viewModel = await loaded(
            [material("Old notes", course: "dropped-course")],
            courseIds: []
        )

        #expect(viewModel.courses.map(\.id) == ["dropped-course"])
    }

    @Test("Newest activity sorts first, ties fall back to the title")
    func ordering() async {
        // A FIXED base date, because `.now` differs by microseconds between two calls — an earlier
        // version of this test "tied" two materials that were 40 µs apart and then tested the
        // tie-break, which is a test of the clock rather than of the sort.
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        let viewModel = await loaded(
            [
                material("A", course: "tie-b", at: base),
                material("B", course: "tie-a", at: base),
                material("C", course: "fresh", at: base.addingTimeInterval(3_600)),
            ],
            courseIds: ["tie-b", "tie-a", "fresh"]
        )

        // Same timestamp on the two ties, so the title decides: "tie-a" before "tie-b".
        #expect(viewModel.courses.map(\.id) == ["fresh", "tie-a", "tie-b"])
    }

    @Test("Nothing to show reads as empty, not as an error")
    func emptyLibrary() async {
        let viewModel = await loaded([], courseIds: [])

        #expect(viewModel.isEmpty)
        #expect(viewModel.error == nil)
    }

    @Test("The count phrase reads correctly at one and at many")
    func countPhrase() async {
        let viewModel = await loaded([], courseIds: [])

        #expect(viewModel.materialCount(1) == L10n.libraryCoursesMaterialOne.string)
        #expect(viewModel.materialCount(4) == L10n.libraryCoursesMaterialMany.string(4))
        #expect(viewModel.materialCount(4).contains("4"))
    }

    @Test("A course's own materials come back newest first")
    func materialsInCourse() async {
        let viewModel = await loaded(
            [
                material("Older", course: "cs201", daysAgo: 2),
                material("Newer", course: "cs201", daysAgo: 0),
                material("Other course", course: "maths"),
            ],
            courseIds: ["cs201"]
        )

        #expect(viewModel.materials(in: "cs201").map(\.title) == ["Newer", "Older"])
    }
}
