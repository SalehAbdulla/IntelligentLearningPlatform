//
//  AccountRecoveryViewModel.swift
//  StudyForge
//
//  F12 (K02) — the administrator's recovery console.
//
//  THE TWO GATES, IN ORDER
//  -----------------------
//  Every sensitive action passes them in this sequence, and neither can be skipped by a caller:
//
//    1. CAPABILITY — is this remedy something the app can actually perform? A forgotten password is;
//       lost email access is not, and asking for one is refused with the reason rather than a
//       fabricated path.
//    2. IDENTITY  — has the admin recorded at least one check? Nothing is done to an account before
//       that, so "verify the user's identity before sensitive account changes" is a rule in the code
//       rather than a line in a document.
//
//  WHAT IS NEVER HERE: a password. The console cannot read one, cannot set one, and never asks a user
//  for one. The only credential flow is Firebase's own reset link, sent to the address on the account.
//

import Foundation

@MainActor
@Observable
final class AccountRecoveryViewModel {

    // MARK: Bound form state

    var draftName = ""
    var draftEmail = ""
    var draftKind: RecoveryRequestKind = .forgotPassword
    var draftNote = ""

    // MARK: Derived state

    private(set) var state: LoadState<[RecoveryCase]> = .idle
    private(set) var error: AppError?

    /// Why the open-case form was refused before anything was written.
    private(set) var formError: String?

    /// Shown after an action succeeded, naming it.
    private(set) var confirmation: String?

    /// Why an action was refused. Distinct from `error`: a refusal is a decision, an error is a fault.
    private(set) var refusal: String?

    private let store: any AccountRecoveryStore
    private let audit: any AIConfigurationStore
    private let auth: any AuthService

    let actorName: String

    /// The authority is the server-side role; this is the client's own refusal so the console never
    /// offers an action the account may not take.
    let actorRole: AppRole

    init(
        store: any AccountRecoveryStore,
        audit: any AIConfigurationStore,
        auth: any AuthService,
        actorName: String,
        actorRole: AppRole
    ) {
        self.store = store
        self.audit = audit
        self.auth = auth
        self.actorName = actorName
        self.actorRole = actorRole
    }

    // MARK: Derived

    var cases: [RecoveryCase] { state.value ?? [] }
    var isLoading: Bool { state.isLoading }
    var canRecover: Bool { actorRole == .admin }

    /// The checks recorded on a case, in the enum's canonical order, for display and for the trail.
    func recordedVerifications(_ recoveryCase: RecoveryCase) -> [RecoveryVerification] {
        RecoveryVerification.allCases.filter { recoveryCase.verifications.contains($0) }
    }

    // MARK: Copy

    var title: String { AdminCopy.recoveryTitle }
    var emptyTitle: String { AdminCopy.recoveryEmptyTitle }
    var emptyBody: String { AdminCopy.recoveryEmptyBody }
    var newHeading: String { AdminCopy.recoveryNewHeading }
    var namePlaceholder: String { AdminCopy.recoveryNamePlaceholder }
    var emailPlaceholder: String { AdminCopy.recoveryEmailPlaceholder }
    var notePlaceholder: String { AdminCopy.recoveryNotePlaceholder }
    var openActionTitle: String { AdminCopy.recoveryOpenAction }
    var verifyHeading: String { AdminCopy.recoveryVerifyHeading }
    var checklistNotice: String { AdminCopy.recoveryChecklistNotice }
    var noPasswordNotice: String { AdminCopy.recoveryNoPasswordNotice }
    var actionHeading: String { AdminCopy.recoveryActionHeading }
    var sendResetTitle: String { AdminCopy.recoverySendResetAction }
    var markBlockedTitle: String { AdminCopy.recoveryMarkBlockedAction }
    var subjectLabel: String { AdminCopy.recoverySubjectLabel }
    var statusLabel: String { AdminCopy.recoveryStatusLabel }
    var openedLabel: String { AdminCopy.recoveryOpenedLabel }
    var notAuthorizedTitle: String { AdminCopy.recoveryNotAuthorized }

    /// The dependency stated where a remedy is unavailable, so the screen explains the gap rather than
    /// offering a control that cannot work.
    var blockedNotice: String { AdminCopy.recoveryBlockedLostEmail }

    func kindTitle(_ kind: RecoveryRequestKind) -> String { AdminCopy.recoveryKind(kind) }
    func kindTitle(_ recoveryCase: RecoveryCase) -> String { AdminCopy.recoveryKind(recoveryCase.kind) }
    func statusTitle(_ status: RecoveryCaseStatus) -> String { AdminCopy.recoveryStatus(status) }
    func verificationTitle(_ verification: RecoveryVerification) -> String {
        AdminCopy.recoveryVerification(verification)
    }
    func openedTitle(_ recoveryCase: RecoveryCase) -> String {
        recoveryCase.openedAt.formatted(date: .abbreviated, time: .shortened)
    }

    func clearFeedback() {
        formError = nil
        confirmation = nil
        refusal = nil
    }

    // MARK: Loading

    func load() async {
        guard canRecover else {
            state = .failed(.notPermitted)
            error = .notPermitted
            return
        }

        state = .loading
        error = nil
        do {
            let cases = try await store.cases()
            state = cases.isEmpty ? .empty : .loaded(cases)
        } catch {
            let appError = AppError.from(error)
            state = .failed(appError)
            // Set BOTH: the screen renders `error`, and a failed read must say so rather than fall
            // through to the "no requests" empty state, which is a different fact.
            self.error = appError
        }
    }

