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
        let seeded = DemoFixtures.busyNotifications(now: .now)
        let store = InMemoryNotificationStore(seededWith: seeded)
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
        // The three seeded rows are present whatever the hour. `load()` ALSO folds the plan's
        // upcoming sessions in — 3 more before 10:00, fewer through the day — so the count is
        // asserted as "at least the seed", not an exact number that changes with the clock.
        let ids = Set(inbox.notifications.map(\.id))
        for item in seeded { #expect(ids.contains(item.id), "\(item.id) was seeded but missing") }
        #expect(inbox.notifications.count >= seeded.count)
        // The shared badge agrees with the inbox's own unread count (both from the store).
        #expect(container.notificationBadge.unread == inbox.unreadCount)
    }

    @Test("The staff demo inbox has data — the tutor's bell does not open an empty screen")
    func staffDemoInboxHasData() async {
        let tutor = DemoStaffFixtures.staffNotifications(for: .tutor)
        #expect(tutor.count == 3)
        #expect(tutor.filter { !$0.isRead }.count == 2)
        #expect(DemoStaffFixtures.staffNotifications(for: .admin).count == 2)
        #expect(DemoStaffFixtures.staffNotifications(for: .student).isEmpty)

        let container = AppContainer.demoOfflineStaff(.tutorBusy)
        let inbox = NotificationsInboxViewModel(
            store: container.notifications,
            plans: container.studyPlans,
            sharedBadge: container.notificationBadge,
            quizzes: container.quizzes,
            groups: container.groups,
            materials: container.materials,
            decks: container.decks,
            staffAnnouncements: container.staffAnnouncements,
            recipient: container.session
        )
        await inbox.load()
        #expect(inbox.isEmpty == false)
        #expect(inbox.notifications.count >= 3)
        #expect(inbox.notifications.contains { $0.title == "3 drafts to review" })
    }
}
