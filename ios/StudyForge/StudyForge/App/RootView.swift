//
//  RootView.swift
//  StudyForge
//
//  The app's routing entry point (docs/03 §5).
//
//  THREE BRANCHES, AND WHY THE FIRST ONE MATTERS
//  --------------------------------------------
//      unknown   -> A01 Splash     (auth has not answered yet)
//      signedOut -> auth flow      (log in / sign up / reset)
//      signedIn  -> role home      (currently the capability read-out)
//
//  Branch one is the one people skip, and skipping it is a real bug. Firebase resolves a
//  persisted session asynchronously, so for a moment the app genuinely does not know
//  whether anyone is signed in. Treating `session == nil` as "signed out" makes a
//  returning student see the log-in screen flash before being bounced to their home,
//  the most common launch defect in Firebase apps. `hasResolvedAuth` is what separates
//  "no" from "not yet", and it is set the first time `AuthState` reports anything other
//  than `.unknown`.
//
//  Sprint S0's development surfaces (design gallery, AI spike) are no longer top-level
//  tabs; they now live behind the signed-in screen in DEBUG. The product path is the auth
//  flow, which is what F01 exists for.
//

import SwiftUI

struct RootView: View {

    let container: AppContainer

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// F14-c / F06-N4 — watched so returning to the foreground re-reconciles the reminders.
    @Environment(\.scenePhase) private var scenePhase

    /// Watches connectivity so M06's banner can appear and disappear. Started once, from the view's
    /// lifetime, because this view lives for as long as the app does.
    @State private var offline = OfflineMonitor()

    /// Mirrors the persisted onboarding flag into view state, so finishing the pager
    /// re-renders immediately. The store is not observable (it is a plain protocol), and
    /// it does not need to be: onboarding happens once, and `onFinish` is the single
    /// moment the value changes.
    @State private var hasCompletedOnboarding: Bool

    /// Set once the student has left the wizard's confirmation screen in this session.
    ///
    /// A session latch, not a persisted flag, and it does two jobs: it stops the wizard
    /// re-opening if the server's answer is momentarily stale right after the student
    /// finishes, and it is what lets the DEBUG `-seedProfileSetup` hatch, which fabricates an
    /// account with no profile, return to the home screen instead of looping.
    @State private var hasCompletedProfileSetup = false

    init(container: AppContainer) {
        self.container = container
        _hasCompletedOnboarding = State(initialValue: container.onboarding.hasCompletedOnboarding)
    }

    /// Whether the profile wizard should be showing in place of the home screen.
    ///
    /// This is the gate, and it asks the SERVER (`container.profileStatus`), because a flag on
    /// the device cannot survive a reinstall or a second device, the two moments a
    /// locally-remembered answer is wrong. Two things override it:
    ///
    ///  · a DEBUG launch argument, so the wizard can be opened for a screenshot or a viva
    ///    without first registering and verifying an empty account:
    ///
    ///        xcrun simctl launch <device> com.studyforge.app -seedProfileSetup
    ///
    ///    with `-profileSetupStep N` to open on a later step. Compiled out of Release, so a
    ///    shipping build can never fabricate a profile-setup state, which matters here,
    ///    because the screen writes to `users/{uid}`.
    ///  · `hasCompletedProfileSetup`, so finishing the wizard stays finished for the session.
    ///
    ///  · **the role**, because this wizard collects a STUDENT's academic profile: university,
    ///    major, year, enrolled courses, learning style, study goals. Sending a tutor or an admin
    ///    through it asks them to describe a course of study they are not on, and then stores that
    ///    answer on an account whose role is not `student`. Observed on a real device on 29 Nov
    ///    2026: signing in as `admin@studyforge.test`, which has no `users/{uid}` document, put the
    ///    admin straight into "Step 1 of 3 - Your studies". The gate is about a student's profile,
    ///    so only a student is gated by it; the role-specific screens that follow are the admin's
    ///    own concern.
    private var showsProfileSetup: Bool {
        if hasCompletedProfileSetup { return false }

        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-seedProfileSetup") { return true }
        #endif

        guard container.session?.role == .student else { return false }
        return container.profileStatus == .incomplete
    }

