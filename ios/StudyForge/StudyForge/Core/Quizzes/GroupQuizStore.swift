//
//  GroupQuizStore.swift
//  StudyForge
//
//  The quizzes a study group on this device can see. The student's own quizzes stay in the
//  personal store; a copy is kept in one file shared by the accounts on this device, so another
//  member can join by code and rate it. Sharing between devices is not built yet.
//

import Foundation

actor GroupQuizStore: QuizStore {

    private let personal: any QuizStore
    private let shared: any QuizStore

    init(
        personal: any QuizStore,
        shared: any QuizStore = FileQuizStore(
            directory: URL.applicationSupportDirectory.appendingPathComponent("StudyForgeGroupQuizzes")
        )
    ) {
        self.personal = personal
        self.shared = shared
    }

    func all() async throws -> [Quiz] {
        var listed = try await shared.all()
        // Offline or signed out, the shared copies are still shown.
        let own = (try? await personal.all()) ?? []
        for quiz in own {
            if let copy = listed.first(where: { $0.id == quiz.id }) {
                // Ratings left by other members reach the author's saved copy here.
                if copy.ratings != quiz.ratings {
                    try? await personal.add(copy)
                }
            } else {
                try await shared.add(quiz)
                listed.append(quiz)
            }
        }
        return listed.sorted { $0.createdAt > $1.createdAt }
    }

    func quiz(id: String) async throws -> Quiz? {
        try await all().first { $0.id == id }
    }

    func add(_ quiz: Quiz) async throws {
        try await shared.add(quiz)
        // Only the author's copy is written back; the rules refuse writes to another student's quiz.
        if await isOwn(quiz.id) {
            try await personal.add(quiz)
        }
    }

    func delete(id: String) async throws {
        let own = await isOwn(id)
        try await shared.delete(id: id)
        if own {
            try await personal.delete(id: id)
        }
    }

    private func isOwn(_ id: String) async -> Bool {
        let own = (try? await personal.all()) ?? []
        return own.contains { $0.id == id }
    }
}
