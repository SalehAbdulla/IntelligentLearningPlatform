//
//  BookmarkDestination.swift
//  StudyForge
//
//  F10 — where a bookmark POINTS, and the seam that decides whether it can still be opened.
//
//  WHY A SEAM AND NOT A DIRECT `NavigationLink`
//  -------------------------------------------
//  A bookmark is a REFERENCE (see `BookmarkCollection`), so "open" is a deep link into F02 (a
//  material), F04 (a deck), F03 (a summary) or F05 (a quiz) — four screens that belong to other
//  lanes. F10 must be able to offer the tap without depending on those screens existing or on
//  their owners shipping anything first. So the collection screen asks a
//  `BookmarkDestinationProviding` what to open, and the answer is a plain value it can hand to an
//  injected closure. The screens' owners wire the closure; F10 never reaches into their files.
//
//  FAIL OPEN ON EXISTENCE, FAIL SAFE ON OPEN
//  -----------------------------------------
//  The provider returns `nil` for a bookmark whose artefact is GONE, which is the only honest
//  failure signal: the screen turns it into a friendly no-longer-available state rather than a
//  crash. A destination the app has no integrator for is treated the same way — unopenable, not a
//  dead tap.
//

import Foundation

/// The artefact a bookmark opens, reduced to the two things navigation needs: what it is and
/// which one.
enum BookmarkDestination: Hashable, Sendable, Identifiable {

    case material(id: String)
    case deck(id: String)
    case summary(id: String)
    case quiz(id: String)
    case folder(id: String)
    case other(id: String)

    /// Maps the stored kind onto the destination it opens.
    ///
    /// Total by construction: every `BookmarkKind` has an arm, and `.other` — the tolerant case a
    /// document may decode to — maps to `.other` rather than being refused.
    init(kind: BookmarkKind, referenceId: String) {
        switch kind {
        case .material: self = .material(id: referenceId)
        case .deck: self = .deck(id: referenceId)
        case .summary: self = .summary(id: referenceId)
        case .quiz: self = .quiz(id: referenceId)
        case .folder: self = .folder(id: referenceId)
        case .other: self = .other(id: referenceId)
        }
    }

    /// The underlying artefact's id.
    var referenceId: String {
        switch self {
        case .material(let id), .deck(let id), .summary(let id),
             .quiz(let id), .folder(let id), .other(let id):
            id
        }
    }

    /// A stable identity for `navigationDestination(item:)`: the kind plus the id, which is unique
    /// because a bookmark files one reference per kind.
    var id: String {
        switch self {
        case .material: "material:\(referenceId)"
        case .deck: "deck:\(referenceId)"
        case .summary: "summary:\(referenceId)"
        case .quiz: "quiz:\(referenceId)"
        case .folder: "folder:\(referenceId)"
        case .other: "other:\(referenceId)"
        }
    }

    /// Whether THIS build can actually present this destination.
    ///
    /// Only QUIZ and DECK have an integrator — F05's `QuizTakeView(quiz:store:)` and F04's
    /// `DeckDetailView(deckId:store:)`. Summary and material need inputs this lane cannot build
    /// (`SummaryScreensView` wants a `Material`, not a summary id; `SummaryMaterialViewer` wants a
    /// `SummarySource`), and FOLDER is deliberately out of scope — its rule depends on F08's
    /// `ownerUid`/`visibility`, which are not on this branch. All of those fall to the friendly
    /// "Can't open this item" state rather than a sheet that shows nothing.
    var isOpenable: Bool {
        switch self {
        case .quiz, .deck: true
        case .material, .summary, .folder, .other: false
        }
    }
}

/// Answers "where does this bookmark open, and is the artefact still there?".
///
/// F10 owns this protocol so the collection screen can offer tap-to-open without depending on the
/// screens that live in other lanes. The screens' owners supply a real conformer; until they do,
/// `UnavailableBookmarkDestinationProvider` is the honest default.
protocol BookmarkDestinationProviding: Sendable {

    /// The destination for `bookmark`, or `nil` when the underlying artefact no longer exists (or
    /// cannot be resolved). `nil` is the only failure signal, and the screen renders it as the
    /// friendly no-longer-available state.
    func destination(for bookmark: Bookmark) async -> BookmarkDestination?
}

/// The provider an un-wired build uses: it never resolves anything.
///
/// A real value rather than `nil` keeps the seam non-optional, so the screen behaves identically
/// whether the provider is absent or merely empty — which is what lets the no-longer-available
/// path be exercised without a backend.
struct UnavailableBookmarkDestinationProvider: BookmarkDestinationProviding {
    func destination(for bookmark: Bookmark) async -> BookmarkDestination? { nil }
}

/// Checks each bookmark against the store that owns its artefact, so "is it still there?" is
/// answered by the real library rather than assumed.
///
/// Every lookup is a read (`material(id:)`, `deck(id:)`, `summary(id:)`, `quiz(id:)`), so a
/// bookmark whose target the student deleted resolves to `nil` and the screen shows the honest
/// state. `folder` and `other` have no store F10 can read, so they report their destination
/// without an existence check; the screen treats a destination it cannot present as unopenable.
struct StoreBackedBookmarkDestinationProvider: BookmarkDestinationProviding {

