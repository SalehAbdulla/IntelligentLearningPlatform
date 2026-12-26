//
//  StaffAnnouncementTests.swift
//  StudyForgeTests
//
//  F14-g — staff send a notification to a user, a group, a role or everyone; the recipient's app
//  folds the ones addressed to them into their own inbox. These pin the audience rule, the tutor's
//  remit, the composer's validation, and the fold-into-inbox delivery.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Staff announcements (F14-g)")
@MainActor
struct StaffAnnouncementTests {

    private static let student = UserSession(
        id: "uid_s1", displayName: "Saleh", role: .student, plan: .free,
        groupIds: ["grp_a"], email: "s@x.test", isEmailVerified: true
    )
    private static let otherStudent = UserSession(
        id: "uid_s2", displayName: "Noor", role: .student, plan: .free,
        groupIds: ["grp_b"], email: "n@x.test", isEmailVerified: true
    )
    private static let tutor = UserSession.demo(role: .tutor)
    private static let admin = UserSession.demo(role: .admin)

    // MARK: Audience rule

    @Test("A user audience matches only that uid")
    func userAudienceMatchesOnlyThatUid() {
        let audience = StaffAudience.user(uid: "uid_s1", name: "Saleh", email: "s1@x.test")
        #expect(audience.matches(recipient: Self.student, recipientGroupIds: Self.student.groupIds))
        #expect(!audience.matches(recipient: Self.otherStudent, recipientGroupIds: Self.otherStudent.groupIds))
    }

    @Test("A user audience also matches on the email — the seeded roster's uid may differ from the session")
    func userAudienceMatchesByEmailWhenUidsDiffer() {
        // The directory row a sender picked carries an email (and possibly a placeholder uid);
        // the live session's id is the real Firebase auth uid. The email is what links them.
        let audience = StaffAudience.user(uid: "some_other_uid", name: "Saleh", email: Self.student.email)
        #expect(audience.matches(recipient: Self.student, recipientGroupIds: Self.student.groupIds))
        #expect(!audience.matches(recipient: Self.otherStudent, recipientGroupIds: Self.otherStudent.groupIds))

        // Case-insensitive on the address.
        let upper = StaffAudience.user(uid: "x", name: "Saleh", email: Self.student.email.uppercased())
        #expect(upper.matches(recipient: Self.student, recipientGroupIds: []))
    }

    @Test("A group audience matches its members, not outsiders")
    func groupAudienceMatchesMembers() {
        let audience = StaffAudience.group(id: "grp_a", name: "Group A")
        #expect(audience.matches(recipient: Self.student, recipientGroupIds: Self.student.groupIds))
        #expect(!audience.matches(recipient: Self.otherStudent, recipientGroupIds: Self.otherStudent.groupIds))
    }

    @Test("A role audience matches that role only, and everyone matches all")
    func roleAndEveryone() {
        let students = StaffAudience.role(.student)
        #expect(students.matches(recipient: Self.student, recipientGroupIds: []))
        #expect(!students.matches(recipient: Self.tutor, recipientGroupIds: []))
        #expect(StaffAudience.everyone.matches(recipient: Self.admin, recipientGroupIds: []))
    }

    // MARK: Tutor remit

    @Test("A tutor may not address admins or everyone; an admin may")
    func tutorRemit() {
        #expect(!StaffAudience.everyone.isAllowed(for: .tutor))
        #expect(!StaffAudience.role(.admin).isAllowed(for: .tutor))
        #expect(StaffAudience.role(.student).isAllowed(for: .tutor))
        #expect(StaffAudience.group(id: "g", name: "G").isAllowed(for: .tutor))
        #expect(StaffAudience.user(uid: "u", name: "U", email: "").isAllowed(for: .tutor))
        #expect(StaffAudience.everyone.isAllowed(for: .admin))
        #expect(StaffAudience.role(.admin).isAllowed(for: .admin))
        #expect(!StaffAudience.everyone.isAllowed(for: .student))
    }

    @Test("A role audience is plural — Students, Tutors, Admins (you send to many)")
    func roleAudienceTitlesArePlural() {
        #expect(StaffAudience.role(.student).title == "Students")
        #expect(StaffAudience.role(.tutor).title == "Tutors")
        #expect(StaffAudience.role(.admin).title == "Admins")
        #expect(AppRole.student.pluralDisplayName == L10n.sessionRoleStudents.string)
        #expect(AppRole.tutor.pluralDisplayName == L10n.sessionRoleTutors.string)
        #expect(AppRole.admin.pluralDisplayName == L10n.sessionRoleAdmins.string)
    }

    // MARK: Delivery

