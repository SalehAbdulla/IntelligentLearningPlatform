//
//  ProfileVisibility.swift
//  StudyForge
//
//  Which plan-related parts of B06 (Profile) a role sees.
//
//  WHY THIS IS A RULE AND NOT AN `if` IN THE VIEW
//  -----------------------------------------------
//  The tutor is an APPROVED PROVIDER, not a customer (docs/09 D36): roles are granted out of band
//  (docs/09 Q13), nothing in the tutor studio reads the plan, there is no institution/tenant
//  model, and the only plan effect is the per-device AI quota the studio does not spend. So the
//  paywall entry (Subscription) and the plan chip are STUDENT-only. A plain `if role == .student`
//  in `ProfileView` would be untestable without a UI test; this pure function is the rule the
//  view reads and `ProfileVisibilityTests` pins it for all three roles.
//

import Foundation

/// Plan / subscription visibility on the Profile screen, by role.
enum ProfileVisibility {

    /// The plan chip ("Plan: Pro") beside the role chip. Students only.
    static func showsPlanChip(for role: AppRole?) -> Bool {
        role == .student
    }

    /// The Subscription row in the shortcut card. Students only (the paywall is a student's).
    static func showsSubscriptionRow(for role: AppRole?) -> Bool {
        role == .student
    }

    /// Notifications and Settings are for every role.
    static func showsNotificationsRow(for role: AppRole?) -> Bool { true }
    static func showsSettingsRow(for role: AppRole?) -> Bool { true }

    /// F14-g — whether the "Send a notification" row is shown: staff (tutor or admin) only. A
    /// student has no one to address; a tutor addresses their groups/students, an admin anyone.
    static func canSendNotifications(for role: AppRole?) -> Bool {
        role == .tutor || role == .admin
    }

    /// F02-g — the **Recently deleted** row in the shortcut card: the 14-day recycle bin for
    /// library materials. A student's library only, so the same rule as the other student rows:
    /// a tutor and an admin have no materials of their own to restore.
    static func showsRecentlyDeletedRow(for role: AppRole?) -> Bool {
        role == .student
    }

    /// The "Teaching" card (active courses · students · pending reviews): staff only.
    static func showsTeachingCard(for role: AppRole?) -> Bool {
        role == .tutor || role == .admin
    }

    /// D37: the "Plan" row in the "Your Access" capability read-out. Students only — a tutor is
    /// an approved provider and an admin has no plan, so neither sees a plan anywhere in the UI.
    /// The backend `plan` field is untouched; this is display only.
    static func showsPlanRow(for role: AppRole?) -> Bool {
        role == .student
    }
}
