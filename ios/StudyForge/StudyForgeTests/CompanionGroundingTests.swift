import Foundation
import Testing
@testable import StudyForge

@Suite("Study companion grounding (F15)")
struct CompanionGroundingTests {


    private func chunk(_ ordinal: Int, _ text: String, material: String = "trees", page: Int? = 12) -> RetrievedChunk {
        RetrievedChunk(
            chunk: TextChunk(materialId: material, text: text, page: page, ordinal: ordinal, startOffset: 0),
            score: 0.8
        )
    }

    private var passages: [RetrievedChunk] {
        [
            chunk(0, "An AVL tree rebalances after each insert. A rotation restores the height balance of the subtree."),
            chunk(1, "Breadth-first search explores a graph level by level using a queue.", page: 14)
        ]
    }

    @Test("Sentences the passages support are kept with their citations")
    func keepsSupported() {
        let answer = CompanionGrounding.compose(
            answer: "An AVL tree rebalances after each insert [trees#0]. A rotation restores the height balance [trees#0].",
            citedIds: ["trees#0"],
            retrieved: passages,
            titles: ["trees": "Lecture 4"],
            engineTier: "on-device"
        )

        #expect(answer.isGrounded)
        #expect(answer.sentences.count == 2)
        #expect(answer.text == "An AVL tree rebalances after each insert. A rotation restores the height balance.")
        #expect(answer.citations.map(\.id) == ["trees#0"])
        #expect(answer.citations.first?.materialTitle == "Lecture 4")
        #expect(answer.droppedSentences == 0)
    }

    @Test("A claim no passage supports is dropped")
    func dropsUnsupported() {
        let answer = CompanionGrounding.compose(
            answer: "An AVL tree rebalances after each insert [trees#0]. Red-black trees were invented in 1972 by Rudolf Bayer.",
            citedIds: ["trees#0"],
            retrieved: passages,
            titles: [:],
            engineTier: nil
        )

        #expect(answer.sentences.map(\.text) == ["An AVL tree rebalances after each insert."])
        #expect(answer.droppedSentences == 1)
    }

    @Test("Invented passage ids are ignored and nothing supported means no answer")
    func inventedIds() {
        let answer = CompanionGrounding.compose(
            answer: "Quantum computers break every hash function [made-up#9].",
            citedIds: ["made-up#9"],
            retrieved: passages,
            titles: [:],
            engineTier: nil
        )

        #expect(!answer.isGrounded)
        #expect(answer.citations.isEmpty)
    }

    @Test("Unmarked sentences are checked against every supplied passage")
    func unmarkedChecked() {
        let answer = CompanionGrounding.compose(
            answer: "Breadth-first search explores a graph level by level.",
            citedIds: [],
            retrieved: passages,
            titles: [:],
            engineTier: nil
        )

        #expect(answer.citations.map(\.id) == ["trees#1"])
        #expect(answer.citations.first?.pageLabel == "p.14")
    }

    @Test("Markers are stripped and split into ids")
    func markers() {
        let parsed = CompanionGrounding.markers(in: "A rotation fixes balance [trees#0, trees#1].")
        #expect(parsed.clean == "A rotation fixes balance.")
        #expect(parsed.ids == ["trees#0", "trees#1"])
    }

    @Test("Offline answers quote the closest sentences from the passages")
    func extractive() {
        let answer = CompanionGrounding.extractive(question: "How does breadth-first search explore?", retrieved: passages, titles: ["trees": "Lecture 4"], maxSentences: 1)

        #expect(answer.isOffline)
        #expect(answer.sentences.map(\.text) == ["Breadth-first search explores a graph level by level using a queue."])
        #expect(answer.citations.map(\.id) == ["trees#1"])
        #expect(CompanionGrounding.extractive(question: "x", retrieved: [], titles: [:]).isGrounded == false)
    }
}
