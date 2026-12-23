//
//  MotionTests.swift
//  StudyForgeTests
//
//  H-5 — Reduce Motion: every animation in the app goes through `Motion.respecting`, which swaps
//  the given animation for a quick cross-fade when Reduce Motion is on. That rule was used in
//  30 places but never pinned by a test, so the one place that could silently stop honouring it
//  was the helper itself — this suite guards it.
//

import SwiftUI
import Testing
@testable import StudyForge

@Suite("Motion respecting Reduce Motion (H-5)")
struct MotionTests {

    @Test("With Reduce Motion off, the requested animation is used unchanged")
    func offUsesTheAnimation() {
        let resolved = Motion.respecting(Motion.bouncy, reduceMotion: false)
        #expect(String(describing: resolved) == String(describing: Motion.bouncy))
    }

    @Test("With Reduce Motion on, the animation is replaced by the short cross-fade — not the bouncy one")
    func onReplacesWithCrossFade() {
        let resolved = Motion.respecting(Motion.bouncy, reduceMotion: true)
        #expect(String(describing: resolved) != String(describing: Motion.bouncy))
        #expect(String(describing: resolved) == String(describing: Motion.respecting(Motion.smooth, reduceMotion: true)),
                "every animation resolves to the same quick cross-fade when Reduce Motion is on")
    }
}
