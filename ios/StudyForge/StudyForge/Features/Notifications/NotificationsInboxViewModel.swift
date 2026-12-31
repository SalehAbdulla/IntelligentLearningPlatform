//
//  NotificationsInboxViewModel.swift
//  StudyForge
//
//  Presentation logic for M01 (`128_Notifications_Inbox_{M1}`) — the inbox, grouped by day.
//
//  WHY IT SYNCS THE PLAN BEFORE IT READS
//  -------------------------------------
//  Opening the inbox is the one moment the student is asking "what should I be reminded of?", so it
//  is where the plan's reminders are folded in. The planner's ids are stable (see
//  `NotificationReminderPlanner`), so syncing is idempotent: the same session can be folded in on
//  every open and still produce one row.
//
//  WHY THE SECTIONS ARE BUILT HERE
//  -------------------------------
//  "Today / Yesterday / Earlier" is a presentation decision, and putting it in the view would mean a
//  `DateFormatter` in a view body whose output no test can check. Here it is one function with one
//  answer.
//

import Foundation

/// One day-group of the inbox.
struct NotificationSection: Identifiable, Equatable {
    let id: String
    let title: String
    let items: [StudyNotification]
}

@MainActor
@Observable
final class NotificationsInboxViewModel {

    private(set) var state: LoadState<[StudyNotification]> = .idle
    private(set) var error: AppError?

    /// The cursor that continues the list, or `nil` when there is nothing more behind it.
    private(set) var nextCursor: String?

    /// True while a further page is in flight, so the "Load more" row cannot fire twice.
    private(set) var isLoadingMore = false

    /// How many rows a page holds. The Firestore store caps `all()` at its own page size; the
    /// view model asks for the same number so the screen walks the inbox in equal steps rather
    /// than one big page followed by fragments.
    private let pageSize: Int

    private let store: any NotificationStore
    private let plans: any StudyPlanStore

    /// F14-a — the stores the event planner reads (a quiz not taken, a group session, the
    /// streak's inputs). Optional so a test that only exercises plan reminders can leave them
    /// out and get no event rows; the app passes all four from the container.
    private let quizzes: (any QuizStore)?
    private let groups: (any GroupStore)?
    private let materials: (any MaterialStore)?
    private let decks: (any DeckStore)?

    /// F14-g — the staff-authored announcements and the recipient this inbox belongs to. When both
    /// are present, `load()` folds the announcements addressed to the recipient into the inbox.
    /// Optional so a test that only exercises plan reminders leaves them out and gets no staff rows.
    private let staffAnnouncements: (any StaffAnnouncementStore)?
    private let recipient: UserSession?

    /// Mirrors the unread count onto the app icon.
    private let badge: any AppBadgeWriting

    /// The ONE shared unread count every bell reads (F14-b). When present, `syncBadge()` refreshes
    /// it after every state change, so Home's bell, the tutor's and the admin's bells drop to the
    /// new number the moment a row is read here — the bell never disagrees with the inbox.
    private let sharedBadge: NotificationBadgeModel?

    init(
        store: any NotificationStore,
        plans: any StudyPlanStore,
        badge: any AppBadgeWriting = NoAppBadge(),
        sharedBadge: NotificationBadgeModel? = nil,
        quizzes: (any QuizStore)? = nil,
        groups: (any GroupStore)? = nil,
        materials: (any MaterialStore)? = nil,
        decks: (any DeckStore)? = nil,
        staffAnnouncements: (any StaffAnnouncementStore)? = nil,
        recipient: UserSession? = nil,
        pageSize: Int = 100
    ) {
        self.store = store
        self.plans = plans
        self.badge = badge
        self.pageSize = pageSize
        self.sharedBadge = sharedBadge
        self.quizzes = quizzes
        self.groups = groups
        self.materials = materials
        self.decks = decks
        self.staffAnnouncements = staffAnnouncements
        self.recipient = recipient
    }

    // MARK: Derived

    var notifications: [StudyNotification] { state.value ?? [] }
    var isEmpty: Bool { if case .empty = state { return true }; return false }
    var isLoading: Bool { state.isLoading }
    var unreadCount: Int { notifications.filter { !$0.isRead }.count }
    var hasUnread: Bool { unreadCount > 0 }

    /// The inbox grouped by day, newest group first and newest item first within it.
    var sections: [NotificationSection] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today

        var todayItems: [StudyNotification] = []
        var yesterdayItems: [StudyNotification] = []
        var earlierItems: [StudyNotification] = []

        for notification in notifications {
            let day = calendar.startOfDay(for: notification.createdAt)
            if day >= today {
                todayItems.append(notification)
            } else if day == yesterday {
                yesterdayItems.append(notification)
            } else {
                earlierItems.append(notification)
            }
        }

