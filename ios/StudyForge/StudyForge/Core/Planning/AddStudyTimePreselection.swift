//
//  AddStudyTimePreselection.swift
//  StudyForge
//
//  F06 G11 seam — which subject the Add Study Time sheet opens with.
//
//  WHY THIS IS IN `Core/Planning` AND NOT IN THE VIEW
//  --------------------------------------------------
//  `StudyPlanAddTimeView` is SwiftUI, so anything written inside it can only be checked by parsing it. This
//  decision is arithmetic on strings and it has a failure mode worth asserting: the weakness radar hands F07
//  the label it displayed ("maths"), the plan spells it its own way ("Maths"), and the sheet must show the
//  PLAN's spelling. Folding case and whitespace is the whole job, and a test that cannot run is not evidence.
//  Put here, `tools/tests/f06/run.sh` executes it.
//
//  WHAT IT DELIBERATELY DOES NOT DO
//  --------------------------------
//  It does not validate. A subject the plan does not have is NOT an error here: it falls back to the plan's
//  first subject, because the sheet is still a usable form and `AddStudyTimeValidator` owns the refusal with
//  its own `unknownSubject` case. Two places deciding what is valid is how the two disagree.
//

import Foundation

enum AddStudyTimePreselection {

    /// The plan's own spelling of `requested`, or the first subject when it names none of them.
    ///
    /// - Parameters:
    ///   - requested: the subject another feature asked for, or `nil` for "no preference".
    ///   - subjects: `plan.input.subjects`, in the plan's order.
    static func subject(from requested: String?, in subjects: [String]) -> String {
        let fallback = subjects.first ?? ""
        guard let requested else { return fallback }
        let key = canonical(requested)
        guard !key.isEmpty else { return fallback }
        return subjects.first { canonical($0) == key } ?? fallback
    }

    /// Trim, lower-case, collapse inner whitespace — the comparison every subject match in this codebase
    /// uses. Duplicated from F07's `AddToPlanPlanner.canonical` on purpose: one feature's Core must not
    /// depend on another's to compile, and the rule is three lines rather than a shared engine.
    static func canonical(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}
