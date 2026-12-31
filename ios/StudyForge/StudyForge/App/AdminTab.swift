//
//  AdminTab.swift
//  StudyForge
//
//  The admin's five tabs — the admin's OWN bar, not the student spine.
//
//  WHY A SEPARATE BAR AND NOT THE STUDENT SPINE
//  ---------------------------------------------
//  The student bar is Home · Library · Study · Progress · Profile. For an admin, Library, Study
//  and Progress are the student's study tools; an administrator does not revise, they run the
//  platform. Putting those three under an admin's thumb was the thing that "does not make sense":
//  three of the five tabs led to screens that are not the admin's job.
//
//  So the admin gets the tabs the admin actually has (K01's own Manage list):
//
//      Dashboard   K01 — the numbers, the alerts, the Manage list
//      Users       the directory and roles
//      Moderation  the report queue
//      Broadcast   the staff announcement composer
//      Profile     the account screen
//
//  The raised centre button is the admin's one create act: **Compose** (a broadcast), the same
//  way the tutor's centre is Create. Taxonomy, the AI settings and the audit log stay one tap
//  deeper, on the Dashboard's Manage list — the same place they have always been.
//

import Foundation

/// One root of the admin's tab bar, in the order the bar draws it.
enum AdminTab: String, CaseIterable, Identifiable, Hashable, Sendable {

    case dashboard
    case users
    case moderation
    case broadcast
    case profile

    var id: String { rawValue }

    /// The short bar label.
    var title: String {
        switch self {
        case .dashboard:  L10n.tabAdmin.string
        case .users:      L10n.tabUsers.string
        case .moderation: L10n.tabModeration.string
        case .broadcast:  L10n.tabBroadcast.string
        case .profile:    L10n.tabProfile.string
        }
    }

    /// Outline symbol.
    var systemImage: String {
        switch self {
        case .dashboard:  "square.grid.2x2"
        case .users:      "person.3"
        case .moderation: "exclamationmark.bubble"
        case .broadcast:  "megaphone"
        case .profile:    "person.crop.circle"
        }
    }

    /// Filled symbol for the selected tab, so selection is not colour-only (WCAG 1.4.1).
    var selectedSystemImage: String {
        switch self {
        case .dashboard:  "square.grid.2x2.fill"
        case .users:      "person.3.fill"
        case .moderation: "exclamationmark.bubble.fill"
        case .broadcast:  "megaphone.fill"
        case .profile:    "person.crop.circle.fill"
        }
    }

    /// The four regular tabs, in bar order: two left of the notch, then two right.
    ///
    /// Dashboard and Users sit left; Moderation and Broadcast sit right. Profile is the
    /// **centre** tab — the raised circle — because the admin bar has no create action of its
    /// own (Compose is the Broadcast tab), and a profile in the centre is the one tab that is
    /// never anybody else's job.
    static var regularTabs: [AdminTab] { [.dashboard, .users, .moderation, .broadcast] }

    /// The tab the raised centre button is: Profile.
    static var centreTab: AdminTab { .profile }

    var isCentre: Bool { self == .profile }
}

extension AdminTab: SFTabItem {}

/// The admin bar's centre configuration: the Profile tab, drawn as a circle.
///
/// Not `.default`, because `.default` is the student's Study button (sparkle, "Study", the three
/// study shortcuts). This reuses `SFTabCentre` with the Profile tab's own glyph and caption.
extension SFTabCentre {

    /// The admin's centre: the Profile tab (see `AdminTab.centreTab`).
    static var adminProfile: SFTabCentre {
        SFTabCentre(showsShortcuts: false)
    }
}
