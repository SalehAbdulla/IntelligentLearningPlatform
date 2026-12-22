import Foundation
import Synchronization
import Testing
@testable import StudyForge

private struct FixedTemplateStore: PromptTemplateStore {
    let set: PromptTemplateSet

    func templates() async -> PromptTemplateSet { set }
}

private final class BodyStubURLProtocol: URLProtocol {

    private static let bodies = Mutex<[String]>([])

    static var captured: [String] { bodies.withLock { $0 } }

    static func reset() { bodies.withLock { $0 = [] } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let body = Self.read(request)
        Self.bodies.withLock { $0.append(body) }
        let model = #"{"tldr":"Takeaway.","keyPoints":["one"],"glossary":[]}"#
        let payload: [String: Any] = ["candidates": [["content": ["parts": [["text": model]]]]]]
        let data = (try? JSONSerialization.data(withJSONObject: payload)) ?? Data()
        let response = HTTPURLResponse(url: URL(string: "https://stub.invalid")!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func read(_ request: URLRequest) -> String {
        if let body = request.httpBody {
            return String(decoding: body, as: UTF8.self)
        }
        guard let stream = request.httpBodyStream else { return "" }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count <= 0 { break }
            data.append(buffer, count: count)
        }
        return String(decoding: data, as: UTF8.self)
    }
}

@Suite("Prompt template store (F15)", .serialized)
struct PromptTemplateStoreTests {

    private let context = AIGenerationContext(
        materialId: "material-1",
        text: String(repeating: "Third normal form removes transitive dependencies from a relation. ", count: 6),
        language: .english,
        learningStyle: .visual
    )

    @Test("With no overrides every prompt is exactly what it was")
    func defaultOutputUnchanged() {
        let flashcards = FlashcardRequest(context: context, count: 5, difficulty: .mixed)
        let quiz = QuizRequest(context: context, questionCount: 5, questionType: .mixed)

        #expect(PromptTemplates.instructions(for: context, templates: .standard) == PromptTemplates.instructions(for: context))
        #expect(PromptTemplates.instructions(for: context).hasPrefix("You are StudyForge, a study assistant for university students."))
        #expect(PromptTemplates.instructions(for: context).contains("Use ONLY the material provided below."))
        #expect(PromptTemplates.flashcards(flashcards).contains("Each card must be answerable from the material alone. Keep the back to one or two sentences."))
        #expect(PromptTemplates.quiz(quiz).contains("Exactly one option must be correct."))
    }

    @Test("A fake store overrides one block and leaves the rest alone")
    func overrideReplacesOneBlock() async {
        let store = FixedTemplateStore(set: PromptTemplateSet(overrides: [.persona: "You are a strict exam tutor."]))
        let set = await store.templates()

        let instructions = PromptTemplates.instructions(for: context, templates: set)

        #expect(instructions.hasPrefix("You are a strict exam tutor."))
        #expect(!instructions.contains("You are StudyForge"))
        #expect(instructions.contains("Use ONLY the material provided below."))
    }

    @Test("Flashcard, quiz and study-path rules can each be tuned")
    func taskRulesOverride() {
        let set = PromptTemplateSet(overrides: [
            .flashcardRules: "Keep every back under ten words.",
            .quizRules: "Make every distractor plausible.",
            .studyPathRules: "Start with a five-minute warm-up."
        ])

        #expect(PromptTemplates.flashcards(FlashcardRequest(context: context, count: 5, difficulty: .recall), templates: set).contains("Keep every back under ten words."))
        #expect(PromptTemplates.quiz(QuizRequest(context: context, questionCount: 3, questionType: .multipleChoice), templates: set).contains("Make every distractor plausible."))
        #expect(PromptTemplates.studyPath(StudyPathRequest(weakTopics: [], minutesAvailable: 30, language: .english, learningStyle: .visual), templates: set).contains("Start with a five-minute warm-up."))
    }

    @Test("A blank override is ignored rather than wiping a block")
    func blankOverrideIgnored() {
        let set = PromptTemplateSet(overrides: [.groundingRule: "   \n "])

        #expect(set.isStandard)
        #expect(PromptTemplates.instructions(for: context, templates: set) == PromptTemplates.instructions(for: context))
    }

    @Test("The static store returns no overrides")
    func staticStoreIsStandard() async {
        #expect(await StaticPromptTemplateStore().templates() == .standard)
    }

    @Test("A Firestore document maps to overrides by key and ignores unknown fields")
    func firestoreDocumentMaps() {
        let set = FirestorePromptTemplateStore.templates(from: [
            "persona": "You are a patient tutor.",
            "quizRules": "Use four options.",
            "somethingElse": "ignored",
            "flashcardRules": 42
        ])

        #expect(set == PromptTemplateSet(overrides: [.persona: "You are a patient tutor.", .quizRules: "Use four options."]))
    }

    @Test("Under tests the Firestore store never reaches Firestore and returns the defaults")
    func firestoreStoreIsInertUnderTests() async {
        #expect(await FirestorePromptTemplateStore().templates() == .standard)
    }

    @Test("The cloud provider sends the overridden persona to Gemini")
    func cloudProviderUsesStore() async throws {
        BodyStubURLProtocol.reset()
        let sessionConfiguration = URLSessionConfiguration.ephemeral
        sessionConfiguration.protocolClasses = [BodyStubURLProtocol.self]
        let provider = GeminiCloudProvider(
            configuration: AICloudConfiguration(apiKey: "k", model: "test-model", baseURL: URL(string: "https://stub.invalid/v1beta")!),
            session: URLSession(configuration: sessionConfiguration),
            templates: FixedTemplateStore(set: PromptTemplateSet(overrides: [.persona: "You are a strict exam tutor."]))
        )

        _ = try await provider.summarize(SummaryRequest(context: context, length: .short, style: .bullets))

        let body = try #require(BodyStubURLProtocol.captured.first)
        #expect(body.contains("You are a strict exam tutor."))
        #expect(!body.contains("You are StudyForge, a study assistant"))
    }
}
