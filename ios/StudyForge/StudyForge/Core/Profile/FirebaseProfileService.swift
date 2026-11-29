//
//  FirebaseProfileService.swift
//  StudyForge
//
//  The Firestore implementation of the profile write. The ONLY file in the profile stack
//  that imports Firebase.
//
//  It writes four fields plus a server timestamp — no more. The rule it answers to is an
//  allowlist (`onlyChanges(editableProfileFields())`, backend/firestore.rules), so an
//  extra key here does not persist quietly: it fails the whole write. `merge: true` is
//  the other half of that care — an update must not become a replace, or the `plan`,
//  `streak` and `badges` a Cloud Function owns would disappear the moment a student
//  corrects their major.
//
//  It also makes sure the document it writes INTO exists. A merge-write to a missing document
//  is a create, and the create rule pins `role` and `plan`, which no wizard step sends, so an
//  account without a document could not finish a single step. `ensureUserDocument` is that
//  bootstrap, defined once in `FirebaseAuthService` beside the sign-up write it mirrors.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

final class FirebaseProfileService: ProfileService, @unchecked Sendable {

    /// - Note: `@unchecked Sendable` for the SDK reference only. `Firestore` is documented
    ///   as safe for concurrent use but is not annotated `Sendable`, which the compiler
    ///   cannot verify. This type owns no other state.
    private let firestore: Firestore

    init(firestore: Firestore = Firestore.firestore()) {
        self.firestore = firestore
    }

    func saveAcademicProfile(_ profile: AcademicProfile) async throws {
        try await write([
            ProfileField.university: profile.university,
            ProfileField.major: profile.major,
            ProfileField.year: profile.year,
            ProfileField.courseIds: profile.courseIds,
        ])
    }

    func saveLearningStyle(_ style: LearningStyle) async throws {
        // `storageValue`, not `rawValue`: the two differ for `readWrite` and the stored one
        // is the documented vocabulary (docs/05 §3).
        try await write([ProfileField.learningStyle: style.storageValue])
    }

    func saveStudyGoals(_ goals: StudyGoals) async throws {
        // One write for both, so a rejection cannot leave the pair disagreeing — a study
        // time from this attempt and a target grade from the last one.
        try await write([
            ProfileField.weeklyStudyGoalHours: goals.weeklyStudyGoalHours,
            ProfileField.targetGrade: goals.targetGrade.storageValue,
        ])
    }

    func fetchProfile() async throws -> StoredProfile? {
        guard let uid = Auth.auth().currentUser?.uid else {
            throw ProfileError.notSignedIn
        }

        do {
            let snapshot = try await firestore
                .collection(FirebaseAuthService.usersCollection)
                .document(uid)
                .getDocument()

            // No document is a state, not a failure: a new account's `createdAt` write may
            // not have landed yet, and the gate treats it as "no profile yet".
            //
            // BUT a cache-only answer is not evidence of anything. Offline, the SDK serves the
            // read from its local cache and can report "no document" for one that exists on the
            // server. Treating that as "no profile" sends a COMPLETED student back into an empty
            // wizard - observed on a real device on 29 Nov 2026, minutes after the wizard had
            // saved: the app reopened at Step 1 with blank fields while the document on the server
            // still held university, major, learningStyle and goals. So a missing document that
            // came from the cache is reported as "we could not ask" (`.offline`), which the gate
            // maps to `.failed` and lets the student through, rather than as a missing profile.
            guard let document = snapshot.data() else {
                if snapshot.metadata.isFromCache {
                    throw ProfileError.offline
                }
                return nil
            }
            return StoredProfile(document: document)
        } catch {
            // A denied READ is a different defect from a denied write — it means the app
            // asked for a document it is not entitled to see, rather than naming a field the
            // allowlist does not — so it is reported as such.
            throw Self.map(error, onPermissionDenied: .readRejected(reference: "profile-read-denied"))
        }
    }

    /// The single write path, so every step of the wizard goes through the same guards.
    ///
    /// Duplicating this per step would mean duplicating the identity check, the server
    /// timestamp, `merge: true` and the error mapping — four chances to get one of them
    /// subtly different in the one copy nobody re-reads.
    ///
    /// - Parameter fields: field name → value. Names come from `ProfileField`, so this
    ///   write and the rules allowlist cannot drift apart.
    private func write(_ fields: [String: Any]) async throws {
        guard let user = Auth.auth().currentUser else {
            throw ProfileError.notSignedIn
        }
        let uid = user.uid

        // Stamped here rather than by each caller: `updatedAt` is writable but must not be
        // forgeable, and a client clock is trivially backdated.
        var body = fields
        body[ProfileField.updatedAt] = FieldValue.serverTimestamp()

        do {
            // A merge-write to a document that does not exist is a CREATE, and the create
            // rule demands `role` and `plan`, which no wizard step sends, because a profile
            // form has no business writing an entitlement. Without this line an account with no
            // document (one created in the Firebase console, or one whose sign-up write never
            // landed) cannot get past the wizard's FIRST step: every step fails with
            // PERMISSION_DENIED on a form that looks complete. Measured against the live
            // project: the same payload is 403 with no document and 200 with one.
            try await FirebaseAuthService.ensureUserDocument(in: firestore, for: user)

            // `merge: true` — an update must not become a replace, or the `plan`, `streak`
            // and `badges` a Cloud Function owns would vanish the moment a student corrects
            // their major.
            try await firestore
                .collection(FirebaseAuthService.usersCollection)
                .document(uid)
                .setData(body, merge: true)
        } catch {
            throw Self.map(error)
        }
    }

    /// Translates a Firestore failure into the app's vocabulary, so no screen has to know
    /// about `FirestoreErrorCode`.
    ///
    /// - Parameter rejection: what a `permissionDenied` means for the CALLER. The same
    ///   Firestore code stands for two different bugs — a write naming a field the allowlist
    ///   does not, or a read of a document the rules do not expose — so the caller names
    ///   which one it is rather than this function guessing.
    static func map(
        _ error: any Error,
        onPermissionDenied rejection: ProfileError = .writeRejected(reference: "profile-write-denied")
    ) -> ProfileError {
        let nsError = error as NSError

        // Connectivity surfaces as `URLError`, not as a Firestore error, so it is checked
        // first — the same ordering bug that makes "no internet" show up as "wrong
        // password" in so many apps.
        if let urlError = error as? URLError, urlError.code == .notConnectedToInternet {
            return .offline
        }

        guard nsError.domain == FirestoreErrorDomain,
              // Note the nested `.Code`: the ObjC `NS_ERROR_ENUM` imports as a namespace
              // type, unlike FirebaseAuth's flat `AuthErrorCode`. The SDK's own Swift
              // compile tests use this spelling.
              let code = FirestoreErrorCode.Code(rawValue: nsError.code) else {
            return .unknown(underlying: nsError.localizedDescription)
        }

        switch code {
        case .permissionDenied:
            // The interesting one, and the reason this function takes a parameter: a denial
            // means something different for a read than for a write, so the CALLER says
            // which it was. Either way it is our defect rather than the student's mistake,
            // so it is reported with a traceable reference, not as an access problem.
            return rejection
        case .unavailable, .deadlineExceeded:
            return .offline
        case .unauthenticated:
            return .notSignedIn
        default:
            return .unknown(underlying: nsError.localizedDescription)
        }
    }
}
