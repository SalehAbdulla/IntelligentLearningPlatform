//
//  AddToPlanIntent.swift
//  StudyForge
//
//  F07 G11 — "Add to plan" for a weak subject (`70_Progress_WeaknessRadar_{M3}`, node `85:2291`).
//
//  WHY THIS IS A NAVIGATION INTENT AND NOT A PLANNER
//  ------------------------------------------------
//  F06 owns adding time end to end: `AddStudyTimeRequest` → `AddStudyTimeValidator` /
//  `AddStudyTimePlanner` → `AddStudyTimeProposal` → `StudyPlanAddTimeView` → one write through the
//  single `StudyPlanStore`. F07 must not become a second planning engine, so "Add to plan" does exactly
//  one thing: confirm the subject the student tapped is a subject the plan actually has, and hand F06
//  the subject and the reason. F06 keeps the capacity maths, the collision rule, the preview, the
//  revalidation and the only writer.
//
//  WHY NOT `ReplanProposal`
//  -----------------------
//  A scoped re-plan REDISTRIBUTES the minutes a plan already has; the week total does not move. The
//  student tapping "Add to plan" is asking for MORE time, so the only correct receiver is the additive
//  `AddStudyTimeRequest` path. The F06 harness keeps the two distinguishable with a case whose whole
//  purpose is to prove a scoped re-plan adds nothing.
//
//  WHAT THIS FILE CAN AND CANNOT DO — STATED RATHER THAN IMPLIED
//  -----------------------------------------------------------
//  This file decides what F07 forwards. It performs no write, holds no store, and cannot know whether
//  the week has room for the requested minutes — that answer belongs to F06's capacity maths, which is
//  the authority because it is the only code that knows the availability grid, the blocked days, the
//  exam horizon and the deadline. Returning `.ready` means "this request is well-formed and refers to a
//  real subject", never "this will fit".
//

import Foundation

/// Why F07 is asking F06 to add time.
///
/// One case today. The type exists so the reason travels WITH the request instead of being
/// reconstructed from whatever screen happened to be open, and so a second entry point cannot silently
/// reuse the first one's semantics.
enum AddToPlanOrigin: String, Equatable, Sendable {

    /// The weakness radar / subject-detail screen: the student tapped "Add to plan" on a subject whose
    /// mastery is low.
    case weaknessRadar
}

/// What F07 hands to F06's additive flow.
///
/// Mirrors the fields `AddStudyTimeRequest` accepts, so the adapter at the integration seam is a
/// straight copy rather than a translation that can drift: `subject`, `extraMinutes` (chosen on F06's
/// screen, not here) and `topic` (provenance for the preview only, never persisted).
///
/// `Identifiable` so the composition can drive `.sheet(item:)` from it. The identity is the subject plus the
/// topic: the composition opens one sheet per INTENT, and two taps on the same subject with different topics
/// are two different requests rather than a repeat that would be suppressed.
struct AddToPlanIntent: Equatable, Sendable, Identifiable {

    /// The subject **as the plan spells it**, so the preview F06 draws names the student's own subject
    /// rather than however the radar capitalised it.
    let subject: String

    /// The weak topic that prompted the tap, when the snapshot found one. F06 carries it into the
    /// preview and deliberately does not store it: a topic is a quiz-mastery label, not a calendar field.
    let topic: String?

    /// The mastery that made the subject worth adding time to, 0…1. Displayed by the caller; never used
    /// to decide anything here, and never sent to F06, which has no use for it.
    let mastery: Double?

    /// Which entry point produced this intent.
    let origin: AddToPlanOrigin

    var id: String { "\(origin.rawValue)|\(subject)|\(topic ?? "")" }
}

/// What F07 can do with a tapped subject.
enum AddToPlanResolution: Equatable, Sendable {

    /// Forward it: F06's Add Study Time screen opens with this subject preselected.
    case ready(AddToPlanIntent)

    /// The subject was blank once trimmed — there is nothing to preselect, and F06 would reject it with
    /// `AddStudyTimeValidation.emptySubject`. Refused here so the screen never opens on a form the
    /// student cannot submit.
    case emptySubject

    /// The subject is not one of the plan's subjects.
    ///
    /// The plan is the authority: a subject the planner never scheduled has no availability, no horizon
    /// and no sessions to sit beside, so adding time to it could only produce a shortfall screen. F06
    /// refuses this too (`AddStudyTimeValidation.unknownSubject`); refusing earlier shows the reason on
    /// the screen the student tapped, not after a navigation.
    case unknownSubject(String, known: [String])
}

/// Decides what "Add to plan" forwards. Pure; no stores, no writes, no navigation.
enum AddToPlanPlanner {

    /// Resolves a tapped subject against the subjects the snapshot actually knows.
    ///
    /// - Parameters:
    ///   - subject: the label as the radar / subject-detail screen displays it.
    ///   - topic: the weak topic that prompted the tap, if any.
    ///   - mastery: the measured mastery, if any.
    ///   - origin: which screen asked.
    ///   - knownSubjects: `ProgressSnapshot.subjects.map(\.subject)`. An EMPTY list is treated as "the
    ///     snapshot has nothing to check against", not as "every subject is invalid" — a snapshot with
    ///     no subjects yet must not make the button lie about a real subject.
    static func resolve(
        subject: String,
        topic: String? = nil,
        mastery: Double? = nil,
        origin: AddToPlanOrigin = .weaknessRadar,
        knownSubjects: [String]
    ) -> AddToPlanResolution {

        let key = canonical(subject)
        guard !key.isEmpty else { return .emptySubject }

        let matched = knownSubjects.first { canonical($0) == key }
        if !knownSubjects.isEmpty, matched == nil {
            return .unknownSubject(subject, known: knownSubjects)
        }

        return .ready(AddToPlanIntent(
            // The plan's own spelling when it has one; the caller's otherwise.
            subject: matched ?? subject.trimmingCharacters(in: .whitespacesAndNewlines),
            topic: normalisedTopic(topic),
            mastery: normalisedMastery(mastery),
            origin: origin
        ))
    }

    /// Lower-cased, whitespace-collapsed — the same comparison `WeaknessQuizPlanner.canonical` and
    /// F06's subject match use, so "Maths " and "maths" cannot resolve differently in one flow.
    static func canonical(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    /// A blank topic is `nil`, not `""`: F06 shows the topic only when it has one, and an empty string
    /// would render as an empty provenance line in the preview.
    static func normalisedTopic(_ topic: String?) -> String? {
        guard let topic else { return nil }
        let trimmed = topic.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// `Double.nan` and the infinities come out of a division that found no denominator
    /// (`ProgressCalculator` guards this, but an adapter must not forward a value that would print as
    /// "nan%"). Anything outside 0…1 is clamped, because a mastery outside that range is a broken
    /// measurement, not a signal to act on.
    static func normalisedMastery(_ mastery: Double?) -> Double? {
        guard let mastery, mastery.isFinite else { return nil }
        return min(1, max(0, mastery))
    }
}
