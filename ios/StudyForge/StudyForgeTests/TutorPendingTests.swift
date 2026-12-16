//
//  TutorPendingTests.swift
//  StudyForgeTests
//
//  F01 — who sees "tutor access is being reviewed".
//
//  The regression this guards is the nasty one: the flag is keyed on the GRANTED role, not on the
//  request. Once an administrator sets the claim, the session's role becomes `tutor` and the
//  pending state must disappear by itself — a permanent "pending" badge on an approved account is
//  a worse bug than no badge at all, because the tutor would think their approval failed.
//

import Testing
@testable import StudyForge

@Suite("F01 tutor request state")
@MainActor
struct TutorPendingTests {

    private func session(_ role: AppRole) -> UserSession {
        UserSession(
            id: "uid_\(role.rawValue)",
            displayName: "Saleh Abdulla",
            role: role,
            plan: .free,
            groupIds: [],
            email: "202300540@student.polytechnic.bh",
            isEmailVerified: true
        )
    }

    @Test("A student who asked to teach sees the pending state")
    func requesterSeesPending() {
        let viewModel = ProfileViewModel(
            session: session(.student),
            stored: StoredProfile(requestedRole: .tutor)
        )

        #expect(viewModel.pendingTutorRequest)
    }

    @Test("An approved tutor stops seeing it, without anything else changing")
    func approvedTutorIsNotPending() {
        let viewModel = ProfileViewModel(
            session: session(.tutor),
            stored: StoredProfile(requestedRole: .tutor)
        )

        #expect(viewModel.pendingTutorRequest == false)
    }

    @Test("A student who never asked sees nothing")
    func noRequestNoPending() {
        let viewModel = ProfileViewModel(session: session(.student), stored: StoredProfile())

        #expect(viewModel.pendingTutorRequest == false)
    }

    @Test("No session means nothing to be pending")
    func noSession() {
        let viewModel = ProfileViewModel(session: nil, stored: nil)

        #expect(viewModel.pendingTutorRequest == false)
    }
}
