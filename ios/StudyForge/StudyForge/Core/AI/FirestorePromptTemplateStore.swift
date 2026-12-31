import Foundation
import FirebaseCore
import FirebaseFirestore

actor FirestorePromptTemplateStore: PromptTemplateStore {

    static let shared = FirestorePromptTemplateStore()
    static let collection = "aiConfig"
    static let document = "promptTemplates"

    private let refreshInterval: Duration
    private let timeout: Duration
    private var cached: PromptTemplateSet?
    private var fetchedAt: ContinuousClock.Instant?

    init(refreshInterval: Duration = .seconds(600), timeout: Duration = .seconds(2)) {
        self.refreshInterval = refreshInterval
        self.timeout = timeout
    }

    func templates() async -> PromptTemplateSet {
        guard !FirebaseBootstrap.isRunningTests, FirebaseApp.app() != nil else {
            return .standard
        }
        if let cached, let fetchedAt, ContinuousClock.now - fetchedAt < refreshInterval {
            return cached
        }
        let fetched = await fetch()
        let result = fetched ?? cached ?? .standard
        cached = result
        fetchedAt = .now
        return result
    }

    static func templates(from data: [String: Any]) -> PromptTemplateSet {
        var overrides: [PromptTemplateKey: String] = [:]
        for key in PromptTemplateKey.allCases {
            if let text = data[key.rawValue] as? String {
                overrides[key] = text
            }
        }
        return PromptTemplateSet(overrides: overrides)
    }

    private func fetch() async -> PromptTemplateSet? {
        let timeout = timeout
        return await withTaskGroup(of: PromptTemplateSet?.self) { group in
            group.addTask {
                do {
                    let snapshot = try await Firestore.firestore()
                        .collection(Self.collection)
                        .document(Self.document)
                        .getDocument()
                    guard let data = snapshot.data() else { return .standard }
                    return Self.templates(from: data)
                } catch {
                    return nil
                }
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }
}
