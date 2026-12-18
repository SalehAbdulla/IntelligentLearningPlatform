//
//  StudyDataSeed.swift
//  StudyForge
//
//  Sample study data for the `-seedStudyData` launch argument.
//
//  WHY THIS EXISTS
//  ---------------
//  `-seedLibrary` already fabricates a library (`Material.samples`), but the F06 and F07 screens
//  read three other artefacts — a plan, a deck and a quiz — and no launch argument produces them.
//  Reaching a populated Progress screen by hand means completing the wizard, generating a deck and
//  sitting three quizzes, and each of those spends an AI call. This is the fixture that makes
//  those screens reachable in one launch, with no network and no spend.
//
//  WHY THE DATA IS SHAPED THIS WAY
//  -------------------------------
//  Every figure the Progress screen shows needs a different shape of data, and a fixture with only
//  the happy path would demo none of it:
//
//   · the plan card needs all four session buckets at once, and `missed`/`upcoming` are decided by
//     the CLOCK, not by a stored status — so the sessions are placed relative to `now`;
//   · the subject rows need those buckets spread across two subjects, or the per-subject split
//     cannot be seen at all;
//   · the due schedule needs cards before today, inside today, and inside the next week;
//   · the quiz tiles need several attempts at DIFFERENT scores, or "best" and "last 3" are the
//     same number repeated and prove nothing.
//
//  DEBUG ONLY, like the other hatches. This fabricates a term's worth of study history, and a
//  shipping build must never do that.
//

#if DEBUG

import Foundation

/// The fixture behind `-seedStudyData`: one plan, one deck, one quiz.
///
/// `now` is a parameter rather than `Date()` so the clock-relative parts — missed versus upcoming,
/// overdue versus due today — are correct at whatever moment the app launches, and so a test could
/// build the same data at a fixed instant.
enum StudyDataSeed {

    private static let day: TimeInterval = 86_400

    private static let material = AIProvenance(
        materialId: "seed-material",
        pageNumbers: [1],
        confidence: .high
    )

    // MARK: - Plan

    /// Two subjects, eight sessions, all four status buckets populated.
    ///
    /// Counts: 2 done, 1 skipped, 2 missed, 3 upcoming — so the ring reads 25%, and `missed` is
    /// visibly separate from `skipped`, which is the distinction the card exists to make.
    static func plan(now: Date) -> StudyPlan {
        func session(
            _ subject: String,
            _ offsetDays: Double,
            _ status: StudySessionStatus
        ) -> StudySession {
            StudySession(
                subject: subject,
                estimatedMinutes: StudyIntensity.balanced.sessionMinutes,
                scheduledAt: now.addingTimeInterval(offsetDays * day),
                status: status
            )
        }

        return StudyPlan(
            input: StudyPlanInput(
                subjects: ["Biology", "Statistics"],
                weeklyHours: 6,
                intensity: .balanced
            ),
            sessions: [
                session("Biology", -5, .completed),
                session("Statistics", -4, .completed),
                // Explicitly declined, and counted apart from the missed session below.
                session("Biology", -3, .skipped),
                // Still `.pending` with its moment gone: missed by the clock, not by status.
                session("Statistics", -2, .pending),
                session("Biology", -1, .pending),
                // Ahead of the student.
                session("Statistics", 1, .pending),
                session("Biology", 2, .pending),
                session("Statistics", 3, .pending),
            ]
        )
    }

    // MARK: - Deck

    /// Four cards spanning every due bucket: overdue, today, the next seven days, and beyond.
    ///
    /// The fourth card is deliberate — a fixture where every card is due would not show that the
    /// "next 7 days" count excludes later cards.
    static func deck(now: Date) -> Deck {
        func card(_ front: String, _ back: String, dueIn offsetDays: Double) -> Flashcard {
            Flashcard(
                front: front,
                back: back,
                provenance: material,
                sr: SpacedRepetitionState(
                    interval: 6,
                    dueAt: now.addingTimeInterval(offsetDays * day),
                    reps: 2
                )
            )
        }

        return Deck(
            title: "Cell Biology",
            cards: [
                card("Mitochondria?", "The site of aerobic respiration.", dueIn: -2),
                card("Ribosome?", "Assembles proteins from amino acids.", dueIn: 0),
                card("Golgi apparatus?", "Modifies and packages proteins.", dueIn: 3),
                card("Nucleus?", "Stores the cell's DNA.", dueIn: 20),
            ]
        )
    }

    // MARK: - Quiz

    /// One quiz, three attempts at 50%, 75% and 100%.
    ///
    /// Three DIFFERENT scores, so "best" (100) and the last three (100, 75, 50) are visibly
    /// different figures rather than the same number repeated.
    static func quiz(now: Date) -> Quiz {
        let questions = (0..<4).map { index in
            QuizQuestion(
                id: "seed-question-\(index)",
                stem: "Sample question \(index + 1)",
                options: ["A", "B", "C", "D"],
                correctOptionIndex: 0,
                explanation: "Seeded for the demo; the answer is the first option.",
                topic: index.isMultiple(of: 2) ? "Cells" : "Genetics",
                provenance: material
            )
        }

        func attempt(correct: Int, daysAgo: Double) -> QuizAttempt {
            QuizAttempt(
                responses: questions.enumerated().map { index, question in
                    QuizResponse(
                        questionId: question.id,
                        selectedOptionIndex: 0,
                        isCorrect: index < correct
                    )
                },
                createdAt: now.addingTimeInterval(-daysAgo * day)
            )
        }

        return Quiz(
            title: "Cell Biology check",
            questionType: .multipleChoice,
            questions: questions,
            attempts: [
                attempt(correct: 2, daysAgo: 3),
                attempt(correct: 3, daysAgo: 2),
                attempt(correct: 4, daysAgo: 1),
            ]
        )
    }
}

#endif
