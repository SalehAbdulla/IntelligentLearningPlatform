//
//  SFNotificationBell.swift
//  StudyForge
//
//  F14-b — the bell every shell shows, with the ONE shared unread count.
//
//  WHY ONE COMPONENT
//  ----------------
//  Home's bell, the tutor's Studio header and the admin's header all mean the same control: a
//  44 pt target that opens the Notifications hub and shows a badge when something is unread.
//  Before this, only Home had one — the tutor and admin shells had no bell at all, so their
//  accounts could not reach the inbox from the shell. Keeping it in one place means the three
//  cannot drift in size, target or badge behaviour.
//

import SwiftUI

// Accessibility: the whole control is one labelled button — its value is the unread count when
// there is one, and the badge itself is decorative (the value carries the number for VoiceOver).
struct SFNotificationBell: View {

    /// The destination the bell opens — the Notifications hub, so every role reaches inbox,
    /// preferences and scheduled reminders from here.
    let destination: AnyView

    /// The shared count model. `unread == nil` (store not answered yet) reads as no badge, never
    /// an invented zero — the same rule the streak pill and the due tiles follow.
    let badge: NotificationBadgeModel

    var body: some View {
        NavigationLink {
            destination
        } label: {
            Image(systemName: "bell")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .background(ColorTokens.surfaceVariant, in: .circle)
                .sfHairline(radius: Radius.full)
                .overlay(alignment: .topTrailing) {
                    SFToolbarBadge(count: badge.displayCount)
                }
        }
        .buttonStyle(.sfPress)
        .accessibilityLabel(L10n.notificationInboxTitle.string)
        .accessibilityValue(badge.unread.map { Text("\($0)") } ?? Text(""))
    }
}
