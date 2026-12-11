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
#if canImport(CoreFoundation)
import CoreFoundation
#endif

/// Field names for a plan and its sessions.
enum StudyPlanDocumentLayout {

    static let collection = "studyPlans"
    static let sessions = "sessions"

    // Plan
    static let ownerUid = "ownerUid"
    static let input = "input"
    static let createdAt = "createdAt"
    static let updatedAt = "updatedAt"

    /// The stored version (FD-17). Absent on a document written before the field existed, which reads
    /// as `0` — "never written" — and the first save after that starts the sequence at 1.
    static let revision = "revision"

    // Input (nested map)
    static let subjects = "subjects"
    static let weeklyHours = "weeklyHours"
    static let deadline = "deadline"
    static let examDates = "examDates"
    static let intensity = "intensity"
    static let blockedDays = "blockedDays"

    /// The weekly availability grid (F06 Task 03). Absent on a plan written before the field
    /// existed, which is why it decodes to `[]` rather than failing.
    static let timeBlocks = "timeBlocks"

    /// One availability cell: its `Calendar` weekday (1 = Sunday … 7 = Saturday) and the minute of
    /// the day the slot starts. Duration is NOT stored — `TimeSlot.durationMinutes` derives it from
    /// `WeeklyAvailabilityGrid`, exactly as in the file store.
    static let slotWeekday = "weekday"
    static let slotStartMinute = "startMinute"

    /// The session length chosen on G04, stored AS SUPPLIED. Absent means `.intensity` — no choice,
    /// which is also what every pre-G04 plan means. Never `0`, which would read as a choice.
    static let sessionMinutes = "sessionMinutes"

    /// One exam date: the subject name and the moment.
    static let examSubject = "subject"
    static let examDate = "date"

    // Session
    static let sessionSubject = "subject"
    static let estimatedMinutes = "estimatedMinutes"
    static let scheduledAt = "scheduledAt"
    static let status = "status"
    static let startedAt = "startedAt"

    /// When the student marked the session done (FD-11, corrected 9 Dec 2026).
    ///
    /// A SEPARATE field from `scheduledAt` on purpose. The planned slot is not the completion instant,
    /// and the learning-history record needs an honest activity date: reusing `scheduledAt` would date
    /// last week's slot with today's study, which inflates a streak without anyone lying. Absent on
    /// every session completed before the field existed — those cannot be dated, so they are not
    /// archived and the deletion refusal stands.
    static let completedAt = "completedAt"
}

/// The mapping between a `StudyPlan`/`StudySession` and its documents.
enum StudyPlanFirestoreMapper {}

/// What a stored plan document turned out to be.
///
/// Three outcomes, because "I could not read this" and "this was never a plan" must never collapse
/// into the same `nil`: the first must be REPORTED so an unreadable plan is not silently replaced by
/// a new one, the second is just a document of another kind and is skipped.
enum StudyPlanDecodeResult: Equatable {
    case plan(StudyPlan)
    /// A plan-shaped document this build cannot read, with a reason for the log and the screen.
    case unreadable(reason: String)
}

/// One stored scalar, read explicitly.
///
/// WHY THIS EXISTS: `as? Int` answers `nil` for *both* "the key is missing" and "the value is a
/// string", so a malformed document becomes indistinguishable from a legacy one — and a later save
/// then writes the default over data nobody could read. `missing`, `null` and `malformed` are three
/// separate answers here (FIX-01), and only the first two may produce a default.
enum StoredScalar<Value: Equatable>: Equatable {
    /// The key is not in the document at all — a legacy record, or a field never written.
    case missing
    /// The key is present and holds an explicit `null`. Not the same fact as `missing`: something
    /// deliberately stored "no value", and a later `merge: true` write will NOT clear it (FIX-04).
    case null
    case value(Value)
    case malformed(reason: String)
}

extension StudyPlanFirestoreMapper {

    /// Reads an integer the way Firestore actually stores one.
    ///
    /// Firestore has BOTH integer and floating-point numeric types, and the Apple SDK surfaces an
    /// integer as `Int64` and a double as `Double` — it does not normalise everything to `Double`,
    /// which an earlier comment in this file claimed and this correction removes (FIX-02).
    ///
    /// So: `Int` and `Int64` are integers; a `Double` is accepted only when it is finite, integral
    /// and inside `Int`'s range; a `Bool` is REJECTED BEFORE any numeric conversion, because Swift's
    /// bridging can otherwise turn `true` into `1` on some paths — a boolean is never a number. A
    /// `String`, an array, a map, a non-finite number and an out-of-range number are `malformed`,
    /// never `missing`.
    static func storedInt(_ raw: Any?, field: String) -> StoredScalar<Int> {
        guard let raw else { return .missing }
        if raw is NSNull { return .null }
        if isBoolean(raw) { return .malformed(reason: "\(field) is a boolean") }

        if let int = raw as? Int { return .value(int) }
        if let int64 = raw as? Int64, let int = Int(exactly: int64) { return .value(int) }

        if let double = raw as? Double {
            guard double.isFinite, double.rounded() == double,
                  let int = Int(exactly: double)
            else {
                return .malformed(reason: "\(field) is not a whole number (\(double))")
            }
            return .value(int)
        }

        return .malformed(reason: "\(field) is not a number (\(type(of: raw)))")
    }

