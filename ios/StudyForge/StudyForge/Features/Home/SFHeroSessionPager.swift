//
//  SFHeroSessionPager.swift
//  StudyForge
//
//  Today's sessions as horizontally paged cards inside the Home hero (step 4 of the Home
//  simplification). The first page is the next session with the Start button; the rest of
//  today's pending sessions follow as whole pages; page dots below.
//
//  REPLACES THE VERTICAL TIMELINE — the timeline listed the remaining sessions as rows under
//  the hero, which made the hero tall and pushed the rest of the dashboard down. As pages the
//  hero stays one card high and the swipe is obvious.
//
//  WHY ONE PAGE AT A TIME (no peek)
//  ---------------------------------
//  The first version sized each page to the hero's inner width MINUS 28 pt and used
//  `.viewAligned`, so the next card peeked in from the right — and its title and Start button
//  were CLIPPED by the card's edge ("ctures: Trees" from a left-clipped first page). On a 52 pt
//  full-width button a half-visible neighbour reads as a broken layout, not as an invitation.
//  So: each page is exactly the viewport width (`.containerRelativeFrame(.horizontal)`),
//  targets are `.paging` with 0 spacing, and the page's OWN content does the inner inset.
//  Exactly one page is on screen at a time.
//
//  THE BINDING
//  -----------
//  `.scrollPosition(id:)` is bound to a `State` seeded with the first session's id in `init`
//  (not set later in `onAppear`, which let the first layout start at an offset the pager then
//  had to correct). If the sessions array changes and the held id is gone, it resets to the new
//  first session so the pager never points at a page that no longer exists.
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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Preview-only start page: a scroll view ignores an id that is set before its first layout,
    /// so this is applied in `.onAppear` (after layout) — never by the app.
    private let previewStartPage: Int

    init(
        sessions: [StudySession],
        detail: @escaping (StudySession) -> String,
        onStart: @escaping (StudySession) -> Void,
        previewStartPage: Int = 0
    ) {
        self.sessions = sessions
        self.detail = detail
        self.onStart = onStart
        self.previewStartPage = previewStartPage
        // Start on the FIRST page, from the very first layout — not cleared to nil and fixed
        // up in `onAppear`, which is what allowed a negative starting offset.
        _currentID = State(initialValue: sessions.first?.id)
    }

    private var currentIndex: Int {
        sessions.firstIndex { $0.id == currentID } ?? 0
    }

    /// Whether the sessions can actually be swiped: more than one page.
    private var isPaged: Bool { sessions.count > 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(sessions) { session in
                        page(session)
                            // Exactly the viewport width — the pager is laid out inside the
                            // hero's padding, so `containerRelativeFrame` measures the card's
                            // INNER width and a page can never be wider than what shows.
                            .containerRelativeFrame(.horizontal, alignment: .leading)
                            .id(session.id)
                            .scrollTransition(
                                .animated(Motion.respecting(Motion.smooth, reduceMotion: reduceMotion))
                            ) { content, phase in
                                // Only the dimming: no scale, because a scaled page is a page
                                // whose edge shows inside its own slot.
                                content.opacity(reduceMotion ? 1 : (phase.isIdentity ? 1 : 0.6))
                            }
                    }
                }
                .scrollTargetLayout()
            }
            // `.paging`, not `.viewAligned`: one whole page at a time, never a snap that stops
            // with a neighbour overlapping the current one.
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $currentID)
            .scrollDisabled(!isPaged)
            // When the sessions change (a session completes, the plan reloads) and the held id
            // is no longer there, snap back to the new first page rather than to nowhere.
            .onChange(of: sessions.map(\.id)) { _, ids in
                if let currentID, ids.contains(currentID) { return }
                currentID = ids.first
            }
            // Preview / `-heroPage` only: a scroll view ignores an id set before its first layout,
            // so the non-zero start page is applied after layout. The app never passes one.
            .onAppear {
                guard previewStartPage > 0, sessions.indices.contains(previewStartPage) else { return }
                DispatchQueue.main.async {
                    currentID = sessions[previewStartPage].id
                }
            }

            if isPaged {
                SFPageDots(
                    count: sessions.count,
                    currentIndex: currentIndex,
                    onSelect: { index in
                        guard sessions.indices.contains(index) else { return }
                        withAnimation(Motion.respecting(Motion.snappy, reduceMotion: reduceMotion)) {
                            currentID = sessions[index].id
                        }
                    }
                )
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func page(_ session: StudySession) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(session.subject)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                // Two lines at most at standard sizes; at AX sizes the page grows taller rather
                // than truncating (a lineLimit of 2 at AX3 clipped "Data Structures: Trees" to
                // "Data Structures:…" — 26 Dec 2026).
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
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
            .accessibilityLabel("\(L10n.homeHeroStart.string): \(session.subject)")
        }
        // The page fills its slot and is top-aligned, so a shorter page does not shift the
        // Start button between pages.
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel(for: session))
        .accessibilityValue(detail(session))
        .accessibilityAdjustableAction { direction in
            // VoiceOver's swipe up/down moves between pages — the same move the swipe makes,
            // so a VoiceOver user is not trapped on page 1.
            switch direction {
            case .increment: goToPage(currentIndex + 1)
            case .decrement: goToPage(currentIndex - 1)
            @unknown default: break
            }
        }
    }

    /// "Session 1 of 3: Data Structures: Trees" — the one sentence a page announces.
    private func accessibilityLabel(for session: StudySession) -> String {
        let position = (sessions.firstIndex { $0.id == session.id } ?? 0) + 1
        return "Session \(position) of \(sessions.count): \(session.subject)"
    }

    private func goToPage(_ index: Int) {
        guard sessions.indices.contains(index) else { return }
        withAnimation(Motion.respecting(Motion.snappy, reduceMotion: reduceMotion)) {
            currentID = sessions[index].id
        }
    }
}

