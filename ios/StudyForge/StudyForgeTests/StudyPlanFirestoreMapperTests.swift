//
//  StudyPlanFirestoreMapperTests.swift
//  StudyForgeTests
//
//  The `studyPlans/{id}` + `sessions` layout, proved without Firebase.
//
//  WHY THE `startedAt` CASES MATTER
//  -------------------------------
//  `StudySession.isInProgress` is `status == .pending && startedAt != nil`, and the week view headlines
//  "in progress" from it. If `startedAt` were written as `0` instead of omitted, every unstarted session
//  would read back as started at the epoch — so the tests pin "omitted when nil" specifically.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan Firestore mapper")
struct StudyPlanFirestoreMapperTests {

    private let ownerUid = "uid_saleh"

    private func input(
        subjects: [String] = ["Databases", "Networks"],
        weeklyHours: Int = 10,
        deadline: Date? = Date(timeIntervalSince1970: 1_765_000_000),
        examDates: [CourseExam] = [
            CourseExam(subject: "Databases", date: Date(timeIntervalSince1970: 1_765_500_000)),
        ],
        intensity: StudyIntensity = .balanced,
        blockedDays: [Int] = [1, 7]
    ) -> StudyPlanInput {
        StudyPlanInput(
            subjects: subjects,
            weeklyHours: weeklyHours,
            deadline: deadline,
            examDates: examDates,
            intensity: intensity,
            blockedDays: blockedDays
        )
    }

    private func session(
        id: String = "s1",
        subject: String = "Databases",
        minutes: Int = 45,
        scheduledAt: Date = Date(timeIntervalSince1970: 1_764_800_000),
        status: StudySessionStatus = .pending,
        startedAt: Date? = nil
    ) -> StudySession {
        StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: scheduledAt,
            status: status,
            startedAt: startedAt
        )
    }

    private func plan(sessions: [StudySession] = []) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: input(),
            sessions: sessions,
            createdAt: Date(timeIntervalSince1970: 1_764_700_000),
            updatedAt: Date(timeIntervalSince1970: 1_764_900_000)
        )
    }

    // MARK: - Plan

    @Test("A plan round-trips with its input, exam dates and blocked days")
    func planRoundTrip() throws {
        let original = plan(sessions: [session()])
        let document = StudyPlanFirestoreMapper.planDocument(
            for: original,
            ownerUid: ownerUid,
            revision: 1
        )

        let restored = try #require(
            StudyPlanFirestoreMapper.plan(
                id: "p1",
                document: document,
                sessions: original.sessions
            )
        )

        #expect(restored == original)
        #expect(restored.input.examDates.count == 1)
        #expect(restored.input.examDates.first?.subject == "Databases")
        #expect(restored.input.blockedDays == [1, 7])
        #expect(restored.input.deadline == original.input.deadline)
    }

    @Test("The plan document carries the ownerUid the rules check on create")
    func ownerUidIsWritten() {
        let document = StudyPlanFirestoreMapper.planDocument(for: plan(), ownerUid: ownerUid, revision: 1)
        #expect(document["ownerUid"] as? String == ownerUid)
    }

    @Test("A plan with no deadline omits the field instead of writing null")
    func noDeadlineOmitsField() throws {
        let noDeadline = StudyPlan(
            id: "p2",
            input: input(deadline: nil, examDates: []),
            sessions: []
        )
        let document = StudyPlanFirestoreMapper.planDocument(for: noDeadline, ownerUid: ownerUid, revision: 1)
        let inputDocument = try #require(document[StudyPlanDocumentLayout.input] as? [String: Any])

        #expect(inputDocument[StudyPlanDocumentLayout.deadline] == nil)

        let restored = try #require(
            StudyPlanFirestoreMapper.plan(id: "p2", document: document, sessions: [])
        )
        #expect(restored.input.deadline == nil)
        #expect(restored.input.examDates.isEmpty)
    }

    @Test("A document with no input is not a plan: a week cannot be explained without its recipe")
    func missingInputIsRejected() {
        var document = StudyPlanFirestoreMapper.planDocument(for: plan(), ownerUid: ownerUid, revision: 1)
        document.removeValue(forKey: StudyPlanDocumentLayout.input)
        #expect(StudyPlanFirestoreMapper.plan(id: "p1", document: document, sessions: []) == nil)
    }

    @Test("A plan with no updatedAt falls back to createdAt instead of 1970")
    func missingUpdatedAtFallsBack() throws {
        var document = StudyPlanFirestoreMapper.planDocument(for: plan(), ownerUid: ownerUid, revision: 1)
        document.removeValue(forKey: StudyPlanDocumentLayout.updatedAt)

        let restored = try #require(
            StudyPlanFirestoreMapper.plan(id: "p1", document: document, sessions: [])
        )
        #expect(restored.updatedAt == restored.createdAt)
    }

    // MARK: - Session

    @Test("A session round-trips, including a completion")
    func sessionRoundTrip() throws {
        let original = session(status: .completed, startedAt: Date(timeIntervalSince1970: 1_764_799_000))
        let document = StudyPlanFirestoreMapper.sessionDocument(for: original)
        let restored = try #require(
            StudyPlanFirestoreMapper.session(id: original.id, document: document)
        )

        #expect(restored == original)
        #expect(restored.status == .completed)
        #expect(restored.isInProgress == false)
    }

    @Test("An unstarted session omits startedAt, so it never reads back as started in 1970")
    func unstartedSessionOmitsStartedAt() throws {
        let document = StudyPlanFirestoreMapper.sessionDocument(for: session())

        #expect(document[StudyPlanDocumentLayout.startedAt] == nil)

        let restored = try #require(
            StudyPlanFirestoreMapper.session(id: "s1", document: document)
        )
        #expect(restored.startedAt == nil)
        #expect(restored.isInProgress == false)
    }

    @Test("A started but unfinished session is in progress")
    func startedSessionIsInProgress() throws {
        let started = session(startedAt: Date(timeIntervalSince1970: 1_764_799_500))
        let document = StudyPlanFirestoreMapper.sessionDocument(for: started)
        let restored = try #require(
            StudyPlanFirestoreMapper.session(id: "s1", document: document)
        )

        #expect(restored.isInProgress)
    }

    @Test("A session document carries no ownerUid: its parent plan is the boundary")
    func sessionHasNoOwnerUid() {
        let document = StudyPlanFirestoreMapper.sessionDocument(for: session())
        #expect(document[StudyPlanDocumentLayout.ownerUid] == nil)
    }

    @Test("A session with no subject or no date is not a session")
    func malformedSessionIsRejected() {
        var noSubject = StudyPlanFirestoreMapper.sessionDocument(for: session())
        noSubject.removeValue(forKey: StudyPlanDocumentLayout.sessionSubject)
        #expect(StudyPlanFirestoreMapper.session(id: "x", document: noSubject) == nil)

        var noDate = StudyPlanFirestoreMapper.sessionDocument(for: session())
        noDate.removeValue(forKey: StudyPlanDocumentLayout.scheduledAt)
        #expect(StudyPlanFirestoreMapper.session(id: "x", document: noDate) == nil)
    }

    @Test("An unknown status reads as pending, never as completed")
    func unknownStatusIsPending() throws {
        var document = StudyPlanFirestoreMapper.sessionDocument(for: session())
        document[StudyPlanDocumentLayout.status] = "finished-honestly"

        let restored = try #require(StudyPlanFirestoreMapper.session(id: "s1", document: document))
        // Trusting an unknown status would tell the student they had done work they had not.
        #expect(restored.status == .pending)
    }
}
