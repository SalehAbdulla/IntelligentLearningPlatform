//
//  DemoFixtures+Content.swift
//  StudyForge
//
//  The Busy profile's summaries, bookmark collections and shared folders — the three stores
//  `DemoSeeder` did not seed before, so F03, F10 and F08 opened on their empty states.
//  Same contract as DemoFixtures: pure values, deterministic `demo_` ids, dates relative to `now`.
//

import Foundation

#if DEBUG
extension DemoFixtures {

    // MARK: Summaries (F03)

    static func busySummaries(now: Date) -> [Summary] {
        [
            Summary(
                id: id("sum_trees"),
                title: "Data Structures: Trees",
                length: .standard,
                style: .bullets,
                language: .english,
                tldr: "A binary tree has at most two children per node; a binary search tree keeps left smaller and right larger, so an in-order traversal visits keys in sorted order.",
                keyPoints: [
                    "A binary tree is a node with at most two children.",
                    "A binary search tree keeps every left descendant smaller than the node and every right descendant larger.",
                    "In-order traversal of a binary search tree visits keys in sorted order.",
                    "A balanced tree keeps its height logarithmic in the number of nodes, so search is O(log n)."
                ],
                glossary: [
                    SummaryTerm(term: "Binary search tree", definition: "A binary tree ordered so that left descendants are smaller and right descendants larger."),
                    SummaryTerm(term: "In-order traversal", definition: "Visiting left subtree, node, then right subtree — which yields sorted keys for a BST.")
                ],
                provenance: AIProvenance(materialId: id("mat_trees"), pageNumbers: [1, 12], confidence: .high),
                tier: .onDevice,
                createdAt: now.addingTimeInterval(-2 * 86_400)
            ),
            Summary(
                id: id("sum_unix"),
                title: "Unix Fundamentals",
                length: .short,
                style: .narrative,
                language: .english,
                tldr: "The shell reads a command line and forks a process. Pipes connect standard output to standard input, and permissions are read, write and execute for owner, group and others.",
                keyPoints: [
                    "The shell reads a command line and forks a process to run the command.",
                    "A pipe connects one command's standard output to the next command's standard input.",
                    "File permissions are read, write and execute for owner, group and others."
                ],
                glossary: [
                    SummaryTerm(term: "Pipe", definition: "A channel connecting one command's standard output to the next command's standard input.")
                ],
                provenance: AIProvenance(materialId: id("mat_unix"), pageNumbers: [1, 3], confidence: .high),
                tier: .onDevice,
                createdAt: now.addingTimeInterval(-5 * 86_400)
            ),
        ]
    }
}
#endif
