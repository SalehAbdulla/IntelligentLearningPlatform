//
//  StudentDirectory.swift
//  StudyForge
//
//  F11 — where the course roster's "Add student" picker finds REAL student accounts, and the
//  seam that hides WHERE (docs/02 F11 step 2: "Build roster (invite / code / import)").
//
//  WHY A DIRECTORY AND NOT A TYPED NAME
//  ------------------------------------
//  The roster used to be filled by typing a name and a student number, which minted a made-up uid
//  (`invited_<uuid>`) that no account could ever sign in as. The row looked enrolled and the student
//  never was: `enrollments/{uid_courseId}` and `courses/{courseId}.enrolledUids` were keyed on an
//  identity that did not exist, so nothing the student did could ever appear on the roster and the
//  student could never open the course. A course membership has to be keyed on the account's real
//  Firebase uid — the same identity `firestore.rules` checks in `uid() in resource.data.enrolledUids`
//  and `enrollments/{uid_courseId}`.
//
//  WHO MAY READ THE DIRECTORY
//  --------------------------
//  `users/{uid}` is readable by its owner, a tutor and an admin (`allow read: if isSelf(userId) ||
//  isTutor() || isAdmin()`), so a tutor may list the cohort. A student calling this gets nothing
//  back from the rules rather than a directory — authorisation stays server-side.
//
//  WHY THE DEFAULT OFFERS NOBODY
//  ----------------------------
//  `UnavailableStudentDirectory` returns an empty list rather than sample classmates: a build with
//  no directory (previews, tests, a build with no Firebase project) shows its honest "nothing to
//  pick" state instead of inviting people who do not exist. That is the same convention as
//  `UnavailableFolderMemberDirectory` in F08.
//

import Foundation
import FirebaseFirestore

/// A real student account the tutor can add to a course roster.
struct StudentCandidate: Identifiable, Equatable, Sendable {

    /// The account's Firebase Auth uid — the identity the enrolment is keyed on.
    let uid: String

    /// The name to show in the picker and to snapshot onto the enrolment.
    let displayName: String

    /// The account address, shown as the secondary line so two classmates with the same name are
    /// told apart.
    let email: String

    var id: String { uid }

    init(uid: String, displayName: String, email: String) {
        self.uid = uid
        self.displayName = displayName
        self.email = email
    }
}

/// Searches the cohort's student accounts.
protocol StudentDirectory: Sendable {

    /// Student accounts matching `query`. An empty query returns the whole directory (capped by the
    /// implementation).
    ///
    /// - Throws: `TutorError` when the directory cannot be read. The picker shows the error and a
    ///   retry rather than pretending the cohort is empty.
    func students(matching query: String) async throws -> [StudentCandidate]
}

/// The directory a build with no cohort source has: nobody.
struct UnavailableStudentDirectory: StudentDirectory {
    func students(matching query: String) async throws -> [StudentCandidate] { [] }
}

/// A `StudentDirectory` held in memory — previews, tests and the offline demo.
///
/// A real conformance rather than a stub, mirroring `InMemoryFolderMemberDirectory`: the same
/// matching and ordering rules as the Firestore directory, so a screen driven by it behaves exactly
/// as it does against a live cohort.
actor InMemoryStudentDirectory: StudentDirectory {

    private var directory: [StudentCandidate]

    /// When set, every search fails with it until cleared.
    private var failure: TutorError?

    init(seededWith directory: [StudentCandidate] = []) {
        self.directory = directory
    }

    func students(matching query: String) async throws -> [StudentCandidate] {
        if let failure { throw failure }
        return Self.matching(directory, query: query)
    }

    /// The one matching rule both conformances share: trimmed, case-insensitive, on the name OR the
    /// email address, sorted by name so the list does not reshuffle between identical searches.
    static func matching(_ all: [StudentCandidate], query: String) -> [StudentCandidate] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matched = needle.isEmpty
            ? all
            : all.filter {
                $0.displayName.lowercased().contains(needle)
                    || $0.email.lowercased().contains(needle)
            }
        return matched.sorted {
            $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
        }
    }

    // MARK: Test and preview controls

    /// Forces every search to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: TutorError?) {
        failure = error
    }
}

/// The cohort as it really is: the `users` collection, read with the tutor's credentials.
///
/// One query — `role == 'student'` — and the matching is done client-side, because Firestore has
/// no case-insensitive "contains". That is deliberate at classroom scale: a tutor's cohort is
/// tens of accounts, not a global index, and one read of the student half of `users` is a single
/// round trip on the screen where the picker opens.
actor FirestoreStudentDirectory: StudentDirectory {

    private let auth: any AuthService

    /// Created on first use, not in `init`: `Firestore.firestore()` needs a configured
    /// `FirebaseApp`, which the test host deliberately does not have (see `FirebaseBootstrap`).
    private var db: Firestore { Firestore.firestore() }

    /// How many accounts one search returns at most, so an unbounded cohort cannot render a
    /// thousand-row picker.
    private static let limit = 50

    init(auth: any AuthService) {
        self.auth = auth
    }

    func students(matching query: String) async throws -> [StudentCandidate] {
        do {
            let snapshot = try await db
                .collection(FirebaseAuthService.usersCollection)
                .whereField("role", isEqualTo: "student")
                .limit(to: Self.limit)
                .getDocuments()

            let all: [StudentCandidate] = snapshot.documents.compactMap { document in
                let data = document.data()
                let name = (data["displayName"] as? String)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let email = (data["email"] as? String) ?? ""
                // A document with neither a name nor an address cannot be picked: it would render
                // as a nameless row the tutor has no way to recognise.
                guard !name.isEmpty || !email.isEmpty else { return nil }
                return StudentCandidate(
                    uid: document.documentID,
                    displayName: name.isEmpty ? email : name,
                    email: email
                )
            }

            return Array(InMemoryStudentDirectory.matching(all, query: query).prefix(Self.limit))
        } catch {
            throw TutorError.storageFailed
        }
    }
}

