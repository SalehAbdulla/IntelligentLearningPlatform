//
//  AdminDashboardView.swift
//  StudyForge
//
//  K01 — `109_Home_Dashboard_Admin_{M4}` (docs/03 §K, P0): the platform's numbers, a hero of the
//  two things that need attention, overview tiles, a usage row, and the way into the admin
//  surfaces — in the same visual language as the student Home and the Tutor Studio.
//
//  THE MODERATION COUNT IS READ BY THE VIEW
//  -----------------------------------------
//  `AdminDashboardViewModel` does not expose a moderation-queue count (it never reads
//  `ModerationStore`). Rather than change the view model, this view reads the count once itself, the
//  same way the student Home reads its unread-notifications count for the bell: a view-level
//  count, loaded in `.task`, with no protocol or model change.
//

import SwiftUI

// Accessibility: each tile reads as one element and the decorative glyph is hidden.

struct AdminDashboardView: View {

    @State private var viewModel: AdminDashboardViewModel

    private let container: AppContainer

    /// The app-level destinations the card shell keeps one tap away (`RoleShellView`). Empty by
    /// default, so K01's own preview and every existing call site are unchanged.
    private let studyTools: [StudyTool]

    /// The moderation queue count, read once by the view — see the file header. `nil` until the
    /// store answers, so the hero never claims a zero it has not read.
    @State private var moderationCount: Int?

    /// True once the view model's first load has finished, success or failure — the tiles show
    /// placeholders while it is false, a real zero only after it is true.
    @State private var hasLoaded = false