    var body: some View {
        VStack(spacing: 0) {
            // M06, the offline banner sits above every branch, because the state it describes
            // applies to all of them: local-first means everything already downloaded still works.
            if offline.isOffline {
                SFOfflineBanner(message: L10n.notificationOfflineBanner.string)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            Group {
                // A DEBUG hatch wins over the whole routing chain, and it is checked FIRST on
                // purpose. Placed further down, it only applied once the profile read had answered,
                // and that read can stall on a bad network - which leaves the app on `SplashView`,
                // a black screen, and a demo that looks broken rather than slow (seen 6 Dec 2026).
                #if DEBUG
                if showsDebugComposer, container.hasResolvedAuth {
                    DebugComposerScreen(container: container)
                } else if showsDebugInbox, container.hasResolvedAuth {
                    DebugInboxScreen(container: container)
                } else if showsDebugRecentlyDeleted, container.hasResolvedAuth {
                    DebugRecentlyDeletedScreen(container: container)
                } else if showsDebugBookmarks, container.hasResolvedAuth {
                    DebugBookmarksScreen(container: container)
                } else if showsDebugLibrary, container.hasResolvedAuth {
                    DebugLibraryScreen(container: container)
                } else {
                    productRoot
                }
                #else
                productRoot
                #endif
            }
        }
        .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: offline.isOffline)
        .task { offline.start() }
        // F14-c / F06-N4: returning to the foreground re-reconciles the plan's pending reminders,
        // so a session added or moved on another device (or a quiet-hours change applied elsewhere)
        // is reflected with no plan write here. M3's handover: `sceneBecameActive`.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await container.reminderReconciler.handle(.sceneBecameActive) }
        }
        // A hard swap between two full-screen branches reads as a glitch, so the change is
        // cross-faded. Reduce Motion shortens it rather than removing it, keeping the
        // branch change legible without animating.
        .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: branch)
        .environment(container)
        .environment(\.locale, Locale(identifier: "en"))
        .preferredColorScheme(.dark)
        .tint(ColorTokens.primary)
    }

    /// Everything the app routes to when no DEBUG hatch is in charge.
    ///
    /// Split out of `body` so a hatch can replace the whole chain in one line instead of
    /// duplicating it. The order below is the routing rule itself: splash until auth answers, then
    /// verification, then the student's profile gate, then the shell.
    @ViewBuilder
    private var productRoot: some View {
        if !container.hasResolvedAuth {
            SplashView()
        } else if let session = container.session {
            // Signed in. Verification is checked BEFORE the home screen, because F01's
            // stated goal is to get a VERIFIED user onto a role home, so an
            // unverified session has not finished the feature, it has skipped a step.
            if session.isEmailVerified {
                if showsProfileSetup {
                    // Reaching the wizard honestly means registering, verifying and
                    // filling the form, none of it scriptable here, because there is no
                    // tap automation installed, so `-seedProfileSetup` opens it directly
                    // and `-profileSetupStep` chooses which step, letting B02 or B03 be
                    // reviewed without the steps before them.
                    //
                    // Otherwise the wizard RESUMES: it opens at the first step the stored
                    // profile has not answered, and is seeded with what HAS been answered
                    // so B04 summarises the whole profile rather than this session alone.
                    ProfileSetupFlowView(
                        profile: container.profile,
                        catalogue: container.catalogue,
                        startingAt: debugProfileSetupStep
                            ?? ProfileSetupStep.resumePoint(for: container.storedProfile),
                        answers: ProfileSetupAnswers(stored: container.storedProfile)
                    ) {
                        // B04 (the confirmation screen) is what calls this, so the wizard
                        // ends when the STUDENT dismisses the summary rather than the
                        // instant the last field saves. Latch it for this session AND ask
                        // the server again, so the NEXT launch knows without being told.
                        hasCompletedProfileSetup = true
                        Task { await container.resolveProfile() }
                    }
                } else if container.profileStatus.isResolved || hasCompletedProfileSetup {
                    // The signed-in product path, and the ONE place that decides which
                    // navigation shape the account gets. A student lands on the five-tab spine;
                    // a tutor or an admin lands on their own card-based dashboard, because
                    // docs/03 §5 measured no tab bar on DARK_99 or DARK_109. `RootView` keeps
                    // deciding WHEN somebody may see their home — the role decides WHAT that
                    // home is, and that decision lives in `RoleShellView`.
                    RoleShellView(container: container)
                } else {
                    // Signed in and verified, but the profile read has not answered yet.
                    // The home screen would flash at a student who is about to be asked to
                    // build a profile, and the wizard would do the reverse; the splash is
                    // the honest wait, exactly as it is while auth resolves.
                    SplashView()
                }
            } else {
                // `session.email`, NOT `displayName`, this is the address the link was
                // sent to, and showing a name here both reads wrong and hides the
                // mistyped address that is the most common reason the email never
                // arrives. A screenshot caught this; the unit tests could not, because
                // they build the view model directly and never exercise this line.
                EmailVerificationView(auth: container.auth, email: session.email)
            }
        } else if !hasCompletedOnboarding {
            // Onboarding sits BEFORE sign-in on purpose. It has to explain what the
            // app is and what happens to your files before asking for an email
            // address, otherwise the privacy claim arrives after the commitment.
            OnboardingView(
                store: container.onboarding,
                startingPage: debugStartingPage,
                onFinish: { hasCompletedOnboarding = true }
            )
        } else {
            AuthFlowView(container: container)
        }
    }

    /// Which branch should be showing. Derived rather than stored, so there is exactly one
    /// source of truth for what RootView renders.
    ///
    /// The numbers are animation identities, not the render order: the cross-fade below fires
    /// only when this changes, so every distinct screen needs its own value. The profile gate
    /// adds two, the wizard, and the splash shown while the profile read is in flight.
    private var branch: Int {
        if !container.hasResolvedAuth { return 0 }
        guard let session = container.session else {
            return hasCompletedOnboarding ? 2 : 4
        }
        if !session.isEmailVerified { return 1 }
        if showsProfileSetup { return 5 }
        return (container.profileStatus.isResolved || hasCompletedProfileSetup) ? 3 : 6
    }

    /// DEBUG-only: which step `-seedProfileSetup` should open on.
    ///
    ///     xcrun simctl launch <device> com.studyforge.app -seedProfileSetup -profileSetupStep 2
    ///
    /// 1-based, for the same reason `-onboardingPage` is: whoever types it is reading step
    /// numbers off a design. It exists because there is no tap automation in this
    /// environment, so reaching step 2 by hand would mean filling in step 1 and tapping
    /// Continue first, which is exactly the thing that cannot be scripted. Compiled out of
    /// Release, like the other two hatches, and it cannot skip the wizard: it only chooses
    /// which step is shown first.
    private var debugProfileSetupStep: ProfileSetupStep? {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let flag = arguments.firstIndex(of: "-profileSetupStep"),
           arguments.index(after: flag) < arguments.endIndex,
           let humanNumber = Int(arguments[arguments.index(after: flag)]),
           let step = ProfileSetupStep(rawValue: humanNumber - 1) {
            return step
        }
        #endif
        return nil
    }

    /// DEBUG-only: opens the onboarding pager on a given slide.
    ///
    ///     xcrun simctl launch <device> com.studyforge.app -onboardingPage 2
    ///
    /// Exists so a slide can be demonstrated or screenshotted without swiping, useful for
    /// a viva, and for checking a specific slide at AX5 without walking the whole flow. Compiled out of Release entirely, and it cannot skip onboarding: it only
    /// chooses which slide is shown first.
    private var debugStartingPage: OnboardingPage {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let flag = arguments.firstIndex(of: "-onboardingPage"),
           arguments.index(after: flag) < arguments.endIndex,
           let humanNumber = Int(arguments[arguments.index(after: flag)]),
           // 1-based, because the person typing it is reading slide numbers off a design.
           let page = OnboardingPage(rawValue: humanNumber - 1) {
            return page
        }
        #endif
        return .valueProp
    }

    /// DEBUG-only: opens the library (F02's C08) straight from launch.
    ///
    ///     xcrun simctl launch <device> com.studyforge.app -openLibrary
    ///
    /// Same reason as `-openBookmarks`: this environment has no tap automation, so a screenshot of
    /// the library — the one screen that shows the cloud badge — is otherwise unreachable. It only
    /// chooses which screen a signed-in session lands on, and it is compiled out of Release.
    private var showsDebugLibrary: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-openLibrary")
        #else
        return false
        #endif
    }

    /// DEBUG-only: opens the bookmark collections screen (F10, M4's lane) straight from launch.
    ///
    ///     xcrun simctl launch <device> com.studyforge.app -openBookmarks
    ///
    /// The same reason `-seedProfileSetup` exists: this environment has **no tap automation**, so
    /// a screen that sits behind three taps on Home cannot be demonstrated or screenshotted here
    /// at all. It is the difference between M4's sprint being presentable and being absent.
    ///
    /// It only chooses WHICH screen the signed-in session lands on. It cannot skip sign-in, so it
    /// can never fabricate a session, and it is compiled out of Release like every other hatch.
    private var showsDebugBookmarks: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-openBookmarks")
        #else
        return false
        #endif
    }

    /// DEBUG-only: opens the F14-g staff notification composer straight from launch.
    ///
    ///     xcrun simctl launch <device> com.studyforge.app -demoStaffProfile tutorBusy -openComposer
    ///
    /// Same reason as `-openLibrary`: no tap automation here, and the composer sits behind
    /// Profile → Send a notification. Only chooses the screen; compiled out of Release.
    private var showsDebugComposer: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-openComposer")
        #else
        return false
        #endif
    }

    /// DEBUG-only: opens the notifications inbox straight from launch (no tap automation here),
    /// so the inbox with a delivered staff announcement can be screenshotted.
    private var showsDebugInbox: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-openInbox")
        #else
        return false
        #endif
    }

    /// DEBUG-only: opens Recently deleted (F02-g's 14-day recycle bin) straight from launch.
    ///
    ///     xcrun simctl launch <device> com.studyforge.app -openRecentlyDeleted
    ///
    /// Same reason as `-openInbox`: no tap automation here, and the bin sits behind Profile.
    /// It only chooses the screen for a signed-in session; compiled out of Release.
    private var showsDebugRecentlyDeleted: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-openRecentlyDeleted")
        #else
        return false
        #endif
    }
}

