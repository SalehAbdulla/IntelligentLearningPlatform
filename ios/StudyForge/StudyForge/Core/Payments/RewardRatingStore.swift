//
//  RewardRatingStore.swift
//  StudyForge
//
//  F13 — where a published quiz and the ratings it collects are recorded, so the star rule has
//  something real to read.
//
//  WHY A LOCAL STORE AND NOT THE `ratings` COLLECTION YET
//  -----------------------------------------------------
//  docs/05 §2 gives ratings a Firestore collection and a Cloud Function that aggregates them. That
//  is not built, and a screen cannot award stars from a table that does not exist. What IS possible
//  today is the honest half: this device records the two facts the rule needs — a quiz was published,
//  and somebody rated it — and the provider the app ships reads them back. Nothing is invented, and
//  swapping in the aggregate later is one conformance, not a rewrite of the rule.
//
//  WHY THIS ONE IS NOT SCOPED BY UID LIKE THE OTHER STORES
//  -----------------------------------------------------
//  A rating names an ITEM and a RATER, not the item's owner, so there is no uid to key the write by:
//  scoping by the author would mean a rater's call had to guess which account to write into. The
//  database is therefore one list of publications, every READ is filtered by author uid, and so one
//  account's star balance still never includes another account's work.
//
//  WHY THE TWO REJECTIONS LIVE HERE AS WELL AS IN THE RULE
//  ------------------------------------------------------
//  "The author's own rating does not count" and "a FREE member's rating does not count" are stated in
//  `StarRewards` too, but rejecting at the DOOR keeps the store from filling with rows the rule would
//  silently drop — and a rating that was never written cannot later be mistaken for evidence. The
//  rule still drops them, because a stored row may predate a plan change.
//

import Foundation

/// One published quiz and every rating it has collected, as the store keeps it.
///
/// `course` is carried because it is what the publisher chose, and because a later rating screen
/// groups by it. The star rule never reads it.
struct RewardRating: Identifiable, Equatable, Sendable, Codable {

    let itemID: String
    let authorUID: String
    let title: String
    let course: String

    /// Plus and Pro members in the item's audience besides its author — what sizes the quorum.
    let otherPaidMembers: Int

    let publishedAt: Date

    /// When the competition the quiz ran in ended, or `nil` when it never ran one.
    ///
    /// Carried so the star rule can hold a contribution PENDING for the seven-day rating window
    /// instead of awarding it the moment the quorum arrives. `nil` — the value an older record
    /// decodes to — means "no window", which is how a publication with no competition behind it is
    /// still judged immediately.
    var competitionEndedAt: Date?

    /// One entry per rater, holding their LATEST answer.
    var ratings: [RewardItem.Rating]

    var id: String { itemID }

    private enum CodingKeys: String, CodingKey {
        case itemID
        case authorUID
        case title
        case course
        case otherPaidMembers
        case publishedAt
        case competitionEndedAt
        case ratings
    }

    /// Decodes a stored record, tolerating the field this store did not always write.
    ///
    /// `competitionEndedAt` arrived with the competition window. A record saved before it has no key,
    /// and a strict decoder would refuse the whole file — losing every publication and every rating
    /// the device had collected. Absent reads as `nil`, which is exactly what those records meant.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        itemID = try container.decode(String.self, forKey: .itemID)
        authorUID = try container.decode(String.self, forKey: .authorUID)
        title = try container.decode(String.self, forKey: .title)
        course = try container.decode(String.self, forKey: .course)
        otherPaidMembers = try container.decode(Int.self, forKey: .otherPaidMembers)
        publishedAt = try container.decode(Date.self, forKey: .publishedAt)
        competitionEndedAt = try container.decodeIfPresent(Date.self, forKey: .competitionEndedAt)
        ratings = try container.decodeIfPresent([RewardItem.Rating].self, forKey: .ratings) ?? []
    }

    /// Builds a record. Written out because `init(from:)` suppresses the memberwise one.
    init(
        itemID: String,
        authorUID: String,
        title: String,
        course: String,
        otherPaidMembers: Int,
        publishedAt: Date,
        competitionEndedAt: Date? = nil,
        ratings: [RewardItem.Rating] = []
    ) {
        self.itemID = itemID
        self.authorUID = authorUID
        self.title = title
        self.course = course
        self.otherPaidMembers = otherPaidMembers
        self.publishedAt = publishedAt
        self.competitionEndedAt = competitionEndedAt
        self.ratings = ratings
    }
}

/// Reads and writes the publications and ratings this device has recorded.
///
/// The same shape as `RewardCouponStore`: the store keeps a list, and the calls the app actually
/// makes — register a publication, record a rating, read the items — are rules in an extension, so
/// the in-memory double and the file store cannot disagree about them.
protocol RewardRatingStore: Sendable {

    /// Every publication this device knows about, in the order they were registered.
    func records() async throws -> [RewardRating]

    /// Replaces the whole list.
    func replace(_ records: [RewardRating]) async throws
}

extension RewardRatingStore {

    /// Registers a published quiz as an item the star rule can judge.
    ///
    /// Registering the same id twice REPLACES the publication facts and keeps the ratings already
    /// collected: a re-publication (a title fix, a bigger audience) must not throw away the opinions
    /// the quiz has earned. The competition date is the exception — the FIRST one recorded wins, so a
    /// re-registration cannot restart a window that is already running (see `RewardRatingRules`).
    func registerPublication(
        itemID: String,
        authorUID: String,
        title: String,
        course: String,
        otherPaidMembers: Int,
        publishedAt: Date,
        competitionEndedAt: Date? = nil
    ) async throws {
        let publication = RewardRating(
            itemID: itemID,
            authorUID: authorUID,
            title: title,
            course: course,
            otherPaidMembers: max(0, otherPaidMembers),
            publishedAt: publishedAt,
            competitionEndedAt: competitionEndedAt,
            ratings: []
        )

        guard let updated = RewardRatingRules.registering(publication, into: try await records()) else {
            return
        }
        try await replace(updated)
    }

