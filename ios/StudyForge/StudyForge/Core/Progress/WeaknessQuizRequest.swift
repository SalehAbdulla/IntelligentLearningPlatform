//
//  WeaknessQuizRequest.swift
//  StudyForge
//
//  F07 G11 — "Make quiz" for a weak topic (`70_Progress_WeaknessRadar_{M3}`, node `85:2291`).
//
//  WHY THIS IS AN ADAPTER AND NOT A QUIZ FEATURE
//  ---------------------------------------------
//  F05 owns quiz generation end to end: `QuizGenerateViewModel` needs a `Material`, a `MaterialStore`,
//  a `QuizStore` and an `AIRouter`, and it writes the quiz itself. F07 must not become a second quiz
//  engine, so "Make quiz" does exactly one thing: decide WHICH material should seed F05's existing
//  generator for the topic the student tapped, and hand back the answer. F05 keeps both the generation
//  rule and the sole writer.
//
//  WHAT IT CAN AND CANNOT DO — STATED RATHER THAN IMPLIED
//  -----------------------------------------------------
//  A weak topic is a LABEL that came out of quiz answers (`QuizQuestion.topic`). It is not a document.
//  F05 generates from a material, so the link between the two is a search: does any material the
//  student owns actually cover this topic? If one does, the screen opens F05's generator seeded with it,
//  which preserves the topic's real source. If none does, this returns `.noSource` and the screen says
//  so — it does NOT invent an empty material, because a quiz generated from nothing would be fabricated
//  content presented as study material.
//
//  This is the honest limit of the integration: F05 has no "generate from a topic" entry point, and
//  adding one would be a change to another member's lane.
//

import Foundation

/// A weak-topic quiz the student asked for, with the context F05 cannot recover on its own.
struct WeaknessQuizRequest: Equatable, Sendable {

    /// The topic label as `QuizQuestion.topic` spelled it.
    let topic: String

    /// The subject the topic was measured under, when the snapshot knows it. Carried so the generated
    /// quiz can be filed under the same course the weakness was found in.
    let subject: String?

    /// The mastery that made the topic weak, 0…1. Displayed, never used to pick a material.
    let mastery: Double

    init(topic: String, subject: String? = nil, mastery: Double) {
        self.topic = topic
        self.subject = subject
        self.mastery = mastery
    }
}

/// What F07 can offer for a request.
enum WeaknessQuizResolution: Equatable, Sendable {

    /// A material covers this topic: open F05's generator seeded with it.
    case ready(Material)

    /// No material the student owns mentions this topic. The screen states the limit and offers the
    /// library instead of a dead button.
    case noSource

    /// The topic label was blank — nothing to search for.
    case invalidTopic
}

/// Decides which material seeds F05's generator for one weak topic. Pure; no stores, no writes.
enum WeaknessQuizPlanner {

    /// How many candidate materials are considered for the answer text.
    ///
    /// Bounded because a material's body is arbitrarily long and this runs while a sheet is opening;
    /// the title and tags are always searched in full, and the body is searched for the FIRST candidate
    /// only after the cheap passes have failed.
    static let bodySearchLimit = 4

    /// Resolves `request` against the student's materials.
    ///
    /// PRECEDENCE, and why: a material whose TITLE contains the topic is the best evidence that it is
    /// about that topic; a tag is the student's own filing; a body mention is the weakest signal and is
    /// therefore last. Ties are broken by recency, so the result is deterministic for a given library.
    static func resolve(
        _ request: WeaknessQuizRequest,
        materials: [Material]
    ) -> WeaknessQuizResolution {

        let key = canonical(request.topic)
        guard !key.isEmpty else { return .invalidTopic }
        guard !materials.isEmpty else { return .noSource }

        let newestFirst = materials.sorted { $0.createdAt > $1.createdAt }

        if let titled = newestFirst.first(where: { canonical($0.title).contains(key) }) {
            return .ready(titled)
        }

        if let tagged = newestFirst.first(where: { material in
            material.tags.contains { canonical($0).contains(key) }
        }) {
            return .ready(tagged)
        }

        if let mentioned = newestFirst.prefix(bodySearchLimit).first(where: {
            canonical($0.text).contains(key)
        }) {
            return .ready(mentioned)
        }

        return .noSource
    }

    /// Lower-cased, whitespace-collapsed — the same comparison every other subject match in this
    /// codebase uses, so "Fractions " and "fractions" cannot resolve differently here.
    static func canonical(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}
