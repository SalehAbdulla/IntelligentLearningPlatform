//
//  NotificationRouteTests.swift
//  StudyForgeTests
//
//  F14 — a tapped notification names a destination, and exactly one root must show it.
//
//  The failure this guards against is quiet: a tap that lands nowhere is indistinguishable from
//  a tap that landed somewhere and was ignored. The routing decisions below are the ones that
//  would break without any screen looking wrong — the wrong tab owning a target, two roots both
//  consuming one tap, or a payload losing its destination between the banner and the delegate.
//

import Foundation
import Testing
@preconcurrency import UserNotifications
@testable import StudyForge

@Suite("F14 notification routing")
@MainActor
struct NotificationRouteTests {

    // MARK: Ownership

    @Test("Every target names a tab that owns it")
    func everyTargetHasAnOwner() {
        for target in NotificationTarget.allCases {
            #expect(SFTab.allCases.contains(target.owningTab))
        }
    }

    /// The ownership table is the one thing a new target cannot skip: adding a `NotificationTarget`
    /// case makes this test fail until the `owningTab` switch mentions it.
    @Test("Decks, quizzes, groups and the plan are Home's; progress is Progress's own root")
    func ownershipTable() {
        #expect(NotificationTarget.flashcards.owningTab == .home)
        #expect(NotificationTarget.quiz.owningTab == .home)
        #expect(NotificationTarget.group.owningTab == .home)
        #expect(NotificationTarget.plan.owningTab == .home)
        #expect(NotificationTarget.progress.owningTab == .progress)
    }

    // MARK: Consuming — exactly one root

    @Test("The owning tab takes the tap, and it is gone afterwards")
    func ownerConsumes() {
        let route = NotificationRoute()
        route.tap(target: .flashcards, notificationID: "n1")

        let taken = route.consume(pendingFor: .home)
        #expect(taken?.target == .flashcards)
        #expect(taken?.notificationID == "n1")
        #expect(route.pending == nil)
    }

    @Test("A tab that does not own the tap leaves it alone")
    func nonOwnerDoesNotConsume() {
        let route = NotificationRoute()
        route.tap(target: .flashcards, notificationID: "n1")

        // Progress would push the deck list into its own stack if it took this — the wrong screen
        // under the wrong tab. It must refuse, and the tap must still be there for the owner.
        #expect(route.consume(pendingFor: .progress) == nil)
        #expect(route.pending == .flashcards)
    }

    @Test("A tap is taken once, not once per root")
    func tapIsTakenOnce() {
        let route = NotificationRoute()
        route.tap(target: .progress, notificationID: "n1")

        #expect(route.consume(pendingFor: .progress)?.target == .progress)
        #expect(route.consume(pendingFor: .progress) == nil)
        #expect(route.consume(pendingFor: .home) == nil)
    }

    @Test("A tap with no notification id is still a destination")
    func tapWithoutID() {
        let route = NotificationRoute()
        route.tap(target: .quiz, notificationID: nil)

        let taken = route.consume(pendingFor: .home)
        #expect(taken?.target == .quiz)
        #expect(taken?.notificationID == nil)
    }

    @Test("A tap with no destination is ignored — nothing waits to be shown")
    func tapWithoutTargetIsIgnored() {
        let route = NotificationRoute()
        route.tap(target: nil, notificationID: "n1")

        #expect(route.pending == nil)
        #expect(route.consume() == nil)
    }

    @Test("A newer tap replaces an older one the student never saw")
    func newerTapReplaces() {
        let route = NotificationRoute()
        route.tap(target: .flashcards, notificationID: "first")
        route.tap(target: .progress, notificationID: "second")

        let taken = route.consume(pendingFor: .progress)
        #expect(taken?.target == .progress)
        #expect(taken?.notificationID == "second")
    }

    // MARK: From the banner's payload to the route

    /// The destination has to survive the trip through the notification centre: the delegate
    /// only sees what the scheduler put in `userInfo`, so a payload that loses the target is a
    /// tap that silently lands nowhere.
    @Test("A delivered notification carries its destination and id into the route")
    func payloadRoutes() {
        let notification = StudyNotification(
            id: "reminder-s1",
            kind: .studyReminder,
            title: "Databases",
            body: "18:00 — 45 min",
            target: .plan
        )
        let route = NotificationRoute()

        ForegroundNotificationPresenter.route(request(for: notification), through: route)

        #expect(route.pending == .plan)
        #expect(route.pendingNotificationID == "reminder-s1")
    }

    @Test("A notification with no destination sets nothing — the tap just opens the app")
    func payloadWithoutTargetIsNoOp() {
        let notification = StudyNotification(
            id: "n1",
            kind: .system,
            title: "Welcome",
            body: "Say hello"
        )
        let route = NotificationRoute()

        ForegroundNotificationPresenter.route(request(for: notification), through: route)

        #expect(route.pending == nil)
    }

    @Test("A payload whose id is not the request identifier falls back to it")
    func payloadFallsBackToRequestID() {
        let content = UNMutableNotificationContent()
        content.title = "T"
        content.body = "B"
        content.userInfo = [NotificationUserInfo.target: NotificationTarget.quiz.rawValue]
        let request = UNNotificationRequest(identifier: "request-id", content: content, trigger: nil)
        let route = NotificationRoute()

        ForegroundNotificationPresenter.route(request, through: route)

        #expect(route.pending == .quiz)
        #expect(route.pendingNotificationID == "request-id")
    }

    /// The system scheduler's own payload, built the way `deliver` builds it — so a change to
    /// `userInfo(for:)` that dropped a key fails here rather than at a demo.
    private func request(for notification: StudyNotification) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = notification.title
        content.body = notification.body
        content.userInfo = SystemNotificationScheduler.userInfo(for: notification)
        return UNNotificationRequest(identifier: notification.id, content: content, trigger: nil)
    }
}
