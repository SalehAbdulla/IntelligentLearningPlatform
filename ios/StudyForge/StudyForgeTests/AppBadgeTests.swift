//
//  AppBadgeTests.swift
//  StudyForgeTests
//
//  F14 — the number on the app icon must equal the inbox's unread count.
//
//  The failure this guards against is a second tally drifting from the screen: a badge that says 3
//  above an inbox with 1 unread row is worse than no badge at all, because the student learns to
//  distrust both.
//

import Foundation
import Synchronization
import Testing
@testable import StudyForge

@Suite("F14 app badge")
@MainActor
struct AppBadgeTests {

    /// Records every count it is asked to show.
    private final class RecordingBadge: AppBadgeWriting, @unchecked Sendable {
        private let counts = Mutex<[Int]>([])

        var recorded: [Int] { counts.withLock { $0 } }
        var latest: Int? { counts.withLock { $0.last } }

        func setBadge(_ count: Int) async {
            counts.withLock { $0.append(count) }
        }
    }

    private func notification(_ title: String, isRead: Bool) -> StudyNotification {
        StudyNotification(kind: .studyReminder, title: title, body: "Body", isRead: isRead)
    }

    private func machine(
        _ notifications: [StudyNotification],
        badge: RecordingBadge
    ) async -> (NotificationsInboxViewModel, InMemoryNotificationStore) {
        let store = InMemoryNotificationStore()
        for item in notifications { try? await store.add(item) }
        let viewModel = NotificationsInboxViewModel(
            store: store,
            plans: InMemoryStudyPlanStore(),
            badge: badge
        )
        await viewModel.load()
        return (viewModel, store)
    }

    @Test("Opening the inbox mirrors its unread count onto the icon")
    func loadSetsBadge() async {
        let badge = RecordingBadge()
        let (viewModel, _) = await machine(
            [notification("A", isRead: false), notification("B", isRead: false), notification("C", isRead: true)],
            badge: badge
        )

        #expect(viewModel.unreadCount == 2)
        #expect(badge.latest == 2)
    }

    @Test("Reading one row takes the badge down with it")
    func markingReadUpdatesBadge() async {
        let badge = RecordingBadge()
        let (viewModel, _) = await machine(
            [notification("A", isRead: false), notification("B", isRead: false)],
            badge: badge
        )
        #expect(badge.latest == 2)

        guard let first = viewModel.notifications.first else {
            Issue.record("expected a notification to read")
            return
        }
        await viewModel.markRead(first)

        #expect(viewModel.unreadCount == 1)
        #expect(badge.latest == 1)
    }

    @Test("Mark all read clears it")
    func markAllReadClears() async {
        let badge = RecordingBadge()
        let (viewModel, _) = await machine([notification("A", isRead: false)], badge: badge)

        await viewModel.markAllRead()

        #expect(viewModel.unreadCount == 0)
        #expect(badge.latest == 0)
    }

    @Test("An inbox that is already read reports zero, not nothing")
    func readInboxIsZero() async {
        let badge = RecordingBadge()
        _ = await machine([notification("A", isRead: true)], badge: badge)

        // Zero CLEARS the badge; a `nil` would leave yesterday's number on the icon.
        #expect(badge.latest == 0)
    }
}
