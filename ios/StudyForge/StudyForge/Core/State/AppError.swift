//
//  AppError.swift
//  StudyForge
//
//  One error type with user-facing copy. A raw NSError or a server string must
//  never reach the UI (docs/04-TECH-ARCHITECTURE-COST.md §8).
//
//  Every case carries a recovery suggestion, because the brief requires error
//  states that help the user recover (docs/06-DESIGN-SYSTEM.md §4.2).
//

import Foundation

enum AppError: Error, Equatable, Identifiable {

    // MARK: - Connectivity

    /// No network and nothing cached to fall back on.
    case offline

    /// The request took too long.
    case timedOut

    /// The server returned an error. `reference` is shown so support can trace it.
    case server(reference: String)

    // MARK: - Auth

    /// Sign-in or sign-up input was rejected: a typo, a weak password, or an email
    /// that already has an account. `reason` is the specific, actionable part.
    case authInvalidInput(reason: String)

    /// Authentication failed in a way the user can retry — bad credentials, rate
    /// limiting. Kept separate from `authInvalidInput` because the user's next action
    /// differs: fix the input, or wait and retry.
    case authFailed(reason: String)

    // MARK: - Domain

    /// The user's daily AI generation budget is exhausted.
    case aiQuotaExceeded(resetsAt: Date)

    /// On-device Apple Intelligence is unavailable and the cloud path is unavailable too.
    case onDeviceAIUnavailable

    /// The uploaded material could not be read (unsupported format, no text found).
    case materialUnreadable(reason: String)

    /// A payment was declined or failed verification.
    case paymentFailed(reason: String)

    /// The user does not have permission for this action.
    case notPermitted

    /// Catch-all for anything unmapped.
    case unknown

    /// Stable, language-independent identity.
    ///
    /// WHY NOT DERIVED FROM `title` (D1b)
    /// ----------------------------------
    /// It used to be `title + recoveryAction`. Now that both come from the catalogue, a
    /// derived id would change with the app language — the one thing an `Identifiable`
    /// identifier must never do. The case tag below is exactly as granular as the old
    /// value (two `.server` errors shared an id before, and still do), it just stops
    /// depending on user-facing copy. Nothing in the app reads this today; it is fixed
    /// now so a future `alert(item:)` cannot inherit a language-dependent id.
    var id: String {
        switch self {
        case .offline: "offline"
        case .timedOut: "timedOut"
        case .server: "server"
        case .authInvalidInput: "authInvalidInput"
        case .authFailed: "authFailed"
        case .aiQuotaExceeded: "aiQuotaExceeded"
        case .onDeviceAIUnavailable: "onDeviceAIUnavailable"
        case .materialUnreadable: "materialUnreadable"
        case .paymentFailed: "paymentFailed"
        case .notPermitted: "notPermitted"
        case .unknown: "unknown"
        }
    }

    // MARK: - Presentation

    /// Short, plain-language title. No jargon (docs/06-DESIGN-SYSTEM.md §4.3).
    ///
    /// D1b: these were English literals; the heading now comes from the catalogue, so an
    /// Arabic user reads an Arabic heading. The BODY is only fully Arabic where the reason
    /// is one of D1's catalogue strings (the two auth cases) — `.materialUnreadable` and
    /// `.paymentFailed` still carry a producer sentence, and those stay English until the
    /// producer-reason follow-up. This change does not make every banner fully Arabic.
    var title: String {
        switch self {
        case .offline: L10n.errorOfflineTitle.string
        case .timedOut: L10n.errorTimedOutTitle.string
        case .server: L10n.errorServerTitle.string
        case .authInvalidInput: L10n.errorAuthInputTitle.string
        case .authFailed: L10n.errorAuthFailedTitle.string
        case .aiQuotaExceeded: L10n.errorQuotaTitle.string
        case .onDeviceAIUnavailable: L10n.errorOnDeviceTitle.string
        case .materialUnreadable: L10n.errorMaterialTitle.string
        case .paymentFailed: L10n.errorPaymentTitle.string
        case .notPermitted: L10n.errorNotPermittedTitle.string
        case .unknown: L10n.errorUnknownTitle.string
        }
    }

    /// What happened, in one sentence, without blaming the user.
    var message: String {
        switch self {
        case .offline:
            L10n.errorOfflineBody.string
        case .timedOut:
            L10n.errorTimedOutBody.string
        case .server(let reference):
            // The reference is support-facing, so it travels as a placeholder rather than
            // being dropped: it is the only thing that ties the user to a server log entry.
            L10n.errorServerBody.string(reference)
        case .authInvalidInput(let reason):
            reason
        case .authFailed(let reason):
            reason
        case .aiQuotaExceeded(let resetsAt):
            // Formatted HERE, in the active locale, and passed as a string: a raw Date
            // through `String(format:)` would ignore the user's locale entirely.
            L10n.errorQuotaBody.string(resetsAt.formatted(date: .omitted, time: .shortened))
        case .onDeviceAIUnavailable:
            L10n.errorOnDeviceBody.string
        case .materialUnreadable(let reason):
            L10n.errorMaterialBody.string(reason)
        case .paymentFailed(let reason):
            // D1b · PAYMENT COPY, DELIBERATELY NARROWER THAN BEFORE
            // --------------------------------------------------
            // This used to append "No money has left your account." to every payment
            // failure. That sentence is not knowable here: for "we couldn't reach the
            // payment service" the app cannot know whether the gateway captured a charge,
            // and for "this order was already paid" money HAS left the account (just not
            // twice). The producers are NOT uniform: two state the charge status they know,
            // two say nothing about it at all, and two assert it in windows where it cannot
            // be known — which is exactly why this layer must not add a third, blanket
            // version of the claim. The reason is returned unchanged, and the producers' own
            // claims are a separate F13 safety review (see D1b.1 §6, items 1-3).
            reason
        case .notPermitted:
            L10n.errorNotPermittedBody.string
        case .unknown:
            L10n.errorUnknownBody.string
        }
    }

