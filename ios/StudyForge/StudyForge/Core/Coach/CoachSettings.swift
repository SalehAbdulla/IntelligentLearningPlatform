//
//  CoachSettings.swift
//  StudyForge
//
//  F15, where the student wants the companion's answers written. Retrieval is always on the
//  device; this decides only whether the retrieved passages may be sent to the cloud engine.
//

import Foundation

enum CoachAnswerMode: String, Sendable, CaseIterable, Identifiable {
    /// The cloud engine writes the answer; the device takes over when there is no connection.
    case online
    /// Nothing leaves the device, with or without a connection.
    case onDevice

    var id: String { rawValue }

    var title: String {
        switch self {
        case .online: L10n.coachModeOnline.string
        case .onDevice: L10n.coachModeOnDevice.string
        }
    }

    /// The routing this choice asks for. An admin's offline-only policy always wins: a student may
    /// be stricter than the institution about where text goes, never looser.
    func routing(under policy: AIRoutingPolicy) -> AIRoutingPolicy {
        policy == .offlineOnly || self == .onDevice ? .offlineOnly : .cloudFirst
    }
}

/// The stored choice, per device.
@MainActor
@Observable
final class CoachSettings {

    static let modeKey = "studyforge.coach.answerMode"

    var mode: CoachAnswerMode {
        didSet { defaults?.set(mode.rawValue, forKey: Self.modeKey) }
    }

    private let defaults: UserDefaults?

    /// - Parameter defaults: `nil` keeps the choice in memory, for previews and tests.
    init(defaults: UserDefaults? = nil, mode: CoachAnswerMode = .online) {
        self.defaults = defaults
        self.mode = defaults?.string(forKey: Self.modeKey).flatMap(CoachAnswerMode.init) ?? mode
    }
}
