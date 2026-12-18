//
//  TutorReviewLoader.swift
//  StudyForge
//
//  The cohort-wide review queue for the tutor's **Review** tab (D35).
//
//  WHY THIS LIVES IN THE VIEW LAYER
//  --------------------------------
//  `CourseStore` is per-course (`reviewItems(courseId:)`) and the tutor's jobs in this pass are
//  UI-only: no protocol change. So the cohort-wide list is assembled here: one concurrent
//  `reviewItems` call per course, grouped by course. It is the same seam the dashboard's
//  `pendingReviewCount` already loops over; doing it once in an observable means the tab and the
//  tab-bar badge read the SAME number and cannot flicker apart while loading.
//
//  The pure part — grouping, the low-confidence filter, the per-course filter and the counts —
//  lives in `TutorReviewAggregation`, so it is unit-tested with no view around it.
//

import Foundation
import Observation

/// One course's pending review items, in the order the Review tab draws them.
struct TutorReviewGroup: Identifiable, Equatable, Sendable {
    let course: Course
    let items: [ReviewItem]
    var id: String { course.id }
    var pendingCount: Int { items.count }
}

/// Pure grouping / filtering / counting for the Review tab — no view, no store.
enum TutorReviewAggregation {

    /// Every course's PENDING items, dropping courses with nothing pending, in the courses' order
    /// (most recently updated first, which is the order `courses(tutorUid:)` already returns).
    static func groups(courses: [Course], items: [ReviewItem]) -> [TutorReviewGroup] {
        let pending = items.filter { $0.status.isPending }
        return courses.compactMap { course in
            let mine = pending.filter { $0.courseId == course.id }
            return mine.isEmpty ? nil : TutorReviewGroup(course: course, items: mine)
        }
    }

    /// The filter state the chip row drives: a course id (`nil` = All) and the low-confidence flag.
    static func filter(_ groups: [TutorReviewGroup], courseId: String?, lowConfidenceOnly: Bool) -> [TutorReviewGroup] {
        groups.compactMap { group in
            if let courseId, group.course.id != courseId { return nil }
            let items = lowConfidenceOnly ? group.items.filter(\.isLowConfidence) : group.items
            return items.isEmpty ? nil : TutorReviewGroup(course: group.course, items: items)
        }
    }

    /// How many items the badge should read: every pending item across the courses, unfiltered.
    static func pendingCount(groups: [TutorReviewGroup]) -> Int {
        groups.reduce(0) { $0 + $1.pendingCount }
    }

    /// The badge's text: hidden at 0, "99+" above 99.
    static func badgeText(_ count: Int) -> String? {
        guard count > 0 else { return nil }
        return count > 99 ? "99+" : "\(count)"
    }
}

/// Loads and holds the cohort-wide review queue. One instance per tutor shell, so the badge and
/// the tab read the same state.
@MainActor
@Observable
final class TutorReviewLoader {

    /// Pending items per course, most recently updated course first. Empty until loaded.
    private(set) var groups: [TutorReviewGroup] = []
    private(set) var isLoading = false
    private(set) var error: AppError?
    /// True once a load has completed (success or failure) — the empty state only after this.
    private(set) var hasLoaded = false
    private(set) var isBulkApproving = false

    private let uid: String
    private let store: any CourseStore

    init(uid: String, store: any CourseStore) {
        self.uid = uid
        self.store = store
    }

    /// Every pending item across all of the tutor's courses.
    var pendingCount: Int { TutorReviewAggregation.pendingCount(groups: groups) }

    /// Reloads: courses first (so the groups can be named), then every course's review items
    /// concurrently.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        error = nil
        do {
            let courses = try await store.courses(tutorUid: uid)
            let items = await Self.allReviewItems(courses: courses, store: store)
            groups = TutorReviewAggregation.groups(courses: courses, items: items)
            hasLoaded = true
        } catch {
            self.error = AppError.from(error)
            hasLoaded = true
        }
    }

    /// Approves every pending item in one course group (the section's "Approve all") — the same
    /// `decide(.approve)` + `upsert` the per-course `ReviewQueueViewModel.approveAll()` does.
    func approveAll(in group: TutorReviewGroup) async {
        guard !isBulkApproving else { return }
        isBulkApproving = true
        defer { isBulkApproving = false }
        error = nil
        do {
            for var item in group.items {
                try item.decide(.approve)
                try await store.upsert(item)
            }
            await load()
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// One `reviewItems(courseId:)` call per course, run concurrently.
    private static func allReviewItems(courses: [Course], store: any CourseStore) async -> [ReviewItem] {
        await withTaskGroup(of: [ReviewItem]?.self) { group in
            for course in courses {
                group.addTask {
                    (try? await store.reviewItems(courseId: course.id))
                }
            }
            var all: [ReviewItem] = []
            for await result in group {
                if let result { all.append(contentsOf: result) }
            }
            return all
        }
    }
}
