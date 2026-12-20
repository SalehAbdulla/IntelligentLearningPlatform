//
//  AccountRecovery.swift
//  StudyForge
//
//  F12 (K02) — an administrator's recovery WORKFLOW: what a user lost, what an admin has verified,
//  and what this app can and cannot actually do about it.
//
//  WHAT THIS CAN AND CANNOT DO — READ THIS FIRST
//  --------------------------------------------
//  This app holds the Firebase CLIENT SDK. It can send a password-reset link through Firebase's own
//  flow (`AuthService.sendPasswordReset`), and that is ALL it can do. It cannot change an account's
//  email address, and it cannot set a password — neither is possible without the Firebase ADMIN SDK,
//  which only a Cloud Function holds (M1's lane, and not deployed). So:
//
//    · forgotPassword     → recoverable, by re-sending Firebase's own reset link;
//    · lostEmailAccess    → NOT recoverable in this app, and the console says so rather than
//                           pretending. The dependency is an admin callable that changes the address
//                           after real identity verification.
//
//  WHAT IS DELIBERATELY ABSENT: there is no password field in this file, and there never will be. An
//  administrator cannot see a password, cannot set one, and cannot ask a user for one — the only
//  credential flow is Firebase's, which the app does not mediate.
//

import Foundation

/// What the user lost. The two cases need different remedies, and only one of them is available.
enum RecoveryRequestKind: String, Sendable, CaseIterable, Codable, Identifiable {
    /// They still reach their inbox; they cannot sign in.
    case forgotPassword

    /// They cannot reach the address on the account at all.
    case lostEmailAccess

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .forgotPassword: "key"
        case .lostEmailAccess: "envelope.badge.shield.half.filled"
        }
    }
}

/// The identity checks an administrator can truthfully attest to before touching an account.
///
/// ATTESTATION, NOT CRYPTOGRAPHY. This project has no identity provider, so the console records which
/// checks the admin actually performed and requires at least one before it will act. It is a record of
/// a human decision, and the audit line keeps that decision attributable — it is not a claim that the
/// app verified anybody.
enum RecoveryVerification: String, Sendable, CaseIterable, Codable, Identifiable {
    /// The requester matched the institution's record for the account (student number, cohort).
    case studentRecordMatched

    /// The requester answered on a second, known channel.
    case secondaryChannelConfirmed

    /// The requester was seen in person, or vouched for on an official channel.
    case inPersonOrVideoConfirmed

    var id: String { rawValue }
}

/// Where one request stands.
enum RecoveryCaseStatus: String, Sendable, CaseIterable, Codable, Identifiable {
    /// Opened, and no identity check recorded yet.
    case awaitingVerification

    /// Identity checks recorded, so a supported action may be taken.
    case verified

    /// The supported action was carried out.
    case resolved

    /// Needs a capability this app does not have, or was refused.
    case blocked

    var id: String { rawValue }

    /// Still being worked. Used to keep the queue's default view to open work.
    var isOpen: Bool { self == .awaitingVerification || self == .verified }
}

/// One administrator-assisted recovery request.
struct RecoveryCase: Identifiable, Equatable, Sendable, Codable {

    let id: String

    /// The name the admin was given, for attribution in the trail.
    var subjectName: String

    /// The address ON THE ACCOUNT. Read-only to this console: an admin never changes it, because
    /// changing it needs the Admin SDK — and it is the address Firebase sends its link to.
    var subjectEmail: String

    var kind: RecoveryRequestKind

    /// The identity checks the admin attests to have performed.
    var verifications: Set<RecoveryVerification>

    /// Free note, for the audit trail.
    var note: String

    var status: RecoveryCaseStatus

    let openedAt: Date

    /// When the request reached a terminal state.
    var resolvedAt: Date?

    init(
        id: String = UUID().uuidString,
        subjectName: String,
        subjectEmail: String,
        kind: RecoveryRequestKind,
        verifications: Set<RecoveryVerification> = [],
        note: String = "",
        status: RecoveryCaseStatus = .awaitingVerification,
        openedAt: Date = .now,
        resolvedAt: Date? = nil
    ) {
        self.id = id
        self.subjectName = subjectName
        self.subjectEmail = subjectEmail
        self.kind = kind
        self.verifications = verifications
        self.note = note
        self.status = status
        self.openedAt = openedAt
        self.resolvedAt = resolvedAt
    }

    /// Whether at least one identity check has been recorded.
    var isIdentityVerified: Bool { !verifications.isEmpty }

    /// Whether THIS APP can carry out the remedy.
    ///
    /// A forgotten password is recoverable through Firebase's own reset link. Lost EMAIL access is
    /// not: changing the address on an account requires the Firebase Admin SDK, so this returns
    /// `false` and the console refuses with that reason instead of inventing a path.
    var isActionableInApp: Bool { kind == .forgotPassword }
}

/// Reads and writes the recovery requests.
protocol AccountRecoveryStore: Sendable {

    /// Every request, newest first.
    func cases() async throws -> [RecoveryCase]

    /// Stores a request, replacing any existing one with the same id.
    func save(_ recoveryCase: RecoveryCase) async throws
}

/// Failures from the recovery layer, in the app's own vocabulary.
typealias AccountRecoveryError = AdminError
