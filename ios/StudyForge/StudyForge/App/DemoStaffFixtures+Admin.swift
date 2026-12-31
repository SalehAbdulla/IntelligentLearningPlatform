//
//  DemoStaffFixtures+Admin.swift
//  StudyForge
//
//  The Administration demo profiles.
//    Busy  — 128 accounts, 47 active this week, 6 at risk, AI 9/15, moderation queue 4.
//    Edge  — 10,482 accounts (separator formatting), the AI quota reached (15/15), 0 at risk and
//            0 queued (so the hero shows its calm all-clear state), 99+ moderation items not needed.
//

import Foundation

#if DEBUG
extension DemoStaffFixtures {

    // MARK: Admin · Busy

    static func adminBusy(now: Date) -> DemoStaffFixtureSet {
        let accounts = accounts(count: 128, active: 47, atRisk: 6, now: now)
        return .init(accounts: accounts,
                     reports: reports(count: 4, now: now),
                     aiUsedToday: 9,
                     libraryCount: 412, summaryCount: 238, flashcardCount: 1_906,
                     quizCount: 164, groupCount: 23)
    }

    // MARK: Admin · Edge

    static func adminEdge(now: Date) -> DemoStaffFixtureSet {
        // 10,482 accounts; ALL active, none at risk, nothing queued; the AI quota at its ceiling.
        let accounts = accounts(count: 10_482, active: 10_482, atRisk: 0, now: now)
        return .init(accounts: accounts, reports: [], aiUsedToday: 15)
    }

    // MARK: Builders

    /// `count` accounts of which `active` signed in within the week and `atRisk` are flagged.
    ///
    /// A student is at risk when they have not signed in for a fortnight OR their mastery is under
    /// half (`PlatformUser.isAtRisk`), so the fixture builds the two groups that way: the first
    /// `atRisk` students have mastery 30 and a month-old login; the rest are active and above 50.
    static func accounts(count: Int, active: Int, atRisk: Int, now: Date) -> [PlatformUser] {
        (0..<count).map { i in
            let isRisk = i < atRisk
            let isActive = !isRisk && i < atRisk + active
            return PlatformUser(
                id: "demo_user_\(i)",
                displayName: "User \(i + 1)",
                email: "user\(i + 1)@studyforge.test",
                role: .student,
                status: .active,
                masteryPercent: isRisk ? 30 : 70,
                joinedAt: now.addingTimeInterval(-Double(30 + (i % 200)) * 86_400),
                // Exactly the three groups: at-risk (mastery 30, a month idle), active this week
                // (logged in 0–5 days ago), and the rest 10 days ago — the last group is the one
                // that is NEITHER active this week nor at risk (isAtRisk is "inactive for a
                // fortnight OR mastery under half"), so the counts come out as asked.
                lastLoginAt: isRisk ? now.addingTimeInterval(-40 * 86_400)
                                    : (isActive ? now.addingTimeInterval(-Double(i % 6) * 86_400)
                                                : now.addingTimeInterval(-10 * 86_400))
            )
        }
    }

    // MARK: Usage seeds — the five counts as light stubs

    /// `count` placeholder materials for the "Platform usage" row. Text is empty by design: the
    /// dashboard only counts them, and 412 real documents would make the demo slow to load.
    static func usageMaterials(_ count: Int) -> [Material] {
        (0..<count).map { Material(id: "demo_usage_mat_\($0)", title: "Item \($0 + 1)",
                                   source: .text, text: "") }
    }

    static func usageSummaries(_ count: Int) -> [Summary] {
        let provenance = AIProvenance(materialId: "demo_usage_mat_0", pageNumbers: [1], confidence: .high)
        return (0..<count).map { i in
            Summary(id: "demo_usage_sum_\(i)", title: "Summary \(i + 1)", length: .short,
                    style: .bullets, language: .english, tldr: "", keyPoints: [], glossary: [],
                    provenance: provenance, tier: .onDevice)
        }
    }

    static func usageDecks(_ count: Int) -> [Deck] {
        (0..<count).map { Deck(id: "demo_usage_deck_\($0)", title: "Deck \($0 + 1)") }
    }

    static func usageQuizzes(_ count: Int) -> [Quiz] {
        (0..<count).map { i in
            Quiz(id: "demo_usage_quiz_\(i)", title: "Quiz \(i + 1)",
                 questionType: .multipleChoice, questions: [])
        }
    }

    static func usageGroups(_ count: Int) -> [StudyGroup] {
        (0..<count).map { StudyGroup(id: "demo_usage_group_\($0)", name: "Group \($0 + 1)",
                                     inviteCode: "DEMO\(String(format: "%02d", $0 % 100))") }
    }

    static func reports(count: Int, now: Date) -> [ContentReport] {
        (0..<count).map { i in
            ContentReport(id: "demo_report_\(i)",
                          kind: [.summary, .deck, .quiz, .comment][i % 4],
                          contentTitle: "Reported item \(i + 1)",
                          contentPreview: "A short excerpt of the reported content.",
                          reporterName: "Student \(i + 1)",
                          reason: [.spam, .misinformation, .copyright][i % 3],
                          reportedAt: now.addingTimeInterval(-Double(i + 1) * 3_600))
        }
    }
}
#endif
