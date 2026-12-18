//
//  TutorStudioTests.swift
//  StudyForgeTests
//
//  The Studio tiles' numbers (active courses only) and the editor's "no message before
//  interaction" rule — both pinned so a future change has to say so.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Tutor Studio + course editor")
@MainActor
struct TutorStudioTests {

    private func course(_ id: String, archived: Bool = false) -> Course {
        Course(id: id, name: "Course \(id)", code: id.uppercased(), tutorUid: "t1",
               isArchived: archived)
    }

    @Test("The Studio's Courses count excludes archived courses")
    func activeCoursesExcludeArchived() async {
        let courses = [course("a"), course("b"), course("c", archived: true)]
        let store = InMemoryCourseStore(courses: courses)
        let vm = TutorDashboardViewModel(uid: "t1", store: store)
        await vm.load()

        #expect(vm.courses.count == 3)
        #expect(vm.activeCourses.count == 2, "archived courses are not counted as courses in Studio")
        #expect(vm.archivedCourses.count == 1)
    }

    @Test("The active / archived split is a partition of the loaded courses")
    func activeAndArchivedPartition() async {
        let courses = [course("a"), course("b", archived: true), course("c"), course("d", archived: true)]
        let store = InMemoryCourseStore(courses: courses)
        let vm = TutorDashboardViewModel(uid: "t1", store: store)
        await vm.load()

        #expect(vm.activeCourses.map(\.id).sorted() == ["a", "c"])
        #expect(vm.archivedCourses.map(\.id).sorted() == ["b", "d"])
        #expect(vm.activeCourses.count + vm.archivedCourses.count == vm.courses.count)
    }

    // MARK: Course editor — no validation before interaction

    @Test("No field error is shown before the field is edited or Save attempted")
    func editorNoErrorBeforeInteraction() {
        let required = "Give the course a name"
        #expect(CourseEditorValidation.fieldError(required, matches: required,
                                                   edited: false, attemptedSave: false) == nil)
    }

    @Test("The error appears after the field was edited")
    func editorErrorAfterEdit() {
        let required = "Give the course a name"
        #expect(CourseEditorValidation.fieldError(required, matches: required,
                                                   edited: true, attemptedSave: false) == required)
    }

    @Test("The error appears after a failed Save attempt")
    func editorErrorAfterSaveAttempt() {
        let required = "Give the course a name"
        #expect(CourseEditorValidation.fieldError(required, matches: required,
                                                   edited: false, attemptedSave: true) == required)
    }

    @Test("A field's message never shows under another field")
    func editorErrorBelongsToItsField() {
        let nameMsg = "Give the course a name"
        let codeMsg = "Give the course a code"
        #expect(CourseEditorValidation.fieldError(nameMsg, matches: codeMsg,
                                                   edited: true, attemptedSave: true) == nil)
        #expect(CourseEditorValidation.fieldError(nil, matches: nameMsg,
                                                   edited: true, attemptedSave: true) == nil)
    }

    // MARK: Review cross-check

    @Test("Studio pending count equals the sum of the per-course pending items")
    func pendingReviewTotal() async {
        let store = InMemoryCourseStore(courses: [course("a"), course("b")], reviewItems: [
            ReviewItem(courseId: "a", materialId: "m", materialTitle: "t", kind: .summary,
                       draft: "d", sourceSnippet: "s", confidence: 0.9),
            ReviewItem(courseId: "b", materialId: "m2", materialTitle: "t", kind: .quiz,
                       draft: "d", sourceSnippet: "s", confidence: 0.5),
        ])
        let vm = TutorDashboardViewModel(uid: "t1", store: store)
        await vm.load()
        #expect(vm.pendingReviewCount == 2)
    }
}
