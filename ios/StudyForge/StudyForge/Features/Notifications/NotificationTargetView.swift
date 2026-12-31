//
//  NotificationTargetView.swift
//  StudyForge
//
//  The deep-link table for F14: one notification target, one destination.
//
//  WHY IT IS A VIEW AND NOT A ROUTER
//  ---------------------------------
//  A router would need a navigation path the app does not keep — `RootView` mounts the shell and
//  each tab owns its own stack. So a tapped notification pushes its destination INSIDE the stack
//  the inbox is already in, which is also the behaviour a student expects: the back button returns
//  them to the inbox they came from.
//
//  `NotificationTarget` is the stored value (see `StudyNotification`), and this is the only place
//  that knows which screen each raw value means.
//

import SwiftUI

extension NotificationTarget: Identifiable {
    /// Needed so a tapped row can drive `navigationDestination(item:)` without a parallel enum.
    public var id: String { rawValue }
}

struct NotificationTargetView: View {

    let target: NotificationTarget
    let container: AppContainer

    var body: some View {
        switch target {
        case .flashcards:
            DeckListView(
                materialStore: container.materials,
                deckStore: container.decks,
                router: container.ai
            )
        case .quiz:
            QuizListView(
                materialStore: container.materials,
                quizStore: container.quizzes,
                router: container.ai
            )
        case .plan:
            StudyPlanView(store: container.studyPlans)
        case .group:
            GroupListView(
                store: container.groups,
                materials: container.materials,
                quizzes: container.quizzes,
                me: container.session?.displayName ?? ""
            )
        case .progress:
            ProgressDashboardView(
                materials: container.materials,
                decks: container.decks,
                quizzes: container.quizzes,
                studyPlans: container.studyPlans,
                profile: container.profile,
                // The coach store backs the Study tools card's Study companion row here too: this
                // destination is a second way into Progress, and a row that read "None yet" from one
                // entrance and a real count from the other would be the same screen disagreeing with
                // itself.
                coach: container.coach
            )
        }
    }
}
