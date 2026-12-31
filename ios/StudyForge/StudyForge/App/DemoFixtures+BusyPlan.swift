//
//  DemoFixtures+BusyPlan.swift
//  StudyForge
//
//  The Busy profile's study plan and quizzes. Split out so each file stays readable; the contract
//  is the same as DemoFixtures: pure values, deterministic `demo_` ids, dates relative to `now`.
//

import Foundation

#if DEBUG
extension DemoFixtures {

    static func busyPlan(now: Date, at: (Int, Int, Int) -> Date) -> StudyPlan {
        var sessions: [StudySession] = [
            // In progress: started 20 minutes ago, so the hero ring reads partly done.
            StudySession(id: id("sess_trees"), subject: "Data Structures: Trees",
                         estimatedMinutes: 45, scheduledAt: at(10, 0, 0),
                         status: .pending, startedAt: now.addingTimeInterval(-20 * 60)),
            StudySession(id: id("sess_chem"), subject: "Chemistry: Flashcards",
                         estimatedMinutes: 30, scheduledAt: at(14, 0, 0)),
            StudySession(id: id("sess_quiz"), subject: "Maths: Quiz 2",
                         estimatedMinutes: 45, scheduledAt: at(18, 0, 0)),
        ]
        let later: [[(String, Int, Int)]] = [
            [("Data Structures: Trees", 45, 10), ("Maths: Quiz 2", 30, 15), ("Chemistry: Flashcards", 30, 19)],
            [("Unix Fundamentals", 45, 11), ("Data Structures: Trees", 45, 17)],
            [("Intro to Algorithms", 30, 10)],
            [("Chemistry: Flashcards", 30, 16)],
        ]
        for (index, day) in later.enumerated() {
            for (j, spec) in day.enumerated() {
                sessions.append(StudySession(
                    id: id("sess_d\(index)_\(j)"), subject: spec.0,
                    estimatedMinutes: spec.1,
                    scheduledAt: at(spec.2, 0, index + 1)
                ))
            }
        }
        return StudyPlan(
            id: id("plan"),
            input: StudyPlanInput(subjects: ["Data Structures", "Chemistry", "Maths"],
                                  weeklyHours: 6, intensity: .balanced),
            sessions: sessions,
            createdAt: now.addingTimeInterval(-86_400 * 3),
            updatedAt: now
        )
    }

    static func busyQuizzes(now: Date) -> [Quiz] {
        let questions = makeQuestions(materialId: id("mat_trees"), topic: "Trees")
        // Four of five correct = 80 % on the completed quiz.
        let attempt = QuizAttempt(
            id: id("attempt_1"),
            responses: questions.enumerated().map { idx, q in
                QuizResponse(questionId: q.id,
                             selectedOptionIndex: idx == 4 ? 0 : q.correctOptionIndex,
                             isCorrect: idx != 4)
            },
            createdAt: now.addingTimeInterval(-86_400)
        )
        return [
            Quiz(id: id("quiz_trees"), title: "Trees quiz", materialId: id("mat_trees"),
                 questionType: .multipleChoice, questions: questions,
                 timerMinutes: 10, attempts: [attempt],
                 createdAt: now.addingTimeInterval(-86_400)),
            Quiz(id: id("quiz_unix"), title: "Unix check", materialId: id("mat_unix"),
                 questionType: .multipleChoice,
                 questions: makeQuestions(materialId: id("mat_unix"), topic: "Unix"),
                 timerMinutes: nil, attempts: [],
                 createdAt: now.addingTimeInterval(-2 * 86_400)),
            Quiz(id: id("quiz_chem"), title: "Chem quick quiz", materialId: id("mat_chem_scan"),
                 questionType: .multipleChoice,
                 questions: makeQuestions(materialId: id("mat_chem_scan"), topic: "Chemistry"),
                 timerMinutes: nil, attempts: [],
                 createdAt: now.addingTimeInterval(-3 * 86_400)),
        ]
    }
}
#endif
