//
//  CoachHomeViewModel.swift
//  StudyForge
//
//  F15 — H01 (`73_Coach_Home_{M2}`): the ask bar, the suggestions, the library scope and the
//  student's conversations.
//

import Foundation

@MainActor
@Observable
final class CoachHomeViewModel {

    private(set) var state: LoadState<[CoachThread]> = .idle
    private(set) var materials: [Material] = []
    private(set) var error: AppError?

    /// H01's ask bar.
    var askText = ""

    private let store: any CoachStore
    private let materialStore: any MaterialStore
    private let service: CoachService

    init(store: any CoachStore, materials: any MaterialStore, service: CoachService) {
        self.store = store
        self.materialStore = materials
        self.service = service
    }

    // MARK: Derived

    var threads: [CoachThread] { state.value ?? [] }
    var isLoading: Bool { state.isLoading }
    var isEmpty: Bool { if case .empty = state { return true }; return false }
    var hasLibrary: Bool { !materials.isEmpty }

    var canAsk: Bool {
        !askText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// H01's library-scope line, in the frame's own words: "Searching: 4 materials · 82 pages".
    ///
    /// The page total is summed from `Material.pageCount` and shown ONLY when at least one
    /// material recorded one — a pasted note or a link has no pages, and inventing a count from
    /// character length would be the kind of number this project refuses to print. With no
    /// library at all the line falls back to "All materials", because "Searching: 0 materials"
    /// reads as a failed search rather than an empty shelf.
    var scopeLabel: String {
        guard !materials.isEmpty else { return L10n.coachScopeAll.string }

        let pages = materials.compactMap(\.pageCount).reduce(0, +)
        return pages > 0
            ? L10n.coachScopeSearching.string(materials.count, pages)
            : L10n.coachScopeNoPages.string(materials.count)
    }

    var suggestions: [String] {
        [
            L10n.coachSuggestionExplain.string,
            L10n.coachSuggestionQuiz.string,
            L10n.coachSuggestionSummarise.string,
            L10n.coachSuggestionCompare.string,
        ]
    }

    /// The compact scope chip's own label, e.g. "2 materials · 2 pages". Shorter than
    /// `scopeLabel` (which is the full "Searching: …" sentence) because it sits in a chip.
    var scopeChipTitle: String {
        guard !materials.isEmpty else { return L10n.coachScopeAll.string }
        let pages = materials.compactMap(\.pageCount).reduce(0, +)
        return pages > 0
            ? L10n.coachScopeChipWithPages.string(materials.count, pages)
            : L10n.coachScopeChipNoPages.string(materials.count)
    }

    /// One suggestion chip: a short visible label, the full prompt it asks (for VoiceOver), and
    /// its glyph. The four are the same prompts `suggestions` produced, shortened for a chip.
    struct SuggestionChip: Identifiable, Equatable, Sendable {
        let id: String
        let title: String
        let prompt: String
        let systemImage: String
    }

    var suggestionChips: [SuggestionChip] {
        [
            SuggestionChip(
                id: "explain",
                title: L10n.coachChipExplain.string,
                prompt: L10n.coachSuggestionExplain.string,
                systemImage: "text.bubble"
            ),
            SuggestionChip(
                id: "quiz",
                title: L10n.coachChipQuiz.string,
                prompt: L10n.coachSuggestionQuiz.string,
                systemImage: "checklist"
            ),
            SuggestionChip(
                id: "summarise",
                title: L10n.coachChipSummarise.string,
                prompt: L10n.coachSuggestionSummarise.string,
                systemImage: "doc.text"
            ),
            SuggestionChip(
                id: "compare",
                title: L10n.coachChipCompare.string,
                prompt: L10n.coachSuggestionCompare.string,
                systemImage: "arrow.left.arrow.right"
            ),
        ]
    }

    // MARK: Copy

    var title: String { L10n.coachTitle.string }
    var subtitle: String { L10n.coachHomeSubtitle.string }
    var tryAskingTitle: String { L10n.coachTryAsking.string }
    var tryAskingExamplesTitle: String { L10n.coachTryAskingExamples.string }
    var scopePickerTitle: String { L10n.coachScopePickerTitle.string }
    var askPlaceholder: String { L10n.coachAskPlaceholder.string }
    var askTitle: String { L10n.coachAsk.string }
    var emptyTitle: String { L10n.coachEmptyTitle.string }
    var emptyBody: String { L10n.coachEmptyBody.string }
    var newThreadTitle: String { L10n.coachNewThread.string }
    var pathTitle: String { L10n.coachPathTitle.string }

    // MARK: Actions

    /// Loads the conversations and rebuilds the retrieval index.
    ///
    /// The re-index happens here rather than per question: embedding a whole library on every
    /// keystroke would make the ask bar feel broken, and a student who has just imported a
    /// material expects it to be searchable on the next screen.
    func load() async {
        state = .loading
        do {
            materials = (try? await materialStore.all()) ?? []
            await service.reindex()
            state = .from(try await store.threads())
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Creates an empty conversation for a question, and returns it so the caller can push the chat.
    func startThread(question: String) -> CoachThread {
        CoachThread(title: "", messages: [], scope: [])
    }

    func delete(_ thread: CoachThread) async {
        do {
            try await store.deleteThread(id: thread.id)
            await load()
        } catch {
            self.error = AppError.from(error)
        }
    }
}
