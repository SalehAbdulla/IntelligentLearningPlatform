//
//  ModerationQueueViewModel.swift
//  StudyForge
//
//  Presentation logic for K04 (`112_Admin_Moderation_Queue_{M4}`) and the decision panel K05
//  (`113_Admin_FlaggedReports_{M4}`) requires (docs/03 section K).
//
//  WHY EVERY DECISION DEMANDS A REASON
//  ----------------------------------
//  K05 makes the reason mandatory, and the reason is the whole point: "removed by an admin" is not an
//  audit line, "removed because it doxxed a classmate" is. The decision write is refused until a reason
//  exists, so a record can never be created without one rather than relying on a reviewer to notice.
//

import Foundation

/// The decisions an admin can record on a report (K04's action row).
enum ModerationDecision: String, CaseIterable, Sendable, Identifiable {
    case keep
    case remove
    case escalate

    var id: String { rawValue }

    var title: String {
        switch self {
        case .keep: L10n.adminModerationKeep.string
        case .remove: L10n.adminModerationRemove.string
        case .escalate: L10n.adminModerationEscalate.string
        }
    }

    /// What the decision means, shown under the action so it cannot be tapped blindly.
    var body: String {
        switch self {
        case .keep: L10n.adminModerationKeepBody.string
        case .remove: L10n.adminModerationRemoveBody.string
        case .escalate: L10n.adminModerationEscalateBody.string
        }
    }

    /// The status the report takes once the decision is recorded.
    var resultingStatus: ReportStatus {
        switch self {
        case .keep: .approved
        case .remove: .removed
        case .escalate: .escalated
        }
    }

    /// The audit action the decision writes, so the trail names the decision rather than "moderated".
    var auditAction: AuditAction {
        switch self {
        case .keep: .moderationApproved
        case .remove: .moderationRemoved
        case .escalate: .moderationEscalated
        }
    }

    var isDestructive: Bool { self == .remove }
}

/// A decision that WAS applied but whose `applied` audit record could not be written.
///
/// WHY THIS IS KEPT AT ALL
/// -----------------------
/// A moderation decision is two writes to two different stores — the decision to `reports/{id}`, the
/// record to the local `AIConfigurationStore` — and no client can make them atomic. When the record
/// append fails AFTER the decision has landed, the honest state is "applied, but unrecorded": the report
/// is decided and exactly one append is still outstanding.
///
/// Everything needed to write that ONE append is captured here, including the ORIGINAL correlation id,
/// so the record it produces is the one the attempt has been waiting for rather than the start of a new
/// attempt. Nothing else about the lifecycle is repeated.
struct PendingAuditRecovery: Identifiable, Equatable, Sendable {

    /// The report whose decision was applied.
    let reportID: String

    /// The decision that was applied, so the appended record names the same action.
    let decision: ModerationDecision

    /// The reason the admin gave, exactly as it was written to the report and into the `attempted` line.
    let reason: String

    /// The correlation id of the attempt this record completes. REUSED, never replaced.
    let correlationID: String

    /// The reported content's title — the first part of the audit line's detail.
    let contentTitle: String

    var id: String { reportID }

    /// The id the missing record must carry.
    ///
    /// The same value `appendLifecycle` would have used (`"<correlationID>-applied"`), so the recovered
    /// entry is indistinguishable from one written at decision time.
    var recordID: String { "\(correlationID)-\(AuditOutcome.applied.rawValue)" }

    /// The audit line's detail, rebuilt from the same three inputs `decide` used.
    ///
    /// Derived rather than stored, so the item cannot carry a detail that disagrees with its own
    /// decision and reason. A test pins that it reproduces the `attempted` line's detail exactly.
    var detail: String { "\(contentTitle): \(decision.title) - \(reason)" }
}

@MainActor
@Observable
final class ModerationQueueViewModel {

    // MARK: Bound state

    var reasonFilter: ReportReason?

    /// Whether already-decided reports stay in the list. Off by default: the queue's job is the
    /// remaining work, and a decided item sitting among pending ones slows that down.
    var showsDecided = false

    /// Set when a decision is attempted with no reason. Cleared by `clearActionFeedback`.
    ///
    /// The reason STRING itself is held by the detail sheet, not the model: only the sheet edits it, and
    /// keeping it there means switching reports cannot carry the previous reason over. The model keeps
    /// the validation RESULT, which is the part the model owns.
    private(set) var reasonError: String?

