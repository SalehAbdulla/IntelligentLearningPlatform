import Foundation

/// The saved summaries, ready to open. Nothing here generates.
@MainActor
@Observable
final class SummaryListViewModel {

    private(set) var summaries: [Summary] = []
    private(set) var isLoading = true
    private(set) var error: AppError?

    private var materialsByID: [String: Material] = [:]
    private let store: any SummaryStore
    private let materials: any MaterialStore

    init(store: any SummaryStore, materials: any MaterialStore) {
        self.store = store
        self.materials = materials
    }

    func load() async {
        defer { isLoading = false }
        do {
            let saved = try await store.all()
            let library = try await materials.all()
            materialsByID = Dictionary(library.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            summaries = saved
            error = nil
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// The material a summary came from. A summary outlives its material, so a deleted one is
    /// replaced by an empty stand-in: the summary still opens to read, and everything that needs
    /// the source text is refused by the usual empty-material check.
    func material(for summary: Summary) -> Material {
        materialsByID[summary.materialId]
            ?? Material(id: summary.materialId, title: summary.title, source: .pdf, text: "")
    }
}
