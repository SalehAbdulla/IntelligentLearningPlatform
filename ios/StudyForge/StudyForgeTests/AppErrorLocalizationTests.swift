//
//  AppErrorLocalizationTests.swift
//  StudyForgeTests
//
//  D1b.1 — the shared error surface: what `AppError` says, and what it must never say.
//
//  WHY THIS SUITE EXISTS
//  ---------------------
//  `AppError` is the only error type the UI renders (docs/04 §8), so its three computed
//  properties are the app's entire error *frame* — every title, every recovery action, and
//  every body this type owns. Bodies a PRODUCER supplies (the material and payment reasons)
//  are not owned here and are still English; they belong to the follow-up.
//  `AuthErrorMappingTests` covers how a failure *reaches* this type; this suite covers what
//  the type *presents* — the titles, the bodies, the recovery actions and the identity —
//  after D1b moved them into the catalogue.
//
//  WHAT IT DOES NOT DO
//  -------------------
//  It cannot prove Arabic rendering: the running process has one language, so every string
//  here resolves in English on CI. The Arabic half is a catalogue assertion, and it lives
//  in `L10nTests` where `ar.lproj` is read out of the bundle by path.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("AppError presentation")
struct AppErrorLocalizationTests {

    /// A fixed instant so the formatted reset time is deterministic.
    private static let quotaReset = Date(timeIntervalSince1970: 1_800_000_000)

    /// One representative instance of every case, with the associated values that carry
    /// user data. This list is the maintenance point: a new case must be added here, but
    /// nothing fails automatically if it is forgotten.
    private var samples: [(caseName: String, error: AppError)] {
        [
            ("offline", .offline),
            ("timedOut", .timedOut),
            ("server", .server(reference: "SF-1234")),
            ("authInvalidInput", .authInvalidInput(reason: L10n.authErrorInvalidEmail.string)),
            ("authFailed", .authFailed(reason: L10n.authErrorWrongCredentials.string)),
            ("aiQuotaExceeded", .aiQuotaExceeded(resetsAt: Self.quotaReset)),
            ("onDeviceAIUnavailable", .onDeviceAIUnavailable),
            ("materialUnreadable", .materialUnreadable(reason: "That scan had no readable text.")),
            ("paymentFailed", .paymentFailed(reason: "Your bank declined this card.")),
            ("notPermitted", .notPermitted),
            ("unknown", .unknown),
        ]
    }

    // MARK: - Copy

