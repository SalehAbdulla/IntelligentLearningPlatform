//
//  ReplanRequest.swift
//  StudyForge
//
//  F06 G09 / F07 → F06 — WHICH sessions a re-plan is being asked about.
//
//  WHY A REQUEST TYPE AT ALL
//  -------------------------
//  Re-planning used to have exactly one meaning: "rebuild the whole week". That is right for the
//  toolbar button and wrong for everything F07 wants to ask. A student whose weakness radar shows
//  two subjects does not want the whole week to move — they want those two subjects re-placed and
//  every other session left exactly where it is. Without a request type the only way to express
//  that was to call the whole-plan re-plan and hope.
//
//  This type names the TARGET of a re-plan. It holds no policy, schedules nothing and writes
//  nothing; `ReplanProposer` reads it, and the existing propose → preview → confirm → revalidate
//  → write-once path does all the work.
//
//  WHAT IS DELIBERATELY ABSENT
//  ---------------------------
//  · **No topic field, and no topic schema change.** F07's weak topics are a READ of quiz mastery;
//    expressing "plan more of this" as a SUBJECT keeps the stored plan's schema untouched, so no
//    migration and no new wire key. A topic-level request would need a persisted topic→subject
//    mapping that does not exist and has not been approved.
//  · **No time window.** "Between 18:00 and 21:00" is a new product rule (it would need a rule for
//    what happens to sessions already inside the window). The availability grid already owns the
//    hours a session may occupy, and this type does not second-guess it.
//  · **No priority, ordering or weighting.** A targeted re-plan re-places the named sessions in the
//    planner's own order. Choosing which subject "deserves" a scarce slot first is a product
//    decision nobody has made.
//

import Foundation

/// Which sessions a re-plan is being asked about.
struct ReplanRequest: Equatable, Sendable {

    /// The set of sessions the request names.
    ///
    /// Four cases rather than a predicate closure, because a request arrives from a screen and has to
    /// be comparable, storable in a preview phase and assertable in a test. A closure would be none
    /// of those.
    enum Scope: Equatable, Sendable {

        /// Every session on the plan — the toolbar's own re-plan, unchanged.
        case wholePlan

        /// The sessions that fall on these days (compared at day granularity).
        case days(Set<Date>)

        /// The sessions of these subjects, matched case- and whitespace-insensitively.
        case subjects(Set<String>)

        /// These session ids. Unknown ids contribute nothing rather than failing: the plan may have
        /// changed since the screen that built the request, and a stale id is not an error.
        case sessions(Set<String>)
    }

    var scope: Scope

    init(scope: Scope = .wholePlan) {
        self.scope = scope
    }

    /// The toolbar's re-plan: the whole week.
    static let wholePlan = ReplanRequest()

    /// A re-plan of the sessions that fall on `days`.
    ///
    /// Days are canonicalised to their start so a request built from a projected week (which carries
    /// start-of-day values) and one built from a sheet's `Date` compare equal.
    static func days(_ days: [Date], calendar: Calendar = .current) -> ReplanRequest {
        ReplanRequest(scope: .days(Set(days.map { calendar.startOfDay(for: $0) })))
    }

    /// A re-plan of every session belonging to `subjects`.
    ///
    /// Names are trimmed and compared case-insensitively, because the same course is typed by a
    /// student on one screen and produced by a catalogue on another; a case difference must not
    /// silently target nothing.
    static func subjects(_ subjects: [String]) -> ReplanRequest {
        ReplanRequest(scope: .subjects(Set(subjects.map(Self.canonicalSubject))))
    }

    /// A re-plan of exactly `ids`.
    static func sessions(_ ids: [String]) -> ReplanRequest {
        ReplanRequest(scope: .sessions(Set(ids)))
    }

    /// Whether this request names the whole plan.
    var isWholePlan: Bool {
        if case .wholePlan = scope { return true }
        return false
    }

    /// Whether this request names nothing at all.
    ///
    /// A targeted request built from an empty selection is NOT promoted to a whole-plan re-plan.
    /// Promoting it would rewrite a week the student never asked about, so the honest outcome is
    /// "nothing to change" — which `ReplanProposer.assess` already reports as `.unchanged`.
    var namesNothing: Bool {
        switch scope {
        case .wholePlan: false
        case .days(let days): days.isEmpty
        case .subjects(let subjects): subjects.isEmpty
        case .sessions(let ids): ids.isEmpty
        }
    }

