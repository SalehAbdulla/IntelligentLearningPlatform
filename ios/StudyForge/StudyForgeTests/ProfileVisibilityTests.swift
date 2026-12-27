//
//  ProfileVisibilityTests.swift
//  StudyForgeTests
//
//  D36 — the tutor is an approved provider, not a customer: the Profile shows the plan chip and
//  the Subscription row for a STUDENT only, never for a tutor or an admin. Notifications and
//  Settings stay for every role; the Teaching card is staff-only.
//

import Testing
@testable import StudyForge

@Suite("Profile visibility by role (D36)")
struct ProfileVisibilityTests {

    @Test("A student sees the plan chip and the Subscription row")
    func studentSeesPlan() {
        #expect(ProfileVisibility.showsPlanChip(for: .student))
        #expect(ProfileVisibility.showsSubscriptionRow(for: .student))
    }

    @Test("A tutor sees neither the plan chip nor the Subscription row", arguments: [AppRole.tutor])
    func tutorSeesNoPlan(_ role: AppRole) {
        #expect(!ProfileVisibility.showsPlanChip(for: role))
        #expect(!ProfileVisibility.showsSubscriptionRow(for: role))
    }

    @Test("An admin sees neither the plan chip nor the Subscription row")
    func adminSeesNoPlan() {
        #expect(!ProfileVisibility.showsPlanChip(for: .admin))
        #expect(!ProfileVisibility.showsSubscriptionRow(for: .admin))
    }

    @Test("Notifications and Settings are shown for every role, and no session means no plan either")
    func everyRoleKeepsNotificationsAndSettings() {
        for role in AppRole.allCases {
            #expect(ProfileVisibility.showsNotificationsRow(for: role))
            #expect(ProfileVisibility.showsSettingsRow(for: role))
        }
        #expect(!ProfileVisibility.showsPlanChip(for: nil))
        #expect(!ProfileVisibility.showsSubscriptionRow(for: nil))
    }

    @Test("Only staff get the Teaching card")
    func teachingCardIsStaffOnly() {
        #expect(!ProfileVisibility.showsTeachingCard(for: .student))
        #expect(ProfileVisibility.showsTeachingCard(for: .tutor))
        #expect(ProfileVisibility.showsTeachingCard(for: .admin))
    }

    @Test("D37 — the Plan row in 'Your Access' is a student's; tutor and admin see none")
    func planRowIsStudentOnly() {
        #expect(ProfileVisibility.showsPlanRow(for: .student))
        #expect(!ProfileVisibility.showsPlanRow(for: .tutor))
        #expect(!ProfileVisibility.showsPlanRow(for: .admin))
        #expect(!ProfileVisibility.showsPlanRow(for: nil))
        // The rule agrees with the chip and the Subscription row for every role.
        for role in AppRole.allCases {
            #expect(ProfileVisibility.showsPlanRow(for: role)
                    == ProfileVisibility.showsPlanChip(for: role))
        }
    }

    @Test("The demo tutor and admin sessions are staff accounts on the free plan")
    func demoStaffSessions() {
        let tutor = UserSession.demo(role: .tutor)
        let admin = UserSession.demo(role: .admin)
        #expect(tutor.plan == .free)
        #expect(admin.plan == .free)
        #expect(tutor.email.hasSuffix("@polytechnic.bh") && !tutor.email.contains("student"))
        #expect(admin.email == "admin@polytechnic.bh")
    }

    @Test("F02-g — Recently deleted is a student's row, reached from Profile")
    func recentlyDeletedRowIsStudentOnly() {
        #expect(ProfileVisibility.showsRecentlyDeletedRow(for: .student))
        #expect(!ProfileVisibility.showsRecentlyDeletedRow(for: .tutor))
        #expect(!ProfileVisibility.showsRecentlyDeletedRow(for: .admin))
        #expect(!ProfileVisibility.showsRecentlyDeletedRow(for: nil))
    }
}
