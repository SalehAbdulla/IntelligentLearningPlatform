//
//  SFHeroSessionPager.swift
//  StudyForge
//
//  Today's sessions as horizontally paged cards inside the Home hero (step 4 of the Home
//  simplification). The first page is the next session with the Start button; the rest of
//  today's pending sessions follow, the next card peeking in from the right; page dots below.
//
//  REPLACES THE VERTICAL TIMELINE — the timeline listed the remaining sessions as rows under
//  the hero, which made the hero tall and pushed the rest of the dashboard down. As pages the
//  hero stays one card high and the swipe is obvious.
//

import SwiftUI

struct SFHeroSessionPager: View {

    /// Today's pending sessions, the next one first.
    let sessions: [StudySession]

    /// "45 min · 10:00" for a session — the view model owns the copy.
    let detail: (StudySession) -> String

    /// Opens the session's Start sheet.
    let onStart: (StudySession) -> Void

    @State private var currentID: StudySession.ID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var currentIndex: Int {
        sessions.firstIndex { $0.id == currentID } ?? 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.s3) {
                    ForEach(sessions) { session in
                        page(session)
                            // Each page is the hero's inner width minus a 28 pt peek, so the
                            // next card shows from the right.
                            .containerRelativeFrame(.horizontal) { length, _ in max(220, length - 28) }
                            .id(session.id)
                            .scrollTransition(.animated(Motion.respecting(Motion.smooth, reduceMotion: reduceMotion))) { content, phase in
                                content
                                    .scaleEffect(reduceMotion ? 1 : (phase.isIdentity ? 1 : 0.96))
                                    .opacity(phase.isIdentity ? 1 : 0.85)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollClipDisabled()
            .scrollPosition(id: $currentID)
            .onAppear { if currentID == nil { currentID = sessions.first?.id } }

            if sessions.count > 1 {
                SFPageDots(count: sessions.count, currentIndex: currentIndex)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
    }

    private func page(_ session: StudySession) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(session.subject)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(detail(session))
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            Button {
                onStart(session)
            } label: {
                Text(L10n.homeHeroStart.string)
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
            .accessibilityHint(L10n.homeHeroStartHint.string)
            .accessibilityLabel("\(L10n.homeHeroStart.string) — \(session.subject)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(session.subject)
        .accessibilityValue(detail(session))
    }
}

// MARK: - Previews

#Preview("SFHeroSessionPager") {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let sessions = [
        StudySession(subject: "Data Structures — Trees", estimatedMinutes: 45, scheduledAt: today.addingTimeInterval(10 * 3_600)),
        StudySession(subject: "Chemistry — Flashcards", estimatedMinutes: 30, scheduledAt: today.addingTimeInterval(14 * 3_600)),
        StudySession(subject: "Maths — Quiz 2", estimatedMinutes: 45, scheduledAt: today.addingTimeInterval(18 * 3_600)),
    ]

    SFHeroSessionPager(
        sessions: sessions,
        detail: { "\($0.estimatedMinutes) min · \($0.scheduledAt.formatted(date: .omitted, time: .shortened))" },
        onStart: { _ in }
    )
    .padding(Spacing.s5)
    .background(Gradients.heroBrand, in: .rect(cornerRadius: Radius.xl, style: .continuous))
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
