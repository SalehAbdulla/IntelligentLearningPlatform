//
//  StudyPlanLoadNotice.swift
//  StudyForge
//
//  F06 — what the UI is told when part of a plan load could not be read.
//
//  WHY THIS IS A VALUE, NOT A STRING IN THE VIEW MODEL
//  ---------------------------------------------------
//  The decision that matters is not "what shall we say" but "may we show a number at all": an
//  unreadable PLAN means the week is incomplete, and an incomplete week must not be presented as if
//  it were the student's whole schedule — least of all to F07, which turns sessions into study
//  minutes. Keeping the classification in a small value type makes that rule testable without a
//  screen, which is the same reason the mapper and the scheduler are pure.
//
import Foundation

/// A summary of the records a load could not read, in the form the UI needs.
struct StudyPlanLoadNotice: Equatable, Sendable {

    /// Plans that exist but could not be read. A non-empty list means the week view is INCOMPLETE.
    let unreadablePlanIDs: [String]

    /// Sessions that exist but could not be read. Their plan is usable; part of one week is not.
    let unreadableSessionIDs: [String]

    init(unreadablePlanIDs: [String] = [], unreadableSessionIDs: [String] = []) {
        self.unreadablePlanIDs = unreadablePlanIDs
        self.unreadableSessionIDs = unreadableSessionIDs
    }

    /// Sorts the raw store diagnostics into the two groups the UI treats differently.
    init(issues: [StudyPlanLoadIssue]) {
        var plans: [String] = []
        var sessions: [String] = []
        for issue in issues {
            switch issue.kind {
            case .plan: plans.append(issue.id)
            case .session: sessions.append(issue.id)
            }
        }
        self.init(unreadablePlanIDs: plans, unreadableSessionIDs: sessions)
    }

    var isEmpty: Bool { unreadablePlanIDs.isEmpty && unreadableSessionIDs.isEmpty }

    /// Whether the screen must NOT present its figures as complete.
    ///
    /// True when a plan is unreadable: the sessions it holds are unknown, so a "minutes studied" or
    /// "3 of 4 sessions done" figure would be a statement about a plan the app could not see. An
    /// unreadable session is narrower — the week is known apart from that block — so it is shown
    /// with a warning rather than suppressing the whole screen.
    var isBlocking: Bool { !unreadablePlanIDs.isEmpty }

    /// One line for a log or a diagnostics screen. The user-facing copy comes from `L10n`; this is
    /// the honest, translatable-neutral description of what is wrong.
    var diagnosticSummary: String {
        guard !isEmpty else { return "plan load complete" }
        var parts: [String] = []
        if !unreadablePlanIDs.isEmpty {
            parts.append("\(unreadablePlanIDs.count) plan(s) unreadable: \(unreadablePlanIDs.joined(separator: ", "))")
        }
        if !unreadableSessionIDs.isEmpty {
            parts.append("\(unreadableSessionIDs.count) session(s) unreadable: \(unreadableSessionIDs.joined(separator: ", "))")
        }
        return parts.joined(separator: "; ")
    }

    /// What the student is told on the week screen.
    ///
    /// AUTHORED HERE, NOT IN `L10n`, and the reason is a lane rule rather than convenience:
    /// `Core/Localisation/` and `Resources/` belong to M1, and F06 ships against the EXISTING
    /// catalogues only (see `research/testing/F06-tasbeeh.md` §32.11, which lists the keys it wants
    /// and does not add them). This is the same construction `StudySession.TransitionError` uses for
    /// its refusal copy: provisional wording lives beside the value it describes, so the sentence a
    /// student sees is written deliberately in one place instead of being improvised at a call site.
    /// The intended keys are `plan.loadIncomplete` (title) and `plan.loadIncomplete.body`, listed for
    /// M1 in the report that accompanies this change.
    ///
    /// The wording states the DEFECT, never a reassurance: an unreadable plan means the week on
    /// screen is not the student's whole schedule, and F07 derives studied minutes from these
    /// sessions, so a silent gap becomes a wrong number rather than a missing one.
    var studentMessage: String {
        guard !isEmpty else { return "" }
        var parts: [String] = []
        if !unreadablePlanIDs.isEmpty {
            parts.append(
                unreadablePlanIDs.count == 1
                    ? "One study plan could not be read, so this week is incomplete."
                    : "\(unreadablePlanIDs.count) study plans could not be read, so this week is incomplete."
            )
        }
        if !unreadableSessionIDs.isEmpty {
            parts.append(
                unreadableSessionIDs.count == 1
                    ? "One session could not be read and is missing from this week."
                    : "\(unreadableSessionIDs.count) sessions could not be read and are missing from this week."
            )
        }
        return parts.joined(separator: " ")
    }
}

