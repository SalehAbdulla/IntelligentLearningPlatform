//
//  SignedInShellView.swift
//  StudyForge
//
//  The persistent student spine (docs/03 §5, B05's "bottom tab bar").
//
//  WHAT WAS MISSING, AND WHY IT IS A SHELL RATHER THAN FIVE LINKS
//  --------------------------------------------------------------
//  Until now every root was reached from `SignedInHomeView`'s scroll. The five destinations
//  existed, but the app had no app-level `TabView` and therefore no way back to them from a
//  pushed screen. That is the one navigation-shaped gap the design names: `15`, `16`, `24`,
//  `31`, `42`, `69` and `70` all carry the bar, and the home reaches the same five roots
//  through cards.
//
//  This shell supplies exactly that spine:
//
//      Home     → SignedInHomeView        (today's plan, streak, quick actions)
//      Library  → MaterialLibraryView      (courses, materials, search, import)
//      Study    → CoachHomeView            (the AI companion and its study path)
//      Progress → ProgressDashboardView    (activity, mastery, weak topics)
//      Profile  → ProfileView              (account, study set-up, log out)
//
//  WHY `TabView` WHEN THE BAR IS CUSTOM
//  ------------------------------------
//  Because the behaviour is the hard part, not the chrome. A `TabView` keeps one live
//  `NavigationStack` per root, so switching away from a deck and back does not pop it. The
//  system bar is hidden (`toolbar(.hidden, for: .tabBar)`) and `SFTabBar` draws the Liquid
//  Glass surface on top of the same selection binding. No state, no history and no behaviour
//  is re-implemented here.
//
//  Each root is a `NavigationStack` in its own right. Home already owns one, because its
//  destinations (`StudyPlanView`, folder sheets, the coach) push inside it; the other four
//  are plain content views that expect a stack above them.
//

import SwiftUI

struct SignedInShellView: View {

    let container: AppContainer

    /// Which root is showing. `TabView` and `SFTabBar` share this one value, so there is
    /// exactly one answer to "where am I?".
    @State private var selection: SFTab
    /// Height reported by `SFTabBar`. Zero until the bar has laid out once.
    @State private var tabBarHeight: CGFloat = 0

    /// Per-tab "go back to the root" token. Bumped when the ALREADY-selected tab is tapped again
    /// (`SFTabBar.onReselect`) and used as the tab root's `.id`, so its `NavigationStack` is
    /// rebuilt at the root — tapping Profile while inside Notifications (or the composer) takes
    /// you to Profile instead of doing nothing.
    @State private var tabRootToken: [SFTab: Int] = [:]

    /// The id token for a tab's root — changes on reselect to reset that stack to its root.
    private func rootID(_ tab: SFTab) -> Int { tabRootToken[tab, default: 0] }

    /// A tap on the bar's already-selected tab: send that tab back to its root.
    private func reselected(_ tab: SFTab) {
        tabRootToken[tab, default: 0] += 1
    }

    init(container: AppContainer) {
        self.container = container
        _selection = State(initialValue: Self.debugStartingTab ?? .home)
    }

    /// DEBUG-only: opens the shell on a given tab.
    ///
    ///     xcrun simctl launch <device> com.studyforge.app -seedDemo -tab library
    ///
    /// Same reason as `-onboardingPage` and `-profileSetupStep`: a specific root cannot be
    /// reached from a screenshot script without a tap, and a viva should not depend on
    /// someone's thumb landing on the right third of the bar. It only chooses which tab is
    /// shown first, it cannot skip the auth or profile gates, because RootView mounts this
    /// view only after both have passed. Compiled out of Release like the other hatches.
    private static var debugStartingTab: SFTab? {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let flag = arguments.firstIndex(of: "-tab"),
           arguments.index(after: flag) < arguments.endIndex,
           let tab = SFTab(rawValue: arguments[arguments.index(after: flag)].lowercased()) {
            return tab
        }
        #endif
        return nil
    }

    /// Space each page keeps at its bottom so nothing lands under the floating bar.
    ///
    /// The bar overlays content instead of shortening it, so this must be the bar's *own* height
    /// plus a gutter — not a number chosen by eye. An earlier fix reserved a flat 24 pt, which was
    /// smaller than the bar and left the sign-out button just as unreachable as before.
    /// Long-press shortcuts on the raised Study button (SFTabBar's context menu).

