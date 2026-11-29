//
//  CoachHomeView.swift
//  StudyForge
//
//  H01 — `73_Coach_Home_{M2}` (docs/03 §H, P0). Suggestions, the library-scope chip, the ask bar
//  and the student's conversations.
//

import SwiftUI

struct CoachHomeView: View {

    let container: AppContainer

    init(container: AppContainer) {
        self.container = container
    }

    var body: some View {
        CompanionHomeView(container: container)
    }
}

#Preview("H01 Coach home") {
    NavigationStack {
        CoachHomeView(container: .previewing())
    }
}
