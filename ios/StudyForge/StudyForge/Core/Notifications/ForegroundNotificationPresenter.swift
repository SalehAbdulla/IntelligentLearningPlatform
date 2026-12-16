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
//  `didReceive` would route a tapped banner to `NotificationTarget`, but the tab roots navigate
//  through view-local `NavigationLink`s with no shared path to append to, so a target arriving from
//  outside the view tree has nowhere to go. A tap therefore just brings the student into the app,
//  and the bell's badge — the same unread count — is the way in. That is recorded rather than faked:
//  a `didReceive` that posted a target nobody observed would look implemented and route nothing.
//

@preconcurrency import UserNotifications

/// Presents notifications that arrive while the app is foregrounded.
final class ForegroundNotificationPresenter: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {

    /// One instance, because the centre holds the delegate weakly and a deallocated presenter
    /// would silently restore the default behaviour — the exact bug this type exists to prevent.
    static let shared = ForegroundNotificationPresenter()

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

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        Self.presentationOptions()
    }
}
