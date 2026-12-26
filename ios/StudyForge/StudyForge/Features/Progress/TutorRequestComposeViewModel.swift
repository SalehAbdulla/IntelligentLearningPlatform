//
//  TutorRequestComposeViewModel.swift
//  StudyForge
//
//  Presentation logic for the two student-side sheets: "Ask tutor" (a written question) and
//  "Book a session" (a date, a time and an optional note).
//
//  THE FORM NEVER PROMISES DELIVERY
//  --------------------------------
//  There is no tutor backend yet, so saving means "written on this device". The sheet's own note
//  says so, and the screen that raised it confirms the same thing after the sheet closes. Neither
//  says "sent", and nothing here hides a failure to save behind optimistic copy.
//
//  WHY THE CLOCK IS INJECTED
//  -------------------------
//  "Future only" has to be true when the button is tapped, not only when the picker was drawn, and
//  a test needs to pin the moment. One injected clock answers both, and the picker's lower bound
//  uses the same value, so what the student can choose and what validation accepts cannot drift.
//

import Foundation

@MainActor
@Observable
final class TutorRequestComposeViewModel {

    // MARK: Bound state

    /// The question, or the booking's optional note. One field, because both sheets ask the
    /// student for the same kind of thing and only the label and the rules differ.
    var message = ""

    /// The session date and time. Ignored for `.question`, and never sent as `nil` for `.session`.
    var preferredDate: Date

    private(set) var isSaving = false
    private(set) var error: AppError?

    /// Set once the write succeeds, so the view can hand the confirmation back and dismiss.
    private(set) var didSave = false

    /// Which sheet this is.
    let kind: TutorRequestKind

    /// The subject the request is about — the exact string the subject screen showed.
    let subject: String

    private let store: any TutorRequestStore
    private let clock: () -> Date

    init(
        store: any TutorRequestStore,
        subject: String,
        kind: TutorRequestKind,
        clock: @escaping () -> Date = { Date() }
    ) {
        self.store = store
        self.subject = subject
        self.kind = kind
        self.clock = clock
        // A day ahead, so the picker opens on a value validation already accepts rather than on
        // "now", which is refused the moment the student spends a second filling the note.
        self.preferredDate = Self.defaultPreferredDate(from: clock())
    }

    private static func defaultPreferredDate(from now: Date) -> Date {
        now.addingTimeInterval(24 * 60 * 60)
    }

    // MARK: Clock

    /// The earliest value the picker may offer. The same clock `validationError` reads, so the
    /// control and the rule agree.
    var earliestSelectableDate: Date { clock() }

    // MARK: Derived

    var trimmedMessage: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var characterCount: Int { message.count }

    var isOverLimit: Bool { characterCount > TutorRequest.maxMessageLength }

    /// Why the form cannot be saved, or `nil` when it can.
    var validationError: TutorRequestValidationError? {
        TutorRequest.validationError(
            kind: kind,
            message: message,
            preferredDate: preferredDate,
            now: clock()
        )
    }

    /// The sentence beside the field for the current rule failure.
    var validationMessage: String? {
        switch validationError {
        case nil:
            nil
        case .messageRequired:
            L10n.progressTutorRequestMessageRequired.string
        case .messageTooLong:
            L10n.progressTutorRequestMessageTooLong.string(TutorRequest.maxMessageLength)
        case .dateRequired:
            L10n.progressTutorRequestDateRequired.string
        case .dateInPast:
            L10n.progressTutorRequestDatePast.string
        }
    }

    /// Save is offered once the request is valid and nothing is in flight.
    var canSave: Bool { validationError == nil && !isSaving }

    /// Whether the rule failure is worth a sentence beside the field.
    ///
    /// An EMPTY question is not: the disabled Save button already says the form is incomplete, and
    /// a red line under a field nobody has typed in reads as a telling-off. A typed-but-whitespace
    /// question, an over-long message and any date problem ARE shown, because each one is
    /// something the student did and can fix.
    var shouldShowValidation: Bool {
        switch validationError {
        case nil:
            false
        case .messageRequired:
            !message.isEmpty
        case .messageTooLong, .dateRequired, .dateInPast:
            true
        }
    }

    // MARK: Copy

    var sheetTitle: String {
        switch kind {
        case .question: L10n.progressTutorAskTitle.string
        case .session: L10n.progressTutorSessionTitle.string
        }
    }

    var fieldLabel: String {
        switch kind {
        case .question: L10n.progressTutorQuestionLabel.string
        case .session: L10n.progressTutorSessionNoteLabel.string
        }
    }

    var fieldPlaceholder: String {
        switch kind {
        case .question: L10n.progressTutorQuestionPlaceholder.string
        case .session: L10n.progressTutorSessionNotePlaceholder.string
        }
    }

    var dateLabel: String { L10n.progressTutorSessionDateLabel.string }
    var saveTitle: String { L10n.progressTutorRequestSave.string }
    var savingTitle: String { L10n.progressTutorRequestSaving.string }
    var deviceNote: String { L10n.progressTutorRequestDeviceNote.string }

    var characterCountText: String {
        L10n.progressTutorRequestCharacterCount.string(characterCount, TutorRequest.maxMessageLength)
    }

    // MARK: Saving

    /// Writes the request to the device. Returns `true` only after the store accepted it.
    @discardableResult
    func save() async -> Bool {
        // Re-checked here, with the SAME instant the request is stamped with: the button's
        // `canSave` was computed on an earlier clock read, and a chosen minute can pass while the
        // student is still looking at the form. The write must never store a booking that is
        // already in the past.
        let now = clock()
        guard !isSaving,
              TutorRequest.validationError(
                  kind: kind,
                  message: message,
                  preferredDate: preferredDate,
                  now: now
              ) == nil
        else { return false }

        isSaving = true
        defer { isSaving = false }
        error = nil

        let request = TutorRequest(
            subject: subject,
            kind: kind,
            message: trimmedMessage,
            preferredDate: kind == .session ? preferredDate : nil,
            createdAt: now
        )

        do {
            try await store.add(request)
            didSave = true
            return true
        } catch {
            self.error = AppError.from(error)
            return false
        }
    }
}