    /// Set when a decision is refused for a reason OTHER than a missing reason — today, that the caller
    /// is not an administrator. Cleared at the start of every attempt.
    ///
    /// The refusal lives beside `reasonError` rather than in it, because the two are different facts: a
    /// missing reason is something the admin can fix and retry, whereas "not an administrator" is not.
    private(set) var validationMessage: String?

    // MARK: Derived state

    private(set) var state: LoadState<[ContentReport]> = .idle
    private(set) var error: AppError?

    private let store: any ModerationStore
    private let audit: any AIConfigurationStore

    /// The signed-in admin's name, so the trail is attributable.
    let actorName: String

    /// The signed-in admin's role, so a moderation action can refuse a caller who is not an admin.
    ///
    /// The AUTHORITY for this is the server: `backend/firestore.rules` permits an update to
    /// `reports/{id}` only `if isAdmin()`, read from the custom claim the client cannot set. This guard
    /// is the client's own refusal so the UI never offers an action the server would reject — defence in
    /// depth, not the protection itself.
    let actorRole: AppRole

    init(store: any ModerationStore, audit: any AIConfigurationStore, actorName: String, actorRole: AppRole) {
        self.store = store
        self.audit = audit
        self.actorName = actorName
        self.actorRole = actorRole
    }

    // MARK: Derived

    var reports: [ContentReport] { state.value ?? [] }
    var isLoading: Bool { state.isLoading }

    /// The reports the current filter leaves visible.
    ///
    /// A decided report is normally hidden, because the queue's job is the remaining REVIEW work.
    /// A report with a pending audit recovery is the exception: its decision is done but its record is
    /// not, so it is still open work — and hiding it would leave the admin no route back to the retry.
    var visibleReports: [ContentReport] {
        reports
            .filter { showsDecided || $0.isPending || hasPendingAuditRecovery($0.id) }
            .filter { reasonFilter == nil || $0.reason == reasonFilter }
    }

    /// How many reports still need a decision.
    var openCount: Int { reports.filter(\.isPending).count }

    /// True when reports exist but the filter hid them all, a different state from an empty queue.
    var isFilteredEmpty: Bool { !reports.isEmpty && visibleReports.isEmpty }

    /// One report by id, re-read so the detail sheet reflects a decision the moment it is saved.
    func report(id: String) -> ContentReport? { reports.first { $0.id == id } }

    /// Whether this session may record a decision.
    ///
    /// Only an administrator may, matching `backend/firestore.rules`, which permits a `reports/{id}`
    /// update only `if isAdmin()`. The link into the admin area is already admin-gated, so this is the
    /// second lock on the same door: the model refuses even if a future call site forgets to.
    var canModerate: Bool { actorRole == .admin }

    // MARK: In-flight

    /// The reports with a decision in flight on this screen.
    ///
    /// A CLIENT-SIDE guard for ONE device and ONE view model: it stops a double-tap from starting a
    /// second decision on the same report while the first is still running. It is NOT a lock and NOT a
    /// transaction — it cannot see another admin on another device — and that limitation is deliberate
    /// and documented rather than papered over.
    private(set) var processingReportIDs: Set<String> = []

    /// Whether a decision for this report is currently in flight.
    func isProcessing(_ reportID: String) -> Bool { processingReportIDs.contains(reportID) }

    // MARK: Audit recovery

    /// The applied decisions whose `applied` audit record is still missing, keyed by report id.
    ///
    /// WHY IT LIVES ON THE VIEW MODEL AND NOT ON THE SHEET
    /// ---------------------------------------------------
    /// `ModerationReportDetailSheet` is built with the LIST's view model, so state held here outlives
    /// the sheet being closed and outlives a `load()`. Holding it on the sheet would discard it the
    /// moment the panel was dismissed — exactly the silent loss this exists to prevent.
    ///
    /// IN-MEMORY ONLY — NOT DURABLE ACROSS APP TERMINATION. There is no F12 store for outstanding work:
    /// `AIConfigurationStore` holds the append-only trail and `ModerationStore` the reports, and neither
    /// can carry a pending operation. What DOES survive a restart is the trail itself — the unresolved
    /// `attempted` line stays on disk — so the fact that a record is missing remains visible in K08 even
    /// though the one-tap recovery does not. That limitation is real and is not papered over.
    private(set) var pendingAuditRecoveries: [String: PendingAuditRecovery] = [:]

    /// The reports whose recovery append is in flight, so a double-tap cannot submit it twice.
    private(set) var recoveringReportIDs: Set<String> = []

