//
//  ForegroundNotificationPresenter.swift
//  StudyForge
//
//  F14 — what happens when a notification arrives while the app is OPEN (docs/03 §M, M03/M04).
//
//  WHY THIS EXISTS AT ALL
//  ----------------------
//  iOS drops a notification entirely when the app is foregrounded, unless a
//  `UNUserNotificationCenterDelegate` says otherwise. So before this type, every F14 path that
//  worked was retroactive: the inbox row was there when the student opened the app, and B09's test
//  reminder appeared only if the app happened to be closed. The one moment a reminder is most
//  useful — the student is in the app, three minutes before a session — was the one moment it was
//  guaranteed to be swallowed.
//
//  WHY THE OPTIONS ARE A FUNCTION RATHER THAN A LITERAL
//  ----------------------------------------------------
//  Because `.badge` must NOT be in them, and that is a decision worth a test rather than a comment
//  buried in a delegate method. The app sets its own badge from the inbox's unread count
//  (`AppBadge`); letting the system present a badge here would put the count back under the
//  notification's control and undo that mirroring the first time a banner arrived.
//
//  WHY NO TAP HANDLING
//  -------------------
//  `didReceive` routes a tapped banner to `NotificationTarget` through the pending `NotificationRoute`
//  the shell reports its destination to — the delegate holds no views, so it states an intent and a
//  root shows it (see `NotificationRoute`). A tap with no target, or a payload that lost it, does
//  nothing but bring the student into the app: the bell's badge — the same unread count — still says
//  there is something to read.
//

@preconcurrency import UserNotifications

/// Presents notifications that arrive while the app is foregrounded, and routes a tap.
final class ForegroundNotificationPresenter: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {

    /// One instance, because the centre holds the delegate weakly and a deallocated presenter
    /// would silently restore the default behaviour — the exact bug this type exists to prevent.
    static let shared = ForegroundNotificationPresenter()

    /// Where a tap lands. Set once at launch (`StudyForgeApp`) by the container's route, so a tap
    /// that arrives before any screen exists still knows where it is going.
    ///
    /// `private(set)` and written only from `attach(route:)`, which is main-actor: the delegate's
    /// methods are called on the centre's queue, so the hop to the main actor happens at each use
    /// rather than relying on this type's `@unchecked Sendable` escape hatch.
    private var route: NotificationRoute?

    /// The presentation for a banner arriving mid-session.
    ///
    /// `.banner` is the transient top-of-screen card, `.list` puts the same notification in
    /// Notification Centre so it is still there after the banner has gone, and `.sound` is what
    /// makes a reminder a reminder rather than a decoration. No `.badge`, deliberately — see the
    /// file note.
    static func presentationOptions() -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    /// Makes this the centre's delegate.
    ///
    /// Called once, from the app entry point, before any notification can be delivered — including
    /// on a launch caused BY a notification, which is why it is not attached to a screen.
    func install(on center: UNUserNotificationCenter = .current()) {
        center.delegate = self
    }

    /// Points the presenter at the container's route, so a tap has somewhere to land.
    ///
    /// `@MainActor` because the route is: called once at launch, from the same place `install` is.
    @MainActor
    func attach(route: NotificationRoute) {
        self.route = route
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        Self.presentationOptions()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let request = response.notification.request
        await MainActor.run { [route] in
            Self.route(request, through: route)
        }
    }

    /// Records a tapped banner's destination, if it carries one.
    ///
    /// Static and main-actor because the payload is what matters and the route is what it writes
    /// to: a test can call this without a `UNNotificationResponse`, and the delegate's own queue hop
    /// is the only thing this file adds to it. A payload with no target is not an error — it is a
    /// notice with nowhere to go, and the tap falls back to opening the app.
    @MainActor
    static func route(_ request: UNNotificationRequest, through route: NotificationRoute?) {
        guard let raw = request.content.userInfo[NotificationUserInfo.target] as? String,
              let target = NotificationTarget(rawValue: raw) else { return }
        let id = (request.content.userInfo[NotificationUserInfo.notificationID] as? String)
            ?? request.identifier
        route?.tap(target: target, notificationID: id)
    }
}