    /// Whether a stored value is a Boolean rather than a number.
    ///
    /// `raw is Bool` is NOT a reliable test, and this was measured rather than assumed on the
    /// toolchain in use: `NSNumber(value: 1) is Bool` is **true**, while `NSNumber(value: true)
    /// as? Int` is **1**. A naive `is Bool` therefore rejects the legitimate integer 1 and, missing
    /// it, would read `true` as 1.
    ///
    /// The type CODE is not enough either — `'c'` is also how a small signed integer can arrive — so
    /// the runtime's own Boolean type identity is used: `CFGetTypeID` against `CFBooleanGetTypeID()`.
    /// That is the only test that asks "is this actually a CFBoolean", which is what Firestore's
    /// boolean maps to.
    static func isBoolean(_ raw: Any) -> Bool {
        if type(of: raw) == Bool.self { return true }
        guard let number = raw as? NSNumber else { return false }
        #if canImport(CoreFoundation)
        // macOS/iOS: ask the runtime what the object IS. This is the authoritative test and the one
        // the app will run; it is also the only one that cannot confuse a small integer with a
        // Boolean.
        return CFGetTypeID(number) == CFBooleanGetTypeID()
        #else
        // Windows harness only: CoreFoundation is not a separate module on this toolchain, so the
        // Objective-C type code is the proxy. Firestore returns integers as 64-bit, so the only
        // 'c'-coded number a stored plan document can hold is a Boolean. This branch must not be
        // described as SDK-verified behaviour — the macOS path above is.
        return String(cString: number.objCType) == "c"
        #endif
    }
}

extension StudyPlanFirestoreMapper {

    // MARK: - Plan document

    /// The plan's own document, including its input, without its sessions.
    static func planDocument(
        for plan: StudyPlan,
        ownerUid: String,
        revision: Int
    ) -> [String: Any] {
        var input: [String: Any] = [
            StudyPlanDocumentLayout.subjects: plan.input.subjects,
            StudyPlanDocumentLayout.weeklyHours: plan.input.weeklyHours,
            StudyPlanDocumentLayout.intensity: plan.input.intensity.rawValue,
            StudyPlanDocumentLayout.blockedDays: plan.input.blockedDays,
        ]
        if let deadline = plan.input.deadline {
            input[StudyPlanDocumentLayout.deadline] = deadline.timeIntervalSince1970
        }
        // ALWAYS written, even when empty. An empty array is a statement ("no slot selected"), and
        // omitting it would be indistinguishable from a legacy document — the ambiguity
        // `StudyPlanInput.init(from:)` exists to remove on the JSON side.
        input[StudyPlanDocumentLayout.timeBlocks] = plan.input.timeBlocks.map {
            [
                StudyPlanDocumentLayout.slotWeekday: $0.weekday,
                StudyPlanDocumentLayout.slotStartMinute: $0.startMinute,
            ]
        }
        // Omitted when `nil`, so "no choice was ever made" round-trips as absent rather than as a 0
        // that `sessionDurationChoice` would report as refused.
        if let sessionMinutes = plan.input.sessionMinutes {
            input[StudyPlanDocumentLayout.sessionMinutes] = sessionMinutes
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
            // WRITTEN FROM THE CALLER'S ARGUMENT, NOT FROM `plan.revision` (FD-17). The store decides
            // the next version after comparing against what is on the server; writing the incoming
            // value would echo the caller's guess back at the database and make the security rule's
            // `new == old + 1` check meaningless.
            StudyPlanDocumentLayout.revision: revision,
        ]
    }

    /// The version a stored plan document holds, or `0` when it holds none.
    ///
    /// Defensive about the shape rather than casting directly: a document edited by hand could hold a
    /// string here, and `as? Int` would answer `nil` — indistinguishable from "no revision", which
    /// would let a stale write through as if it were the first. `storedInt` separates missing, null,
    /// malformed and value (FIX-01), and `malformed` is treated as `0` only because the alternative is
    /// refusing every save of a plan whose unrelated field is damaged; the rule on the server still
    /// requires `new == old + 1`, so a damaged document cannot be silently overwritten either.
    static func storedRevision(of document: [String: Any]?) -> Int {
        guard let document else { return 0 }
        switch storedInt(document[StudyPlanDocumentLayout.revision], field: StudyPlanDocumentLayout.revision) {
        case let .value(revision) where revision >= 0:
            return revision
        case .missing, .null, .malformed, .value:
            return 0
        }
    }

