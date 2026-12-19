//
//  StudyBlocksViewModel.swift
//  StudyForge
//
//  F06 — "Plan your day" (Blocks canvas). Presentation logic for one day's blocks: the day being
//  edited, the inline add form, and the two-step delete.
//
//  WHY THE STORAGE IS A CLOSURE
//  ----------------------------
//  The same screen opens from two places with two different homes: the week screen edits the
//  stored plan (through `StudyPlanStore`), and the wizard edits a draft no plan has been generated
//  from yet. Passing `onChange` keeps that choice at the call site — the screen never learns about
//  a store, and the wizard never writes a half-built plan to disk to borrow one.
//
//  WHY VALIDATION WAITS FOR A TAP
//  ------------------------------
//  `hasAttemptedAdd` gates `draftProblem`, so a form nobody has filled in yet is not already red.
//  The rule itself lives in `StudyBlockRules` (Core), which is also what the pure tests assert —
//  the screen only decides WHEN to ask, never WHAT counts as valid.
//

import Foundation

@MainActor
@Observable
final class StudyBlocksViewModel {

    /// Minutes a block may start or end at, every quarter hour across the day — the granularity
    /// the From/To menus offer.
    static let timeChoices: [Int] = Array(stride(from: 0, through: StudyBlockRules.dayMinutes, by: 15))

    /// The day being edited (`Calendar` numbering, 1 = Sunday … 7 = Saturday).
    var selectedDay: Int

    private(set) var blocks: [StudyBlock]

    /// How the caller stores the edit. Called after every change, with the whole list.
    private let onChange: ([StudyBlock]) -> Void

    // MARK: Inline add form

    private(set) var isAdding = false
    var draftStartMinute: Int
    var draftEndMinute: Int
    var draftTitle = ""
    var draftTask = ""
    var draftKind: StudyBlockKind = .study

    /// True once the student has pressed "Add block" at least once, which is what makes the
    /// validation message appear. Never before.
    private(set) var hasAttemptedAdd = false

    /// The block awaiting a delete confirmation — and only `confirmDelete()` applies it.
    private(set) var pendingDelete: StudyBlock?

    init(
        blocks: [StudyBlock],
        selectedDay: Int? = nil,
        now: Date = .now,
        onChange: @escaping ([StudyBlock]) -> Void = { _ in }
    ) {
        self.blocks = StudyBlock.sorted(blocks)
        self.selectedDay = selectedDay ?? Calendar.current.component(.weekday, from: now)
        self.onChange = onChange
        // The form opens inside the hours students usually study (the evening part), not at
        // midnight.
        self.draftStartMinute = AvailabilityPart.evening.startHour * 60
        self.draftEndMinute = AvailabilityPart.evening.startHour * 60 + 30
    }

    // MARK: Derived

    /// The chosen day's blocks, earliest first — the array every section draws from.
    var dayBlocks: [StudyBlock] {
        blocks.filter { $0.weekday == selectedDay }
    }

    /// The blocks of one part of the day, in time order.
    func blocks(in part: AvailabilityPart) -> [StudyBlock] {
        dayBlocks.filter { Self.part(of: $0) == part }
    }

    /// The part of the day a block belongs to, for the screen's sections.
    ///
    /// A block outside 06:00-24:00 (the rules allow 00:00) is filed under the nearest part rather
    /// than vanishing: a section list that silently dropped a block would leave it undeletable.
    static func part(of block: StudyBlock) -> AvailabilityPart {
        AvailabilityPart.allCases.first {
            block.startMinute >= $0.startHour * 60 && block.startMinute < $0.endHour * 60
        } ?? (block.startMinute < AvailabilityPart.morning.startHour * 60 ? .morning : .late)
    }

    var isDayEmpty: Bool { dayBlocks.isEmpty }

    /// The draft's length — never negative, so the form can show a figure while the end is moved.
    var draftDuration: Int { max(0, draftEndMinute - draftStartMinute) }

    /// The draft's problem, ONLY after the student has tried to add it.
    var draftProblem: StudyBlockProblem? {
        guard hasAttemptedAdd else { return nil }
        if draftEndMinute <= draftStartMinute { return .endNotAfterStart }
        return StudyBlockRules.problem(
            weekday: selectedDay,
            startMinute: draftStartMinute,
            durationMinutes: draftDuration,
            title: draftTitle,
            existing: blocks
        )
    }

    /// Whether "Add block" is ready to submit — only the cheap checks. The full rule (and its
    /// sentence) is `draftProblem`, shown after a tap.
    var canSubmit: Bool {
        !draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && draftEndMinute > draftStartMinute
    }