    /// The failure from the LAST recovery attempt, so the recovery panel can say the retry did not work
    /// while keeping the action available. Cleared when an attempt starts and when one succeeds.
    private(set) var auditRecoveryError: AppError?

    /// The pending recovery for a report, or `nil` when its audit record is complete.
    ///
    /// This is the distinct state that separates "applied and recorded" from "applied, record missing".
    func pendingAuditRecovery(for reportID: String) -> PendingAuditRecovery? {
        pendingAuditRecoveries[reportID]
    }

    func hasPendingAuditRecovery(_ reportID: String) -> Bool {
        pendingAuditRecoveries[reportID] != nil
    }

    /// How many applied decisions are still waiting for their audit record.
    var pendingAuditRecoveryCount: Int { pendingAuditRecoveries.count }

    /// Whether a recovery append for this report is in flight.
    func isRecovering(_ reportID: String) -> Bool { recoveringReportIDs.contains(reportID) }

    // MARK: Copy

    var title: String { L10n.adminModerationTitle.string }
    var emptyTitle: String { L10n.adminModerationEmptyTitle.string }
    var emptyBody: String { L10n.adminModerationEmptyBody.string }
    var filteredEmptyTitle: String { L10n.adminModerationFilteredEmptyTitle.string }
    var filteredEmptyBody: String { L10n.adminModerationFilteredEmptyBody.string }
    var allReasonsTitle: String { L10n.adminModerationFilterAll.string }
    var contentLabel: String { L10n.adminModerationContentLabel.string }
    var reporterLabel: String { L10n.adminModerationReporterLabel.string }
    var reasonLabel: String { L10n.adminModerationReasonLabel.string }
    var decideHeading: String { L10n.adminModerationDecideHeading.string }
    var reasonPlaceholder: String { L10n.adminModerationReasonPlaceholder.string }
    var showDecidedTitle: String { L10n.adminModerationShowDecided.string }
    var detailTitle: String { L10n.adminModerationDetailTitle.string }
    var statusLabel: String { L10n.adminModerationStatusLabel.string }
    var ageLabel: String { L10n.adminModerationAgeLabel.string }
    var decisionLabel: String { L10n.adminModerationDecisionLabel.string }

    /// Shown when a decision is refused because the caller is not an administrator.
    ///
    /// F12's own table (`AdminCopy`), because the shared `L10n` catalogue is the project level's lane.
    var notAuthorizedTitle: String { AdminCopy.moderationNotAuthorized }

    /// Shown when the report a detail sheet was opened for is no longer in the queue — deleted, or gone
    /// from a reload. The same shape as K03's "account gone" sentence: a blank sheet reads as a bug.
    var reportGoneTitle: String { AdminCopy.moderationReportGone }

    /// Shown when a second decision for the same report is refused because one is already in flight.
    var alreadyProcessingTitle: String { AdminCopy.moderationAlreadyProcessing }

    /// Shown in place of the controls while this report's decision is being recorded.
    var processingTitle: String { AdminCopy.moderationProcessing }

    // MARK: Audit recovery copy (K05)

    /// The exact wording for "the decision landed, its record did not".
    var auditRecoveryMessage: String { AdminCopy.moderationAuditRecovery }

    /// The dedicated action — never a generic "Try again", which would misdescribe the state.
    var auditRecoveryRetryTitle: String { AdminCopy.moderationAuditRecoveryRetry }

    /// Shown when a recovery attempt itself fails, so the admin knows the action is still retryable.
    var auditRecoveryFailedTitle: String { AdminCopy.moderationAuditRecoveryFailed }

    /// The queue-level notice, so outstanding work is discoverable after the sheet is closed.
    func auditRecoveryQueueNoticeTitle() -> String {
        AdminCopy.moderationAuditRecoveryQueueNotice(pendingAuditRecoveryCount)
    }

    func openCountTitle() -> String { L10n.adminModerationOpenCount.string(openCount) }
    func reasonTitle(_ report: ContentReport) -> String { report.reason.title }
    func kindTitle(_ report: ContentReport) -> String { report.kind.title }
    func statusTitle(_ report: ContentReport) -> String { report.status.title }

    /// "Reported by Sara Ali", the attribution line under a queue row.
    func reporterTitle(_ report: ContentReport) -> String {
        L10n.adminModerationReportedBy.string(report.reporterName)
    }

    /// "Today" or "3 days ago", so an old report stands out from a fresh one.
    func ageTitle(_ report: ContentReport, now: Date = .now) -> String {
        let days = report.ageDays(now: now)
        return days == 0
            ? L10n.adminModerationAgeToday.string
            : L10n.adminModerationAgeDays.string(days)
    }