    @Test("Only announcements addressed to the recipient fold into their inbox, idempotently")
    func foldsOnlyMatchingAndIsIdempotent() async {
        let mine = StaffAnnouncement(
            id: "a1", audience: .role(.student), title: "Clinic", message: "Thursday 4pm",
            target: .plan, senderName: "Dr. A"
        )
        let theirs = StaffAnnouncement(
            id: "a2", audience: .user(uid: "uid_s2", name: "Noor", email: "s2@x.test"), title: "For Noor", message: "Hi",
            senderName: "Dr. A"
        )
        let staff = InMemoryStaffAnnouncementStore(seededWith: [mine, theirs])
        let inboxStore = InMemoryNotificationStore()

        let inbox = NotificationsInboxViewModel(
            store: inboxStore,
            plans: InMemoryStudyPlanStore(),
            staffAnnouncements: staff,
            recipient: Self.student
        )
        await inbox.load()
        await inbox.load()   // second open must not duplicate

        let rows = inbox.notifications
        #expect(rows.count == 1)
        #expect(rows.first?.id == "staff-a1")
        #expect(rows.first?.title == "Clinic")
        #expect(rows.first?.kind == .system)
        #expect(rows.first?.target == .plan)
    }

    // MARK: Composer

    @Test("The composer cannot send until audience, title and message are there")
    func composerValidation() async {
        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: InMemoryAdminDirectoryStore(),
            groupStore: InMemoryGroupStore(),
            senderRole: .admin,
            senderName: "Admin"
        )
        #expect(!vm.canSend)
        #expect(vm.stillNeeded == L10n.staffNeedAudience.string)

        vm.selectedAudience = .everyone
        #expect(vm.stillNeeded == L10n.staffNeedTitle.string)

        vm.title = "Hello"
        #expect(vm.stillNeeded == L10n.staffNeedMessage.string)

