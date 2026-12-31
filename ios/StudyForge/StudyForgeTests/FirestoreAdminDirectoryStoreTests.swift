//
//  FirestoreAdminDirectoryStoreTests.swift
//  StudyForgeTests
//
//  F12 — the mapping between a `users/{uid}` document and the `PlatformUser` K02/K01 read.
//
//  WHY THESE EXIST
//  ---------------
//  The administrator's roster used to read a local file nothing wrote, so K02 said "no accounts"
//  on a platform that had accounts. The store now reads `users/{uid}`; these tests pin the field
//  mapping on plain dictionaries, so a document written by sign-up (role/plan/createdAt, no
//  status, no lastLoginAt) becomes the right row without a Firebase project.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Admin directory on Firestore (F12)")
struct FirestoreAdminDirectoryStoreTests {

    private func data(_ overrides: [String: Any] = [:]) -> [String: Any] {
        var base: [String: Any] = [
            "displayName": "Saleh Abdulla",
            "firstName": "Saleh",
            "lastName": "Abdulla",
            "email": "saleh@example.test",
            "role": "student",
            "plan": "free",
            "createdAt": 1_790_000_000.0,
        ]
        for (key, value) in overrides { base[key] = value }
        return base
    }

    @Test("A sign-up document maps to a directory account with the id from the document")
    func mapsSignUpDocument() {
        let user = FirestoreAdminDirectoryStore.platformUser(id: "u1", data: data())

        #expect(user.id == "u1")
        #expect(user.displayName == "Saleh Abdulla")
        #expect(user.email == "saleh@example.test")
        #expect(user.role == .student)
        #expect(user.status == .active)
        #expect(user.joinedAt == Date(timeIntervalSince1970: 1_790_000_000.0))
    }

    @Test("A document with no status is active — a missing field never reads as suspended")
    func missingStatusIsActive() {
        let user = FirestoreAdminDirectoryStore.platformUser(id: "u1", data: data())
        #expect(user.status == .active)
        #expect(user.isSuspended == false)
    }

    @Test("A suspended status and a tutor role are read back")
    func readsSuspendedTutor() {
        let user = FirestoreAdminDirectoryStore.platformUser(
            id: "u2",
            data: data(["role": "tutor", "status": "suspended"])
        )

        #expect(user.role == .tutor)
        #expect(user.status == .suspended)
        #expect(user.isSuspended)
    }

    @Test("A missing lastLoginAt falls back to updatedAt, then createdAt — never to now")
    func lastLoginFallbacks() {
        let updated = 1_790_500_000.0
        let withUpdate = FirestoreAdminDirectoryStore.platformUser(
            id: "u1", data: data(["updatedAt": updated])
        )
        #expect(withUpdate.lastLoginAt == Date(timeIntervalSince1970: updated))

        let created = 1_790_000_000.0
        let withoutUpdate = FirestoreAdminDirectoryStore.platformUser(id: "u1", data: data())
        #expect(withoutUpdate.lastLoginAt == Date(timeIntervalSince1970: created))
    }

    @Test("A name-less document is shown by its email, so a row is never blank")
    func nameFallsBackToEmail() {
        let user = FirestoreAdminDirectoryStore.platformUser(
            id: "u1",
            data: data(["displayName": "", "firstName": "", "lastName": ""])
        )
        #expect(user.displayName == "saleh@example.test")
    }

    @Test("An unknown role string reads as a student rather than failing the roster")
    func unknownRoleIsStudent() {
        let user = FirestoreAdminDirectoryStore.platformUser(
            id: "u1", data: data(["role": "janitor"])
        )
        #expect(user.role == .student)
    }

    @Test("The admin write names only the fields the admin action owns")
    func adminDocumentIsAdminOwnedFields() {
        var user = PlatformUser(
            id: "u1", displayName: "Sara", email: "sara@example.test", role: .student
        )
        user.role = .tutor
        user.status = .suspended

        let document = FirestoreAdminDirectoryStore.adminDocument(user)

        #expect(document["role"] as? String == "tutor")
        #expect(document["status"] as? String == "suspended")
        #expect(document["displayName"] as? String == "Sara")
        #expect(document["email"] as? String == "sara@example.test")
        #expect(document["plan"] == nil, "the student's plan is not the admin's to rewrite")
    }
}
