//
//  AdminCopy.swift
//  StudyForge
//
//  F12's own copy catalogue (K01, K08).
//
//  WHY THIS IS A FEATURE TABLE AND NOT TWO MORE `L10n` CASES
//  --------------------------------------------------------
//  `Core/Localisation/L10n.swift` and `Resources/en.lproj/Localizable.strings` are the project-level
//  (M1) lane, and `L10nTests` + `tools/check-strings.py` require a case and a catalogue entry to move
//  together or not at all — so one new string is an edit to a file outside the F12 lane. The codebase
//  already has the answer for a screen's own copy: a feature table beside the feature, read through a
//  small typed accessor (`Features/Summaries/SummaryCopy.swift` over `Summaries.strings`). F12's two
//  new strings follow that pattern, which keeps every F12 change inside `Features/Admin/`.
//
//  A key that is missing from `Admin.strings` resolves to the key itself, so a typo shows up as
//  `admin.kpi.dau` on screen rather than as blank text — the same failure mode, and the same test,
//  as the shared catalogue.
//

import Foundation

enum AdminCopy {

    /// The feature's table. `Admin.strings` beside this file, in `en.lproj/`.
    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Admin")
    }

    /// The same lookup with arguments substituted, for the messages that name an account.
    /// Positional specifiers (`%1$@`) are used in the table so a translation can reorder them.
    static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: text(key), locale: .current, arguments: arguments)
    }

    // MARK: K01 — Admin dashboard

    /// The daily-active KPI label. "Today" is the calendar day, not a rolling 24 hours.
    static var kpiDAU: String { text("admin.kpi.dau") }

    // MARK: K08 — Audit log

    /// The redacted-fields indicator. It states THAT fields were redacted, never which.
    static var auditLogRedacted: String { text("admin.auditLog.redacted") }

    /// What the indicator means, for VoiceOver. The visible label is deliberately terse; this says
    /// why the marker is there.
    static var auditLogRedactedAccessibility: String { text("admin.auditLog.redacted.a11y") }

    // MARK: K03 — User details and account management
    //
    // The two refusal messages are not decoration: they are the only explanation the admin gets for a
    // control that did nothing, and a sensitive operation that silently no-ops reads as a broken app.

    /// Shown when an admin points an action at their own account.
    static var selfActionRefused: String { text("admin.users.selfAction") }

    /// Shown when the account was removed between the sheet opening and the action.
    static var accountGone: String { text("admin.users.accountGone") }

    /// Shown when the chosen role is the one the account already holds.
    static var roleUnchanged: String { text("admin.users.roleUnchanged") }

    static func roleChanged(_ name: String, _ role: String) -> String {
        format("admin.users.roleChanged", name, role)
    }

    static func accountSuspended(_ name: String) -> String {
        format("admin.users.suspended", name)
    }

    static func accountReactivated(_ name: String) -> String {
        format("admin.users.reactivated", name)
    }

    // MARK: K02 — Users list (search, filters, sort)

    static var statusFilterLabel: String { text("admin.users.statusFilter") }
    static var allStatusesTitle: String { text("admin.users.statusAll") }
    static var sortLabel: String { text("admin.users.sort") }
    static var sortRecent: String { text("admin.users.sortRecent") }
    static var sortName: String { text("admin.users.sortName") }
    static var sortRole: String { text("admin.users.sortRole") }
    static var filteredEmptyTitle: String { text("admin.users.filteredEmptyTitle") }
    static var filteredEmptyBody: String { text("admin.users.filteredEmptyBody") }
    static var clearFilters: String { text("admin.users.clearFilters") }
}
