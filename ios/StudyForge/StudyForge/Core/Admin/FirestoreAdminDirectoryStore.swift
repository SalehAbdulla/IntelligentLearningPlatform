//
//  FirestoreAdminDirectoryStore.swift
//  StudyForge
//
//  F12 — the platform directory as it really is: `users/{uid}` (docs/05 §2.1), read and written by
//  the admin.
//
//  WHY THIS REPLACED THE FILE STAND-IN
//  -----------------------------------
//  `FileAdminDirectoryStore` is one JSON file on this device, and NOTHING writes to it: the
//  platform's accounts live in Firebase Auth and in `users/{uid}`, so K02's roster showed "no
//  accounts" on a platform that had accounts, and every count derived from the roster (K01's
//  account KPIs, K09's audience size) read zero. `users` is readable by an admin (`allow read: if
//  isSelf(userId) || isTutor() || isAdmin()`) and writable by one (`allow update: if isAdmin()`),
//  so the real query needs no new rule.
//
//  WHAT A DOCUMENT CARRIES AND WHAT IT DOES NOT
//  --------------------------------------------
//  `displayName` / `firstName` / `lastName`, `email`, `role`, `plan` and `createdAt` are written
//  by sign-up and the profile wizard. `status` and `lastLoginAt` are NOT written by anyone yet, so
//  they are read as OPTIONAL and defaulted — a missing `status` is `active` (never suspended), and
//  a missing `lastLoginAt` falls back to `updatedAt` and then `createdAt`, the only activity dates
//  the document has.
//
//  WHY AN ADMIN WRITE MERGES ONLY ITS OWN FIELDS
//  ---------------------------------------------
//  `save(_:)` is the role change and the suspend toggle; the rest of the document (plan, name,
//  preferences) belongs to the account and must survive. The write is a `setData(merge: true)`
//  naming only what the admin's action changed (`role`, `status`, `displayName`, `email`), the
//  same split `ModerationFirestoreMapper.decisionDocument` makes for a report's decision.
//

import Foundation
import FirebaseFirestore

/// The `users` collection, as the admin directory.
actor FirestoreAdminDirectoryStore: AdminDirectoryStore {

    /// Reached lazily on first use — never in `init`, which the test host calls without a
    /// configured `FirebaseApp` (see `FirebaseBootstrap`).
    private var db: Firestore { Firestore.firestore() }

    /// The collection name, from the one place it is declared.
    private static var collection: String { FirebaseAuthService.usersCollection }

    init() {}

    // MARK: AdminDirectoryStore

    /// Every account on the platform, most recently active first.
    func users() async throws -> [PlatformUser] {
        do {
            let snapshot = try await db.collection(Self.collection).getDocuments()
            return snapshot.documents
                .map { Self.platformUser(from: $0) }
                .sorted { $0.lastLoginAt > $1.lastLoginAt }
        } catch {
            throw AdminError.storageFailed
        }
    }

    /// One account, or `nil` when the id is not a `users` document.
    func user(id: String) async throws -> PlatformUser? {
        do {
            let document = try await db.collection(Self.collection).document(id).getDocument()
            guard document.exists else { return nil }
            return Self.platformUser(from: document)
        } catch {
            throw AdminError.storageFailed
        }
    }

    /// Stores the account fields the admin's actions own.
    ///
    /// A MERGE, so the plan, the name the student chose and every preference on the document are
    /// left alone — the admin's role change and suspend toggle must not rewrite an account.
    func save(_ user: PlatformUser) async throws {
        do {
            try await db.collection(Self.collection).document(user.id).setData(
                Self.adminDocument(user),
                merge: true
            )
        } catch {
            throw AdminError.storageFailed
        }
    }

    // MARK: Mapping (pure, so a test can prove it without Firebase)

    /// The `PlatformUser` a `users/{uid}` document describes.
    static func platformUser(from document: DocumentSnapshot) -> PlatformUser {
        platformUser(id: document.documentID, data: document.data() ?? [:])
    }

    /// The pure half of the read, kept separate so the field mapping is testable on plain data.
    static func platformUser(id: String, data: [String: Any]) -> PlatformUser {
        let displayName = ((data["displayName"] as? String) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let firstLast = [data["firstName"] as? String, data["lastName"] as? String]
            .compactMap { $0 }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let email = (data["email"] as? String) ?? ""

        let role = AppRole(rawValue: (data["role"] as? String) ?? "") ?? .student
        let status = AccountStatus(rawValue: (data["status"] as? String) ?? "") ?? .active

        let joinedAt = date(data["createdAt"]) ?? date(data["joinedAt"]) ?? .distantPast
        // Nobody writes `lastLoginAt` yet: the newest date the document carries is the honest
        // fallback rather than a fabricated "just now".
        let lastLoginAt = date(data["lastLoginAt"]) ?? date(data["updatedAt"]) ?? joinedAt

        return PlatformUser(
            id: id,
            displayName: displayName.isEmpty
                ? (firstLast.isEmpty ? email : firstLast)
                : displayName,
            email: email,
            role: role,
            status: status,
            masteryPercent: (data["masteryPercent"] as? Int) ?? 0,
            joinedAt: joinedAt,
            lastLoginAt: lastLoginAt
        )
    }

    /// The fields an admin action owns, written with `merge: true`.
    static func adminDocument(_ user: PlatformUser) -> [String: Any] {
        [
            "displayName": user.displayName,
            "email": user.email,
            "role": user.role.rawValue,
            "status": user.status.rawValue,
            "updatedAt": FieldValue.serverTimestamp(),
        ]
    }

    /// A Firestore timestamp, or a plain number, as a `Date` — whichever the document carries.
    private static func date(_ value: Any?) -> Date? {
        if let timestamp = value as? Timestamp { return timestamp.dateValue() }
        if let seconds = value as? TimeInterval { return Date(timeIntervalSince1970: seconds) }
        return nil
    }
}