    /// Pushed by the header's avatar button (a plain Button, not a NavigationLink — the admin
    /// dashboard is a ScrollView but keeping both dashboards' headers identical avoids a
    /// link-chevron surprise if a List ever comes back).
    @State private var showProfile = false

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(container: AppContainer, studyTools: [StudyTool] = []) {
        self.container = container
        self.studyTools = studyTools
        _viewModel = State(initialValue: AdminDashboardViewModel(
            directory: container.adminDirectory,
            materials: container.materials,
            summaries: container.summaries,
            decks: container.decks,
            quizzes: container.quizzes,
            groups: container.groups,
            governor: container.ai.governor
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                header

                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await load() } })
                }

                attentionHero

                overviewTiles

                usageSection

                manageCard

                if !studyTools.isEmpty {
                    studyToolsChips
                }

                #if DEBUG
                SFDevelopmentCard(container: container)
                #endif
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Spacing.s3)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sfTopScrollEdge()
        // Bottom clearance = the home-indicator safe area + 24 pt (the last Manage row must clear
        // the indicator, not sit under it).
        .safeAreaPadding(.bottom, Spacing.s6)
        .task { await load() }
        // The header's avatar button's destination.
        .navigationDestination(isPresented: $showProfile) {
            ProfileView(container: container)
        }
    }

    /// Loads the dashboard and the moderation count together, and remembers the load finished.
    private func load() async {
        async let count = try? await container.moderation.reports().count
        await viewModel.load()
        moderationCount = await count
        hasLoaded = true
    }

    private var header: some View {
        SFDashboardHeader(
            title: L10n.adminDashboardTitle.string,
            subtitle: L10n.adminOverviewSubtitle.string,
            trailing: {
                // F14-b: the admin's header gets the same bell — the admin shell is card-based with
                // no tab bar, so this is the only route into the Notifications hub from here.
                // F14-b (revised 25 Dec 2026): the bell opens the inbox directly — the hub's
                // other two rows (preferences, scheduled reminders) now live on Profile.
                SFNotificationBell(
                    destination: AnyView(NotificationsInboxView(container: container)),
                    badge: container.notificationBadge
                )
            },
            avatar: (name: container.session?.displayName ?? "", action: { showProfile = true })
        )
    }

    // MARK: Hero — "Needs attention"

    /// The one hero: at-risk accounts and the moderation queue, as two tappable segments. When
    /// BOTH are zero it is a calm "All clear" state with a check and no buttons.
    ///
    /// The segments stack at accessibility sizes so neither label is truncated.
    @ViewBuilder
    private var attentionHero: some View {
        let atRisk = viewModel.atRiskCount
        let queue = moderationCount

        if hasLoaded, viewModel.error == nil, atRisk == 0, queue == 0 {
            heroCard {
                HStack(alignment: .top, spacing: Spacing.s3) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.success)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text(L10n.adminAllClearTitle.string)
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.textPrimary)
                        Text(L10n.adminAllClearBody.string)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        } else {
            heroCard {
                Text(L10n.adminNeedsAttention.string)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .textCase(.uppercase)
                    .accessibilityAddTraits(.isHeader)

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: Spacing.s3) {
                        atRiskSegment(atRisk)
                        Rectangle().fill(ColorTokens.hairline).frame(height: 1).accessibilityHidden(true)
                        queueSegment(queue)
                    }
                } else {
                    HStack(alignment: .center, spacing: Spacing.s4) {
                        atRiskSegment(atRisk)
                        Rectangle().fill(ColorTokens.hairline).frame(width: 1, height: 44).accessibilityHidden(true)
                        queueSegment(queue)
                    }
                }
            }
        }
    }

    private func atRiskSegment(_ count: Int?) -> some View {
        NavigationLink {
            AdminUsersView(
                store: container.adminDirectory,
                audit: container.aiConfigurations,
                actorName: container.session?.displayName ?? ""
            )
        } label: {
            segment(
                value: count.map(String.init) ?? "—",
                label: L10n.adminHeroAtRisk.string,
                systemImage: "person.badge.clock",
                tint: (count ?? 0) > 0 ? ColorTokens.warningText : ColorTokens.onPrimaryContainer
            )
        }
        .buttonStyle(.sfPress)
        .accessibilityLabel("\(L10n.adminHeroAtRisk.string): \(count.map(String.init) ?? "—"), \(L10n.adminOpensList.string)")
    }

    private func queueSegment(_ count: Int?) -> some View {
        NavigationLink {
            ModerationQueueView(
                store: container.moderation,
                audit: container.aiConfigurations,
                actorName: container.session?.displayName ?? ""
            )
        } label: {
            segment(
                value: count.map(String.init) ?? "—",
                label: L10n.adminHeroModeration.string,
                systemImage: "exclamationmark.bubble",
                tint: (count ?? 0) > 0 ? ColorTokens.warningText : ColorTokens.onPrimaryContainer
            )
        }
        .buttonStyle(.sfPress)
        .accessibilityLabel("\(L10n.adminHeroModeration.string): \(count.map(String.init) ?? "—"), \(L10n.adminOpensList.string)")
    }

    private func segment(value: String, label: String, systemImage: String, tint: Color) -> some View {
        HStack(alignment: .center, spacing: Spacing.s2) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Image(systemName: systemImage)
                    .font(.sfFootnote)
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
                Text(value)
                    .font(.sfTitleL)
                    .foregroundStyle(tint)
                    .contentTransition(.numericText())
                Text(label)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // The chevron: both segments are tap targets that open a list screen.
            Image(systemName: "chevron.right")
                .font(.sfCaption.weight(.semibold))
                .foregroundStyle(ColorTokens.onPrimaryContainer.opacity(0.7))
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
    }

    private func heroCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s5)
        .background(Gradients.heroBrand, in: .rect(cornerRadius: Radius.xl, style: .continuous))
        .sfHairline(radius: Radius.xl)
        .shadow(color: .black.opacity(Elevation.hero.opacity),
                radius: Elevation.hero.radius, y: Elevation.hero.y)
    }

    // MARK: Overview tiles

    /// Accounts, Active this week, AI generations today (a ring showing used / limit; the ring
    /// turns warning at the ceiling). Read-only metrics.
    ///
    /// · while loading → `.redacted(reason: .placeholder)` values
    /// · on error → "—" (with the retry banner above)
    /// · loaded zero → 0
    private var overviewTiles: some View {
        let error = viewModel.error != nil
        let columns = dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible(), spacing: Spacing.s3)]
            : [GridItem(.flexible(), spacing: Spacing.s3),
               GridItem(.flexible(), spacing: Spacing.s3),
               GridItem(.flexible(), spacing: Spacing.s3)]

        return LazyVGrid(columns: columns, spacing: Spacing.s3) {
            SFTile(
                value: error ? "—" : "\(viewModel.accountCount.formatted())",
                label: viewModel.kpiUsers,
                systemImage: "person.3",
                reserveTwoLabelLines: true,
                minHeight: 96
            )
            .redacted(reason: hasLoaded || error ? [] : .placeholder)

            SFTile(
                value: error ? "—" : "\(viewModel.activeThisWeek.formatted())",
                label: viewModel.kpiActive,
                systemImage: "clock.arrow.circlepath",
                reserveTwoLabelLines: true,
                minHeight: 96
            )
            .redacted(reason: hasLoaded || error ? [] : .placeholder)

            aiTile(error: error)
        }
    }

    /// AI generations today: the ring shows used / limit (9 / 15). The number turns the warning
    /// colour at the ceiling — and the ring's label says the same thing.
    private func aiTile(error: Bool) -> some View {
        let used = viewModel.usedToday
        let limit = viewModel.aiLimit
        let atCeiling = limit > 0 && used >= limit
        let fraction = limit > 0 ? Double(used) / Double(limit) : 0
        let ink = atCeiling ? ColorTokens.warningText : ColorTokens.textPrimary

        // The same structure as the other two tiles, top to bottom: glyph → number → label.
        // The AI tile's glyph is a 28 pt ring (no number inside it), then "9 / 15" as the figure,
        // then the label. The ring says "how much of the quota", the number says "of how much".
        return VStack(alignment: .leading, spacing: Spacing.s1) {
            SFRing(
                progress: fraction,
                size: 28,
                lineWidth: 4,
                label: L10n.adminAiTodayLabel.string,
                centerText: ""
            )
            .accessibilityHidden(true)

            Text(error ? "—" : "\(used) / \(limit)")
                .font(.sfTitleM)
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
                .redacted(reason: hasLoaded || error ? [] : .placeholder)

            Text(L10n.adminAiTodayLabel.string)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(2)
                .frame(minHeight: 32, alignment: .topLeading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Spacing.s4)
        .frame(minHeight: 96, alignment: .topLeading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(L10n.adminAiTodayLabel.string): \(used) / \(limit)")
    }

    // MARK: Platform usage

    /// Short horizontal row of compact cards (icon, number, label) for the five content kinds.
    ///
    /// When the platform really is empty (loaded, no error, all five counts zero), the scroller is
    /// replaced by ONE flat row that says so — five zero cards are five ways of saying "nothing".
    private var usageSection: some View {
        // Header to content: 10 pt. The `SFHScroll` inside used to add 4 pt of its own (8 + 4 =
        // 12); with that gone the stack states the 10 pt directly.
        VStack(alignment: .leading, spacing: 10) {
            SFSectionHeader(title: L10n.adminUsageHeading.string)

            if isUsageEmpty {
                Text(L10n.adminUsageEmpty.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.s4)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
                    .sfHairline(radius: Radius.l)
            } else {
                SFHScroll {
                    usageCard(label: L10n.libraryTitle.string, value: viewModel.materialCount, systemImage: "doc.text")
                    usageCard(label: L10n.adminUsageSummaries.string, value: viewModel.summaryCount, systemImage: "text.alignleft")
                    usageCard(label: L10n.adminUsageFlashcards.string, value: viewModel.deckCount, systemImage: "rectangle.stack")
                    usageCard(label: L10n.adminUsageQuizzes.string, value: viewModel.quizCount, systemImage: "checklist")
                    usageCard(label: L10n.adminUsageGroups.string, value: viewModel.groupCount, systemImage: "person.3")
                }
            }
        }
    }

    /// Loaded, no error, and every usage count is zero.
    private var isUsageEmpty: Bool {
        hasLoaded
            && viewModel.error == nil
            && viewModel.materialCount == 0 && viewModel.summaryCount == 0
            && viewModel.deckCount == 0 && viewModel.quizCount == 0 && viewModel.groupCount == 0
    }

    private func usageCard(label: String, value: Int, systemImage: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Image(systemName: systemImage)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)
            Text(hasLoaded ? value.formatted() : "—")
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            // The one label style for this row: caption, secondary, single line.
            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(Spacing.s3)
        .frame(width: 120, height: 88, alignment: .topLeading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .sfHairline(radius: Radius.l)
        .redacted(reason: hasLoaded || viewModel.error != nil ? [] : .placeholder)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(hasLoaded ? value.formatted() : "—")")
    }

    // MARK: Manage — one grouped card

    /// One grouped card: Accounts, AI settings, Moderation queue (count badge), Subjects and tags,
    /// Audit log. Broadcast was on this screen before and stays — it is a destination, not one the
    /// brief asked to remove.
    private var manageCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            SFSectionHeader(title: viewModel.manageHeading)

            SFGroupedCard {
                NavigationLink {
                    AdminUsersView(
                        store: container.adminDirectory,
                        audit: container.aiConfigurations,
                        actorName: container.session?.displayName ?? ""
                    )
                } label: {
                    SFGroupedRowLabel(title: viewModel.usersTitle, systemImage: "person.3")
                }
                .buttonStyle(.sfPress)

                SFGroupedDivider()

                NavigationLink {
                    AIAdminView(
                        store: container.aiConfigurations,
                        router: container.ai,
                        governor: container.ai.governor,
                        actorName: container.session?.displayName ?? ""
                    )
                } label: {
                    SFGroupedRowLabel(title: viewModel.aiTitle, systemImage: "slider.horizontal.3")
                }
                .buttonStyle(.sfPress)

                SFGroupedDivider()

                NavigationLink {
                    ModerationQueueView(
                        store: container.moderation,
                        audit: container.aiConfigurations,
                        actorName: container.session?.displayName ?? ""
                    )
                } label: {
                    SFGroupedRowLabel(title: viewModel.moderationTitle,
                                      systemImage: "exclamationmark.bubble",
                                      badgeCount: moderationCount)
                }
                .buttonStyle(.sfPress)

                SFGroupedDivider()

                NavigationLink {
                    TaxonomyManageView(
                        store: container.taxonomy,
                        audit: container.aiConfigurations,
                        actorName: container.session?.displayName ?? ""
                    )
                } label: {
                    SFGroupedRowLabel(title: viewModel.taxonomyTitle, systemImage: "tag")
                }
                .buttonStyle(.sfPress)

                SFGroupedDivider()

                NavigationLink {
                    AuditLogView(audit: container.aiConfigurations)
                } label: {
                    SFGroupedRowLabel(title: viewModel.auditLogTitle, systemImage: "list.bullet.rectangle")
                }
                .buttonStyle(.sfPress)

                SFGroupedDivider()

                NavigationLink {
                    BroadcastComposerView(
                        store: container.broadcasts,
                        audit: container.aiConfigurations,
                        directory: container.adminDirectory,
                        actorName: container.session?.displayName ?? ""
                    )
                } label: {
                    SFGroupedRowLabel(title: viewModel.broadcastTitle, systemImage: "megaphone")
                }
                .buttonStyle(.sfPress)
            }
        }
    }

    // MARK: Study tools (chips)

    /// Library, Study and Progress as the shared horizontal chip row — the same shape as the
    /// student Home, so the shell's `navigationDestination(for: StudyTool.self)` still resolves.
    private var studyToolsChips: some View {
        SFHScroll {
            ForEach(studyTools) { tool in
                NavigationLink(value: tool) {
                    HStack(spacing: Spacing.s2) {
                        Image(systemName: tool.systemImage)
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(ColorTokens.primary)
                            .accessibilityHidden(true)
                        Text(tool.title)
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, Spacing.s4)
                    .frame(minHeight: 48)
                    .background(ColorTokens.surfaceVariant, in: .capsule)
                    .sfHairline(radius: Radius.full)
                }
                .buttonStyle(.sfPress)
                .accessibilityLabel(tool.title)
            }
        }
    }
}

