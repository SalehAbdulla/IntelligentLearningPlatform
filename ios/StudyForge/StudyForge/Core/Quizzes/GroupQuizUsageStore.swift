import Foundation

/// Per-device, per-account Group Quiz competition usage.
///
/// This is intentionally not described as cross-device entitlement enforcement. A real server
/// webhook/usage contract must enforce it for authoritative Plus/Pro access.
actor GroupQuizUsageStore {

    struct Usage: Codable, Equatable, Sendable {
        var month: String
        var competitionsStarted: Int
    }

    private let fileURL: URL

    init(userID: String, directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        let learnerDirectory = base
            .appendingPathComponent("StudyForge", isDirectory: true)
            .appendingPathComponent("GroupQuiz", isDirectory: true)
            .appendingPathComponent(userID, isDirectory: true)
        fileURL = learnerDirectory.appendingPathComponent("usage.json")
    }

    func canStart(plan: SubscriptionPlan, now: Date = .now) throws -> Bool {
        switch plan {
        case .free:
            return false
        case .pro:
            return true
        case .plus:
            let usage = try load(now: now)
            return usage.competitionsStarted < 10
        }
    }

    @discardableResult
    func recordStart(plan: SubscriptionPlan, now: Date = .now) throws -> Bool {
        guard try canStart(plan: plan, now: now) else { return false }
        guard plan != .pro else { return true }

        var usage = try load(now: now)
        usage.competitionsStarted += 1
        try persist(usage)
        return true
    }

    func usage(now: Date = .now) throws -> Usage {
        try load(now: now)
    }

    private func load(now: Date) throws -> Usage {
        let month = Self.monthKey(now)
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return Usage(month: month, competitionsStarted: 0)
        }
        do {
            let data = try Data(contentsOf: fileURL)
            var usage = try JSONDecoder().decode(Usage.self, from: data)
            if usage.month != month {
                usage = Usage(month: month, competitionsStarted: 0)
            }
            return usage
        } catch {
            throw QuizError.storageFailed
        }
    }

    private func persist(_ usage: Usage) throws {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(usage)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw QuizError.storageFailed
        }
    }

    private static func monthKey(_ date: Date) -> String {
        let components = Calendar.current.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", components.year ?? 0, components.month ?? 0)
    }

    private static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
    }
}
