//
//  SessionCollisions.swift
//  StudyForge
//
//  F06 Task 03 part two (F06-E) — detect two sessions occupying the same time.
//
//  CORRECTED 2 Dec 2026 — TWO DEFECTS FOUND IN REVIEW OF THIS FILE
//  --------------------------------------------------------------
//  1. **A week was ignored.** The first version compared `(weekday, startMinute)` only, so Monday 5
//     October 18:00 and Monday 12 October 18:00 were reported as a collision. A collision is a fact
//     about two CALENDAR DAYS, never about two recurring weekdays. Every comparison now requires the
//     same `day`.
//  2. **An overnight span made the answer silently wrong.** The first version omitted spans it could
//     not express, so a plan whose only overlap involved an overnight session reported "no collision"
//     — a false negative dressed as a clean result. The answer is now a `CollisionReport` carrying the
//     unexpressible session ids and an `isComplete` flag; `isCollisionFree` is true only when every
//     span could be expressed.
//
//  WHAT IS ESTABLISHED, AND WHAT IS NOT
//  -----------------------------------
//  Overlap is half-open (a session ending at 19:00 does not collide with one starting at 19:00) — the
//  rule `StudyPlanViewModel.collides` already uses. Whether a session may run past midnight is **J-13**,
//  unconfirmed, so an overnight span is detected and reported, never judged.
//
//  Detection only. Nothing here changes how the planner places sessions.
//

import Foundation

/// One session expressed on the weekly grid **and on its own calendar day**.
struct SessionSpan: Equatable, Sendable {

    let sessionID: String

    /// Start of the session's own calendar day. THIS is what makes a collision a collision: two
    /// sessions a week apart share a weekday and a time, and share nothing else.
    let day: Date

    /// `Calendar` weekday of `day`, 1 = Sunday … 7 = Saturday — used by the interval arithmetic.
    let weekday: Int

    /// Minutes from midnight when it starts.
    let startMinute: Int

    /// Minutes from midnight when it ends. May exceed 1440 — see `isOvernight`.
    let endMinute: Int
    let subject: String

    /// True when the session runs past the end of its own day. A fact, not a verdict (J-13).
    var isOvernight: Bool { endMinute > StudyInterval.minutesPerDay }

    /// The interval form, or `nil` when the session does not fit inside a single day.
    var interval: StudyInterval? {
        guard !isOvernight else { return nil }
        return StudyInterval(weekday: weekday, startMinute: startMinute, endMinute: endMinute)
    }
}

/// A pair of sessions, named in the order they were supplied.
struct CollisionPair: Equatable, Sendable {
    let first: String
    let second: String
}

/// What a collision analysis could and could not establish.
///
/// THE POINT OF THIS TYPE. A bare empty list from an overlap search reads as "no collisions"; it can
/// also mean "some sessions were inexpressible and were not examined". Those are different answers, and
/// conflating them is how a false negative survives review. `isComplete` separates them.
struct CollisionReport: Equatable, Sendable {

    /// Pairs that overlap in time on the same calendar day.
    let overlappingPairs: [CollisionPair]

    /// Sessions that run past midnight, in input order. Non-empty ⇒ the analysis is PARTIAL.
    let overnightSessionIDs: [String]

    /// True when every session could be expressed as a single-day interval.
    var isComplete: Bool { overnightSessionIDs.isEmpty }

    /// Safe to claim only when the analysis covered everything — never from the absence of pairs alone.
    var isCollisionFree: Bool { isComplete && overlappingPairs.isEmpty }

    /// How much the analysis could not settle: overlapping pairs it found, plus spans it could not read.
    var unresolvedCount: Int { overlappingPairs.count + overnightSessionIDs.count }
}

/// Finds sessions that share time. Pure; no ordering assumptions beyond the caller's array.
enum SessionCollisions {