    // MARK: Copy

    var title: String { L10n.planBlocksTitle.string }
    var addTitle: String { L10n.planBlocksAddBlock.string }
    var fromTitle: String { L10n.planBlocksFrom.string }
    var toTitle: String { L10n.planBlocksTo.string }
    var subjectTitle: String { L10n.planBlocksSubject.string }
    var taskTitle: String { L10n.planBlocksTask.string }
    var kindTitle: String { L10n.planBlocksKind.string }
    var emptyTitle: String { L10n.planBlocksEmpty.string }
    var deleteTitle: String { L10n.planBlocksDeleteTitle.string }
    var cancelTitle: String { L10n.commonCancel.string }
    var deleteActionTitle: String { L10n.commonDelete.string }
    var closeTitle: String { L10n.commonClose.string }

    func kindTitle(_ kind: StudyBlockKind) -> String {
        switch kind {
        case .study: L10n.planBlocksKindStudy.string
        case .class: L10n.planBlocksKindClass.string
        }
    }

    func timeText(_ minute: Int) -> String { StudyBlock.clockText(minute: minute) }

    func partTitle(_ part: AvailabilityPart) -> String {
        switch part {
        case .morning: L10n.planAvailabilityPartMorning.string
        case .afternoon: L10n.planAvailabilityPartAfternoon.string
        case .evening: L10n.planAvailabilityPartEvening.string
        case .late: L10n.planAvailabilityPartLate.string
        }
    }

    /// "06:00 - 12:00" — printed on the right of each section heading.
    func partWindowText(_ part: AvailabilityPart) -> String { part.window.rangeText }

    /// The validation sentence, when there is one to show.
    var problemText: String? {
        guard let draftProblem else { return nil }
        switch draftProblem {
        case .tooShort: return draftProblem.message.string(StudyBlockRules.minimumMinutes)
        case .overlaps(let title): return draftProblem.message.string(title)
        default: return draftProblem.message.string
        }
    }

    /// "10:00-10:30 Algorithms will be removed from your day."
    func deleteMessage(for block: StudyBlock) -> String {
        L10n.planBlocksDeleteBody.string("\(block.rangeText) \(block.title)")
    }

    /// "10:00-10:30 Algorithms" — the delete dialog's subject.
    func blockHeading(_ block: StudyBlock) -> String { "\(block.rangeText) \(block.title)" }

    // MARK: Actions

    func selectDay(_ weekday: Int) {
        guard (1...7).contains(weekday) else { return }
        selectedDay = weekday
    }

    func beginAdd() {
        isAdding = true
        hasAttemptedAdd = false
        draftTitle = ""
        draftTask = ""
        draftKind = .study
        // Open at the end of the day's last block, or at the evening window's start when the day
        // is still empty.
        let lastEnd = dayBlocks.map(\.endMinute).max()
        let start = min(lastEnd ?? AvailabilityPart.evening.startHour * 60,
                        StudyBlockRules.dayMinutes - 30)
        draftStartMinute = start
        draftEndMinute = min(start + 30, StudyBlockRules.dayMinutes)
    }

    func cancelAdd() {
        isAdding = false
        hasAttemptedAdd = false
    }

    /// Adds the draft. Returns the problem when it cannot be added, so the form stays open.
    @discardableResult
    func add() -> StudyBlockProblem? {
        hasAttemptedAdd = true
        if draftEndMinute <= draftStartMinute { return .endNotAfterStart }
        if let problem = StudyBlockRules.problem(
            weekday: selectedDay,
            startMinute: draftStartMinute,
            durationMinutes: draftDuration,
            title: draftTitle,
            existing: blocks
        ) {
            return problem
        }

        let block = StudyBlock(
            weekday: selectedDay,
            startMinute: draftStartMinute,
            durationMinutes: draftDuration,
            title: draftTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            task: draftTask.trimmingCharacters(in: .whitespacesAndNewlines),
            kind: draftKind
        )
        blocks = StudyBlock.sorted(blocks + [block])
        isAdding = false
        hasAttemptedAdd = false
        onChange(blocks)
        return nil
    }

    /// Stages a delete; nothing is removed until `confirmDelete()`.
    func requestDelete(_ block: StudyBlock) {
        pendingDelete = block
    }

    func cancelDelete() {
        pendingDelete = nil
    }

    func confirmDelete() {
        guard let pendingDelete else { return }
        blocks.removeAll { $0.id == pendingDelete.id }
        self.pendingDelete = nil
        onChange(blocks)
    }
}
