//
//  QuizListViewModel.swift
//  StudyForge
//
//  Presentation logic for F01 — the student's quiz history, read from the local store.
//

import Foundation

@MainActor
@Observable
final class QuizListViewModel {

    private(set) var state: LoadState<[Quiz]> = .idle

    private(set) var materialTitles: [String: String] = [:]

    private let store: any QuizStore
    private let materialStore: (any MaterialStore)?

    init(store: any QuizStore, materials: (any MaterialStore)? = nil) {
        self.store = store
        self.materialStore = materials
    }

    // MARK: Derived

    var quizzes: [Quiz] { state.value ?? [] }
    var isEmpty: Bool { if case .empty = state { return true }; return false }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    // MARK: Copy

    var title: String { L10n.quizTitle.string }
    var emptyTitle: String { L10n.quizEmptyTitle.string }
    var emptyBody: String { L10n.quizEmptyBody.string }
    var retakeTitle: String { L10n.quizRetake.string }

    var averageScore: Int? {
        let attempts = quizzes.compactMap(\.latestAttempt)
        guard !attempts.isEmpty else { return nil }
        let total = attempts.reduce(0) { $0 + $1.scorePercent }
        return Int((Double(total) / Double(attempts.count)).rounded())
    }

    func sourceTitle(_ quiz: Quiz) -> String? {
        quiz.materialId.flatMap { materialTitles[$0] }
    }

    func missedTopics(_ quiz: Quiz) -> [String] {
        guard let attempt = quiz.latestAttempt else { return [] }
        return Array(quiz.missedTopics(for: attempt).prefix(3))
    }

    // MARK: Actions

    func load() async {
        if let materialStore, let materials = try? await materialStore.all() {
            var titles: [String: String] = [:]
            for material in materials {
                titles[material.id] = material.title
            }
            materialTitles = titles
        }
        if state.value == nil {
            state = .loading
        }
        do {
            let quizzes = try await store.all()
            state = quizzes.isEmpty ? .empty : .loaded(quizzes)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    func delete(_ quiz: Quiz) async {
        do {
            try await store.delete(id: quiz.id)
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }
}