        return [
            NotificationSection(id: "today", title: todayTitle, items: todayItems),
            NotificationSection(id: "yesterday", title: yesterdayTitle, items: yesterdayItems),
            NotificationSection(id: "earlier", title: earlierTitle, items: earlierItems),
        ]
        .filter { !$0.items.isEmpty }
    }

    // MARK: Copy

    var title: String { L10n.notificationInboxTitle.string }
    var emptyTitle: String { L10n.notificationEmptyTitle.string }
    var emptyBody: String { L10n.notificationEmptyBody.string }
    var markAllReadTitle: String { L10n.notificationMarkAllRead.string }
    var loadMoreTitle: String { L10n.notificationLoadMore.string }
    var loadingMoreTitle: String { L10n.notificationLoadingMore.string }
    var todayTitle: String { L10n.notificationToday.string }
    var yesterdayTitle: String { L10n.notificationYesterday.string }
    var earlierTitle: String { L10n.notificationEarlier.string }

    func unreadTitle(_ count: Int) -> String { L10n.notificationUnread.string(count) }

    /// F14 / H-5 — the spoken value of one inbox row: the body, prefixed with "unread" while the
    /// row is unread so a screen reader announces the state the unread dot shows visually.
    /// Kept here rather than assembled in the view so the sentence is testable — the same rule
    /// `MaterialLibraryViewModel.accessibilityLabel(for:)` follows.
    func accessibilityValue(for notification: StudyNotification) -> String {
        notification.isRead
            ? notification.body
            : "\(unreadTitle(1)). \(notification.body)"
    }

    // MARK: Loading

    /// Whether a further page exists behind the rows already shown.
    var hasMore: Bool { nextCursor != nil && !isLoadingMore }

    func load() async {
        state = .loading
        error = nil
        nextCursor = nil
        do {
            await syncPlanReminders()
            await syncEvents()
            await syncStaff()
            let page = try await store.page(after: nil, limit: pageSize)
            nextCursor = page.nextCursor
            state = page.items.isEmpty ? .empty : .loaded(page.items)
            await syncBadge()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Fetches the next page and appends it to the list already on screen.
    ///
    /// NOT `state = .loading`: the rows already read must stay visible while the next page is
    /// in flight, or the list would flash empty the moment the student scrolls to the bottom.
    /// A failure leaves the loaded rows alone and surfaces the error — losing a page that is
    /// already on screen because the NEXT one failed would be worse than the failure.
    func loadMore() async {
        guard let cursor = nextCursor, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let page = try await store.page(after: cursor, limit: pageSize)
            nextCursor = page.nextCursor
            let combined = notifications + page.items
            state = combined.isEmpty ? .empty : .loaded(combined)
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Keeps the icon's number equal to the inbox's unread count.
    ///
    /// Called from one place per state change (`load` and `reload`), so the two numbers cannot
    /// drift: reading a row, marking all read and deleting all end up here.
    private func syncBadge() async {
        await badge.setBadge(unreadCount)
        await sharedBadge?.refresh()
    }

    /// Folds the plan's reminders into the inbox. Idempotent, because a reminder's id is derived from
    /// its session.
    private func syncPlanReminders() async {
        guard let plan = try? await plans.all().first else { return }
        guard let preferences = try? await store.preferences() else { return }
        for reminder in NotificationReminderPlanner.reminders(for: plan, preferences: preferences) {
            try? await store.add(reminder)
        }
    }

    /// F14-a — folds the EVENT notifications (quiz due, group activity, achievement) into the
    /// inbox from the stores' current state. Same idempotence as `syncPlanReminders`: each
    /// event's id is derived from the thing it is about, so a re-open replaces rather than
    /// duplicates. Only runs when the app passed the event stores, so a test with just a plan
    /// store produces no event rows.
    private func syncEvents() async {
        guard let quizzes, let groups else { return }
        guard let preferences = try? await store.preferences() else { return }

        let quizList = (try? await quizzes.all()) ?? []
        let groupList = (try? await groups.all()) ?? []

        // The streak the achievement event reads, computed the same way the Progress dashboard
        // does so the two cannot disagree.
        var materialList: [Material] = []
        if let materials, let read = try? await materials.all() { materialList = read }
        var deckList: [Deck] = []
        if let decks, let read = try? await decks.all() { deckList = read }
        let plan = try? await plans.all().first
        let streak = ProgressCalculator.snapshot(
            ProgressInput(materials: materialList, decks: deckList, quizzes: quizList, plan: plan, now: .now)
        ).streakDays

        let events = NotificationEventPlanner.events(
            quizzes: quizList,
            groups: groupList,
            streakDays: streak,
            preferences: preferences
        )
        for event in events {
            try? await store.add(event)
        }
    }

    /// F14-g — folds the staff-authored announcements addressed to this recipient into their own
    /// inbox. Idempotent: the row id is `staff-<announcementId>`, so re-opening replaces rather
    /// than duplicates (and `store.add` upserts by id). The audience rule is `StaffAudience.matches`
    /// — one place, so the composer's options and the delivery agree.
    private func syncStaff() async {
        guard let staffAnnouncements, let recipient else { return }
        guard let announcements = try? await staffAnnouncements.all() else { return }
        for announcement in announcements
        where announcement.audience.matches(recipient: recipient, recipientGroupIds: recipient.groupIds) {
            try? await store.add(announcement.notification)
        }
    }

    // MARK: Actions

    func markRead(_ notification: StudyNotification) async {
        guard !notification.isRead else { return }
        do {
            try await store.markRead(id: notification.id)
            await reload()
        } catch {
            self.error = AppError.from(error)
        }
    }

    func markAllRead() async {
        do {
            try await store.markAllRead()
            await reload()
        } catch {
            self.error = AppError.from(error)
        }
    }

    func delete(_ notification: StudyNotification) async {
        do {
            try await store.delete(id: notification.id)
            await reload()
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Re-reads without re-syncing, so a read/delete does not fold the plan in again.
    ///
    /// Resets to the FIRST page: a row marked read or deleted can change what the next page
    /// starts at, and a stale cursor into a shifted list would skip or repeat a row. The student
    /// is at the top after acting on a row anyway.
    private func reload() async {
        do {
            let page = try await store.page(after: nil, limit: pageSize)
            nextCursor = page.nextCursor
            state = page.items.isEmpty ? .empty : .loaded(page.items)
            await syncBadge()
        } catch {
            self.error = AppError.from(error)
        }
    }
}