    /// Records one rating, or refuses it.
    ///
    /// - Returns: `true` when the rating was recorded, `false` when it was refused — an unknown item,
    ///   the author rating their own work, or a FREE account's rating.
    ///
    /// A refusal is a `Bool` rather than a thrown error because it is a RULE, not a fault: the caller
    /// says "your own rating does not count", it does not show a failure banner.
    @discardableResult
    func recordRating(
        itemID: String,
        raterUID: String,
        raterPlan: SubscriptionPlan,
        stars: Int
    ) async throws -> Bool {
        let rating = RewardItem.Rating(raterUID: raterUID, stars: stars, raterPlan: raterPlan)
        guard let updated = RewardRatingRules.recording(rating, for: itemID, in: try await records())
        else { return false }

        try await replace(updated)
        return true
    }

    /// The items `uid` authored, as the star rule reads them — newest first, so the screen shows the
    /// quiz just published at the top.
    ///
    /// `competitionEndedAt` is the record's own date: a quiz published into a competition carries the
    /// instant that competition started, so the star rule holds it PENDING for its seven-day rating
    /// window and then awards it. A record with no date is judged at once, which is what a
    /// publication that never ran a competition means.
    func items(for uid: String) async throws -> [RewardItem] {
        try await records()
            .filter { $0.authorUID == uid }
            .sorted { $0.publishedAt > $1.publishedAt }
            .map { record in
                RewardItem(
                    key: record.itemID,
                    ownerUID: record.authorUID,
                    otherPaidMembers: record.otherPaidMembers,
                    ratings: record.ratings,
                    title: record.title,
                    competitionEndedAt: record.competitionEndedAt,
                    publishedAt: record.publishedAt
                )
            }
    }
}

// MARK: - Rules

/// The rules that keep the list of publications and ratings coherent. Pure functions, so the
/// invariants are asserted in a test instead of trusted to both stores.
enum RewardRatingRules {

    /// The list with `publication` registered, or `nil` when nothing changed.
    ///
    /// A re-registration keeps the ratings: it is the same quiz, and the opinions it collected are not
    /// the publisher's to reset. It also keeps the FIRST competition date, for the same reason a second
    /// hand cannot restart a clock: re-registering a quiz weeks later must not reopen a window the
    /// star rule has already closed.
    static func registering(
        _ publication: RewardRating,
        into records: [RewardRating]
    ) -> [RewardRating]? {
        var result = records

        if let index = result.firstIndex(where: { $0.itemID == publication.itemID }) {
            var merged = publication
            merged.ratings = result[index].ratings
            merged.competitionEndedAt = result[index].competitionEndedAt ?? publication.competitionEndedAt
            guard merged != result[index] else { return nil }
            result[index] = merged
        } else {
            result.append(publication)
        }

        return result
    }

    /// The list with `rating` recorded against `itemID`, or `nil` when the rating is refused.
    ///
    /// Three refusals, and each is a rule the star feature states out loud: the item must exist, the
    /// author cannot rate their own work, and a FREE account's opinion is not counted — otherwise one
    /// person could mint stars from a second account and spend them on a paid plan.
    static func recording(
        _ rating: RewardItem.Rating,
        for itemID: String,
        in records: [RewardRating]
    ) -> [RewardRating]? {
        guard let index = records.firstIndex(where: { $0.itemID == itemID }) else { return nil }
        guard rating.raterUID != records[index].authorUID else { return nil }
        guard rating.raterPlan.isPaid else { return nil }

        var result = records
        // One entry per person: a later rating REPLACES the earlier one, in place, so the order the
        // raters first appeared is the order the screen shows.
        if let existing = result[index].ratings.firstIndex(where: { $0.raterUID == rating.raterUID }) {
            guard result[index].ratings[existing] != rating else { return nil }
            result[index].ratings[existing] = rating
        } else {
            result[index].ratings.append(rating)
        }
        return result
    }
}

// MARK: - The provider the app ships

/// A `RewardItemProviding` backed by the ratings this device recorded.
///
/// The fallback is what keeps the star feature honest on a fresh install: DEBUG ships the clearly
/// labelled samples so the screens can still be demonstrated, Release ships nothing at all — a
/// balance the app invented would be fake data on a real screen.
struct StoredRewardItemProvider: RewardItemProviding {

    let store: any RewardRatingStore

    /// What to read when this account has published nothing yet.
    let fallback: any RewardItemProviding

    init(
        store: any RewardRatingStore = FileRewardRatingStore(),
        fallback: any RewardItemProviding = EmptyRewardItemProvider()
    ) {
        self.store = store
        self.fallback = fallback
    }

    func rewardItems(for uid: String) async throws -> [RewardItem] {
        let stored = try await store.items(for: uid)
        guard stored.isEmpty else { return stored }
        return try await fallback.rewardItems(for: uid)
    }
}

/// Failures from the rating store, in the app's own vocabulary.
enum RewardRatingStoreError: Error, Equatable {

    /// The local store could not be read or written.
    case storageFailed

    /// Maps to the app's single user-facing error type.
    var asAppError: AppError {
        switch self {
        case .storageFailed:
            .server(reference: "reward-rating-store-failed")
        }
    }
}