// MARK: - DEBUG: library launcher

#if DEBUG
/// Opens F02's library (C08) on launch, so the cloud badge can be captured without taps.
///
/// Unlike the bookmark launcher this seeds nothing: the library reads the real
/// `FirestoreMaterialStore`, so whatever the account actually holds is what the screenshot shows.
/// A seeded screenshot would prove nothing about the screen's data path.
private struct DebugLibraryScreen: View {

    let container: AppContainer

    var body: some View {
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
                covers: container.materialCovers
            )
        }
        .background(ColorTokens.surface)
    }
}

/// Opens F02-g's **Recently deleted** bin on launch, so the 14-day bin can be screenshotted
/// without taps (it sits behind Profile).
private struct DebugRecentlyDeletedScreen: View {

    let container: AppContainer

    var body: some View {
        NavigationStack {
            RecentlyDeletedView(
                store: container.materials,
                covers: container.materialCovers
            )
        }
        .background(ColorTokens.surface)
    }
}
#endif

// MARK: - DEBUG: F14-g staff composer launcher

#if DEBUG
/// Opens the F14-g staff composer (Profile → Send a notification) on launch, so its screenshot
/// can be captured without taps.
private struct DebugComposerScreen: View {

    let container: AppContainer

    var body: some View {
        NavigationStack {
            StaffAnnouncementComposerView(
                viewModel: StaffAnnouncementComposerViewModel(
                    store: container.staffAnnouncements,
                    directory: container.adminDirectory,
                    groupStore: container.groups,
                    senderRole: container.session?.role ?? .tutor,
                    senderName: container.session?.displayName ?? ""
                )
            )
        }
        .background(ColorTokens.surface)
    }
}

