//
//  TutorRequestStore.swift
//  StudyForge
//
//  Where the student's tutor requests are kept, and the seam that hides WHERE.
//
//  LOCAL-FIRST, AND HONEST ABOUT IT
//  -------------------------------
//  There is no tutor backend yet, so the durable home is a local file. This protocol is the only
//  place that knows that, which is what lets a future tutor inbox replace the file store without
//  touching a screen. Nothing in this layer sends anything: a request written here has reached
//  the device and nothing else.
//
//  WHY FILTERING IS PART OF THE PROTOCOL
//  ------------------------------------
//  The subject screen needs one subject's requests, and both stores have to answer the question
//  the same way or the screen's list would change depending on which store it was given. Keeping
//  the rule here means "newest first, same subject" is asserted once.
//

import Foundation

/// Reads and writes the student's tutor requests.
protocol TutorRequestStore: Sendable {

    /// Every request, newest first.
    func all() async throws -> [TutorRequest]

    /// The requests for one subject, newest first. The subject string is matched exactly, because
    /// that is the same value `SubjectProgress.subject` carries.
    func requests(for subject: String) async throws -> [TutorRequest]

    /// One request, or `nil` when nothing is stored under that id.
    func request(id: String) async throws -> TutorRequest?

    /// Stores a request. Ids are unique, so this is an insert rather than an upsert in practice;
    /// replacing a matching id keeps re-adding one idempotent.
    func add(_ request: TutorRequest) async throws

    /// Removes a request. Removing one that is already gone is not an error.
    func delete(id: String) async throws
}

/// Failures from the tutor-request layer, in the app's own vocabulary.
enum TutorRequestError: Error, Equatable {

    /// The local store could not be read or written.
    case storageFailed

    /// Maps to the app's single user-facing error type.
    var asAppError: AppError {
        switch self {
        case .storageFailed:
            .server(reference: "tutor-request-store-failed")
        }
    }
}