    @Test("Every case presents a usable title and message")
    func everyCaseIsReadable() {
        let keys = Set(L10n.allCases.map(\.rawValue))

        for sample in samples {
            let fields = [(sample.error.title, "title"), (sample.error.message, "message")]
            for (text, what) in fields {
                #expect(
                    !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    "\(sample.caseName) presents an empty \(what)"
                )
                #expect(
                    !keys.contains(text),
                    "\(sample.caseName) leaks a localisation key as its \(what)"
                )
                #expect(
                    text.unicodeScalars.contains { CharacterSet.alphanumerics.contains($0) },
                    "\(sample.caseName) presents a \(what) with no letter or digit in any script"
                )
            }
        }
    }

    // MARK: - Recovery

    @Test("Recovery actions match their recovery semantics")
    func recoverySemantics() {
        // A permission failure is the one case that must offer nothing: retrying cannot
        // grant access, so a "Try again" button there is a dead end.
        #expect(AppError.notPermitted.recoveryAction == nil)

        for sample in samples where sample.caseName != "notPermitted" {
            #expect(
                sample.error.recoveryAction?.isEmpty == false,
                "\(sample.caseName) should offer a recovery action"
            )
        }

        // Five cases used to repeat the identical literal; they now share one key, so a
        // wording change happens once.
        let retry = L10n.commonRetry.string
        let repeatable: [AppError] = [
            .offline, .timedOut, .server(reference: "x"), .authFailed(reason: "y"), .unknown,
        ]
        for error in repeatable {
            #expect(error.recoveryAction == retry, "\(error.id) should offer the shared retry action")
        }

        // A validation failure is not retried — it is corrected.
        #expect(
            AppError.authInvalidInput(reason: "r").recoveryAction == L10n.errorAuthInputAction.string
        )
    }

    // MARK: - Identity

    @Test("Identity is unique per case, stable within a case, and language-free")
    func identityIsStable() {
        let ids = samples.map { $0.error.id }

        #expect(Set(ids).count == samples.count, "two AppError cases share an identity")
        #expect(ids == [
            "offline", "timedOut", "server", "authInvalidInput", "authFailed",
            "aiQuotaExceeded", "onDeviceAIUnavailable", "materialUnreadable",
            "paymentFailed", "notPermitted", "unknown",
        ])

        // Same case, different associated values → same identity. That is exactly the
        // granularity the pre-D1b `title + action` id had, so behaviour is preserved.
        #expect(AppError.server(reference: "A").id == AppError.server(reference: "B").id)
        #expect(AppError.paymentFailed(reason: "declined").id
                == AppError.paymentFailed(reason: "timeout").id)
        #expect(AppError.materialUnreadable(reason: "a").id
                == AppError.materialUnreadable(reason: "b").id)

        // …and the identity must not embed user-facing copy, which is now localized.
        for sample in samples {
            #expect(
                !sample.error.id.contains(sample.error.title),
                "\(sample.caseName) derives identity from localized copy"
            )
        }
    }

    // MARK: - Associated values

    @Test("References and reasons survive the presentation layer")
    func associatedValuesSurvive() {
        // The support reference is the only thing tying a user to a server log entry.
        let reference = "SF-9F2A"
        #expect(AppError.server(reference: reference).message.contains(reference))

        // Auth reasons come from D1's catalogue keys and must pass through untouched.
        #expect(
            AppError.authInvalidInput(reason: L10n.authErrorInvalidEmail.string).message
            == L10n.authErrorInvalidEmail.string
        )
        #expect(
            AppError.authFailed(reason: L10n.authErrorWrongCredentials.string).message
            == L10n.authErrorWrongCredentials.string
        )

        // A material failure keeps the engine's own explanation and adds the app's advice.
        let material = "There wasn't enough text in that material."
        #expect(AppError.materialUnreadable(reason: material).message.contains(material))
    }

    @Test("The quota message carries the reset instant, formatted in the active locale")
    func quotaResetAppears() {
        // Formatted the same way production formats it, so this passes in any locale.
        let expected = Self.quotaReset.formatted(date: .omitted, time: .shortened)
        let message = AppError.aiQuotaExceeded(resetsAt: Self.quotaReset).message

        #expect(message.contains(expected), "the reset instant must reach the user")
        // The limit is per plan and admin-overridable, so the copy must not call it "free".
        #expect(!message.lowercased().contains("free"), "the quota is not free-plan-only")
    }

    // MARK: - Payments

    @Test("A payment failure makes no claim the app cannot verify")
    func paymentMakesNoFinancialClaim() {
        // Chosen because it is the one failure where the outcome is genuinely unknown: the
        // app could not reach the gateway, so it cannot know whether a charge was captured.
        let reason = "We couldn't reach the payment service."
        let error = AppError.paymentFailed(reason: reason)

        #expect(error.message == reason, "the producer's sentence must be presented unchanged")
        #expect(
            !error.message.lowercased().contains("no money has left"),
            "the app cannot assert that no charge occurred"
        )
        #expect(error.title == L10n.errorPaymentTitle.string)
        #expect(error.recoveryAction == L10n.errorPaymentAction.string)
    }

    // MARK: - Privacy and classification

    @Test("No case leaks internal diagnostics to the user")
    func noDiagnosticsLeak() {
        // TWO DIFFERENT GUARANTEES, DELIBERATELY SEPARATED.
        //
        // (1) PRIVACY — `docs/04` §8: a raw NSError or a server string must never reach the
        // UI. These markers are what an unmapped provider error would look like if it leaked:
        // a Foundation class, an error domain, a Foundation property, a vendor SDK. A hit
        // here is a privacy defect.
        let diagnosticMarkers = ["NSError", "Error Domain", "NSLocalizedDescription", "Firebase"]

        // (2) COPY HYGIENE — not a privacy check. The bare word "Error" is a tone problem
        // (docs/06 §4.3: plain language, no jargon), and it can only be checked in English.
        // Kept separate so nobody mistakes it for a security assertion.
        let jargon = ["Error"]

        for sample in samples {
            for text in [sample.error.title, sample.error.message] {
                for marker in diagnosticMarkers {
                    #expect(
                        !text.contains(marker),
                        "\(sample.caseName) leaks the diagnostic marker '\(marker)'"
                    )
                }
                for word in jargon {
                    #expect(
                        !text.contains(word),
                        "\(sample.caseName) uses jargon in its copy: '\(word)'"
                    )
                }
            }
        }
    }

    @Test("Classification survives the localization")
    func classificationUnchanged() {
        // Only the copy moved in D1b. These go through `AppError.from`, which is what every
        // view model actually calls, so the mapping is asserted from the outside in.
        #expect(AppError.from(AuthError.networkUnavailable).id == "offline")
        #expect(AppError.from(AuthError.userDisabled).id == "notPermitted")
        #expect(AppError.from(AuthError.wrongCredentials).id == "authFailed")
        #expect(AppError.from(AuthError.invalidEmail).id == "authInvalidInput")
        #expect(AppError.from(AuthError.unknown(underlying: "x")).id == "unknown")
    }
}
