//
//  SettingsVisibilityTests.swift
//  StudyForgeTests
//
//  D36 — B08 Settings shows its Subscription row to a STUDENT only. A tutor is an approved
//  provider and an admin has no plan, so the paywall is not reachable from the staff Profile's
//  Settings either. Pins `SettingsView.showsSubscriptionRow`, which delegates to the shared
//  `ProfileVisibility` rule.
//

import Testing
@testable import StudyForge

@Suite("Settings visibility (D36)")
struct SettingsVisibilityTests {

    @Test("A student sees the Subscription row in Settings")
    func studentSeesSubscriptionRow() {
        #expect(SettingsView.showsSubscriptionRow(for: .student))
    }

    @Test("Tutor and admin do not see the Subscription row in Settings",
          arguments: [AppRole.tutor, .admin])
    func staffDoNotSeeSubscriptionRow(_ role: AppRole) {
        #expect(!SettingsView.showsSubscriptionRow(for: role))
    }

    @Test("No session → no Subscription row")
    func noSessionNoRow() {
        #expect(!SettingsView.showsSubscriptionRow(for: nil))
    }

    @Test("Settings agrees with the Profile's Subscription-row rule for every role")
    func settingsMatchesProfileForEveryRole() {
        for role in AppRole.allCases {
            #expect(SettingsView.showsSubscriptionRow(for: role)
                    == ProfileVisibility.showsSubscriptionRow(for: role))
        }
    }
}