/// Opens the notifications inbox on launch (the screen the bell opens), so the delivered staff
/// announcement can be screenshotted without taps.
private struct DebugInboxScreen: View {

    let container: AppContainer

    var body: some View {
        NavigationStack {
            NotificationsInboxView(
                store: container.notifications,
                plans: container.studyPlans,
                destination: { AnyView(NotificationTargetView(target: $0, container: container)) },
                sharedBadge: container.notificationBadge,
                quizzes: container.quizzes,
                groups: container.groups,
                materials: container.materials,
                decks: container.decks,
                staffAnnouncements: container.staffAnnouncements,
                recipient: container.session
            )
        }
        .background(ColorTokens.surface)
    }
}
#endif

// MARK: - DEBUG: bookmark collections launcher

#if DEBUG
/// Opens F10's collection screen (I15/I18) on launch, with enough stored data to show.
///
/// WHY IT SEEDS THROUGH THE STORE
/// -----------------------------
/// The seeds go through `container.bookmarks`, the same `BookmarkStore` the screen reads, rather
/// than into a mock. So what the room sees is a real write to `collections` and `bookmarks` in the
/// live project, by the signed-in account, and the badge counts on I15 are computed from documents
/// that are really there. A mock would show a screen; this shows the feature.
///
/// It only seeds when the account has no collections, so a second launch does not pile up copies,
/// and anything created in the app afterwards is untouched.
private struct DebugBookmarksScreen: View {

