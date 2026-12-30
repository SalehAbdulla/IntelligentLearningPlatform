//
//  ReviewWorkflowViewModelTests.swift
//  StudyForgeTests
//
//  F11 — J06's queue and J07's decision screen. The filter/bulk-approve pair is the one that
//  matters: filtering to the uncertain drafts and approving must approve ONLY those.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Review queue (F11)")
@MainActor
struct ReviewQueueViewModelTests {

    private func item(id: String, confidence: Double) -> ReviewItem {
        ReviewItem(
            id: id,
            courseId: "c1",
            materialId: "m1",
            materialTitle: "Lecture 4",
            kind: .summary,
            draft: "Draft \(id)",
            sourceSnippet: "Source",
            confidence: confidence
        )
    }

    @Test("Only pending items are listed")
    func onlyPending() async throws {
        var decided = item(id: "b", confidence: 0.9)
        try decided.decide(.approve)
        let store = InMemoryCourseStore(reviewItems: [item(id: "a", confidence: 0.9), decided])
        let viewModel = ReviewQueueViewModel(courseId: "c1", store: store)

        await viewModel.load()

        #expect(viewModel.items.map(\.id) == ["a"])
        #expect(viewModel.pendingCount == 1)
    }

    @Test("The confidence filter narrows the list without changing the queue")
    func filterNarrows() async {
        let store = InMemoryCourseStore(reviewItems: [
            item(id: "high", confidence: 0.95),
            item(id: "low", confidence: 0.5),
        ])
        let viewModel = ReviewQueueViewModel(courseId: "c1", store: store)
        await viewModel.load()

        viewModel.lowConfidenceOnly = true

        #expect(viewModel.items.map(\.id) == ["low"])
        #expect(viewModel.pendingCount == 2, "the queue itself is unchanged")
    }

    @Test("An empty list from the filter reads differently from an empty queue")
    func filterEmptyIsDistinguishable() async {
        let store = InMemoryCourseStore(reviewItems: [item(id: "high", confidence: 0.95)])
        let viewModel = ReviewQueueViewModel(courseId: "c1", store: store)
        await viewModel.load()

        viewModel.lowConfidenceOnly = true

        #expect(viewModel.isEmpty)
        #expect(viewModel.filterHidEverything, "the tutor should be told to clear the filter")
    }

    @Test("Bulk approve approves only what the filter is showing")
    func bulkApproveRespectsTheFilter() async throws {
        let store = InMemoryCourseStore(reviewItems: [
            item(id: "high", confidence: 0.95),
            item(id: "low", confidence: 0.5),
        ])
        let viewModel = ReviewQueueViewModel(courseId: "c1", store: store, summaries: InMemorySummaryStore())
        await viewModel.load()

        viewModel.lowConfidenceOnly = true
        await viewModel.approveAll()

        let remaining = try await store.reviewItems(courseId: "c1")
        let byId = Dictionary(uniqueKeysWithValues: remaining.map { ($0.id, $0.status) })

        #expect(byId["low"] == .approved)
        #expect(byId["high"] == .pending, "the high-confidence draft was not shown, so it was not approved")
    }

    @Test("A bulk approval storage failure leaves every item pending")
    func bulkApprovalFailureIsAllOrNothing() async throws {
        let store = InMemoryCourseStore(reviewItems: [
            item(id: "a", confidence: 0.9),
            item(id: "b", confidence: 0.9),
        ])
        let viewModel = ReviewQueueViewModel(courseId: "c1", store: store, summaries: InMemorySummaryStore())
        await viewModel.load()
        await store.forceFailure(.storageFailed)

        await viewModel.approveAll()

        await store.forceFailure(nil)
        let remaining = try await store.reviewItems(courseId: "c1")
        #expect(remaining.allSatisfy { $0.status == .pending })
        #expect(viewModel.error == AppError.server(reference: "tutor-store-failed"))
    }

    @Test("The confirmation names the count it is about to approve")
    func confirmationNamesTheCount() async {
        let store = InMemoryCourseStore(reviewItems: [
            item(id: "a", confidence: 0.9),
            item(id: "b", confidence: 0.9),
        ])
        let viewModel = ReviewQueueViewModel(courseId: "c1", store: store)
        await viewModel.load()

        #expect(viewModel.bulkConfirmTitle() == L10n.tutorBulkApproveConfirmTitle.string(2))
    }
}

