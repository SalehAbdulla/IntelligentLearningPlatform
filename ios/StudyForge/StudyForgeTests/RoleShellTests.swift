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

    @Test("Each role gets the shell it was designed with (admin is back on the five-tab spine)")
    func shellsMatchTheDesign() {
        #expect(RoleShell.shell(for: .student) == .studentSpine)
        #expect(RoleShell.shell(for: .tutor) == .tutorTabs)
        // Reversed 31 Dec 2026: the admin gets the five-tab spine again, with the admin
        // dashboard as its Home tab — Shahad's F12 screens are built to sit under the bar.
        #expect(RoleShell.shell(for: .admin) == .studentSpine)
    }

    @Test("Students and admins share the five-tab spine; the tutor has its own tabs")
    func whoUsesTheSpine() {
        // The bug this file was written for was the opposite: EVERY role used the student spine
        // with no decision. Now the decision is explicit: student + admin → spine, tutor → tabs.
        let usersOfTheSpine = AppRole.allCases.filter {
            RoleShell.shell(for: $0) == .studentSpine
        }
        #expect(usersOfTheSpine == [.student, .admin])
        let usersOfTutorTabs = AppRole.allCases.filter { RoleShell.shell(for: $0) == .tutorTabs }
        #expect(usersOfTutorTabs == [.tutor])
    }

    @Test("The admin card shell still exists as a type, but no role maps to it")
    func noRoleMapsToAdminCards() {
        let usersOfAdminCards = AppRole.allCases.filter {
            RoleShell.shell(for: $0) == .adminCards
        }
        #expect(usersOfAdminCards.isEmpty)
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
