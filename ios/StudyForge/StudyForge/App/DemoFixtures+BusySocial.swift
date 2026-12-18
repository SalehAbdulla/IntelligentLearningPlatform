//
//  DemoFixtures+BusySocial.swift
//  StudyForge
//
//  The Busy profile's inbox, study groups and coach thread, plus the Edge-case profile.
//  Same contract as DemoFixtures: pure values, deterministic `demo_` ids, dates relative to `now`.
//

import Foundation

#if DEBUG
extension DemoFixtures {

    static func busyNotifications(now: Date) -> [StudyNotification] {
        [
            StudyNotification(id: id("notif_1"), kind: .studyReminder,
                              title: "Time to study",
                              body: "Data Structures: Trees starts at 10:00.",
                              target: .plan, isRead: false,
                              createdAt: now.addingTimeInterval(-30 * 60)),
            StudyNotification(id: id("notif_2"), kind: .quizDue,
                              title: "Quiz ready",
                              body: "Your Trees quiz is waiting.",
                              target: .quiz, isRead: false,
                              createdAt: now.addingTimeInterval(-2 * 3_600)),
            StudyNotification(id: id("notif_3"), kind: .achievement,
                              title: "3-day streak",
                              body: "You studied three days in a row. Keep it going.",
                              target: .progress, isRead: true,
                              createdAt: now.addingTimeInterval(-86_400)),
        ]
    }

    static func busyGroups(now: Date, at: (Int, Int, Int) -> Date) -> [StudyGroup] {
        [
            StudyGroup(id: id("group_1"), name: "IT8108 Revision", inviteCode: "DEMO01",
                       members: [GroupMember(id: id("gm_1"), name: "Sara Ali", isOwner: true, isOnline: true),
                                 GroupMember(id: id("gm_2"), name: "Mohammed Hassan", isOnline: true)],
                       messages: [GroupMessage(id: id("gmsg_1"), senderName: "Sara Ali",
                                               text: "Anyone want to revise trees tonight?",
                                               sentAt: now.addingTimeInterval(-1_800))],
                       nextSessionAt: at(20, 0, 0),
                       createdAt: now.addingTimeInterval(-5 * 86_400),
                       updatedAt: now.addingTimeInterval(-1_800)),
            StudyGroup(id: id("group_2"), name: "Chemistry Lab Group", inviteCode: "DEMO02",
                       members: [GroupMember(id: id("gm_3"), name: "Noor Abdullah", isOwner: true, isOnline: true),
                                 GroupMember(id: id("gm_4"), name: "Sara Ali", isOnline: false)],
                       messages: [GroupMessage(id: id("gmsg_2"), senderName: "Noor Abdullah",
                                               text: "Lab notes are uploaded.",
                                               sentAt: now.addingTimeInterval(-7_200))],
                       createdAt: now.addingTimeInterval(-10 * 86_400),
                       updatedAt: now.addingTimeInterval(-7_200)),
        ]
    }

    static func busyThread(now: Date) -> CoachThread {
        CoachThread(
            id: id("thread_1"),
            title: "Why is a balanced tree faster?",
            messages: [
                CoachMessage(id: id("cmsg_1"), role: .student,
                             text: "Why is a balanced tree faster to search?",
                             isGrounded: true,
                             createdAt: now.addingTimeInterval(-3 * 3_600)),
                CoachMessage(id: id("cmsg_2"), role: .coach,
                             text: "Because its height grows logarithmically with the number of nodes. Searching compares one node per level, so if the tree has 1,000 nodes its height is about 10, and a search takes at most about 10 comparisons. An unbalanced tree can degenerate into a list and the same search takes up to 1,000.",
                             level: .standard,
                             citations: [Citation(
                                 chunk: TextChunk(materialId: id("mat_trees"),
                                                  text: "A balanced tree keeps its height logarithmic in the number of nodes, so search is O(log n).",
                                                  page: 12, ordinal: 0, startOffset: 0),
                                 materialTitle: "Data Structures: Trees",
                                 score: 0.92)],
                             isGrounded: true,
                             createdAt: now.addingTimeInterval(-3 * 3_600 + 20)),
            ],
            scope: [id("mat_trees")],
            createdAt: now.addingTimeInterval(-3 * 3_600),
            updatedAt: now.addingTimeInterval(-3 * 3_600 + 20)
        )
    }
}
#endif
