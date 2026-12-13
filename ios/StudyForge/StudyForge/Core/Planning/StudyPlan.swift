//
//  StudyPlan.swift
//  StudyForge
//
//  A generated study plan: the input the student gave the wizard, and the sessions the scheduler
//  laid out for the coming week.
//
//  WHY SESSIONS LIVE ON THE PLAN
//  -----------------------------
//  The week view needs the whole plan at once, and marking a session done is one write. Firestore
//  splits them (`studyPlans/{id}`, `sessions/{id}`, `deadlines/{id}`) for scale, but the local,
//  on-device store has no such limit — and the store seam hides a future split.
//

import Foundation

/// How hard the plan is packed. Maps to a session length.
enum StudyIntensity: String, Sendable, CaseIterable, Codable {
    case light
    case balanced
    case intensive

    /// The length of one study session in minutes.
    var sessionMinutes: Int {
        switch self {
        case .light: 30
        case .balanced: 45
        case .intensive: 60
        }
    }
}

/// One course's exam date, carried on the plan rather than on the profile.
///
/// WHY IT LIVES HERE AND NOT ON THE PROFILE
/// ----------------------------------------
/// docs/03 §B draws exam-date pickers on B03 (profile setup) and they were deliberately not
/// built there: an exam date is per-course and per-term, so a date written into the profile
/// document goes stale the moment the term ends with nothing left to clear it. That is docs/09
/// Q11, and `Core/Profile/StudyGoals.swift` records the same reasoning. A plan is regenerated
/// for the term the student is actually in, so it is the one document where the date stays true.
///
/// WHY THE SUBJECT IS THE KEY
/// --------------------------
/// The wizard refuses a repeated subject (`addSubject` de-duplicates on the way in), so each
/// subject appears at most once. Its name is therefore both a unique key and exactly the join
/// the scheduler needs when it asks "has this subject an exam?" — no id to keep in step.
struct CourseExam: Equatable, Sendable, Codable {
    /// The subject's name: the identical string held in `StudyPlanInput.subjects`.
    var subject: String
    var date: Date
}

/// The geometry of the weekly availability grid (F06 Task 03, part two) — ONE place to change
/// when the design changes. The approved design fixes a one-hour slot and a 06:00–24:00 daily
/// window (docs/03 §G02's "days × time blocks"); every validity rule reads these three numbers,
/// so tightening or widening the grid cannot drift between call sites.
enum WeeklyAvailabilityGrid {
    /// One selectable slot, in minutes. Minutes everywhere — never hours, never a `Date`.
    static let slotMinutes = 60
    /// First selectable minute of the day, inclusive (06:00).
    static let dayStartMinute = 6 * 60
    /// End of the last slot, exclusive (24:00): the slot starting at 23:00 ends at 24:00.
    static let dayEndMinute = 24 * 60
    /// How many slots one day offers: (1440 − 360) ÷ 60 = 18.
    static var slotsPerDay: Int { (dayEndMinute - dayStartMinute) / slotMinutes }
}

/// One selectable cell of the weekly grid: a weekday and the minute the slot starts.
///
/// WHY MINUTES AND NOT A `Date`
/// -----------------------------
/// A slot is recurring weekly geometry, not an instant — a `Date` would pin it to one calendar
/// week and drag a time zone into equality. `weekday` uses the SAME `Calendar` numbering as
/// `StudyPlanInput.blockedDays` (1 = Sunday … 7 = Saturday), so one convention serves both
/// fields and no conversion table exists to get wrong. Duration is derived from the grid
/// configuration rather than stored, so a slot cannot claim a length the grid does not have.
struct TimeSlot: Equatable, Hashable, Sendable, Codable {
    /// `Calendar` weekday, 1 = Sunday … 7 = Saturday — identical to `blockedDays`.
    var weekday: Int
    /// Minutes from midnight when the slot starts. Always inside the grid window and aligned
    /// to `WeeklyAvailabilityGrid.slotMinutes`; `StudyPlanInput` enforces both on the way in,
    /// the same way `blockedDays` is canonicalised.
    var startMinute: Int
    /// The slot's length in minutes, from the central configuration (never stored).
    var durationMinutes: Int { WeeklyAvailabilityGrid.slotMinutes }
}