    // MARK: Loading

    func load() async {
        state = .loading
        error = nil
        do {
            let reports = try await store.reports()
            state = reports.isEmpty ? .empty : .loaded(reports)
        } catch {
            let appError = AppError.from(error)
            state = .failed(appError)
            // Set BOTH. The screen renders `error`, and a queue read that FAILED must say so rather than
            // fall through to the "no reports" empty state, which is a different fact entirely. This
            // mirrors `AdminUsersViewModel.load()`.
            self.error = appError
        }
    }

    // MARK: Decisions

    /// Records a decision on a report as an append-only LIFECYCLE.
    ///
    /// Returns `true` only when the report was saved AND its outcome was recorded, so the caller can
    /// keep the detail sheet open rather than dismiss it over a write that did not happen.
    ///
    /// THREE CONDITIONS ARE REFUSED BEFORE ANY WRITE:
    ///  · the caller must be an administrator — the server enforces the same on `reports/{id}`;
    ///  · a decision for this report must not already be in flight on this screen;
    ///  · the reason must not be empty — K05 makes it mandatory, and the reason is the whole point:
    ///    "removed by an admin" is not an audit line, "removed because it doxxed a classmate" is.
    ///
    /// WHY A LIFECYCLE AND NOT ONE LINE
    /// --------------------------------
    /// The decision and the trail live in two different stores — the report in `reports/{id}`, the trail
    /// in the local `AIConfigurationStore` — and no client can make them atomic (`firestore.rules` denies
    /// every client write to `auditLog`). So a single completed-looking line, written either side of the
    /// save, has to lie about one of the two failure orders:
    ///
    ///   · log-then-save → a failed save leaves a completed-looking line for a decision that never
    ///     happened;
    ///   · save-then-log → a failed log leaves a decision nobody can trace.
    ///
    /// Recording the lifecycle instead as TWO append-only records that share a correlation id removes
    /// the lie, because both halves of the invariant then hold at once:
    ///
    ///   · no decision without a record — the `attempted` record is durable before the save;
    ///   · no completed record without a decision — only the `applied` record claims an effect, and it
    ///     is written after the save returns.
    ///
    /// The residual is honest and visible: if the OUTCOME record itself cannot be written, the attempt
    /// stays UNRESOLVED in the trail (never silently promoted to `applied`) and the failure is surfaced
    /// to the admin. A retry starts a NEW attempt, so the eventual outcome is a separate record rather
    /// than a reuse of the failed one.
    @discardableResult
    func decide(_ decision: ModerationDecision, for report: ContentReport, reason: String) async -> Bool {
        validationMessage = nil
        reasonError = nil

        guard canModerate else {
            validationMessage = AdminCopy.moderationNotAuthorized
            return false
        }

        // One decision in flight per report. The check and the mark are synchronous on the main actor,
        // with no suspension between them, so a second call cannot slip in between.
        guard !processingReportIDs.contains(report.id) else {
            validationMessage = AdminCopy.moderationAlreadyProcessing
            return false
        }
        processingReportIDs.insert(report.id)
        defer { processingReportIDs.remove(report.id) }

        let trimmed = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            reasonError = L10n.adminModerationReasonRequired.string
            return false
        }

        var updated = report
        updated.status = decision.resultingStatus
        updated.decisionReason = trimmed

        let correlationID = Self.newCorrelationID(for: report, decision: decision)
        let detail = "\(report.contentTitle): \(decision.title) - \(trimmed)"

        // 1. The ATTEMPT, durable before the report is touched, so a decision can never exist without a
        //    record of who asked for it, what, and why. If it cannot be written, nothing is applied.
        if let auditError = await appendLifecycle(
            .attempted, decision: decision, detail: detail, correlationID: correlationID
        ) {
            self.error = auditError
            return false
        }

        // 2. The DECISION.
        do {
            try await store.save(updated)
        } catch {
            let saveError = AppError.from(error)
            // The decision did NOT land, so its attempt is resolved as FAILED rather than left looking
            // as though it might have applied. If even that record cannot be written, the attempt stays
            // unresolved — which the trail shows as such — and the audit failure is what the admin sees.
            let outcomeError = await appendLifecycle(
                .failed, decision: decision, detail: detail, correlationID: correlationID
            )
            await load()
            self.error = outcomeError ?? saveError
            return false
        }

