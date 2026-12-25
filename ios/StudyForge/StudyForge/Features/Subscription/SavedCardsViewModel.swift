//
//  SavedCardsViewModel.swift
//  StudyForge
//
//  F13 — presentation logic for the "Payment methods" screen and its add-card sheet.
//
//  WHERE THE NUMBER AND THE CVV GO
//  -------------------------------
//  `AddCardDraft` holds them, and it lives for the length of one sheet: it is NOT `Codable`, it is
//  never stored on this object, and `validate` hands back a `SavedCard` that has no field for
//  either. After the sheet closes there is no value anywhere in the app holding a pan or a CVV —
//  a property of the types rather than a rule someone has to remember.
//
//  VALIDATION IS A PURE STATIC FUNCTION
//  ------------------------------------
//  `validate(_:now:)` reads no store and no clock of its own, so every refusal ("that number is too
//  short", "that date has passed") is asserted in a test instead of approved by eye on a
//  simulator.
//

import Foundation

/// The four values the add-card sheet collects.
///
/// Deliberately NOT `Codable` and not stored anywhere: this is the only type in the app that ever
/// holds a full card number or a CVV, and it dies with the sheet.
struct AddCardDraft: Equatable, Sendable {
    var number = ""
    var expiry = ""
    var cvv = ""
    var holderName = ""
}

/// Why a draft was refused. Each case has its own sentence, because "invalid card" would not tell
/// the student which field to fix.
enum SavedCardValidationError: Error, Equatable, CaseIterable {
    /// The number is too short or too long to be a card number.
    case invalidNumber
    /// The expiry is not written as MM/YY.
    case invalidExpiry
    /// The expiry is in the past.
    case expired
    /// The CVV is not the length printed on that network's cards.
    case invalidCVV
    /// The holder's name is blank.
    case missingHolder
}

@MainActor
@Observable
final class SavedCardsViewModel {

    /// What `add` did. A store failure is reported separately, through `actionError`, so a
    /// refusal the student can fix is never confused with a write that did not happen.
    enum AddOutcome: Equatable {
        case saved(SavedCard)
        case rejected(SavedCardValidationError)
        case failed
    }

    /// Why the screen was opened.
    ///
    /// The same screen serves two flows with different jobs. From Manage subscription it is a
    /// place to keep the account's cards and nothing is handed back; from the payment flow it is
    /// a STEP — it ends by giving `PaymentView` the card to pay with, and a card entered here is
    /// the card the student means to use, so it becomes the default.
    enum Purpose: Equatable, Sendable {
        case manage
        case checkout
    }

    // MARK: Bound state

    private(set) var cards: [SavedCard] = []
    private(set) var state: LoadState<[SavedCard]> = .idle

    /// A store failure, kept apart from the load state so a refused write does not blank the
    /// screen that was already showing cards.
    private(set) var actionError: AppError?

    /// The flow this screen was opened for. See `Purpose`.
    let purpose: Purpose

    private let uid: String
    private let store: any SavedCardStore

    /// The clock the expiry rule reads. Injected so "last month is expired" is asserted against a
    /// pinned date rather than today's machine clock (house rule, CONTRIBUTING §7).
    private let now: () -> Date

    init(
        uid: String,
        store: any SavedCardStore,
        purpose: Purpose = .manage,
        now: @escaping () -> Date = { .now }
    ) {
        self.uid = uid
        self.store = store
        self.purpose = purpose
        self.now = now
    }

    // MARK: Derived

    var isEmpty: Bool { cards.isEmpty }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { state.error ?? actionError }

    /// Whether this screen is a step in the payment flow rather than a card list.
    var isCheckout: Bool { purpose == .checkout }

    /// Whether "Continue to payment" is the screen's primary button.
    ///
    /// Only in the payment flow, and only once a card exists: from Manage subscription this screen
    /// hands nothing back, and in checkout with no card there is nothing to continue with.
    var offersContinue: Bool { isCheckout && !cards.isEmpty }

    /// The card "Continue to payment" hands back — and the card a Card payment uses.
    ///
    /// The default rather than the first, because in this flow the card just saved is the
    /// default; `SavedCardRules` guarantees one exists whenever the list is not empty.
    var cardToPayWith: SavedCard? { cards.first(where: \.isDefault) }

    // MARK: Copy

