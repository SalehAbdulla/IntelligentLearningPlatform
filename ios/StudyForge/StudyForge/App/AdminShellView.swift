//
//  AdminShellView.swift
//  StudyForge
//
//  The admin's shell — five tabs of the admin's OWN bar (AdminTab), `109_Home_Dashboard_Admin`
//  (docs/03 §K, K01) as the Dashboard tab.
//
//  WHY ITS OWN TABS AND NOT THE STUDENT SPINE
//  ------------------------------------------
//  The student bar is Home · Library · Study · Progress · Profile; three of those are the
//  student's revision tools and are not an administrator's job. The admin tabs are the five
//  surfaces K01's own Manage list leads to: Dashboard, Users, Moderation, Broadcast, Profile.
//  Taxonomy, AI settings and the audit log stay one tap deeper, on the Dashboard's Manage card.
//
//  Same construction as `TutorShellView`: a `TabView` whose four regular tabs sit either side
//  of the raised centre (Profile), the system bar hidden and `SFTabBar` drawing the glass bar
//  on the shared selection binding. Each tab is its own `NavigationStack`, so switching away
//  and back keeps where you were; tapping the current tab returns to its root.
//

import SwiftUI

struct AdminShellView: View {

    let container: AppContainer

    /// The one selection shared by the TabView and the bar.
    @State private var selection: AdminTab

    /// The bar's measured height; zero until its first layout.
    @State private var tabBarHeight: CGFloat = 0

    /// Per-tab reselect token: bumping it rebuilds that tab's `NavigationStack` at its root.
    @State private var tabRootToken: [AdminTab: Int] = [:]

    private func rootID(_ tab: AdminTab) -> Int { tabRootToken[tab, default: 0] }
    private func reselected(_ tab: AdminTab) { tabRootToken[tab, default: 0] += 1 }

    init(container: AppContainer) {
        self.container = container
        _selection = State(initialValue: Self.debugStartingTab ?? .dashboard)
    }

    /// DEBUG only: open on a given tab — `-tab users|moderation|broadcast|profile`.
    private static var debugStartingTab: AdminTab? {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let flag = arguments.firstIndex(of: "-tab"),
           arguments.index(after: flag) < arguments.endIndex,
           let tab = AdminTab(rawValue: arguments[arguments.index(after: flag)].lowercased()) {
            return tab
        }
        #endif
        return nil
    }

    /// Space each page reserves beneath it so nothing lands under the bar — the bar's height
    /// plus the centre circle's lift plus a gutter, exactly as the student and tutor shells.
    private var contentClearance: CGFloat {
        tabBarHeight > 0
            ? tabBarHeight + SFTabBar<AdminTab>.studyButtonLift + Spacing.s3
            : Layout.floatingBarClearance
    }

    private var actorName: String { container.session?.displayName ?? "" }


    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                AdminDashboardView(container: container)
                    .notificationDestinationsAny(route: container.notificationRoute, container: container)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            SFNotificationBell(
                                destination: AnyView(NotificationsInboxView(container: container)),
                                badge: container.notificationBadge
                            )
                        }
                    }
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(AdminTab.dashboard)
            .id(rootID(.dashboard))

            NavigationStack {
                AdminUsersView(
                    store: container.adminDirectory,
                    audit: container.aiConfigurations,
                    actorId: container.session?.id ?? "",
                    actorName: actorName,
                    recovery: container.adminRecovery,
                    auth: container.auth,
                    actorRole: container.session?.role ?? .student
                )
                    .notificationDestinationsAny(route: container.notificationRoute, container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(AdminTab.users)
            .id(rootID(.users))

            NavigationStack {
                ModerationQueueView(
                    store: container.moderation,
                    audit: container.aiConfigurations,
                    actorName: actorName,
                    actorRole: container.session?.role ?? .student
                )
                    .notificationDestinationsAny(route: container.notificationRoute, container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(AdminTab.moderation)
            .id(rootID(.moderation))

            NavigationStack {
                BroadcastComposerView(store: container.broadcasts,
                                      audit: container.aiConfigurations,
                                      directory: container.adminDirectory,
                                      actorName: actorName)
                    .notificationDestinationsAny(route: container.notificationRoute, container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(AdminTab.broadcast)
            .id(rootID(.broadcast))

            NavigationStack {
                ProfileView(container: container)
                    .notificationDestinationsAny(route: container.notificationRoute, container: container)
            }
            .toolbar(.hidden, for: .tabBar)
            .contentMargins(.bottom, contentClearance, for: .scrollContent)
            .sfTopScrollEdge()
            .tag(AdminTab.profile)
            .id(rootID(.profile))
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            SFTabBar(selection: $selection, centre: .adminProfile, onReselect: { reselected($0) })
        }
        .onPreferenceChange(TabBarHeightPreferenceKey.self) { tabBarHeight = $0 }
        .environment(\.floatingBarClearance, contentClearance)
        .tint(ColorTokens.primary)
        .background(ColorTokens.surface)
        .onChange(of: container.notificationRoute.pending, initial: true) { _, pending in
            guard let pending else { return }
            if pending.adminTab != selection { selection = pending.adminTab }
        }
    }
}

// MARK: - Notification routing

extension NotificationTarget {

    /// The admin tab that owns a tapped notification's destination — the Dashboard, which hosts
    /// the inbox and the moderation queue.
    var adminTab: AdminTab { .dashboard }
}

// MARK: - Previews

#Preview("Admin shell") {
    AdminShellView(container: .previewing(session: .demo(role: .admin)))
}