    // MARK: Opening a request

    /// Records a new recovery request. The address is stored as the address ON THE ACCOUNT; it is
    /// never a new one, because changing it needs the Admin SDK.
    @discardableResult
    func openCase() async -> Bool {
        clearFeedback()

        guard canRecover else {
            refusal = AdminCopy.recoveryNotAuthorized
            return false
        }

        let name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        let email = draftEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, AuthInput.isPlausibleEmail(email) else {
            formError = AdminCopy.recoveryFormIncomplete
            return false
        }

        let opened = RecoveryCase(
            subjectName: name,
            subjectEmail: email,
            kind: draftKind,
            note: draftNote.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        do {
            try await store.save(opened)
        } catch {
            self.error = AppError.from(error)
            return false
        }

        draftName = ""
        draftEmail = ""
        draftNote = ""
        draftKind = .forgotPassword
        await load()
        return true
    }

    /// Records one identity check on a case, moving it out of `awaitingVerification`.
    @discardableResult
    func record(_ verification: RecoveryVerification, for recoveryCase: RecoveryCase) async -> Bool {
        clearFeedback()

        guard canRecover else {
            refusal = AdminCopy.recoveryNotAuthorized
            return false
        }
        guard let current = cases.first(where: { $0.id == recoveryCase.id }) else { return false }

        var updated = current
        updated.verifications.insert(verification)
        if updated.status == .awaitingVerification { updated.status = .verified }

        do {
            try await store.save(updated)
        } catch {
            self.error = AppError.from(error)
            return false
        }

        await load()
        return true
    }

    // MARK: The supported action, and its refusals

    /// Sends Firebase's own password-reset link for a case whose identity checks are recorded.
    ///
    /// THE ONLY CREDENTIAL FLOW, and it belongs to Firebase: the admin does not learn, choose or
    /// transmit a password, and the link goes to the address on the account. A case that this app
    /// cannot remedy — lost email access — is refused with the reason and recorded as such.
    @discardableResult
    func sendPasswordReset(for recoveryCase: RecoveryCase) async -> Bool {
        clearFeedback()

        guard canRecover else {
            refusal = AdminCopy.recoveryNotAuthorized
            return false
        }
        guard let current = cases.first(where: { $0.id == recoveryCase.id }) else { return false }

        // GATE 1 — capability. Refused loudly, and recorded, rather than half-done.
        guard current.isActionableInApp else {
            refusal = AdminCopy.recoveryBlockedLostEmail
            await record(
                status: .blocked,
                reason: AdminCopy.recoveryBlockedLostEmail,
                verification: false,
                for: current,
                action: .accountRecoveryRefused
            )
            return false
        }

        // GATE 2 — identity. Nothing happens to the account first.
        guard current.isIdentityVerified else {
            refusal = AdminCopy.recoveryRefusedNotVerified
            return false
        }

        do {
            try await auth.sendPasswordReset(to: current.subjectEmail)
        } catch {
            self.error = AppError.from(error)
            return false
        }

        await record(
            status: .resolved,
            reason: AdminCopy.recoveryResolved,
            verification: true,
            for: current,
            action: .accountRecoveryActioned
        )
        confirmation = AdminCopy.recoveryResolved
        return true
    }

    /// Marks a case unrecoverable here — the honest outcome for a request this app cannot serve.
    @discardableResult
    func markUnrecoverable(_ recoveryCase: RecoveryCase) async -> Bool {
        clearFeedback()

        guard canRecover else {
            refusal = AdminCopy.recoveryNotAuthorized
            return false
        }
        guard let current = cases.first(where: { $0.id == recoveryCase.id }) else { return false }

        let didRecord = await record(
            status: .blocked,
            reason: AdminCopy.recoveryBlockedLostEmail,
            verification: true,
            for: current,
            action: .accountRecoveryRefused
        )
        if didRecord { confirmation = AdminCopy.recoveryBlockedConfirmation }
        return didRecord
    }

    /// Saves the new state, then writes the audit line.
    ///
    /// The checks the admin actually recorded are folded into the trail's detail, so the line says not
    /// only WHAT was done but on what basis — which is the whole value of an audit entry for an action
    /// taken against somebody's account.
    ///
    /// The two failures are reported APART: a failed save changes nothing, while a failed audit write
    /// leaves an action nobody can trace, so both are surfaced. The error is set after `load()`, which
    /// clears it at the top.
    @discardableResult
    private func record(
        status: RecoveryCaseStatus,
        reason: String,
        verification: Bool,
        for recoveryCase: RecoveryCase,
        action: AuditAction
    ) async -> Bool {
        var updated = recoveryCase
        updated.status = status
        if status == .resolved || status == .blocked { updated.resolvedAt = .now }

        do {
            try await store.save(updated)
        } catch {
            let appError = AppError.from(error)
            await load()
            self.error = appError
            return false
        }

        let checks = verification
            ? recordedVerifications(updated).map { AdminCopy.recoveryVerification($0) }.joined(separator: ", ")
            : "none"

        do {
            try await audit.record(AuditEntry(
                action: action,
                actorName: actorName,
                detail: "\(recoveryCase.subjectName) <\(recoveryCase.subjectEmail)>: \(reason) [checks: \(checks)]"
            ))
        } catch {
            let appError = AppError.from(error)
            await load()
            self.error = appError
            return false
        }

        await load()
        return true
    }
}

