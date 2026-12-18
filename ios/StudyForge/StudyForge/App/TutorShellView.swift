//
//  TutorShellView.swift
//  StudyForge
//
//  The tutor's card-based shell — `99_Home_Dashboard_Tutor` (docs/03 §J, J01).
//
//  WHY NO TAB BAR
//  --------------
//  `RoleShellView` keeps the reasoning; the short version is that docs/03 §5 measured DARK_99
//  and found no tab bar on it. The dashboard IS the navigation: KPI row, review banner, create
//  action, courses — and the study-tools card, which keeps a tutor's own library, companion and
//  progress reachable now that the bar is gone.
//
//  WHY THE DASHBOARD TAKES THE TOOLS AS A PARAMETER
//  ------------------------------------------------
//  `TutorDashboardView` is a `List` because J02's archive swipe needs one, and a `List` cannot
//  be composed from outside without changing what it is. So the shell passes the tools IN and
//  the dashboard appends them as one more row: the swipe behaviour, the row rhythm and the
//  content-width cap all keep working, and nothing in J01/J02 is re-implemented here.
//

import SwiftUI

struct TutorShellView: View {

    let container: AppContainer

    var body: some View {
        NavigationStack {
            TutorDashboardView(
                container: container,
                studyTools: RoleShell.tutorCards.studyTools
            )
            .navigationDestination(for: StudyTool.self) { tool in
                StudyToolDestinationView(tool: tool, container: container)
            }
            // F14: a tutor's shell has ONE stack and no tabs, so it is the only stack to show a
            // tapped notification's destination in — any target, not just one this tab owns.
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
        // The shell owns the surface for the whole role, exactly as the student spine's pages do.
        // Without this, a screen whose own content does not fill the window (J01's empty state) sat
        // on the system's black — seen on 15 Dec 2026.
        .background(ColorTokens.surface)
    }
}

// MARK: - Previews

#Preview("Tutor shell") {
    TutorShellView(container: .previewing(session: .demo(role: .tutor)))
}
