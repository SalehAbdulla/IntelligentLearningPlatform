//
//  AuthInputTests.swift
//  StudyForgeTests
//
//  Tests for the credential rules every AuthService shares.
//
//  These matter more than they look: this validation runs BEFORE any network call, so
//  it is the only thing standing between a typo and a confusing server error — and it
//  is shared, so the mock cannot silently accept input production would reject.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Auth input validation")
struct AuthInputTests {

    // MARK: - Accepted

    @Test("Well-formed credentials pass", arguments: [
        ("sara@studyforge.test", "Password1"),
        ("a.b-c_d@sub.domain.ac.uk", "longenoughpw"),
        ("student+tag@university.edu", "correct horse battery"),
        ("  padded@example.com  ", "Password1"),
    ])
    func acceptsValidCredentials(email: String, password: String) throws {
        try AuthInput.validate(email: email, password: password)
    }

    @Test("Trimmed whitespace around an email is tolerated, since users paste addresses")
    func trimsEmailWhitespace() throws {
        try AuthInput.validate(email: "\tsara@studyforge.test \n", password: "Password1")
    }

    @Test("A password exactly at the minimum length is accepted")
    func acceptsMinimumLengthPassword() throws {
        let password = String(repeating: "a", count: AuthInput.minimumPasswordLength)
        try AuthInput.validate(email: "sara@studyforge.test", password: password)
    }

    @Test("Spaces inside a password are allowed — they are legitimate and strong")
    func allowsSpacesInPassword() throws {
        try AuthInput.validate(email: "sara@studyforge.test", password: "correct horse")
    }

    // MARK: - Rejected