/// What the student told the wizard. This is the reusable "recipe" a re-plan re-runs.
struct StudyPlanInput: Equatable, Sendable, Codable {
    var subjects: [String]
    var weeklyHours: Int

    /// The next exam or assignment date, when there is one. `nil` means "no deadline yet".
    var deadline: Date?

    /// Per-course exam dates. Empty means "none entered" — and also, deliberately, "this plan
    /// was written before the field existed". Those two readings have to be the same one, which
    /// is what `init(from:)` below exists to guarantee.
    var examDates: [CourseExam]

    var intensity: StudyIntensity

    /// Weekdays the student cannot study, in `Calendar` weekday numbering (1 = Sunday …
    /// 7 = Saturday). Empty means "every day is available" — and, deliberately, also "this
    /// plan was written before the field existed", exactly like `examDates` above, which is
    /// what `init(from:)` guarantees. Canonicalised on the way in (unique, sorted, in range)
    /// so the planner's iteration, a test's expectation and the stored JSON always agree.
    var blockedDays: [Int]

    /// Cells of the weekly availability grid the student tapped (F06 Task 03, part two).
    /// Empty means "no slot selected yet" — and, deliberately, also "this plan was written
    /// before the field existed", exactly like `blockedDays` above: a legacy plan decodes to
    /// an empty grid and is never silently given or robbed of time. Canonicalised on the way
    /// in (valid, unique, sorted) by `canonicalTimeBlocks`. It does NOT reinterpret
    /// `weeklyHours` (still the requested study duration) or `blockedDays` (still whole days
    /// off the week).
    var timeBlocks: [TimeSlot]

    /// The session length the student chose on G04, or `nil` to use the intensity's own length.
    ///
    /// STORED AS SUPPLIED, and that is deliberate (corrected 2 Dec 2026). It is never rewritten: an
    /// unacceptable value stays in the document so it can be REPORTED, and `sessionDurationChoice`
    /// distinguishes "no choice was ever made" (`.intensity`, which is also what every pre-G04 plan
    /// decodes to) from "a choice was made that the control cannot produce" (`.refused`). Consumers use
    /// `effectiveSessionMinutes`, not this property, so the fallback exists in exactly one place.
    ///
    /// WHY A STORED OVERRIDE IS JUSTIFIED HERE AND `partial` WAS NOT
    /// ------------------------------------------------------------
    /// This is the student's own input, like `weeklyHours` or `blockedDays`: a plan generated at 90
    /// minutes must reload at 90 minutes, or the calendar would redraw a week the student never
    /// chose. It records a choice that already happened. `partial` recorded a POLICY (J-4) that had
    /// not been approved. A value the UI can produce needs storing; a rule nobody has made does not.
    var sessionMinutes: Int?

    init(
        subjects: [String],
        weeklyHours: Int,
        deadline: Date? = nil,
        examDates: [CourseExam] = [],
        intensity: StudyIntensity,
        blockedDays: [Int] = [],
        timeBlocks: [TimeSlot] = [],
        sessionMinutes: Int? = nil
    ) {
        self.subjects = subjects
        self.weeklyHours = weeklyHours
        self.deadline = deadline
        self.examDates = examDates
        self.intensity = intensity
        self.blockedDays = Self.canonicalBlockedDays(blockedDays)
        self.timeBlocks = Self.canonicalTimeBlocks(timeBlocks)
        // KEPT AS SUPPLIED, NOT CANONICALISED (corrected 2 Dec 2026).
        //
        // The first version threw an unacceptable length away here and stored `nil`, which made
        // "the student asked for 7 minutes" indistinguishable from "this plan predates G04" — the
        // student's own input deleted, and the intensity applied as though they had never chosen.
        // The value is now preserved verbatim and `sessionDurationChoice` names what it is; the
        // planner reads `effectiveSessionMinutes`, so nothing that used to schedule differently now
        // does. See `SessionDurationChoice` for why the invalid case is named rather than resolved.
        self.sessionMinutes = sessionMinutes
    }

    /// Sorted, unique and inside 1...7 — a `Set` would work for membership but its iteration
    /// order is not guaranteed, and an unordered field would make two equal plans encode
    /// differently. Canonicalising in ONE place (both inits) keeps every path honest.
    private static func canonicalBlockedDays(_ days: [Int]) -> [Int] {
        Array(Set(days.filter { (1...7).contains($0) })).sorted()
    }