    /// Projects sessions onto their calendar days, preserving the caller's order.
    ///
    /// Minutes are derived from the calendar the caller supplies, so a test pins a zone and a plan
    /// generated elsewhere is checked in the same one.
    static func spans(_ sessions: [StudySession], calendar: Calendar = .current) -> [SessionSpan] {
        sessions.compactMap { session in
            let day = calendar.startOfDay(for: session.scheduledAt)
            let weekday = calendar.component(.weekday, from: day)
            // WALL-CLOCK MINUTES, NOT ELAPSED ONES (corrected 2 Dec 2026).
            //
            // The first version used `dateComponents([.minute], from: day, to: instant)`, which is an
            // ELAPSED interval: on a spring-forward day the hour from 01:00 to 02:00 does not exist, so a
            // session at 10:00 local measured 540 minutes from midnight and was filed as 09:00. Every
            // collision on that day was then wrong, and a plan that looked free was not.
            //
            // Reading `.hour` and `.minute` from the session's own components gives the time the STUDENT
            // sees, which is what a weekly grid is about. Seconds are dropped deliberately: the grid is
            // hourly, and two sessions in the same wall-clock minute do collide.
            guard (1...7).contains(weekday) else { return nil }
            let startMinute = calendar.component(.hour, from: session.scheduledAt) * 60
                + calendar.component(.minute, from: session.scheduledAt)
            return SessionSpan(
                sessionID: session.id,
                day: day,
                weekday: weekday,
                startMinute: startMinute,
                endMinute: startMinute + session.estimatedMinutes,
                subject: session.subject
            )
        }
    }

    /// The sessions that run past midnight, in the caller's order.
    static func overnight(_ sessions: [StudySession], calendar: Calendar = .current) -> [String] {
        spans(sessions, calendar: calendar).filter(\.isOvernight).map(\.sessionID)
    }

    /// The full answer: what overlaps, and what could not be examined.
    ///
    /// This is the API a caller should use. `overlappingPairs` and `hasOverlap` remain for the narrow
    /// question "do two expressible sessions overlap?" and are documented as partial on their own.
    static func report(_ sessions: [StudySession], calendar: Calendar = .current) -> CollisionReport {
        let all = spans(sessions, calendar: calendar)
        let expressible = all.compactMap { span in span.interval.map { (span, $0) } }

        var pairs: [CollisionPair] = []
        for first in expressible.indices {
            for second in expressible.indices where second > first {
                // SAME DAY FIRST. `StudyInterval.overlaps` compares weekday only, so without this test
                // two Mondays a week apart would collide — the defect this correction removes.
                guard expressible[first].0.day == expressible[second].0.day else { continue }
                if expressible[first].1.overlaps(expressible[second].1) {
                    pairs.append(CollisionPair(
                        first: expressible[first].0.sessionID,
                        second: expressible[second].0.sessionID
                    ))
                }
            }
        }

        return CollisionReport(
            overlappingPairs: pairs,
            overnightSessionIDs: all.filter(\.isOvernight).map(\.sessionID)
        )
    }

    /// Pairs that overlap on the same calendar day.
    ///
    /// PARTIAL ON ITS OWN: overnight sessions are not represented here.
    static func overlappingPairs(
        _ sessions: [StudySession],
        calendar: Calendar = .current
    ) -> [CollisionPair] {
        report(sessions, calendar: calendar).overlappingPairs
    }

    /// True when two EXPRESSIBLE sessions overlap — never proof that the plan is collision-free.
    ///
    /// THE NAME IS THE WARNING (corrected 2 Dec 2026). It used to be `hasOverlap`, whose `false` reads
    /// as "no collisions" to any future consumer. `false` here means only "no overlap among the sessions
    /// this analysis could express"; an overnight session is not among them. Use
    /// `report(_:calendar:)` and `CollisionReport.isCollisionFree` when the claim must be complete.
    static func hasExpressibleOverlap(
        _ sessions: [StudySession],
        calendar: Calendar = .current
    ) -> Bool {
        !report(sessions, calendar: calendar).overlappingPairs.isEmpty
    }

    /// Every pair that starts at the same minute on the SAME DAY — the defect PR #152 recorded.
    static func sharedStartPairs(
        _ sessions: [StudySession],
        calendar: Calendar = .current
    ) -> [CollisionPair] {
        let all = spans(sessions, calendar: calendar)
        var pairs: [CollisionPair] = []
        for first in all.indices {
            for second in all.indices where second > first {
                guard all[first].day == all[second].day,
                      all[first].startMinute == all[second].startMinute
                else { continue }
                pairs.append(CollisionPair(first: all[first].sessionID, second: all[second].sessionID))
            }
        }
        return pairs
    }
}
