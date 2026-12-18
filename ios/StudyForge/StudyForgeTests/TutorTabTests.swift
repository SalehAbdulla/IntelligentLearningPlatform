//
//  TutorTabTests.swift
//  StudyForgeTests
//
//  D35 — the tutor's four-tab spine: the tab list, the tutor-side notification mapping, and the
//  cohort-wide Review aggregation (grouping · filter · badge count). The student's own tab
//  mapping is pinned unchanged in `NotificationRouteTests` and `SFTabBarTests`.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Tutor tabs (D35)")
@MainActor
struct TutorTabTests {

    // MARK: The tab list

    @Test("Four regular tabs, in bar order")
    func tabOrder() {
        #expect(TutorTab.regularTabs == [.studio, .courses, .review, .profile])
    }

    @Test("Every tutor tab has resolved copy and a symbol", arguments: TutorTab.allCases)
    func copyAndSymbols(_ tab: TutorTab) {
        #expect(!tab.title.isEmpty)
        #expect(!tab.title.contains("."), "'\(tab.title)' looks like a raw localisation key")
        #expect(!tab.systemImage.isEmpty)
        #expect(!tab.selectedSystemImage.isEmpty)
    }

    @Test("No tutor tab is the raised centre: the centre is the Create action")
    func noCentreTab() {
        for tab in TutorTab.allCases { #expect(!tab.isCentre) }
    }

    @Test("The tutor bar is its own set of tabs, not the student's")
    func tutorBarIsNotTheStudentBar() {
        let tutorTitles: [String] = TutorTab.regularTabs.map(\.title)
        let studentTitles: [String] = SFTab.regularTabs.map(\.title)
        #expect(tutorTitles != studentTitles)
        #expect(TutorTab.regularTabs.count == 4)
    }

    // MARK: Notification routing (tutor side)

    @Test("Every tutor-side target maps to a tutor tab")
    func everyTargetMaps() {
        for target in NotificationTarget.allCases {
            #expect(TutorTab.allCases.contains(target.tutorTab))
        }
    }

    @Test("Review-shaped targets go to Review; course-shaped go to Courses; the rest to Studio")
    func tutorMappingTable() {
        #expect(NotificationTarget.flashcards.tutorTab == .review)
        #expect(NotificationTarget.quiz.tutorTab == .review)
        #expect(NotificationTarget.plan.tutorTab == .courses)
        #expect(NotificationTarget.group.tutorTab == .courses)
        #expect(NotificationTarget.progress.tutorTab == .studio)
    }

    @Test("The student mapping is unchanged by D35")
    func studentMappingUnchanged() {
        #expect(NotificationTarget.flashcards.owningTab == .home)
        #expect(NotificationTarget.quiz.owningTab == .home)
        #expect(NotificationTarget.group.owningTab == .home)
        #expect(NotificationTarget.plan.owningTab == .home)
        #expect(NotificationTarget.progress.owningTab == .progress)
    }

    @Test("A pending tutor tap is consumed only by the tutor tab that owns it")
    func tutorConsumeOwnership() {
        let route = NotificationRoute(pending: .quiz, notificationID: "n1")
        #expect(route.consume(pendingFor: TutorTab.studio) == nil)
        #expect(route.consume(pendingFor: TutorTab.courses) == nil)
        let taken = route.consume(pendingFor: TutorTab.review)
        #expect(taken?.target == .quiz)
        #expect(route.pending == nil)
    }

    // MARK: Review aggregation

    private func course(_ id: String) -> Course {
        Course(id: id, name: "Course \(id)", code: id.uppercased(), tutorUid: "t1")
    }

    private func item(_ id: String, courseId: String, confidence: Double = 0.9, pending: Bool = true) -> ReviewItem {
        var item = ReviewItem(id: id, courseId: courseId, materialId: "m\(id)", materialTitle: "Material \(id)",
                              kind: .summary, draft: "d", sourceSnippet: "s", confidence: confidence)
        if !pending { item.status = .approved }
        return item
    }

    @Test("Groups keep only pending items, drop empty courses, and keep the course order")
    func groupsPendingOnly() {
        let courses = [course("a"), course("b"), course("c")]
        let items = [item("1", courseId: "a"), item("2", courseId: "a", pending: false),
                     item("3", courseId: "c"), item("4", courseId: "c")]
        let groups = TutorReviewAggregation.groups(courses: courses, items: items)
        #expect(groups.map(\.id) == ["a", "c"])
        #expect(groups[0].pendingCount == 1)
        #expect(groups[1].pendingCount == 2)
    }

    @Test("The course filter and the low-confidence filter both narrow the groups")
    func filter() {
        let courses = [course("a"), course("b")]
        let items = [item("1", courseId: "a", confidence: 0.5), item("2", courseId: "a"),
                     item("3", courseId: "b")]
        let groups = TutorReviewAggregation.groups(courses: courses, items: items)
        #expect(TutorReviewAggregation.filter(groups, courseId: "a", lowConfidenceOnly: false).map(\.id) == ["a"])
        let low = TutorReviewAggregation.filter(groups, courseId: nil, lowConfidenceOnly: true)
        #expect(low.map(\.id) == ["a"])
        #expect(low[0].items.map(\.id) == ["1"])
        #expect(TutorReviewAggregation.filter(groups, courseId: "b", lowConfidenceOnly: true).isEmpty)
    }

    @Test("The badge counts every pending item across the courses")
    func badgeCount() {
        let courses = [course("a"), course("b")]
        let items = [item("1", courseId: "a"), item("2", courseId: "a"), item("3", courseId: "b"),
                     item("4", courseId: "b", pending: false)]
        let groups = TutorReviewAggregation.groups(courses: courses, items: items)
        #expect(TutorReviewAggregation.pendingCount(groups: groups) == 3)
    }

    @Test("The badge text is hidden at 0 and caps at 99+", arguments: [(0, nil), (1, "1"), (99, "99"), (100, "99+"), (104, "99+")] as [(Int, String?)])
    func badgeText(count: Int, expected: String?) {
        #expect(TutorReviewAggregation.badgeText(count) == expected)
    }
}
