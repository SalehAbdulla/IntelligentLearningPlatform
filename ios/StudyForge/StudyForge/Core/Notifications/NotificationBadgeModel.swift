//
//  NotificationBadgeModel.swift
//  StudyForge
//
//  F14 — ONE unread count for every bell in the app.
//
//  WHY A SHARED MODEL AND NOT A @State INT PER SCREEN
//  --------------------------------------------------
//  Home's bell, the tutor's and the admin's bells and the inbox's "mark all read" all answer
//  the same question — "how many unread notifications are there?" — and the honest answer is
//  the store, not a copy each screen happens to be holding. Before this, Home read the store
//  once in its `.task` and the count went stale the moment the student marked a row read in
//  the inbox, so the bell could say 3 while the inbox was empty. A single observable model,
//  owned by the container, is what makes "the badge drops to 0 and stays" true wherever the
//  change happened.
//
//  WHY IT IS @MainActor @Observable
//  --------------------------------
//  Every reader is a SwiftUI view (main-actor bound), and `@Observable` gives them observation
//  for free — a bell shows `model.unread` and redraws when `refresh()` writes it. Calls that
//  mutate the store (`markRead`, `markAllRead`, `delete`) call `refresh()` afterwards, so the
//  one place that knows the row changed is the one place that fixes the number.
//

import Foundation

@MainActor
@Observable
final class NotificationBadgeModel {

    /// How many unread notifications the store holds right now, or `nil` before it has answered.
    ///
    /// `nil` until the first read so a bell is never badged with an invented zero — the same rule
    /// the streak pill and the due tiles follow.
    private(set) var unread: Int?

    /// Mirrors the count onto the app icon, so the icon and the bell cannot disagree.
    private let badge: any AppBadgeWriting

    private let store: any NotificationStore

    init(store: any NotificationStore, badge: any AppBadgeWriting = NoAppBadge()) {
        self.store = store
        self.badge = badge
    }

    /// Re-reads the store and updates the count (and the app-icon badge) from it.
    ///
    /// Uses `unreadCount()`, not `all().filter`: `all()` is a PAGE in Firestore (100), so a
    /// filtered page count capped the bell at 100. `unreadCount()` is the store's own count
    /// (a server aggregate in Firestore), correct past the page.
    ///
    /// A store failure leaves the last known count alone rather than showing zero: "we could not
    /// read the inbox" is not "there is nothing waiting".
    func refresh() async {
        guard let count = try? await store.unreadCount() else { return }
        unread = count
        await badge.setBadge(count)
    }

    /// The count as views draw it — zero when the store has not answered yet.
    var displayCount: Int { unread ?? 0 }

    /// Whether there is anything to badge at all.
    var hasUnread: Bool { displayCount > 0 }
}
