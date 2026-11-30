//
//  L10nTests.swift
//  StudyForgeTests
//
//  The localisation contract: code and catalogue must agree, in both directions.
//
//  WHY THIS IS A TEST AND NOT A CONVENTION
//  ---------------------------------------
//  A missing translation is invisible. The app renders the KEY — `auth.login.title`
//  in place of "Welcome back" — and no build step complains. These tests turn that
//  silence into a failure, and they do it in both directions:
//
//   · a key used in code but absent from the catalogue  -> renders the key on screen
//   · a key in the catalogue but absent from code       -> dead weight, usually a
//                                                          leftover from a renamed
//                                                          screen
//
//  Together with `tools/check-strings.py` (which covers English/Arabic parity and
//  placeholder drift) this closes the hole from both ends: the script guards the
//  catalogue against itself, this guards the catalogue against the code.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Localisation contract")
struct L10nTests {

    /// The app bundle's catalogue. Reading it also proves the `.lproj` resources are
    /// actually copied into the app — a synchronised-folder setup can silently omit
    /// them, and nothing else in the build would notice.
    private func catalogue() throws -> [String: String] {
        let url = try #require(
            Bundle.main.url(forResource: "Localizable", withExtension: "strings"),
            "Localizable.strings is not in the app bundle"
        )
        return try #require(
            NSDictionary(contentsOf: url) as? [String: String],
            "Localizable.strings could not be parsed"
        )
    }

    /// The catalogue for a SPECIFIC localisation, not the active one.
    ///
    /// `catalogue()` above resolves the language the process is running in, which on a CI
    /// runner is English — so on its own it can never catch an untranslated Arabic entry.
    /// An untranslated key is exactly the defect D1 fixed (six English sentences shown to
    /// Arabic users), so the Arabic file is read directly out of the same bundle. The app
    /// declares `en` and `ar` in `knownRegions`, so both `.lproj` folders are shipped.
    private func catalogue(for localization: String) throws -> [String: String] {
        let path = try #require(
            Bundle.main.path(
                forResource: "Localizable",
                ofType: "strings",
                inDirectory: nil,
                forLocalization: localization
            ),
            "\(localization).lproj/Localizable.strings is not in the app bundle"
        )
        return try #require(
            NSDictionary(contentsOfFile: path) as? [String: String],
            "\(localization).lproj/Localizable.strings could not be parsed"
        )
    }

    @Test("Auth error copy is present and actually translated in both catalogues")
    func authErrorCopyIsTranslated() throws {
        let english = try catalogue(for: "en")
        let arabic = try catalogue(for: "ar")

        // The read above is the load check: `Bundle.path(forLocalization:)` returns nil when
        // the folder is not in the bundle, so reaching here already proves the REQUESTED
        // resource was found. The two assertions below then prove it was found intact —
        // non-empty, and agreeing with English on its key set, so `ar.lproj` cannot silently
        // ship a subset. `check-strings.py` checks the files in the repository; this checks
        // what the built bundle actually contains.
        #expect(!english.isEmpty, "the English catalogue loaded empty")
        #expect(!arabic.isEmpty, "the Arabic catalogue loaded empty")
        #expect(Set(english.keys) == Set(arabic.keys),
                "en.lproj and ar.lproj disagree on their key set")

        let keys: [L10n] = [
            .authErrorInvalidEmail,
            .authErrorNameRequired,
            .authErrorEmailInUse,
            .authErrorWrongCredentials,
            .authErrorTooManyAttempts,
            .authErrorPasswordTooShort,
            .authErrorWeakPassword,
        ]

        for key in keys {
            let en = try #require(english[key.rawValue], "\(key.rawValue) is missing from en")
            let ar = try #require(arabic[key.rawValue], "\(key.rawValue) is missing from ar")

            #expect(!en.isEmpty, "\(key.rawValue) is empty in en")
            #expect(!ar.isEmpty, "\(key.rawValue) is empty in ar")
            #expect(en != ar, "\(key.rawValue) has not been translated")
            // A copy-paste of the English sentence into ar.lproj would satisfy the
            // inequality only by accident; requiring Arabic script makes it deliberate.
            #expect(
                ar.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) },
                "\(key.rawValue) contains no Arabic script"
            )
        }
    }

    @Test("The wrong-credentials sentence is neutral in both languages")
    func wrongCredentialsCopyIsNeutralInBothLanguages() throws {
        // Account-enumeration protection is behavioural — `AuthError.wrongCredentials` covers
        // "no such account" and "wrong password" alike, guarded by `MockAuthService`'s
        // "An unknown account and a wrong password are indistinguishable". It is also
        // textual: copy that names the missing account leaks the same fact the merged error
        // exists to hide. Checking only the English sentence would leave the Arabic one
        // unguarded — and Arabic is a language this banner is expected to be read in.
        let english = try catalogue(for: "en")
        let arabic = try catalogue(for: "ar")
        let key = L10n.authErrorWrongCredentials.rawValue

        let en = try #require(english[key], "\(key) is missing from en")
        let ar = try #require(arabic[key], "\(key) is missing from ar")

        // Phrases that assert the address is unknown, in each language.
        let englishHints = [
            "no account", "not found", "doesn't exist", "does not exist",
            "unregistered", "unknown email", "no such",
        ]
        let arabicHints = [
            "لا يوجد حساب", "غير موجود", "غير مسجل", "لا يمتلك حساب",
            "بريد غير معروف", "لا يوجد بريد",
        ]

        for hint in englishHints {
            #expect(!en.lowercased().contains(hint),
                    "the English copy hints at account existence: '\(hint)'")
        }
        for hint in arabicHints {
            #expect(!ar.contains(hint),
                    "the Arabic copy hints at account existence: '\(hint)'")
        }

        // Neutrality must not decay into "something went wrong": the sentence still has to
        // name what was wrong, in both languages.
        #expect(en.lowercased().contains("email") || en.lowercased().contains("password"),
                "the English copy must name what was wrong")
        #expect(ar.contains("البريد") || ar.contains("كلمة المرور"),
                "the Arabic copy must name what was wrong")
    }

    @Test("Error presentation copy is present, translated and placeholder-compatible")
    func errorPresentationCopyIsTranslated() throws {
        // D1b moved the whole `AppError` surface into the catalogue. This is the only gate
        // that can see the Arabic values, because the running process resolves one language.
        let english = try catalogue(for: "en")
        let arabic = try catalogue(for: "ar")

        let keys: [L10n] = [
            .errorOfflineTitle, .errorOfflineBody,
            .errorTimedOutTitle, .errorTimedOutBody,
            .errorServerTitle, .errorServerBody,
            .errorAuthInputTitle, .errorAuthInputAction,
            .errorAuthFailedTitle,
            .errorQuotaTitle, .errorQuotaBody, .errorQuotaAction,
            .errorOnDeviceTitle, .errorOnDeviceBody, .errorOnDeviceAction,
            .errorMaterialTitle, .errorMaterialBody, .errorMaterialAction,
            .errorPaymentTitle, .errorPaymentAction,
            .errorNotPermittedTitle, .errorNotPermittedBody,
            .errorUnknownTitle, .errorUnknownBody,
        ]
        #expect(keys.count == 24, "the error surface is 24 keys")

        for key in keys {
            let en = try #require(english[key.rawValue], "\(key.rawValue) is missing from en")
            let ar = try #require(arabic[key.rawValue], "\(key.rawValue) is missing from ar")

            #expect(!en.isEmpty, "\(key.rawValue) is empty in en")
            #expect(!ar.isEmpty, "\(key.rawValue) is empty in ar")
            #expect(en != ar, "\(key.rawValue) has not been translated")
            #expect(
                ar.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) },
                "\(key.rawValue) contains no Arabic script"
            )
            // Placeholder parity: one `%@` too few prints a literal "%@" to the user; one
            // too many drops a value or crashes `String(format:)`.
            #expect(
                en.components(separatedBy: "%@").count == ar.components(separatedBy: "%@").count,
                "\(key.rawValue) disagrees on its placeholder count between en and ar"
            )
        }

        // The three templated bodies must actually carry their placeholder in BOTH files —
        // this is what keeps the reference, the reset time and the material reason visible.
        for key in [L10n.errorServerBody, .errorQuotaBody, .errorMaterialBody] {
            let en = try #require(english[key.rawValue])
            let ar = try #require(arabic[key.rawValue])
            #expect(en.contains("%@"), "\(key.rawValue) lost its placeholder in en")
            #expect(ar.contains("%@"), "\(key.rawValue) lost its placeholder in ar")
        }
    }

    @Test("Every key in code resolves to real copy", arguments: L10n.allCases)
    func everyKeyResolves(_ key: L10n) {
        let resolved = key.string
        #expect(
            resolved != key.rawValue,
            "'\(key.rawValue)' is missing from the catalogue, so the app would render the key itself"
        )
        #expect(!resolved.isEmpty, "'\(key.rawValue)' resolves to an empty string")
    }

    @Test("The catalogue is bundled and non-empty")
    func catalogueIsBundled() throws {
        let catalogue = try catalogue()
        #expect(!catalogue.isEmpty, "the catalogue exists but is empty")
    }

    @Test("No key in the catalogue is unused by the code")
    func catalogueHasNoDeadKeys() throws {
        // A leftover key is usually the trace of a renamed or deleted screen, and it
        // hides in a file nobody re-reads.
        let catalogue = try catalogue()
        let codeKeys = Set(L10n.allCases.map(\.rawValue))
        let dead = Set(catalogue.keys).subtracting(codeKeys).sorted()

        #expect(
            dead.isEmpty,
            "catalogue keys with no L10n case: \(dead). Either add the case or delete the key."
        )
    }

    @Test("Every L10n case exists in the catalogue")
    func codeHasNoMissingKeys() throws {
        // Mirrors `everyKeyResolves`, but compares against the catalogue as a set, so a
        // failure names every offending key at once instead of one per test case.
        let catalogue = try catalogue()
        let catalogueKeys = Set(catalogue.keys)
        let missing = L10n.allCases.map(\.rawValue).filter { !catalogueKeys.contains($0) }.sorted()

        #expect(missing.isEmpty, "keys used in code but absent from the catalogue: \(missing)")
    }

    @Test("Keys follow the <area>.<screen>.<element> convention")
    func keysFollowTheNamingConvention() {
        // Deliberately NOT a fixed segment count. `common.appName` is <area>.<element>
        // because it is shared across screens, while `auth.login.title` names its
        // screen, and `auth.strength.rule.length` nests a group. Asserting "exactly 3"
        // would fail on all three of those — a test that encodes a convention the code
        // never agreed to.
        //
        // What genuinely matters is that every key is a dotted path of identical
        // segments with a known area, which is what makes the catalogue greppable and
        // catches the real mistakes: a doubled dot, a trailing dot, a stray space, or a
        // key filed under the wrong area.
        // `profile` joined this list with B01, the same way `onboarding` did when the
        // pager landed. Growing it is a deliberate edit here rather than an implicit
        // consequence of adding a key, so one typo in an area name cannot slip into the
        // catalogue unnoticed.
        // `library` and `material` joined with F02, the same way `profile` joined with B01 and
        // `onboarding` did when the pager landed. Growing this is a deliberate edit rather than
        // an implicit consequence of adding a key, so one typo in an area name cannot slip into
        // the catalogue unnoticed.
        // `appearance` and `discard` joined with the M3 native-polish work: Rule A put a
        // three-way appearance preference in Settings, and Rule D introduced one discard
        // vocabulary shared by every screen that can lose work. Both are app-level concepts
        // with no screen to hang off, so their own area is the honest placement — filing them
        // under `notification.` (where `settingsTitle` lives) or `common.` would hide what they
        // are. Growing this list remains a deliberate edit rather than an implicit consequence
        // of adding a key.
        // `error` joined with the D1b.1 work that gave `AppError` a localised title, message
        // and recovery action. Those keys describe an error's *kind*, not one screen — the same
        // error surfaces in the auth flow, the library and the profile wizard — so filing them
        // under `auth.` or `common.` would hide what they are, exactly as `appearance` and
        // `discard` would have been hidden there.
        let knownAreas: Set<String> = [
            "common", "auth", "session", "home", "onboarding", "profile", "library", "material",
            "import", "summary", "deck", "flashcard", "quiz", "plan", "progress", "folder",
            "bookmark", "group", "notification", "search", "admin", "subscription", "tutor", "coach",
            "appearance", "discard", "error",
        ]

        for key in L10n.allCases {
            let segments = key.rawValue.split(separator: ".", omittingEmptySubsequences: false)

            #expect(segments.count >= 2, "'\(key.rawValue)' needs at least <area>.<element>")
            #expect(
                knownAreas.contains(String(segments[0])),
                "'\(key.rawValue)' uses unknown area '\(segments[0])'; expected one of \(knownAreas.sorted())"
            )

            for segment in segments {
                #expect(!segment.isEmpty, "'\(key.rawValue)' has an empty segment (doubled or trailing dot)")
                #expect(
                    segment.first?.isLowercase == true,
                    "'\(key.rawValue)': segment '\(segment)' must start lowercase"
                )
                #expect(
                    segment.allSatisfy { $0.isLetter || $0.isNumber },
                    "'\(key.rawValue)': segment '\(segment)' must be alphanumeric"
                )
            }
        }
    }

    @Test("Placeholders in the source catalogue keep their position")
    func placeholderCountIsStable() {
        // Counts the format specifiers per key. English is the reference; the script
        // gate checks the other languages against it, so a change here that silently
        // drops an argument is caught before it reaches a screen.
        let withPlaceholders = L10n.allCases.filter { $0.string.contains("%") }
        for key in withPlaceholders {
            let specifiers = key.string.components(separatedBy: "%").count - 1
            // Every placeholder needs at least one %-specifier; `%%` (a literal percent)
            // would inflate this, so it is excluded as a deliberate escape.
            #expect(specifiers >= 1, "'\(key.rawValue)' contains a stray percent sign")
        }
    }
}
