//
//  InMemoryAIUsageStore.swift
//  StudyForge
//
//  An `AIUsageStore` that keeps everything in memory — previews and tests.
//
//  WHY IT IS THE GOVERNOR'S DEFAULT
//  --------------------------------
//  `AICostGovernor(usageStore:)` defaults to this, so every preview site and every test written
//  before persistence existed compiles and behaves exactly as it did: no disk, no temp directory,
//  no cleanup. Only the real container passes `FileAIUsageStore()`.
//
//  An actor, like the file store, so the "concurrent increments are not lost" property holds in
//  both and a test cannot pass against one and fail against the other.
//

import Foundation

actor InMemoryAIUsageStore: AIUsageStore {

    /// Counts keyed by `AIUsageMonth.key`.
    private var months: [String: Int]

    init(seed: [String: Int] = [:]) {
        self.months = seed
    }

    func used(uid: String, month: Date) async throws -> Int {
        months[AIUsageMonth.key(uid: uid, month: month)] ?? 0
    }

    @discardableResult
    func increment(uid: String, month: Date) async throws -> Int {
        let key = AIUsageMonth.key(uid: uid, month: month)
        let newValue = (months[key] ?? 0) + 1
        months[key] = newValue
        return newValue
    }
}
