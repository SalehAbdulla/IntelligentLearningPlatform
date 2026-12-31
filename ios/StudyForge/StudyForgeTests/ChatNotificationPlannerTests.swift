//
//  ChatNotificationPlannerTests.swift
//  StudyForgeTests
//
//  F14 × F09 — which chat messages notify, and which stay silent because the chat is open.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Chat notifications (F14 × F09)")
struct ChatNotificationPlannerTests {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func group(
        id: String = "g1",
        name: String = "IT8108 Revision",
        messages: [GroupMessage]
    ) -> StudyGroup {
        StudyGroup(id: id, name: name, messages: messages)
    }

    private func message(
        _ id: String,
        from sender: String = "Other Student",
        text: String = "Are we still on for 8pm?",
        system: Bool = false
    ) -> GroupMessage {
        GroupMessage(id: id, senderName: sender, text: text, sentAt: now, isSystem: system)
    }

    private let prefs = NotificationPreferences()

    @Test("A message from someone else in a chat I am NOT looking at notifies")
    func otherMessageNotifies() {
        let groups = [group(messages: [message("m1")])]
        let events = ChatNotificationPlanner.events(
            groups: groups, viewerName: "Me", activeChatGroupID: nil,
            alreadyNotified: [], preferences: prefs, now: now
        )

        #expect(events.count == 1)
        let event = events[0]
        #expect(event.notification.id == "chat-g1-m1")
        #expect(event.notification.kind == .groupActivity)
        #expect(event.notification.target == .group)
        #expect(event.notification.title == "IT8108 Revision")
        #expect(event.notification.body == "Other Student: Are we still on for 8pm?")
        #expect(event.messageKey == "g1|m1")
    }

    @Test("A message in the chat I AM looking at does not notify")
    func activeChatStaysSilent() {
        let groups = [group(messages: [message("m1")])]
        let events = ChatNotificationPlanner.events(
            groups: groups, viewerName: "Me", activeChatGroupID: "g1",
            alreadyNotified: [], preferences: prefs, now: now
        )
        #expect(events.isEmpty)
    }

    @Test("My own message never notifies me")
    func ownMessageNeverNotifies() {
        let groups = [group(messages: [message("m1", from: "Me")])]
        let events = ChatNotificationPlanner.events(
            groups: groups, viewerName: "Me", activeChatGroupID: nil,
            alreadyNotified: [], preferences: prefs, now: now
        )
        #expect(events.isEmpty)
    }

    @Test("A system line ('Sara joined') never notifies")
    func systemMessageNeverNotifies() {
        let groups = [group(messages: [message("m1", system: true)])]
        let events = ChatNotificationPlanner.events(
            groups: groups, viewerName: "Me", activeChatGroupID: nil,
            alreadyNotified: [], preferences: prefs, now: now
        )
        #expect(events.isEmpty)
    }

    @Test("A message already notified is not notified again")
    func alreadyNotifiedIsSkipped() {
        let groups = [group(messages: [message("m1")])]
        let events = ChatNotificationPlanner.events(
            groups: groups, viewerName: "Me", activeChatGroupID: nil,
            alreadyNotified: ["g1|m1"], preferences: prefs, now: now
        )
        #expect(events.isEmpty)
    }

    @Test("With group activity turned off, chat messages do not notify")
    func preferencesGateChatMessages() {
        var off = NotificationPreferences()
        off.groupActivity = false
        let groups = [group(messages: [message("m1")])]
        let events = ChatNotificationPlanner.events(
            groups: groups, viewerName: "Me", activeChatGroupID: nil,
            alreadyNotified: [], preferences: off, now: now
        )
        #expect(events.isEmpty)
    }

