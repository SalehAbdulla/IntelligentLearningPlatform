//
//  StudyDurationTests.swift
//  StudyForgeTests
//
//  F07 — how the progress dashboard words a study duration.
//
//  WHY THESE BOUNDARIES
//  --------------------
//  Every value here is a place the old whole-hours rounding was wrong, or a place a new one could
//  break: 45 minutes used to read "1 h" and 90 "2 h", 59/60 is where the hour starts, and 125 is
//  where a minute remainder has to survive past two whole hours. The split is asserted separately
//  from the wording so a language change cannot fail the arithmetic.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study duration (F07)")
struct StudyDurationTests {

    @Test("Minutes split into whole hours and a remainder, at every boundary")
    func splits() {
        let cases: [(minutes: Int, hours: Int, remainder: Int)] = [
            (0, 0, 0),
            (1, 0, 1),
            (45, 0, 45),
            (59, 0, 59),
            (60, 1, 0),
            (90, 1, 30),
            (120, 2, 0),
            (125, 2, 5),
        ]

        for item in cases {
            let parts = StudyDuration.parts(fromMinutes: item.minutes)
            #expect(parts.hours == item.hours, "\(item.minutes) min hours")
            #expect(parts.minutes == item.remainder, "\(item.minutes) min remainder")
            #expect(parts.totalMinutes == item.minutes)
            #expect(parts.isUnderAnHour == (item.hours == 0))
            #expect(parts.isWholeHours == (item.hours > 0 && item.remainder == 0))
        }
    }

    @Test("A negative duration cannot be studied time, so it reads as zero")
    func negativeIsZero() {
        #expect(StudyDuration.parts(fromMinutes: -30) == StudyDuration.Parts(hours: 0, minutes: 0))
        #expect(StudyDuration.text(fromMinutes: -30) == "0m")
    }

    @Test("Each shape reads as minutes, hours, or both")
    func wording() {
        #expect(StudyDuration.text(fromMinutes: 0) == "0m")
        #expect(StudyDuration.text(fromMinutes: 1) == "1m")
        #expect(StudyDuration.text(fromMinutes: 45) == "45m")
        #expect(StudyDuration.text(fromMinutes: 59) == "59m")
        #expect(StudyDuration.text(fromMinutes: 60) == "1h")
        #expect(StudyDuration.text(fromMinutes: 90) == "1h 30m")
        #expect(StudyDuration.text(fromMinutes: 120) == "2h")
        #expect(StudyDuration.text(fromMinutes: 125) == "2h 5m")
    }

    /// The wording above is the English catalogue's, and English is the only catalogue on this
    /// branch. This test states the same fact from the other side: each shape is produced by the
    /// key that names it, with the numbers in the right slots — which is what keeps a translated
    /// catalogue from being bypassed by a `String(format:)` in the formatter.
    @Test("The three shapes come from the three catalogue keys")
    func shapesUseTheirKeys() {
        #expect(StudyDuration.text(fromMinutes: 45) == L10n.progressDurationMinutes.string(45))
        #expect(StudyDuration.text(fromMinutes: 120) == L10n.progressDurationHours.string(2))
        #expect(StudyDuration.text(fromMinutes: 90)
            == L10n.progressDurationHoursMinutes.string(1, 30))
    }
}
