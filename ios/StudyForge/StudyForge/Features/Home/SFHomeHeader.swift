//
//  SFHomeHeader.swift
//  StudyForge
//
//  The Home header: the greeting + the notification bell on one row, and the 7-day streak in a
//  quiet card under it. Extracted from `SignedInHomeView` so the screen composes sections instead
//  of laying out chrome.
//
//  WHY THE STREAK IS A CARD
//  ------------------------
//  The strip used to float directly on the background, so the header read as two unrelated
//  pieces of text. A single low-contrast card (surfaceVariant, 16 pt radius, hairline — the same
//  chrome the Due-now row uses) groups the dots and the flame into one object and gives the
//  section rhythm: header → card → card.
//
//  At accessibility sizes the greeting and the bell stack, and the strip stacks inside its card —
//  the existing `SFGreetingHeader` and `SFStreakWeekStrip` already handle that; this file only
//  decides the arrangement and the card.
//

import SwiftUI

struct SFHomeHeader: View {

    /// The signed-in user's display name (the greeting shows the first name).
    let displayName: String

    /// The current week's activity, oldest day first.
    let weeklyActivity: [DailyActivity]

    /// Consecutive active days, or `nil` when there is no data.
    let streakDays: Int?

    /// What the streak counts, for VoiceOver.
    let streakLabel: String

    /// Formats the streak value for the greeting's accessibility label.
    let streakValue: (Int) -> String

    /// The notification destination.
    let notificationsDestination: () -> AnyView

    /// Unread notifications for the bell's badge — `nil` = no badge.
    let unreadNotifications: Int?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    greeting
                    HStack {
                        Spacer(minLength: 0)
                        notificationsButton
                    }
                    streakCard
                }
            } else {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    HStack(alignment: .center, spacing: Spacing.s3) {
                        greeting
                        Spacer(minLength: Spacing.s2)
                        notificationsButton
                    }
                    streakCard
                }
            }
        }
    }

    private var greeting: some View {
        SFGreetingHeader(
            name: displayName,
            streakDays: nil,
            streakValue: streakValue,
            streakLabel: streakLabel,
            combinesLines: !dynamicTypeSize.isAccessibilitySize
        )
    }

    /// The 7-day strip inside a quiet card.
    private var streakCard: some View {
        SFStreakWeekStrip(
            activity: weeklyActivity,
            streakDays: streakDays,
            label: streakLabel
        )
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .sfHairline(radius: Radius.l)
    }

    /// The bell and its unread badge, at a full 44 pt target.
    private var notificationsButton: some View {
        NavigationLink {
            notificationsDestination()
        } label: {
            Image(systemName: "bell")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .background(ColorTokens.surfaceVariant, in: .circle)
                .sfHairline(radius: Radius.full)
                .overlay(alignment: .topTrailing) {
                    SFToolbarBadge(count: unreadNotifications ?? 0)
                }
        }
        .buttonStyle(.sfPress)
        .accessibilityLabel(L10n.notificationInboxTitle.string)
        .accessibilityValue(unreadNotifications.map { Text("\($0)") } ?? Text(""))
    }
}

// MARK: - Previews

#Preview("Home header") {
    VStack(alignment: .leading, spacing: Spacing.s4) {
        SFHomeHeader(
            displayName: "Saleh Abdulla",
            weeklyActivity: [],
            streakDays: 3,
            streakLabel: "3-day streak",
            streakValue: { "\($0)-day streak" },
            notificationsDestination: { AnyView(EmptyView()) },
            unreadNotifications: 2
        )
    }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
