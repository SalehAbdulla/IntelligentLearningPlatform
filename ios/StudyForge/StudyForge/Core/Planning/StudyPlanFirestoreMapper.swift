//
//  StudyPlanFirestoreMapper.swift
//  StudyForge
//
//  `studyPlans/{id}` + `studyPlans/{id}/sessions/{id}` ⇄ `StudyPlan`.
//
//  THE INPUT IS STORED AS A MAP, NOT AS JSON IN A STRING
//  ----------------------------------------------------
//  `StudyPlanInput` is a `Codable` struct whose own decoder defines the backward-compatible defaults
//  (`examDates` and `blockedDays` both read as empty when absent). Writing it as a nested map keeps
//  every field queryable — "which students have an exam this week" is a real tutor question — while
//  still letting a document written before a field existed decode, because the defaults live in the
//  type, not in this file.
//
//  WHY `deadline` AND `examDates` ARE DOUBLES
//  ------------------------------------------
//  Same rule as everywhere else in this layer: `timeIntervalSince1970` Doubles keep the mapper pure
//  Foundation so the test target can exercise it without the SDK (docs/04 §8, D23).
//
//  WHY A SESSION HAS NO `ownerUid`
//  -------------------------------
//  `firestore.rules` reads and writes a session only through its parent plan
//  (`plan().ownerUid == uid()`), exactly like a card through its deck. A copied `ownerUid` on every
//  session would be a second source of truth that a re-plan could leave stale.
//

import Foundation

/// Field names for a plan and its sessions.
enum StudyPlanDocumentLayout {

    static let collection = "studyPlans"
    static let sessions = "sessions"

    // Plan
    static let ownerUid = "ownerUid"
    static let input = "input"
    static let createdAt = "createdAt"
    static let updatedAt = "updatedAt"

    // Input (nested map)
    static let subjects = "subjects"
    static let weeklyHours = "weeklyHours"
    static let deadline = "deadline"
    static let examDates = "examDates"
    static let intensity = "intensity"
    static let blockedDays = "blockedDays"

    /// One exam date: the subject name and the moment.
    static let examSubject = "subject"
    static let examDate = "date"

    // Session
    static let sessionSubject = "subject"
    static let estimatedMinutes = "estimatedMinutes"
    static let scheduledAt = "scheduledAt"
    static let status = "status"
    static let startedAt = "startedAt"
}

/// The mapping between a `StudyPlan`/`StudySession` and its documents.
enum StudyPlanFirestoreMapper {}

extension StudyPlanFirestoreMapper {

    // MARK: - Plan document

    /// The plan's own document, including its input, without its sessions.
    static func planDocument(for plan: StudyPlan, ownerUid: String) -> [String: Any] {
        var input: [String: Any] = [
            StudyPlanDocumentLayout.subjects: plan.input.subjects,
            StudyPlanDocumentLayout.weeklyHours: plan.input.weeklyHours,
            StudyPlanDocumentLayout.intensity: plan.input.intensity.rawValue,
            StudyPlanDocumentLayout.blockedDays: plan.input.blockedDays,
        ]
        if let deadline = plan.input.deadline {
            input[StudyPlanDocumentLayout.deadline] = deadline.timeIntervalSince1970
        }
        input[StudyPlanDocumentLayout.examDates] = plan.input.examDates.map {
            [
                StudyPlanDocumentLayout.examSubject: $0.subject,
                StudyPlanDocumentLayout.examDate: $0.date.timeIntervalSince1970,
            ]
        }

        return [
            StudyPlanDocumentLayout.ownerUid: ownerUid,
            StudyPlanDocumentLayout.input: input,
            StudyPlanDocumentLayout.createdAt: plan.createdAt.timeIntervalSince1970,
            StudyPlanDocumentLayout.updatedAt: plan.updatedAt.timeIntervalSince1970,
        ]
    }

    /// Rebuilds a plan from its document plus the sessions read from the subcollection.
    ///
    /// `nil` when the document is not a plan. A plan without an `input` cannot be re-planned or
    /// explained, so it is rejected rather than shown as an empty week; `subjects` and `weeklyHours`
    /// default so a partially written input still opens instead of vanishing.
    static func plan(
        id: String,
        document: [String: Any],
        sessions: [StudySession]
    ) -> StudyPlan? {
        guard
            let inputDocument = document[StudyPlanDocumentLayout.input] as? [String: Any],
            let createdSeconds = document[StudyPlanDocumentLayout.createdAt] as? Double
        else {
            return nil
        }

        let examDates = (inputDocument[StudyPlanDocumentLayout.examDates] as? [[String: Any]] ?? [])
            .compactMap { entry -> CourseExam? in
                guard
                    let subject = entry[StudyPlanDocumentLayout.examSubject] as? String,
                    let seconds = entry[StudyPlanDocumentLayout.examDate] as? Double
                else {
                    return nil
                }
                return CourseExam(subject: subject, date: Date(timeIntervalSince1970: seconds))
            }

        let deadline = (inputDocument[StudyPlanDocumentLayout.deadline] as? Double)
            .map { Date(timeIntervalSince1970: $0) }

        let input = StudyPlanInput(
            subjects: inputDocument[StudyPlanDocumentLayout.subjects] as? [String] ?? [],
            weeklyHours: inputDocument[StudyPlanDocumentLayout.weeklyHours] as? Int ?? 0,
            deadline: deadline,
            examDates: examDates,
            intensity: StudyIntensity(
                rawValue: inputDocument[StudyPlanDocumentLayout.intensity] as? String ?? ""
            ) ?? .balanced,
            blockedDays: inputDocument[StudyPlanDocumentLayout.blockedDays] as? [Int] ?? []
        )

        let updatedSeconds =
            document[StudyPlanDocumentLayout.updatedAt] as? Double ?? createdSeconds

        return StudyPlan(
            id: id,
            input: input,
            sessions: sessions,
            createdAt: Date(timeIntervalSince1970: createdSeconds),
            updatedAt: Date(timeIntervalSince1970: updatedSeconds)
        )
    }
}