    var title: String { L10n.savedCardsTitle.string }
    var addTitle: String { L10n.savedCardsAdd.string }
    var continueTitle: String { L10n.savedCardsContinueToPayment.string }
    var saveTitle: String { L10n.savedCardsSave.string }
    var cancelTitle: String { L10n.commonCancel.string }
    var securityNote: String { L10n.savedCardsSecurityNote.string }
    var simulatedNote: String { L10n.savedCardsSimulatedNote.string }
    var emptyTitle: String { L10n.savedCardsEmptyTitle.string }
    var emptyBody: String { L10n.savedCardsEmptyBody.string }
    var setDefaultTitle: String { L10n.savedCardsSetDefault.string }
    var removeTitle: String { L10n.savedCardsRemove.string }
    var defaultBadge: String { L10n.subscriptionDefaultBadge.string }
    var actionsTitle: String { L10n.savedCardsActions.string }
    var numberLabel: String { L10n.savedCardsNumberLabel.string }
    var numberPlaceholder: String { L10n.savedCardsNumberPlaceholder.string }
    var expiryLabel: String { L10n.savedCardsExpiryLabel.string }
    var expiryPlaceholder: String { L10n.savedCardsExpiryPlaceholder.string }
    var cvvLabel: String { L10n.savedCardsCVVLabel.string }
    var cvvPlaceholder: String { L10n.savedCardsCVVPlaceholder.string }
    var holderLabel: String { L10n.savedCardsHolderLabel.string }
    var holderPlaceholder: String { L10n.savedCardsHolderPlaceholder.string }
    var testCardHint: String { L10n.savedCardsTestCardHint.string }

    /// "Visa •••• 4242" — the row's first line.
    func cardLine(_ card: SavedCard) -> String {
        L10n.savedCardsCardLine.string(card.brand, card.last4)
    }

    /// "Expires 12/28 · the name on the card" — the row's second line.
    func expiryLine(_ card: SavedCard) -> String {
        L10n.savedCardsExpiryLine.string(expiryText(card), card.holderName)
    }

    /// "12/28", the way it is printed on a card.
    func expiryText(_ card: SavedCard) -> String {
        L10n.savedCardsExpiryValue.string(card.expiryMonth, card.expiryYear % 100)
    }

    /// The row as one spoken sentence, with the default state said rather than left to a badge.
    func rowAccessibilityLabel(_ card: SavedCard) -> String {
        let base = "\(cardLine(card)), \(expiryLine(card))"
        return card.isDefault ? "\(base), \(defaultBadge)" : base
    }

    /// The menu's spoken label names the card it acts on: "Card actions" alone would be several
    /// identical controls to a VoiceOver user.
    func actionsAccessibilityLabel(_ card: SavedCard) -> String {
        "\(actionsTitle), \(cardLine(card))"
    }

    /// The sentence a refusal shows.
    func message(for error: SavedCardValidationError) -> String {
        switch error {
        case .invalidNumber: L10n.savedCardsErrorTestCard.string
        case .invalidExpiry: L10n.savedCardsErrorExpiry.string
        case .expired: L10n.savedCardsErrorExpired.string
        case .invalidCVV: L10n.savedCardsErrorCVV.string
        case .missingHolder: L10n.savedCardsErrorHolder.string
        }
    }

    // MARK: Validation (pure)

    /// Every digit in `text`, and nothing else — so spaces and stray formatting cannot decide
    /// whether a number is accepted.
    static func digits(in text: String) -> String {
        text.filter(\.isNumber)
    }

    /// The card network, read from the first digits.
    static func brand(for digits: String) -> String {
        if digits.hasPrefix("4") { return "Visa" }
        if digits.hasPrefix("34") || digits.hasPrefix("37") { return "American Express" }
        let two = Int(digits.prefix(2)) ?? 0
        let four = Int(digits.prefix(4)) ?? 0
        if (51...55).contains(two) || (2221...2720).contains(four) { return "Mastercard" }
        return "Card"
    }

    /// Any number of a card's length is accepted: payment is simulated and nothing is charged.
    /// Only the last four digits are kept.
    static func isValidNumber(_ digits: String) -> Bool {
        (12...19).contains(digits.count)
    }

    static func securityCodeLength(for number: String) -> Int {
        brand(for: digits(in: number)) == "American Express" ? 4 : 3
    }

