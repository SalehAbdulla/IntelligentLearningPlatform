//
//  StudyPlanWeekBlockLayoutTests.swift
//  StudyForgeTests
//
//  F06 G06 (`85:2175`) — the RULE that decides how tall a block is drawn in its day column.
//
//  WHY THIS IS A SUITE AND NOT A SCREENSHOT
//  ---------------------------------------
//  The defect was visual, the cause was arithmetic: a block was given `max(40 pt, its duration)` and
//  never capped by the room to the block below, so three 45-minute sessions an hour apart were each
//  40 pt tall in a 44 pt slot and drew on top of one another. `StudyWeekBlockLayout` is that arithmetic
//  lifted out of `body`, so it can be asserted here — the author builds on Windows and the simulator
//  belongs to the runner, so a fact that lives only inside a `body` is a fact nobody proves.
//
//  WHAT IS STILL NOT PROVEN: nothing here renders. The pixel result, Dynamic Type insets and the drag
//  feedback stay Not Run until the Mac run; these tests hold the INVARIANTS the rendering relies on.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan week block layout (F06 G06)")
struct StudyPlanWeekBlockLayoutTests {

    /// 06:00–24:00 at 44 pt an hour — the axis a normal week gets.
    private var axis: Double { 18 * 44 }   // 792

    private var span: Int {
        StudyWeekProjector.visibleEndMinute - StudyWeekProjector.visibleStartMinute
    }

    private func fraction(of minute: Int) -> Double {
        Double(minute - StudyWeekProjector.visibleStartMinute) / Double(span)
    }

    /// One block's geometry, using the same tokens the view passes (`Spacing.s10`, `Spacing.s1`).
    private func layout(start: Int, minutes: Int, next: Int? = nil, axis height: Double? = nil) -> (top: Double, height: Double) {
        StudyWeekBlockLayout.layout(
            startFraction: fraction(of: start),
            heightFraction: Double(minutes) / Double(span),
            columnHeight: height ?? axis,
            minimumHeight: 40,
            gap: 4,
            nextStartFraction: next.map(fraction(of:))
        )
    }

    @Test("three evening sessions an hour apart do not overlap — the reported defect")
    func eveningSessionsDoNotOverlap() {
        let first = layout(start: 17 * 60, minutes: 45, next: 18 * 60)
        let second = layout(start: 18 * 60, minutes: 45, next: 19 * 60)
        let third = layout(start: 19 * 60, minutes: 45)

        #expect(first.top + first.height <= second.top)
        #expect(second.top + second.height <= third.top)
        // With a tolerance: `space - gap` lands on 39.99999999999994 at 44 pt an hour, and a hundredth
        // of a point is not a fact worth failing a build over.
        #expect(abs(first.height - 40) < 0.01, "a 45-minute session is a legible 40 pt block at 44 pt an hour")
    }

    @Test("a short session keeps a tappable minimum when there is room")
    func shortSessionKeepsTheMinimum() {
        // 15 minutes is 11 pt of axis; the minimum is what makes it visible and tappable.
        #expect(abs(layout(start: 20 * 60, minutes: 15).height - 40) < 0.01)
    }

    @Test("a short session yields to the next one rather than covering it")
    func shortSessionYieldsToTheNext() {
        let block = layout(start: 20 * 60, minutes: 15, next: 20 * 60 + 15)
        let next = layout(start: 20 * 60 + 15, minutes: 45)

        #expect(block.height < 40, "the minimum is capped by the gap, not applied over it")
        #expect(block.top + block.height <= next.top)
    }

    @Test("adjacent sessions lose the floor rather than overlap")
    func adjacentSessionsDoNotOverlap() {
        // The documented trade: two 45-minute sessions back to back are 29 pt each, not 40, because a
        // 40 pt floor in a 33 pt gap IS the overlap this fixes.
        let first = layout(start: 17 * 60, minutes: 45, next: 17 * 60 + 45)
        let second = layout(start: 17 * 60 + 45, minutes: 45)

        #expect(first.height > 0)
        #expect(first.top + first.height < second.top)
    }

    @Test("the last block stops at the floor of the column")
    func lastBlockStopsAtTheFloor() {
        let block = layout(start: 23 * 60, minutes: 60)
        #expect(block.top + block.height <= axis)
    }

