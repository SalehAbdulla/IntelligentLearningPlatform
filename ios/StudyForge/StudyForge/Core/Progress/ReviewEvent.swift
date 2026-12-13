import Foundation

struct ReviewEvent: Equatable, Sendable {
    enum Outcome: Equatable, Sendable {
        case recalled
        case lapsed
    }

    let reviewId: String
    let userId: String
    let cardId: String
    let rating: ReviewRating
    let timestamp: Date
    let outcome: Outcome
}

// Contract to agree with Fatema for F04/F17:
// Publish one immutable event per actual review. Both features and all retries must
// reuse the same globally unique reviewId and canonical userId/cardId for that review.
// Use the review instant and original rating. SM-2 quality >= 3 maps to recalled.
// The source is scoped to the authenticated user and returns their shared history.
protocol ReviewEventSource: Sendable {
    func reviewEvents() async throws -> [ReviewEvent]
}
