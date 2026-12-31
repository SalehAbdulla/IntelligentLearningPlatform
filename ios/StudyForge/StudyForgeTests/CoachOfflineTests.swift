//
//  CoachOfflineTests.swift
//  StudyForgeTests
//
//  F15 with no connection: where answers are written, what happens when no engine can write one,
//  and the vectors saved on the device.
//

import Foundation
import Testing
@testable import StudyForge

private let sourceText = """
[page 1]
Normalisation removes redundancy from a relational schema. It splits tables by dependency.

[page 2]
Photosynthesis converts light into chemical energy inside the chloroplast.
"""

@MainActor
@Suite("Coach answer mode (F15)")
struct CoachAnswerModeTests {

    private func makeService(
        cloud: AIAvailability,
        device: AIAvailability,
        mode: CoachAnswerMode,
        policy: AIRoutingPolicy = .onDeviceFirst
    ) async -> CoachService {
        let router = AIRouter(
            providers: [
                .firebaseAI: MockProvider(tier: .firebaseAI, latency: .zero, availability: cloud),
                .onDevice: MockProvider(tier: .onDevice, latency: .zero, availability: device),
            ],
            governor: AICostGovernor()
        )
        router.policy = policy
        let service = CoachService(
            retrieval: LocalRetrievalService(),
            router: router,
            materials: InMemoryMaterialStore(seededWith: [
                Material(id: "m1", title: "Notes", source: .pdf, text: sourceText),
            ]),
            settings: CoachSettings(mode: mode)
        )
        await service.reindex()
        return service
    }

    private func ask(_ service: CoachService) async throws -> GroundedAnswer {
        try await service.ask("What does normalisation remove?", scope: [], level: .standard)
    }

    @Test("Online uses the cloud even when the device could answer")
    func onlineUsesCloud() async throws {
        let service = await makeService(cloud: .available, device: .available, mode: .online)
        #expect(try await ask(service).engineTier == AITier.firebaseAI.rawValue)
    }

    @Test("On-device never reaches an available cloud", arguments: [
        AIAvailability.available, .unavailable(.deviceNotEligible),
    ])
    func onDeviceNeverUsesCloud(device: AIAvailability) async throws {
        let service = await makeService(cloud: .available, device: device, mode: .onDevice)
        #expect(try await ask(service).engineTier != AITier.firebaseAI.rawValue)
    }

    @Test("The admin's offline-only policy beats the student's Online")
    func adminPolicyWins() async throws {
        let service = await makeService(
            cloud: .available, device: .available, mode: .online, policy: .offlineOnly
        )
        #expect(try await ask(service).engineTier == AITier.onDevice.rawValue)
    }

    @Test("Online with no connection is answered by the device")
    func offlineFallsBackToDevice() async throws {
        let service = await makeService(cloud: .unavailable(.offline), device: .available, mode: .online)
        #expect(try await ask(service).engineTier == AITier.onDevice.rawValue)
    }

    @Test("With no engine at all, the matching sentence is quoted and cited", arguments: CoachAnswerMode.allCases)
    func quotesPassages(mode: CoachAnswerMode) async throws {
        let service = await makeService(
            cloud: .unavailable(.offline), device: .unavailable(.deviceNotEligible), mode: mode
        )
        let answer = try await ask(service)

        #expect(answer.engineTier == PassageAnswer.engineTier)
        #expect(answer.isGrounded)
        #expect(answer.text.contains("Normalisation removes redundancy from a relational schema."))
        #expect(!answer.text.contains("Photosynthesis"))
        #expect(answer.citations.map(\.page) == [1])
    }

    @Test("Online, a spent quota is reported rather than hidden behind quotes")
    func quotaIsReported() async {
        let service = await makeService(
            cloud: .unavailable(.quotaExhausted), device: .unavailable(.deviceNotEligible), mode: .online
        )
        await #expect(throws: AIError.self) { try await ask(service) }
    }

    @Test("The choice survives a relaunch")
    func modePersists() throws {
        let name = "CoachSettingsTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        #expect(CoachSettings(defaults: defaults).mode == .online)
        CoachSettings(defaults: defaults).mode = .onDevice
        #expect(CoachSettings(defaults: defaults).mode == .onDevice)
    }

    @Test("The device model's passage numbers become real ids, and invented ones are dropped")
    func numbersMapToIds() {
        let chunks = ["a#0", "b#4"].map { AICoachChunk(id: $0, materialId: "m", text: "t", page: nil) }
        #expect(OnDeviceProvider.chunkIds(citedAs: ["[2]", "1", "2", "7", "0", "none"], in: chunks) == ["b#4", "a#0"])
        #expect(OnDeviceProvider.chunkIds(citedAs: ["[1, 2]"], in: chunks) == ["a#0", "b#4"])
    }
}