    @Test("Malformed addresses are rejected", arguments: [
        "no-at-sign",
        "@nolocal.com",
        "no-domain@",
        "no-dot@domain",
        "trailing-dot@domain.",
        "leading-dot@.domain.com",
        "two@at@signs.com",
        "has space@domain.com",
        "",
        "a@b",
    ])
    func rejectsMalformedEmails(email: String) {
        #expect(AuthInput.isPlausibleEmail(email) == false, "\(email) should be rejected")
        #expect(throws: AuthError.invalidEmail) {
            try AuthInput.validate(email: email, password: "Password1")
        }
    }

    // MARK: - Domain quality (Sprint 2)

    @Test("A well-formed address on an invented domain is refused, and the reason is the domain")
    func rejectsInventedDomains() {
        // The case that started this: it looks like an email, it passes every structural check,
        // and it belongs to nobody. `gg.com` is a two-letter registrable label.
        #expect(AuthInput.emailProblem("ggg@gg.com") == .domainLooksInvented)
        #expect(AuthInput.isPlausibleEmail("ggg@gg.com") == false)
        #expect(throws: AuthError.implausibleEmailDomain) {
            try AuthInput.validate(email: "ggg@gg.com", password: "Password1")
        }

        for address in ["a@b.co", "user@x.co", "me@1.com", "test@ab.com"] {
            #expect(AuthInput.emailProblem(address) == .domainLooksInvented, "\(address)")
        }
    }

    @Test("Throwaway-mail domains are refused")
    func rejectsDisposableDomains() {
        for address in ["user@mailinator.com", "x@yopmail.com", "a@10minutemail.com"] {
            #expect(AuthInput.emailProblem(address) == .domainLooksInvented, "\(address)")
        }
    }

    @Test("Multi-label suffixes are handled: the registrable label is the third from the end")
    func handlesTwoLabelSuffixes() {
        // The trap: a naive "3+ characters before the dot" rule reads `ac` in `ac.uk` and refuses
        // every university address in the country while accepting `ggg@gg.com`.
        for address in [
            "student@university.ac.uk",
            "sara@cs.ox.ac.uk",
            "admin@company.co.uk",
            "x@school.edu.au",
            "y@example.com.bh",
        ] {
            #expect(AuthInput.emailProblem(address) == nil, "\(address) should be accepted")
        }
    }

    @Test("Genuinely short but real domains are allowlisted rather than rejected")
    func allowsKnownShortDomains() {
        for address in ["me@x.com", "me@me.com", "u@qq.com"] {
            #expect(AuthInput.emailProblem(address) == nil, "\(address)")
        }
    }

    @Test("The demo accounts still validate — the assessment depends on them")
    func demoAccountsStillValidate() {
        for address in [
            "student@studyforge.test",
            "tutor@studyforge.test",
            "group@studyforge.test",
            "admin@studyforge.test",
        ] {
            #expect(AuthInput.emailProblem(address) == nil, "\(address)")
        }
    }

    @Test("An address one label long, or with a numeric TLD, is malformed rather than invented")
    func distinguishesMalformedFromInvented() {
        #expect(AuthInput.emailProblem("sara@localhost") == .malformed)
        #expect(AuthInput.emailProblem("sara@example.123") == .malformed)
        #expect(AuthInput.emailProblem("sara@-example.com") == .malformed)
        #expect(AuthInput.emailProblem(".sara@example.com") == .malformed)
        #expect(AuthInput.emailProblem("sara.@example.com") == .malformed)
        #expect(AuthInput.emailProblem("sa..ra@example.com") == .malformed)
    }

    @Test("A password one character below the minimum is rejected")
    func rejectsPasswordBelowMinimum() {
        let password = String(repeating: "a", count: AuthInput.minimumPasswordLength - 1)

        do {
            try AuthInput.validate(email: "sara@studyforge.test", password: password)
            Issue.record("expected a weakPassword error")
        } catch let error as AuthError {
            guard case .weakPassword = error else {
                Issue.record("expected weakPassword, got \(error)")
                return
            }
        } catch {
            Issue.record("expected an AuthError, got \(error)")
        }
    }

    @Test("We require more than Firebase's own 6-character minimum")
    func stricterThanFirebase() {
        // Firebase accepts 6. Accepting the server's floor would mean shipping the
        // weakest thing that happens to work rather than a considered rule.
        #expect(AuthInput.minimumPasswordLength > 6)

        let firebaseWouldAccept = String(repeating: "a", count: 6)
        #expect(throws: (any Error).self) {
            try AuthInput.validate(email: "sara@studyforge.test", password: firebaseWouldAccept)
        }
    }

    @Test("An empty password is rejected")
    func rejectsEmptyPassword() {
        #expect(throws: (any Error).self) {
            try AuthInput.validate(email: "sara@studyforge.test", password: "")
        }
    }

    @Test("Email is checked before password, so the first error is the one to fix first")
    func emailIsValidatedFirst() {
        // Both are wrong; the user should be told about the email, because fixing the
        // password first would still leave a failing form.
        do {
            try AuthInput.validate(email: "nonsense", password: "x")
            Issue.record("expected a failure")
        } catch let error as AuthError {
            #expect(error == .invalidEmail)
        } catch {
            Issue.record("expected an AuthError, got \(error)")
        }
    }

    @Test("A two-KB paste is refused locally, before any request is made")
    func absurdLengthIsRefusedHere() throws {
        let pasted = String(repeating: "a", count: AuthInput.maximumPasswordLength + 1)

        do {
            try AuthInput.validate(email: "sara@studyforge.test", password: pasted)
            Issue.record("expected the ceiling to reject this password")
        } catch let error as AuthError {
            // Routed to the password field, not the banner: the fix is in that field.
            guard case .weakPassword = error else {
                Issue.record("expected .weakPassword, got \(error)")
                return
            }
        }
    }

    @Test("The ceiling itself is allowed — the bound is inclusive")
    func ceilingIsAccepted() throws {
        let atLimit = String(repeating: "a", count: AuthInput.maximumPasswordLength)
        try AuthInput.validate(email: "sara@studyforge.test", password: atLimit)
    }
}
