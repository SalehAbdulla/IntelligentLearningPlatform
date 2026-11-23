import Foundation

struct CompanionNote: Identifiable, Equatable, Sendable, Codable {
    let id: String
    let question: String
    let answer: String
    let citations: [Citation]
    let levelRaw: String
    let savedAt: Date

    init(
        id: String = UUID().uuidString,
        question: String,
        answer: String,
        citations: [Citation],
        level: AnswerLevel,
        savedAt: Date = .now
    ) {
        self.id = id
        self.question = question
        self.answer = answer
        self.citations = citations
        self.levelRaw = level.rawValue
        self.savedAt = savedAt
    }

    var level: AnswerLevel { AnswerLevel(rawValue: levelRaw) ?? .standard }

    func matches(_ query: String) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return true }
        return question.lowercased().contains(needle) || answer.lowercased().contains(needle)
    }
}

protocol CompanionNoteStore: Sendable {
    func notes() async throws -> [CompanionNote]
    func save(_ note: CompanionNote) async throws
    func delete(id: String) async throws
}

actor InMemoryCompanionNoteStore: CompanionNoteStore {

    private var stored: [CompanionNote]
    private var failure: CoachStoreError?

    init(seededWith notes: [CompanionNote] = []) {
        self.stored = notes
    }

    func notes() async throws -> [CompanionNote] {
        if let failure { throw failure }
        return stored.sorted { $0.savedAt > $1.savedAt }
    }

    func save(_ note: CompanionNote) async throws {
        if let failure { throw failure }
        stored.removeAll { $0.id == note.id }
        stored.append(note)
    }

    func delete(id: String) async throws {
        if let failure { throw failure }
        stored.removeAll { $0.id == id }
    }

    func forceFailure(_ error: CoachStoreError?) {
        failure = error
    }
}

actor FileCompanionNoteStore: CompanionNoteStore {

    static let shared = FileCompanionNoteStore()

    private let fileURL: URL
    private var cache: [CompanionNote]?

    init(directory: URL? = nil) {
        let base = directory
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
                .appendingPathComponent("StudyForge", isDirectory: true)
            ?? FileManager.default.temporaryDirectory
        self.fileURL = base.appendingPathComponent("companion-notes.json")
    }

    func notes() async throws -> [CompanionNote] {
        try load().sorted { $0.savedAt > $1.savedAt }
    }

    func save(_ note: CompanionNote) async throws {
        var current = try load()
        current.removeAll { $0.id == note.id }
        current.append(note)
        try persist(current)
    }

    func delete(id: String) async throws {
        var current = try load()
        current.removeAll { $0.id == id }
        try persist(current)
    }

    private func load() throws -> [CompanionNote] {
        if let cache { return cache }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cache = []
            return []
        }
        do {
            let decoded = try JSONDecoder().decode([CompanionNote].self, from: Data(contentsOf: fileURL))
            cache = decoded
            return decoded
        } catch {
            throw CoachStoreError.storageFailed
        }
    }

    private func persist(_ notes: [CompanionNote]) throws {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(notes).write(to: fileURL, options: .atomic)
            cache = notes
        } catch {
            throw CoachStoreError.storageFailed
        }
    }
}