@Suite("Question wording (F15)")
struct QuestionWordingTests {

    @Test("A question's filler words do not outweigh its topic", arguments: [
        "What does normalisation remove?", "normalisation", "How does it do normalisation?",
    ])
    func topicWins(question: String) async throws {
        let service = LocalRetrievalService()
        try await service.index(materialID: "m1", chunks: TextChunker.chunk(sourceText, materialId: "m1"))

        let best = try await service.retrieve(query: question, scope: [], topK: 1).first

        #expect(best?.chunk.page == 1)
    }
}

@Suite("Saved vectors (F15)")
struct SavedVectorTests {

    private let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("CoachIndexTests-\(UUID().uuidString)", isDirectory: true)

    private var chunks: [TextChunk] { TextChunker.chunk(sourceText, materialId: "m1") }

    private func files() -> [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
    }

    @Test("A relaunch reuses the saved vectors and finds the same passages")
    func reuseAcrossLaunches() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = LocalRetrievalService(directory: directory)
        try await first.index(materialID: "m1", chunks: chunks)
        let before = try await first.retrieve(query: "normalisation redundancy", scope: [], topK: 2)

        let second = LocalRetrievalService(directory: directory)
        try await second.index(materialID: "m1", chunks: chunks)

        #expect(await first.embeddedPassageCount == chunks.count)
        #expect(await second.embeddedPassageCount == 0)
        #expect(!before.isEmpty)
        #expect(try await second.retrieve(query: "normalisation redundancy", scope: [], topK: 2) == before)
    }

    @Test("Edited text is embedded again and the saved file follows it")
    func editRebuilds() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        try await LocalRetrievalService(directory: directory).index(materialID: "m1", chunks: chunks)
        let edited = TextChunker.chunk("Mitochondria release energy.", materialId: "m1")

        let second = LocalRetrievalService(directory: directory)
        try await second.index(materialID: "m1", chunks: edited)
        let third = LocalRetrievalService(directory: directory)
        try await third.index(materialID: "m1", chunks: edited)

        #expect(await second.embeddedPassageCount == edited.count)
        #expect(await third.embeddedPassageCount == 0)
        #expect(try await third.retrieve(query: "normalisation", scope: [], topK: 2).isEmpty)
    }

    @Test("Vectors from another embedder, or a damaged file, are rebuilt")
    func unusableFilesAreRebuilt() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        try await LocalRetrievalService(directory: directory).index(materialID: "m1", chunks: chunks)

        let other = LocalRetrievalService(embedder: HashingEmbedder(dimensions: 64), directory: directory)
        try await other.index(materialID: "m1", chunks: chunks)
        #expect(await other.embeddedPassageCount == chunks.count)

        let file = directory.appendingPathComponent(try #require(files().first))
        try Data("damaged".utf8).write(to: file)
        let afterDamage = LocalRetrievalService(directory: directory)
        try await afterDamage.index(materialID: "m1", chunks: chunks)
        #expect(await afterDamage.embeddedPassageCount == chunks.count)
    }

    @Test("A material that left the library loses its file and is never quoted")
    @MainActor
    func reindexPrunes() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let retrieval = LocalRetrievalService(directory: directory)
        try await retrieval.index(materialID: "m1", chunks: chunks)
        let service = CoachService(
            retrieval: retrieval,
            router: AIRouter(providers: [:], governor: AICostGovernor()),
            materials: InMemoryMaterialStore(seededWith: [
                Material(id: "m2", title: "Other", source: .pdf, text: "Mitochondria release energy."),
            ])
        )

        await service.reindex()

        #expect(files().count == 1)
        #expect(try await retrieval.retrieve(query: "normalisation", scope: [], topK: 2).isEmpty)
        #expect(await retrieval.indexedChunkCount(materialID: "m2") == 1)
    }

    @Test("Removing this device's copies removes the vectors")
    func clearing() async throws {
        let retrieval = LocalRetrievalService(directory: directory)
        try await retrieval.index(materialID: "m1", chunks: chunks)
        #expect(files().count == 1)

        try await retrieval.clearCurrentAccountCopies()

        #expect(files().isEmpty)
        #expect(await retrieval.indexedMaterialCount == 0)
        try await retrieval.clearCurrentAccountCopies()
    }
}
