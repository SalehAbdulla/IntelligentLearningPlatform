//
//  ProgressWeakSpotActions.swift
//  StudyForge
//
//  F07 G11 — the two actions on the weakness radar / subject detail, and where each one is forwarded.
//
//  WHY THIS EXISTS AS A FUNCTION RATHER THAN THREE LINES IN THE VIEW
//  ----------------------------------------------------------------
//  The dashboard decides "which subject, which topic, which mastery" and then hands the result to a
//  feature that owns the screen. That hand-over is the one part of the wiring worth asserting: a button
//  that resolves correctly and never calls its receiver looks identical to a working one until someone taps
//  it. Extracting the hand-over makes it executable in a test with no SwiftUI, which is the only way it can
//  be proven on this machine.
//
//  WHY A CLOSURE AND NOT A PROTOCOL
//  -------------------------------
//  `MakeQuiz` needs a protocol because the presenter HOLDS state (the route a sheet follows). "Add to plan"
//  holds none: F06's Add Study Time screen owns the form, the minutes, the preview and the write, so F07's
//  entire contribution is one call. A closure states that, and keeps F07 from acquiring an object it would
//  then be tempted to grow.
//
//  NO F06 TYPE APPEARS BELOW, DELIBERATELY
//  ---------------------------------------
//  This file compiles on the F07 branch, where `AddStudyTimeRequest` does not exist, and it compiles in the
//  integrated tree, where it does. The boundary is `AddToPlanIntent` — a plain value with the same fields —
//  and the composition maps one to the other. That is what stops F06 and F07 depending on each other.
//

import Foundation

/// The wiring behind a tapped weak subject's "Add to plan" control.
enum ProgressWeakSpotActions {

    /// Resolves the tapped subject against the plan's subjects and forwards the intent when it is real.
    ///
    /// Returns the resolution so the caller can show the refusal it produced (`.emptySubject`,
    /// `.unknownSubject`) instead of a silent no-op. The closure runs ONLY for `.ready`: a refused tap must
    /// not reach F06, or the student would be sent to a form F06 would then reject.
    ///
    /// - Parameters:
    ///   - subject: the label as the row displayed it.
    ///   - topic: the weak topic that prompted the tap, if the row was a topic.
    ///   - mastery: the measured mastery, 0…1, if known.
    ///   - knownSubjects: `ProgressSnapshot.subjects.map(\.subject)` — the plan's own spelling wins.
    ///   - forward: F06's entry point, supplied by the composition.
    @discardableResult
    static func addToPlan(
        subject: String,
        topic: String? = nil,
        mastery: Double? = nil,
        knownSubjects: [String],
        origin: AddToPlanOrigin = .weaknessRadar,
        forward: (AddToPlanIntent) -> Void
    ) -> AddToPlanResolution {
        let resolution = AddToPlanPlanner.resolve(
            subject: subject,
            topic: topic,
            mastery: mastery,
            origin: origin,
            knownSubjects: knownSubjects
        )
        if case let .ready(intent) = resolution {
            forward(intent)
        }
        return resolution
    }
}
