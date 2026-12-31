//
//  SFTodayCard.swift
//  StudyForge
//
//  The Home hero: today's plan, in its own card, with ONE honest state per situation.
//
//  WHY THE EMPTY STATES ARE SPLIT
//  ------------------------------
//  On main the empty hero showed "No sessions scheduled" above "You have finished everything
//  planned for today" — for a plan that simply has no session today. Those are different facts:
//  a student with nothing scheduled has not finished anything, and telling them they did reads
//  as a bug. So there are THREE empty states, each with its own copy:
//
//    · no plan at all            → the compact "No plan yet" card with the Build-a-plan button
//    · a plan, nothing today     → "No sessions scheduled" + "Nothing is planned for today…"
//    · a plan, all done today    → "All done for today" + "You have finished every session…"
//
//  The ring, the session pager and the Start button are the existing components
//  (`SFRing`, `SFHeroSessionPager`), unchanged — this file owns the card chrome and the states.
//
//  ACCESSIBILITY
//  -------------
//  The ring has its own value ("2 of 3"); the pager's pages are already labelled buttons; the
//  empty-state titles are headers, and the "Open the week" control is a 44 pt+ link.
//

import SwiftUI

struct SFTodayCard: View {

    /// Today's sessions, earliest first — read from `StudentHomeViewModel.todaySessions`.
    let sessions: [StudySession]

    /// Whether the stores have answered yet (a spinner until then).
    let hasLoaded: Bool

    /// Whether a plan exists at all. `false` shows the compact "No plan yet" card.
    let hasPlan: Bool

    /// A load failure, if the plan could not be read.
    let error: AppError?

    /// Today's progress, 0...1.
    let progress: Double

    /// "45 min · 10:00" for a session.
    let detail: (StudySession) -> String

    /// Opens a session's Start sheet.
    let onStart: (StudySession) -> Void

    /// Retries the plan load after an error.
    let onRetry: () -> Void

    /// The "Open the week" / "Build a study plan" destination.
    let openPlan: () -> AnyView

    /// The plan-empty copy — kept in the view model (`StudentHomeViewModel`) so this card does not
    /// grow a second opinion about how the plan talks about itself.
    let planEmptyTitle: String
    let planEmptyBody: String

    /// Preview-only start page for the pager (`-heroPage`). Never set by the app.
    var previewStartPage: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How many of today's sessions are finished (completed or skipped — a skipped session no
    /// longer needs the student's time, same rule as `progress`).
    private var completed: Int {
        sessions.filter { $0.status != .pending }.count
    }

    private var total: Int { sessions.count }

    /// Today's pending sessions, the next one first — the pager's pages.
    private var pendingToday: [StudySession] {
        sessions.filter { $0.status == .pending }
    }

    /// The three empty states, as facts:
    ///   · no plan              → `.noPlan`
    ///   · plan, 0 sessions today → `.nothingScheduled`
    ///   · plan, sessions today, none pending → `.allDone`
    private enum EmptyState {
        case noPlan
        case nothingScheduled
        case allDone
    }

    private var emptyState: EmptyState? {
        guard hasLoaded, total == 0 else { return nil }
        return hasPlan ? .nothingScheduled : .noPlan
    }

    private var isAllDone: Bool {
        hasLoaded && total > 0 && pendingToday.isEmpty
    }

    var body: some View {
        Group {
            if let error {
                SFErrorBanner(error: error, onRecover: onRetry)
            } else if !hasLoaded {
                shell {
                    ProgressView()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .tint(ColorTokens.onPrimaryContainer)
                }
            } else if hasPlan, !pendingToday.isEmpty {
                shell { heroSessionPager }
            } else if emptyState == .noPlan {
                compactNoPlan
            } else if emptyState == .nothingScheduled {
                shell {
                    message(
                        title: L10n.homeHeroNoSessionsTitle.string,
                        body: L10n.homeHeroNoSessionsBody.string,
                        symbol: "calendar.badge.clock"
                    )
                }
            } else if isAllDone {
                shell {
                    VStack(alignment: .leading, spacing: Spacing.s3) {
                        message(
                            title: L10n.homeHeroAllDoneTitle.string,
                            body: L10n.homeHeroAllDoneBody.string,
                            symbol: "checkmark.circle"
                        )
                        openPlanLink(title: L10n.homeHeroOpenPlan.string)
                    }
                }
            }
        }
    }

    /// Today's pending sessions as the existing paged session cards.
    private var heroSessionPager: some View {
        SFHeroSessionPager(
            sessions: pendingToday,
            detail: detail,
            onStart: onStart,
            previewStartPage: previewStartPage
        )
    }

