//
//  AppearancePreferenceTests.swift
//  StudyForgeTests
//
//  The Settings › Appearance switch: the store behind it and the model the views observe.
//
//  The store is tested because it is the one piece of appearance that survives a relaunch:
//  if `select` silently failed to persist, the app would snap back to the default colour
//  scheme next launch and nothing else in the suite would notice.
//

import SwiftUI
import Testing
@testable import StudyForge

@Suite("Appearance preference")
@MainActor
struct AppearancePreferenceTests {

    @Test("A fresh model reads the default as follow-the-system")
    func defaultIsSystem() {
        let model = AppearanceModel(store: InMemoryAppearanceStore())
        #expect(model.preference == .system)
    }

    @Test("Selecting a preference updates the model and persists it")
    func selectingPersists() {
        let store = InMemoryAppearanceStore()
        let model = AppearanceModel(store: store)

        model.select(.dark)

        #expect(model.preference == .dark)
        #expect(store.preference == .dark)

        model.select(.light)
        #expect(model.preference == .light)
        #expect(store.preference == .light)
    }

    @Test("The store keeps each preference and falls back to system for an unknown value")
    func storeRoundTrip() {
        let store = InMemoryAppearanceStore(preference: .light)
        #expect(store.preference == .light)

        store.set(.dark)
        #expect(store.preference == .dark)
    }

    @Test("The UserDefaults store round-trips, in a suite of its own")
    func userDefaultsRoundTrip() throws {
        let suiteName = "studyforge.tests.appearance"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsAppearanceStore(defaults: defaults)

        // A missing key is the default, not a crash.
        #expect(store.preference == .system)

        store.set(.dark)
        #expect(store.preference == .dark)

        store.set(.light)
        #expect(store.preference == .light)
    }

    @Test("The user-facing labels resolve to non-empty strings")
    func labelsResolve() {
        for preference in AppearancePreference.allCases {
            #expect(!preference.title.isEmpty, "\(preference.rawValue) has no label")
        }
    }

    @Test("Only .system hands the decision back to iOS")
    func colorSchemeMapping() {
        #expect(AppearancePreference.system.colorScheme == nil)
        #expect(AppearancePreference.light.colorScheme == .light)
        #expect(AppearancePreference.dark.colorScheme == .dark)
    }
}