// MARK: - Previews

/// An admin container seeded from a staff fixture profile — the same builder `-demoStaffProfile`
/// uses. Loading is the natural first frame (`.task` runs after layout): the tiles show their
/// `.redacted` placeholders and then settle.
@MainActor
private func adminPreviewContainer(_ profile: DemoStaffProfile) -> AppContainer {
    AppContainer.demoOfflineStaff(profile)
}

#Preview("Admin: loading → empty (all zeros, all-clear)") {
    NavigationStack {
        AdminDashboardView(container: adminPreviewContainer(.adminEmpty),
                           studyTools: RoleShell.adminCards.studyTools)
    }
}

#Preview("Admin: busy") {
    NavigationStack {
        AdminDashboardView(container: adminPreviewContainer(.adminBusy),
                           studyTools: RoleShell.adminCards.studyTools)
    }
}

#Preview("Admin: all clear (0 at risk, 0 queued) + AI at ceiling") {
    NavigationStack {
        AdminDashboardView(container: adminPreviewContainer(.adminEdge),
                           studyTools: RoleShell.adminCards.studyTools)
    }
}

#Preview("Admin: AX3") {
    NavigationStack {
        AdminDashboardView(container: adminPreviewContainer(.adminBusy),
                           studyTools: RoleShell.adminCards.studyTools)
    }
    .dynamicTypeSize(.accessibility3)
}

#Preview("Admin: iPhone SE") {
    NavigationStack {
        AdminDashboardView(container: adminPreviewContainer(.adminBusy),
                           studyTools: RoleShell.adminCards.studyTools)
    }
    .previewDevice("iPhone SE (3rd generation)")
}
