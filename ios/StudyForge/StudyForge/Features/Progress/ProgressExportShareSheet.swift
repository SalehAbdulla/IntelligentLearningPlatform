//
//  ProgressExportShareSheet.swift
//  StudyForge
//
//  F07 G13 — present the system share sheet and report when it is FINISHED.
//
//  WHY NOT `ShareLink`
//  ------------------
//  `ShareLink` gives no completion callback. That left the exported file's lifetime to be inferred two
//  ways, and both are wrong: from a timer (a 600-second grace is a guess, not a fact), or from the view
//  disappearing (a share sheet can outlive the screen that offered it, and deleting the file then hands
//  the receiving app a truncated PDF).
//
//  `UIActivityViewController` reports `completionWithItemsHandler`, which fires on **completion and on
//  cancellation** — both mean the file is no longer needed. That callback is the ownership event this
//  screen was missing, so it is used instead of inferring one.
//
//  WHAT IT DOES NOT COVER
//  ----------------------
//  If the presentation is torn down before the handler runs (the app is killed mid-share), nothing is
//  reported. That case is covered by the store's refcounted hold plus its age sweep, not by pretending
//  the callback fired.
//

import SwiftUI
import UIKit

struct ProgressExportShareSheet: UIViewControllerRepresentable {

    /// The file being offered. Held by `ProgressExportFileStore` for as long as this presentation lives.
    let url: URL

    /// Called exactly once per presentation. `true` = an activity completed; `false` = cancelled,
    /// dismissed, or failed. The file is released in both cases, because neither leaves the app needing it.
    let onFinish: (Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        let coordinator = context.coordinator
        controller.completionWithItemsHandler = { _, completed, _, error in
            // SwiftUI can rebuild the controller; the sheet must still report only once.
            guard !coordinator.didFinish else { return }
            coordinator.didFinish = true
            onFinish(completed && error == nil)
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // `didFinish` and the handler closure access no view state, so a rebuild needs nothing here.
    }

    final class Coordinator {
        /// One report per presentation — a second `onFinish` would release a token that is already gone.
        var didFinish = false
    }
}
