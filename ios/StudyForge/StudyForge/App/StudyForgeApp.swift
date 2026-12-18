// xcode: set sdk=iOS

//
//  StudyForgeApp.swift
//  StudyForge
//
//  App entry point.
//
//  Launch order matters here and is the reason this is not a one-liner:
//    1. Configure Firebase (a real project if the plist is present, otherwise the
//       local emulator in Development).
//    2. Build the dependency container with the services that configuration implies.
//    3. Start observing auth state.
//
//  Step 1 must happen before any other Firebase API is touched, so it is the first
//  thing this struct does.
//

import SwiftUI

@main
struct StudyForgeApp: App {

    /// Dependency container. Every service is protocol-backed and injected, so any
    /// screen can run on mock data with no backend (docs/04-TECH-ARCHITECTURE-COST.md §8).
    ///
    /// DEBUG: `-demoProfile <empty|starter|busy|edge>` swaps the whole container for an in-memory
    /// one built from `DemoFixtures` — the "use demo data (offline)" hatch. It exists because a
    /// real Firebase project's rules refuse the seeded documents, so this is the only way to see a
    /// full profile on a device whose build carries a `GoogleService-Info.plist`.
    @State private var container: AppContainer = {
        #if DEBUG
        // The launch argument wins; otherwise the Development card's staff picker's stored
        // choice is used, so a tap in the picker applies on the next launch without a terminal.
        if let staff = AppContainer.requestedDemoStaffProfile() {
            return AppContainer.demoOfflineStaff(staff)
        }
        if let profile = AppContainer.requestedDemoProfile() {
            return AppContainer.demoOffline(profile)
        }
        if let raw = UserDefaults.standard.string(forKey: SFDevelopmentCard.staffProfileKey),
           let staff = DemoStaffProfile(rawValue: raw) {
            return AppContainer.demoOfflineStaff(staff)
        }
        #endif
        return AppContainer.live(environment: .current)
    }()

    var body: some Scene {
        WindowGroup {
            RootView(container: container)
                // The centre's delegate, before anything can be delivered. Installed here rather
                // than from a screen because a notification can be the reason the app launched —
                // by then every screen's `onAppear` is too late.
                .task {
                    ForegroundNotificationPresenter.shared.install()
                    // F14: pointed at the container's route before anything can be tapped, so a
                    // banner tapped while the app was closed still has somewhere to land.
                    ForegroundNotificationPresenter.shared.attach(route: container.notificationRoute)
                    container.start()
                }
        }
    }
}

