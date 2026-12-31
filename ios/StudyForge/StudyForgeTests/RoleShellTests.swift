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

    @Test("Each role gets its own shell (D35: tutor tabs; admin's own bar, not the student spine)")
    func shellsMatchTheDesign() {
        #expect(RoleShell.shell(for: .student) == .studentSpine)
        #expect(RoleShell.shell(for: .tutor) == .tutorTabs)
        // 31 Dec 2026: the admin gets a bar of its OWN (`AdminTab`: Dashboard · Users ·
        // Moderation · Broadcast · Profile) rather than the student spine.
        #expect(RoleShell.shell(for: .admin) == .adminTabs)
    }

    @Test("Only the student gets the student spine; the admin does not")
    func onlyTheStudentUsesTheStudentBar() {
        // The bug this file was written for was the opposite: EVERY role used the student spine
        // with no decision. Now the decision is explicit: student → spine; tutor → tutorTabs;
        // admin → adminTabs.
        let usersOfTheSpine = AppRole.allCases.filter {
            RoleShell.shell(for: $0) == .studentSpine
        }
        #expect(usersOfTheSpine == [.student])
        let usersOfAdminTabs = AppRole.allCases.filter { RoleShell.shell(for: $0) == .adminTabs }
        #expect(usersOfAdminTabs == [.admin])
        let usersOfTutorTabs = AppRole.allCases.filter { RoleShell.shell(for: $0) == .tutorTabs }
        #expect(usersOfTutorTabs == [.tutor])
    }

    @Test("The admin bar is its own tabs, distinct from the student spine and the tutor tabs")
    func adminTabsAreTheirOwn() {
        #expect(RoleShell.adminTabs != .tutorTabs)
        #expect(RoleShell.adminTabs != .studentSpine)
        #expect(Set(AdminTab.allCases.map(\.id)).count == AdminTab.allCases.count)
        #expect(AdminTab.regularTabs.count == 4, "the bar draws four tabs around the centre")
        #expect(AdminTab.centreTab == .profile)
        #expect(AdminTab.regularTabs.contains(AdminTab.profile) == false,
                "the centre tab is drawn in the circle, not in the pill")
        #expect(AdminTab.allCases.filter(\.isCentre) == [.profile])
    }

    @Test("The student shell does not repeat the bar inside the page")
    func studentHasNoStudyToolsCard() {
        // A card listing Library · Study · Progress ON the student home would be the same
        // duplication the fix removed, in the other direction.
        #expect(RoleShell.studentSpine.studyTools.isEmpty)
    }

    @Test("The admin bar carries no study-tools card either — it is not a student shell")
    func adminHasNoStudyToolsCard() {
        #expect(RoleShell.adminTabs.studyTools.isEmpty)
    }

    @Test("The tutor shell keeps the three student tools reachable")
    func tutorShellKeepsTheStudentTools() {
        // Dropping the bar must not take a tutor's own library, progress or companion with it.
        // (The tutor's Studio tab still carries the study-tools card under its tab bar.)
        #expect(RoleShell.tutorTabs.studyTools == [.library, .study, .progress])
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