        vm.message = "World"
        #expect(vm.canSend)
        #expect(vm.stillNeeded == nil)
    }

    @Test("Sending stores the announcement and clears the form")
    func composerSends() async {
        let store = InMemoryStaffAnnouncementStore()
        let vm = StaffAnnouncementComposerViewModel(
            store: store,
            directory: InMemoryAdminDirectoryStore(),
            groupStore: InMemoryGroupStore(),
            senderRole: .admin,
            senderName: "Admin"
        )
        vm.selectedAudience = .role(.student)
        vm.title = "  Clinic  "
        vm.message = "  Thursday  "
        await vm.send()

        let stored = try? await store.all()
        #expect(stored?.count == 1)
        #expect(stored?.first?.title == "Clinic")
        #expect(stored?.first?.target == nil)
        #expect(vm.canSend == false)
        #expect(vm.sentConfirmation != nil)
    }

    @Test("The message is capped at 300 characters with a live counter that decrements")
    func messageLimitAndCounter() {
        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: InMemoryAdminDirectoryStore(),
            groupStore: InMemoryGroupStore(),
            senderRole: .admin,
            senderName: "Admin"
        )
        #expect(StaffAnnouncementComposerViewModel.messageLimit == 300)
        #expect(vm.messageRemaining == 300)
        #expect(vm.messageCounter == "0/300")

        vm.message = String(repeating: "a", count: 300)
        #expect(vm.messageRemaining == 0)
        #expect(vm.messageCounter == "300/300")

        vm.message = "Hi"
        #expect(vm.messageRemaining == 298)
        #expect(vm.messageCounter == "2/300")

        // Typing past the limit (paste, dictation) is trimmed to 300 — never longer.
        vm.message = String(repeating: "b", count: 450)
        #expect(vm.message.count == 300)
        #expect(vm.messageRemaining == 0)
    }

    @Test("The send confirmation names who it is for, the title and the message")
    func confirmCopyShowsWhatWillBeSent() {
        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: InMemoryAdminDirectoryStore(),
            groupStore: InMemoryGroupStore(),
            senderRole: .admin,
            senderName: "Admin"
        )
        vm.selectedAudience = .role(.student)
        vm.title = "Clinic"
        vm.message = "Thursday 4pm"

        #expect(vm.confirmTitle == L10n.staffConfirmTitleFor.string("Students"))
        #expect(vm.confirmMessage.contains("Students"))
        #expect(vm.confirmMessage.contains("Clinic"))
        #expect(vm.confirmMessage.contains("Thursday 4pm"))
        #expect(vm.confirmActionTitle == L10n.staffSendButton.string)
    }

    @Test("A sent announcement's inbox row carries the sender")
    func inboxRowNamesTheSender() {
        let announcement = StaffAnnouncement(
            audience: .role(.student), title: "Clinic", message: "Thursday 4pm", senderName: "Dr Ali Hassan"
        )
        let row = announcement.notification
        #expect(row.title == "Clinic")
        #expect(row.body.hasPrefix("Thursday 4pm"))
        #expect(row.body.contains("Dr Ali Hassan"))
    }

    @Test("A tutor's picker cannot offer everyone or admins")
    func tutorPicker() async {
        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: InMemoryAdminDirectoryStore(),
            groupStore: InMemoryGroupStore(),
            senderRole: .tutor,
            senderName: "Tutor"
        )
        await vm.load()
        let keys = vm.audienceOptions.map(\.key)
        #expect(!keys.contains("everyone"))
        #expect(!keys.contains("role:admin"))
        #expect(keys.contains("role:student"))
    }

    @Test("The tutor demo roster includes the demo student, so a specific-user send can reach them")
    func tutorDemoRosterIncludesDemoStudent() async {
        let set = DemoStaffFixtures.set(for: .tutorBusy)
        #expect(set.accounts.contains { $0.id == UserSession.preview.id })
        #expect(set.accounts.contains { $0.displayName == UserSession.preview.displayName })

        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: InMemoryAdminDirectoryStore(seededWith: set.accounts),
            groupStore: InMemoryGroupStore(),
            senderRole: .tutor,
            senderName: "Tutor"
        )
        await vm.load()
        let names = vm.audienceOptions.map(\.title)
        #expect(names.contains(UserSession.preview.displayName))
        let demoStudentAudience = StaffAudience.user(uid: UserSession.preview.id, name: "Saleh", email: "")
        #expect(demoStudentAudience.matches(recipient: UserSession.demo(role: .student), recipientGroupIds: []))
    }

    @Test("Only staff see the send row on Profile")
    func profileVisibilityRule() {
        #expect(ProfileVisibility.canSendNotifications(for: .tutor))
        #expect(ProfileVisibility.canSendNotifications(for: .admin))
        #expect(!ProfileVisibility.canSendNotifications(for: .student))
        #expect(!ProfileVisibility.canSendNotifications(for: nil))
    }

    @Test("Searching for a specific user narrows the list by name or email")
    func userSearchFiltersByNameOrEmail() async {
        let directory = InMemoryAdminDirectoryStore(seededWith: [
            PlatformUser(id: "u1", displayName: "Saleh Abdulla", email: "saleh@x.test", role: .student),
            PlatformUser(id: "u2", displayName: "Noor Hassan", email: "noor@x.test", role: .student),
            PlatformUser(id: "u3", displayName: "Ali Karim", email: "ali.karim@polytechnic.bh", role: .tutor),
        ])
        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: directory,
            groupStore: InMemoryGroupStore(),
            senderRole: .tutor,
            senderName: "Tutor"
        )
        await vm.load()

        // Empty query: every roster user the tutor may address.
        #expect(vm.userOptions.count == 3)

        // By name (case-insensitive).
        vm.userQuery = "saleh"
        #expect(vm.userOptions.map(\.title) == ["Saleh Abdulla"])

        // By email.
        vm.userQuery = "polytechnic"
        #expect(vm.userOptions.map(\.title) == ["Ali Karim"])

        // No match.
        vm.userQuery = "zzz"
        #expect(vm.userOptions.isEmpty)

        // Clearing restores the full list.
        vm.userQuery = "   "
        #expect(vm.userOptions.count == 3)
    }

    @Test("Typing an address like 'student@' matches the seeded student; typing narrows per character")
    func tokenSearchFindsSeededStudentAndNarrowsPerKeystroke() async {
        let tutor = AppContainer.demoOfflineStaff(.tutorBusy)
        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: tutor.adminDirectory,
            groupStore: tutor.groups,
            senderRole: .tutor,
            senderName: "Tutor"
        )
        await vm.load()

        let all = vm.userOptions.map(\.title)
        #expect(all.contains("Saleh Abdulla"), "the seeded student is in the tutor's roster")

        // The exact bug: `student@` found nothing when the addresses were `studentN@…`.
        vm.userQuery = "student@"
        let studentTyped = vm.userOptions.map(\.title)
        #expect(studentTyped.contains("Saleh Abdulla"), "'student@' must find student@studyforge.test")
        #expect(!studentTyped.isEmpty)

        // Narrower each keystroke: "st" is broad, "student@studyforge" is the seeded student.
        vm.userQuery = "st"
        let twoChars = vm.userOptions.count
        vm.userQuery = "student@studyforge.test"
        let exact = vm.userOptions.map(\.title)
        #expect(exact.contains("Saleh Abdulla"))
        #expect(twoChars >= exact.count)

        // A name-token search still works (firstName + surname order does not matter).
        vm.userQuery = "abdulla saleh"
        #expect(vm.userOptions.contains { $0.title == "Saleh Abdulla" })
    }

    @Test("The seeded directory roster gives the composer non-zero counts (was 'Students 0 people')")
    func seededDirectoryAccountsGiveNonZeroCounts() async {
        let accounts = DemoStaffFixtures.seededDirectoryAccounts()
        // The four seeded demo accounts + students; includes the student@ address and students.
        #expect(accounts.contains { $0.email == "student@studyforge.test" && $0.role == .student })
        #expect(accounts.contains { $0.email == "tutor@studyforge.test" && $0.role == .tutor })

        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: InMemoryAdminDirectoryStore(seededWith: accounts),
            groupStore: InMemoryGroupStore(),
            senderRole: .tutor,
            senderName: "Tutor"
        )
        await vm.load()
        #expect(vm.recipientCount(for: .role(.student)) > 0)
        #expect(vm.recipientCount(for: .role(.tutor)) > 0)
        // And the search finds them.
        vm.userQuery = "student@"
        #expect(vm.userOptions.contains { $0.title == "Saleh Abdulla" })
    }

    @Test("Choosing an audience can be undone: tapping the chosen row again un-chooses it")
    func toggleAudienceSelection() async {
        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: InMemoryAdminDirectoryStore(),
            groupStore: InMemoryGroupStore(),
            senderRole: .admin,
            senderName: "Admin"
        )
        vm.toggle(.role(.student))
        #expect(vm.selectedAudience?.key == "role:student")

        // Same row again → cleared (you can change your mind).
        vm.toggle(.role(.student))
        #expect(vm.selectedAudience == nil)

        // Choosing a different row replaces the choice.
        vm.toggle(.role(.student))
        vm.toggle(.everyone)
        #expect(vm.selectedAudience?.key == "everyone")

        // Cleared → cannot send (the validated state comes back).
        vm.toggle(.everyone)
        vm.title = "Hi"
        vm.message = "There"
        #expect(!vm.canSend)
        #expect(vm.stillNeeded == L10n.staffNeedAudience.string)
    }

    @Test("A 10,000-user roster draws only one page; Show more grows it; a new search starts at the top")
    func tenThousandRosterIsPaged() async {
        let many = (0..<10_000).map { i in
            PlatformUser(id: "big_\(i)", displayName: "Student \(i)", email: "student\(i)@big.test", role: .student)
        }
        let vm = StaffAnnouncementComposerViewModel(
            store: InMemoryStaffAnnouncementStore(),
            directory: InMemoryAdminDirectoryStore(seededWith: many),
            groupStore: InMemoryGroupStore(),
            senderRole: .admin,
            senderName: "Admin"
        )
        await vm.load()

        #expect(vm.matchingUserCount == 10_000)
        #expect(vm.visibleUserOptions.count == StaffAnnouncementComposerViewModel.userPageSize)
        #expect(vm.moreUsersCount == 10_000 - StaffAnnouncementComposerViewModel.userPageSize)

        vm.showMoreUsers()
        #expect(vm.visibleUserOptions.count == StaffAnnouncementComposerViewModel.userPageSize * 2)

        // A new search resets the page and narrows the whole roster.
        vm.setUserQuery("student9999")
        #expect(vm.visibleUserOptions.count == 1)
        #expect(vm.visibleUserOptions.first?.title == "Student 9999")
        #expect(vm.moreUsersCount == 0)
    }

    @Test("An old pre-email .user entry still decodes (a device file must not brick the feed)")
    func legacyUserAudienceDecodes() throws {
        // Exactly what the older build wrote: a `.user` without the `email` key.
        let legacy = """
        [{"audience":{"user":{"name":"StudyForge Admin","uid":"seed_account_admin@studyforge.test"}},
          "createdAt":"2026-12-26T09:21:58Z","id":"A909B1E7","message":"test","senderName":"Dr Ali Hassan","title":"Test"}]
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode([StaffAnnouncement].self, from: Data(legacy.utf8))
        #expect(decoded.count == 1)
        #expect(decoded.first?.title == "Test")
        if case .user(let uid, _, let email) = decoded.first?.audience {
            #expect(uid == "seed_account_admin@studyforge.test")
            #expect(email == "")
        } else {
            Issue.record("expected a .user audience")
        }

        // And it re-encodes with the email field so later writes round-trip.
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let reencoded = try encoder.encode(decoded)
        let again = try decoder.decode([StaffAnnouncement].self, from: reencoded)
        #expect(again.first?.audience == decoded.first?.audience)
    }
}