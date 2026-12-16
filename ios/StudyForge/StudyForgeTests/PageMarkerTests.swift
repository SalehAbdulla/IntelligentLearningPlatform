//
//  PageMarkerTests.swift
//  StudyForgeTests
//
//  The page boundary C10's reader splits on, and the one fact a citation cannot be rebuilt
//  without.
//
//  The case that matters most is the one with NO markers: a pasted note has no pages, and giving
//  it an invented "Page 1" would put a page number on a citation that has none.
//

import Testing
@testable import StudyForge

@Suite("Page markers")
struct PageMarkerTests {

    @Test("Text with no markers is one segment with no page")
    func noMarkers() {
        let segments = PageMarker.parse("Just some pasted notes.")

        #expect(segments.count == 1)
        #expect(segments.first?.page == nil)
        #expect(segments.first?.body == "Just some pasted notes.")
    }

    @Test("Markers split the text and keep their page numbers")
    func splitOnMarkers() {
        let text = "Cover\n" + PageMarker.forPage(1) + "First page\n" + PageMarker.forPage(2) + "Second page"
        let segments = PageMarker.parse(text)

        let pages = segments.compactMap(\.page)
        #expect(pages == [1, 2])
        #expect(segments.contains { $0.body.contains("Second page") })
    }

    @Test("The marker is printable, so extracted text stays inspectable")
    func markerIsGreppable() {
        #expect(PageMarker.forPage(7).contains("[page 7]"))
    }

    @Test("An empty string still yields one segment rather than nothing to draw")
    func emptyText() {
        let segments = PageMarker.parse("")

        #expect(segments.count == 1)
        #expect(segments.first?.page == nil)
    }
}
