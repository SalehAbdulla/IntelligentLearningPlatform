//
//  NotificationsInboxView.swift
//  StudyForge
//
//  M01 — `128_Notifications_Inbox_{M1}` (docs/03 §M, P0). The inbox, grouped by day, with type icons,
//  unread dots and swipe-to-mark-read.
//

import SwiftUI

// Accessibility: each row is one element whose value carries "unread", with the type icon and the unread
// dot hidden as decorative, and the empty state is a single statement.

struct NotificationsInboxView: View {

    @State private var viewModel: NotificationsInboxViewModel

    /// Resolves a notification's stored `target` into a screen. Injected because the inbox takes a
    /// store and a plan store, not the container — the same rule the library follows.
    private let destination: ((NotificationTarget) -> AnyView)?

    init(
        store: any NotificationStore,
        plans: any StudyPlanStore,
        destination: ((NotificationTarget) -> AnyView)? = nil,
        badge: (any AppBadgeWriting)? = nil,
        sharedBadge: NotificationBadgeModel? = nil,
        quizzes: (any QuizStore)? = nil,
        groups: (any GroupStore)? = nil,
        materials: (any MaterialStore)? = nil,
        decks: (any DeckStore)? = nil,
        staffAnnouncements: (any StaffAnnouncementStore)? = nil,
        recipient: UserSession? = nil
    ) {
        _viewModel = State(
            initialValue: NotificationsInboxViewModel(
                store: store,
                plans: plans,
                badge: badge ?? SystemAppBadge(),
                sharedBadge: sharedBadge,
                quizzes: quizzes,
                groups: groups,
                materials: materials,
                decks: decks,
                staffAnnouncements: staffAnnouncements,
                recipient: recipient
            )
        )
        self.destination = destination
    }

    /// F14-b — the **one** inbox an app screen pushes: wired from the container (store, plan store,
    /// target resolver, shared badge, folds, staff announcements and the recipient). Every door to
    /// "the notifications" (the bell, Profile's Notifications row, Settings' Notifications row) uses
    /// this, so tapping Notifications lands on the inbox itself rather than a menu of destinations.
    init(container: AppContainer) {
        self.init(
            store: container.notifications,
            plans: container.studyPlans,
            destination: { AnyView(NotificationTargetView(target: $0, container: container)) },
            sharedBadge: container.notificationBadge,
            quizzes: container.quizzes,
            groups: container.groups,
            materials: container.materials,
            decks: container.decks,
            staffAnnouncements: container.staffAnnouncements,
            recipient: container.session
        )
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if viewModel.isEmpty {
                emptyState
            } else {
                list
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.hasUnread {
                ToolbarItem(placement: .primaryAction) {
                    Button(viewModel.markAllReadTitle) {
                        Task { await viewModel.markAllRead() }
                    }
                }
            }
        }
        .task { await viewModel.load() }
    }

