//
//  ContributionLog.swift
//  StudyForge
//
//  F07 — "Your contributions": what the student has actually made, newest first, grouped by month
//  and then by course.
//
//  WHY THERE IS NO STORE BEHIND THIS
//  ---------------------------------
//  Every row is an artefact that already exists: a saved summary, a flashcard deck, a quiz attempt.
//  Storing the list as well would be a second copy of facts the app already holds, and the copy is
//  the one that goes stale — a deck renamed or a summary deleted would leave a row nobody can open.
//  So this derives the list on demand from the artefacts themselves.
//
//  WHY THE COURSE COMES FROM THE MATERIAL
//  --------------------------------------
//  A summary and a deck do not record a course; they record the MATERIAL they were made from, and
//  the material holds `courseId`. So the course is resolved through it, and an artefact whose
//  material is gone (or was never filed) lands under "No course" rather than being dropped: the work
//  happened whether or not it was filed.
//

import Foundation

/// One thing the student made, with the date and title the list shows.
struct Contribution: Identifiable, Equatable, Sendable {

    /// What kind of work it was.
    enum Kind: String, Sendable, CaseIterable {
        case summary
        case deck
        case quizAttempt
    }

    let id: String
    let kind: Kind

    /// The artefact's own title — the summary's, the deck's, the quiz's.
    let title: String

    /// The course it belongs to, already resolved to a display name, or "No course".
    let course: String

    /// When it was made. A quiz ATTEMPT is dated by the attempt, not by the quiz's creation.
    let date: Date
}

/// One course's contributions inside a month.
struct ContributionCourseGroup: Identifiable, Equatable, Sendable {
    let course: String
    let items: [Contribution]

    var id: String { course }
}

/// One month's contributions, grouped by course. Months come newest first, courses alphabetically,
/// and items newest first — a reading order that does not depend on the order anything was loaded.
struct ContributionMonthGroup: Identifiable, Equatable, Sendable {
    let month: Date
    let courses: [ContributionCourseGroup]

    var id: Date { month }
}

/// Derives the contribution list, and the two per-deck and per-topic figures the screen shows beside
/// it.
enum ContributionLog {

    /// What an artefact with no course is filed under.
    ///
    /// A named bucket rather than an empty string: "No course" is a statement about where the work
    /// sits, and a truthful one.
    static var noCourse: String { L10n.progressNoCourse.string }

    /// Every contribution, newest first.
    ///
    /// - Parameters:
    ///   - materials: used only to resolve an artefact's `materialId` to its course.
    ///   - courseNames: course id to display name. A course the catalogue cannot name falls back to
    ///     "No course" rather than showing a raw id to a student.
    static func all(
        summaries: [Summary] = [],
        decks: [Deck] = [],
        quizzes: [Quiz] = [],
        materials: [Material] = [],
        courseNames: [String: String] = [:]
    ) -> [Contribution] {
        let courseByMaterial = Dictionary(
            materials.map { ($0.id, $0.courseId) },
            uniquingKeysWith: { first, _ in first }
        )

        func course(for materialID: String?) -> String {
            guard let materialID,
                  let courseID = courseByMaterial[materialID] ?? nil else { return noCourse }
            // A catalogue name when one is supplied, otherwise the course id itself: an identifier
            // is not pretty, but it is true, and inventing "No course" for work that IS filed would
            // hide it in the wrong bucket.
            let name = courseNames[courseID]
            return (name?.isEmpty == false ? name! : courseID)
        }

        var items: [Contribution] = []

        for summary in summaries {
            items.append(Contribution(
                id: "summary:\(summary.id)",
                kind: .summary,
                title: summary.title,
                course: course(for: summary.provenance.materialId),
                date: summary.createdAt
            ))
        }

        for deck in decks {
            items.append(Contribution(
                id: "deck:\(deck.id)",
                kind: .deck,
                title: deck.title,
                course: course(for: deck.materialId),
                date: deck.createdAt
            ))
        }

        for quiz in quizzes {
            // One row per ATTEMPT: sitting a quiz twice is two pieces of work, and dating both by
            // the quiz's creation would collapse them into one.
            for attempt in quiz.attempts {
                items.append(Contribution(
                    id: "attempt:\(quiz.id):\(attempt.id)",
                    kind: .quizAttempt,
                    title: quiz.title,
                    course: course(for: quiz.materialId),
                    date: attempt.createdAt
                ))
            }
        }

        return items.sorted { $0.date > $1.date }
    }

    /// `items` grouped by month, then by course.
    static func byMonth(
        _ items: [Contribution],
        calendar: Calendar = .current
    ) -> [ContributionMonthGroup] {
        let byMonth = Dictionary(grouping: items) { item -> Date in
            let parts = calendar.dateComponents([.year, .month], from: item.date)
            return calendar.date(from: parts) ?? calendar.startOfDay(for: item.date)
        }

        return byMonth.keys.sorted(by: >).map { month in
            let byCourse = Dictionary(grouping: byMonth[month] ?? [], by: \.course)
            let courses = byCourse.keys.sorted().map { course in
                ContributionCourseGroup(
                    course: course,
                    items: (byCourse[course] ?? []).sorted { $0.date > $1.date }
                )
            }
            return ContributionMonthGroup(month: month, courses: courses)
        }
    }

    // MARK: Flashcards — what the stored data can honestly say

    /// How many times this deck's cards were FORGOTTEN, from SM-2's own lapse counter.
    ///
    /// There is no per-card "correct" record, so this is the figure the data supports: a lapse is a
    /// review the student failed, and summing them per deck counts failures rather than inventing an
    /// accuracy.
    static func forgottenCount(_ deck: Deck) -> Int {
        deck.cards.reduce(0) { $0 + $1.sr.lapses }
    }

    /// Correct and wrong per topic for one quiz, from its most recent attempt.
    ///
    /// The attempt stores only `questionId` and whether that answer was right, so the topic is
    /// looked up on the question. A response whose question is gone is skipped rather than guessed:
    /// a number nobody recorded must not appear in a total.
    static func topicScores(for quiz: Quiz) -> [QuizTopicScore] {
        guard let attempt = quiz.latestAttempt else { return [] }

        let topicByQuestion = Dictionary(
            quiz.questions.map { ($0.id, $0.topic) },
            uniquingKeysWith: { first, _ in first }
        )

        var correct: [String: Int] = [:]
        var total: [String: Int] = [:]

        for response in attempt.responses {
            guard let topic = topicByQuestion[response.questionId] else { continue }
            total[topic, default: 0] += 1
            if response.isCorrect { correct[topic, default: 0] += 1 }
        }

        return total.keys.sorted().map { topic in
            QuizTopicScore(topic: topic, correct: correct[topic] ?? 0, total: total[topic] ?? 0)
        }
    }
}

