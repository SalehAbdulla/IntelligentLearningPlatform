//
//  StaffAnnouncementFlowTests.swift
//  StudyForgeTests
//
//  F14-g end-to-end: a staff member sends a notification between users, with nothing faked in
//  between. The tutor's composer writes to the shared on-disk staff-announcement feed, and the
//  student app folds it into their inbox on load. Uses the real AppContainer.demoOfflineStaff
//  tutor container and a student container built the way -seedDemo builds one, both pointing at
//  the same temp-directory FileStaffAnnouncementStore.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Staff announcement flow — tutor/admin -> student (F14-g end-to-end)")
@MainActor
struct StaffAnnouncementFlowTests {

    private func tempDir() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("sf-staff-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// A student container built the way `-seedDemo` builds one.
    private func studentContainer(staff: any StaffAnnouncementStore) -> AppContainer {
        AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedIn(.demo(role: .student)), latency: .zero),
            profile: MockProfileService(latency: .zero, seededProfile: .preview),
            materials: InMemoryMaterialStore(seededWith: Material.samples),
            studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
            notifications: InMemoryNotificationStore(),
            staffAnnouncements: staff
        )
    }

    /// The inbox the student's bell opens — wired from the container as the view does.
    private func inbox(_ container: AppContainer) -> NotificationsInboxViewModel {
        NotificationsInboxViewModel(
            store: container.notifications,
            plans: container.studyPlans,
            sharedBadge: container.notificationBadge,
            quizzes: container.quizzes,
            groups: container.groups,
            materials: container.materials,
            decks: container.decks,
            staffAnnouncements: container.staffAnnouncements,
            recipient: container.session
        )
    }

    /// The composer the tutor's Profile row opens.
    private func composer(_ container: AppContainer) -> StaffAnnouncementComposerViewModel {
        StaffAnnouncementComposerViewModel(
            store: container.staffAnnouncements,
            directory: container.adminDirectory,
            groupStore: container.groups,
            senderRole: container.session?.role ?? .tutor,
            senderName: container.session?.displayName ?? ""
        )
    }

    @Test("Tutor -> a specific user (the demo student): the student's inbox gets it")
    func tutorSendsToSpecificUser() async {
        let shared = FileStaffAnnouncementStore(directory: tempDir())
        let tutor = AppContainer.demoOfflineStaff(.tutorBusy, staffAnnouncements: shared)
        let student = studentContainer(staff: shared)

        let tutorComposer = composer(tutor)
        await tutorComposer.load()
        #expect(tutorComposer.audienceOptions.contains { $0.key == "user:\(UserSession.preview.email)" })

        tutorComposer.selectedAudience = .user(uid: UserSession.preview.id, name: UserSession.preview.displayName, email: UserSession.preview.email)
        tutorComposer.title = "Revision clinic on Thursday"
        tutorComposer.message = "Drop in at 4pm if you want help planning your week."
        tutorComposer.target = .plan
        await tutorComposer.send()

        let studentInbox = inbox(student)
        await studentInbox.load()

        let row = studentInbox.notifications.first { $0.title == "Revision clinic on Thursday" }
        #expect(row != nil, "the announcement addressed to the student did not reach their inbox")
        #expect(row?.kind == .system)
        #expect(row?.target == .plan)
        #expect(row?.body.hasPrefix("Drop in at 4pm if you want help planning your week.") == true)
        #expect(row?.body.contains("from") == true)
        #expect(row?.id.hasPrefix("staff-") == true)
        #expect(student.notificationBadge.unread == studentInbox.unreadCount)
    }

    @Test("Tutor -> a role (Students): the demo student receives it, and it survives a fresh launch")
    func tutorSendsToRoleAndSurvivesRelaunch() async {
        let dir = tempDir()
        let tutor = AppContainer.demoOfflineStaff(.tutorBusy, staffAnnouncements: FileStaffAnnouncementStore(directory: dir))
        let compose = composer(tutor)
        await compose.load()
        #expect(compose.audienceOptions.contains { $0.key == "role:student" })
        compose.selectedAudience = .role(.student)
        compose.title = "New material in Week 3"
        compose.message = "Chapter 5 has been added to the library."
        await compose.send()

        let first = inbox(studentContainer(staff: FileStaffAnnouncementStore(directory: dir)))
        await first.load()
        #expect(first.notifications.contains { $0.title == "New material in Week 3" })

        // A brand-new student container on the same directory (a relaunch) still sees it, once.
        let relaunch = inbox(studentContainer(staff: FileStaffAnnouncementStore(directory: dir)))
        await relaunch.load()
        #expect(relaunch.notifications.filter { $0.title == "New material in Week 3" }.count == 1,
                "re-opening must not duplicate the announcement")
    }

    @Test("Admin -> Everyone: the student receives it; an admin-only message is not for them")
    func adminSendsToEveryoneAndOnlyTheAudienceGetsIt() async {
        let shared = FileStaffAnnouncementStore(directory: tempDir())
        let admin = AppContainer.demoOfflineStaff(.adminBusy, staffAnnouncements: shared)
        let student = studentContainer(staff: shared)

        let compose = composer(admin)
        await compose.load()
        #expect(compose.audienceOptions.contains { $0.key == "everyone" })
        #expect(compose.audienceOptions.contains { $0.key == "role:admin" })

        compose.selectedAudience = .everyone
        compose.title = "Maintenance tonight"
        compose.message = "The AI features are paused from 11pm to 11:30pm."
        await compose.send()

        compose.selectedAudience = .role(.admin)
        compose.title = "Admins only: audit due"
        compose.message = "Please review the moderation queue."
        await compose.send()

        let inbox = inbox(student)
        await inbox.load()
        #expect(inbox.notifications.contains { $0.title == "Maintenance tonight" })
        #expect(!inbox.notifications.contains { $0.title == "Admins only: audit due" },
                "an admin-only announcement must not appear in a student's inbox")
    }

    @Test("A user-only message does not reach another student")
    func otherUserDoesNotSeeIt() async {
        let shared = FileStaffAnnouncementStore(directory: tempDir())
        let tutor = AppContainer.demoOfflineStaff(.tutorBusy, staffAnnouncements: shared)
        let compose = composer(tutor)
        await compose.load()
        compose.selectedAudience = .user(uid: UserSession.preview.id, name: UserSession.preview.displayName, email: UserSession.preview.email)
        compose.title = "Only for Saleh"
        compose.message = "Please book a slot."
        await compose.send()

        let other = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(
                initialState: .signedIn(UserSession(
                    id: "uid_other_student",
                    displayName: "Noor",
                    role: .student,
                    plan: .free,
                    groupIds: [],
                    email: "noor@studyforge.test",
                    isEmailVerified: true
                )),
                latency: .zero
            ),
            profile: MockProfileService(latency: .zero, seededProfile: .preview),
            notifications: InMemoryNotificationStore(),
            staffAnnouncements: shared
        )
        let otherInbox = inbox(other)
        await otherInbox.load()
        #expect(!otherInbox.notifications.contains { $0.title == "Only for Saleh" })
    }

    @Test("The composer refuses to send without an audience, title and message")
    func composerBlocksIncompleteSends() async {
        let shared = FileStaffAnnouncementStore(directory: tempDir())
        let tutor = AppContainer.demoOfflineStaff(.tutorBusy, staffAnnouncements: shared)
        let compose = composer(tutor)
        await compose.load()

        await compose.send()
        #expect(!compose.canSend)

        compose.selectedAudience = .role(.student)
        await compose.send()
        #expect(!compose.canSend)

        let student = inbox(studentContainer(staff: shared))
        await student.load()
        #expect(!student.notifications.contains { $0.id.hasPrefix("staff-") })
    }

    @Test("Tutor -> the demo ADMIN (picked as a user row): the admin's inbox gets it (was lost by a fake uid)")
    func tutorToDemoAdminUserArrives() async {
        let shared = FileStaffAnnouncementStore(directory: tempDir())
        let tutor = AppContainer.demoOfflineStaff(.tutorBusy, staffAnnouncements: shared)
        let admin = AppContainer.demoOfflineStaff(.adminBusy, staffAnnouncements: shared)

        // The roster row for the admin seeded account must carry the demo admin session's uid.
        let adminAccount = DemoAccounts.all.first { $0.email == "admin@studyforge.test" }!
        let adminUid = DemoAccounts.sessionUid(for: adminAccount)
        #expect(adminUid == admin.session?.id)
        let roster = (try? await tutor.adminDirectory.users()) ?? []
        #expect(roster.contains { $0.id == adminUid && $0.email == "admin@studyforge.test" })

        let compose = composer(tutor)
        await compose.load()
        let adminRow = compose.userOptions.first { $0.title == adminAccount.displayName }
        #expect(adminRow != nil)

        compose.selectedAudience = adminRow
        compose.title = "Please check the queue"
        compose.message = "Three reports came in overnight."
        await compose.send()

        let adminInbox = inbox(admin)
        await adminInbox.load()
        #expect(adminInbox.notifications.contains { $0.title == "Please check the queue" },
                "the admin did not receive the tutor's notification")
    }
}