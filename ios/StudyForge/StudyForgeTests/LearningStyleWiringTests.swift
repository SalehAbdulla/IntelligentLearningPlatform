//
//  LearningStyleWiringTests.swift
//  StudyForgeTests
//
//  B02 answers "how should we explain things?" — and the review asked whether the answer is
//  actually used anywhere. It was NOT: every generator took its `learningStyle` parameter
//  default (`.visual`), so the saved answer changed nothing in what the AI produced. This
//  suite pins the one read that closes the loop (`AppContainer.learningStyle`).
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Learning style wiring (B02)")
@MainActor
struct LearningStyleWiringTests {

    private func container(profile: MockProfileService) -> AppContainer {
        AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedOut, latency: .zero),
            profile: profile,
            onboarding: InMemoryOnboardingStore()
        )
    }

    @Test("With no profile read yet the container falls back to the default style")
    func noProfileIsTheDefault() {
        let container = container(profile: MockProfileService(latency: .zero))
        #expect(container.learningStyle == .visual)
    }

    @Test("The container reads the style the profile saved — not the default")
    func containerReadsTheSavedStyle() async {
        let profile = MockProfileService(latency: .zero)
        profile.seed(StoredProfile(
            university: "Bahrain Polytechnic",
            major: "Programming",
            year: 2,
            courseIds: ["IT8108"],
            learningStyle: .kinesthetic,
            weeklyStudyGoalHours: 12,
            targetGrade: .a
        ))
        let container = container(profile: profile)

        await container.resolveProfile()

        #expect(container.learningStyle == .kinesthetic)
    }

    @Test("Each style ends up in the prompt directive the generators read")
    func everyStyleHasADirective() {
        // The wiring is only useful if the value changes what the model is told.
        let directives = LearningStyle.allCases.map(\.promptDirective)
        #expect(Set(directives).count == LearningStyle.allCases.count)
        for directive in directives { #expect(!directive.isEmpty) }
    }
}
