//
//  MaterialTrash.swift
//  StudyForge
//
//  F02-g — Recently deleted: a material the student deletes is kept for **14 days**, where it can
//  be restored, and is really deleted only after that.
//
//  WHY A DELETE KEEPS THE ROW FOR A WHILE
//  --------------------------------------
//  A document in a library is easy to delete by accident (a thumb on the row menu) and hard to get
//  back — it is not in the cloud, so a hard delete is final. So deleting sets `archivedAt` and the
//  material moves to Recently deleted; the student can restore it until its 14 days are up, and
//  only then does anything really remove the text.
//
//  WHY THE RULES ARE A PURE TYPE
//  -----------------------------
//  "When does it expire", "how many days are left", "which ones are due for purge" are date
//  arithmetic that must be testable at a fixed `now` — a screen that computed them inline could
//  only be checked on the day it ran. Every question is asked of this type, one place.
//

import Foundation

enum MaterialTrash {

    /// How long a deleted material stays restorable.
    static let retentionDays = 14

    /// When an item deleted at `archivedAt` expires (the moment it is no longer restorable).
    static func expiry(for archivedAt: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: retentionDays, to: archivedAt) ?? archivedAt
    }

    /// Whether the material is in Recently deleted rather than in the library.
    static func isArchived(_ material: Material) -> Bool { material.archivedAt != nil }

    /// The live (not deleted) materials, for the library list. Archived ones are left out.
    static func live(_ materials: [Material]) -> [Material] {
        materials.filter { !isArchived($0) }
    }

    /// The archived ones, newest-deleted first — what Recently deleted shows.
    static func archived(_ materials: [Material]) -> [Material] {
        materials
            .filter(isArchived)
            .sorted { ($0.archivedAt ?? .distantPast) > ($1.archivedAt ?? .distantPast) }
    }

    /// Whether a deleted material's 14 days are up as of `now` — it must be really deleted.
    static func isExpired(_ material: Material, now: Date = .now) -> Bool {
        guard let archivedAt = material.archivedAt else { return false }
        return now >= expiry(for: archivedAt)
    }

    /// The ids of the archived materials whose 14 days are up as of `now`.
    static func expiredIds(in materials: [Material], now: Date = .now) -> [String] {
        materials.filter { isExpired($0, now: now) }.map(\.id)
    }

    /// Whole days left before a deleted material is really deleted, clamped at 0.
    ///
    /// Rounded up deliberately: with 12 hours left it says "1 day left", not "0 days left" — a
    /// student reading "0 days left" would think it is already gone when it is still restorable.
    static func daysLeft(for material: Material, now: Date = .now) -> Int {
        guard let archivedAt = material.archivedAt else { return 0 }
        let seconds = expiry(for: archivedAt).timeIntervalSince(now)
        guard seconds > 0 else { return 0 }
        return max(1, Int(ceil(seconds / 86_400)))
    }
}