    /// The primary recovery affordance, or `nil` when there is nothing useful to offer.
    ///
    /// D1b: five of these were the identical literal "Try again", so they all reuse
    /// `common.retry` instead of duplicating a key. `.notPermitted` still returns `nil` on
    /// purpose — offering "Try again" on a permission failure invites a pointless retry.
    var recoveryAction: String? {
        switch self {
        case .offline, .timedOut, .server, .unknown: L10n.commonRetry.string
        case .authInvalidInput: L10n.errorAuthInputAction.string
        case .authFailed: L10n.commonRetry.string
        case .aiQuotaExceeded: L10n.errorQuotaAction.string
        case .onDeviceAIUnavailable: L10n.errorOnDeviceAction.string
        case .materialUnreadable: L10n.errorMaterialAction.string
        case .paymentFailed: L10n.errorPaymentAction.string
        case .notPermitted: nil
        }
    }
}

extension AppError {

    /// Maps a thrown error onto a user-presentable `AppError`.
    /// Call this at the repository boundary so view models never see raw errors.
    static func from(_ error: any Error) -> AppError {
        if let appError = error as? AppError { return appError }

        // The AI layer has its own error type carrying richer reasons. Without this
        // branch an AI failure would degrade to `.unknown`, losing the one thing the
        // user needs: which engine failed and what to do about it.
        if let aiError = error as? AIError { return aiError.asAppError }

        // Same reasoning for auth: an unmapped AuthError would lose the reason the
        // sign-in form needs to show.
        if let authError = error as? AuthError { return authError.asAppError }

        // And for the profile write: `writeRejected` in particular must not decay to
        // `.unknown`, because it is the one failure that means the field allowlist and
        // the app disagree — a bug worth naming rather than a generic apology.
        if let profileError = error as? ProfileError { return profileError.asAppError }

        // Same reasoning again for the material store: failing to read the student's OWN library
        // is our defect, so it carries a reference and a retry rather than a generic apology.
        if let materialError = error as? MaterialError { return materialError.asAppError }

        // Same reasoning again for the summary store: a failure to read the student's OWN
        // saved summaries is our defect, so it carries a reference and a retry rather than
        // a generic apology.
        if let summaryError = error as? SummaryError { return summaryError.asAppError }

        // Same reasoning again for the deck store: a failure to read the student's OWN decks is
        // our defect, so it carries a reference and a retry rather than a generic apology.
        if let deckError = error as? DeckError { return deckError.asAppError }

        // Same reasoning again for the quiz store: a failure to read the student's OWN quizzes is
        // our defect, so it carries a reference and a retry rather than a generic apology.
        if let quizError = error as? QuizError { return quizError.asAppError }

        // Same reasoning again for the study-plan store: a failure to read the student's OWN plan is
        // our defect, so it carries a reference and a retry rather than a generic apology.
        if let planError = error as? StudyPlanError { return planError.asAppError }

        // Same reasoning again for the folder store: a failure to read the student's OWN folders is
        // our defect, so it carries a reference and a retry rather than a generic apology.
        if let folderError = error as? FolderError { return folderError.asAppError }

        // And for the bookmark store: failing to read the student's OWN collections is our defect,
        // so it carries a reference and a retry rather than a generic apology.
        if let bookmarkError = error as? BookmarkError { return bookmarkError.asAppError }

        // And for the group store. `codeNotFound` and `alreadyAMember` are not storage faults in the
        // same sense — they are the join-code outcomes I09 designs an error state for, which is why
        // they map to their own copy rather than to a generic server apology.
        if let groupError = error as? GroupError { return groupError.asAppError }

        // And for the notification store: failing to read the student's OWN inbox is our defect, so
        // it carries a reference and a retry rather than a generic apology.
        if let notificationError = error as? NotificationError { return notificationError.asAppError }

        // And for the admin store: failing to read the platform's own settings is our defect, so it
        // carries a reference and a retry rather than a generic apology.
        if let adminError = error as? AdminError { return adminError.asAppError }

        // And for the payment layer: a refused checkout (already subscribed, bad plan) is a
        // designed outcome, not an apology — `PaymentError` carries the sentence the screen
        // should show.
        if let paymentError = error as? PaymentError { return paymentError.asAppError }

        // And for the subscription store: failing to read the student's OWN entitlement is our
        // defect, so it carries a reference and a retry rather than a generic apology.
        if let subscriptionError = error as? SubscriptionError { return subscriptionError.asAppError }

        // And for the tutor store: failing to read a tutor's OWN courses, roster or queue is our
        // defect, so it carries a reference and a retry rather than a generic apology.
        if let tutorError = error as? TutorError { return tutorError.asAppError }

        // And for the review layer. The two cases here are RULES, not faults — a rejection with no
        // reason is refused on purpose — so they carry their own reference rather than decaying to
        // the generic apology, which would hide the rule the feature exists to enforce.
        if let reviewError = error as? ReviewError { return reviewError.asAppError }

        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return .offline
            case .timedOut:
                return .timedOut
            default:
                return .unknown
            }
        }

        return .unknown
    }
}
