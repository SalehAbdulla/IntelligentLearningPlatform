//
//  AdminCopy.swift
//  StudyForge
//
//  F12 — the admin screens' own copy, held in a FEATURE-LOCAL table (`Admin.strings`) rather than the
//  shared `L10n` catalogue.
//
//  TEMPORARY, AND DELIBERATELY SO
//  ------------------------------
//  The restyle adds a manage-row subtitle per surface and the moderation queue's summary tile. Those
//  words do not exist in the shared catalogue, and `L10n.swift` / `Localizable.strings` are M1's files.
//  This mirrors `FolderCopy` and `BookmarkCopy`, the precedent in this repo for a feature-local table
//  resolved the same way `L10n` resolves its own. Every string that ALREADY exists (the KPI labels, the
//  screen titles, the queue's counts) stays on `L10n` and is not duplicated here.
//
//  M1 SHOULD MIGRATE THESE to `L10n` + `Localizable.strings` under `admin.manage.*` and
//  `admin.moderation.*`, then this file should be deleted and the call sites pointed at `L10n`.
//

import Foundation

/// The admin screens' feature-local copy, resolved from the `Admin` table in the main bundle.
enum AdminCopy {

    /// Resolves a key from the feature-local `Admin` table in the main bundle.
    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Admin")
    }

    // MARK: Manage-row subtitles

    static var manageAccountsSubtitle: String { text("admin.manage.accounts.subtitle") }
    static var manageModerationSubtitle: String { text("admin.manage.moderation.subtitle") }
    static var manageAISubtitle: String { text("admin.manage.ai.subtitle") }
    static var manageTaxonomySubtitle: String { text("admin.manage.taxonomy.subtitle") }
    static var manageAuditSubtitle: String { text("admin.manage.audit.subtitle") }
    static var manageBroadcastSubtitle: String { text("admin.manage.broadcast.subtitle") }

    // MARK: Moderation summary tile

    /// "N awaiting review" — the queue's headline number.
    static func awaitingReview(_ count: Int) -> String {
        String(format: text("admin.moderation.awaitingReview"), count)
    }

    /// "oldest is N days old" — how long the most patient report has waited.
    static func oldestIs(_ days: Int) -> String {
        String(format: text("admin.moderation.oldestIs"), days)
    }
}
