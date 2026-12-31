//
//  ProgressDataQualityTests.swift
//  StudyForgeTests
//
//  F07 — "unavailable" is not "zero", and a failed source must only take down the figures that
//  actually depend on it. These are the repository's permanent assertions for that rule.
//

import Foundation
import Testing

@testable import StudyForge

@Suite("F07 progress data quality")
struct ProgressDataQualityTests {

    @Test("A failed review or engagement source gates the empty state; a healthy build does not")
    func restoredSourceFailures() {
        let reviewFailed = ProgressDataQuality(
            health: ProgressSourceHealth(reviewEventsUnavailable: true)
        )
        #expect(!reviewFailed.isActivityComplete)
        #expect(!reviewFailed.isReviewPerformanceAvailable)
        #expect(reviewFailed.isEngagementAvailable, "engagement is a separate source")
        #expect(reviewFailed.unavailableNotice?.contains("recall") == true)

        let engagementFailed = ProgressDataQuality(
            health: ProgressSourceHealth(engagementUnavailable: true)
        )
        #expect(!engagementFailed.isActivityComplete)
        #expect(!engagementFailed.isEngagementAvailable)
        #expect(engagementFailed.isReviewPerformanceAvailable, "reviews are a separate source")
        #expect(engagementFailed.unavailableNotice?.contains("engagement") == true)

        // A build with NEITHER integration is complete, not permanently degraded: no source failed,
        // so the empty state is still claimable and no notice is raised. "Not configured" is not a
        // failure — that is the whole reason the two flags are separate from the optional figures.
        let unwired = ProgressDataQuality(health: .complete)
        #expect(unwired.isActivityComplete)
        #expect(unwired.isEngagementAvailable)
        #expect(unwired.isReviewPerformanceAvailable)
        #expect(unwired.unavailableNotice == nil)
    }

    @Test("A complete load trusts every figure and says nothing")
    func completeLoad() {
        let quality = ProgressDataQuality(health: .complete)
        #expect(quality.isComplete)
        #expect(quality.isAdherenceAvailable)
        #expect(quality.isStudyTimeAvailable)
        #expect(quality.isStreakAvailable)
        #expect(quality.isMasteryAvailable)
        #expect(quality.isTopicMasteryAvailable)
        #expect(quality.isCardMasteryAvailable)
        #expect(quality.unavailableNotice == nil)
    }

    @Test("An unreadable plan makes study time, the streak and adherence unavailable — and nothing else")
    func planFailure() {
        let quality = ProgressDataQuality(health: ProgressSourceHealth(planLoadIncomplete: true))

        #expect(!quality.isAdherenceAvailable)
        #expect(!quality.isStudyTimeAvailable)
        #expect(!quality.isStreakAvailable)
        // Quiz and card evidence is untouched by a plan failure, so it stays trustworthy.
        #expect(quality.isMasteryAvailable)
        #expect(quality.isTopicMasteryAvailable)
        #expect(quality.isCardMasteryAvailable)
        #expect(!quality.isComplete)

        let notice = try? #require(quality.unavailableNotice)
        #expect(notice?.contains("study time") == true)
        #expect(notice?.contains("plan adherence") == true)
        // …and it must NOT claim mastery is unavailable: a plan failure leaves the quiz and card
        // evidence intact, so mastery IS readable. The line here used to assert the opposite —
        // `contains("mastery")` — which the notice has never said and could only pass by making the
        // notice lie. Two positives and a negative is a stronger assertion than the one it replaces.
        #expect(notice?.contains("mastery") == false)
    }

    @Test("Unreadable quizzes take down mastery and the radar but leave adherence intact")
    func quizFailure() {
        let quality = ProgressDataQuality(health: ProgressSourceHealth(quizzesUnavailable: true))

        #expect(quality.isAdherenceAvailable)
        #expect(quality.isStudyTimeAvailable)
        #expect(!quality.isMasteryAvailable)
        #expect(!quality.isTopicMasteryAvailable)
        #expect(quality.isCardMasteryAvailable)
        #expect(quality.unavailableNotice?.contains("weakness radar") == true)
    }

    @Test("Unreadable flashcards take down card mastery and the blend, but not topic mastery")
    func flashcardFailure() {
        let quality = ProgressDataQuality(health: ProgressSourceHealth(flashcardsUnavailable: true))

        #expect(!quality.isCardMasteryAvailable)
        #expect(!quality.isMasteryAvailable)
        #expect(quality.isTopicMasteryAvailable)
        #expect(quality.isAdherenceAvailable)
    }

    @Test("Several failures are all named in one sentence")
    func multipleFailures() {
        let quality = ProgressDataQuality(
            health: ProgressSourceHealth(planLoadIncomplete: true, quizzesUnavailable: true)
        )
        let notice = quality.unavailableNotice ?? ""
        #expect(notice.contains("study plan"))
        #expect(notice.contains("quiz results"))
        #expect(!quality.isComplete)
    }

    @Test("Every source failing is still a described state, not a crash or an empty string")
    func everythingFails() {
        let quality = ProgressDataQuality(
            health: ProgressSourceHealth(
                planLoadIncomplete: true,
                quizzesUnavailable: true,
                flashcardsUnavailable: true,
                materialsUnavailable: true
            )
        )
        #expect(!quality.isComplete)
        #expect((quality.unavailableNotice?.count ?? 0) > 20)
    }

    @Test("The empty state needs every source that can record activity")
    func emptyStateHonesty() {
        // Three sources can record an activity item — a completed session, a reviewed deck, a quiz
        // attempt — so "no activity yet" needs all three readable. Unknown is not "none".
        #expect(ProgressDataQuality(health: .complete).isActivityComplete)
        #expect(!ProgressDataQuality(health: ProgressSourceHealth(planLoadIncomplete: true)).isActivityComplete)
        #expect(!ProgressDataQuality(health: ProgressSourceHealth(quizzesUnavailable: true)).isActivityComplete)
        #expect(!ProgressDataQuality(health: ProgressSourceHealth(flashcardsUnavailable: true)).isActivityComplete)

        // The material library is the exception, and deliberately so: since the 7 December 2026
        // correction an import is not study activity, so an unreadable library cannot make the app
        // unsure whether the student studied — it gates nothing.
        #expect(ProgressDataQuality(health: ProgressSourceHealth(materialsUnavailable: true)).isActivityComplete)
    }
}
