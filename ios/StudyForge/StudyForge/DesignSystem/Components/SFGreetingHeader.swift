//
//  SFGreetingHeader.swift
//  StudyForge
//
//  B05's header: "Good evening," over the student's FIRST name, with the streak pill beside it.
//
//  WHY THE FIRST NAME AND NOT THE DISPLAY NAME
//  -------------------------------------------
//  `15_Home_Dashboard_Student` is drawn greeting **Saleh**, not "Saleh Abdulla", and the name is
//  set in the largest type on the screen. A full name at 28 pt wraps on a 390 pt device and pushes
//  the plan card down; the surname is also on the profile screen, which is where it is useful.
//  The split is `PersonName`'s, so this agrees with how sign-up already parses a name.
//
//  WHY THE STREAK PILL IS OPTIONAL RATHER THAN ZERO
//  -----------------------------------------------
//  A "0-day streak" is a claim, and it is a false one whenever the stores simply have not
//  answered yet. `nil` means "no trustworthy number", and the pill is omitted — the same rule
//  B05's due-cards badge follows.
//
//  WHY THE GREETING IS A PURE FUNCTION
//  -----------------------------------
//  So the hour boundaries can be tested without a clock, a simulator or a view: `Greeting.phrase`
//  takes the hour as an argument and the view supplies `Calendar.current`.
//

import SwiftUI

/// The time-of-day greeting above the name.
enum Greeting {

    /// "Good morning," / "Good afternoon," / "Good evening," / "Hello,".
    ///
    /// The boundaries are 05:00, 12:00, 17:00 and 22:00. The last band is deliberately not
    /// "Good night" — that is a farewell in English, and a screen that says it to somebody who
    /// has just opened the app reads as an error.
    ///
    /// - Parameter hour: the hour of day, 0–23. Out-of-range values fall to the last band rather
    ///   than trapping, because this is presentation, not validation.
    nonisolated static func phrase(for hour: Int) -> String {
        switch hour {
        case 5..<12: L10n.homeGreetingMorning.string
        case 12..<17: L10n.homeGreetingAfternoon.string
        case 17..<22: L10n.homeGreetingEvening.string
        default: L10n.homeGreetingLate.string
        }
    }
}

struct SFGreetingHeader: View {

    /// The account's display name, as the session carries it.
    let name: String

    /// Consecutive active days, or `nil` while no trustworthy number exists.
    let streakDays: Int?

    /// Already-formatted streak value and label, from the view model that owns that copy, so this
    /// component does not grow a second opinion about how a number is written.
    let streakValue: (Int) -> String
    let streakLabel: String

    /// The hour to greet with. Injectable so a preview can pin an evening without a clock.
    var hour: Int = Calendar.current.component(.hour, from: .now)

    /// Renders "Good evening, Saleh" on ONE line instead of two.
    ///
    /// B05's frame stacks the greeting over the name, and on a screen with no navigation title
    /// that is the right hierarchy. Home now carries a large "Home" title, so the stacked form
    /// said the same thing three times in the top third of the screen — the height of a card —
    /// and pushed the actual content below the fold. One line keeps the personality and gives
    /// the hero back the space.
    var combinesLines: Bool = false

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.s3) {
            Group {
                if combinesLines {
                    (Text(Greeting.phrase(for: hour)).foregroundStyle(ColorTokens.textSecondary)
                        + Text(" ")
                        + Text(Self.firstName(of: name)).foregroundStyle(ColorTokens.textPrimary))
                        .font(.sfTitleM)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text(Greeting.phrase(for: hour))
                            .font(.sfTitleM)
                            .foregroundStyle(ColorTokens.textSecondary)

                        Text(Self.firstName(of: name))
                            .font(.sfTitleL)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // One statement: "Good evening, Saleh" reads as a greeting, not as two labels.
            .accessibilityElement(children: .combine)

            if let streakDays {
                streakPill(days: streakDays)
            }
        }
    }

    /// The first name, or the whole string when the split yields nothing better.
    ///
    /// `nonisolated` for the same reason `SFMonogram.initials` is: `View` is main-actor isolated,
    /// and a pure string transform called from a test should not have to hop to the main actor.
    nonisolated static func firstName(of name: String) -> String {
        let firstName = PersonName.split(name).firstName
        let trimmed = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? name.trimmingCharacters(in: .whitespacesAndNewlines) : trimmed
    }

    private func streakPill(days: Int) -> some View {
        HStack(spacing: Spacing.s1) {
            Image(systemName: "flame.fill")
                .font(.sfFootnote)
            Text(streakValue(days))
                .font(.sfBodyEmph)
        }
        .padding(.horizontal, Spacing.s3)
        .padding(.vertical, Spacing.s2)
        .background(ColorTokens.primaryContainer, in: Capsule())
        .foregroundStyle(ColorTokens.textPrimary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(streakLabel)
        .accessibilityValue(streakValue(days))
    }
}

// MARK: - Previews

#Preview("SFGreetingHeader: evening") {
    VStack(alignment: .leading, spacing: Spacing.s6) {
        SFGreetingHeader(
            name: "Saleh Abdulla",
            streakDays: 12,
            streakValue: { "\($0)" },
            streakLabel: "Streak",
            hour: 19
        )
        SFGreetingHeader(
            name: "Saleh Abdulla",
            streakDays: nil,
            streakValue: { "\($0)" },
            streakLabel: "Streak",
            hour: 8
        )
    }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
}
