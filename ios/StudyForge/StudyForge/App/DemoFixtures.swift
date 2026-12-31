//
//  DemoFixtures.swift
//  StudyForge
//
//  DEBUG-only sample data for design review: one source for the seeder and the SwiftUI previews.
//
//  WHY ONE SOURCE
//  --------------
//  The seeder writes into the real stores, previews read the same builders. If previews carried
//  their own literals they would drift from what the app shows the moment a fixture changed, and
//  the preview would stop being evidence of anything. Every fixture is a pure value built from a
//  clock (`now`), so dates are always relative and never go stale.
//

import Foundation

#if DEBUG

/// The demo profiles the Developer section can switch between.
enum DemoProfile: String, CaseIterable, Identifiable, Sendable {
    case empty
    case starter
    case busy
    case edge

    var id: String { rawValue }

    /// The label the picker shows. Deliberately not localised: developer tool.
    var title: String {
        switch self {
        case .empty: "Empty"
        case .starter: "Starter"
        case .busy: "Busy"
        case .edge: "Edge cases"
        }
    }
}

/// Everything a profile is made of, as plain values.
struct DemoFixtureSet: Sendable {
    var materials: [Material] = []
    var plan: StudyPlan?
    var decks: [Deck] = []
    var quizzes: [Quiz] = []
    var notifications: [StudyNotification] = []
    var groups: [StudyGroup] = []
    var threads: [CoachThread] = []
    var summaries: [Summary] = []
    var collections: [BookmarkCollection] = []
    var folders: [SharedFolder] = []
    var weeklyGoalHours: Int? = nil
}

/// Builders for the four profiles. Pure, deterministic ids, dates relative to `now`.
enum DemoFixtures {

    /// Deterministic id under the documented `demo_` marker prefix, which is what "Clear demo data"
    /// deletes on. Seeding twice rewrites the same ids, so running it again is a no-op.
    static func id(_ suffix: String) -> String { "demo_\(suffix)" }

    static func set(for profile: DemoProfile, now: Date = .now) -> DemoFixtureSet {
        switch profile {
        case .empty: return .init()
        case .starter: return starter(now: now)
        case .busy: return busy(now: now)
        case .edge: return edge(now: now)
        }
    }

    // MARK: Starter

    static func starter(now: Date) -> DemoFixtureSet {
        let cal = Calendar.current
        let materials = [
            Material(id: id("s_mat_unix"), title: "Unix Fundamentals", courseId: "it8108",
                     source: .pdf,
                     text: "The shell reads a command line and forks a process. Pipes connect one command's standard output to the next command's standard input. File permissions are read, write and execute for owner, group and others.",
                     pageCount: 18, tags: ["unix", "shell"], createdAt: now.addingTimeInterval(-3_600)),
            Material(id: id("s_mat_hello"), title: "Hello World", source: .text,
                     text: "A program is a set of instructions a computer can carry out. Compiling turns source code into machine code.",
                     tags: ["basics"], createdAt: now.addingTimeInterval(-7_200)),
            Material(id: id("s_mat_chem"), title: "Chem lab notes", courseId: "it8108",
                     source: .scan,
                     text: "An acid donates a proton and a base accepts one. The pH scale measures hydrogen ion concentration.",
                     pageCount: 4, tags: ["chemistry"], createdAt: now.addingTimeInterval(-86_400)),
        ]
        let session = StudySession(
            id: id("s_sess_1"), subject: "Unix Fundamentals",
            estimatedMinutes: 45,
            scheduledAt: cal.date(bySettingHour: 17, minute: 0, second: 0, of: now) ?? now
        )
        let plan = StudyPlan(
            id: id("s_plan"),
            input: StudyPlanInput(subjects: ["Unix Fundamentals", "Chemistry"], weeklyHours: 5,
                                  intensity: .balanced),
            sessions: [session],
            createdAt: now.addingTimeInterval(-86_400),
            updatedAt: now.addingTimeInterval(-3_600)
        )
        return .init(materials: materials, plan: plan, weeklyGoalHours: 5)
    }

    // MARK: Busy (the default for design review)

    static func busy(now: Date) -> DemoFixtureSet {
        let cal = Calendar.current
        let day = cal.startOfDay(for: now)

        func at(hour: Int, minute: Int = 0, _ daysFromToday: Int = 0) -> Date {
            let base = cal.date(byAdding: .day, value: daysFromToday, to: day) ?? day
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: base) ?? base
        }

        let materials = busyMaterials(now: now)
        let plan = busyPlan(now: now, at: at)
        let decks = [
            makeDeck(id: id("deck_trees"), title: "Trees", materialId: id("mat_trees"),
                     count: 6, now: now, due: 6),
            makeDeck(id: id("deck_chem"), title: "Chemistry", materialId: id("mat_chem_scan"),
                     count: 5, now: now, due: 5),
            makeDeck(id: id("deck_unix"), title: "Unix", materialId: id("mat_unix"),
                     count: 5, now: now, due: 3),
        ]
        let quizzes = busyQuizzes(now: now)
        let notifications = busyNotifications(now: now)
        let groups = busyGroups(now: now, at: at)
        let thread = busyThread(now: now)
        let summaries = busySummaries(now: now)
        let collections = busyCollections(now: now)
        let folders = busyFolders(now: now, at: at)

