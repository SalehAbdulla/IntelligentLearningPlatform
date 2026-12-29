//
//  AIUsageStore.swift
//  StudyForge
//
//  Where the cost governor keeps the month's cloud-generation count.
//
//  WHY A STORE AND NOT JUST A COUNTER
//  ----------------------------------
//  `AICostGovernor` tracked the count in memory only, so killing the app handed the account a
//  fresh allowance — the Free ceiling of 15 could be spent again by relaunching. This protocol is
//  the seam that fixes that without dragging Firestore into a build that has no project
//  configured. `AICostGovernor`'s own header names the server-side home for this
//  (`aiUsage/{uid}/months/{yyyy-MM}`, the shape `backend/firestore.rules` already reserves); the
//  local store is the half that works offline.
//
//  INCREMENTS, NOT ABSOLUTE WRITES
//  -------------------------------
//  `increment` rather than `set`, because two saves can land out of order: a delayed absolute
//  write would then undo the newer count. Every store is an actor, so each increment is one
//  atomic read-modify-write and nothing is lost.
//
//  KEYS ARE PER USER AND PER LOCAL CALENDAR MONTH
//  ----------------------------------------------
//  `AIUsageMonth.key` folds the account and the local month into one string, so two accounts on
//  one device cannot share a counter, and this month's row never overwrites last month's.
//
//  WHY MONTHS AND NOT DAYS
//  -----------------------
//  The quota is a calendar-month allowance (Free 15 · Plus 100 · Pro unlimited), settled on the
//  1st. A day key would let the same student spend 15 a day and never hit the published ceiling.
//

import Foundation

/// Loads and increments the cloud-generation count for one account in one calendar month.
protocol AIUsageStore: Sendable {

    /// The count already recorded for `uid` in `month`, or 0 when nothing has been recorded.
    ///
    /// `month` is a local start of month (see `AIUsageMonth.start`); stores key on its calendar
    /// year and month, so the instant within the month does not matter.
    func used(uid: String, month: Date) async throws -> Int

    /// Adds one to `uid`'s count for `month` and returns the new total.
    ///
    /// An increment rather than an absolute write: two saves that land out of order then still
    /// produce the right total.
    @discardableResult
    func increment(uid: String, month: Date) async throws -> Int
}

/// Failures from the usage store, in the app's own vocabulary.
///
/// One case, for the same reason `SubscriptionError` keeps one: nothing a student can do differs
/// between a read and a write failure, and the governor treats both the same way — it keeps the
/// count it already has rather than blocking generation.
enum AIUsageError: Error, Equatable {
    case storageFailed
}

/// The month arithmetic and key format shared by every `AIUsageStore`.
///
/// One place, because a key built two different ways is a counter split in two.
enum AIUsageMonth {

    /// The local start of the month `date` falls in — the instant every key is built from.
    ///
    /// Built from date components rather than by subtracting days, so a month is the CALENDAR
    /// month the device shows: 28, 29, 30 or 31 days long, and correct across a DST change.
    static func start(of date: Date, calendar: Calendar = .current) -> Date {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: parts) ?? calendar.startOfDay(for: date)
    }

    /// The start of the month after `date` — the instant the allowance is replaced and the date
    /// the quota screen shows as the renewal.
    static func nextStart(after date: Date, calendar: Calendar = .current) -> Date {
        let month = start(of: date, calendar: calendar)
        // `byAdding: .month` clamps to a valid date (31 Jan -> 28/29 Feb), which is why the result
        // is normalised back to a month start rather than trusted as one.
        let advanced = calendar.date(byAdding: .month, value: 1, to: month)
            ?? month.addingTimeInterval(31 * 86_400)
        return start(of: advanced, calendar: calendar)
    }

    /// `"uid#yyyy-MM"`, in the LOCAL calendar and always with Latin digits.
    ///
    /// Built from date components rather than a `DateFormatter` for two reasons: the formatter is
    /// not `Sendable`, and its default locale can render non-Latin digits — which would give a
    /// device set to an Arabic locale a different key for the same month as one set to English.
    static func key(uid: String, month: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month], from: month)
        let stamp = String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
        return "\(uid)#\(stamp)"
    }
}