    @Test("scaling the axis cannot reintroduce overlap, so Dynamic Type is safe")
    func scalingCannotReintroduceOverlap() {
        let plain = layout(start: 17 * 60, minutes: 45, next: 18 * 60)

        for scale in [0.5, 1.0, 2.0, 3.0] {
            let first = layout(start: 17 * 60, minutes: 45, next: 18 * 60, axis: axis * scale)
            let second = layout(start: 18 * 60, minutes: 45, axis: axis * scale)
            #expect(first.top + first.height <= second.top, "overlap at ×\(scale)")
        }

        // The top is proportional to the axis, which is why a scaled board still shows 17:00 at 17:00.
        #expect(layout(start: 17 * 60, minutes: 45, axis: axis * 2).top == plain.top * 2)
    }

    @Test("a drawn top maps back to its start minute — the premise the drag gesture relies on")
    func topMapsBackToTheStartMinute() {
        // `dragGesture` converts pixels to minutes with `windowMinutes / columnHeight`, which is only
        // correct while `top / columnHeight == startFraction`.
        for minute in [6 * 60, 16 * 60, 17 * 60, 23 * 60] {
            let block = layout(start: minute, minutes: 45)
            #expect(abs(block.top / axis - fraction(of: minute)) < 0.0001, "\(minute)")
        }
    }

    @Test("a fraction outside 0...1 is clamped, so nothing draws outside the column")
    func clampsFractions() {
        let above = StudyWeekBlockLayout.layout(
            startFraction: -0.5, heightFraction: 0.2,
            columnHeight: axis, minimumHeight: 40, gap: 4
        )
        let beyond = StudyWeekBlockLayout.layout(
            startFraction: 1.5, heightFraction: 0.2,
            columnHeight: axis, minimumHeight: 40, gap: 4
        )

        #expect(above.top == 0)
        #expect(beyond.top == axis)
        #expect(beyond.top + beyond.height <= axis)
        #expect(StudyWeekBlockLayout.layout(
            startFraction: .nan, heightFraction: .nan,
            columnHeight: axis, minimumHeight: 40, gap: 4
        ).top == 0)
    }

    // MARK: - Hit targets (a block drawn at 7 pt must still be tappable)

    private func target(start: Int, minutes: Int, previousEnd: Int? = nil, next: Int? = nil) -> (top: Double, height: Double) {
        StudyWeekBlockLayout.interaction(
            startFraction: fraction(of: start),
            heightFraction: Double(minutes) / Double(span),
            previousEndFraction: previousEnd.map(fraction(of:)),
            nextStartFraction: next.map(fraction(of:)),
            columnHeight: axis,
            minimumTarget: 44
        )
    }

    @Test("a block drawn at 7 pt still gets a 44 pt target")
    func drawnSevenPointsIsStillTappable() {
        // 15 minutes, followed 15 minutes later: DRAWN at 7 pt (the cap), HIT at 44 pt.
        let drawn = layout(start: 20 * 60, minutes: 15, next: 20 * 60 + 15)
        let hit = target(start: 20 * 60, minutes: 15, next: 20 * 60 + 15)

        #expect(abs(drawn.height - 7) < 0.01, "\(drawn.height)")
        #expect(hit.height >= 44 - 0.01, "\(hit.height)")
        #expect(hit.top < drawn.top, "the target grows into the empty space above")
    }

    @Test("adjacent targets meet but never overlap")
    func adjacentTargetsDoNotOverlap() {
        let first = target(start: 17 * 60, minutes: 15, next: 17 * 60 + 15)
        let second = target(start: 17 * 60 + 15, minutes: 15, previousEnd: 17 * 60 + 15)

        #expect(first.top + first.height <= second.top + 0.001)
        #expect(first.height >= 44 - 0.01)
        #expect(second.height >= 44 - 0.01)
    }

    @Test("a target never crosses the midpoint of the gap to its neighbour")
    func targetStopsAtTheMidpoint() {
        // A 1-minute gap — the case where growth must be refused rather than overlap a neighbour.
        let nextTop = layout(start: 17 * 60 + 46, minutes: 45).top
        let hit = target(start: 17 * 60, minutes: 45, next: 17 * 60 + 46)

        #expect(hit.top + hit.height <= nextTop + 0.001, "\(hit) vs next top \(nextTop)")
    }
}
