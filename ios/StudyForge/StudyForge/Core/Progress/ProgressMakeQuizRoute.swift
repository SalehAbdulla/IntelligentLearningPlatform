//
//  ProgressMakeQuizRoute.swift
//  StudyForge
//
//  F07 G11 — the "Make quiz" entry point, from a weak topic to F05's existing generator.
//
//  WHY THIS IS A ROUTE AND NOT A QUIZ FLOW
//  --------------------------------------
//  F05 owns quiz generation end to end. `QuizGenerateView` already takes an `initialMaterial` — its own
//  header says a "make quiz" shortcut "would open with a material already chosen" — so the only thing F07
//  has to decide is WHICH material that is. `WeaknessQuizPlanner` already makes that decision (title, then
//  tag, then body, newest-first); this file does not repeat it.
//
//  WHAT WAS MISSING BEFORE TODAY
//  ----------------------------
//  `WeaknessQuizPlanner` existed and was never called by anything, so "Make quiz" had a model and no door.
//  `MakeQuizRoute` is the door: a plain value carrying the resolved material plus the topic context F05
//  cannot recover on its own (which weakness prompted it), and `MakeQuizPresenting` is the one call the
//  app composition has to satisfy to open F05's screen.
//
//  WHY THE PRESENTER IS A PROTOCOL
//  ------------------------------
//  Building `QuizGenerateView` needs a `MaterialStore`, a `QuizStore` and an `AIRouter`, all supplied by the
//  app container. F07 must not construct them and must not become a second quiz entry point with its own
//  stores, so the screen is presented through this one-method protocol and the composition supplies it.
//  Until that wiring exists the route resolves and the caller reports its outcome honestly — it does not
//  pretend to navigate.
//

import Foundation

/// A resolved "make quiz" navigation: the material to seed F05 with, and why.
///
/// `Identifiable` so the presenter can drive `.sheet(item:)`. The identity is the MATERIAL plus the
/// TOPIC, not the material alone: two weak topics can legitimately resolve to the same document, and
/// collapsing them would make the second tap look like a repeat of the first and be suppressed.
struct MakeQuizRoute: Equatable, Sendable, Identifiable {

    /// The material F05's generator will be seeded with — the answer `WeaknessQuizPlanner` chose.
    let material: Material

    /// The weak topic that prompted the tap, as `QuizQuestion.topic` spelled it.
    let topic: String

    /// The subject the weakness was measured under, when the snapshot knew it.
    let subject: String?

    var id: String { "\(material.id)|\(topic)" }
}

/// What F07 can do with a tapped weak topic.
enum MakeQuizOutcome: Equatable, Sendable {

    /// A material covers the topic: present F05's generator, already seeded.
    case ready(MakeQuizRoute)

    /// Nothing the student owns mentions this topic. The screen states the limit instead of opening a
    /// generator that would have to invent content.
    case noSource

    /// The topic label was blank — nothing to search for.
    case invalidTopic

    /// The material library could not be read, so nothing could be decided.
    ///
    /// Distinct from `.noSource` on purpose, and this is the case that makes the difference matter: "you
    /// own nothing on this topic" is a fact about the student's library and a dead end, while "the library
    /// could not be read" is a fault on our side that a retry may fix. Reporting the second as the first
    /// would tell a student to import material they already have.
    case storeUnavailable
}

/// The one call the app composition satisfies to open F05's quiz generator.
///
/// Deliberately narrow: F07 does not know what a `MaterialStore` is, and must not learn, or it becomes the
/// second quiz feature this project forbids.
@MainActor
protocol MakeQuizPresenting {
    func presentMakeQuiz(_ route: MakeQuizRoute)
}

enum MakeQuizRouter {

    /// Resolve a tap. Pure; no stores, no writes, no navigation.
    ///
    /// Delegates the whole material decision to `WeaknessQuizPlanner.resolve` — same precedence, same
    /// canonical comparison, same "no source means say so" rule — so there is one answer to "which material
    /// covers this topic", not two that can drift.
    static func resolve(
        topic: String,
        subject: String? = nil,
        mastery: Double,
        materials: [Material]
    ) -> MakeQuizOutcome {
        let request = WeaknessQuizRequest(topic: topic, subject: subject, mastery: mastery)
        switch WeaknessQuizPlanner.resolve(request, materials: materials) {
        case .ready(let material):
            return .ready(MakeQuizRoute(material: material, topic: topic, subject: subject))
        case .noSource:
            return .noSource
        case .invalidTopic:
            return .invalidTopic
        }
    }
}
