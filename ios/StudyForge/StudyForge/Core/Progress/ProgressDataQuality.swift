//
//  ProgressDataQuality.swift
//  StudyForge
//
//  F07 — WHICH FIGURES MAY BE SHOWN, given which sources failed to load.
//
//  WHY THIS EXISTS
//  ---------------
//  A dashboard that shows "62 % mastery, 3 h this week" while a plan document was unreadable is
//  not merely incomplete, it is wrong: the sessions it could not read are exactly the ones that
//  carry completed study minutes, so both the adherence figure and the study-time figure are
//  computed over a partial week. The quiz and flashcard sources are untouched by that failure, so
//  their figures remain honest.
//
//  The rule this type encodes is therefore *per metric*, not global: a broken plan makes adherence
//  and study time UNAVAILABLE (rendered as such, never as zero), while mastery from quiz attempts
//  and card intervals stays trustworthy. "Unavailable" and "zero" are different statements and the
//  UI must be able to tell them apart.
//
//  This is deliberately a value with no dependencies, so the rule is testable without a screen,
//  a store or Firebase — the same reason `ProgressCalculator`, the SM-2 engine and the planner are
//  pure.
//

import Foundation

/// Which sources of progress data loaded completely.
///
/// Every field defaults to "complete", so a caller that knows nothing about a failure keeps exactly
/// the behaviour it had before this type existed.
struct ProgressSourceHealth: Equatable, Sendable {

    /// The study plan could not be read while the other sources could.
    ///
    /// Set by whichever caller did the reads (`ProgressDashboardViewModel` does), from a plan read
    /// that failed on its own. It is NOT a "plan is missing" flag: a student with no plan at all is
    /// healthy and simply has no plan-derived figures, which is a different statement.
    var planLoadIncomplete: Bool

    /// The quiz store could not be read.
    var quizzesUnavailable: Bool

    /// The deck store could not be read.
    var flashcardsUnavailable: Bool

    /// The material library could not be read.
    /// RECORDED, NOT CONSUMED — and that is deliberate since 7 December 2026. An import stopped
    /// counting as study activity (P02-B11), so no figure on this dashboard is derived from the
    /// library any more, and a failed library read takes nothing down. The flag is still carried
    /// rather than dropped: the read happens, and a state that is known and then discarded is how
    /// "unavailable" quietly becomes "zero" the next time someone adds a library-derived figure.
    var materialsUnavailable: Bool

    /// The archive of deleted-plan evidence could not be read.
    ///
    /// Its OWN flag rather than a share of `planLoadIncomplete`, because the two failures say
    /// different things: an unread plan also loses the subject rows and the adherence figure, while an
    /// unread archive leaves all of that intact and only makes the activity totals (minutes, streak,
    /// heatmap, items) potentially understated.
    var archiveUnavailable: Bool

    /// The REVIEW-EVENT source was configured but could not be read.
    ///
    /// A FAILURE, NOT AN ABSENCE. A build with no `ReviewEventSource` wired has no review history to
    /// read, and the figure is `nil` for that reason; this flag is for the different case where a source
    /// exists and threw, which the screen must be able to name. Collapsing the two would either hide a
    /// real failure or make every build without the integration look broken.
    var reviewEventsUnavailable: Bool

    /// The ENGAGEMENT source was configured but could not be read.
    ///
    /// Same distinction as `reviewEventsUnavailable`: "no producer is wired in this build" leaves the
    /// engagement figure `nil` without claiming a failure, while a configured source that throws is
    /// recorded here and reported.
    var engagementUnavailable: Bool

    init(
        planLoadIncomplete: Bool = false,
        quizzesUnavailable: Bool = false,
        flashcardsUnavailable: Bool = false,
        materialsUnavailable: Bool = false,
        archiveUnavailable: Bool = false,
        reviewEventsUnavailable: Bool = false,
        engagementUnavailable: Bool = false
    ) {
        self.planLoadIncomplete = planLoadIncomplete
        self.quizzesUnavailable = quizzesUnavailable
        self.flashcardsUnavailable = flashcardsUnavailable
        self.materialsUnavailable = materialsUnavailable
        self.archiveUnavailable = archiveUnavailable
        self.reviewEventsUnavailable = reviewEventsUnavailable
        self.engagementUnavailable = engagementUnavailable
    }

    static let complete = ProgressSourceHealth()
}

/// The trust a student's progress figures carry, derived from `ProgressSourceHealth`.
struct ProgressDataQuality: Equatable, Sendable {

