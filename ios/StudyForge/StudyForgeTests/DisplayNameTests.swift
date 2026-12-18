//
//  DisplayNameTests.swift
//  StudyForgeTests
//
//  The greeting-name rule: skip a leading honorific, take the next word; fall back to the whole
//  display name when that would leave nothing.
//

import Testing
@testable import StudyForge

@Suite("Display name")
struct DisplayNameTests {

    @Test("A leading honorific is skipped", arguments: [
        ("Dr Ali Hassan", "Ali"),
        ("Dr. Ali Hassan", "Ali"),
        ("DR. Ali Hassan", "Ali"),
        ("Prof Fatima Khalil", "Fatima"),
        ("Prof. Fatima Khalil", "Fatima"),
        ("Mr. Omar", "Omar"),
        ("Mrs. Sara", "Sara"),
        ("Ms. Noor", "Noor"),
        ("Mx. Sami", "Sami"),
        ("Eng. Hassan", "Hassan"),
        ("Eng. Hassan Al-Sayed", "Hassan"),
    ])
    func honorificSkipped(input: String, expected: String) {
        #expect(DisplayName.greetingName(from: input) == expected)
    }

    @Test("Consecutive honorifics are all skipped",
          arguments: [("Prof. Dr. Lina Saleh", "Lina"), ("Dr. Eng. Omar", "Omar")])
    func multipleHonorifics(input: String, expected: String) {
        #expect(DisplayName.greetingName(from: input) == expected)
    }

    @Test("No honorific: the first word is the first name", arguments: [
        ("Saleh Abdulla", "Saleh"),
        ("Ali", "Ali"),
    ])
    func noHonorific(input: String, expected: String) {
        #expect(DisplayName.greetingName(from: input) == expected)
    }

    @Test("One-word name is the whole display name")
    func oneWord() {
        #expect(DisplayName.greetingName(from: "Ali") == "Ali")
        #expect(DisplayName.greetingName(from: "  Ali  ") == "Ali")
    }

    @Test("An Arabic name is returned as its first word, unchanged")
    func arabicName() {
        #expect(DisplayName.greetingName(from: "علي حسن") == "علي")
        #expect(DisplayName.greetingName(from: "فاطمة") == "فاطمة")
    }

    @Test("Empty or whitespace is returned as given — no fabricated greeting")
    func empty() {
        #expect(DisplayName.greetingName(from: "") == "")
        #expect(DisplayName.greetingName(from: "   ") == "   ")
    }

    @Test("Honorific only: fall back to the whole display name")
    func honorificOnly() {
        #expect(DisplayName.greetingName(from: "Dr") == "Dr")
        #expect(DisplayName.greetingName(from: "Dr.") == "Dr.")
    }

    @Test("A word that only looks like an honorific is kept as the name")
    func notAnHonorific() {
        // "Dra" / "Mrsa" are names, not honorifics; "Dr." inside a word is not stripped.
        #expect(DisplayName.greetingName(from: "Dra Tarek") == "Dra")
        #expect(DisplayName.greetingName(from: "Driss Amrani") == "Driss")
    }
}
