//
//  NotificationRoute.swift
//  StudyForge
//
//  F14 — one pending destination, for a notification tapped from OUTSIDE the view tree.
//
//  WHY A PENDING ROUTE AND NOT A ROUTER
//  -------------------------------------
//  A tapped notification arrives at `ForegroundNotificationPresenter.didReceive`, which is the
//  centre's delegate: it holds no views. The inbox's own rows navigate inside the stack they are
//  already in, which is exactly right for a row; a banner has no such stack. "Which tab is on
//  screen?" is the shell's private business (`SignedInShellView.selection`), and reaching into it
//  from a delegate would mean a second answer to that question.
//
//  So the delegate does not navigate — it states an intent. Each tab root asks, on appearing and
//  on change, whether the pending destination is one it can show: `NotificationsInboxView` can
//  show any target, which is what makes "the inbox is where a notification lands" true wherever
//  the student was. Whichever root is showing consumes it (and pushes the target inside its own
//  stack), and the rest find it gone. A root that was not showing has nothing to do — and when it
//  is shown, the route it consumed is no longer pending, so it cannot fire a second time.
//
//  WHY THE NOTIFICATION'S ID IS CARRIED TOO
//  ----------------------------------------
//  Landing on a screen is only half of "opening" a notification. The other half is that the row
//  it came from is read — otherwise the bell keeps its badge while the student is looking at the
//  screen it was about. The id is what lets the destination mark that one row read through the
//  same `NotificationStore` the inbox writes to; no second copy of the truth.
//

import Foundation
import SwiftUI

/// A notification tapped outside the app's view tree, waiting for a root to show it.
///
/// One at a time, deliberately: a student can only be looking at one screen, and a queue of
/// destinations would mean choosing which of two taps to honour. The newer tap replaces the
/// older one — the one the student just took is the one that should count.
@MainActor
@Observable
final class NotificationRoute {

    /// The destination waiting to be shown, or `nil`. `didSet` gives observation a value the
    /// shell can compare, so a tap on an already-pending destination still re-triggers.
    private(set) var pending: NotificationTarget?

    /// The id of the notification whose banner was tapped. Used to mark that row read on landing.
    ///
    /// Cleared with the destination. A `nil` id is a route with nothing to read — the previews and
    /// the tests can post a bare target.
    private(set) var pendingNotificationID: String?

    init(pending: NotificationTarget? = nil, notificationID: String? = nil) {
        self.pending = pending
        self.pendingNotificationID = notificationID
    }

    /// A tap from outside the app, as the delegate reports it.
    ///
    /// `notificationID` is the `StudyNotification.id` the banner was built from: the same string
    /// `NotificationStore` keys on, because `SystemNotificationScheduler` uses it as the
    /// `UNNotificationRequest` identifier. That is what makes "mark the tapped row read" a
    /// lookup rather than a guess.
    func tap(target: NotificationTarget?, notificationID: String?) {
        guard let target else { return }
        pending = target
        pendingNotificationID = notificationID
    }

    /// Consumes the pending destination, handing it to the caller that can show it.
    ///
    /// One call, one reader: the second root to ask gets `nil`, which is what stops five tabs
    /// from all pushing the same screen.
    func consume() -> (target: NotificationTarget, notificationID: String?)? {
        guard let pending else { return nil }
        defer {
            self.pending = nil
            pendingNotificationID = nil
        }
        return (pending, pendingNotificationID)
    }

    /// Consumes the pending destination only if it is one the caller can show.
    ///
    /// A root offers the targets it is prepared to display. A tap it can already show is taken;
    /// one it would have to switch tabs to show is left alone for the root that owns it — taking
    /// anything at all would mean the first root to ask pushing a screen it has no business
    /// showing (Library pushing the progress dashboard).
    func consume(ifPendingIn allowed: Set<NotificationTarget>) -> (target: NotificationTarget, notificationID: String?)? {
        guard let pending, allowed.contains(pending) else { return nil }
        return consume()
    }

    /// Consumes a pending destination that belongs to `tab`, wherever the shell moved to.
    ///
    /// Called by the shell once it has switched to the owning tab. `nil` when the pending tap
    /// belongs to another tab, or when nothing is pending.
    func consume(pendingFor tab: SFTab) -> (target: NotificationTarget, notificationID: String?)? {
        guard let pending, pending.owningTab == tab else { return nil }
        return consume()
    }

    /// The tutor-tab counterpart (D35): consumes a pending destination that belongs to
    /// `tutorTab` — see `NotificationTarget.tutorTab` for the mapping.
    func consume(pendingFor tutorTab: TutorTab) -> (target: NotificationTarget, notificationID: String?)? {
        guard let pending, pending.tutorTab == tutorTab else { return nil }
        return consume()
    }
}

extension NotificationTarget {

