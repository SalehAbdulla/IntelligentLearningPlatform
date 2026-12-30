//
//  LiveQuizHostTests.swift
//  StudyForgeTests
//
//  F16 — who may start a competition.
//
//  A PUBLIC subject group is hosted by whoever opened it: the plan gate already decided they may
//  compete, and a class of thirty must not wait for a tutor who is not in the room. A PRIVATE
//  revision group is someone's own space and keeps its owner as the host.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F16 competition host")
@MainActor
struct LiveQuizHostTests {

    private func viewModel(group: StudyGroup?, me: String) -> LiveQuizViewModel {
        LiveQuizViewModel(group: group, me: me, quizStore: InMemoryQuizStore())
    }

    private func members() -> [GroupMember] {
        [
            GroupMember(name: "Noor", isOwner: true),
            GroupMember(name: "Sara"),
        ]
    }

    @Test("A public subject group is hosted by any member who opens it")
    func publicGroupHostsWhoeverOpensIt() {
        let group = StudyGroup(
            name: "Databases",
            subject: "Databases",
            kind: .publicSubject,
            members: members()
        )

        #expect(viewModel(group: group, me: "Sara").isHost, "the class is not blocked without the tutor")
        #expect(viewModel(group: group, me: "Noor").isHost)
    }

    @Test("A private revision group keeps its owner as the host")
    func privateGroupKeepsOwnerOnly() {
        let group = StudyGroup(
            name: "Study circle",
            subject: "Biology",
            kind: .privateRevision,
            members: members()
        )

        #expect(viewModel(group: group, me: "Noor").isHost)
        #expect(viewModel(group: group, me: "Sara").isHost == false)
    }

    @Test("No group at all is a solo run, hosted by the student")
    func soloRunIsHosted() {
        #expect(viewModel(group: nil, me: "Sara").isHost)
    }
}