    ///
    /// Each one goes to the tab that OWNS the action: the companion's ask bar and "Quiz me"
    /// suggestion are Study's, and importing material is the library's "+" — so the shortcuts
    /// land where the control already exists rather than inventing a second entry point.
    private func handleStudyShortcut(_ shortcut: StudyShortcut) {
        switch shortcut {
        case .askQuestion, .quizMe:
            selection = .study
        case .uploadMaterial:
            selection = .library
        }
    }

    private var contentClearance: CGFloat {
        // The measured bar height covers the pill, not the raised Study button: that floats
        // `studyButtonLift` above the pill's top edge, so the page must reserve the lift too
        // or the last row can land under the circle (the brief: the last item clears the bar
        // AND the Study button).
        tabBarHeight > 0
            ? tabBarHeight + SFTabBar<SFTab>.studyButtonLift + Spacing.s3
            : Layout.floatingBarClearance
    }

    var body: some View {
        // Every page carries `Layout.floatingBarClearance` as its own bottom padding. The inset below
        // positions the BAR; this protects the CONTENT — the inset alone does not reach inside a page
        // that hosts a NavigationStack, which is how the sign-out button on Home ended up behind the
        // glass with no way to scroll it clear (reported 10 Dec 2026).
        TabView(selection: $selection) {
            SignedInHomeView(container: container)
                .toolbar(.hidden, for: .tabBar)
                .contentMargins(.bottom, contentClearance, for: .scrollContent)
                .sfTopScrollEdge()
                .tag(SFTab.home)
            .id(rootID(.home))

            NavigationStack {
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
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
                .sfTopScrollEdge()
            .tag(SFTab.library)
            .id(rootID(.library))

            NavigationStack {
                CoachHomeView(container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
                .sfTopScrollEdge()
            .tag(SFTab.study)
            .id(rootID(.study))

            NavigationStack {
                ProgressDashboardView(
                    materials: container.materials,
                    decks: container.decks,
                    quizzes: container.quizzes,
                    studyPlans: container.studyPlans,
                    profile: container.profile
                )
                // F14: the Progress tab owns the `progress` destination — `notificationDestinations`
                // has to sit INSIDE the stack, because that is where `navigationDestination` lives.
                .notificationDestinations(
                    route: container.notificationRoute,
                    container: container,
                    tab: .progress
                )
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
                .sfTopScrollEdge()
            .tag(SFTab.progress)
            .id(rootID(.progress))

            NavigationStack {
                ProfileView(container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
                .sfTopScrollEdge()
            .tag(SFTab.profile)
            .id(rootID(.profile))
        }
        // The bar floats over the content instead of shortening it: scrolling content passes
        // beneath the glass, which is what makes the material read as glass. `spacing: 0`
        // keeps the bar's own padding as the only gap.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // The bar carries its OWN permanent backdrop now (`SFBottomBarBackdrop` inside
            // SFTabBar): a material and a ~100 pt fade behind the whole bar, extending above the
            // pill to sit behind the raised Study button, independent of scroll offset. It is
            // part of the component, so any screen that uses the bar gets it.
            SFTabBar(selection: $selection, onStudyShortcut: handleStudyShortcut, onReselect: { reselected($0) })
        }
        // The bar measures itself; the pages reserve that height. Until the first layout the
        // height is unknown, so `contentClearance` falls back to the token — never to zero, which
        // was the original bug: a bottom row with nothing reserved beneath it.
        .onPreferenceChange(TabBarHeightPreferenceKey.self) { tabBarHeight = $0 }
        .environment(\.floatingBarClearance, contentClearance)
        .tint(ColorTokens.primary)
        // F14: a tapped notification names a destination, and only the tab that owns that screen
        // can push it (each root has its own stack). So the shell does the one thing only it can
        // do — move to that tab — and the root there takes the route (`notificationDestinations`).
        // Without this a tap on a `flashcards` banner while the student was on Profile would sit
        // pending for a visit to Home that might never come.
        .onChange(of: container.notificationRoute.pending, initial: true) { _, pending in
            guard let pending else { return }
            let owner = pending.owningTab
            if selection != owner { selection = owner }
        }
        .onAppear {
            // `onChange` does not fire for a route that was already set when the shell mounted —
            // e.g. a tap that launched the app. Take it once on appearing, too.
            if let pending = container.notificationRoute.pending {
                selection = pending.owningTab
            }
        }
    }
}

// MARK: - Previews

#Preview("Signed in: student spine") {
    SignedInShellView(container: .previewing())
}