    /// Rebuilds a plan from its document plus the sessions read from the subcollection, saying
    /// WHICH KIND of failure it met.
    ///
    /// A document without an `input` cannot be re-planned or explained, so it is a refusable `unreadable` case rather
    /// than an empty week. A plan-shaped document with an unreadable field is `unreadable`, and the
    /// store reports that instead of dropping it — a silently dropped plan is one the student
    /// re-creates, and the write after that overwrites a document nobody could read.
    static func planResult(
        id: String,
        document: [String: Any],
        sessions: [StudySession]
    ) -> StudyPlanDecodeResult {
        // A DOCUMENT THAT NEVER HELD A PLAN IS NOT A BROKEN PLAN (FIX-05).
        //
        // The collection is written only by this app, so "no `input`" alone is not evidence that the
        // document belongs to something else: a partially written or damaged plan would be silently
        // skipped, the student would re-create it, and the new document would replace data that was
        // recoverable. The collection is dedicated (only this app writes it), so anything that is not a
        // readable plan is `unreadable`; the only case treated as empty is a document holding none
        // of the three identifying fields.
        let looksLikePlan = document.keys.contains(StudyPlanDocumentLayout.input)
            || document.keys.contains(StudyPlanDocumentLayout.createdAt)
            || document.keys.contains(StudyPlanDocumentLayout.ownerUid)
        guard looksLikePlan else { return .unreadable(reason: "document is empty") }
        guard let inputDocument = document[StudyPlanDocumentLayout.input] as? [String: Any] else {
            return .unreadable(
                reason: document.keys.contains(StudyPlanDocumentLayout.input)
                    ? "input is not a map"
                    : "input is missing"
            )
        }
        guard let createdSeconds = document[StudyPlanDocumentLayout.createdAt] as? Double,
              createdSeconds.isFinite
        else {
            return .unreadable(
                reason: document[StudyPlanDocumentLayout.createdAt] == nil
                    ? "createdAt is missing"
                    : "createdAt is not a timestamp"
            )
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

        // The grid: absent is "no slot selected"; present-but-unreadable is a refusal, never an
        // empty grid — see `timeBlocks(from:)`.
        let timeBlocks: [TimeSlot]
        switch Self.timeBlocks(from: inputDocument[StudyPlanDocumentLayout.timeBlocks]) {
        case .missing, .null:
            timeBlocks = []
        case let .value(blocks):
            timeBlocks = blocks
        case let .malformed(reason):
            return .unreadable(reason: reason)
        }

        // The session length: absent is "no choice"; present-but-unreadable is a refusal. A stored
        // value is PRESERVED VERBATIM, valid or not, so `sessionDurationChoice` can report a refusal
        // instead of the app silently applying the intensity default.
        let sessionMinutes: Int?
        switch Self.storedInt(
            inputDocument[StudyPlanDocumentLayout.sessionMinutes],
            field: StudyPlanDocumentLayout.sessionMinutes
        ) {
        case .missing, .null:
            // An absent key and an explicit null both mean "no choice". They are different stored
            // facts, and `clearedFieldPaths(for:)` uses the difference: a null left in place would
            // survive a `merge: true` write, so the writer is told to delete it.
            sessionMinutes = nil
        case let .value(minutes):
            sessionMinutes = minutes
        case let .malformed(reason):
            return .unreadable(reason: reason)
        }

        let input = StudyPlanInput(
            subjects: inputDocument[StudyPlanDocumentLayout.subjects] as? [String] ?? [],
            weeklyHours: inputDocument[StudyPlanDocumentLayout.weeklyHours] as? Int ?? 0,
            deadline: deadline,
            examDates: examDates,
            intensity: StudyIntensity(
                rawValue: inputDocument[StudyPlanDocumentLayout.intensity] as? String ?? ""
            ) ?? .balanced,
            blockedDays: inputDocument[StudyPlanDocumentLayout.blockedDays] as? [Int] ?? [],
            timeBlocks: timeBlocks,
            sessionMinutes: sessionMinutes
        )

        let updatedSeconds =
            document[StudyPlanDocumentLayout.updatedAt] as? Double ?? createdSeconds

        return .plan(
            StudyPlan(
                id: id,
                input: input,
                sessions: sessions,
                createdAt: Date(timeIntervalSince1970: createdSeconds),
                updatedAt: Date(timeIntervalSince1970: updatedSeconds),
                // The version travels with the plan so the caller can offer it back when it writes
                // (FD-17). A document written before the field existed yields 0, which the store
                // treats as "no version held" and replaces with a real one on the next save.
                // Carried so a migration can VERIFY ownership instead of assigning it.
                revision: Self.storedRevision(of: document),
                ownerUid: document[StudyPlanDocumentLayout.ownerUid] as? String
            )
        )
    }

    /// The availability grid, read strictly.
    ///
    /// Absent and `NSNull` both mean "no slot selected" — a legacy document and an empty grid are
    /// the same statement here, as `examDates` and `blockedDays` already behave. Anything present
    /// that is not a list of maps carrying two whole numbers is `malformed`, so the document is
    /// refused rather than rewritten as an empty grid.
    static func timeBlocks(from raw: Any?) -> StoredScalar<[TimeSlot]> {
        guard let raw else { return .missing }
        if raw is NSNull { return .null }

        guard let elements = raw as? [Any] else {
            return .malformed(reason: "timeBlocks is not a list (\(type(of: raw)))")
        }

        var blocks: [TimeSlot] = []
        blocks.reserveCapacity(elements.count)
        for (index, element) in elements.enumerated() {
            guard let entry = element as? [String: Any] else {
                return .malformed(reason: "timeBlocks[\(index)] is not a map")
            }
            let weekday: Int
            switch Self.storedInt(entry[StudyPlanDocumentLayout.slotWeekday],
                                  field: "timeBlocks[\(index)].weekday") {
            case let .value(value): weekday = value
            case .missing: return .malformed(reason: "timeBlocks[\(index)] has no weekday")
            case .null: return .malformed(reason: "timeBlocks[\(index)].weekday is null")
            case let .malformed(reason): return .malformed(reason: reason)
            }
            let startMinute: Int
            switch Self.storedInt(entry[StudyPlanDocumentLayout.slotStartMinute],
                                  field: "timeBlocks[\(index)].startMinute") {
            case let .value(value): startMinute = value
            case .missing: return .malformed(reason: "timeBlocks[\(index)] has no startMinute")
            case .null: return .malformed(reason: "timeBlocks[\(index)].startMinute is null")
            case let .malformed(reason): return .malformed(reason: reason)
            }
            blocks.append(TimeSlot(weekday: weekday, startMinute: startMinute))
        }
        return .value(blocks)
    }

    /// The original optional entry point, kept so existing callers and tests keep working.
    ///
    /// `nil` now means "not a plan OR unreadable"; a caller that must tell those apart — the store
    /// does — calls `planResult` instead.
    static func plan(
        id: String,
        document: [String: Any],
        sessions: [StudySession]
    ) -> StudyPlan? {
        guard case let .plan(plan) = planResult(id: id, document: document, sessions: sessions)
        else { return nil }
        return plan
    }
}

// MARK: - Fields a merge write must DELETE (FIX-04)

/// A plan-level optional field a write must delete rather than omit.
///
/// Typed, not a dotted string. The previous version returned `"input.sessionMinutes"` and the store
/// split it on `"."`, silently ignoring any path it could not parse — the same kind of silent no-op
/// this whole correction exists to remove. An exhaustive switch over a small enum cannot lose a case.
enum StudyPlanClearedField: Equatable, Sendable {
    case inputSessionMinutes
    case inputDeadline
}

/// A session-level optional field a write must delete rather than omit.
enum StudySessionClearedField: Equatable, Sendable {
    case startedAt
}

extension StudyPlanFirestoreMapper {

    /// Optional plan fields the payload no longer carries.
    ///
    /// `setData(merge: true)` only writes the keys it IS given: a field absent from the payload
    /// keeps whatever is already stored. Clearing the session length or the plan deadline therefore
    /// has to be an explicit `FieldValue.delete()`, or `sessionMinutes: 45` survives the student
    /// switching back to "use the intensity default" and every reload re-applies it. The mapper
    /// cannot call `FieldValue.delete()` itself (it is deliberately Foundation-only, D23), so it
    /// names the fields and the store performs the deletion.
    static func clearedFields(for plan: StudyPlan) -> [StudyPlanClearedField] {
        var fields: [StudyPlanClearedField] = []
        if plan.input.sessionMinutes == nil { fields.append(.inputSessionMinutes) }
        if plan.input.deadline == nil { fields.append(.inputDeadline) }
        return fields
    }

    /// The same rule for one session: a cleared start time must actually disappear.
    ///
    /// This is not cosmetic — `isInProgress` is `status == .pending && startedAt != nil`, so a stale
    /// `startedAt` left behind by a merge write makes a rescheduled session look started.
    static func clearedFields(for session: StudySession) -> [StudySessionClearedField] {
        session.startedAt == nil ? [.startedAt] : []
    }
}
