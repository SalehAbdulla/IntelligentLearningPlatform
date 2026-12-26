//
//  TutorRequest.swift
//  StudyForge
//
//  F07 — a student's request to a tutor: a question, or a session to book.
//
//  WHY THERE IS NO "SENT" OR "DELIVERED" FIELD
//  -------------------------------------------
//  There is no tutor backend yet (no tutor accounts, no inbox, no push). A request is written to
//  the student's own device and stays there, so the model records only what actually happened:
//  the student asked, and when. A `sentAt`, a `status` or a `deliveredAt` would let a screen claim
//  a delivery that never occurred — the one thing this feature must never do. The status a list
//  shows ("Waiting for tutor") is copy, not a stored fact.
//
//  WHY VALIDATION LIVES ON THE MODEL
//  ---------------------------------
//  The same rules have to hold whether a request arrives from the sheet, a test or a future
//  importer, and a sheet that is the only place enforcing "a question needs words" is one call
//  site away from accepting an empty one. Both rules — a non-empty message, and a session date in
//  the future — are answered here, against the caller's clock.
//

import Foundation

/// What the student is asking for.
enum TutorRequestKind: String, Sendable, CaseIterable, Codable, Identifiable {

    /// A written question about the subject.
    case question

    /// A session the student would like to book.
    case session

    /// `Identifiable` so a screen can present one sheet or the other with `.sheet(item:)`.
    var id: String { rawValue }
}

/// Why a request cannot be saved, in the app's own vocabulary.
///
/// Deliberately not an `AppError`: these are form rules, not failures, and each one has its own
/// sentence beside the field rather than a retry banner.
enum TutorRequestValidationError: Error, Equatable {

    /// A question with nothing in it.
    case messageRequired

    /// Longer than `TutorRequest.maxMessageLength`.
    case messageTooLong

    /// A booking with no date and time chosen.
    case dateRequired

    /// A booking at or before the moment it was made.
    case dateInPast
}

/// One request the student wrote on this device, for one subject.
struct TutorRequest: Identifiable, Equatable, Sendable, Codable {

    /// The question field's ceiling — long enough for a real question with context, short enough
    /// that a list row stays readable and a tutor is not handed an essay.
    static let maxMessageLength = 500

    let id: String

    /// The subject the request is about: the identical string `SubjectProgress.subject` carries,
    /// so the subject screen's filter needs no second identifier to keep in step.
    var subject: String

    var kind: TutorRequestKind

    /// The question, or the optional note on a booking. Empty is allowed for `.session`.
    var message: String

    /// When the student would like the session. Always `nil` for `.question`.
    var preferredDate: Date?

    /// When the student wrote it. The list's newest-first order is this value.
    let createdAt: Date

    init(
        id: String = UUID().uuidString,
        subject: String,
        kind: TutorRequestKind,
        message: String,
        preferredDate: Date? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.subject = subject
        self.kind = kind
        self.message = message
        self.preferredDate = preferredDate
        self.createdAt = createdAt
    }

    /// The message with surrounding whitespace gone — what is stored, and what a row displays.
    var trimmedMessage: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether this request may be saved, given the student's clock.
    ///
    /// - Parameters:
    ///   - kind: a question needs words; a session needs a future date.
    ///   - message: the question, or the booking's optional note.
    ///   - preferredDate: the chosen session date, or `nil`.
    ///   - now: the ONE clock the caller reads, so a test can pin the moment and a rejection at
    ///     the boundary cannot depend on how long a screen has been open.
    static func validationError(
        kind: TutorRequestKind,
        message: String,
        preferredDate: Date?,
        now: Date
    ) -> TutorRequestValidationError? {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)

        // The ceiling applies to both kinds: a note is optional, but it is not unlimited.
        if trimmed.count > maxMessageLength { return .messageTooLong }

        switch kind {
        case .question:
            return trimmed.isEmpty ? .messageRequired : nil

        case .session:
            guard let preferredDate else { return .dateRequired }
            // Strictly in the future: "in the next minute" is already not a session anyone can
            // attend, and `<=` keeps the rule identical to what the picker's lower bound shows.
            return preferredDate > now ? nil : .dateInPast
        }
    }
}
