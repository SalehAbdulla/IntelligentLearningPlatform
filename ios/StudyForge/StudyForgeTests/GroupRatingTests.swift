//
//  GroupRatingTests.swift
//  StudyForgeTests
//
//  F09 — the star ratings members leave on a pinned group resource, and the rules that decide when an
//  average is shown.
//
//  WHY THIS IS ITS OWN FILE
//  ------------------------
//  `GroupViewModelTests` covers the board, chat and quiz. Ratings are a self-contained rule set with
//  two halves — the pure maths in `RatingRules` and the board's gating in `GroupDetailViewModel` — and
//  both belong together here so the whole of "what a rating is allowed to do" is readable in one place.
//

import Foundation
import Testing
@testable import StudyForge

// MARK: - RatingRules

@Suite("Group rating rules (F09)")
struct RatingRulesTests {

    @Test("The quorum is 30% of the other members, never below three, never above them all")
    func quorumSizes() {
        let sizes = [1, 2, 4, 10, 14, 20].map { RatingRules.quorum(otherMembers: $0) }
        #expect(sizes == [1, 2, 3, 3, 5, 6])
    }

    @Test("The quorum never asks for more raters than there are other members")
    func quorumIsCapped() {
        for members in 0...20 {
            #expect(RatingRules.quorum(otherMembers: members) <= members)
        }
    }

    @Test("A group with no other members needs no raters")
    func noOtherMembers() {
        #expect(RatingRules.quorum(otherMembers: 0) == 0)
    }

    @Test("Stars are clamped to one through five")
    func clamping() {
        #expect(RatingRules.clamp(0) == 1)
        #expect(RatingRules.clamp(1) == 1)
        #expect(RatingRules.clamp(3) == 3)
        #expect(RatingRules.clamp(5) == 5)
        #expect(RatingRules.clamp(9) == 5)
    }

    @Test("The other members are everyone except the person who shared the item")
    func otherMembersExcludeTheSharer() {
        let board = StudyGroup(
            id: "g1",
            name: "Database revision",
            members: [
                GroupMember(name: "Sara", uid: "uid_sara"),
                GroupMember(name: "Omar", uid: "uid_omar"),
                GroupMember(name: "Layla", uid: "uid_layla"),
            ]
        )
        let resource = GroupResource(
            kind: .material, referenceId: "m1", title: "Notes", pinnedBy: "Sara", sharedByUID: "uid_sara"
        )

        #expect(RatingRules.otherMembers(of: resource, in: board).map(\.uid) == ["uid_omar", "uid_layla"])
        #expect(RatingRules.quorum(of: resource, in: board) == 2, "two other members, so a quorum of two")
    }

    @Test("An item nobody is recorded as sharing counts every member as an other member")
    func noSharerCountsEveryone() {
        let board = StudyGroup(
            id: "g1",
            name: "Database revision",
            members: [GroupMember(name: "Sara", uid: "uid_sara"), GroupMember(name: "Omar", uid: "uid_omar")]
        )
        let resource = GroupResource(kind: .material, referenceId: "m1", title: "Notes", pinnedBy: "Sara")

        #expect(RatingRules.otherMembers(of: resource, in: board).count == 2)
    }

    @Test("The average is the mean of the stars, and nothing when nobody rated")
    func average() {
        let rated = GroupResource(
            kind: .material,
            referenceId: "m1",
            title: "Notes",
            pinnedBy: "Sara",
            sharedByUID: "uid_sara",
            ratings: [
                ResourceRating(raterUID: "uid_omar", stars: 5),
                ResourceRating(raterUID: "uid_layla", stars: 4),
            ]
        )
        let unrated = GroupResource(kind: .material, referenceId: "m2", title: "x", pinnedBy: "Sara")

        #expect(RatingRules.averageRating(of: rated) == 4.5)
        #expect(RatingRules.raterCount(of: rated) == 2)
        #expect(RatingRules.averageRating(of: unrated) == nil, "no rating is not an average of zero")
    }

    @Test("A person's own rating is found by their uid")
    func findsOwnRating() {
        let rated = GroupResource(
            kind: .material,
            referenceId: "m1",
            title: "Notes",
            pinnedBy: "Sara",
            sharedByUID: "uid_sara",
            ratings: [ResourceRating(raterUID: "uid_omar", stars: 3)]
        )

        #expect(RatingRules.rating(of: rated, by: "uid_omar") == 3)
        #expect(RatingRules.rating(of: rated, by: "uid_layla") == nil)
    }
}