    /// Groups the digits as they are printed on the card, as the student types:
    /// 4-6-5 for American Express, fours for everything else.
    static func formattedNumber(_ text: String) -> String {
        let all = digits(in: text)
        let isAmex = brand(for: all) == "American Express"
        let breaks: Set<Int> = isAmex ? [4, 10] : [4, 8, 12, 16]
        var result = ""
        for (index, character) in all.prefix(isAmex ? 15 : 19).enumerated() {
            if breaks.contains(index) { result.append(" ") }
            result.append(character)
        }
        return result
    }

    /// "1228" → "12/28", as the student types.
    static func formattedExpiry(_ text: String) -> String {
        let value = String(digits(in: text).prefix(4))
        guard value.count > 2 else { return value }
        return "\(value.prefix(2))/\(value.dropFirst(2))"
    }

    /// "12/28" → (12, 2028). A two-digit year is 2000-based, the only reading a card printed
    /// "12/28" can have.
    static func expiry(from text: String) -> (month: Int, year: Int)? {
        let parts = text
            .split(separator: "/", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count == 2,
              let month = Int(parts[0]),
              let year = Int(parts[1]),
              (1...12).contains(month)
        else { return nil }

        switch parts[1].count {
        case 2: return (month, 2000 + year)
        case 4: return (month, year)
        default: return nil
        }
    }

    /// The whole rule, as one pure function.
    ///
    /// Order is deliberate and visible in the tests: the number, then the date, the CVV and the
    /// name, so each refusal points at one field. A card is valid THROUGH the last day of its expiry
    /// month, so one expiring this month is still accepted.
    static func validate(
        _ draft: AddCardDraft,
        now: Date,
        calendar: Calendar = .current
    ) -> Result<SavedCard, SavedCardValidationError> {
        let digits = digits(in: draft.number)
        guard isValidNumber(digits) else { return .failure(.invalidNumber) }

        guard let expiry = expiry(from: draft.expiry) else { return .failure(.invalidExpiry) }

        let components = calendar.dateComponents([.year, .month], from: now)
        let current = (year: components.year ?? 0, month: components.month ?? 0)
        guard (expiry.year, expiry.month) >= (current.year, current.month) else {
            return .failure(.expired)
        }

        let cvv = draft.cvv.trimmingCharacters(in: .whitespaces)
        guard cvv.count == securityCodeLength(for: digits), cvv.allSatisfy(\.isNumber) else { return .failure(.invalidCVV) }

        let holder = draft.holderName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !holder.isEmpty else { return .failure(.missingHolder) }

        // Only these five values survive: brand, last four, expiry, holder, default flag.
        return .success(SavedCard(
            brand: brand(for: digits),
            last4: String(digits.suffix(4)),
            expiryMonth: expiry.month,
            expiryYear: expiry.year,
            holderName: holder
        ))
    }

    // MARK: Actions

    func load() async {
        state = .loading
        actionError = nil
        do {
            cards = SavedCardRules.normalised(try await store.cards(for: uid))
            state = .loaded(cards)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Validates the draft and, if it passes, saves the card.
    ///
    /// The draft is not retained: this method reads it, keeps five fields and returns. That is the
    /// last moment a pan or a CVV exists in memory.
    ///
    /// In the payment flow the saved card also takes the default, because it is the card the
    /// student has just said they want to pay with — so `PaymentView` picks it up without a second
    /// choice. From Manage subscription the list is left as it was: a new card is appended, and the
    /// existing default keeps the flag.
    func add(_ draft: AddCardDraft) async -> AddOutcome {
        let card: SavedCard
        switch Self.validate(draft, now: now()) {
        case .failure(let error): return .rejected(error)
        case .success(let valid): card = valid
        }

        await write(SavedCardRules.adding(card, to: cards, makingDefault: isCheckout))
        guard actionError == nil else { return .failed }
        // The card as stored, so the caller hands back the one that is actually the default
        // rather than the validator's pristine copy.
        return .saved(cards.first { $0.id == card.id } ?? card)
    }

    func setDefault(_ card: SavedCard) async {
        await write(SavedCardRules.settingDefault(card.id, in: cards))
    }

    func remove(_ card: SavedCard) async {
        await write(SavedCardRules.removing(card.id, from: cards))
    }

    /// One write path, so every mutation leaves the list in `SavedCardRules`' shape and the view
    /// only ever renders what was persisted.
    private func write(_ updated: [SavedCard]) async {
        do {
            try await store.replace(updated, for: uid)
            cards = SavedCardRules.normalised(updated)
            state = .loaded(cards)
            actionError = nil
        } catch {
            actionError = AppError.from(error)
        }
    }
}