        return .init(materials: materials, plan: plan, decks: decks, quizzes: quizzes,
                     notifications: notifications, groups: groups, threads: [thread],
                     summaries: summaries, collections: collections, folders: folders,
                     weeklyGoalHours: 6)
    }

    static func busyMaterials(now: Date) -> [Material] {
        [
            Material(id: id("mat_unix"), title: "Unix Fundamentals", courseId: "it8108",
                     source: .pdf,
                     text: "The shell reads a command line and forks a process to run the command. A pipe connects one command's standard output to the next command's standard input. File permissions are read, write and execute for the owner, the group and others. Absolute paths start at the root; relative paths start at the working directory.",
                     pageCount: 14, tags: ["unix", "shell"],
                     createdAt: now.addingTimeInterval(-2 * 86_400), storagePath: "pub_unix"),
            Material(id: id("mat_hello"), title: "Hello World", source: .text,
                     text: "A program is a set of instructions a computer can carry out. Compiling turns source code into machine code that the processor runs directly.",
                     tags: ["basics"], createdAt: now.addingTimeInterval(-86_400)),
            Material(id: id("mat_trees"), title: "Data Structures: Trees", courseId: "it8108",
                     source: .pdf,
                     text: "A binary tree is a node with at most two children. A binary search tree keeps every left descendant smaller than the node and every right descendant larger. In-order traversal of a binary search tree visits keys in sorted order. A balanced tree keeps its height logarithmic in the number of nodes, so search is O(log n).",
                     pageCount: 24, tags: ["data-structures", "trees"],
                     createdAt: now.addingTimeInterval(-5 * 86_400), storagePath: "pub_trees"),
            Material(id: id("mat_chem_scan"), title: "Chem lab notes", courseId: "it8108",
                     source: .scan,
                     text: "An acid donates a proton and a base accepts one. The pH scale measures hydrogen ion concentration from 0 to 14. A neutral solution has a pH of 7 at 25 degrees Celsius. Titration adds a known concentration until the indicator changes colour.",
                     pageCount: 6, tags: ["chemistry"],
                     createdAt: now.addingTimeInterval(-9 * 86_400), storagePath: "pub_chem"),
            Material(id: id("mat_algo"), title: "Intro to Algorithms", source: .link,
                     text: "https://example.edu/cs101/lecture-4-graphs",
                     tags: ["algorithms"],
                     createdAt: now.addingTimeInterval(-11 * 86_400), storagePath: "pub_algo"),
            // The one that FAILED to upload: no `storagePath`, so the row shows its retry state.
            Material(id: id("mat_failed"), title: "Operating Systems: Week 5", source: .pdf,
                     text: "Virtual memory gives each process its own address space. The page table maps virtual pages to physical frames. A page fault happens when a page is not resident.",
                     pageCount: 20, tags: ["operating-systems"],
                     createdAt: now.addingTimeInterval(-13 * 86_400), storagePath: nil),
        ]
    }

    // MARK: Builders

    static func makeDeck(id: String, title: String, materialId: String,
                         count: Int, now: Date, due: Int) -> Deck {
        let cards = (0..<count).map { i in
            Flashcard(
                id: id + "_card_\(i)",
                front: "\(title) card \(i + 1)",
                back: "The answer for card \(i + 1).",
                tags: [title.lowercased()],
                provenance: AIProvenance(materialId: materialId, pageNumbers: [1],
                                         confidence: .high),
                sr: i < due
                    ? SpacedRepetitionState(ease: 2.5, interval: 0, dueAt: now, reps: 0)
                    : SpacedRepetitionState(ease: 2.5, interval: 30,
                                            dueAt: now.addingTimeInterval(86_400 * 10),
                                            reps: 2),
                createdAt: now.addingTimeInterval(-86_400)
            )
        }
        return Deck(id: id, title: title, materialId: materialId, cards: cards,
                    createdAt: now.addingTimeInterval(-86_400), updatedAt: now)
    }

    static func makeQuestions(materialId: String, topic: String) -> [QuizQuestion] {
        (0..<5).map { i in
            QuizQuestion(
                id: "\(materialId)_q_\(i)",
                stem: "Question \(i + 1) about \(topic): which statement is correct?",
                options: ["Correct statement", "Wrong 1", "Wrong 2", "Wrong 3"],
                correctOptionIndex: 0,
                explanation: "The first option is the correct statement from the material.",
                topic: topic,
                provenance: AIProvenance(materialId: materialId, pageNumbers: [1],
                                         confidence: .high)
            )
        }
    }
}

#endif
