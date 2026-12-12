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

    var body: some View {
        TabView(selection: $selection) {
            SignedInHomeView(container: container)
                .toolbar(.hidden, for: .tabBar)
                .tag(SFTab.home)

            NavigationStack {
                MaterialLibraryView(
                    store: container.materials,
                    media: container.media,
                    summaryStore: container.summaries,
                    deckStore: container.decks,
                    router: container.ai,
                    bookmarkStore: container.bookmarks
                )
            }
            .toolbar(.hidden, for: .tabBar)
            .tag(SFTab.library)

            NavigationStack {
                CoachHomeView(container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .tag(SFTab.study)

            NavigationStack {
                ProgressDashboardView(
                    materials: container.materials,
                    decks: container.decks,
                    quizzes: container.quizzes,
                    studyPlans: container.studyPlans,
                    profile: container.profile,
                    // G11/G12. Every one of these was blank before, which is why the weak-spot
                    // controls were hidden, the badge grid had no heading or empty sentence, and no
                    // award was ever written. `userID` is suppressed with no session rather than
                    // writing a badge against an empty id.
                    addToPlanTitle: L10n.progressSubjectAddToPlan.string,
                    makeQuizTitle: L10n.progressSubjectMakeQuiz.string,
                    achievementsTitle: L10n.progressAchievementsTitle.string,
                    achievementsEmptyTitle: L10n.progressAchievementsEmpty.string,
                    achievementStore: container.achievements,
                    userID: container.session?.id
                )
            }
            .toolbar(.hidden, for: .tabBar)
            .tag(SFTab.progress)

            NavigationStack {
                ProfileView(container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .tag(SFTab.profile)
        }
        // The bar floats over the content instead of shortening it: scrolling content passes
        // beneath the glass, which is what makes the material read as glass. `spacing: 0`
        // keeps the bar's own padding as the only gap.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            SFTabBar(selection: $selection)
        }
        .tint(ColorTokens.primary)
    }
}

// MARK: - Previews

#Preview("Signed in: student spine") {
    SignedInShellView(container: .previewing())
}
