//
//  ChatNotifiedStore.swift
//  StudyForge
//
//  Remembers which chat messages have already been notified, across launches.
//
//  A tiny UserDefaults-backed set rather than a file or the notification store: it is bookkeeping
//  for a side effect (the banner), it is only ever read by `ChatNotificationCenter`, and it must
//  survive a relaunch. Nothing else should read it.
//

import Foundation

/// The set of chat message keys that have already produced a notification.
///
/// `@unchecked Sendable` for the same reason the other `UserDefaults` stores are: `UserDefaults`
/// is documented as thread-safe but is not annotated `Sendable`.
struct ChatNotifiedStore: @unchecked Sendable {

    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "studyforge.chatNotified") {
        self.defaults = defaults
        self.key = key
    }

    /// The keys already notified.
    var keys: Set<String> {
        Set(defaults.stringArray(forKey: key) ?? [])
    }

    /// Adds keys. `Set` already rejects duplicates.
    func add(_ new: [String]) {
        guard !new.isEmpty else { return }
        var current = keys
        current.formUnion(new)
        defaults.set(Array(current), forKey: key)
    }

    /// Clears the set — tests and any reset affordance.
    func reset() {
        defaults.removeObject(forKey: key)
    }
}
