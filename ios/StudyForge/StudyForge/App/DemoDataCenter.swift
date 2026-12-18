//
//  DemoDataCenter.swift
//  StudyForge
//
//  DEBUG-only: owns "which demo profile is active" and tells screens to re-read after a seed or a
//  clear. It holds no data of its own — the seeder writes through the real stores, and the screens
//  read them. This is only the post-it note saying "the library just changed, look again".
//
//  WHY A TOKEN RATHER THAN A RELOAD CALL
//  -------------------------------------
//  The view models keep their own `load()`. Calling it from here would mean handing this object a
//  reference to every screen's view model. A counter they watch in `.task(id:)` does the same job
//  without the coupling: bump it, and any screen already watching re-runs the load it already has.
//

import Foundation
import Observation

#if DEBUG

extension Notification.Name {
    /// Posted after a seed or a clear. Root screens listen for it and re-run their own `load()`,
    /// which is the only thing they need to know about demo data.
    static let studyForgeDemoDataChanged = Notification.Name("studyforge.debug.demoDataChanged")
}

@MainActor
@Observable
final class DemoDataCenter {

    /// The profile currently seeded, or `nil` when nothing demo is active.
    private(set) var activeProfile: DemoProfile?

    /// How many demo-marked items are in the stores right now. Zero when nothing is seeded.
    private(set) var activeCount: Int = 0

    /// Bumped after every seed or clear. Screens `.task(id:)` on it to re-read.
    private(set) var reloadToken: Int = 0

    /// The last thing that happened, for the Developer section's status line.
    private(set) var statusLine: String = "No demo data"

    var isActive: Bool { activeCount > 0 }

    /// Seed `profile` through the container's stores, then tell screens to re-read.
    func seed(_ profile: DemoProfile, in container: AppContainer) async {
        do {
            let result = try await DemoSeeder(container: container).seed(profile)
            activeProfile = profile
            activeCount = await DemoSeeder(container: container).activeCount()
            statusLine = result.message
            reloadToken += 1
            NotificationCenter.default.post(name: .studyForgeDemoDataChanged, object: nil)
        } catch {
            statusLine = "Seed failed: \(error.localizedDescription)"
        }
    }

    /// Remove only the `demo_`-marked items, then tell screens to re-read.
    func clear(in container: AppContainer) async {
        do {
            let result = try await DemoSeeder(container: container).clear()
            activeProfile = nil
            activeCount = await DemoSeeder(container: container).activeCount()
            statusLine = result.message
            reloadToken += 1
            NotificationCenter.default.post(name: .studyForgeDemoDataChanged, object: nil)
        } catch {
            statusLine = "Clear failed: \(error.localizedDescription)"
        }
    }

    /// Recompute the count without changing anything — called when the Developer section opens,
    /// so the "Demo data active" badge tells the truth after a relaunch as well as after a tap.
    func refresh(in container: AppContainer) async {
        activeCount = await DemoSeeder(container: container).activeCount()
        if activeCount == 0 {
            activeProfile = nil
            statusLine = "No demo data"
        }
    }
}

#endif
