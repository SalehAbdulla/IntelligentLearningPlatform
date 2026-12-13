//
//  ProgressMakeQuizPresenterTests.swift
//  StudyForgeTests
//
//  F07 G11 — the production consumer behind "Make quiz".
//
//  HOW TO RUN THESE
//  ---------------
//      xcodebuild test -scheme StudyForge \
//        -only-testing:StudyForgeTests/ProgressMakeQuizPresenterTests
//
//  WHY A SECOND FORM OF THE SAME CASES
//  -----------------------------------
//  `tools/tests/f07/run.sh` already EXECUTES these decisions on Windows (P29–P33, 99 assertions, 0 failures)
//  against the same sources with the model shapes stubbed. This suite is the reproducible form for the macOS
//  runner, where the REAL `Material` and the REAL `InMemoryMaterialStore` are linked. Neither duplicates the
//  other: the harness proves the logic runs, the suite proves it runs against the shipping types.
//
//  WHAT IS NOT CLAIMED
//  -------------------
//  No generator is opened here. The presenter's contract stops at `route`; building F05's screen needs
//  SwiftUI, and that is the sheet's own concern (`ProgressMakeQuizSheet`).
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Make quiz route")
@MainActor
struct ProgressMakeQuizPresenterTests {

    /// A pinned instant — never `Date.now` (CONTRIBUTING §7).
    private let reference = Date(timeIntervalSince1970: 1_773_000_000)

    private func material(
        id: String,
        title: String,
        tags: [String] = [],
        text: String = "",
        ageMinutes: Int = 0
    ) -> Material {
        Material(
            id: id,
            title: title,
            source: .text,
            text: text,
            tags: tags,
            createdAt: reference.addingTimeInterval(-Double(ageMinutes) * 60)
        )
    }

    // MARK: A valid topic

    @Test("a valid topic resolves and forwards the route unchanged")
    func validTopicForwardsRoute() async {
        let fractions = material(id: "m-frac", title: "Fractions handbook", ageMinutes: 10)
        let presenter = ProgressMakeQuizPresenter(
            materials: InMemoryMaterialStore(seededWith: [fractions])
        )

        await presenter.requestQuiz(topic: "Fractions", subject: "Maths", mastery: 0.35)

        #expect(presenter.route?.material.id == "m-frac")
        #expect(presenter.route?.topic == "Fractions")
        #expect(presenter.route?.subject == "Maths")
        #expect(presenter.presentations == 1)
    }

    // MARK: An invalid topic

    @Test("a blank topic is refused before the library is read")
    func invalidTopicIsRefused() async {
        let store = InMemoryMaterialStore(
            seededWith: [material(id: "m", title: "Fractions handbook")]
        )
        let presenter = ProgressMakeQuizPresenter(materials: store)

        await presenter.requestQuiz(topic: "   ", subject: nil, mastery: 0.2)

        #expect(presenter.outcome == .invalidTopic)
        #expect(presenter.route == nil)
        #expect(presenter.presentations == 0)
    }

    // MARK: No matching material

    @Test("a topic nothing covers says so instead of inventing a source")
    func noMatchingMaterial() async {
        let store = InMemoryMaterialStore(
            seededWith: [material(id: "m", title: "Algebra drills", text: "solve for x")]
        )
        let presenter = ProgressMakeQuizPresenter(materials: store)

        await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.3)

        #expect(presenter.outcome == .noSource)
        #expect(presenter.route == nil)
        #expect(presenter.presentations == 0)
    }
    // MARK: Material precedence

    @Test("a title beats a tag, a tag beats a body mention, and the older title still wins")
    func materialPrecedence() async {
        let store = InMemoryMaterialStore(seededWith: [
            // NEWEST, body mention only.
            material(id: "body", title: "Revision notes", text: "chapter 3: fractions", ageMinutes: 0),
            // MIDDLE, tag only.
            material(id: "tag", title: "Week 4", tags: ["fractions"], ageMinutes: 60),
            // OLDEST, but the title names the topic — precedence outranks recency.
            material(id: "title", title: "Fractions recap", ageMinutes: 120)
        ])
        let presenter = ProgressMakeQuizPresenter(materials: store)

        await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.4)

        #expect(presenter.route?.material.id == "title")
    }

    // MARK: Material-store failure

    @Test("an unreadable library is unavailable, never 'no source'")
    func materialStoreFailure() async {
        let store = InMemoryMaterialStore(
            seededWith: [material(id: "m-frac", title: "Fractions handbook")]
        )
        await store.forceFailure(.storageFailed)

        let presenter = ProgressMakeQuizPresenter(materials: store)
        await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.2)

        #expect(presenter.outcome == .storeUnavailable)
        #expect(presenter.outcome != .noSource)
        #expect(presenter.route == nil)
        #expect(presenter.presentations == 0)
    }

    // MARK: Correct route forwarding

    @Test("the route identity is the material plus the topic, so two topics stay distinct")
    func routeIdentity() {
        let document = material(id: "m", title: "Fractions handbook")
        let first = MakeQuizRoute(material: document, topic: "fractions", subject: nil)
        let second = MakeQuizRoute(material: document, topic: "decimals", subject: nil)

        #expect(first.id != second.id, "one document can answer two topics")
        #expect(first.id == MakeQuizRoute(material: document, topic: "fractions", subject: "Maths").id)
    }

    // MARK: Duplicate presentation prevention

    @Test("a second tap cannot open a second generator")
    func duplicatePresentationIsPrevented() async {
        let fractions = material(id: "m-frac", title: "Fractions handbook")
        let presenter = ProgressMakeQuizPresenter(
            materials: InMemoryMaterialStore(seededWith: [fractions])
        )

        await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.2)
        await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.2)
        #expect(presenter.presentations == 1, "the double tap is refused while a sheet is showing")

        presenter.presentMakeQuiz(
            MakeQuizRoute(material: fractions, topic: "fractions", subject: nil)
        )
        #expect(presenter.presentations == 1, "the protocol entry point is not a way around the rule")

        presenter.dismiss()
        #expect(presenter.route == nil)

        await presenter.requestQuiz(topic: "fractions", subject: nil, mastery: 0.2)
        #expect(presenter.presentations == 2, "the next genuine tap opens exactly one more")
    }
}

