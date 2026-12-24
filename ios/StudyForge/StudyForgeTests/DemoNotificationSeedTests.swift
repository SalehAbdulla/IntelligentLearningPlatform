//
//  DemoNotificationSeedTests.swift
//  StudyForgeTests
//
//  Opening the inbox after `-seedDemo` showed "Nothing new" — the seed container passed a
//  notifications store that started empty, and the reminder planner folds nothing once the
//  demo plan's sessions (10:00 / 14:00 / 18:00 today) are in the past. This suite pins the
//  fix: the demo notifications are seeded so the inbox shows real rows.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Demo notification seed")
@MainActor
struct DemoNotificationSeedTests {

    @Test("The demo seed notifications are the Busy fixtures the demo inbox expects")
    func busyNotificationsAreThree() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let items = DemoFixtures.busyNotifications(now: now)

        #expect(items.count == 3)
        #expect(items.map(\.kind) == [.studyReminder, .quizDue, .achievement])
        #expect(items.map(\.target) == [.plan, .quiz, .progress])
        #expect(items.filter { !$0.isRead }.count == 2, "two unread, so the badge starts at 2")
    }

    @Test("A container seeded the way -seedDemo seeds one shows the notifications in the inbox")
    func seededContainerShowsThemInTheInbox() async {
        let store = InMemoryNotificationStore(seededWith: DemoFixtures.busyNotifications(now: .now))
        let container = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedIn(.demo(role: .student)), latency: .zero),
            profile: MockProfileService(latency: .zero, seededProfile: .preview),
            materials: InMemoryMaterialStore(seededWith: Material.samples),
            studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
            notifications: store
        )

        let inbox = NotificationsInboxViewModel(
            store: container.notifications,
            plans: container.studyPlans,
            sharedBadge: container.notificationBadge
        )
        await inbox.load()

        #expect(inbox.isEmpty == false)
        #expect(inbox.notifications.count == 3)
        #expect(inbox.unreadCount == 2)
        #expect(container.notificationBadge.unread == 2)
    }
}
