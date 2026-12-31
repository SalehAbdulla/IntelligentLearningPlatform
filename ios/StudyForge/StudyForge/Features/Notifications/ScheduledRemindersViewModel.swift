//
//  ScheduledRemindersViewModel.swift
//  StudyForge
//
//  F14 — what is *going* to happen (docs/03 §M, M03/M04).
//
//  WHY THIS READS THE SYSTEM AND NOT A STORE
//  -----------------------------------------
//  The inbox lists what HAS happened. This screen's question is the other one — "what is still
//  coming, and when?" — and the only place that truth exists is `UNUserNotificationCenter`'s pending
//  list. Keeping a parallel array here would drift the moment a reminder fired while the app was
//  closed, which is exactly when reminders do their job. So every mutation re-reads: the system is
//  the truth, and the screen is a view of it.
//

import Foundation

@MainActor
@Observable
final class ScheduledRemindersViewModel {

    private(set) var state: LoadState<[StudyReminderRequest]> = .idle

    private let scheduler: any StudyReminderScheduler
    private let now: () -> Date

    init(scheduler: any StudyReminderScheduler, now: @escaping () -> Date = { .now }) {
        self.scheduler = scheduler
        self.now = now
    }

    func load() async {
        state = .loading
        do {
            // A request at or before now is one the system is about to deliver, not one to list:
            // showing "in 0 minutes" would be a row the student cannot act on.
            let upcoming = try await scheduler.pendingRequests()
                .filter { $0.fireAt > now() }
                .sorted { $0.fireAt < $1.fireAt }
            state = upcoming.isEmpty ? .empty : .loaded(upcoming)
        } catch {
            state = .failed(.unknown)
        }
    }

    /// Cancels one reminder, then re-reads.
    ///
    /// The row disappears because the system says it is gone, not because this deleted it from a
    /// local copy — a cancellation that silently failed would otherwise look like it worked.
    func cancel(id: String) async {
        do {
            try await scheduler.cancelPending(ids: [id])
        } catch {
            state = .failed(.unknown)
            return
        }
        await load()
    }
}
