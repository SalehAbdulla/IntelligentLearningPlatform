//
//  TutorShellView.swift
//  StudyForge
//
//  The tutor's shell — a four-tab spine plus a raised **Create** button (docs/03 §5, D35).
//
//  WHY THIS REVERSES THE OLD "NO TUTOR TAB BAR"
//  ---------------------------------------------
//  The old shell was one `NavigationStack` over a card dashboard, on the strength of §5's
//  measurement that `DARK_99` has no tab bar. That was true of the frame, and wrong for the
//  tutor's job: courses, the roster and the review queue outgrew one scrolling screen (the
//  course list ended up under a hero, a carousel and a study-tools card, and the review queue was
//  only reachable through a course). So the tutor gets four tabs and the same floating bar the
//  student has — the student spine and the admin's card shell are untouched.
//
//      Studio   today's dashboard (hero · tiles · recent courses · study tools)   J01
//      Courses  full list, searchable, Active / Archived, archive swipe           J02/J04
//      Review   cohort-wide review queue grouped by course, chips + low-conf     J06/J07
//      Profile  the account screen, as its own stack root (no back button)
//
//  The raised centre button is NOT a tab: it presents `CourseEditorView` (create) as a sheet;
//  on save the sheet closes, the courses reload and the Courses tab is selected.
//
//  NOT TABBED ON PURPOSE: per-student progress (J08), gradebook (J10), announcements (J09) and
//  assignments are not built, so they have no tab — the "Review" tab is the review queue, not
//  a placeholder for them.
//

import SwiftUI

struct TutorShellView: View {

    let container: AppContainer

    /// Which root is showing — one value shared by the `TabView` and the bar.
    @State private var selection: TutorTab

    /// The dashboard's view model, owned here so the Studio and Courses tabs read the SAME
    /// courses and an archive in one is an archive in the other.
    @State private var dashboard: TutorDashboardViewModel

    /// The cohort-wide review queue, owned here so the Review tab and the bar's badge read the
    /// SAME pending count (no flicker between them).
    @State private var review: TutorReviewLoader

    /// Height reported by the bar; zero until it has laid out once.
    @State private var tabBarHeight: CGFloat = 0

    /// Per-tab "go back to the root" token — bumped when the already-selected tab is tapped again
    /// and used as the tab root's `.id`, so the stack is rebuilt at its root.
    @State private var tabRootToken: [TutorTab: Int] = [:]

    /// The id token for a tab's root — changes on reselect to reset that stack to its root.
    private func rootID(_ tab: TutorTab) -> Int { tabRootToken[tab, default: 0] }

    /// A tap on the bar's already-selected tab: send that tab back to its root.
    private func reselected(_ tab: TutorTab) {
        tabRootToken[tab, default: 0] += 1
    }

    /// The Create sheet (the centre button).
    @State private var isCreatingCourse = false

    init(container: AppContainer) {
        self.container = container
        _selection = State(initialValue: Self.debugStartingTab ?? .studio)
        #if DEBUG
        // `-openCourseEditor` opens the Create sheet at launch, for screenshots of J03.
        _isCreatingCourse = State(initialValue: ProcessInfo.processInfo.arguments.contains("-openCourseEditor"))
        #endif
        _dashboard = State(initialValue: TutorDashboardViewModel(
            uid: container.session?.id ?? "",
            store: container.courses
        ))
        _review = State(initialValue: TutorReviewLoader(
            uid: container.session?.id ?? "",
            store: container.courses
        ))
    }

    /// DEBUG only: opens the shell on a given tab.  `-tab courses` (studio / courses / review /
    /// profile) — same hatch as the student shell's, and no way past the auth or profile gates.
    private static var debugStartingTab: TutorTab? {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let flag = arguments.firstIndex(of: "-tab"),
           arguments.index(after: flag) < arguments.endIndex,
           let tab = TutorTab(rawValue: arguments[arguments.index(after: flag)].lowercased()) {
            return tab
        }
        #endif
        return nil
    }

    /// Space each page keeps at its bottom so nothing lands under the floating bar — the bar's
    /// own height plus the centre circle's lift plus a gutter, exactly as the student shell.
    private var contentClearance: CGFloat {
        tabBarHeight > 0
            ? tabBarHeight + SFTabBar<TutorTab>.studyButtonLift + Spacing.s3
            : Layout.floatingBarClearance
    }

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                TutorDashboardView(
                    container: container,
                    studyTools: RoleShell.tutorTabs.studyTools,
                    onProfile: { selection = .profile },
                    onReview: { selection = .review },
                    onShowAllCourses: { selection = .courses }
                )
                .navigationDestination(for: StudyTool.self) { tool in
                    StudyToolDestinationView(tool: tool, container: container)
                }
                .notificationDestinations(route: container.notificationRoute, container: container, tutorTab: .studio)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(TutorTab.studio)
            .id(rootID(.studio))

            NavigationStack {
                TutorCoursesView(container: container, viewModel: dashboard,
                                 onCreate: { isCreatingCourse = true })
                    .notificationDestinations(route: container.notificationRoute, container: container, tutorTab: .courses)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(TutorTab.courses)
            .id(rootID(.courses))

            NavigationStack {
                TutorReviewView(container: container, loader: review)
                    .notificationDestinations(route: container.notificationRoute, container: container, tutorTab: .review)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(TutorTab.review)
            .id(rootID(.review))

            NavigationStack {
                ProfileView(container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(TutorTab.profile)
            .id(rootID(.profile))
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            SFTabBar(
                selection: $selection,
                centre: .create(
                    caption: L10n.tabCreate.string,
                    accessibilityLabel: L10n.tabCreateAccessibility.string,
                    onTap: { isCreatingCourse = true }
                ),
                badges: [TutorTab.review.id: review.pendingCount],
                onReselect: { reselected($0) }
            )
        }
        .onPreferenceChange(TabBarHeightPreferenceKey.self) { tabBarHeight = $0 }
        .environment(\.floatingBarClearance, contentClearance)
        .tint(ColorTokens.primary)
        .background(ColorTokens.surface)
        // A tapped notification moves to the owning tutor tab; that tab's root consumes the route.
        .onChange(of: container.notificationRoute.pending, initial: true) { _, pending in
            guard let pending else { return }
            let owner = pending.tutorTab
            if selection != owner { selection = owner }
        }
        .onAppear {
            if let pending = container.notificationRoute.pending {
                selection = pending.tutorTab
            }
        }
        .sheet(isPresented: $isCreatingCourse) {
            NavigationStack {
                CourseEditorView(container: container, course: nil)
            }
        }
        // The Create sheet closed: reload the courses and show the Courses tab so the new course
        // is in front of the tutor. (The editor dismisses itself on save.)
        .onChange(of: isCreatingCourse) { was, now in
            guard was, !now else { return }
            Task {
                await dashboard.load()
                await review.load()
                selection = .courses
            }
        }
        .task {
            await dashboard.load()
            await review.load()
        }
    }
}

// MARK: - Previews

#Preview("Tutor shell") {
    TutorShellView(container: .previewing(session: .demo(role: .tutor)))
}

