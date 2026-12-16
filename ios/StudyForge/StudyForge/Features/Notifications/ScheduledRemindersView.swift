//
//  ScheduledRemindersView.swift
//  StudyForge
//
//  F14 — the reminders that are still to come (docs/03 §M, M03/M04).
//
//  WHY THE STUDENT NEEDS THIS SCREEN
//  --------------------------------
//  Reminders are set silently, 30 minutes before each session. That is the right default, but it
//  means the system can have four of them pending and the app never says so — so a student who
//  cancelled a session and still got a banner has no screen to look at and conclude "that is a bug".
//  This is that screen: what will fire, when, and how to stop one.
//
//  WHY EACH ROW CAN BE CANCELLED BUT NOT EDITED
//  --------------------------------------------
//  The fire time is derived (session start minus the approved lead), so "editing" a reminder would
//  mean editing the session — a different screen with different consequences. Cancel is the one
//  action that is genuinely about the reminder itself.
//

import SwiftUI

struct ScheduledRemindersView: View {

    @State private var model: ScheduledRemindersViewModel

    init(scheduler: any StudyReminderScheduler, now: @escaping () -> Date = { .now }) {
        _model = State(initialValue: ScheduledRemindersViewModel(scheduler: scheduler, now: now))
    }

    var body: some View {
        List {
            content

            Section {
                Text(L10n.notificationScheduledFooter.string)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .navigationTitle(L10n.notificationScheduledTitle.string)
        .task { await model.load() }
        .refreshable { await model.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .idle, .loading:
            // A bare spinner: the system localises its own "in progress" label, and our own wording
            // for "still loading" would be a string that says nothing.
            ProgressView()
                .frame(maxWidth: .infinity)
                .listRowSeparator(.hidden)

        case .empty:
            emptyState

        case .loaded(let reminders):
            Section {
                ForEach(reminders, id: \.id) { reminder in
                    row(reminder)
                }
            }

        case .failed(let error):
            failure(error)
        }
    }

    private func row(_ reminder: StudyReminderRequest) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(reminder.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                // The student's own clock and locale — "Wed 09:30" is what they will check against
                // their timetable, not a timestamp.
                Text(reminder.fireAt, format: .dateTime.weekday(.wide).hour().minute())
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: Spacing.s2)

            // Both the button and the swipe: the button is what VoiceOver and Switch Control can
            // reach, the swipe is what everyone else tries first.
            Button(role: .destructive) {
                Task { await model.cancel(id: reminder.id) }
            } label: {
                Image(systemName: "bell.slash")
                    .font(.sfBodyEmph)
                    .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(L10n.notificationScheduledCancel.string)
            .accessibilityHint(reminder.title)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                Task { await model.cancel(id: reminder.id) }
            } label: {
                Label(L10n.notificationScheduledCancel.string, systemImage: "bell.slash")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.s3) {
            Image(systemName: "bell.badge")
                .font(.system(.largeTitle))
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)

            Text(L10n.notificationScheduledEmptyTitle.string)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)

            Text(L10n.notificationScheduledEmptyBody.string)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.s6)
        .listRowSeparator(.hidden)
    }

    private func failure(_ error: AppError) -> some View {
        VStack(spacing: Spacing.s3) {
            Text(error.title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)

            Text(error.message)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Button(L10n.commonRetry.string) {
                Task { await model.load() }
            }
            .buttonStyle(.borderless)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.s6)
        .listRowSeparator(.hidden)
    }
}

#if DEBUG
/// Reports a fixed set of reminders, so the populated preview renders without awaiting a scheduling
/// call on the canvas.
private struct PreviewReminderScheduler: StudyReminderScheduler {
    let requests: [StudyReminderRequest]

    func schedule(_ request: StudyReminderRequest) async throws {}
    func cancelPending(ids: [String]) async throws {}
    func pendingIdentifiers() async throws -> [String] { requests.map(\.id) }
    func pendingRequests() async throws -> [StudyReminderRequest] { requests }
}

#Preview("Scheduled") {
    NavigationStack {
        ScheduledRemindersView(
            scheduler: PreviewReminderScheduler(requests: [
                StudyReminderRequest(
                    id: "reminder-a",
                    title: "Discrete Maths — graph theory review",
                    body: "Your session starts in 30 minutes.",
                    fireAt: .now.addingTimeInterval(20 * 60)
                ),
                StudyReminderRequest(
                    id: "reminder-b",
                    title: "Database Systems — normalisation exercises",
                    body: "Your session starts in 30 minutes.",
                    fireAt: .now.addingTimeInterval(2 * 3600)
                )
            ])
        )
    }
}

#Preview("Nothing scheduled") {
    NavigationStack {
        ScheduledRemindersView(scheduler: InMemoryStudyReminderScheduler())
    }
}
#endif

