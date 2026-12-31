//
//  SavedCardsTests.swift
//  StudyForgeTests
//
//  F13 — the saved-card rules: what is accepted, what is refused, what is STORED, and how the
//  single-default invariant survives add / make-default / remove.
//
//  The encoding test is the important one: it asserts on the JSON that would be written to disk,
//  so "the full number and the CVV are never saved" is a fact about the file rather than a claim
//  about the code.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Saved cards (F13)")
@MainActor
struct SavedCardsTests {

    /// Mid-month so no time zone can move the rule across a month boundary.
    private var now: Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: 19))!
    }

    private func draft(
        number: String = "4242 4242 4242 4242",
        expiry: String = "12/28",
        cvv: String = "123",
        holder: String = "  Test Cardholder  "
    ) -> AddCardDraft {
        AddCardDraft(number: number, expiry: expiry, cvv: cvv, holderName: holder)
    }

    private func card(id: String, isDefault: Bool = false) -> SavedCard {
        SavedCard(
            id: id,
            brand: "Visa",
            last4: "4242",
            expiryMonth: 12,
            expiryYear: 2028,
            holderName: "Test Cardholder",
            isDefault: isDefault
        )
    }

    private func viewModel(
        purpose: SavedCardsViewModel.Purpose = .manage,
        seeded: [SavedCard] = []
    ) async -> SavedCardsViewModel {
        let store = InMemorySavedCardStore(seededWith: seeded.isEmpty ? [:] : ["u1": seeded])
        let model = SavedCardsViewModel(uid: "u1", store: store, purpose: purpose, now: { self.now })
        await model.load()
        return model
    }

    // MARK: Copy

    @Test("The screen is called Card details, and the row that opens it uses the same key")
    func screenIsCalledCardDetails() async {
        let model = await viewModel()
        // The agreed design name for boards 13/14. Asserted as a value rather than through the key
        // because the NAME is the thing the design fixes; `ManageSubscriptionView` reads the same
        // key, so the row and the screen cannot disagree.
        #expect(model.title == "Card details")
        #expect(model.title == L10n.savedCardsTitle.string)
    }

    // MARK: Validation

    @Test("A number that is too short or too long is refused")
    func wrongLengthsAreRefused() {
        for number in ["", "4242", "4242 4242 42", "4242 4242 4242 4242 4242"] {
            let result = SavedCardsViewModel.validate(draft(number: number), now: now)
            #expect(result == .failure(.invalidNumber), "\(number) must be refused")
        }

        let model = SavedCardsViewModel(uid: "u1", store: InMemorySavedCardStore())
        #expect(model.message(for: .invalidNumber) == L10n.savedCardsErrorTestCard.string)
    }

    @Test("Any number of a card's length is accepted, and the network comes from its first digits")
    func anyCardLengthNumberIsAccepted() {
        let cases = [
            ("5555 5555 5555 4444", "123", "Mastercard", "4444"),
            ("5554 4448 5566 885", "123", "Mastercard", "6885"),
            ("3782 822463 10005", "1234", "American Express", "0005"),
            ("9999 9999 9999 9999", "123", "Card", "9999"),
        ]
        for (number, cvv, brand, last4) in cases {
            let result = SavedCardsViewModel.validate(draft(number: number, cvv: cvv), now: now)
            guard case .success(let saved) = result else {
                Issue.record("\(number) must be accepted, got \(result)")
                continue
            }
            #expect(saved.brand == brand)
            #expect(saved.last4 == last4)
        }
    }

    @Test("The number and the expiry are grouped while typing")
    func typingIsFormatted() {
        #expect(SavedCardsViewModel.formattedNumber("4242424242424242") == "4242 4242 4242 4242")
        #expect(SavedCardsViewModel.formattedNumber("378282246310005") == "3782 822463 10005")
        #expect(SavedCardsViewModel.formattedExpiry("1228") == "12/28")
        #expect(SavedCardsViewModel.formattedExpiry("12") == "12")
    }

    @Test("An expiry in the past is refused, and this month is still valid")
    func expiredDatesAreRefused() {
        #expect(
            SavedCardsViewModel.validate(draft(expiry: "11/26"), now: now) == .failure(.expired),
            "last month has passed"
        )
        #expect(
            SavedCardsViewModel.validate(draft(expiry: "11/25"), now: now) == .failure(.expired),
            "last year has passed"
        )
        // Valid THROUGH the last day of the month, so the current month is not expired.
        #expect(SavedCardsViewModel.validate(draft(expiry: "12/26"), now: now) != .failure(.expired))
        // Unreadable dates are their own sentence, not "expired".
        #expect(SavedCardsViewModel.validate(draft(expiry: "13/28"), now: now) == .failure(.invalidExpiry))
        #expect(SavedCardsViewModel.validate(draft(expiry: "2028-12"), now: now) == .failure(.invalidExpiry))
    }

    @Test("The test card is accepted, and only last4, expiry and holder survive")
    func testCardIsAccepted() throws {
        // Spacing must not decide acceptance.
        for number in ["4242 4242 4242 4242", "4242424242424242", "4242-4242-4242-4242"] {
            let result = SavedCardsViewModel.validate(draft(number: number), now: now)
            guard case .success(let saved) = result else {
                Issue.record("\(number) must be accepted, got \(result)")
                continue
            }
            #expect(saved.brand == "Visa")
            #expect(saved.last4 == "4242")
            #expect(saved.expiryMonth == 12)
            #expect(saved.expiryYear == 2028)
            #expect(saved.holderName == "Test Cardholder", "the holder is trimmed")
            #expect(saved.isDefault == false, "the store decides the default, not the validator")
        }

        // A bad CVV and a blank holder are refused after the number and the date pass.
        #expect(SavedCardsViewModel.validate(draft(cvv: "12"), now: now) == .failure(.invalidCVV))
        #expect(SavedCardsViewModel.validate(draft(cvv: "12a"), now: now) == .failure(.invalidCVV))
        #expect(SavedCardsViewModel.validate(draft(holder: "   "), now: now) == .failure(.missingHolder))
    }

    @Test("The encoded card holds neither the full number nor the CVV")
    func encodingKeepsOnlyTheMaskedCard() async throws {
        let model = await viewModel()
        let outcome = await model.add(draft(cvv: "987"))
        guard case .saved(let saved) = outcome else {
            Issue.record("the test card must be saved, got \(outcome)")
            return
        }

        let data = try JSONEncoder().encode([saved])
        let json = try #require(String(data: data, encoding: .utf8))

        #expect(!json.contains("4242424242424242"), "the full number must never be encoded")
        #expect(!json.contains("4242 4242 4242 4242"), "the formatted number must never be encoded")
        #expect(!json.contains("987"), "the CVV must never be encoded")
        #expect(!json.lowercased().contains("cvv"), "there is no CVV field to encode")
        #expect(!json.lowercased().contains("number"), "there is no PAN field to encode")
        #expect(json.contains("\"last4\":\"4242\""), "only the last four are stored")

        // The wire format is exactly these seven keys, so a new stored field cannot appear unnoticed.
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        #expect(Set(object[0].keys) == [
            "id", "brand", "last4", "expiryMonth", "expiryYear", "holderName", "isDefault",
        ])
    }

    // MARK: The default card

    @Test("The first card saved becomes the default")
    func firstCardIsDefault() async throws {
        let model = await viewModel()
        #expect(model.isEmpty, "the empty state has no cards")

        let outcome = await model.add(draft())
        guard case .saved = outcome else {
            Issue.record("the first card must save, got \(outcome)")
            return
        }

        #expect(model.cards.count == 1)
        #expect(model.cards[0].isDefault, "a list with cards and no default would preselect nothing")
        #expect(model.isEmpty == false, "the empty state is gone once a card exists")
    }

    @Test("In the payment flow a saved card becomes the default, so it is the card Pay uses")
    func savedCardBecomesTheDefaultInThePaymentFlow() async throws {
        // The account already has a default: the card entered here must still win, because it is
        // the card the student has just said they want to pay with.
        let model = await viewModel(purpose: .checkout, seeded: [card(id: "a", isDefault: true)])

        let outcome = await model.add(draft())
        guard case .saved(let saved) = outcome else {
            Issue.record("the test card must save, got \(outcome)")
            return
        }

        #expect(saved.isDefault, "the saved card is the one the payment will use")
        #expect(model.cards.first?.id == "a", "the older card stays in the list")
        #expect(model.cards.filter(\.isDefault).map(\.id) == [saved.id], "still exactly one default")
        #expect(model.cardToPayWith?.id == saved.id)
    }

    @Test("From Manage subscription a second card does not take the default")
    func manageKeepsTheExistingDefault() async throws {
        let model = await viewModel(seeded: [card(id: "a", isDefault: true)])

        let outcome = await model.add(draft())
        guard case .saved(let saved) = outcome else {
            Issue.record("the test card must save, got \(outcome)")
            return
        }

        #expect(saved.isDefault == false, "today's behaviour: adding a card demotes nothing")
        #expect(model.cards.filter(\.isDefault).map(\.id) == ["a"])
    }

    @Test("The rule itself: adding with makingDefault hands the flag to the new card")
    func addingCanMakeTheNewCardDefault() {
        let existing = card(id: "a", isDefault: true)
        let added = SavedCard(
            id: "b",
            brand: "Mastercard",
            last4: "4444",
            expiryMonth: 1,
            expiryYear: 2029,
            holderName: "Test Cardholder"
        )

        #expect(SavedCardRules.adding(added, to: [existing]).filter(\.isDefault).map(\.id) == ["a"])
        #expect(
            SavedCardRules.adding(added, to: [existing], makingDefault: true).filter(\.isDefault).map(\.id) == ["b"]
        )
    }

    @Test("Continue to payment is offered only in the payment flow, and only with a card")
    func continueIsOfferedOnlyInThePaymentFlow() async {
        let emptyCheckout = await viewModel(purpose: .checkout)
        #expect(emptyCheckout.isCheckout)
        #expect(emptyCheckout.offersContinue == false, "there is nothing to continue with yet")
        #expect(emptyCheckout.continueTitle == "Continue to payment")
        #expect(emptyCheckout.continueTitle == L10n.savedCardsContinueToPayment.string)

        let checkout = await viewModel(purpose: .checkout, seeded: [card(id: "a", isDefault: true)])
        #expect(checkout.offersContinue)
        #expect(checkout.cardToPayWith?.id == "a", "Continue hands back the default card")

        let manage = await viewModel(seeded: [card(id: "a", isDefault: true)])
        #expect(manage.isCheckout == false)
        #expect(manage.offersContinue == false, "Manage subscription keeps Add a card as the only button")
    }

    @Test("Set as default moves the default, and only one card holds it")
    func settingDefaultMovesIt() async throws {
        let model = await viewModel(seeded: [card(id: "a", isDefault: true), card(id: "b")])
        #expect(model.cards.map(\.isDefault) == [true, false])

        await model.setDefault(card(id: "b"))

        #expect(model.cards.map(\.isDefault) == [false, true], "the old default stands down")
        #expect(model.cards.filter(\.isDefault).count == 1)
    }

    @Test("Removing the default promotes another card, and removing the last leaves none")
    func removingTheDefaultPromotesAnother() async throws {
        let model = await viewModel(seeded: [
            card(id: "a", isDefault: true), card(id: "b"), card(id: "c"),
        ])

        await model.remove(card(id: "a"))

        #expect(model.cards.map(\.id) == ["b", "c"])
        #expect(model.cards.first?.isDefault == true, "the list is never left with cards but no default")

        await model.remove(card(id: "b"))
        await model.remove(card(id: "c"))

        #expect(model.cards.isEmpty)
        #expect(model.isEmpty, "the empty state comes back")
    }

    @Test("A stored list with two defaults is repaired on read")
    func twoDefaultsAreRepaired() async {
        let model = await viewModel(seeded: [
            card(id: "a", isDefault: true), card(id: "b", isDefault: true),
        ])

        #expect(model.cards.filter(\.isDefault).map(\.id) == ["a"], "the first default wins")
    }

    // MARK: Store

    @Test("The file store keeps each account's cards apart and survives a new instance")
    func fileStoreIsPerUser() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("saved-card-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        try await FileSavedCardStore(directory: directory).replace([card(id: "a", isDefault: true)], for: "u1")

        #expect(try await FileSavedCardStore(directory: directory).cards(for: "u1").map(\.id) == ["a"])
        #expect(try await FileSavedCardStore(directory: directory).cards(for: "u2").isEmpty)
    }
}
