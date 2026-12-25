//
//  NotificationBadgeModelTests.swift
//  StudyForgeTests
//
//  F14-b — one unread count for every bell.
//
//  The failure these guard: Home's bell, the tutor's bell, the admin's bell and the inbox each
//  reading their own copy of the count, so marking a row read in the inbox leaves the bell saying
//  "3 unread" above an empty inbox. One shared model is what makes "the badge drops to 0 and
//  stays" true wherever the change happened.
//

import Foundation
import Synchronization
import Testing
@testable import StudyForge

@Suite("F14 shared badge")
@MainActor
struct NotificationBadgeModelTests {

    /// Records every count written to the app icon, so the mirror is checked not assumed.
    private final class RecordingBadge: AppBadgeWriting, @unchecked Sendable {
        private let counts = Mutex<[Int]>([])
        var latest: Int? { counts.withLock { $0.last } }
        func setBadge(_ count: Int) async { counts.withLock { $0.append(count) } }
    }

    private func notification(_ title: String, isRead: Bool) -> StudyNotification {
        StudyNotification(kind: .studyReminder, title: title, body: "Body", isRead: isRead)
    }

    @Test("A fresh model has no count until the store is read — never an invented zero")
    func unreadIsNilBeforeRefresh() {
        let store = InMemoryNotificationStore()
        let model = NotificationBadgeModel(store: store)
        #expect(model.unread == nil)
        #expect(model.displayCount == 0)
        #expect(model.hasUnread == false)
    }

    @Test("Refreshing reads the unread rows and mirrors the count to the app icon")
    func refreshReadsUnreadAndMirrors() async throws {
        let store = InMemoryNotificationStore()
        try await store.add(notification("A", isRead: false))
        try await store.add(notification("B", isRead: false))
        try await store.add(notification("C", isRead: true))
        let icon = RecordingBadge()
        let model = NotificationBadgeModel(store: store, badge: icon)

        await model.refresh()

        #expect(model.unread == 2)
        #expect(model.hasUnread)
        #expect(icon.latest == 2)
    }

    @Test("Marking a row read in the inbox drops the shared count — the bell cannot disagree")
    func inboxMarkReadDropsSharedCount() async throws {
        let store = InMemoryNotificationStore()
        let first = notification("A", isRead: false)
        try await store.add(first)
        try await store.add(notification("B", isRead: false))
        let model = NotificationBadgeModel(store: store)
        let inbox = NotificationsInboxViewModel(
            store: store,
            plans: InMemoryStudyPlanStore(),
            sharedBadge: model
        )

        await inbox.load()
        #expect(model.unread == 2)

        await inbox.markRead(first)
        #expect(inbox.unreadCount == 1)
        #expect(model.unread == 1)
    }

    @Test("Mark all read takes the shared count to 0 and it stays there")
    func markAllReadClearsSharedCount() async throws {
        let store = InMemoryNotificationStore()
        try await store.add(notification("A", isRead: false))
        try await store.add(notification("B", isRead: false))
        let model = NotificationBadgeModel(store: store)
        let inbox = NotificationsInboxViewModel(
            store: store,
            plans: InMemoryStudyPlanStore(),
            sharedBadge: model
        )
        await inbox.load()

        await inbox.markAllRead()

        #expect(model.unread == 0)
        #expect(model.hasUnread == false)
        await model.refresh()
        #expect(model.unread == 0)
    }

    @Test("A store that fails leaves the last count alone rather than showing zero")
    func failedRefreshKeepsLastCount() async throws {
        let store = InMemoryNotificationStore()
        try await store.add(notification("A", isRead: false))
        let model = NotificationBadgeModel(store: store)
        await model.refresh()
        #expect(model.unread == 1)

        await store.forceFailure(.storageFailed)
        await model.refresh()

        // "We could not read the inbox" is not "there is nothing waiting".
        #expect(model.unread == 1)
    }

    @Test("The container hands out the same badge model the inbox writes to")
    func containerSharesOneModel() async throws {
        let store = InMemoryNotificationStore()
        try await store.add(notification("A", isRead: false))
        let container = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedOut, latency: .zero),
            profile: MockProfileService(latency: .zero),
            notifications: store
        )
        // The container built its own model from the store it was given…
        await container.notificationBadge.refresh()
        #expect(container.notificationBadge.unread == 1)

        // …and the inbox built from the container writes to THAT model.
        let inbox = NotificationsInboxViewModel(
            store: container.notifications,
            plans: container.studyPlans,
            sharedBadge: container.notificationBadge
        )
        await inbox.load()
        await inbox.markAllRead()
        #expect(container.notificationBadge.unread == 0)
    }

    // MARK: The badge past the Firestore page

    @Test("The store's unread count is the number the badge reads, not the capped all() page")
    func storeUnreadCountFeedsTheBadge() async throws {
        let store = InMemoryNotificationStore()
        try await store.add(notification("A", isRead: false))
        try await store.add(notification("B", isRead: false))
        try await store.add(notification("C", isRead: true))

        // The store answers the count directly (the default `unreadCount()` for the local
        // stores; the Firestore store overrides it with a server aggregate so a 100-row
        // `all()` page cannot cap the bell).
        #expect(try await store.unreadCount() == 2)

        let model = NotificationBadgeModel(store: store)
        await model.refresh()
        #expect(model.unread == 2)
    }

    @Test("A failing unreadCount leaves the badge at its last count — not zero")
    func storeUnreadCountFailureKeepsLastValue() async throws {
        let store = InMemoryNotificationStore()
        try await store.add(notification("A", isRead: false))
        let model = NotificationBadgeModel(store: store)
        await model.refresh()
        #expect(model.unread == 1)

        await store.forceFailure(.storageFailed)
        await model.refresh()
        #expect(model.unread == 1)
    }
}