// MARK: - Previews

/// The three-session set every preview starts from. Titles are realistic so a long one wraps.
private let pagerPreviewSessions: [StudySession] = {
    let today = Calendar.current.startOfDay(for: .now)
    return [
        StudySession(subject: "Data Structures: Trees", estimatedMinutes: 45, scheduledAt: today.addingTimeInterval(10 * 3_600)),
        StudySession(subject: "Chemistry: Flashcards", estimatedMinutes: 30, scheduledAt: today.addingTimeInterval(14 * 3_600)),
        StudySession(subject: "Maths: Quiz 2", estimatedMinutes: 45, scheduledAt: today.addingTimeInterval(18 * 3_600)),
    ]
}()

/// Preview-only namespace: the detail closure lives on a type rather than as a global `let`,
/// because a free function value is not Sendable and strict concurrency refuses a global one.
private enum PagerPreview {
    static func detail(_ session: StudySession) -> String {
        "\(session.estimatedMinutes) min · \(session.scheduledAt.formatted(date: .omitted, time: .shortened))"
    }
}

/// The hero chrome the pager sits inside — same padding and gradient the real card uses.
private struct PagerPreviewCard<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        content()
            .padding(Spacing.s5)
            .background(Gradients.heroBrand, in: .rect(cornerRadius: Radius.xl, style: .continuous))
            .padding(Layout.screenMargin)
            .background(ColorTokens.surface)
            .preferredColorScheme(.dark)
    }
}

#Preview("Hero pager: 3 sessions") {
    PagerPreviewCard {
        SFHeroSessionPager(sessions: pagerPreviewSessions, detail: PagerPreview.detail, onStart: { _ in })
    }
}

#Preview("Hero pager: 1 session (no dots, no swipe)") {
    PagerPreviewCard {
        SFHeroSessionPager(sessions: Array(pagerPreviewSessions.prefix(1)), detail: PagerPreview.detail, onStart: { _ in })
    }
}

#Preview("Hero pager: 8 sessions") {
    let today = Calendar.current.startOfDay(for: .now)
    let eight = (0..<8).map { i in
        StudySession(subject: "Session \(i + 1): Subject", estimatedMinutes: 45,
                     scheduledAt: today.addingTimeInterval(Double(8 + i) * 3_600))
    }
    PagerPreviewCard {
        SFHeroSessionPager(sessions: eight, detail: PagerPreview.detail, onStart: { _ in })
    }
}

#Preview("Hero pager: page 2 (snapped)") {
    PagerPreviewCard {
        SFHeroSessionPager(sessions: pagerPreviewSessions, detail: PagerPreview.detail, onStart: { _ in },
                           previewStartPage: 1)
    }
}

#Preview("Hero pager: AX3") {
    PagerPreviewCard {
        SFHeroSessionPager(sessions: pagerPreviewSessions, detail: PagerPreview.detail, onStart: { _ in })
    }
    .dynamicTypeSize(.accessibility3)
}

#Preview("Hero pager: small phone (iPhone SE)") {
    PagerPreviewCard {
        SFHeroSessionPager(sessions: pagerPreviewSessions, detail: PagerPreview.detail, onStart: { _ in })
    }
    .previewDevice("iPhone SE (3rd generation)")
}
