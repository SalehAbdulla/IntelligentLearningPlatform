//
//  AdminShellView.swift
//  StudyForge
//
//  The admin's card-based shell — `109_Home_Dashboard_Admin` (docs/03 §K, K01).
//
//  Same shape as `TutorShellView` and for the same measured reason: docs/03 §5 records that
//  DARK_109 carries no tab bar, so the admin home navigates through cards. `AdminDashboardView`
//  already ends in its "Manage" list; the study-tools card lands beneath it, because an
//  administrator still has their own materials and their own progress, and losing the student
//  bar must not take those away.
//

import SwiftUI

struct AdminShellView: View {

    let container: AppContainer

    var body: some View {
        NavigationStack {
            AdminDashboardView(
                container: container,
                studyTools: RoleShell.adminCards.studyTools
            )
            .navigationDestination(for: StudyTool.self) { tool in
                StudyToolDestinationView(tool: tool, container: container)
            }
            // F14: one stack, no tabs — any tapped notification lands here. Same reason as the
            // tutor shell.
            .notificationDestinationsAny(
                route: container.notificationRoute,
                container: container
            )
            // No navigation-bar profile button: the dashboard's own header carries the 44 pt
            // initials avatar (SFDashboardHeader) as the single profile tap, and a second one in
            // the bar would be two affordances for the same screen. The destination is unchanged
            // (`ProfileView(container:)`).
        }
        .tint(ColorTokens.primary)
        // Same reason as `TutorShellView`: the role shell paints the surface, so a short page does
        // not fall back to the system's background.
        .background(ColorTokens.surface)
    }
}

// MARK: - Previews

#Preview("Admin shell") {
    AdminShellView(container: .previewing(session: .demo(role: .admin)))
}
