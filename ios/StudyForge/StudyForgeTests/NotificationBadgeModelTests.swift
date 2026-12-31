//
//  NotificationBadgeModelTests.swift
//  StudyForgeTests
//
//  F14-b — one unread count for every bell, and the icon that mirrors it.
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
        #expect(icon.latest == 2)
    }

    @Test("A container given a badge model keeps THAT one — the live wiring can't be silently dropped")
    func containerKeepsInjectedBadge() async throws {
        // `AppContainer.live` builds a `NotificationBadgeModel` with `SystemAppBadge` so the
        // app-icon count mirrors the bell from anywhere (not just the inbox). A test can't
        // reach `live()` because Firebase is not configured in a test host, so this pins the
        // half that makes that wiring possible: an explicitly injected model survives init.
        let store = InMemoryNotificationStore()
        try await store.add(notification("A", isRead: false))
        let icon = RecordingBadge()
        let badge = NotificationBadgeModel(store: store, badge: icon)

        let container = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedOut, latency: .zero),
            profile: MockProfileService(latency: .zero),
            notificationBadge: badge,
            notifications: store
        )

        #expect(container.notificationBadge === badge)
        await container.notificationBadge.refresh()
        #expect(icon.latest == 1, "the injected model is the one that wrote the icon")
    }
}
