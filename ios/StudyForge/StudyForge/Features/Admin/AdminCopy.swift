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

    // MARK: K01 — Admin dashboard

    /// The daily-active KPI label. "Today" is the calendar day, not a rolling 24 hours.
    static var kpiDAU: String { text("admin.kpi.dau") }

    // MARK: K08 — Audit log

    /// The redacted-fields indicator. It states THAT fields were redacted, never which.
    static var auditLogRedacted: String { text("admin.auditLog.redacted") }

    /// What the indicator means, for VoiceOver. The visible label is deliberately terse; this says
    /// why the marker is there.
    static var auditLogRedactedAccessibility: String { text("admin.auditLog.redacted.a11y") }
}
