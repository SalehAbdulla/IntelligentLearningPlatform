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

    /// One navigation path per tab, so tapping the CURRENT tab in the bar can pop its stack back
    /// to the root (the `onReselect` contract `SFTabBar` documents). Without these the stacks
    /// were implicit and tapping Profile while inside a pushed Profile screen did nothing.
    @State private var libraryPath = NavigationPath()
    @State private var studyPath = NavigationPath()
    @State private var progressPath = NavigationPath()
    @State private var profilePath = NavigationPath()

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
    /// plus a gutter, not a number chosen by eye: an earlier fix reserved a flat 24 pt, which was
    /// smaller than the bar and left the sign-out button just as unreachable as before. The
    /// measured height covers the pill only, and the raised Study button floats
    /// `studyButtonLift` above it, so the page reserves the lift as well.
    private var contentClearance: CGFloat {
        tabBarHeight > 0
            ? tabBarHeight + SFTabBar<SFTab>.studyButtonLift + Spacing.s3
            : Layout.floatingBarClearance
    }

    var body: some View {
        TabView(selection: $selection) {
            // The Home tab is role-aware: a student gets the student home, an ADMIN gets the
            // admin dashboard (K01) inside the same five-tab spine. The admin was on this spine
            // before `RoleShellView` moved admin to a card shell (DARK_109); putting the bar
            // back with the dashboard as its home tab is what the admin demo had, and it is
            // what Shahad's F12 screens assume — every one of them ends in
            // `AdminBottomClearance()`, which only makes sense under the floating bar.
            if container.session?.role == .admin {
                NavigationStack {
                    AdminDashboardView(container: container)
                        .notificationDestinationsAny(
                            route: container.notificationRoute,
                            container: container
                        )
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                SFNotificationBell(
                                    destination: AnyView(NotificationsInboxView(container: container)),
                                    badge: container.notificationBadge
                                )
                            }
                            ToolbarItem(placement: .topBarTrailing) {
                                NavigationLink {
                                    ProfileView(container: container)
                                } label: {
                                    Image(systemName: "person.crop.circle")
                                }
                                .accessibilityLabel(L10n.profileViewTitle.string)
                            }
                        }
                        .sfTopScrollEdge()
                }
                .toolbar(.hidden, for: .tabBar)
                .contentMargins(.bottom, contentClearance, for: .scrollContent)
                .tag(SFTab.home)
            } else {
                SignedInHomeView(container: container)
                    .toolbar(.hidden, for: .tabBar)
                    .contentMargins(.bottom, contentClearance, for: .scrollContent)
                    .sfTopScrollEdge()
                    .tag(SFTab.home)
            }

            NavigationStack(path: $libraryPath) {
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
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(SFTab.library)

            NavigationStack(path: $studyPath) {
                CoachHomeView(container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(SFTab.study)

            NavigationStack(path: $progressPath) {
                ProgressDashboardView(
                    materials: container.materials,
                    decks: container.decks,
                    quizzes: container.quizzes,
                    studyPlans: container.studyPlans,
                    profile: container.profile,
                    // The summary store is what lets the "Your contributions" panel list saved
                    // summaries beside decks and quiz attempts.
                    summaries: container.summaries,
                    // And the coach conversations back the Study tools card's Study companion row.
                    coach: container.coach
                )
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(SFTab.progress)

            NavigationStack(path: $profilePath) {
                ProfileView(container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(SFTab.profile)
        }
        // The bar floats over the content instead of shortening it: scrolling content passes
        // beneath the glass, which is what makes the material read as glass. `spacing: 0`
        // keeps the bar's own padding as the only gap.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            SFTabBar(selection: $selection, onReselect: { tab in
                // Tapping the CURRENT tab returns to its root — the contract `SFTabBar`
                // documents. Without it the pushed screen (e.g. Send a notification from
                // Profile) stayed up and the tap looked ignored.
                switch tab {
                case .library: libraryPath = NavigationPath()
                case .study: studyPath = NavigationPath()
                case .progress: progressPath = NavigationPath()
                case .profile: profilePath = NavigationPath()
                default: break
                }
            })
        }
        // The bar measures itself and the pages reserve that height. Until the first layout the
        // height is unknown, so `contentClearance` falls back to the token, never to zero, which
        // was the original bug: a bottom row with nothing reserved beneath it.
        .onPreferenceChange(TabBarHeightPreferenceKey.self) { tabBarHeight = $0 }
        .environment(\.floatingBarClearance, contentClearance)
        .tint(ColorTokens.primary)
    }
}

// MARK: - Previews

#Preview("Signed in: student spine") {
    SignedInShellView(container: .previewing())
}
