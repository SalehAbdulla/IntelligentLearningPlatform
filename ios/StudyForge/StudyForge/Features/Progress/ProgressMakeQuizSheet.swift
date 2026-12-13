//
//  ProgressMakeQuizSheet.swift
//  StudyForge
//
//  F07 G11 — the thin bridge between a resolved `MakeQuizRoute` and F05's own generator.
//
//  WHAT THIS IS NOT
//  ----------------
//  It is not a quiz screen and not a second generation path. Every pixel, every phase and every write
//  belongs to F05's `QuizGenerateView`, which is opened here with `initialMaterial` set to the material
//  `WeaknessQuizPlanner` chose. F05's view model already accepts an optional source for exactly this case —
//  its header says a "make quiz" shortcut "would open with a material already chosen" — so F07 adds no
//  generation rule, no store and no second writer.
//
//  WHY THE STORES ARE PARAMETERS RATHER THAN `AppContainer`
//  ------------------------------------------------------
//  The same reason every other feature screen takes its stores: this file must not know how the app is
//  assembled, and a preview or a test can hand it a seeded library and an empty quiz store. The composition
//  supplies the three values from the container, which is the only place that knows them.
//

import SwiftUI

struct ProgressMakeQuizSheet: View {

    let route: MakeQuizRoute
    let materialStore: any MaterialStore
    let quizStore: any QuizStore
    let router: AIRouter

    var body: some View {
        // One line of real work: F05, seeded. `learningStyle` is left at the view's own default because the
        // student's style is F01's answer and is not carried on a weak topic.
        QuizGenerateView(
            initialMaterial: route.material,
            materialStore: materialStore,
            quizStore: quizStore,
            router: router
        )
    }
}
