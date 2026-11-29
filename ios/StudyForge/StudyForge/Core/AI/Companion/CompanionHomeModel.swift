import Foundation

@MainActor
@Observable
final class CompanionHomeModel {

    private(set) var threads: [CoachThread] = []
    private(set) var notes: [CompanionNote] = []
    private(set) var materials: [Material] = []
    private(set) var stats = CompanionIndexStats(materials: 0, pages: 0, chunks: 0)
    private(set) var weakTopicCount = 0
    private(set) var hasLoaded = false
    private(set) var error: AppError? = nil
    private(set) var scope: Set<String> = []
    var askText = ""

    let engine: CompanionEngine
    private let store: any CoachStore
    private let noteStore: any CompanionNoteStore
    private let masteryLoader: () async -> [TopicScore]

    init(
        engine: CompanionEngine,
        store: any CoachStore,
        notes: any CompanionNoteStore,
        mastery: @escaping () async -> [TopicScore] = { [] }
    ) {
        self.engine = engine
        self.store = store
        self.noteStore = notes
        self.masteryLoader = mastery
    }

    var scopeIds: [String] { scope.sorted() }
    var hasLibrary: Bool { !materials.isEmpty }
    var canAsk: Bool { hasLibrary && !askText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var needsFallbackChoice: Bool { engine.needsFallbackChoice }
    var isOnDeviceAvailable: Bool { engine.isOnDeviceAvailable }
    var answersOffline: Bool { engine.answersOffline }
    var engineChoice: CompanionEngineChoice { engine.engineChoice }

    var suggestions: [String] {
        let titles = materials.map(\.title)
        var result: [String] = []
        if let first = titles.first { result.append(CompanionCopy.suggestExplain(first)) }
        if titles.count > 1 { result.append(CompanionCopy.suggestQuiz(titles[1])) } else if let first = titles.first { result.append(CompanionCopy.suggestQuiz(first)) }
        result.append(CompanionCopy.suggestFormulas)
        if titles.count > 1 { result.append(CompanionCopy.suggestCompare(titles[0], titles[1])) }
        return result
    }

    var scopeLabel: String { CompanionCopy.scopeLabel(stats.materials, stats.pages) }

    func load() async {
        do {
            materials = await engine.library()
            await engine.sync()
            threads = try await store.threads().filter { !$0.isEmpty }
            notes = try await noteStore.notes()
            error = nil
        } catch {
            self.error = AppError.from(error)
        }
        scope = scope.filter { id in materials.contains { $0.id == id } }
        stats = await engine.index.stats(scope: scopeIds)
        weakTopicCount = CompanionMastery.weakTopics(await masteryLoader()).count
        hasLoaded = true
    }

    func isInScope(_ material: Material) -> Bool {
        scope.isEmpty || scope.contains(material.id)
    }

    func toggleScope(_ material: Material) async {
        if scope.isEmpty {
            scope = Set(materials.map(\.id)).subtracting([material.id])
        } else if scope.contains(material.id) {
            scope.remove(material.id)
            if scope.isEmpty { scope = [] }
        } else {
            scope.insert(material.id)
            if scope.count == materials.count { scope = [] }
        }
        stats = await engine.index.stats(scope: scopeIds)
    }

    func resetScope() async {
        scope = []
        stats = await engine.index.stats(scope: [])
    }

    func startThread(question: String? = nil) -> (CoachThread, String) {
        let text = (question ?? askText).trimmingCharacters(in: .whitespacesAndNewlines)
        askText = ""
        return (CoachThread(scope: scopeIds), text)
    }

    func delete(_ thread: CoachThread) async {
        do {
            try await store.deleteThread(id: thread.id)
            threads.removeAll { $0.id == thread.id }
        } catch {
            self.error = AppError.from(error)
        }
    }

    func delete(_ note: CompanionNote) async {
        do {
            try await noteStore.delete(id: note.id)
            notes.removeAll { $0.id == note.id }
        } catch {
            self.error = AppError.from(error)
        }
    }

    func choose(_ choice: CompanionEngineChoice) {
        engine.choose(choice)
    }
}
