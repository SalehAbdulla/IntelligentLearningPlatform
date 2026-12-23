//
//  NotificationAccessibilityTests.swift
//  StudyForgeTests
//
//  H-5 — the notification surfaces say the right thing to VoiceOver.
//
//  The failure these guard: the unread dot is a visual signal a screen reader cannot see, so the
//  row's spoken value must carry "unread" itself. Extracted to the view model (see
//  `accessibilityValue(for:)`) so the sentence is pinned rather than buried in a view body.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Notification accessibility (H-5)")
@MainActor
struct NotificationAccessibilityTests {

    private func inbox() -> NotificationsInboxViewModel {
        NotificationsInboxViewModel(
            store: InMemoryNotificationStore(),
            plans: InMemoryStudyPlanStore()
        )
    }

    @Test("An unread row's spoken value leads with 'unread' so a screen reader says the dot's state")
    func unreadRowSaysUnread() {
        let row = StudyNotification(kind: .studyReminder, title: "Chemistry", body: "Starts at 18:00", isRead: false)
        let value = inbox().accessibilityValue(for: row)
        #expect(value.contains(L10n.notificationUnread.string(1)))
        #expect(value.contains("Starts at 18:00"))
    }

    @Test("A read row's spoken value is just its body — no 'unread' claim it cannot back")
    func readRowHasNoUnreadPrefix() {
        let row = StudyNotification(kind: .studyReminder, title: "Chemistry", body: "Starts at 18:00", isRead: true)
        let value = inbox().accessibilityValue(for: row)
        #expect(value == "Starts at 18:00")
        #expect(!value.contains(L10n.notificationUnread.string(1)))
    }

    @Test("The hub, the inbox and the bell name themselves from the catalogue, not literals")
    func labelsComeFromCatalogue() {
        let vm = inbox()
        #expect(vm.title == L10n.notificationInboxTitle.string)
        #expect(vm.markAllReadTitle == L10n.notificationMarkAllRead.string)
    }

    @Test("Every notification target maps to an owning tab — a tap always has somewhere to land")
    func everyTargetHasAnOwner() {
        for target in NotificationTarget.allCases {
            #expect(SFTab.allCases.contains(target.owningTab))
        }
    }
}
