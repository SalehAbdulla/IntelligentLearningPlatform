//
//  StudyBlock.swift
//  StudyForge
//
//  F06 — "Your day": the blocks a student puts in their own day (docs/03 §G, Blocks canvas), and
//  the rule that decides when one of them collides with the week's study window.
//
//  WHY THIS IS NOT `TimeSlot`
//  --------------------------
//  `StudyPlanInput.timeBlocks` is the AVAILABILITY grid: an hour-aligned cell, at most an hour
//  long, with no name — "this hour is free". A block is the opposite: a real appointment with a
//  start, an arbitrary length (10:00-10:30 is 30 minutes, not one cell), a subject, a task and a
//  kind. The grid is cancelled by a syllabus change; a class is the thing the student must attend.
//  Overloading the grid would mean inventing a title for a cell and a cell for a half hour.
//
//  WHY CLASS BLOCKS ARE A KIND AND NOT A SECOND LIST
//  -------------------------------------------------
//  A class and a study block are the same geometry with a different consequence: the planner may
//  place study time around either, and may never schedule over a class. One list with a `kind`
//  keeps the day's ordering in one place — the Blocks screen sorts one array, and the conflict
//  rule reads one array — instead of two lists that have to be merged before they can be drawn
//  in order.
//
//  WHY MINUTES AND NOT `Date`
//  --------------------------
//  A block recurs weekly, exactly like `TimeSlot` and the availability window: it is geometry, not
//  an instant. `weekday` uses the same `Calendar` numbering (1 = Sunday … 7 = Saturday) as
//  `blockedDays`, `TimeSlot.weekday` and `AvailabilityWeek.displayOrder`, so no conversion table
//  exists to get wrong. The scheduler turns a block into a date when it lays out a specific week.
//

import Foundation

/// What a block is for. `.study` is placed as itself; `.class` is busy time the planner must never
/// fill.
enum StudyBlockKind: String, Equatable, Hashable, Sendable, Codable, CaseIterable, Identifiable {

    /// Time the student means to study.
    case study

    /// A taught class, lecture or lab. Busy time: never scheduled, always worked around.
    case `class`

    var id: String { rawValue }

    /// True for the kinds that occupy time without being study.
    var isBusyOnly: Bool { self == .class }
}

/// One appointment in the student's week: a study block, or a class.
struct StudyBlock: Identifiable, Equatable, Hashable, Sendable, Codable {

    /// Stable identity, so a row keeps its identity across an edit and a delete is by value.
    let id: String

    /// `Calendar` weekday, 1 = Sunday … 7 = Saturday — the numbering every other F06 type uses.
    var weekday: Int

    /// Minutes from midnight when the block starts.
    var startMinute: Int

    /// Length in minutes. NOT restricted to the availability grid's hour: 10:00-10:30 is legal.
    var durationMinutes: Int

    /// The subject, or the class's name — what the chip and the conflict sentence print.
    var title: String

    /// What to do in it ("Read chapter 3"). Optional, and never printed in a chip.
    var task: String

    var kind: StudyBlockKind

    init(
        id: String = UUID().uuidString,
        weekday: Int,
        startMinute: Int,
        durationMinutes: Int,
        title: String,
        task: String = "",
        kind: StudyBlockKind = .study
    ) {
        self.id = id
        self.weekday = weekday
        self.startMinute = startMinute
        self.durationMinutes = durationMinutes
        self.title = title
        self.task = task
        self.kind = kind
    }

    /// The exclusive end, in minutes from midnight. Never stored, so the two cannot disagree.
    var endMinute: Int { startMinute + durationMinutes }

    /// "10:00" — the 24-hour form the design prints, deliberately not `.shortened` (which renders
    /// "10:00 AM" in English and would contradict the 24-hour window printed on the same screen).
    static func clockText(minute: Int) -> String {
        String(format: "%02d:%02d", minute / 60, minute % 60)
    }

    /// "10:00-10:30" — the block's own range, as the design's card prints it.
    var rangeText: String { "\(Self.clockText(minute: startMinute))-\(Self.clockText(minute: endMinute))" }

    /// "10:00 Algorithms" — what the week screen's chip says.
    var chipText: String { "\(Self.clockText(minute: startMinute)) \(title)" }

    /// True when this block's half-open interval `[start, end)` intersects the one given. A block
    /// that ends exactly where the next begins does NOT overlap it — the adjacency rule
    /// `StudyPlanViewModel` already uses for sessions.
    func overlaps(startMinute otherStart: Int, durationMinutes otherDuration: Int) -> Bool {
        startMinute < otherStart + otherDuration && otherStart < endMinute
    }

    /// Sorted for display and storage: weekday, then start time, then id. Canonical, so the
    /// Blocks screen, a test's expectation and the stored JSON always agree.
    static func sorted(_ blocks: [StudyBlock]) -> [StudyBlock] {
        blocks.sorted {
            $0.weekday != $1.weekday
                ? $0.weekday < $1.weekday
                : ($0.startMinute != $1.startMinute ? $0.startMinute < $1.startMinute : $0.id < $1.id)
        }
    }
}

