//
//  AIUsageStore.swift
//  StudyForge
//
//  Where the cost governor keeps the day's cloud-generation count.
//
//  WHY A STORE AND NOT JUST A COUNTER
//  ----------------------------------
//  `AICostGovernor` tracked `usedToday` in memory only, so killing the app handed the account a
//  fresh allowance — the Free ceiling of 15 could be spent again by relaunching. This protocol is
//  the seam that fixes that without dragging Firestore into a build that has no project
//  configured. `AICostGovernor`'s own header already names the server-side home for this
//  (`aiUsage/{uid}/days/{date}`); the local store is the half that works offline.
//
//  INCREMENTS, NOT ABSOLUTE WRITES
//  -------------------------------
//  `increment` rather than `set`, because two saves can land out of order: a delayed absolute
//  write would then undo the newer count. Every store is an actor, so each increment is one
//  atomic read-modify-write and nothing is lost.
//
//  KEYS ARE PER USER AND PER LOCAL DAY
//  -----------------------------------
//  `AIUsageDay.key` folds the account and the local start of day into one string, so two accounts
//  on one device cannot share a counter, and today's row never overwrites yesterday's.
//

import Foundation

/// Loads and increments the cloud-generation count for one account on one calendar day.
protocol AIUsageStore: Sendable {

    /// The count already recorded for `uid` on `day`, or 0 when nothing has been recorded.
    ///
    /// `day` is a local start of day (see `AIUsageDay.startOfDay`); stores key on its calendar
    /// date, so the instant within the day does not matter.
    func used(uid: String, day: Date) async throws -> Int

    /// Adds one to `uid`'s count for `day` and returns the new total.
    ///
    /// An increment rather than an absolute write: two saves that land out of order then still
    /// produce the right total.
    @discardableResult
    func increment(uid: String, day: Date) async throws -> Int
}

/// Failures from the usage store, in the app's own vocabulary.
///
/// One case, for the same reason `SubscriptionError` keeps one: nothing a student can do differs
/// between a read and a write failure, and the governor treats both the same way — it keeps the
/// count it already has rather than blocking generation.
enum AIUsageError: Error, Equatable {
    case storageFailed
}

/// The day arithmetic and key format shared by every `AIUsageStore`.
///
/// One place, because a key built two different ways is a counter split in two.
enum AIUsageDay {

    /// The local start of the day `date` falls in — the instant every key is built from.
    static func startOfDay(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    /// `"uid#yyyy-MM-dd"`, in the LOCAL calendar and always with Latin digits.
    ///
    /// Built from date components rather than a `DateFormatter` for two reasons: the formatter is
    /// not `Sendable`, and its default locale can render non-Latin digits — which would give a
    /// device set to an Arabic locale a different key for the same day as one set to English.
    static func key(uid: String, day: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        let date = String(
            format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0
        )
        return "\(uid)#\(date)"
    }
}
