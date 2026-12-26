//
//  StoreStudyActivitySource.swift
//  StudyForge
//
//  F06 (stage 5b) — the real answer to "did the student study inside this window?", read from the
//  stores the app already keeps.
//
//  WHAT IT READS, AND WHAT IT REFUSES TO READ
//  ------------------------------------------
//  Four timestamp families, and nothing else: a quiz ATTEMPT's `createdAt`, a STUDENT coach
//  message's `createdAt`, a summary's `createdAt`, and a deck's `updatedAt`. No stems, no answers, no
//  card fronts, no coach text — the content never leaves the store, so adopting this adds no new
//  personal data to the plan file.
//
//  WHY THE COACH COUNTS ONLY THE STUDENT'S OWN TURNS
//  -------------------------------------------------
//  `CoachRole` distinguishes `.student` from `.coach`, and a coach reply is the app talking, not the
//  student studying. Counting it would let a conversation the student never engaged with record a
//  session as Done.
//
//  WHY EVERY READ IS `try?`
//  ------------------------
//  This runs inside the plan's reconciliation, in front of a write. A store that fails to load must
//  make its own family contribute nothing — it must never throw into the plan, and it must never hide
//  the other three. A failed read is therefore "no activity from here", the same reading an empty
//  store gets, and the next reconcile simply tries again.
//

import Foundation

/// Reads the four local stores for the latest study activity inside a window.
struct StoreStudyActivitySource: StudyActivitySource {

    private let quizzes: any QuizStore
    private let coach: any CoachStore
    private let summaries: any SummaryStore
    private let decks: any DeckStore

    init(
        quizzes: any QuizStore,
        coach: any CoachStore,
        summaries: any SummaryStore,
        decks: any DeckStore
    ) {
        self.quizzes = quizzes
        self.coach = coach
        self.summaries = summaries
        self.decks = decks
    }

    func latestActivity(in window: DateInterval) async -> Date? {
        var latest: Date?

        // INCLUSIVE at both ends: a session's own end is still its own time, and an activity stamped
        // exactly at `scheduledAt` happened inside it.
        func consider(_ date: Date) {
            guard date >= window.start, date <= window.end else { return }
            if let latest, latest >= date { return }
            latest = date
        }

        if let stored = try? await quizzes.all() {
            for quiz in stored {
                for attempt in quiz.attempts { consider(attempt.createdAt) }
            }
        }

        if let stored = try? await coach.threads() {
            for thread in stored {
                for message in thread.messages where message.role == .student {
                    consider(message.createdAt)
                }
            }
        }

        if let stored = try? await summaries.all() {
            for summary in stored { consider(summary.createdAt) }
        }

        // A deck moves on any write (a rename included), so this is the weakest of the four signals —
        // but it is still evidence that the student had the deck open and was reviewing it.
        if let stored = try? await decks.all() {
            for deck in stored { consider(deck.updatedAt) }
        }

        return latest
    }
}
