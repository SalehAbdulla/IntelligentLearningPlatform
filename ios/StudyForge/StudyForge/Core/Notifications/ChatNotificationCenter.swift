//
//  ChatNotificationCenter.swift
//  StudyForge
//
//  F14 × F09 — watches the group store and turns NEW chat messages into notifications,
//  unless the student is already reading that chat.
//
//  WHY A POLL AND NOT A SOCKET
//  ---------------------------
//  The group store is local-first (a file today, Firestore behind `MirroredGroupStore`); there is
//  no push/socket in this build. A low-frequency poll is the honest mechanism: it reads the same
//  `GroupStore` every screen reads, runs the pure `ChatNotificationPlanner`, and is idempotent
//  because a message's key is remembered once it has been notified. When a realtime source lands,
//  it calls `check()` on arrival and the poll can go — the planner and the centre do not change.
//
//  WHAT IT DOES ON EACH TICK
//  -------------------------
//    1. read the groups and the student's notification preferences;
//    2. ask the planner which messages deserve a notification (not mine, not the chat on screen,
//       not a system line, not already notified, groupActivity enabled);
//    3. for each: add the row to the inbox, deliver the banner, remember the key;
//    4. refresh the bell's badge so the number moves without opening the inbox.
//
//  WHY IT REMEMBERS KEYS ACROSS LAUNCHES
//  -------------------------------------
//  The inbox row itself is idempotent (`notifications.add` replaces by id), but the BANNER is a
//  side effect and would fire again on every launch if "already notified" were only in memory.
//

import Foundation

@MainActor
@Observable
final class ChatNotificationCenter {

    /// How often the store is re-read. A chat message is not urgent to the second, and the poll
    /// touches a local file; 4 s is fast enough to feel live and slow enough to cost nothing.
    static let pollInterval: TimeInterval = 4

    private let groups: any GroupStore
    private let notifications: any NotificationStore
    private let scheduler: any NotificationScheduler
    private let presence: ChatPresence
    private let badge: NotificationBadgeModel?
    private let viewerName: () -> String

    /// Message keys already notified. Persisted so a relaunch does not re-banner old messages.
    private let notifiedStore: ChatNotifiedStore

    private var task: Task<Void, Never>?

    init(
        groups: any GroupStore,
        notifications: any NotificationStore,
        scheduler: any NotificationScheduler,
        presence: ChatPresence,
        badge: NotificationBadgeModel? = nil,
        viewerName: @escaping () -> String,
        notifiedStore: ChatNotifiedStore = ChatNotifiedStore()
    ) {
        self.groups = groups
        self.notifications = notifications
        self.scheduler = scheduler
        self.presence = presence
        self.badge = badge
        self.viewerName = viewerName
        self.notifiedStore = notifiedStore
    }

    /// Starts the poll. Calling twice is a no-op, so a view's `.task` and the container's launch
    /// cannot end up with two timers.
    func start() {
        guard task == nil else { return }
        task = Task { [weak self] in
            while !Task.isCancelled {
                await self?.check()
                try? await Task.sleep(for: .seconds(Self.pollInterval))
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    /// One pass over the store. Public so a test (and a future push handler) can drive it,
    /// and so the shell can call it on foreground without waiting for the timer.
    func check() async {
        guard let groupList = try? await groups.all() else { return }
        guard let preferences = try? await notifications.preferences() else { return }

        let notified = notifiedStore.keys
        let events = ChatNotificationPlanner.events(
            groups: groupList,
            viewerName: viewerName(),
            activeChatGroupID: presence.activeChatGroupID,
            alreadyNotified: notified,
            preferences: preferences
        )
        guard !events.isEmpty else { return }

        var emitted: [String] = []
        for event in events {
            do {
                try await notifications.add(event.notification)
                await scheduler.deliver(event.notification)
                emitted.append(event.messageKey)
            } catch {
                // A store failure must not stop the rest, and the message is NOT marked
                // notified — the next tick retries it.
            }
        }
        notifiedStore.add(emitted)
        await badge?.refresh()
    }
}
