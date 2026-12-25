//
//  NotificationsHubView.swift
//  StudyForge
//
//  F14-b — the one place every shell reaches notifications from (docs/03 §M).
//
//  WHY THIS EXISTS
//  ---------------
//  Before this screen the inbox had **one** door — the bell on the student Home — while the
//  Profile's "Notifications" shortcut and the Settings row both opened *preferences*, and the
//  tutor and admin shells had no bell at all. So a tutor could change notification settings but
//  could never open the inbox, and a student who read a banner and tapped through had no list
//  to come back to from Profile. This is the hub those links point at: **Inbox**, **Preferences**
//  and **Scheduled reminders**, one row each, reachable from every shell with the same paths.
//
//  WHY IT TAKES THE CONTAINER
//  --------------------------
//  It is a link table over three screens built from different services (the notification store,
//  the plan store, the authorizer, the scheduler). Passing the container is the same reasoning
//  `SettingsView` records: a hub is the one screen whose whole job is to reach other screens.
//

import SwiftUI

// Accessibility: every row is a labelled `NavigationLink` in a grouped list, so VoiceOver reads
// the destination name and the row is a 44 pt tap like the rest of the app.

struct NotificationsHubView: View {

    let container: AppContainer

    var body: some View {
        List {
            Section(L10n.notificationInboxTitle.string) {
                NavigationLink {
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
                } label: {
                    Label(L10n.notificationInboxTitle.string, systemImage: "tray.full")
                }

                NavigationLink {
                    NotificationPreferencesView(
                        store: container.notifications,
                        authorizer: container.notificationAuthorizer,
                        scheduler: container.notificationScheduler,
                        reconciler: container.reminderReconciler
                    )
                } label: {
                    Label(L10n.notificationSettingsTitle.string, systemImage: "slider.horizontal.3")
                }

                // M03/M04: a reminder is set silently 30 minutes before a session, so this row is
                // the only place to see what is pending and stop one.
                NavigationLink {
                    ScheduledRemindersView(scheduler: container.studyReminders)
                } label: {
                    Label(L10n.notificationScheduledTitle.string, systemImage: "calendar.badge.clock")
                }
            }
        }
        .background(ColorTokens.surface)
        .scrollContentBackground(.hidden)
        .listStyle(.insetGrouped)
        .navigationTitle(L10n.notificationInboxTitle.string)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Previews

#Preview("F14 hub") {
    NavigationStack {
        NotificationsHubView(container: .previewing())
    }
}