// MARK: - Validation

/// Why a block the student is drafting cannot be added.
///
/// Separate from the view model so the rule is assertable without a screen: the form and the
/// screen ask the same function, and neither can drift into its own idea of "valid".
enum StudyBlockProblem: Equatable, Sendable {

    /// The subject field is blank after trimming.
    case missingTitle

    /// The end is not after the start — a zero-length block is not a block.
    case endNotAfterStart

    /// The block runs outside a single day. Blocks are weekly geometry, so 23:00-01:00 is not
    /// expressible rather than being silently wrapped onto the next day.
    case outsideDay

    /// Shorter than `StudyBlockRules.minimumMinutes`.
    case tooShort

    /// Collides with an existing block. Carries that block's title so the form can say which.
    case overlaps(title: String)

    /// The catalogue key that words this problem.
    var message: L10n {
        switch self {
        case .missingTitle: .planBlocksMissingSubject
        case .endNotAfterStart: .planBlocksEndBeforeStart
        case .outsideDay: .planBlocksOutsideDay
        case .tooShort: .planBlocksTooShort
        case .overlaps: .planBlocksOverlaps
        }
    }
}

/// The rules a block must satisfy before it can join a day.
enum StudyBlockRules {

    /// Shortest block the form accepts — long enough to be a study session, short enough that
    /// "ten minutes before lunch" is still expressible.
    static let minimumMinutes = 5

    /// One day, in minutes — the ceiling a block may reach.
    static let dayMinutes = 24 * 60

    /// The problem with a candidate block, or `nil` when it is addable.
    ///
    /// - Parameter existing: the blocks already in the day. `ignoring` drops one id from the clash
    ///   test, so saving an edit of a block never reports an overlap with itself.
    static func problem(
        weekday: Int,
        startMinute: Int,
        durationMinutes: Int,
        title: String,
        existing: [StudyBlock],
        ignoring id: String? = nil
    ) -> StudyBlockProblem? {
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return .missingTitle }

        guard startMinute >= 0, startMinute < dayMinutes else { return .outsideDay }
        guard durationMinutes > 0, durationMinutes <= dayMinutes else { return .outsideDay }
        guard startMinute + durationMinutes <= dayMinutes else { return .outsideDay }
        guard durationMinutes >= minimumMinutes else { return .tooShort }

        let clash = existing.first { block in
            block.id != id
                && block.weekday == weekday
                && block.overlaps(startMinute: startMinute, durationMinutes: durationMinutes)
        }
        if let clash { return .overlaps(title: clash.title) }
        return nil
    }
}

// MARK: - Conflicts with the study window

/// One overlap between the week's chosen study window and a class block.
struct StudyConflict: Equatable, Identifiable, Sendable {

    /// Derived from the block and the overlapping range, so two conflicts stay distinct rows only
    /// when their ranges differ.
    let id: String

    /// `Calendar` weekday of the chosen study day.
    let weekday: Int

    /// The OVERLAPPING range, clipped to the study window — the hours the student would lose.
    let startMinute: Int
    let durationMinutes: Int

    /// The class block that claims those hours.
    let blockTitle: String

    /// "17:00-19:00" — the clipped range, as the conflict sentence prints it.
    var rangeText: String {
        "\(StudyBlock.clockText(minute: startMinute))-\(StudyBlock.clockText(minute: startMinute + durationMinutes))"
    }
}

/// The pure rule behind the conflict card.
///
/// A conflict is a CLASS block that touches the study window on a day the student chose. Study
/// blocks are not conflicts: the student put them there on purpose and the planner places them as
/// they are. Busy time is what the window cannot hold, so busy time is what is reported.
enum StudyBlockConflicts {

    /// Every class block overlapping `window` on any of `days`, earliest first.
    ///
    /// - Parameters:
    ///   - days: chosen study days, `Calendar` numbering.
    ///   - window: the part of the day the student picked (a part, or a custom window).
    ///   - blocks: every block on the plan; only `kind == .class` is considered.
    static func conflicts(
        days: Set<Int>,
        window: AvailabilityWindow,
        blocks: [StudyBlock]
    ) -> [StudyConflict] {
        guard window.isValid, !days.isEmpty else { return [] }

        return blocks
            .filter { $0.kind == .class && days.contains($0.weekday) }
            .compactMap { block -> StudyConflict? in
                let start = max(block.startMinute, window.startMinute)
                let end = min(block.endMinute, window.endMinute)
                guard start < end else { return nil }
                return StudyConflict(
                    id: "\(block.weekday)-\(start)-\(block.id)",
                    weekday: block.weekday,
                    startMinute: start,
                    durationMinutes: end - start,
                    blockTitle: block.title
                )
            }
            .sorted {
                $0.weekday != $1.weekday ? $0.weekday < $1.weekday : $0.startMinute < $1.startMinute
            }
    }
}
