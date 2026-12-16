//
//  AppBadge.swift
//  StudyForge
//
//  F14 — the number on the app icon.
//
//  WHY IT EXISTS
//  -------------
//  An inbox the student has to open is not a reminder. The badge is the one signal that survives
//  the app being closed, and it must come from the SAME unread count the inbox shows — a second
//  tally maintained somewhere else would eventually disagree with the screen, which is worse than
//  no badge at all.
//
//  WHY IT IS A PROTOCOL
//  --------------------
//  Writing to the icon is an un-testable side effect, and in a unit-test host an unwanted one.
//  Behind the protocol the count maths is testable with a stub, and the real centre is one
//  conformance.
//

import Foundation
@preconcurrency import UserNotifications

/// Mirrors a count onto the app icon.
protocol AppBadgeWriting: Sendable {
    /// Sets the badge to `count`; zero clears it.
    func setBadge(_ count: Int) async
}

struct SystemAppBadge: AppBadgeWriting {

    func setBadge(_ count: Int) async {
        // Clamped rather than trusted: a negative badge is not a number iOS can show.
        try? await UNUserNotificationCenter.current().setBadgeCount(max(0, count))
    }
}

/// A badge writer that does nothing, for previews and tests.
struct NoAppBadge: AppBadgeWriting {
    func setBadge(_ count: Int) async {}
}
