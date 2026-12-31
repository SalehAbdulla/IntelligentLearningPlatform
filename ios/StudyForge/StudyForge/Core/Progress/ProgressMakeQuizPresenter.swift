//
//  ProgressMakeQuizPresenter.swift
//  StudyForge
//
//  F07 G11 — the PRODUCTION consumer of `MakeQuizRouter`: the thing a tap actually reaches.
//
//  WHAT THIS ADDS THAT DID NOT EXIST
//  ---------------------------------
//  `MakeQuizRouter` resolves a topic to a material, and `MakeQuizPresenting` describes the one call the
//  composition must satisfy to open F05 — but nothing in the app implemented either. Every path ended at a
//  protocol with no conformer, so "Make quiz" was a model with no door. This is the conformer: it reads the
//  library, asks the router, and holds the answer the view presents.
//
//  WHY IT HOLDS A `MaterialStore` AND NOT A `QuizStore` OR AN `AIRouter`
//  ------------------------------------------------------------------
//  Deliberately narrow. Deciding WHICH material seeds the quiz needs the library and nothing else. The
//  generator itself needs F05's stores and the AI router, and those stay where they belong — the sheet F05
//  already owns (`ProgressMakeQuizSheet`), built by the composition. Keeping them out of this type is what
//  lets it be compiled and executed on Windows with a material store stub, which is how the tests below
//  actually run rather than being claimed.
//
//  DUPLICATE PRESENTATION
//  ----------------------
//  Two taps can arrive before the first library read returns — a double tap, or a tap on a row that is still
//  animating. Presenting twice would stack two generators over one screen, and saving the second quiz would
//  then look like a duplicate of the first. Three rules prevent it, and each has a test:
//
//    1. `requestQuiz` refuses while a resolve is in flight  (`isResolving`).
//    2. `requestQuiz` refuses while a route is already showing (`route != nil`).
//    3. `presentMakeQuiz` — the protocol entry point the composition may call directly — refuses while a
//       route is showing, so it is not a way around rule 2.
//
//  The route is cleared only by `dismiss()`, which is the sheet's own dismissal, so "a route is showing"
//  cannot outlive the screen it describes.
//

import Foundation

/// The live consumer behind F07's "Make quiz" control.
///
/// `@MainActor` because it drives SwiftUI presentation; `@Observable` so the sheet follows `route` without a
/// second binding to keep in step.
@MainActor
@Observable
final class ProgressMakeQuizPresenter: MakeQuizPresenting {

    /// What the screen should say about the last request, once it has stopped meaning "present this".
    ///
    /// `.ready` is recorded too, because the caller's message area must CLEAR when a request succeeds —
    /// leaving the previous "no material covers this" sentence on screen while a generator opens over it
    /// would describe the wrong tap.
    private(set) var outcome: MakeQuizOutcome?

    /// The route being presented. `nil` means no sheet. Drives `.sheet(item:)`.
    private(set) var route: MakeQuizRoute?

    /// True while the material library is being read.
    private(set) var isResolving = false

    /// How many sheets this presenter has opened.
    ///
    /// Exposed rather than inferred, because "the sheet is showing" is not the same claim as "the sheet was
    /// opened once": two opens followed by one dismissal leaves a single route and would pass a route-only
    /// assertion. This counts the transition.
    private(set) var presentations = 0

    private let materials: any MaterialStore

    init(materials: any MaterialStore) {
        self.materials = materials
    }

    // MARK: The tap

    /// Resolves a tapped weak topic and presents F05's generator when a material covers it.
    ///
    /// Never throws: a library read failure becomes `.storeUnavailable`, which the screen can state and
    /// retry. Nothing here writes, so there is no half-applied state to unwind.
    func requestQuiz(topic: String, subject: String?, mastery: Double) async {
        // RULES 1 AND 2. Checked before the read, not after it: a second tap must not even start a second
        // library pass while the first is deciding.
        guard route == nil, !isResolving else { return }

        isResolving = true
        defer { isResolving = false }

        let library: [Material]
        do {
            library = try await materials.all()
        } catch {
            // `.storeUnavailable`, never `.noSource`: see the case's own note.
            outcome = .storeUnavailable
            return
        }

        let resolution = MakeQuizRouter.resolve(
            topic: topic,
            subject: subject,
            mastery: mastery,
            materials: library
        )
        outcome = resolution

        if case let .ready(route) = resolution {
            presentMakeQuiz(route)
        }
    }

    // MARK: MakeQuizPresenting

    /// RULE 3 — the single place a sheet ever opens, and it opens at most once per route.
    func presentMakeQuiz(_ route: MakeQuizRoute) {
        guard self.route == nil else { return }
        self.route = route
        presentations += 1
    }

    /// The sheet closed. The route goes; `outcome` stays until the next request or `clearMessage()`.
    func dismiss() {
        route = nil
    }

    /// Drops the last message, for a screen that has shown it.
    func clearMessage() {
        outcome = nil
    }
}