    let health: ProgressSourceHealth

    init(health: ProgressSourceHealth = .complete) {
        self.health = health
    }

    // MARK: - Everything derived from the plan

    /// Whether the PLAN's own figures can be stated: the subject rows and the adherence count.
    var isPlanAvailable: Bool { !health.planLoadIncomplete }

    /// Whether the ACTIVITY figures can be stated: minutes, streak, heatmap and item totals.
    ///
    /// Needs both the plan and the archive, because an archived session is the same act of study as a
    /// live one — excluding it silently would understate the student's week, and that is not the same
    /// thing as the week being empty.
    var isActivityAvailable: Bool { !health.planLoadIncomplete && !health.archiveUnavailable }

    /// Completed sessions and the weekly goal bar.
    var isAdherenceAvailable: Bool { isPlanAvailable }

    /// Minutes studied, which F07 derives from `.completed` sessions (estimated duration).
    var isStudyTimeAvailable: Bool { isActivityAvailable }

    /// The global study streak, for the same reason: a missing day breaks the chain visually.
    var isStreakAvailable: Bool { isActivityAvailable }

    // MARK: - Demonstrated mastery

    /// Headline mastery blends card mastery and quiz accuracy, so it needs BOTH sources readable.
    var isMasteryAvailable: Bool { !health.quizzesUnavailable && !health.flashcardsUnavailable }

    /// Per-topic weakness radar — quiz attempts only.
    var isTopicMasteryAvailable: Bool { !health.quizzesUnavailable }

    /// Cards mastered — card intervals only.
    var isCardMasteryAvailable: Bool { !health.flashcardsUnavailable }

    // MARK: - The v3 surfaces, restored under the same rule

    /// Recalled vs lapsed reviews — needs a readable review-event source.
    var isReviewPerformanceAvailable: Bool { !health.reviewEventsUnavailable }

    /// Summary reviews, group revisions and educational chats — needs a readable engagement source.
    var isEngagementAvailable: Bool { !health.engagementUnavailable }

    // MARK: - What the screen says

    /// Whether "no activity yet" can be stated.
    ///
    /// FIVE sources can record an activity item — a completed session, a reviewed deck, a quiz attempt,
    /// a card review, and an engagement act — so all five have to have been readable before the app may
    /// say the student did nothing. One of them missing means the answer is unknown, and unknown is not
    /// "none". This is the property the empty state is gated on, which is why it is here rather than in
    /// the screen.
    ///
    /// The two v3 flags are only set when a source EXISTS and failed (see `reviewEventsUnavailable`), so
    /// a build with neither integration still uses its empty state rather than being told forever that
    /// something is unavailable.
    var isActivityComplete: Bool {
        !health.planLoadIncomplete && !health.archiveUnavailable
            && !health.flashcardsUnavailable && !health.quizzesUnavailable
            && !health.reviewEventsUnavailable && !health.engagementUnavailable
    }

    /// Whether every figure on the dashboard is trustworthy.
    var isComplete: Bool {
        isAdherenceAvailable && isMasteryAvailable && isCardMasteryAvailable
            && isTopicMasteryAvailable && isStudyTimeAvailable
            && isReviewPerformanceAvailable && isEngagementAvailable
    }

    /// One sentence naming what cannot be trusted, or `nil` when everything can.
    ///
    /// The UI renders this beside the affected cards rather than replacing the whole dashboard,
    /// because the unaffected figures are still true and hiding them would be its own distortion.
    var unavailableNotice: String? {
        var parts: [String] = []
        if health.planLoadIncomplete {
            parts.append("your study plan could not be read in full, so study time, the streak and plan adherence are unavailable")
        }
        if health.quizzesUnavailable {
            parts.append("quiz results could not be read, so mastery and the weakness radar are unavailable")
        }
        if health.flashcardsUnavailable {
            parts.append("flashcard progress could not be read, so card mastery is unavailable")
        }
        if health.archiveUnavailable {
            parts.append("archived study records could not be read, so study time, the streak and activity totals may be incomplete")
        }
        if health.reviewEventsUnavailable {
            parts.append("card review history could not be read, so recall performance is unavailable")
        }
        if health.engagementUnavailable {
            parts.append("engagement activity could not be read, so summary reviews, group revisions and chats are unavailable")
        }
        guard !parts.isEmpty else { return nil }
        return "Some figures are unavailable: " + parts.joined(separator: "; ") + "."
    }
}
