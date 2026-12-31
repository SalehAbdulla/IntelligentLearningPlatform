//
//  AppearancePreference.swift
//  StudyForge
//
//  Light, dark or follow the system.
//
//  WHY IT IS A PROTOCOL AND NOT AN @AppStorage IN THE VIEW
//  ------------------------------------------------------
//  The same reason `OnboardingStore` is one: the preference is a behaviour worth asserting
//  ("does choosing Light make the app present light?"), and a unit test cannot put the app's
//  real UserDefaults into a known state. A store behind a protocol lets a test answer that in
//  microseconds, and keeps UserDefaults out of the view layer (docs/04 §8: everything through
//  AppContainer, no ambient globals).
//
//  THE DEFAULT IS SYSTEM, NOT DARK
//  -------------------------------
//  The design system ships both light and dark tokens (ColorTokens uses Color(light:dark:)),
//  so the app is not a dark-only app. Until this preference existed the app forced dark
//  (`preferredColorScheme(.dark)` and UIUserInterfaceStyle=Dark). Now the default follows the
//  device, which is what a user expects from a system setting, and Light/Dark are explicit
//  choices on top of it.
//

import SwiftUI

/// What the user chose in Settings › Appearance.
enum AppearancePreference: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    /// The scheme presented to SwiftUI. `nil` means "inherit from the system".
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    /// Localisation key for the row's label.
    var title: String {
        switch self {
        case .system: return L10n.appearanceSystem.string
        case .light: return L10n.appearanceLight.string
        case .dark: return L10n.appearanceDark.string
        }
    }
}

/// Persists the appearance choice.
protocol AppearanceStore: Sendable {

    /// The current choice. Never nil — a missing stored value reads as `.system`.
    var preference: AppearancePreference { get }

    /// Records a choice. Idempotent.
    func set(_ preference: AppearancePreference)
}

/// Production store, backed by `UserDefaults`.
///
/// `@unchecked Sendable` for the same reason `UserDefaultsOnboardingStore` is: `UserDefaults`
/// is documented as thread-safe but is not annotated `Sendable`.
struct UserDefaultsAppearanceStore: AppearanceStore, @unchecked Sendable {

    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "studyforge.appearance") {
        self.defaults = defaults
        self.key = key
    }

    var preference: AppearancePreference {
        guard let raw = defaults.string(forKey: key),
              let preference = AppearancePreference(rawValue: raw) else {
            return .system
        }
        return preference
    }

    func set(_ preference: AppearancePreference) {
        defaults.set(preference.rawValue, forKey: key)
    }
}

/// In-memory store for previews and tests.
final class InMemoryAppearanceStore: AppearanceStore, @unchecked Sendable {

    private let lock = NSLock()
    private var stored: AppearancePreference

    init(preference: AppearancePreference = .system) {
        self.stored = preference
    }

    var preference: AppearancePreference {
        lock.lock(); defer { lock.unlock() }
        return stored
    }

    func set(_ preference: AppearancePreference) {
        lock.lock(); defer { lock.unlock() }
        stored = preference
    }
}

/// The single source of truth the views observe.
///
/// `@Observable` so `RootView` re-renders the moment the preference changes — the same
/// observable seam `NotificationRoute` and `NotificationBadgeModel` use.
@MainActor
@Observable
final class AppearanceModel {

    private let store: any AppearanceStore

    private(set) var preference: AppearancePreference

    init(store: any AppearanceStore = UserDefaultsAppearanceStore()) {
        self.store = store
        self.preference = store.preference
    }

    /// Updates the choice and persists it.
    func select(_ preference: AppearancePreference) {
        self.preference = preference
        store.set(preference)
    }
}