    /// The grid's canonical form — the same contract as `canonicalBlockedDays` above, so the
    /// wizard's taps, a test's expectation and the stored JSON always agree. Invalid values are
    /// DROPPED rather than stored: a weekday outside 1...7, a start outside the 06:00–24:00
    /// window, or a start that is not on a slot boundary can never reach the scheduler as a
    /// slot the grid does not actually offer. Duplicates collapse (the grid is a set of cells),
    /// and the sort — weekday first, then minute — is total and stable.
    private static func canonicalTimeBlocks(_ blocks: [TimeSlot]) -> [TimeSlot] {
        Array(Set(blocks.filter { block in
            (1...7).contains(block.weekday)
                && block.startMinute >= WeeklyAvailabilityGrid.dayStartMinute
                && block.startMinute + WeeklyAvailabilityGrid.slotMinutes
                    <= WeeklyAvailabilityGrid.dayEndMinute
                && (block.startMinute - WeeklyAvailabilityGrid.dayStartMinute)
                    % WeeklyAvailabilityGrid.slotMinutes == 0
        })).sorted {
            $0.weekday != $1.weekday ? $0.weekday < $1.weekday : $0.startMinute < $1.startMinute
        }
    }

    /// Decoded by hand, for one reason: a plan that is already on disk must still load.
    ///
    /// Swift's synthesised decoder treats a non-optional `Array` as a REQUIRED key. Every
    /// `study-plans.json` written before this feature has no `examDates` key, so a synthesised
    /// `init(from:)` would throw `keyNotFound`, `FileStudyPlanStore.load()` would translate that
    /// into `StudyPlanError.storageFailed`, and the student would lose the plan they already had
    /// in order to gain a field they never asked for. `decodeIfPresent ?? []` makes a missing key
    /// mean "none entered", which is exactly what every pre-existing plan means.
    ///
    /// `encode(to:)` stays synthesised from `CodingKeys`, so the key is always written from now on.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.subjects = try container.decode([String].self, forKey: .subjects)
        self.weeklyHours = try container.decode(Int.self, forKey: .weeklyHours)
        self.deadline = try container.decodeIfPresent(Date.self, forKey: .deadline)
        self.examDates = try container.decodeIfPresent([CourseExam].self, forKey: .examDates) ?? []
        self.intensity = try container.decode(StudyIntensity.self, forKey: .intensity)
        self.blockedDays = Self.canonicalBlockedDays(
            try container.decodeIfPresent([Int].self, forKey: .blockedDays) ?? []
        )
        self.timeBlocks = Self.canonicalTimeBlocks(
            try container.decodeIfPresent([TimeSlot].self, forKey: .timeBlocks) ?? []
        )
        // Absent ⇒ `nil` ⇒ `.intensity`, which is exactly what a pre-G04 plan means. An explicit but
        // unacceptable value is PRESERVED so `sessionDurationChoice` can report it, rather than being
        // silently replaced by the intensity (corrected 2 Dec 2026).
        self.sessionMinutes = try container.decodeIfPresent(Int.self, forKey: .sessionMinutes)
    }

    /// What the stored length means, in three cases rather than one optional.
    ///
    /// The ONE place the three-way question is answered, so a consumer cannot collapse the cases by
    /// reading `sessionMinutes` directly and treating `nil` as "nothing was chosen" — which is true for
    /// a legacy plan and false for a refused one.
    var sessionDurationChoice: SessionDurationChoice {
        guard let sessionMinutes else { return .intensity }
        return SessionDurationRule.isAllowed(sessionMinutes)
            ? .explicit(sessionMinutes)
            : .refused(sessionMinutes)
    }

    /// The length the planner should actually use.
    ///
    /// `.explicit` wins; `.intensity` and `.refused` both fall back to the intensity, which is what
    /// every pre-G04 plan and every invalid value already did — this is the SAME scheduling behaviour,
    /// reached through a named decision instead of an erased `nil`. A caller that wants to treat
    /// `.refused` as an error asks `sessionDurationChoice` and refuses the plan itself.
    var effectiveSessionMinutes: Int {
        sessionDurationChoice.minutes ?? intensity.sessionMinutes
    }

    /// Declared rather than left to the compiler so the wire format is readable in one place
    /// here; a missing property would fail the build rather than fail silently at runtime.
    private enum CodingKeys: String, CodingKey {
        case subjects, weeklyHours, deadline, examDates, intensity, blockedDays, timeBlocks, sessionMinutes
    }
}

