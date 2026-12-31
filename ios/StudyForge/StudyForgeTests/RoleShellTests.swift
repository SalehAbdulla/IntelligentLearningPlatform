//
//  RoleShellTests.swift
//  StudyForgeTests
//
//  docs/03 §5 was measured off the design file: the student bar is on seven frames, and DARK_99
//  (tutor home) and DARK_109 (admin home) carry **no tab bar at all** — they navigate through
//  cards. The app shipped the student spine for every role, so a tutor's home was a student's.
//
//  D35 (docs/03 §5, 19 Dec 2026) deliberately reversed the tutor half: the tutor has courses,
//  roster and review jobs that outgrew one dashboard, so the tutor gets a four-tab spine
//  (`tutorTabs`). The ADMIN stays card-based (no tab bar), and the student spine is untouched.
//
//  These tests pin the mapping, so that regression cannot come back quietly and so a new
//  `AppRole` has to make a decision here rather than inherit the student bar by accident.
//

import Testing
@testable import StudyForge

@Suite("Role shells")
struct RoleShellTests {

    @Test("Each role gets the shell it was designed with (D35: tutor is tabbed, admin is cards)")
    func shellsMatchTheDesign() {
        #expect(RoleShell.shell(for: .student) == .studentSpine)
        #expect(RoleShell.shell(for: .tutor) == .tutorTabs)
        #expect(RoleShell.shell(for: .admin) == .adminCards)
    }

    @Test("Exactly one role uses the student's five-tab spine")
    func onlyTheStudentUsesTheBar() {
        // The bug this file exists for was the opposite: EVERY role used it. The tutor's four-tab
        // shell is a different case (`.tutorTabs`), so it does not count as the student spine.
        let usersOfTheSpine = AppRole.allCases.filter {
            RoleShell.shell(for: $0) == .studentSpine
        }
        #expect(usersOfTheSpine == [.student])
    }

    @Test("The admin keeps the card shell and never the student spine")
    func adminStaysCardBased() {
        // D35: only the tutor changed. The admin dashboard is still one stack over cards.
        #expect(RoleShell.shell(for: .admin) == .adminCards)
        #expect(RoleShell.adminCards != .tutorTabs)
        #expect(RoleShell.adminCards != .studentSpine)
    }

    @Test("The student shell does not repeat the bar inside the page")
    func studentHasNoStudyToolsCard() {
        // A card listing Library · Study · Progress ON the student home would be the same
        // duplication the fix removed, in the other direction.
        #expect(RoleShell.studentSpine.studyTools.isEmpty)
    }

    @Test("Card shells keep the three student tools reachable", arguments: [RoleShell.tutorTabs, .adminCards])
    func cardShellsKeepTheStudentTools(_ shell: RoleShell) {
        // Dropping the bar must not take a tutor's own library, progress or companion with it.
        // (The tutor's Studio tab still carries the study-tools card under its tab bar.)
        #expect(shell.studyTools == [.library, .study, .progress])
    }

    @Test("Every study tool stands in for a real tab", arguments: StudyTool.allCases)
    func toolsMapToTabs(_ tool: StudyTool) {
        #expect([SFTab.library, .study, .progress].contains(tool.tab))
        #expect(!tool.title.isEmpty)
        // A missing catalogue entry resolves to the key itself, e.g. "session.tab.library".
        #expect(!tool.title.contains("."), "'\(tool.title)' looks like a raw localisation key")
        #expect(!tool.systemImage.isEmpty)
    }
}