    /// The tab that owns this destination.
    ///
    /// Every target is a screen the STUDENT reaches from a tab root today, and a tab can show a
    /// screen only inside its own stack. So a tap names the tab it belongs to: the shell moves
    /// there first, and then the root that owns it consumes the route. Without this a tap on a
    /// `flashcards` banner while the student was on Progress would be pending with nobody
    /// listening — the route would wait for a visit to a tab the student never makes.
    ///
    /// `plan` is Home's: today's plan IS the home hero's subject, and `/plan` has no tab of its
    /// own. `progress` is Progress's own root, which is why Home does not offer it.
    ///
    /// Not main-actor isolated: it reads nothing but the enum and is asked from view modifiers
    /// that are not actors, so it is a plain function of the value.
    var owningTab: SFTab {
        switch self {
        case .flashcards, .quiz, .group, .plan: return .home
        case .progress: return .progress
        }
    }
}

/// A root that can show a notification destination adopts it.
///
/// One modifier, two jobs, because they are the same job to the caller:
///
///   • **Taking it.** When a tap is pending and the target is one this root owns, the route is
///     consumed and remembered here. The stack then pushes `NotificationTargetView` — the same
///     table the inbox's rows use, so there is still one place that knows what a target MEANS.
///   • **Marking it read.** The tapped notification's row is marked read through the same
///     `NotificationStore` the inbox writes to, so the bell and the app icon drop their count
///     without a second tally that could disagree.
///
/// Ownership rather than eagerness: a tab root takes only the targets its tab owns. `TabView`
/// lays out the selected tab, so asking "who is showing?" is answered by the view tree itself —
/// the root on screen sees the route change, the others do not, and a root that is not showing
/// cannot steal a tap meant for the tab the student is about to be sent to.
///
/// A non-tab shell (the tutor's and the admin's card dashboards) has no tabs to own anything and
/// is the only stack the account has — so it passes `owning: nil` and takes any destination.
private struct NotificationDestinationModifier: ViewModifier {

    let route: NotificationRoute
    let container: AppContainer
    /// The tab this root IS. `nil` means "no tab — this stack is the only one, so take any".
    let owning: SFTab?

    /// The destination currently pushed inside this stack.
    @State private var shown: NotificationTarget?

    func body(content: Content) -> some View {
        content
            .onChange(of: route.pending, initial: true) { _, _ in
                take()
            }
            .navigationDestination(item: $shown) { target in
                NotificationTargetView(target: target, container: container)
            }
    }

    /// Consumes the pending tap if it belongs here, then marks the tapped row read.
    ///
    /// The mark-read is fire-and-forget on purpose: landing on the right screen is the promise a
    /// tap makes, and a storage hiccup must not turn that into an error screen. If the row was
    /// already read — or was deleted before the tap — `NotificationStore.markRead` does nothing,
    /// so a landing from a stale banner is not an error either.
    private func take() {
        let consumed: (target: NotificationTarget, notificationID: String?)?
        if let owning {
            consumed = route.consume(pendingFor: owning)
        } else {
            consumed = route.consume()
        }
        guard let consumed else { return }
        shown = consumed.target
        if let notificationID = consumed.notificationID {
            Task { try? await container.notifications.markRead(id: notificationID) }
        }
    }
}

extension View {

    /// Lets this tab root show a notification's destination when a tap names one it owns.
    func notificationDestinations(
        route: NotificationRoute,
        container: AppContainer,
        tab: SFTab
    ) -> some View {
        modifier(NotificationDestinationModifier(route: route, container: container, owning: tab))
    }

    /// Lets a shell with no tabs (the tutor's and the admin's card dashboards) show any tap.
    ///
    /// These accounts have one stack, not five, so there is nothing to own against — a tap that
    /// the role can open is opened here rather than left pending for a tab bar they do not have.
    func notificationDestinationsAny(
        route: NotificationRoute,
        container: AppContainer
    ) -> some View {
        modifier(NotificationDestinationModifier(route: route, container: container, owning: nil))
    }

    /// Lets a tutor tab root show a notification's destination when a tap names one it owns
    /// (D35). Same contract as the student `tab:` overload, keyed on `NotificationTarget.tutorTab`.
    func notificationDestinations(
        route: NotificationRoute,
        container: AppContainer,
        tutorTab: TutorTab
    ) -> some View {
        modifier(TutorNotificationDestinationModifier(route: route, container: container, owning: tutorTab))
    }
}

/// The tutor-tab counterpart of `NotificationDestinationModifier` (D35): takes only the targets
/// whose `tutorTab` is this root, marks the tapped row read, and pushes `NotificationTargetView`.
private struct TutorNotificationDestinationModifier: ViewModifier {

    let route: NotificationRoute
    let container: AppContainer
    let owning: TutorTab

    @State private var shown: NotificationTarget?

    func body(content: Content) -> some View {
        content
            .onChange(of: route.pending, initial: true) { _, _ in
                take()
            }
            .navigationDestination(item: $shown) { target in
                NotificationTargetView(target: target, container: container)
            }
    }

    private func take() {
        guard let consumed = route.consume(pendingFor: owning) else { return }
        shown = consumed.target
        if let notificationID = consumed.notificationID {
            Task { try? await container.notifications.markRead(id: notificationID) }
        }
    }
}