    @Test("Newest messages come last, so the notified-set grows in sent order")
    func eventsAreOldestFirst() {
        let first = GroupMessage(id: "a", senderName: "X", text: "one",
                                 sentAt: now.addingTimeInterval(-60))
        let second = GroupMessage(id: "b", senderName: "X", text: "two", sentAt: now)
        let groups = [group(messages: [second, first])]
        let events = ChatNotificationPlanner.events(
            groups: groups, viewerName: "Me", activeChatGroupID: nil,
            alreadyNotified: [], preferences: prefs, now: now
        )
        #expect(events.map(\.notification.id) == ["chat-g1-a", "chat-g1-b"])
    }

    @Test("A long message is previewed on one line, capped at 80 characters")
    func longMessageIsPreviewed() {
        let long = String(repeating: "x", count: 200)
        let groups = [group(messages: [message("m1", text: long)])]
        let events = ChatNotificationPlanner.events(
            groups: groups, viewerName: "Me", activeChatGroupID: nil,
            alreadyNotified: [], preferences: prefs, now: now
        )
        let body = events[0].notification.body
        #expect(body.hasPrefix("Other Student: "))
        #expect(body.hasSuffix("…"))
        #expect(body.count == "Other Student: ".count + 80 + 1)
    }

    @Test("ChatPresence records the chat on screen and clears it on leave")
    @MainActor
    func presenceTracksTheOpenChat() {
        let presence = ChatPresence()
        #expect(presence.activeChatGroupID == nil)

        presence.enter("g1")
        #expect(presence.isViewing("g1"))
        #expect(!presence.isViewing("g2"))

        // A different chat's late onDisappear must not clear the current one.
        presence.leave("g2")
        #expect(presence.activeChatGroupID == "g1")

        presence.leave("g1")
        #expect(presence.activeChatGroupID == nil)
    }

    // MARK: The centre (store + scheduler + presence, end to end)

    @MainActor
    private func makeCenter(
        groups: [StudyGroup],
        presence: ChatPresence = ChatPresence(),
        viewerName: String = "Me"
    ) -> (ChatNotificationCenter, InMemoryNotificationStore, InMemoryNotificationScheduler, ChatPresence) {
        let groupStore = InMemoryGroupStore(seededWith: groups)
        let notificationStore = InMemoryNotificationStore()
        let scheduler = InMemoryNotificationScheduler()
        // A per-test defaults suite so the persisted "already notified" set cannot leak between tests.
        let notified = ChatNotifiedStore(
            defaults: UserDefaults(suiteName: "studyforge.tests.chatnotif.\(UUID().uuidString)") ?? .standard
        )
        let center = ChatNotificationCenter(
            groups: groupStore,
            notifications: notificationStore,
            scheduler: scheduler,
            presence: presence,
            viewerName: { viewerName },
            notifiedStore: notified
        )
        return (center, notificationStore, scheduler, presence)
    }

    @Test("A new message is added to the inbox and delivered once, not twice")
    @MainActor
    func checkNotifiesOnceAndIsIdempotent() async {
        let (center, store, scheduler, _) = makeCenter(groups: [
            group(messages: [message("m1")])
        ])

        await center.check()
        #expect(scheduler.deliveredNotifications.map(\.id) == ["chat-g1-m1"])
        #expect((try? await store.all())?.map(\.id) == ["chat-g1-m1"])

        // A second pass over the same store must not re-notify.
        await center.check()
        #expect(scheduler.deliveredNotifications.count == 1)
    }

    @Test("A message in the chat that is on screen is not added to the inbox")
    @MainActor
    func checkSkipsTheChatOnScreen() async {
        let presence = ChatPresence()
        presence.enter("g1")
        let (center, store, scheduler, _) = makeCenter(
            groups: [group(messages: [message("m1")])],
            presence: presence
        )

        await center.check()
        #expect(scheduler.deliveredNotifications.isEmpty)
        #expect(((try? await store.all()) ?? []).isEmpty)

        // Leave the chat: the same message now notifies.
        presence.leave("g1")
        await center.check()
        #expect(scheduler.deliveredNotifications.map(\.id) == ["chat-g1-m1"])
    }
}