@Suite("Review detail (F11)")
@MainActor
struct ReviewDetailViewModelTests {

    private func item(draft: String = "Draft text") -> ReviewItem {
        ReviewItem(
            courseId: "c1",
            materialId: "m1",
            materialTitle: "Lecture 4",
            kind: .summary,
            draft: draft,
            sourceSnippet: "Source snippet",
            confidence: 0.9
        )
    }

    private func viewModel(_ item: ReviewItem) -> ReviewDetailViewModel {
        ReviewDetailViewModel(item: item, store: InMemoryCourseStore(reviewItems: [item]))
    }

    @Test("Rejecting with no reason is refused with an on-screen message, not a crash")
    func rejectWithoutReasonMessages() async {
        let viewModel = viewModel(item())

        await viewModel.reject()

        #expect(viewModel.validationMessage == L10n.tutorRejectReasonRequired.string)
        #expect(viewModel.item.status == .pending)
        #expect(viewModel.error == nil, "a rule violation is the tutor's to fix, not our fault")
    }

    @Test("Rejecting with a reason records it")
    func rejectWithReason() async {
        let viewModel = viewModel(item())
        viewModel.rejectReason = "Misstates the definition."

        await viewModel.reject()

        #expect(viewModel.item.status == .rejected)
        #expect(viewModel.item.reason == "Misstates the definition.")
        #expect(viewModel.publishedText == nil)
    }

    @Test("Edit & approve is only meaningful once the draft has actually changed")
    func editNeedsAChange() {
        let viewModel = viewModel(item())
        #expect(viewModel.hasEdited == false)

        viewModel.editedDraft = "Corrected text"
        #expect(viewModel.hasEdited)
    }

    @Test("Approving publishes the draft")
    func approve() async {
        let viewModel = viewModel(item())

        await viewModel.approve()

        #expect(viewModel.item.status == .approved)
        #expect(viewModel.publishedText == "Draft text")
        #expect(viewModel.isPending == false)
        #expect(viewModel.bannerText == L10n.tutorApprovedBanner.string)
    }

    @Test("Approved summary is published to the student summary store")
    func approvedSummaryPublishes() async throws {
        let item = item(draft: "A concise summary\n• First point")
        let courseStore = InMemoryCourseStore(reviewItems: [item])
        let summaryStore = InMemorySummaryStore()
        let viewModel = ReviewDetailViewModel(
            item: item,
            store: courseStore,
            summaries: summaryStore
        )

        await viewModel.approve()

        let published = try await summaryStore.summary(id: item.id)
        #expect(published?.materialId == item.materialId)
        #expect(published?.tldr == "A concise summary")
        #expect(published?.keyPoints == ["First point"])
    }

    @Test("Approved flashcards are published to the student deck store")
    func approvedFlashcardsPublish() async throws {
        let item = ReviewItem(
            courseId: "c1",
            materialId: "m1",
            materialTitle: "Lecture 4",
            kind: .flashcards,
            draft: "1. Q: What is 3NF?\n   A: No transitive dependencies.",
            sourceSnippet: "Source",
            confidence: 0.9
        )
        let courseStore = InMemoryCourseStore(reviewItems: [item])
        let deckStore = InMemoryDeckStore()
        let viewModel = ReviewDetailViewModel(
            item: item,
            store: courseStore,
            decks: deckStore
        )

        await viewModel.approve()

        let deck = try await deckStore.deck(id: item.id)
        #expect(deck?.cards.count == 1)
        #expect(deck?.cards.first?.front == "What is 3NF?")
        #expect(deck?.cards.first?.back == "No transitive dependencies.")
    }

