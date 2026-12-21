//
//  SFTabBarTests.swift
//  StudyForgeTests
//
//  The tab bar's contract is small but load-bearing: five roots, in the order the design
//  draws them, each with copy that resolves and a symbol that exists. A tab whose title
//  renders `session.tab.study` or whose icon name is a typo is invisible in a build and
//  obvious on screen, the same failure mode `L10nTests` was written for.
//

import Testing
@testable import StudyForge

@Suite("Student tab bar")
struct SFTabBarTests {

    @Test("The spine is the design's five tabs, in order")
    func tabOrderMatchesTheDesign() {
        // docs/03 §5: Home · Library · Study · Progress · Profile. Order is behaviour:
        // it is what a thumb reaches for, and the sliding highlight travels across it.
        #expect(SFTab.allCases == [.home, .library, .study, .progress, .profile])
    }

    @Test("Every tab has resolved copy and a symbol", arguments: SFTab.allCases)
    func everyTabHasCopyAndASymbol(_ tab: SFTab) {
        #expect(!tab.title.isEmpty)
        // A missing catalogue entry resolves to the key itself, e.g. "session.tab.study".
        #expect(!tab.title.contains("."), "'\(tab.title)' looks like a raw localisation key")
        #expect(!tab.systemImage.isEmpty)
        #expect(!tab.selectedSystemImage.isEmpty)
    }

    @Test("Selection is distinguishable without colour for four of five tabs")
    func selectionHasAShapeChange() {
        // A filled glyph carries selection for everything except `sparkles`, which has no
        // fill variant. That one is distinguished by weight and the travelling capsule
        // instead, so the exception is deliberate and asserted rather than assumed.
        for tab in SFTab.allCases {
            if tab == .study {
                #expect(tab.systemImage == tab.selectedSystemImage)
            } else {
                #expect(
                    tab.systemImage != tab.selectedSystemImage,
                    "\(tab.rawValue) needs a filled variant so selection is not colour-only"
                )
            }
        }
    }
}
