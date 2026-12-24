//
//  PromptAmbitionTests.swift
//  StudyForgeTests
//
//  B03's target grade was the wizard answer nothing read. These pin the one place it now
//  changes: the ambition line in the AI instructions (through `TargetGrade.ambition`).
//
//  The load-bearing rule is the `nil` case: a student who never answered B03 must get
//  BYTE-IDENTICAL instructions to before this directive existed.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Target grade in the AI prompt (B03)")
@MainActor
struct PromptAmbitionTests {

    private func context(grade: TargetGrade?) -> AIGenerationContext {
        AIGenerationContext(
            materialId: "m1",
            text: String(repeating: "Cells are the basic unit of life. ", count: 20),
            language: .english,
            learningStyle: .visual,
            targetGrade: grade
        )
    }

    @Test("With no target grade the directive is empty and the instructions are unchanged")
    func nilGradeAddsNothing() {
        #expect(PromptTemplates.ambitionDirective(nil) == "")

        let withNil = PromptTemplates.instructions(for: context(grade: nil))
        // No ambition wording leaks in, and the rest of the instructions are intact.
        #expect(!withNil.contains("The student is aiming"))
        #expect(withNil.contains("Use ONLY the material provided below"))
        #expect(withNil.contains(LearningStyle.visual.promptDirective))
    }

    @Test("Each grade adds its own ambition line to the instructions")
    func everyGradeGetsADirective() {
        for grade in TargetGrade.allCases {
            let directive = PromptTemplates.ambitionDirective(grade)
            #expect(!directive.isEmpty, "\(grade) has no directive")
            #expect(directive.contains(grade.displayName))
            #expect(PromptTemplates.instructions(for: context(grade: grade)).contains(directive))
        }
    }

    @Test("A higher target pushes harder — the directives differ by ambition, highest first")
    func higherAmbitionIsStronger() {
        let a = PromptTemplates.ambitionDirective(.a)
        let d = PromptTemplates.ambitionDirective(.d)

        #expect(a != d)
        #expect(a.contains("top grade"))
        #expect(d.contains("pass"))
        // The four grades produce four distinct directives (no two fold together).
        let all = Set(TargetGrade.allCases.map { PromptTemplates.ambitionDirective($0) })
        #expect(all.count == TargetGrade.allCases.count)
    }

    @Test("The container reads the saved target grade — and no grade before the profile is read")
    func containerReadsTargetGrade() async {
        let profile = MockProfileService(latency: .zero)
        let container = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedOut, latency: .zero),
            profile: profile,
            onboarding: InMemoryOnboardingStore()
        )
        #expect(container.targetGrade == nil)

        profile.seed(StoredProfile(
            university: "Bahrain Polytechnic",
            major: "Programming",
            year: 2,
            courseIds: ["IT8108"],
            learningStyle: .visual,
            weeklyStudyGoalHours: 12,
            targetGrade: .a
        ))
        await container.resolveProfile()
        #expect(container.targetGrade == .a)
    }
}