    @Test("Approved quiz is published to the student quiz store")
    func approvedQuizPublishes() async throws {
        let item = ReviewItem(
            courseId: "c1",
            materialId: "m1",
            materialTitle: "Lecture 4",
            kind: .quiz,
            draft: "1. What is 3NF?\n   [ ] First normal form\n   [✓] No transitive dependencies\n   [ ] No repeating groups\n   [ ] Atomic values\n   Explanation: 3NF removes transitive dependencies.",
            sourceSnippet: "Source",
            confidence: 0.9
        )
        let courseStore = InMemoryCourseStore(reviewItems: [item])
        let quizStore = InMemoryQuizStore()
        let viewModel = ReviewDetailViewModel(
            item: item,
            store: courseStore,
            quizzes: quizStore,
            ownerUid: "tutor-1"
        )

        await viewModel.approve()

        let quiz = try await quizStore.quiz(id: item.id)
        #expect(quiz?.questions.count == 1)
        #expect(quiz?.questions.first?.correctOptionIndex == 1)
        #expect(quiz?.questions.first?.options.count == 4)
        #expect(quiz?.ownerUid == "tutor-1")
    }

    @Test("A decided item shows a banner and cannot be decided again")
    func decidedIsTerminal() async {
        let viewModel = viewModel(item())
        await viewModel.approve()

        #expect(viewModel.canDecide == false)
        #expect(viewModel.bannerText != nil)
    }

    @Test("A publication failure leaves the review pending for retry")
    func publicationFailureLeavesPending() async throws {
        let item = item(draft: "A concise summary")
        let courseStore = InMemoryCourseStore(reviewItems: [item])
        let summaryStore = InMemorySummaryStore()
        await summaryStore.forceFailure(.storageFailed)
        let viewModel = ReviewDetailViewModel(
            item: item,
            store: courseStore,
            summaries: summaryStore
        )

        await viewModel.approve()

        let stored = try await courseStore.reviewItems(courseId: item.courseId).first
        #expect(stored?.status == .pending)
        #expect(viewModel.error != nil)
    }

    private actor PartiallyFailingSummaryStore: SummaryStore {
        private var summaries: [String: Summary] = [:]
        private var successfulAdds = 0
        private var failOnAddNumber: Int?

        init(failOnAddNumber: Int) {
            self.failOnAddNumber = failOnAddNumber
        }

        func all() async throws -> [Summary] {
            Array(summaries.values)
        }

        func add(_ summary: Summary) async throws {
            successfulAdds += 1
            if successfulAdds == failOnAddNumber {
                failOnAddNumber = nil
                throw SummaryError.storageFailed
            }
            summaries[summary.id] = summary
        }

        func delete(id: String) async throws {
            summaries[id] = nil
        }

        func summary(id: String) async throws -> Summary? {
            summaries[id]
        }

        func allowRetry() {
            failOnAddNumber = nil
        }
    }

    @Test("Partial bulk publication failure approves successes and leaves only failure pending for retry")
    func partialPublicationFailureRetainsRetryableItem() async throws {
        let store = InMemoryCourseStore(reviewItems: [
            ReviewItem(
                id: "a", courseId: "c1", materialId: "m1", materialTitle: "Lecture 4",
                kind: .summary, draft: "Draft a", sourceSnippet: "Source", confidence: 0.9
            ),
            ReviewItem(
                id: "b", courseId: "c1", materialId: "m1", materialTitle: "Lecture 4",
                kind: .summary, draft: "Draft b", sourceSnippet: "Source", confidence: 0.9
            ),
        ])
        let summaries = PartiallyFailingSummaryStore(failOnAddNumber: 2)
        let viewModel = ReviewQueueViewModel(courseId: "c1", store: store, summaries: summaries)
        await viewModel.load()

        await viewModel.approveAll()

        let afterFailure = try await store.reviewItems(courseId: "c1")
        let statuses: [String: ReviewStatus] = Dictionary(
            uniqueKeysWithValues: afterFailure.map { ($0.id, $0.status) }
        )
        #expect(statuses.values.filter { $0 == ReviewStatus.approved }.count == 1)
        #expect(statuses.values.filter { $0 == ReviewStatus.pending }.count == 1)
        #expect(viewModel.error == AppError.server(reference: "summary-store-failed"))
        #expect(try await summaries.all().count == 1)

        await summaries.allowRetry()
        await viewModel.approveAll()

        let afterRetry = try await store.reviewItems(courseId: "c1")
        #expect(afterRetry.allSatisfy { $0.status == ReviewStatus.approved })
        #expect(try await summaries.all().count == 2)
    }
}
