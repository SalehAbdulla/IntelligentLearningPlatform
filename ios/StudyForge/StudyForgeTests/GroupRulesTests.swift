//
//  GroupRulesTests.swift
//  StudyForgeTests
//
//  F16 — the two kinds of group and the rules that keep a subject's class in one piece.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `GroupViewModelTests` pins the list/join/board/chat flows for F09. These cases pin the F16 rules
//  layered on top of them — the public/private kind, one public group per subject, and the overflow
//  group a full subject opens — so a change to one set cannot quietly rewrite the other's intent.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F16 group rules")
@MainActor
struct GroupRulesTests {

    private func fullHouse(_ prefix: String) -> [GroupMember] {
        (1...100).map { GroupMember(name: "\(prefix) \($0)") }
    }

    // MARK: Kind

    @Test("A group saved before the kind field loads as a private revision group")
    func legacyGroupWithoutKindDecodes() throws {
        // The exact shape the app wrote before the public/private split: no `kind` key at all. A
        // strict decoder would refuse the file and take every group, its chat and its board with it.
        let legacy = """
        [
          {
            "id": "g1",
            "name": "Databases",
            "coverSeed": 7,
            "inviteCode": "ABC234",
            "members": [],
            "messages": [],
            "resources": [],
            "createdAt": 700000000,
            "updatedAt": 700000000
          }
        ]
        """

        let decoded = try JSONDecoder().decode([StudyGroup].self, from: Data(legacy.utf8))

        #expect(decoded.first?.kind == .privateRevision)
        #expect(decoded.first?.isPublicSubject == false)
    }

    @Test("A private group keeps its kind through a save and a load")
    func privateKindRoundTrips() throws {
        let group = StudyGroup(name: "Study circle", subject: "Biology", kind: .privateRevision)

        let decoded = try JSONDecoder().decode(StudyGroup.self, from: try JSONEncoder().encode(group))

        #expect(decoded.kind == .privateRevision)
        #expect(decoded.isPublicSubject == false)
        #expect(decoded == group)
    }

    @Test("A group a student makes by hand is private revision")
    func handmadeGroupIsPrivate() async throws {
        let store = InMemoryGroupStore()
        let viewModel = GroupListViewModel(store: store)
        viewModel.name = "Study circle"
        viewModel.subject = "Biology"

        await viewModel.create(ownerName: "Sara Ali")

        let created = try await store.all().first
        #expect(created?.kind == .privateRevision)
        #expect(created?.isPublicSubject == false)
    }

    // MARK: One public group per subject

    @Test("A student belongs to one public group per subject")
    func onePublicGroupPerSubject() async throws {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Databases A",
                inviteCode: "AAA111",
                subject: "Databases",
                members: [GroupMember(name: "Sara Ali", isOwner: true)]
            ),
            StudyGroup(
                id: "g2",
                name: "Databases B",
                inviteCode: "BBB222",
                subject: "Databases"
            ),
        ])
        let viewModel = GroupListViewModel(store: store)
        viewModel.code = "BBB222"

        await viewModel.join(as: "Sara Ali")

        #expect(viewModel.joinError == "You're already in the public group for Databases.")
        #expect(try await store.group(id: "g2")?.contains(memberNamed: "Sara Ali") == false)
    }

    // MARK: Overflow

    @Test("A full public group sends the student to another group of the subject that has room")
    func fullPublicGroupUsesAnotherWithRoom() async throws {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Databases",
                inviteCode: "ABC123",
                subject: "Databases",
                members: fullHouse("Full")
            ),
            StudyGroup(
                id: "g2",
                name: "Databases · 2",
                inviteCode: "DEF456",
                subject: "Databases",
                members: [GroupMember(name: "Noor")]
            ),
        ])
        let viewModel = GroupListViewModel(store: store)
        viewModel.code = "ABC123"

        await viewModel.join(as: "Sara Ali")

        #expect(viewModel.joinError == nil)
        #expect(try await store.group(id: "g2")?.contains(memberNamed: "Sara Ali") == true)
        #expect(try await store.all().count == 2, "no new group was needed: one already had room")
    }

    @Test("A full subject opens '· 2' rather than refusing the student")
    func fullPublicGroupOverflows() async throws {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Databases",
                inviteCode: "ABC123",
                subject: "Databases",
                members: fullHouse("Full")
            )
        ])
        let viewModel = GroupListViewModel(store: store)
        viewModel.code = "ABC123"

        await viewModel.join(as: "Sara Ali")

        #expect(viewModel.joinError == nil, "a full class must not turn a classmate away")

        let overflow = try await store.all().first { $0.id != "g1" }
        #expect(overflow?.name == "Databases · 2")
        #expect(overflow?.kind == .publicSubject)
        #expect(overflow?.subject == "Databases")
        #expect(overflow?.contains(memberNamed: "Sara Ali") == true)
        #expect(try await store.group(id: "g1")?.members.count == 100, "the full group is untouched")
    }

    @Test("The third overflow group is '· 3', not a second '· 2'")
    func nextOverflowSuffixIsUsed() async throws {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Databases",
                inviteCode: "ABC123",
                subject: "Databases",
                members: fullHouse("Full")
            ),
            StudyGroup(
                id: "g2",
                name: "Databases · 2",
                inviteCode: "DEF456",
                subject: "Databases",
                members: fullHouse("Second")
            ),
        ])
        let viewModel = GroupListViewModel(store: store)
        viewModel.code = "ABC123"

        await viewModel.join(as: "Sara Ali")

        let overflow = try await store.all().first { $0.id != "g1" && $0.id != "g2" }
        #expect(overflow?.name == "Databases · 3")
        #expect(overflow?.contains(memberNamed: "Sara Ali") == true)
    }

    // MARK: Public and private side by side

    @Test("A public course group does not block a private group for the same subject")
    func privateGroupAllowedBesidePublicSubject() async throws {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "pub",
                name: "Databases",
                inviteCode: "PUB123",
                subject: "Databases",
                kind: .publicSubject
            )
        ])
        let viewModel = GroupListViewModel(store: store)
        viewModel.name = "Our study circle"
        viewModel.subject = "Databases"

        await viewModel.create(ownerName: "Sara Ali")

        let groups = try await store.all()
        #expect(groups.count == 2, "the tutor's public space does not occupy the student's")
        #expect(groups.contains { $0.id == "pub" }, "the public subject group is untouched")

        let created = groups.first { $0.id != "pub" }
        #expect(created?.kind == .privateRevision)
        #expect(created?.subject == "Databases")
        #expect(created?.contains(memberNamed: "Sara Ali") == true)
    }
}
