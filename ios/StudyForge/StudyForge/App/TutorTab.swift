//
//  TutorTab.swift
//  StudyForge
//
//  The tutor's four regular tabs (docs/03 §5, D35) — the reversal of §5's original "no tutor tab
//  bar". The tutor has three jobs that outgrew one scrolling dashboard:
//
//      Studio   the dashboard (hero, tiles, recent courses, study tools)   — J01
//      Courses  the full course list, searchable, Active/Archived filter   — J02/J04
//      Review   the cohort-wide AI review queue, grouped per course       — J06/J07
//      Profile  the account screen, its own stack root
//
//  The raised centre button is NOT a tab: it is the Create action (a plus, a course editor
//  sheet), so it lives in `SFTabCentre`, not in this enum.
//
//  The student spine (`SFTab`) and the admin's card shell are untouched by this type.
//

import Foundation

/// One root of the tutor's tab bar, in the order the bar draws it.
enum TutorTab: String, CaseIterable, Identifiable, Hashable, Sendable {

    case studio
    case courses
    case review
    case profile

    var id: String { rawValue }

    /// The short bar label.
    var title: String {
        switch self {
        case .studio:  L10n.tabStudio.string
        case .courses: L10n.tabCourses.string
        case .review:  L10n.tabReview.string
        case .profile: L10n.tabProfile.string
        }
    }

    /// Outline symbol (also used by `SFTabItem`'s default centre-tab lookup).
    var systemImage: String {
        switch self {
        case .studio:  "rectangle.stack"
        case .courses: "books.vertical"
        case .review:  "checkmark.seal"
        case .profile: "person.crop.circle"
        }
    }

    /// Filled symbol for the selected tab, so selection is not colour-only (WCAG 1.4.1).
    var selectedSystemImage: String {
        switch self {
        case .studio:  "rectangle.stack.fill"
        case .courses: "books.vertical.fill"
        case .review:  "checkmark.seal.fill"
        case .profile: "person.crop.circle.fill"
        }
    }

    /// The four regular tabs, in bar order: the two left of the notch, then the two right.
    static var regularTabs: [TutorTab] { [.studio, .courses, .review, .profile] }

    /// No tab is ever the raised centre button: the tutor's centre is the Create action.
    /// (The protocol requires the member; the tutor bar never reads it because its centre is
    /// action-only.)
    static var centreTab: TutorTab { .studio }

    var isCentre: Bool { false }
}

extension TutorTab: SFTabItem {}

// MARK: - Notification routing (D35)

extension NotificationTarget {

    /// The tutor tab that owns this destination — the tutor-side counterpart of `owningTab`.
    ///
    /// The five `NotificationTarget` cases were drawn for the student spine. For a tutor:
    ///   · a review-shaped destination (`flashcards`, `quiz` — the two kinds a tutor's
    ///     review queue is made of) lands on **Review**;
    ///   · a course-shaped one (`plan`, `group` — a course's plan or a course's group) lands on
    ///     **Courses**;
    ///   · everything else (`progress`) lands on **Studio**.
    ///
    /// A tutor never gets the student's flashcards/quiz/progress screens from a tap: those
    /// targets are the student's; the tutor's tabs replace them with the closest job screen.
    var tutorTab: TutorTab {
        switch self {
        case .flashcards, .quiz: return .review
        case .plan, .group: return .courses
        case .progress: return .studio
        }
    }
}
