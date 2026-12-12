import Foundation

// Minimal stand-ins for the models ProgressCalculator READS, with the member shapes copied from the
// real declarations. Used only to type-check/execute the F07 core on Windows; the macOS build links
// the real types.

struct Material: Identifiable, Equatable, Sendable {
    let id: String
    var title: String = ""
    var tags: [String] = []
    var text: String = ""
    let createdAt: Date
}

/// Stand-in for the app's `AppError`, which pulls in the AI, auth and profile error types.
enum AppError: Error, Equatable {
    case server(reference: String)

    static func from(_ error: any Error) -> AppError {
        if let appError = error as? AppError { return appError }
        return .server(reference: "stub")
    }
}

struct SpacedRepetitionStateStub: Equatable, Sendable {
    var reps: Int
    var interval: Int
}

/// Stand-in for the app's `ReviewRating` (`Core/Scheduling/SpacedRepetition.swift`), which lives in a
/// file that also carries the SM-2 engine. The shape here is copied from the real declaration — same
/// cases, same raw values — because it is the only thing `ReviewEvent` stores from it.
enum ReviewRating: String, Sendable, CaseIterable, Codable {
    case again
    case hard
    case good
    case easy
}

struct Flashcard: Identifiable, Equatable, Sendable {
    let id: String
    var sr: SpacedRepetitionStateStub
}

struct Deck: Identifiable, Equatable, Sendable {
    let id: String
    var cards: [Flashcard]
    var updatedAt: Date
}

struct QuizResponse: Equatable, Sendable {
    let questionId: String
    let isCorrect: Bool
}

struct QuizAttempt: Equatable, Sendable {
    let createdAt: Date
    let responses: [QuizResponse]
}

struct QuizQuestion: Identifiable, Equatable, Sendable {
    let id: String
    let topic: String
}

struct Quiz: Identifiable, Equatable, Sendable {
    let id: String
    var questions: [QuizQuestion]
    var attempts: [QuizAttempt]
}

// MARK: - The material store the Make Quiz presenter reads

/// Copied from `Core/Materials/MaterialStore.swift` — the same four calls, the same `async throws` shape.
///
/// Stubbed rather than compiled for one reason only: the real file's `MaterialError.asAppError` reads two
/// `L10n` catalogue keys, and pulling the 925-key catalogue in would make this harness read as if it were
/// testing the catalogue. The protocol SURFACE is what the presenter depends on, and it is identical.
protocol MaterialStore: Sendable {
    func all() async throws -> [Material]
    func add(_ material: Material) async throws
    func delete(id: String) async throws
    func material(id: String) async throws -> Material?
}

/// Failures from the material layer. One case is enough here: the presenter does not distinguish them —
/// any throw becomes `.storeUnavailable` — and pretending otherwise would be inventing coverage.
enum MaterialError: Error, Equatable {
    case storageFailed
}

/// A real conformance, not a mock that only says yes: it seeds a library and can be told to fail, which is
/// what makes the "library could not be read" case executable instead of described.
actor MaterialStoreStub: MaterialStore {

    private var library: [Material]
    private var failure: MaterialError?

    init(seededWith library: [Material] = []) {
        self.library = library
    }

    func forceFailure(_ error: MaterialError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }

    func all() async throws -> [Material] {
        try failIfForced()
        return library.sorted { $0.createdAt > $1.createdAt }
    }

    func add(_ material: Material) async throws {
        try failIfForced()
        library.append(material)
    }

    func delete(id: String) async throws {
        try failIfForced()
        library.removeAll { $0.id == id }
    }

    func material(id: String) async throws -> Material? {
        try failIfForced()
        return library.first { $0.id == id }
    }
}