    private var list: some View {
        List {
            ForEach(viewModel.sections) { section in
                Section(section.title) {
                    ForEach(section.items) { notification in
                        // A row with a destination goes there; tapping it also marks it read, which
                        // is what a student means by opening it. The swipe action stays for the
                        // rows that have nowhere to land.
                        if let destination, let target = notification.target {
                            NavigationLink {
                                destination(target)
                            } label: {
                                row(notification)
                            }
                            .buttonStyle(.sfPressSilent)
                            .simultaneousGesture(TapGesture().onEnded {
                                Task { await viewModel.markRead(notification) }
                            })
                        } else {
                            row(notification)
                        }
                    }
                }
            }

            // Only present when the store says there is another page behind the rows on screen —
            // the Firestore store's first read stops at its page size (100), so the rest of a
            // longer inbox would otherwise be unreachable.
            if viewModel.hasMore || viewModel.isLoadingMore {
                Section {
                    Button {
                        Task { await viewModel.loadMore() }
                    } label: {
                        Text(viewModel.isLoadingMore ? viewModel.loadingMoreTitle : viewModel.loadMoreTitle)
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.primary)
                            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                    }
                    .disabled(viewModel.isLoadingMore)
                    .accessibilityAddTraits(.isButton)
                }
                .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private func row(_ notification: StudyNotification) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: notification.kind.symbolName)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .frame(minWidth: Spacing.s6, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                HStack(spacing: Spacing.s2) {
                    Text(notification.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(2)

                    // The dot is decorative; the row's accessibility value carries "unread" instead,
                    // so VoiceOver does not announce a shape.
                    if !notification.isRead {
                        Circle()
                            .fill(ColorTokens.primary)
                            .frame(width: Spacing.s2, height: Spacing.s2)
                            .accessibilityHidden(true)
                    }
                }

                Text(notification.body)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(notification.createdAt.formatted(date: .omitted, time: .shortened))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }

            Spacer(minLength: Spacing.s2)
        }
        .padding(.vertical, Spacing.s2)
        .opacity(notification.isRead ? 0.6 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(notification.title)
        .accessibilityValue(viewModel.accessibilityValue(for: notification))
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                Task { await viewModel.delete(notification) }
            } label: {
                Label(L10n.commonDelete.string, systemImage: "trash")
            }

            if !notification.isRead {
                Button {
                    Task { await viewModel.markRead(notification) }
                } label: {
                    Label(L10n.notificationMarkRead.string, systemImage: "envelope.open")
                }
                .tint(ColorTokens.primary)
            }
        }
    }

    /// The empty inbox — a designed screen, not a bare "Nothing new".
    ///
    /// A student (or a tutor) who lands here has nothing to act on, so the screen says what WILL
    /// arrive and why: a bell in a circle, the title and a one-line promise, then a card of the
    /// four things that show up in this inbox with an icon and a plain explanation of each, and a
    /// closing "You are all caught up." — so the empty state teaches instead of looking broken.
    private var emptyState: some View {
        ScrollView {
            VStack(spacing: Spacing.s6) {
                VStack(spacing: Spacing.s3) {
                    Image(systemName: "bell.badge")
                        .font(.sfTitleL)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(width: Spacing.s12 * 1.5, height: Spacing.s12 * 1.5)
                        .background(ColorTokens.primaryContainer, in: .circle)
                        .accessibilityHidden(true)

                    Text(viewModel.emptyTitle)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .multilineTextAlignment(.center)

                    Text(viewModel.emptyBody)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)

                VStack(alignment: .leading, spacing: Spacing.s4) {
                    emptyRow(
                        symbol: NotificationKind.studyReminder.symbolName,
                        title: L10n.notificationEmptyReminders.string,
                        detail: L10n.notificationEmptyRemindersDetail.string
                    )
                    emptyRow(
                        symbol: NotificationKind.quizDue.symbolName,
                        title: L10n.notificationEmptyQuiz.string,
                        detail: L10n.notificationEmptyQuizDetail.string
                    )
                    emptyRow(
                        symbol: NotificationKind.groupActivity.symbolName,
                        title: L10n.notificationEmptyGroups.string,
                        detail: L10n.notificationEmptyGroupsDetail.string
                    )
                    emptyRow(
                        symbol: NotificationKind.system.symbolName,
                        title: L10n.notificationEmptyAnnouncements.string,
                        detail: L10n.notificationEmptyAnnouncementsDetail.string
                    )
                }
                .padding(Spacing.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))

                Text(L10n.notificationEmptyFooter.string)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Spacing.s8)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
    }

    private func emptyRow(symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: symbol)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 28, height: 28)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                Text(detail)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("M01 Notifications inbox") {
    NavigationStack {
        NotificationsInboxView(
            store: InMemoryNotificationStore(seededWith: [
                StudyNotification(
                    kind: .studyReminder,
                    title: "Databases: normalisation",
                    body: "18:00: 45 min. Open your plan to start.",
                    target: .plan
                ),
                StudyNotification(
                    kind: .achievement,
                    title: "Five-day streak",
                    body: "You have studied every day this week.",
                    target: .progress,
                    isRead: true,
                    createdAt: .now.addingTimeInterval(-86_400)
                ),
            ]),
            plans: InMemoryStudyPlanStore()
        )
    }
}