// MARK: - The board's gating

@Suite("Group board ratings (F09)")
@MainActor
struct GroupRatingViewModelTests {

    /// A board with Sara (the sharer), Omar and Layla, one item shared by Sara.
    private func board() async -> GroupDetailViewModel {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Database revision",
                members: [
                    GroupMember(name: "Sara", isOwner: true, uid: "uid_sara"),
                    GroupMember(name: "Omar", uid: "uid_omar"),
                    GroupMember(name: "Layla", uid: "uid_layla"),
                ],
                resources: [
                    GroupResource(
                        kind: .material,
                        referenceId: "m1",
                        title: "Notes",
                        pinnedBy: "Sara",
                        sharedByUID: "uid_sara"
                    )
                ]
            )
        ])
        let viewModel = GroupDetailViewModel(groupId: "g1", store: store, materials: InMemoryMaterialStore())
        await viewModel.load()
        return viewModel
    }

    private func item(_ viewModel: GroupDetailViewModel) throws -> GroupResource {
        try #require(viewModel.resources.first)
    }

    @Test("A member rates a shared item, and their own rating is what the board reads back")
    func rateOnce() async throws {
        let viewModel = await board()

        await viewModel.rate(try item(viewModel), stars: 4, uid: "uid_omar")

        let rated = try item(viewModel)
        #expect(rated.ratings?.count == 1)
        #expect(viewModel.myRating(rated, uid: "uid_omar") == 4)
        #expect(viewModel.raterCount(rated) == 1)
    }

    @Test("Rating again replaces the first rating rather than adding a second")
    func rateAgainReplaces() async throws {
        let viewModel = await board()
        await viewModel.rate(try item(viewModel), stars: 5, uid: "uid_omar")
        await viewModel.rate(try item(viewModel), stars: 2, uid: "uid_omar")

        let rated = try item(viewModel)
        #expect(rated.ratings?.count == 1, "one rating per person, however often they rate")
        #expect(viewModel.myRating(rated, uid: "uid_omar") == 2, "the later rating is the one that stands")
    }

    @Test("Stars are clamped into one through five on the way in")
    func starsAreClamped() async throws {
        let viewModel = await board()

        await viewModel.rate(try item(viewModel), stars: 9, uid: "uid_omar")
        #expect(viewModel.myRating(try item(viewModel), uid: "uid_omar") == 5)

        await viewModel.rate(try item(viewModel), stars: 0, uid: "uid_omar")
        #expect(viewModel.myRating(try item(viewModel), uid: "uid_omar") == 1)
    }

    @Test("The person who shared the item cannot rate it")
    func sharerCannotRate() async throws {
        let viewModel = await board()
        let shared = try item(viewModel)

        #expect(viewModel.canRate(shared, uid: "uid_sara") == false)
        await viewModel.rate(shared, stars: 5, uid: "uid_sara")
        #expect(try item(viewModel).ratings == nil, "nothing is recorded for the sharer's own item")
    }

    @Test("Somebody who is not a member of the group cannot rate")
    func nonMemberCannotRate() async throws {
        let viewModel = await board()
        let shared = try item(viewModel)

        #expect(viewModel.canRate(shared, uid: "uid_stranger") == false)
        await viewModel.rate(shared, stars: 5, uid: "uid_stranger")
        #expect(try item(viewModel).ratings == nil)
    }

    @Test("A missing uid cannot rate")
    func nilUidCannotRate() async throws {
        let viewModel = await board()
        let shared = try item(viewModel)

        #expect(viewModel.canRate(shared, uid: nil) == false)
        await viewModel.rate(shared, stars: 5, uid: nil)
        #expect(try item(viewModel).ratings == nil)
    }

    @Test("An item with no recorded sharer cannot be rated")
    func unsharedItemCannotBeRated() async throws {
        let store = InMemoryGroupStore(seededWith: [
            StudyGroup(
                id: "g1",
                name: "Database revision",
                members: [GroupMember(name: "Omar", uid: "uid_omar")],
                resources: [GroupResource(kind: .material, referenceId: "m1", title: "Notes", pinnedBy: "Omar")]
            )
        ])
        let viewModel = GroupDetailViewModel(groupId: "g1", store: store, materials: InMemoryMaterialStore())
        await viewModel.load()
        let unshared = try item(viewModel)

        #expect(viewModel.canRate(unshared, uid: "uid_omar") == false)
        await viewModel.rate(unshared, stars: 5, uid: "uid_omar")
        #expect(viewModel.resources.first?.ratings == nil)
    }

    @Test("The average is hidden until the quorum is met, then shown")
    func hiddenUntilQuorum() async throws {
        let viewModel = await board()

        // Two other members, so the quorum is two.
        #expect(viewModel.quorum(try item(viewModel)) == 2)
        #expect(viewModel.isRatingHidden(try item(viewModel)), "no ratings yet")

        await viewModel.rate(try item(viewModel), stars: 4, uid: "uid_omar")
        #expect(viewModel.isRatingHidden(try item(viewModel)), "one rater is still below two")

        await viewModel.rate(try item(viewModel), stars: 5, uid: "uid_layla")
        let rated = try item(viewModel)
        #expect(viewModel.isRatingHidden(rated) == false, "the quorum is met")
        #expect(viewModel.averageRating(rated) == 4.5)
    }

    @Test("Pinning records the signed-in uid as the sharer, and the pinned-by name as the label")
    func pinRecordsSharer() async throws {
        let material = Material(title: "Lecture 4", source: .text, text: "body")
        let store = InMemoryGroupStore(seededWith: [StudyGroup(id: "g1", name: "Group")])
        let viewModel = GroupDetailViewModel(
            groupId: "g1", store: store, materials: InMemoryMaterialStore(seededWith: [material])
        )
        await viewModel.load()

        await viewModel.pin(material, by: "Omar", uid: "uid_omar")

        let pinned = try #require(viewModel.resources.first)
        #expect(pinned.sharedByUID == "uid_omar")
        #expect(pinned.pinnedBy == "Omar")
    }

    @Test("Every rating string comes from the catalogue")
    func copyIsLocalised() async throws {
        let viewModel = await board()
        await viewModel.rate(try item(viewModel), stars: 3, uid: "uid_omar")
        let rated = try item(viewModel)

        #expect(viewModel.ratingStarLabel(3) == L10n.groupRatingStar.string(3))
        #expect(viewModel.ratingSummaryTitle(rated) == L10n.groupRatingHidden.string(1, 2))
    }
}

