//
//  StudyActivitySource.swift
//  StudyForge
//
//  F06 (stage 5a) — the seam that answers ONE question: "was there any recorded study activity
//  inside this window?" It exists so the plan can record a session as Done without the planner or the
//  view model knowing anything about quizzes, flashcards, summaries or the AI coach.
//
//  WHY A WINDOW AND NOT A SESSION
//  ------------------------------
//  The rule is about time, not about a particular feature: any recorded activity inside
//  [scheduledAt, end] counts, activity before or after does not. Keeping the seam time-shaped means
//  the implementation can be swapped (and tested) without the caller learning a second vocabulary.
//
//  WHY IT RETURNS A TIMESTAMP RATHER THAN A BOOL
//  ---------------------------------------------
//  The session's finish time has to come from somewhere honest. Returning the LATEST activity instant
//  lets the caller store that instant as `completedAt` — a measurement of when studying actually
//  happened — instead of `now()`, which would be the moment the app was opened.
//
//  WHAT IT MUST NEVER DO
//  ---------------------
//  Read content. Only timestamps cross this seam; no text, no quiz answers, no card fronts. That is
//  also why adopting it adds no new personal data to the plan file.
//

import Foundation

/// Where "did the student study during this window?" comes from.
protocol StudyActivitySource: Sendable {

    /// The LATEST recorded activity instant inside `window`, or `nil` when there was none.
    ///
    /// Implementations must treat `window` as inclusive at both ends: a session's own end is still its
    /// own time, and an activity stamped exactly at `scheduledAt` happened inside it.
    func latestActivity(in window: DateInterval) async -> Date?
}

/// The default: nothing is ever recorded.
///
/// A default that answers "no" keeps every existing call site — screens, previews, tests — compiling
/// unchanged, and makes the feature OPT-IN at the composition root rather than implied by a store
/// being reachable.
struct NoStudyActivitySource: StudyActivitySource {

    func latestActivity(in window: DateInterval) async -> Date? { nil }
}
