//
//  FolderCourseProvider.swift
//  StudyForge
//
//  F08 — the seam a folder's optional linked course is chosen from, and what the app can honestly
//  offer today.
//
//  WHAT THE APP ACTUALLY KNOWS ABOUT COURSES
//  ----------------------------------------
//  There is no student-facing course list. `CourseStore` (F11) is TUTOR-owned — its one read is
//  `courses(tutorUid:)`, scoped by `firestore.rules` to a tutor's own courses — and
//  `CourseCatalogueStore` supplies the profile wizard's quick-pick NAMES, not `courses/{id}`
//  records. `courses/{courseId}` is readable only by an enrolled student
//  (`uid() in resource.data.enrolledUids`), so a cohort-wide list is a real query this lane
//  cannot run and must not fake.
//
//  What DOES exist, and is real, is `Material.courseId`: the course a student's own imported
//  material is filed under. So `LibraryFolderCourseProvider` derives the linked-course options
//  from the library the student already has — real identifiers from real records, no invented
//  data. It shows the identifier itself as the title, because no course-name source is reachable
//  from this lane; resolving "cs201" to "Database Systems" needs `courses/{courseId}`, which is
//  the documented dependency.
//
//  WHY THE DEFAULT IS EMPTY
//  -----------------------
//  `UnavailableFolderCourseProvider` returns nothing, so a build with no source offers no course
//  rather than a plausible-looking list nobody can verify. The folder is then simply unlinked,
//  which is a complete, honest state — and why linking is optional throughout.
//

import Foundation

/// A course a folder can be linked to: its real identifier, and a title to show beside it.
struct FolderCourse: Identifiable, Equatable, Sendable {

    /// The stored identifier — `Material.courseId`'s value. This is what a folder persists, never
    /// the title, so a renamed or re-titled course cannot silently re-point a link.
    let id: String

    /// What to show. Falls back to the identifier when no name is available.
    let title: String

    init(id: String, title: String? = nil) {
        self.id = id
        self.title = title ?? id
    }
}

/// Supplies the courses a folder may be linked to.
protocol FolderCourseProvider: Sendable {

    /// The courses on offer. An empty list means "nothing to link to", which is a complete state.
    func linkedCourseOptions() async throws -> [FolderCourse]
}

/// The provider a build with no course source has: nothing to offer.
struct UnavailableFolderCourseProvider: FolderCourseProvider {
    func linkedCourseOptions() async throws -> [FolderCourse] { [] }
}

/// Derives the linked-course options from the student's OWN library.
///
/// See the note at the top of the file: the identifiers are real (`Material.courseId`), and the
/// titles are the identifiers because no course-name source is reachable from this lane. Distinct
/// only — two materials filed under the same course are one option — and sorted, so the picker
/// does not reshuffle between two identical loads.
struct LibraryFolderCourseProvider: FolderCourseProvider {

    let materials: any MaterialStore

    func linkedCourseOptions() async throws -> [FolderCourse] {
        let library = try await materials.all()

        var seen = Set<String>()
        var courses: [FolderCourse] = []
        for material in library {
            guard let id = material.courseId?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !id.isEmpty,
                  seen.insert(id).inserted
            else { continue }
            courses.append(FolderCourse(id: id))
        }

        return courses.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }
}