// MARK: - Coding

@Suite("Group resource ratings coding (F09)")
struct GroupResourceRatingCodingTests {

    @Test("A resource stored before ratings existed still decodes, with no rating invented")
    func legacyResourceDecodes() throws {
        let legacy = Data("""
        {
          "id": "r1",
          "kind": "material",
          "referenceId": "m1",
          "title": "Lecture 4",
          "pinnedBy": "Omar",
          "pinnedAt": 0
        }
        """.utf8)

        let resource = try JSONDecoder().decode(GroupResource.self, from: legacy)

        #expect(resource.title == "Lecture 4")
        #expect(resource.sharedByUID == nil)
        #expect(resource.ratings == nil)
    }

    @Test("A rating and its sharer survive a JSON round-trip")
    func ratingRoundTrips() throws {
        let original = GroupResource(
            kind: .material,
            referenceId: "m1",
            title: "Lecture 4",
            pinnedBy: "Sara",
            sharedByUID: "uid_sara",
            ratings: [ResourceRating(raterUID: "uid_omar", stars: 4, ratedAt: Date(timeIntervalSince1970: 100))]
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(GroupResource.self, from: data)

        #expect(decoded == original)
        #expect(decoded.sharedByUID == "uid_sara")
        #expect(decoded.ratings?.first?.stars == 4)
    }

    @Test("A whole group stored before ratings existed still decodes")
    func legacyGroupDecodes() throws {
        let legacy = Data("""
        {
          "id": "g1",
          "name": "Database revision",
          "coverSeed": 12,
          "inviteCode": "ABC234",
          "members": [],
          "messages": [],
          "resources": [
            { "id": "r1", "kind": "material", "referenceId": "m1", "title": "Lecture 4", "pinnedBy": "Omar", "pinnedAt": 0 }
          ],
          "createdAt": 0,
          "updatedAt": 0
        }
        """.utf8)

        let board = try JSONDecoder().decode(StudyGroup.self, from: legacy)

        #expect(board.resources.count == 1)
        #expect(board.resources.first?.sharedByUID == nil)
        #expect(board.resources.first?.ratings == nil)
    }
}