    /// Whether `session` is inside the request's scope.
    func targets(_ session: StudySession, calendar: Calendar) -> Bool {
        switch scope {
        case .wholePlan:
            return true
        case .days(let days):
            return days.contains(calendar.startOfDay(for: session.scheduledAt))
        case .subjects(let subjects):
            return subjects.contains(Self.canonicalSubject(session.subject))
        case .sessions(let ids):
            return ids.contains(session.id)
        }
    }

    /// One spelling for a subject, so a comparison between two screens cannot fail on case.
    static func canonicalSubject(_ subject: String) -> String {
        subject.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}


extension StudySession {
    func isMissedForReplanning(at instant: Date) -> Bool {
        status == .pending && startedAt == nil
            && scheduledAt.addingTimeInterval(TimeInterval(estimatedMinutes * 60)) < instant
    }
}

// MARK: - What the scope names, split by what may move

extension ReplanRequest {

    /// Every session on `plan` this request names, in the plan's own order.
    func targetedSessions(in plan: StudyPlan, calendar: Calendar = .current) -> [StudySession] {
        plan.sessions.filter { targets($0, calendar: calendar) }
    }

    /// The targeted sessions that may actually be re-placed: pending and never started.
    ///
    /// History inside the scope is still TARGETED — the preview reports it — but it is never moved.
    /// This is the same three-group rule the whole-plan re-plan keeps.
    func movableSessions(in plan: StudyPlan, calendar: Calendar = .current, now: Date? = nil) -> [StudySession] {
        targetedSessions(in: plan, calendar: calendar)
            .filter { session in
                session.status == .pending && session.startedAt == nil
                    && (now.map { !session.isMissedForReplanning(at: $0) } ?? true)
            }
    }

    /// The sessions that must survive untouched: everything outside the scope, plus history inside it.
    ///
    /// RETURNED IN THE PLAN'S OWN ORDER, and it is the list the placement loop validates against, so a
    /// fresh placement can never land on a session the request did not name. That is the collision
    /// rule stated once, at the only place that can enforce it.
    func keptSessions(in plan: StudyPlan, calendar: Calendar = .current, now: Date? = nil) -> [StudySession] {
        let movable = Set(movableSessions(in: plan, calendar: calendar, now: now).map(\.id))
        return plan.sessions.filter { !movable.contains($0.id) }
    }

    /// Whether a FRESH placement belongs inside this request.
    ///
    /// IDENTITY IS NOT AVAILABLE HERE. `StudyPlanner.schedule` mints its own session ids, so a
    /// session-scoped request cannot be matched by id against a fresh candidate. It is therefore
    /// expressed as "the subjects of the sessions it names" — the narrowest reading that can still
    /// place anything. Without this, a request naming three sessions would authorise no candidates at
    /// all and report a false capacity failure.
    func admitsFresh(
        _ candidate: StudySession,
        in plan: StudyPlan,
        calendar: Calendar = .current
    ) -> Bool {
        switch scope {
        case .wholePlan:
            return true
        case .days(let days):
            return days.contains(calendar.startOfDay(for: candidate.scheduledAt))
        case .subjects(let subjects):
            return subjects.contains(Self.canonicalSubject(candidate.subject))
        case .sessions(let ids):
            let subjects = Set(
                plan.sessions.filter { ids.contains($0.id) }
                    .map { Self.canonicalSubject($0.subject) }
            )
            return subjects.contains(Self.canonicalSubject(candidate.subject))
        }
    }

    /// The scope's arithmetic, with no policy in it — what the preview shows before anything moves.
    func capacity(in plan: StudyPlan, calendar: Calendar = .current) -> ReplanScopeCapacity {
        let targeted = targetedSessions(in: plan, calendar: calendar)
        let movable = movableSessions(in: plan, calendar: calendar)
        return ReplanScopeCapacity(
            targetedCount: targeted.count,
            movableCount: movable.count,
            protectedCount: targeted.count - movable.count
        )
    }
}

/// What a request names, split by what may move.
///
/// THREE NUMBERS, NOT ONE, because they answer three different questions a preview has to answer
/// separately: how many sessions the student is asking about, how many can actually move, and how
/// many are already history and will be preserved inside the very scope they selected. A preview that
/// showed only the first would promise a change to sessions the re-plan is forbidden to touch.
struct ReplanScopeCapacity: Equatable, Sendable {

    /// Sessions the request targets.
    let targetedCount: Int

    /// Of those, pending and never started — the ones a re-plan may re-place.
    let movableCount: Int

    /// Of those, completed / skipped / in progress — shown, never moved.
    let protectedCount: Int

    /// Whether the request named nothing.
    var isEmpty: Bool { targetedCount == 0 }

    /// Whether the scope holds work a re-plan can act on.
    var hasMovableWork: Bool { movableCount > 0 }
}
