//
//  PersonNameTests.swift
//  StudyForgeTests
//
//  Sprint 2 split A05's single "full name" field into two. These tests pin the rules that make
//  the split worth doing: a half that is blank, absurdly long, or contains something that is not
//  part of a name is refused, while the shapes real names actually take — compound, hyphenated,
//  apostrophised, Arabic — are accepted.
//

import Testing
@testable import StudyForge

@Suite("Person name")
struct PersonNameTests {

    // MARK: - Accepted

    @Test("Ordinary, compound, hyphenated and apostrophised names are accepted", arguments: [
        ("Sara", "Ali"),
        ("Mohammed", "Al Madhoon"),
        ("Abdulla", "Al-Mansoori"),
        ("Fatema", "O'Brien"),
        ("Shahad", "Ashoor"),
        // Not an English-only rule: `isLetter` is true for every script.
        ("سارة", "علي"),
        ("Ζωή", "Παπαδοπούλου"),
    ])
    func acceptsRealNames(first: String, last: String) throws {
        let name = try PersonName.validated(firstName: first, lastName: last)
        #expect(name.firstName == first)
        #expect(name.lastName == last)
    }

    @Test("Surrounding and doubled whitespace is normalised, not stored")
    func normalisesWhitespace() throws {
        let name = try PersonName.validated(firstName: "  Sara   ", lastName: "  Al   Ali ")
        #expect(name.firstName == "Sara")
        #expect(name.lastName == "Al Ali")
        #expect(name.displayName == "Sara Al Ali")
    }

    @Test("The display name composes from the two halves, so existing screens are untouched")
    func composesDisplayName() {
        let name = PersonName(firstName: "New", lastName: "Student")
        #expect(name.displayName == "New Student")
    }

    // MARK: - Rejected

    @Test("A blank half is refused, and the message names the field")
    func rejectsBlankHalves() {
        #expect(PersonName.problem(in: "   ", field: .firstName) == "Enter your first name.")
        #expect(PersonName.problem(in: "", field: .lastName) == "Enter your last name.")

        #expect(throws: AuthError.invalidName(reason: "Enter your first name.")) {
            try PersonName.validated(firstName: " ", lastName: "Ali")
        }
        #expect(throws: AuthError.invalidName(reason: "Enter your last name.")) {
            try PersonName.validated(firstName: "Sara", lastName: " ")
        }
    }

    @Test("Digits and symbols are refused — they are not part of a name")
    func rejectsNonNameCharacters() {
        for bad in ["Sara1", "@sara", "Sara!", "Ali_", "<script>"] {
            #expect(
                PersonName.problem(in: bad, field: .firstName)
                    == "Names can contain letters, spaces, hyphens and apostrophes.",
                "\(bad) should be refused"
            )
        }
    }

    @Test("A name longer than the limit is refused rather than truncated")
    func rejectsOverlongNames() {
        let long = String(repeating: "a", count: PersonName.maximumFieldLength + 1)
        #expect(
            PersonName.problem(in: long, field: .firstName)
                == "Keep it under \(PersonName.maximumFieldLength) characters."
        )
        let atLimit = String(repeating: "a", count: PersonName.maximumFieldLength)
        #expect(PersonName.problem(in: atLimit, field: .firstName) == nil)
    }
}