    let materials: any MaterialStore
    let decks: any DeckStore
    let summaries: any SummaryStore
    let quizzes: any QuizStore

    func destination(for bookmark: Bookmark) async -> BookmarkDestination? {
        switch bookmark.kind {
        case .material:
            // The explicit `Material?` type pins the result of `try?`, so `found == nil` is
            // unambiguous whether the read threw or the artefact is simply absent.
            let found: Material? = try? await materials.material(id: bookmark.referenceId)
            return found == nil ? nil : .material(id: bookmark.referenceId)
        case .deck:
            let found: Deck? = try? await decks.deck(id: bookmark.referenceId)
            return found == nil ? nil : .deck(id: bookmark.referenceId)
        case .summary:
            let found: Summary? = try? await summaries.summary(id: bookmark.referenceId)
            return found == nil ? nil : .summary(id: bookmark.referenceId)
        case .quiz:
            let found: Quiz? = try? await quizzes.quiz(id: bookmark.referenceId)
            return found == nil ? nil : .quiz(id: bookmark.referenceId)
        case .folder:
            return .folder(id: bookmark.referenceId)
        case .other:
            return .other(id: bookmark.referenceId)
        }
    }
}

/// What an existence check found, so a caller can tell "definitely gone" from "could not tell".
///
/// The distinction is the whole point of R3: a bookmark may only be PRUNED on a definite `.missing`.
/// A failed read (offline, permission denied, a store that is not wired) is `.unknown` and is left
/// exactly as it is — a transient failure must never delete a student's bookmark.
enum BookmarkExistence: Equatable, Sendable {
    case present
    case missing
    case unknown
}

/// Answers "does this bookmark's artefact still exist?", distinguishing absent from unknown.
///
/// F10 owns this seam so the lazy prune (R3) never depends on another lane's screens. Only the kinds
/// F10 can check are implemented; everything else reports `.unknown` and is never pruned.
protocol BookmarkExistenceChecking: Sendable {
    func existence(of bookmark: Bookmark) async -> BookmarkExistence
}

/// Checks decks and quizzes against their real stores; every other kind is `.unknown`.
///
/// FOLDER IS DELIBERATELY UNKNOWN: its eligibility depends on F08's `ownerUid`/`visibility`, which
/// are not on this branch, so a folder bookmark is never pruned — the same reason a bookmark of kind
/// `.other` is never pruned by a guess.
///
/// A read that THROWS is `.unknown`, NEVER `.missing` — the rule that keeps a network or permission
/// failure from deleting a bookmark whose target is perfectly fine.
struct StoreBackedBookmarkExistenceChecker: BookmarkExistenceChecking {

    let decks: any DeckStore

    /// OPTIONAL: with no quiz store, a quiz bookmark is `.unknown` and is NEVER pruned — exactly
    /// because F10 cannot tell whether it exists.
    let quizzes: (any QuizStore)?

    func existence(of bookmark: Bookmark) async -> BookmarkExistence {
        switch bookmark.kind {
        case .deck:
            do {
                let deck: Deck? = try await decks.deck(id: bookmark.referenceId)
                return deck == nil ? .missing : .present
            } catch {
                return .unknown
            }
        case .quiz:
            guard let quizzes else { return .unknown }
            do {
                let quiz: Quiz? = try await quizzes.quiz(id: bookmark.referenceId)
                return quiz == nil ? .missing : .present
            } catch {
                return .unknown
            }
        case .material, .summary, .folder, .other:
            return .unknown
        }
    }
}

/// The provider the collection screen actually uses: it resolves the only two kinds this build can
/// present — DECK and QUIZ — and reports every other kind as unresolved, so the screen shows its
/// friendly "Can't open this item" state instead of a dead tap.
///
/// Deck is always available (the collection screen always holds a deck store); quiz is OPTIONAL, so a
/// build without a quiz store simply cannot open quiz bookmarks and says so. Material, summary and
/// folder are deliberately unresolved: they need inputs or an F08 rule this lane cannot supply.
struct OpenableBookmarkDestinationProvider: BookmarkDestinationProviding {

    let decks: any DeckStore
    let quizzes: (any QuizStore)?

    func destination(for bookmark: Bookmark) async -> BookmarkDestination? {
        switch bookmark.kind {
        case .deck:
            let found: Deck? = try? await decks.deck(id: bookmark.referenceId)
            return found == nil ? nil : .deck(id: bookmark.referenceId)
        case .quiz:
            guard let quizzes else { return nil }
            let found: Quiz? = try? await quizzes.quiz(id: bookmark.referenceId)
            return found == nil ? nil : .quiz(id: bookmark.referenceId)
        case .material, .summary, .folder, .other:
            return nil
        }
    }
}

