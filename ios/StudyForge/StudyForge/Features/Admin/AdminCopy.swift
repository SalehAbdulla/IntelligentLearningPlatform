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
//  small typed accessor (`Features/Summaries/SummaryCopy.swift` over `Summaries.strings`). The strings
//  F12 adds follow that pattern, which keeps every F12 change inside `Features/Admin/`.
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

    // MARK: K04/K05 — Moderation queue and decisions
    //
    // Both strings describe a state the admin did NOT cause and cannot fix from this screen, so they
    // state the fact plainly rather than offering an action that would not work.

    /// Shown when a decision is refused because the caller is not an administrator. The authority is
    /// the server (`firestore.rules`); this is the client saying the same thing before offering a button.
    static var moderationNotAuthorized: String { text("admin.moderation.notAuthorized") }

    /// Shown when the report a detail sheet was opened for is no longer in the queue — removed, or gone
    /// from a reload. A blank sheet with no explanation reads as a bug.
    static var moderationReportGone: String { text("admin.moderation.reportGone") }

    // MARK: K05 — Moderation lifecycle and audit outcomes
    //
    // `AuditOutcome` is deliberately copy-free because it lives in `Core/`, so the mapping from its
    // cases to these keys lives here, with the rest of F12's own wording.

    /// Shown while a decision for a report is already in flight, so a double-tap is explained rather
    /// than silently ignored.
    static var moderationAlreadyProcessing: String { text("admin.moderation.alreadyProcessing") }

    /// Shown in place of the decision controls while this report's decision is being recorded.
    static var moderationProcessing: String { text("admin.moderation.processing") }

    /// The badge for one lifecycle record: attempted / applied / failed.
    static func auditOutcome(_ outcome: AuditOutcome) -> String {
        switch outcome {
        case .attempted: text("admin.audit.outcome.attempted")
        case .applied: text("admin.audit.outcome.applied")
        case .failed: text("admin.audit.outcome.failed")
        }
    }

    /// The K08 outcome filter's label, and its "any outcome" option.
    static var auditOutcomeFilter: String { text("admin.audit.outcome.filter") }
    static var auditOutcomeAll: String { text("admin.audit.outcome.all") }

    /// The label for an entry's structured target — the stable identifier it acted on.
    static var auditLogTargetLabel: String { text("admin.auditLog.target") }

    // MARK: Shared — audit-failure evidence warning
    //
    // One sentence, used by every F12 surface that can complete its operation but fail to record it, so
    // the same situation is never described two different ways.

    /// Shown when the change succeeded but its audit line could not be written.
    static var evidenceWarningTitle: String { text("admin.evidenceWarning") }

    // MARK: K05 — applied-decision audit recovery

    /// The exact wording for a decision that was APPLIED but whose audit record could not be saved.
    static var moderationAuditRecovery: String { text("admin.moderation.auditRecovery") }

    /// The dedicated action, which appends only the missing record — never a generic "Try again".
    static var moderationAuditRecoveryRetry: String { text("admin.moderation.auditRecoveryRetry") }

    /// Shown when the recovery append itself fails, so the admin knows the action is still retryable.
    static var moderationAuditRecoveryFailed: String { text("admin.moderation.auditRecoveryFailed") }

    /// The queue-level count of outstanding records. Takes the count so the notice needs no second
    /// plural form, and so it reads correctly for one outstanding record or several.
    static func moderationAuditRecoveryQueueNotice(_ count: Int) -> String {
        format("admin.moderation.auditRecoveryQueueNotice", count)
    }

    // MARK: K01 — Payment monitoring
    //
    // `PaymentMonitorStatus` is deliberately copy-free because it lives in `Core/`, so the
    // mapping from its cases to these keys lives here with the rest of F12's wording.

    static var paymentMonitorTitle: String { text("admin.payment.title") }
    static var paymentMonitorSearchPlaceholder: String { text("admin.payment.searchPlaceholder") }
    static var paymentMonitorEmptyTitle: String { text("admin.payment.emptyTitle") }
    static var paymentMonitorEmptyBody: String { text("admin.payment.emptyBody") }
    static var paymentMonitorFilteredEmptyTitle: String { text("admin.payment.filteredEmptyTitle") }
    static var paymentMonitorFilteredEmptyBody: String { text("admin.payment.filteredEmptyBody") }
    static var paymentMonitorClearFilters: String { text("admin.payment.clearFilters") }
    static var paymentMonitorStatusFilter: String { text("admin.payment.statusFilter") }
    static var paymentMonitorAllStatuses: String { text("admin.payment.allStatuses") }
    static var paymentMonitorDetailTitle: String { text("admin.payment.detailTitle") }
    static var paymentMonitorAccountLabel: String { text("admin.payment.accountLabel") }
    static var paymentMonitorPlanLabel: String { text("admin.payment.planLabel") }
    static var paymentMonitorTermLabel: String { text("admin.payment.termLabel") }
    static var paymentMonitorAmountLabel: String { text("admin.payment.amountLabel") }
    static var paymentMonitorChargeLabel: String { text("admin.payment.chargeLabel") }
    static var paymentMonitorCreatedLabel: String { text("admin.payment.createdLabel") }
    static var paymentMonitorNotAuthorized: String { text("admin.payment.notAuthorized") }
    static var paymentMonitorUnknown: String { text("admin.payment.unknown") }

    /// Shown when the charge a detail sheet was opened for is no longer in the loaded list.
    static var paymentMonitorGone: String { text("admin.payment.gone") }

    /// The billing term, for a charge that stores one this build recognises.
    static var paymentTermMonthly: String { text("admin.payment.term.monthly") }
    static var paymentTermAnnual: String { text("admin.payment.term.annual") }

    /// The status badge and filter option: Successful / Failed / Pending, plus Refunded.
    static func paymentStatus(_ status: PaymentMonitorStatus) -> String {
        switch status {
        case .pending: text("admin.payment.status.pending")
        case .succeeded: text("admin.payment.status.succeeded")
        case .failed: text("admin.payment.status.failed")
        case .refunded: text("admin.payment.status.refunded")
        }
    }

    /// The pending-charge headline. Takes the count so the sentence needs no second plural form.
    static func paymentMonitorPendingCount(_ count: Int) -> String {
        format("admin.payment.pendingCount", count)
    }

    // MARK: K03 — user detail support actions

    static var userSupportHeading: String { text("admin.users.support.heading") }
    static var userSupportScopeNotice: String { text("admin.users.support.scope") }
    static var userSupportOpenRecovery: String { text("admin.users.support.openRecovery") }
    static var userSupportSendReset: String { text("admin.users.support.sendReset") }
    static var userSupportSendingReset: String { text("admin.users.support.sendingReset") }
    static var userSupportResetConfirmTitle: String { text("admin.users.support.resetConfirmTitle") }
    static var userSupportResetConfirmBody: String { text("admin.users.support.resetConfirmBody") }
    static var userSupportResetSent: String { text("admin.users.support.resetSent") }
    static var userSupportResetFailed: String { text("admin.users.support.resetFailed") }
    static var userSupportRefusedSelf: String { text("admin.users.support.refusedSelf") }
    static var userSupportRefusedNotAuthorized: String { text("admin.users.support.refusedNotAuthorized") }

    // MARK: K01 — storage status

    /// The card's label.
    static var storageLabel: String { text("admin.storage.label") }

    /// The honest unavailable value. Short, because it sits in a row of numbers.
    static var storageUnavailableValue: String { text("admin.storage.unavailableValue") }

    /// Why it is unavailable — the backend dependency, stated where the admin can read it.
    static var storageUnavailableReason: String { text("admin.storage.unavailableReason") }

    /// The measured form, `1.2 GB of 10 GB`. Takes the two already-formatted figures, so the wording
    /// carries no arithmetic of its own and cannot disagree with the numbers beside it.
    static func storageMeasured(_ used: String, _ quota: String) -> String {
        format("admin.storage.measured", used, quota)
    }

    // MARK: K02 — Account recovery support

    /// The AUDIT titles for the two recovery actions. `AuditEntry` is F12-owned but `L10n` is not, so
    /// F12's own actions take their wording from F12's own table.
    static var auditActionRecoveryActioned: String { text("admin.audit.action.recoveryActioned") }
    static var auditActionRecoveryRefused: String { text("admin.audit.action.recoveryRefused") }

    static var recoveryTitle: String { text("admin.recovery.title") }
    static var recoveryEmptyTitle: String { text("admin.recovery.emptyTitle") }
    static var recoveryEmptyBody: String { text("admin.recovery.emptyBody") }
    static var recoveryNewHeading: String { text("admin.recovery.newHeading") }
    static var recoveryNamePlaceholder: String { text("admin.recovery.namePlaceholder") }
    static var recoveryEmailPlaceholder: String { text("admin.recovery.emailPlaceholder") }
    static var recoveryNotePlaceholder: String { text("admin.recovery.notePlaceholder") }
    static var recoveryOpenAction: String { text("admin.recovery.openAction") }
    static var recoveryVerifyHeading: String { text("admin.recovery.verifyHeading") }
    static var recoveryChecklistNotice: String { text("admin.recovery.checklistNotice") }
    static var recoveryNoPasswordNotice: String { text("admin.recovery.noPasswordNotice") }
    static var recoveryActionHeading: String { text("admin.recovery.actionHeading") }
    static var recoverySendResetAction: String { text("admin.recovery.sendReset") }
    static var recoveryMarkBlockedAction: String { text("admin.recovery.markBlocked") }
    static var recoverySubjectLabel: String { text("admin.recovery.subjectLabel") }
    static var recoveryStatusLabel: String { text("admin.recovery.statusLabel") }
    static var recoveryOpenedLabel: String { text("admin.recovery.openedLabel") }
    static var recoveryNotAuthorized: String { text("admin.recovery.notAuthorized") }
    static var recoveryResolved: String { text("admin.recovery.resolved") }
    static var recoveryBlockedConfirmation: String { text("admin.recovery.blockedConfirmation") }
    static var recoveryRefusedNotVerified: String { text("admin.recovery.refusedNotVerified") }
    static var recoveryBlockedLostEmail: String { text("admin.recovery.blockedLostEmail") }
    static var recoveryFormIncomplete: String { text("admin.recovery.formIncomplete") }

    static func recoveryKind(_ kind: RecoveryRequestKind) -> String {
        switch kind {
        case .forgotPassword: text("admin.recovery.kind.forgotPassword")
        case .lostEmailAccess: text("admin.recovery.kind.lostEmailAccess")
        }
    }

    static func recoveryStatus(_ status: RecoveryCaseStatus) -> String {
        switch status {
        case .awaitingVerification: text("admin.recovery.status.awaitingVerification")
        case .verified: text("admin.recovery.status.verified")
        case .resolved: text("admin.recovery.status.resolved")
        case .blocked: text("admin.recovery.status.blocked")
        }
    }

    static func recoveryVerification(_ verification: RecoveryVerification) -> String {
        switch verification {
        case .studentRecordMatched: text("admin.recovery.check.studentRecord")
        case .secondaryChannelConfirmed: text("admin.recovery.check.secondaryChannel")
        case .inPersonOrVideoConfirmed: text("admin.recovery.check.inPerson")
        }
    }

    // MARK: K03 — System monitoring

    static var systemMonitorTitle: String { text("admin.system.title") }
    static var systemHealthHeading: String { text("admin.system.healthHeading") }
    static var systemHealthRunLabel: String { text("admin.system.runLabel") }
    static var systemHealthNeverRun: String { text("admin.system.neverRun") }
    static var systemHealthStatusOk: String { text("admin.system.statusOk") }
    static var systemHealthStatusFailed: String { text("admin.system.statusFailed") }
    static var systemHealthStale: String { text("admin.system.stale") }
    static var systemHealthStartedLabel: String { text("admin.system.startedLabel") }
    static var systemHealthDurationLabel: String { text("admin.system.durationLabel") }
    static var systemHealthUsersLabel: String { text("admin.system.usersLabel") }
    static var systemErrorsHeading: String { text("admin.system.errorsHeading") }
    static var systemErrorsEmptyTitle: String { text("admin.system.errorsEmptyTitle") }
    static var systemErrorsEmptyBody: String { text("admin.system.errorsEmptyBody") }
    static var systemErrorsFilterLabel: String { text("admin.system.filterLabel") }
    static var systemErrorsAllSources: String { text("admin.system.allSources") }
    static var systemErrorSourceLabel: String { text("admin.system.sourceLabel") }
    static var systemErrorReferenceLabel: String { text("admin.system.referenceLabel") }
    static var systemMonitorLimitation: String { text("admin.system.limitation") }
    static var systemMonitorNotAuthorized: String { text("admin.system.notAuthorized") }

    // MARK: K04 — Security monitoring

    static var securityTitle: String { text("admin.security.title") }
    static var securitySearchPlaceholder: String { text("admin.security.searchPlaceholder") }
    static var securityEmptyTitle: String { text("admin.security.emptyTitle") }
    static var securityEmptyBody: String { text("admin.security.emptyBody") }
    static var securityFilteredEmptyTitle: String { text("admin.security.filteredEmptyTitle") }
    static var securityClearFilters: String { text("admin.security.clearFilters") }
    static var securityAllKinds: String { text("admin.security.allKinds") }
    static var securityKindFilter: String { text("admin.security.kindFilter") }
    static var securityNotAuthorized: String { text("admin.security.notAuthorized") }
    static var securityCoverageNotice: String { text("admin.security.coverageNotice") }
    static var securitySurfaceLabel: String { text("admin.security.surfaceLabel") }
    static var securityRoleLabel: String { text("admin.security.roleLabel") }
    static var securityUnauthorizedDetail: String { text("admin.security.unauthorizedDetail") }

    /// The event kinds, from F12's own table because `SecurityEventKind` lives in `Core/`.
    static func securityKind(_ kind: SecurityEventKind) -> String {
        switch kind {
        case .unauthorizedAccessAttempt: text("admin.security.kind.unauthorized")
        case .sensitiveOperationRefused: text("admin.security.kind.refused")
        }
    }

    // MARK: F12 restyle — dashboard tiles and manage rows
    //
    // The restyle's own wording. A tile label is not a sentence, so it is its own key rather than a
    // reuse of the count messages ("N awaiting review") that the queue already owns.

    /// The admin home's "Awaiting review" stat tile.
    static var kpiAwaitingReview: String { text("admin.kpi.awaitingReview") }

    /// The admin home's "Payment to check" tile. Unused while the dashboard view model carries no
    /// payment count; the tile is omitted until one exists.
    static var kpiPaymentToCheck: String { text("admin.kpi.paymentToCheck") }

    static var manageAccountsSubtitle: String { text("admin.manage.accounts.subtitle") }
    static var manageModerationSubtitle: String { text("admin.manage.moderation.subtitle") }
    static var managePaymentSubtitle: String { text("admin.manage.payment.subtitle") }
    static var manageSecuritySubtitle: String { text("admin.manage.security.subtitle") }
    static var manageSystemSubtitle: String { text("admin.manage.system.subtitle") }
    static var manageAISubtitle: String { text("admin.manage.ai.subtitle") }
    static var manageRecoverySubtitle: String { text("admin.manage.recovery.subtitle") }
    static var manageTaxonomySubtitle: String { text("admin.manage.taxonomy.subtitle") }
    static var manageAuditSubtitle: String { text("admin.manage.audit.subtitle") }
    static var manageBroadcastSubtitle: String { text("admin.manage.broadcast.subtitle") }

    // MARK: F12 restyle — moderation queue

    /// The queue's count tile headline. Takes the count so the sentence needs no second plural form.
    static func moderationAwaitingReview(_ count: Int) -> String {
        format("admin.moderation.awaitingReview", count)
    }

    /// The queue's count tile subtitle — how long the oldest pending report has waited.
    static func moderationOldestIs(_ age: String) -> String {
        format("admin.moderation.oldestIs", age)
    }

    static var moderationFilterPending: String { text("admin.moderation.filter.pending") }
    static var moderationFilterResolved: String { text("admin.moderation.filter.resolved") }
    static var moderationFilterEscalated: String { text("admin.moderation.filter.escalated") }

    // MARK: F12 restyle — monitoring filters
    //
    // The coarse segmented tabs on the monitoring screens. Each is a presentation-only view of the
    // data the screen already loaded, so they live here with the rest of the feature's wording.

    static var paymentFilterAll: String { text("admin.payment.filter.all") }
    static var paymentFilterFailed: String { text("admin.payment.filter.failed") }
    static var paymentFilterNeedsCheck: String { text("admin.payment.filter.needsCheck") }

    static var securityFilterAll: String { text("admin.security.filter.all") }
    static var securityFilterSignIn: String { text("admin.security.filter.signIn") }
    static var securityFilterRoles: String { text("admin.security.filter.roles") }

    static var auditFilterAll: String { text("admin.audit.filter.all") }
    static var auditFilterRoles: String { text("admin.audit.filter.roles") }
    static var auditFilterContent: String { text("admin.audit.filter.content") }

    static var securitySeverityHigh: String { text("admin.security.severity.high") }
    static var securitySeverityWarning: String { text("admin.security.severity.warning") }

    static var systemHealthHealthy: String { text("admin.system.health.healthy") }
    static var systemHealthCheck: String { text("admin.system.health.check") }

    // MARK: F12 restyle — charts
    //
    // Each chart's title, its empty-state line, and the VoiceOver label that reads the values aloud.

    static var paymentChartTitle: String { text("admin.payment.chart.title") }
    static var paymentChartEmpty: String { text("admin.payment.chart.empty") }

    static func paymentChartAccessibility(_ values: String) -> String {
        format("admin.payment.chart.a11y", values)
    }

    static var systemChartTitle: String { text("admin.system.chart.title") }
    static var systemChartEmpty: String { text("admin.system.chart.empty") }

    static func systemChartAccessibility(_ values: String) -> String {
        format("admin.system.chart.a11y", values)
    }

    static var chartCategoryAxis: String { text("admin.chart.axis.category") }
    static var chartCountAxis: String { text("admin.chart.axis.count") }
}