/// The lifecycle of one session.
enum StudySessionStatus: String, Sendable, Codable {
    case pending
    case completed
    case skipped
}

/// A session's display status at a supplied instant.
enum DerivedStudySessionStatus: Equatable, Sendable {
    case completed
    case skipped
    case missed
    case upcoming
}

/// One scheduled study block.
struct StudySession: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var subject: String
    var estimatedMinutes: Int
    var scheduledAt: Date
    var status: StudySessionStatus

    /// When the student began the session, or `nil` while it has not been started.
    ///
    /// Separate from `status` on purpose: "started" and "finished" are different facts, and a
    /// session the student began but has not yet marked done is exactly what G08's "Start now"
    /// creates. A reschedule clears it, because a session moved to another day has not been started
    /// on the new one.
    var startedAt: Date?

    init(
        id: String = UUID().uuidString,
        subject: String,
        estimatedMinutes: Int,
        scheduledAt: Date,
        status: StudySessionStatus = .pending,
        startedAt: Date? = nil
    ) {
        self.id = id
        self.subject = subject
        self.estimatedMinutes = estimatedMinutes
        self.scheduledAt = scheduledAt
        self.status = status
        self.startedAt = startedAt
    }

    /// Started but not yet finished — what the week view marks and the detail sheet headlines.
    var isInProgress: Bool { status == .pending && startedAt != nil }

    func derivedStatus(at now: Date) -> DerivedStudySessionStatus {
        switch status {
        case .completed: return .completed
        case .skipped: return .skipped
        case .pending:
            let end = scheduledAt.addingTimeInterval(TimeInterval(estimatedMinutes) * 60)
            return startedAt == nil && end < now ? .missed : .upcoming
        }
    }
}

/// A generated plan.
///
/// F06's per-course exam dates travel on `input.examDates` — see `CourseExam` above for why
/// they live here rather than on the profile (docs/09 Q11).
///
/// WHY THERE IS NO `partial` FLAG ON THIS TYPE (decided 2 Dec 2026)
/// ---------------------------------------------------------------
/// An earlier revision of the F06-C work added `var partial: Bool` here, written by
/// `acceptPartialPlan()` and stamped `true` when the student accepted a short plan. It has been
/// **removed deliberately**, and the reasoning is worth keeping because "we decided not to" is
/// evidence too:
///
///   · **The decision it would record is not made.** J-4 (may a partial plan be persisted at all?)
///     is unapproved, so the field could only ever be `false` in production. A persisted property
///     that cannot legally be written is schema weight, not a feature.
///   · **It is a permanent wire-format change made before the decision it encodes.** Once written
///     to `study-plans.json`, the key is part of every stored plan and of anything that later reads
///     them. Adding it at the same time as J-4 is answered costs nothing; removing it later costs a
///     migration.
///   · **It is not needed to keep the promises.** "Never silently save a partial plan" is enforced
///     by the FLOW — a generation that comes up short is never written, and `acceptPartialPlan()` is
///     the only path that may save one — not by a flag. "A failed generation preserves the previous
///     plan" is enforced by never touching the store on that path.
///   · **The fact is recoverable anyway.** A saved plan whose session minutes are below
///     `input.weeklyHours * 60` *is* partial; `sessions` and `input` are already persisted, so no
///     information is lost by not storing a boolean that says so.
///
/// When J-4 is approved, the field is added together with the semantics that give it meaning, and
/// its absence is handled by `decodeIfPresent ?? false` exactly as `blockedDays` and `timeBlocks`
/// already are.
struct StudyPlan: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var input: StudyPlanInput
    var sessions: [StudySession]
    let createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        input: StudyPlanInput,
        sessions: [StudySession],
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.input = input
        self.sessions = sessions
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Sessions still awaiting attention.
    var pendingSessions: [StudySession] { sessions.filter { $0.status == .pending } }
}
