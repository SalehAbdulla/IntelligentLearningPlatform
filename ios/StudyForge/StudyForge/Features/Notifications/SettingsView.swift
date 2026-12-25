//
//  SettingsView.swift
//  StudyForge
//
//  B08, `18_Settings_Main_{M1}` (docs/03 §B, P1). The grouped settings hub.
//
//  WHY SOME OF THE DESIGNED ROWS ARE ABSENT
//  ----------------------------------------
//  B08 lists Account · Notifications · Accessibility · Language · AI & Data · Subscription · Sign out.
//  Account, Notifications, Subscription and Sign out have somewhere to go today. The accessibility and
//  language switches belong to the accessibility pass and AI & Data to the admin config (F12); a
//  row that leads nowhere is worse than a row that is not there, so those are recorded here rather than
//  rendered inert.
//
//  WHY IT TAKES THE CONTAINER
//  --------------------------
//  A settings hub is the one screen whose whole job is to reach other screens, and those screens are
//  built from different services. Passing each one individually would make this the most coupled file
//  in the app; passing the container is honest about what a hub is.
//

import SwiftUI

// Accessibility: every row is a labelled `NavigationLink`, and sign-out is a labelled destructive button
// that shows its working state instead of appearing inert.

struct SettingsView: View {

    let container: AppContainer

    /// Whether the B13 Subscription row is drawn — the same rule as the Profile's row
    /// (`ProfileVisibility.showsSubscriptionRow`, D36: students only). Named here so
    /// `SettingsVisibilityTests` can pin THIS screen's gate, not just the shared helper.
    static func showsSubscriptionRow(for role: AppRole?) -> Bool {
        ProfileVisibility.showsSubscriptionRow(for: role)
    }

    var body: some View {
        List {
            Section(L10n.notificationSettingsAccount.string) {
                NavigationLink {
                    ProfileView(container: container)
                } label: {
                    Label(L10n.profileViewTitle.string, systemImage: "person.crop.circle")
                }
            }

            Section(L10n.notificationSettingsTitle.string) {
                // F14-b (revised 25 Dec 2026): "Notifications" opens the notifications themselves.
                // The hub was a detour — Inbox is the destination; Preferences are reached from
                // Profile (and from the Notifications preferences link), reminders via the row below.
                NavigationLink {
                    NotificationsInboxView(container: container)
                } label: {
                    Label(L10n.notificationInboxTitle.string, systemImage: "bell")
                }

                // M03/M04: reminders are set silently 30 minutes before a session, so this row is the
                // only place a student can see what is pending and stop one. Its own row rather than
                // a link inside preferences, because "when will it ring?" is not a preference.
                NavigationLink {
                    ScheduledRemindersView(scheduler: container.studyReminders)
                } label: {
                    Label(L10n.notificationScheduledTitle.string, systemImage: "calendar.badge.clock")
                }
            }

            // B13, the subscription row (F13). It leads to the SAME screen L10 defines, so
            // there is one place where plan, renewal and cancellation are described.
            //
            // D36: the Subscription row is the STUDENT's paywall entry. A tutor is an approved
            // provider and an admin has no plan, so for them the section is not drawn at all —
            // this was the one remaining path to the paywall from the staff Profile.
            if Self.showsSubscriptionRow(for: container.session?.role) {
                Section {
                    NavigationLink {
                        ManageSubscriptionView(container: container)
                    } label: {
                        Label(L10n.subscriptionTitle.string, systemImage: "creditcard")
                    }
                }
            }
        }
        .background(ColorTokens.surface)
        .scrollContentBackground(.hidden)
        .listStyle(.insetGrouped)
        .navigationTitle(L10n.notificationSettingsTitle.string)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Previews

#Preview("B08 Settings") {
    NavigationStack {
        SettingsView(container: .previewing())
    }
}