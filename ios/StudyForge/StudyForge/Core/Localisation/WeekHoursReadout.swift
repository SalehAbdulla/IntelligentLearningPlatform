//
//  WeekHoursReadout.swift
//  StudyForge
//
//  Turns a weekly-hours figure into a readout, "1 hour a week", "2 hours a week",
//  "12 hours a week".
//
//  WHY THIS IS NOT JUST `L10n.x.string(hours)`
//  ------------------------------------------
//  Because the wording changes with the count, and the slider steps through every low
//  value: a student dragging it down passes through 1, 2 and 3. The form is chosen from
//  the count using the CLDR categories, and the catalogue supplies wording for each, so
//  the number and the noun agree.
//
//  The same reasoning as `TargetGrade`: the app reasons about the RULE, the catalogue holds
//  the words.
//

import Foundation

enum WeekHoursReadout {

    /// Which plural category a count falls into.
    ///
    /// Named for the CLDR categories rather than for their English names, because `few`
    /// and `many` do not map onto how English thinks about numbers.
    enum Form: Sendable, CaseIterable {
        case one
        case two
        case few
        case many

        /// The catalogue key carrying this form's wording.
        var key: L10n {
            switch self {
            case .one: .profileStudyGoalsHoursOne
            case .two: .profileStudyGoalsHoursTwo
            case .few: .profileStudyGoalsHoursFew
            case .many: .profileStudyGoalsHoursMany
            }
        }
    }

    /// The category for a count.
    ///
    /// Covers the slider's whole range (1–40). `2` is a category of its own, and 11+
    /// collapses into `many`; the 100+ case that CLDR sends back to `few` cannot occur
    /// here, which is why the range is asserted by the view rather than handled by a branch
    /// nothing can reach.
    static func form(for hours: Int) -> Form {
        switch abs(hours) {
        case 1: .one
        case 2: .two
        case 3...10: .few
        default: .many
        }
    }

    /// The readout for a count, in the device's language.
    static func string(for hours: Int) -> String {
        switch form(for: hours) {
        // `one` and `two` are fixed phrases: the number is part of the wording, so
        // repeating the digit would be wrong.
        case .one, .two: form(for: hours).key.string()
        case .few, .many: form(for: hours).key.string(hours)
        }
    }
}
