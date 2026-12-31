//
//  CourseLibraryViewModel.swift
//  StudyForge
//
//  C01/C02 — the student's courses, as a section of the library.
//
//  WHY THIS IS DERIVED AND NOT A QUERY
//  -----------------------------------
//  There IS a `CourseStore`, and it is deliberately tutor-scoped: `courses(tutorUid:)` filters by
//  the owner because that is what `firestore.rules` scopes a tutor's access to. A student's read
//  rule is per-DOCUMENT ("uid() in resource.data.enrolledUids"), not a list query, so a student
//  cannot ask "which courses am I in?" and should not pretend to.
//
//  What a student CAN answer is "which courses did I say I am taking?" — that is on their own
//  profile, written by the wizard (`academicProfile.courseIds`), and it is the honest source for
//  this screen. Their materials already carry a `courseId`, so the grouping needs nothing that is
//  not already on the device. When enrolment lands, this screen gains published material without
//  changing shape: the summary is keyed by course id, not by how the id was learned.
//
//  WHY THE CATALOGUE NAMES THE COURSES
//  -----------------------------------
//  A course id a student typed is its own name (B01 stores it that way), and an id the catalogue
//  knows resolves to a real title and code. An id neither knows is shown AS THE ID — a code is
//  honest and a guessed name is not, the same convention B04 and B06 follow.
//

import Foundation

/// One course, as the library's course list draws it.
struct CourseSummary: Identifiable, Equatable, Sendable {

    /// The `Material.courseId` value — the join key, and the id the detail screen filters by.
    let id: String

    /// The catalogue's name, or the id exactly as the student wrote it.
    let title: String

    /// The id as stored, shown only when it differs from the title — a student recognises the code
    /// they typed, and a guessed label would hide which course the materials are actually filed
    /// under.
    var subtitle: String? { title == id ? nil : id }

    let materialCount: Int

    /// The newest material in the course, so the list can order by recency rather than by name.
    let lastUpdated: Date?
}

@MainActor
@Observable
final class CourseLibraryViewModel {

    private(set) var state: LoadState<[CourseSummary]> = .idle

    /// Materials with no course — shown under their own heading so they are never lost.
    private(set) var unfiled: [Material] = []

    private let materials: any MaterialStore
    private let catalogue: AcademicCatalogue

    /// The courses the student is taking, as their profile records them.
    private let courseIds: [String]

    private var allMaterials: [Material] = []

    init(
        materials: any MaterialStore,
        catalogue: AcademicCatalogue,
        courseIds: [String]
    ) {
        self.materials = materials
        self.catalogue = catalogue
        self.courseIds = courseIds
    }

    // MARK: Derived

    var courses: [CourseSummary] { state.value ?? [] }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { state.error }
    var isEmpty: Bool { if case .empty = state { return true }; return false }

    func materials(in courseId: String) -> [Material] {
        allMaterials
            .filter { $0.courseId == courseId }
            .sorted { $0.createdAt > $1.createdAt }
    }

    // MARK: Copy

    var title: String { L10n.libraryCoursesTitle.string }
    var emptyTitle: String { L10n.libraryCoursesEmptyTitle.string }
    var emptyBody: String { L10n.libraryCoursesEmptyBody.string }
    var emptyAction: String { L10n.libraryCoursesEmptyAction.string }
    var unfiledHeading: String { L10n.libraryCoursesUnfiled.string }
    var detailHeading: String { L10n.libraryCoursesDetailHeading.string }

    /// "1 material" / "3 materials" — two catalogue entries rather than a plural rule, because the
    /// phrase sits on a card and reading "1 materials" is the kind of detail that makes an app
    /// look unfinished.
    func materialCount(_ count: Int) -> String {
        count == 1
            ? L10n.libraryCoursesMaterialOne.string
            : L10n.libraryCoursesMaterialMany.string(count)
    }

    // MARK: Load

    func load() async {
        state = .loading
        do {
            allMaterials = try await materials.all()

            let grouped = Dictionary(
                grouping: allMaterials.compactMap { material in
                    material.courseId.map { ($0, material) }
                },
                by: { $0.0 }
            )

            // The student's own list first, then any course that has materials but is no longer on
            // it: a material filed under a course the student has since removed from their profile
            // must not vanish from this screen while still being in the library.
            var ids = courseIds
            for id in grouped.keys where !ids.contains(id) {
                ids.append(id)
            }

            let summaries: [CourseSummary] = ids.map { id in
                let option = catalogue.course(for: id)
                let items = (grouped[id] ?? [])
                    .map(\.1)
                    .sorted { $0.createdAt > $1.createdAt }

                return CourseSummary(
                    id: id,
                    title: option?.name ?? id,
                    materialCount: items.count,
                    lastUpdated: items.first?.createdAt
                )
            }
            // Newest activity first. A course with nothing in it sorts last but stays visible,
            // because an empty course is a place to put something, not a reason to hide it.
            .sorted { lhs, rhs in
                switch (lhs.lastUpdated, rhs.lastUpdated) {
                case let (left?, right?):
                    // Equal timestamps must fall THROUGH to the title, not return false in both
                    // directions: `sorted` is not stable, so "neither is greater" leaves two tied
                    // courses in whatever order the sort happened to produce. Caught by
                    // `CourseLibraryTests.ordering`.
                    if left != right { return left > right }
                    return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
                case (nil, _?):
                    return false
                case (_?, nil):
                    return true
                case (nil, nil):
                    return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
                }
            }

            unfiled = allMaterials
                .filter { $0.courseId == nil }
                .sorted { $0.createdAt > $1.createdAt }

            state = .from(summaries)
        } catch {
            state = .failed(AppError.from(error))
        }
    }
}
