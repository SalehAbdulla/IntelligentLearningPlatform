//
//  RoleShellView.swift
//  StudyForge
//
//  WHICH navigation shell a signed-in account gets, decided by ROLE.
//
//  THE PROBLEM THIS SOLVES
//  -----------------------
//  `SignedInShellView` draws the student spine — Home · Library · Study · Progress · Profile —
//  and every role was mounting it. That is wrong twice over:
//
//   · The design says so in as many words. docs/03 §5, measured off the file on 13 Nov 2026:
//     "There is no tutor tab bar and no admin tab bar in the file. DARK_99 (tutor home) and
//     DARK_109 (admin home) contain 0 tab icons and no bottom labels; both navigate through
//     cards." Drawing a student bar on a tutor's screen is not a small styling difference, it
//     is a different information architecture from the one that was designed and signed off.
//
//   · It hid the role's own surface. F11's studio and F12's admin area were reachable only as
//     a row at the bottom of Home's link list — a control three taps deep on a screen whose
//     job is today's plan. A tutor's own dashboard is their home, not a destination.
//
//  WHAT EACH ROLE GETS
//  -------------------
//      student → the five-tab spine            (`SignedInShellView`, unchanged)
//      tutor   → `99_Home_Dashboard_Tutor`     (`TutorShellView`, card-based)
//      admin   → `109_Home_Dashboard_Admin`    (`AdminShellView`, card-based)
//
//  WHY THE CARD SHELLS STILL CARRY A "STUDY TOOLS" CARD
//  ---------------------------------------------------
//  Removing the bar removes five roots from a tutor's screen, and three of them are not
//  role-specific at all: a tutor still has their own materials, their own progress, and the
//  same companion. Dropping the bar without replacing that access would be a regression dressed
//  up as fidelity. So the card shell keeps those three one tap away, INSIDE the dashboard, which
//  is exactly how DARK_99 and DARK_109 navigate — through cards.
//
//  Every shell also carries the profile (and therefore sign-out) in its toolbar, so the account
//  screen is never more than one tap from any role's home.
//

import SwiftUI

/// One role's navigation shape.
enum RoleShell: String, CaseIterable, Sendable {

    /// The student's floating five-tab spine (docs/03 §5).
    case studentSpine

    /// The tutor's four-tab spine plus the raised Create button (docs/03 §5, D35). Replaces the
    /// card-only shell that `DARK_99`'s missing tab bar produced.
    case tutorTabs

    /// The admin's card-based dashboard (`DARK_109`).
    case adminCards

    /// The shell a role gets. Exhaustive on purpose: a new `AppRole` case fails to compile here
    /// rather than silently inheriting the student spine, which is the bug this file fixes.
    ///
    /// REVERSED FOR ADMIN (31 Dec 2026, owner's decision): admin goes back onto the five-tab
    /// spine. `DARK_109` carries no tab bar, but Shahad's F12 admin screens were built to sit
    /// under the floating bar — every one ends in `AdminBottomClearance()` — and removing the
    /// bar left the admin with no bottom navigation at all. The dashboard is now the HOME TAB
    /// of the spine (`SignedInShellView`), so the admin keeps the bar and still lands on K01.
    static func shell(for role: AppRole) -> RoleShell {
        switch role {
        case .student: return .studentSpine
        case .tutor: return .tutorTabs
        case .admin: return .studentSpine
        }
    }

    /// The app-level tools this shell keeps one tap away.
    ///
    /// Empty for the student, because the bar already IS those three destinations — a card
    /// repeating the tab bar would be the same mistake in the other direction.
    var studyTools: [StudyTool] {
        switch self {
        case .studentSpine:
            return []
        case .tutorTabs, .adminCards:
            return StudyTool.allCases
        }
    }
}

/// A destination that belongs to the person rather than to the role.
///
/// Deliberately three, and deliberately named after the tabs they replace, so a tutor moving
/// between roles does not have to learn a second vocabulary for the same three screens.
enum StudyTool: String, CaseIterable, Identifiable, Hashable, Sendable {

    case library
    case study
    case progress

    var id: String { rawValue }

    /// The tab this tool stands in for — one source of truth for its label and its glyph, so the
    /// card and the bar cannot drift apart.
    var tab: SFTab {
        switch self {
        case .library: return .library
        case .study: return .study
        case .progress: return .progress
        }
    }

    var title: String { tab.title }
    var systemImage: String { tab.systemImage }
}

// MARK: - Router

/// The shell a signed-in account lands in.
///
/// `RootView` mounts this instead of `SignedInShellView` after the auth, verification and
/// profile gates have all passed — the gates stay in `RootView`, because *when* a user may see
/// their home is not a role question.
struct RoleShellView: View {

    let container: AppContainer

    var body: some View {
        switch RoleShell.shell(for: container.session?.role ?? .student) {
        case .studentSpine:
            SignedInShellView(container: container)
        case .tutorTabs:
            TutorShellView(container: container)
        case .adminCards:
            AdminShellView(container: container)
        }
    }
}

// MARK: - Shared pieces

/// Where a `StudyTool` goes. One implementation, so the tutor and admin shells cannot disagree
/// about what "Library" opens.
struct StudyToolDestinationView: View {

    let tool: StudyTool
    let container: AppContainer

    var body: some View {
        switch tool {
        case .library:
            MaterialLibraryView(
                store: container.materials,
                media: container.media,
                summaryStore: container.summaries,
                deckStore: container.decks,
                router: container.ai,
                learningStyle: container.learningStyle,
                targetGrade: container.targetGrade,
                bookmarkStore: container.bookmarks,
                folderStore: container.folders,
                groupStore: container.groups,
                quizStore: container.quizzes,
                recentSearches: container.recentSearches,
                coursesDestination: { AnyView(CoursesListView(container: container)) },
                materialDestination: { AnyView(MaterialDetailView(container: container, material: $0)) },
                generateDestination: { AnyView(MaterialActionsSheet(container: container, material: $0)) },
                covers: container.materialCovers,
                browseState: container.libraryBrowseState,
                ownerName: container.session?.displayName ?? ""
            )
        case .study:
            CoachHomeView(container: container)
        case .progress:
            ProgressDashboardView(
                materials: container.materials,
                decks: container.decks,
                quizzes: container.quizzes,
                studyPlans: container.studyPlans,
                profile: container.profile
            )
        }
    }
}

/// The account screen, as a toolbar button.
///
/// A toolbar `NavigationLink` and not a tab: the profile is where a role signs out, so it must
/// exist in every shell without being the point of any of them.
struct ProfileToolbarLink: View {

    let container: AppContainer

    var body: some View {
        NavigationLink {
            ProfileView(container: container)
        } label: {
            Label(L10n.tabProfile.string, systemImage: "person.crop.circle")
        }
    }
}

// MARK: - Previews

#Preview("Role shell: tutor") {
    TutorShellView(container: .previewing(session: .demo(role: .tutor)))
}

#Preview("Role shell: admin") {
    AdminShellView(container: .previewing(session: .demo(role: .admin)))
}