        // 3. The OUTCOME, as a SEPARATE record with its own id — never suppressed by the attempt's id —
        //    so the completion is always traceable even after a failed first attempt.
        let outcomeError = await appendLifecycle(
            .applied, decision: decision, detail: detail, correlationID: correlationID
        )
        await load()
        if outcomeError != nil {
            // The DECISION is applied; only its record is missing. That is not something the admin can
            // fix by deciding again — the report is no longer pending — so the outstanding append is
            // preserved for the dedicated recovery action instead.
            //
            // No generic `error` is set: a "Try again" that reloaded the queue would misdescribe the
            // state. The recovery panel states exactly what happened, and its one action appends the
            // missing record and nothing else.
            pendingAuditRecoveries[report.id] = PendingAuditRecovery(
                reportID: report.id,
                decision: decision,
                reason: trimmed,
                correlationID: correlationID,
                contentTitle: report.contentTitle
            )
            return false
        }
        // The record landed, so no recovery is outstanding for this report.
        pendingAuditRecoveries[report.id] = nil
        return true
    }

    // MARK: Audit recovery

    /// Appends the missing `applied` record for a decision that WAS applied.
    ///
    /// This is the ONLY thing the recovery does. It does not write the report, it appends no `attempted`
    /// or `failed` line, and it REUSES the attempt's original correlation id — so the record it produces
    /// is the one the attempt has been waiting for rather than the start of a new lifecycle.
    ///
    /// The pending item is cleared ONLY after the append succeeds, so a failure leaves the action
    /// available to try again.
    ///
    /// - Returns: `true` when the record was appended and the pending item cleared.
    @discardableResult
    func retryAuditRecording(for reportID: String) async -> Bool {
        guard let pending = pendingAuditRecoveries[reportID] else { return false }

        // One recovery in flight per report. The check and the mark are synchronous on the main actor,
        // with no suspension between them, and the `defer` releases it on every path.
        guard !recoveringReportIDs.contains(reportID) else { return false }
        recoveringReportIDs.insert(reportID)
        defer { recoveringReportIDs.remove(reportID) }

        auditRecoveryError = nil

        // The exact record the attempt was waiting for: same id, same correlation id, same action,
        // actor, detail and outcome. No report is touched.
        do {
            try await audit.record(AuditEntry(
                id: pending.recordID,
                action: pending.decision.auditAction,
                actorName: actorName,
                detail: pending.detail,
                outcome: .applied,
                correlationID: pending.correlationID
            ))
        } catch {
            auditRecoveryError = AppError.from(error)
            return false
        }

        pendingAuditRecoveries[reportID] = nil
        return true
    }

    /// Appends ONE record of a moderation lifecycle.
    ///
    /// The record id is `"<correlationID>-<outcome>"`, so the steps of an attempt are DISTINCT entries.
    /// That is deliberate: a later `applied` record must never be suppressed because an earlier
    /// `attempted` record happens to share an identifier with it, which is exactly the bug a single
    /// reused id would reintroduce.
    ///
    /// - Returns: the error when the append failed, or `nil` when it was written. The caller sets
    ///   `error` from the result AFTER any `load()`, because `load()` clears `error` at the top.
    private func appendLifecycle(
        _ outcome: AuditOutcome,
        decision: ModerationDecision,
        detail: String,
        correlationID: String
    ) async -> AppError? {
        do {
            try await audit.record(AuditEntry(
                id: "\(correlationID)-\(outcome.rawValue)",
                action: decision.auditAction,
                actorName: actorName,
                detail: detail,
                outcome: outcome,
                correlationID: correlationID
            ))
            return nil
        } catch {
            return AppError.from(error)
        }
    }

    /// A fresh id for ONE moderation attempt.
    ///
    /// NEW for every attempt rather than derived from the report alone: a retry after a failure has to
    /// be a traceable new attempt, not a silent reuse of the one that failed. The report and the
    /// decision stay in the string so a trail reader can see what the attempt was about without a join;
    /// the UUID is what keeps two attempts on the same report distinguishable, so the second attempt's
    /// `applied` record is a separate entry rather than a suppressed duplicate.
    private static func newCorrelationID(for report: ContentReport, decision: ModerationDecision) -> String {
        "moderation-\(report.id)-\(decision.rawValue)-\(UUID().uuidString)"
    }

    /// Clears the decision feedback, so a fresh attempt starts clean rather than showing the previous
    /// result while the admin lines up the next one.
    func clearActionFeedback() {
        reasonError = nil
        validationMessage = nil
    }
}