    /// The shared chrome: "Today" label, the ring, and the content.
    private func shell<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            HStack(alignment: .center) {
                Text(L10n.homeHeroToday.string)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .textCase(.uppercase)
                    .accessibilityAddTraits(.isHeader)

                Spacer(minLength: Spacing.s2)

                if total > 0 {
                    todayProgressRing
                }
            }

            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s5)
        .background(Gradients.heroBrand, in: .rect(cornerRadius: Radius.xl, style: .continuous))
        .sfHairline(radius: Radius.xl)
        .shadow(
            color: .black.opacity(Elevation.hero.opacity),
            radius: Elevation.hero.radius,
            y: Elevation.hero.y
        )
    }

    /// "completed / total" inside the ring (`0/3`), with the label beside it.
    private var todayProgressRing: some View {
        HStack(spacing: Spacing.s2) {
            SFRing(
                progress: progress,
                size: 44,
                lineWidth: 5,
                label: L10n.homeHeroProgress.string,
                centerText: "\(completed)/\(total)"
            )
            .animation(Motion.respecting(Motion.snappy, reduceMotion: reduceMotion), value: completed)

            Text(L10n.homeHeroProgress.string)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.onPrimaryContainer)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        // The ring + caption is a compact stat cluster (44 pt ring, 12 pt label) — at AX3 the
        // label grew to 31 pt and wrapped into "To-day's progr…" beside a fixed 44 pt ring.
        // Capped so the cluster stays a cluster; the hero's session card keeps full scaling.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.homeHeroProgress.string)
        .accessibilityValue("\(completed) of \(total)")
    }

    /// A title + body pair for an empty state.
    private func message(title: String, body: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Label {
                Text(title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
            } icon: {
                Image(systemName: symbol)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
            }
            .accessibilityAddTraits(.isHeader)

            Text(body)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The "Open the week" row in an empty hero.
    private func openPlanLink(title: String) -> some View {
        NavigationLink {
            openPlan()
        } label: {
            Label(title, systemImage: "arrow.forward")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.onPrimaryContainer)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.sfPress)
    }
    /// The NO-PLAN hero, compact: icon, title, one line, and a full-width gradient "Build a study
    /// plan" button (52 pt, press style + haptic). There is no ring and no "Today" label because
    /// there are no sessions to show.
    private var compactNoPlan: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(alignment: .center, spacing: Spacing.s2) {
                Image(systemName: "calendar.badge.plus")
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .accessibilityHidden(true)

                Text(planEmptyTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
            }
            .accessibilityAddTraits(.isHeader)

            Text(planEmptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            NavigationLink {
                openPlan()
            } label: {
                Text(L10n.homeHeroBuildPlan.string)
                    .font(.sfTitleS)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Gradients.accentFill, in: .rect(cornerRadius: Radius.m, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                            .strokeBorder(.white.opacity(0.18), lineWidth: 0.75)
                    }
                    .shadow(color: ColorTokens.primary.opacity(0.25), radius: 10, y: 4)
            }
            .buttonStyle(.sfPress)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, Spacing.s3)
        .background(Gradients.heroBrand, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .sfHairline(radius: Radius.l)
        .shadow(
            color: .black.opacity(Elevation.card.opacity),
            radius: Elevation.card.radius,
            y: Elevation.card.y
        )
    }

}


// MARK: - Previews

private func previewSession(
    _ id: String,
    subject: String,
    minutes: Int = 45,
    status: StudySessionStatus = .pending
) -> StudySession {
    StudySession(id: id, subject: subject, estimatedMinutes: minutes, scheduledAt: .now, status: status)
}

#Preview("Today: sessions pending") {
    ScrollView {
        SFTodayCard(
            sessions: [
                previewSession("a", subject: "Data Structures: Trees"),
                previewSession("b", subject: "Chemistry: Flashcards", minutes: 30),
            ],
            hasLoaded: true, hasPlan: true, error: nil, progress: 0.33,
            detail: { "\($0.estimatedMinutes) min · 10:00" },
            onStart: { _ in }, onRetry: {}, openPlan: { AnyView(EmptyView()) },
            planEmptyTitle: "No plan yet",
            planEmptyBody: "Build a weekly plan around your subjects and deadlines."
        )
        .padding(Layout.screenMargin)
    }
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}

#Preview("Today: nothing scheduled") {
    ScrollView {
        SFTodayCard(
            sessions: [],
            hasLoaded: true, hasPlan: true, error: nil, progress: 0,
            detail: { _ in "" },
            onStart: { _ in }, onRetry: {}, openPlan: { AnyView(EmptyView()) },
            planEmptyTitle: "No plan yet",
            planEmptyBody: "Build a weekly plan around your subjects and deadlines."
        )
        .padding(Layout.screenMargin)
    }
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}

#Preview("Today: all done") {
    ScrollView {
        SFTodayCard(
            sessions: [
                previewSession("a", subject: "Data Structures: Trees", status: .completed),
                previewSession("b", subject: "Chemistry: Flashcards", status: .completed),
            ],
            hasLoaded: true, hasPlan: true, error: nil, progress: 1,
            detail: { _ in "" },
            onStart: { _ in }, onRetry: {}, openPlan: { AnyView(EmptyView()) },
            planEmptyTitle: "No plan yet",
            planEmptyBody: "Build a weekly plan around your subjects and deadlines."
        )
        .padding(Layout.screenMargin)
    }
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}

#Preview("Today: no plan") {
    ScrollView {
        SFTodayCard(
            sessions: [],
            hasLoaded: true, hasPlan: false, error: nil, progress: 0,
            detail: { _ in "" },
            onStart: { _ in }, onRetry: {}, openPlan: { AnyView(EmptyView()) },
            planEmptyTitle: "No plan yet",
            planEmptyBody: "Build a weekly plan around your subjects and deadlines."
        )
        .padding(Layout.screenMargin)
    }
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}