    let container: AppContainer

    var body: some View {
        NavigationStack {
            CollectionListView(
                store: container.bookmarks,
                materials: container.materials,
                media: container.media,
                summaries: container.summaries,
                decks: container.decks,
                router: container.ai
            )
        }
        .background(ColorTokens.surface)
        .task { await seedIfEmpty() }
    }

    /// Two collections covering every `BookmarkKind` the badge and the source icons can show, so
    /// I15's offline badge and I16's type icons are both visible in one screenshot.
    private static var seeds: [BookmarkCollection] {
        [
            BookmarkCollection(
                name: "Exam revision",
                bookmarks: [
                    Bookmark(
                        kind: .material,
                        referenceId: "seed-material-unix",
                        title: "A Brief History of Unix",
                        savedOffline: true
                    ),
                    Bookmark(
                        kind: .deck,
                        referenceId: "seed-deck-unix",
                        title: "Unix: key dates",
                        savedOffline: true
                    ),
                ]
            ),
            BookmarkCollection(
                name: "Read later",
                bookmarks: [
                    Bookmark(
                        kind: .summary,
                        referenceId: "seed-summary-unix",
                        title: "Summary: Unix family tree"
                    ),
                    Bookmark(
                        kind: .quiz,
                        referenceId: "seed-quiz-unix",
                        title: "Quiz: Unix commands"
                    ),
                ]
            ),
        ]
    }

    private func seedIfEmpty() async {
        // A store failure is NOT dressed up as an empty account: if the read throws, the screen is
        // still shown and shows the same error the student would get, because hiding it would make
        // this launcher lie about the feature's error state.
        do {
            let existing = try await container.bookmarks.all()
            if existing.isEmpty {
                for seed in Self.seeds {
                    try await container.bookmarks.add(seed)
                }
            }
        } catch {
            // Left to the screen: it renders `AppError.from(error)`, which is the message a
            // student would see, so a failure here is visible rather than swallowed.
        }
    }
}
#endif

// MARK: - Previews

#Preview("Root: unresolved (splash)") {
    // `.unknown` never resolves here because nothing calls `start()`, which is exactly the
    // launch moment this preview documents.
    RootView(
        container: AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .unknown, latency: .zero),
            profile: MockProfileService(latency: .zero),
            onboarding: InMemoryOnboardingStore()
        )
    )
}

#Preview("Root: signed out, onboarding first") {
    RootView(container: .previewing(session: nil, hasCompletedOnboarding: false))
}

#Preview("Root: signed out, onboarding done") {
    RootView(container: .previewing(session: nil, hasCompletedOnboarding: true))
}

#Preview("Root: signed in, verified") {
    // `.preview` carries `isEmailVerified: true` and the preview container seeds a COMPLETE
    // profile, so this lands on the home screen after passing the gate.
    RootView(container: .previewing())
}

#Preview("Root: signed in, profile incomplete (B01)") {
    // The gate: a verified student with no complete profile is sent to the wizard rather than
    // the home screen. Only a preview can reach this by asking, which is the point, the
    // honest route is to register and verify a real account.
    RootView(container: .previewing(profileStatus: .incomplete))
}

#Preview("Root: signed in, NOT verified (A06)") {
    // The branch that enforces F01's goal: a signed-in but unverified user must not reach
    // the home screen. Without a preview for it the routing rule is invisible in the
    // canvas, and a regression that let them through would look like nothing had changed.
    RootView(
        container: .previewing(
            session: UserSession(
                id: "uid_new",
                displayName: "New Student",
                role: .student,
                plan: .free,
                groupIds: [],
                email: "new@studyforge.test",
                isEmailVerified: false
            )
        )
    )
}

