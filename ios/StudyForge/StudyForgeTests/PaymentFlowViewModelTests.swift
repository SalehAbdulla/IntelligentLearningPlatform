//
//  PaymentFlowViewModelTests.swift
//  StudyForgeTests
//
//  L04 / L07 / L08 / L09 — and, more importantly, the three security properties the feature
//  claims: the entitlement is written by the gateway (never by the UI), a decline writes no
//  entitlement, and a replayed order does not charge twice.
//

import Foundation
import PDFKit
import Testing
@testable import StudyForge

@Suite("Payment flow (F13)")
@MainActor
struct PaymentFlowViewModelTests {

    private func makeOrder(plan: SubscriptionPlan = .plus, term: BillingTerm = .monthly) throws -> Order {
        try Order.build(uid: "u1", plan: plan, term: term)
    }

    /// A saved card exactly as the add-card sheet would have produced it: here with the published test
    /// number. The holder is a fixture, not a person.
    private func savedCard(isDefault: Bool = true) -> SavedCard {
        SavedCard(
            brand: "Visa",
            last4: "4242",
            expiryMonth: 12,
            expiryYear: 2028,
            holderName: "Test Student",
            isDefault: isDefault
        )
    }

    /// A card store holding `cards` for the order's account (`u1`). Passing `[]` is "this student
    /// has saved no card"; leaving it out is "one default card", the state checkout needs.
    private func cardStore(_ cards: [SavedCard]? = nil) -> InMemorySavedCardStore {
        InMemorySavedCardStore(seededWith: ["u1": cards ?? [savedCard()]])
    }

    /// A view model with its saved cards already read — the state the screen is in when Pay first
    /// becomes usable, so a test asserts the charge rather than the load.
    ///
    /// - Parameter method: the method the student has picked. `.card` by default, because most of the
    ///   tests below are about what a CARD charge does; pass `nil` for the state the screen opens in,
    ///   where nothing is ticked and Pay is disabled until a choice is made.
    private func makeViewModel(
        plan: SubscriptionPlan = .plus,
        term: BillingTerm = .monthly,
        cards: [SavedCard]? = nil,
        method: PaymentMethod? = .card,
        gateway: SimulatedTapGateway
    ) async throws -> PaymentViewModel {
        let viewModel = PaymentViewModel(
            order: try makeOrder(plan: plan, term: term),
            gateway: gateway,
            savedCards: cardStore(cards)
        )
        viewModel.method = method
        await viewModel.loadSavedCards()
        return viewModel
    }

    @Test("A successful charge leaves an entitlement AND a receipt in the store")
    func successWritesBoth() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(gateway: gateway)

        await viewModel.pay()

        #expect(viewModel.receipt != nil)
        #expect(try await store.subscription(for: "u1")?.plan == .plus)
        #expect(try await store.subscription(for: "u1")?.isPremium == true)
        #expect(try await store.payments(for: "u1").count == 1)
    }

    @Test("A decline writes NO entitlement and surfaces the typed reason")
    func declineWritesNothing() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        await gateway.forceFailure(.cardDeclined)

        let viewModel = try await makeViewModel(gateway: gateway)
        await viewModel.pay()

        #expect(viewModel.failureReason == .cardDeclined)
        #expect(try await store.subscription(for: "u1") == nil, "a decline must not half-upgrade the account")
        #expect(viewModel.receipt == nil)
    }

    @Test("A declined card is not retryable; a network drop is")
    func retryabilityFollowsTheReason() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)

        await gateway.forceFailure(.cardDeclined)
        let declined = try await makeViewModel(gateway: gateway)
        await declined.pay()
        #expect(declined.canRetrySameMethod == false)

        await gateway.forceFailure(.network)
        let flaky = try await makeViewModel(gateway: gateway)
        await flaky.pay()
        #expect(flaky.canRetrySameMethod)
    }

    @Test("Replaying the same order reuses the original charge — no double charge")
    func replayIsIdempotent() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let order = try makeOrder()
        let cards = cardStore()

        for _ in 0..<2 {
            let viewModel = PaymentViewModel(order: order, gateway: gateway, savedCards: cards)
            viewModel.method = .card
            await viewModel.loadSavedCards()
            await viewModel.pay()
        }

        #expect(try await store.payments(for: "u1").count == 1)
    }

    @Test("Trying another method returns to the picker with the failure cleared")
    func chooseAnotherMethod() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        await gateway.forceFailure(.insufficientFunds)

        let viewModel = try await makeViewModel(gateway: gateway)
        await viewModel.pay()
        #expect(viewModel.failureReason != nil)

        viewModel.chooseAnotherMethod()
        #expect(viewModel.failureReason == nil)
        #expect(viewModel.phase == .choosing)
    }

    @Test("The receipt names the card's last four and the charge reference")
    func receiptRows() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(gateway: gateway)

        await viewModel.pay()

        let receipt = try #require(viewModel.receipt)
        let rows = viewModel.receiptRows(receipt)
        let values = rows.map(\.value).joined(separator: " | ")

        #expect(values.contains("4242"), "the sandbox card's last four")
        #expect(values.contains(receipt.tapChargeId))

        // Total first, then the split, then the traceable rows. With no credit spent the two money
        // rows carry the same figure, which is the honest reading: the card paid all of it, now.
        #expect(rows.map(\.id) == ["total", "charged", "method", "reference", "date"])
        #expect(rows[0].label == L10n.subscriptionReceiptTotal.string)
        #expect(rows[0].value == MoneyText.price(2_900))
        #expect(rows[1].label == L10n.subscriptionReceiptChargedNow.string)
        #expect(rows[1].value == MoneyText.price(receipt.amountFils))
    }

    @Test("A part-wallet receipt states the total, what credit covered and what the card was charged")
    func receiptSplitsTheWallet() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(gateway: gateway)

        let receipt = splitReceipt()
        let rows = viewModel.receiptRows(receipt)

        #expect(rows.map(\.id) == ["total", "wallet", "charged", "method", "reference", "date"])
        #expect(receipt.fullTotalFils == 1_150, "charge 300 + credit 850")
        #expect(rows[0].value == MoneyText.price(1_150), "the whole period, not the card's share")
        #expect(rows[1].label == L10n.subscriptionReceiptWallet.string)
        #expect(rows[1].value == MoneyText.price(850))
        #expect(rows[2].label == L10n.subscriptionReceiptChargedNow.string)
        #expect(rows[2].value == MoneyText.price(300), "what left the card")
    }

    @Test("The emailed receipt prints the same three amounts, and its VAT is of the full total")
    func receiptEmailTotalsTheFullValue() {
        let receipt = splitReceipt()

        let html = ReceiptMessage(receipt: receipt, name: "Layla").html

        #expect(html.contains(MoneyText.price(1_150)), "the period's total")
        #expect(html.contains(MoneyText.price(850)), "from wallet")
        #expect(html.contains(MoneyText.price(300)), "charged now")
        #expect(html.contains(L10n.subscriptionReceiptWallet.string))
        #expect(html.contains(L10n.subscriptionReceiptChargedNow.string))

        // Subtotal and VAT are taken from the FULL total, so they add up to the figure the receipt
        // calls the total — not to the card's share of it. VAT inside 1 150 is 105, not the 27 inside
        // the 300 the card was charged.
        #expect(receipt.fullVatFils == 105)
        #expect(receipt.fullSubtotalFils == 1_045)
        #expect(receipt.fullSubtotalFils + receipt.fullVatFils == receipt.fullTotalFils)
        #expect(html.contains(MoneyText.price(receipt.fullSubtotalFils)))
        #expect(html.contains(MoneyText.price(receipt.fullVatFils)))
    }

    @Test("The receipt carries the last four of the card that was saved")
    func receiptUsesTheSavedCard() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let card = SavedCard(
            brand: "Mastercard",
            last4: "4444",
            expiryMonth: 12,
            expiryYear: 2028,
            holderName: "Test Student",
            isDefault: true
        )
        let viewModel = try await makeViewModel(cards: [card], gateway: gateway)

        await viewModel.pay()

        #expect(viewModel.receipt?.last4 == "4444")
    }

    @Test("The unlocked list is the plan's entitlement, with unlimited spelled out")
    func unlockedRows() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(plan: .pro, gateway: gateway)

        await viewModel.pay()

        let rows = viewModel.unlockedRows(.pro)
        #expect(rows.count == 3)
        // Pro is unlimited on materials and groups.
        #expect(rows.contains { $0.value == L10n.subscriptionUnlimited.string })
    }

    @Test("KNET is not offered in the method list")
    func knetIsNotOffered() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(gateway: gateway)

        // The order summary on L03 names these three, so L04 must not offer a fourth.
        #expect(viewModel.methods == [.card, .benefitPay, .applePay])
        #expect(viewModel.methods.contains(.knet) == false)

        // …but the CASE survives, and still has its name: a stored KNET receipt from the gateway
        // (or from a student's history) has to render, and deleting the case would break reading
        // records the server still understands.
        #expect(PaymentMethod.allCases.contains(.knet), "the case stays; only the menu omits it")
        #expect(viewModel.methodName(.knet) == L10n.subscriptionMethodKnet.string)
    }

    // MARK: - The Card row and the saved card behind Pay (L04)

    @Test("With a saved card the Card row names it as the default")
    func cardRowNamesTheDefaultCard() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(gateway: gateway)

        let card = try #require(viewModel.defaultCard)
        #expect(card.last4 == "4242")
        #expect(card.isDefault)

        // "Visa •••• 4242 · default" — while CARD is the chosen method the row carries the marker.
        viewModel.method = .card
        #expect(viewModel.cardRowSummary == L10n.savedCardsDefaultLine.string(
            L10n.savedCardsCardLine.string(card.brand, card.last4)
        ))
        #expect(viewModel.cardRowSummary.contains("4242"))
        #expect(viewModel.cardRowSummary.contains("default"))

        // With ANOTHER method the default, the same card must not claim the status: the row still
        // names the card, and says nothing about a default it does not hold.
        viewModel.method = .applePay
        #expect(viewModel.cardRowSummary == L10n.savedCardsCardLine.string(card.brand, card.last4))
        #expect(viewModel.cardRowSummary.contains("default") == false)

        viewModel.method = .card

        // A card exists, so there is nothing to fix and Pay is live.
        #expect(viewModel.canPay)
        #expect(viewModel.cardRequiredHint == nil)
    }

    @Test("With no saved card the Card row offers to add one and Pay is disabled")
    func withoutACardPayIsDisabled() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(cards: [], method: nil, gateway: gateway)

        // Nothing is ticked yet, so the reason Pay is off is the missing choice.
        #expect(viewModel.method == nil, "the picker opens with no method selected")
        #expect(viewModel.canPay == false)
        #expect(viewModel.chooseMethodHint == L10n.subscriptionChooseMethodHint.string)

        // Choosing Card moves the reason to the card: there is none to charge.
        viewModel.method = .card
        #expect(viewModel.cardRowSummary == L10n.savedCardsAdd.string)
        #expect(viewModel.canPay == false)
        #expect(viewModel.chooseMethodHint == nil, "a method IS chosen now")
        #expect(viewModel.cardRequiredHint == L10n.subscriptionCardRequiredHint.string)
    }

    @Test("A Card payment with no card is refused before the gateway is asked")
    func payingWithoutACardChargesNothing() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(cards: [], gateway: gateway)

        // Card is the choice, and there is no card behind it.
        #expect(viewModel.method == PaymentMethod.card)

        await viewModel.pay()

        // Nothing started, nothing written: the screen must not begin a payment with no card.
        #expect(viewModel.phase == .choosing)
        #expect(viewModel.receipt == nil)
        #expect(try await store.payments(for: "u1").isEmpty)
    }

    @Test("Pay is disabled until a method is chosen, and says how to pay")
    func payNeedsAChosenMethod() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        // `nil`: the state the screen actually opens in, with a card saved and nothing ticked.
        let viewModel = try await makeViewModel(method: nil, gateway: gateway)

        #expect(viewModel.method == nil, "no method is pre-selected")
        #expect(viewModel.defaultCard != nil, "a card IS available — the choice is still the student's")
        #expect(viewModel.canPay == false)
        #expect(viewModel.chooseMethodHint == L10n.subscriptionChooseMethodHint.string)
        #expect(viewModel.cardRequiredHint == nil, "there is a card; the card is not the problem")

        // A Pay attempt with nothing chosen starts no charge at all.
        await viewModel.pay()
        #expect(viewModel.phase == .choosing)
        #expect(try await store.payments(for: "u1").isEmpty)

        // Choosing a method enables Pay and withdraws the hint.
        viewModel.method = .applePay
        #expect(viewModel.canPay)
        #expect(viewModel.chooseMethodHint == nil)

        // …and Card does too, because this account has a card.
        viewModel.method = .card
        #expect(viewModel.canPay)
        #expect(viewModel.chooseMethodHint == nil)
    }

    // MARK: - The card chosen in the payment flow

    @Test("The card chosen on the saved-cards screen enables Pay and charges nothing")
    func choosingACardEnablesPayWithoutCharging() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(cards: [], gateway: gateway)
        #expect(viewModel.canPay == false, "with no card there is nothing to charge")

        let chosen = SavedCard(
            id: "chosen",
            brand: "Visa",
            last4: "4242",
            expiryMonth: 12,
            expiryYear: 2028,
            holderName: "Test Student",
            isDefault: true
        )
        viewModel.selectCard(chosen)

        #expect(viewModel.defaultCard?.id == "chosen")
        #expect(viewModel.canPay, "a card exists, so Pay is live")
        #expect(viewModel.cardRequiredHint == nil)
        #expect(viewModel.cardRowSummary.contains("4242"))

        // Choosing a card is not paying: the charge still needs its own tap.
        #expect(viewModel.phase == .choosing)
        #expect(try await store.payments(for: "u1").isEmpty)
    }

    @Test("A card saved in the payment flow is the default card Pay picks up")
    func cardSavedInTheFlowIsTheOnePayUses() async throws {
        // An account that already has a default card. The one entered here must still win, because
        // that is the card the student has just said they want to pay with.
        let cardStore = InMemorySavedCardStore(seededWith: ["u1": [savedCard()]])
        let midMonth = try #require(
            Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: 19))
        )
        let cards = SavedCardsViewModel(
            uid: "u1",
            store: cardStore,
            purpose: .checkout,
            now: { midMonth }
        )
        await cards.load()

        let outcome = await cards.add(AddCardDraft(
            number: "5555 5555 5555 4444",
            expiry: "12/28",
            cvv: "123",
            holderName: "Test Student"
        ))
        guard case .saved(let saved) = outcome else {
            Issue.record("the new card must save, got \(outcome)")
            return
        }

        // The screen hands `saved` back to PaymentView…
        let gateway = SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        let payment = PaymentViewModel(order: try makeOrder(), gateway: gateway, savedCards: cardStore)
        await payment.loadSavedCards()

        // …and the store agrees: it is the default, so it is the card a payment would use.
        #expect(payment.defaultCard?.id == saved.id)
        #expect(payment.defaultCard?.last4 == "4444")
        // The method step is new: a card payment needs the card chosen before Pay is enabled.
        payment.method = .card
        #expect(payment.canPay)
    }

    @Test("The other methods do not need a saved card")
    func benefitPayNeedsNoCard() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(cards: [], method: nil, gateway: gateway)

        #expect(viewModel.canPay == false, "nothing has been chosen yet")

        viewModel.method = .benefitPay
        #expect(viewModel.requiresSavedCard == false)
        #expect(viewModel.canPay)
        #expect(viewModel.cardRequiredHint == nil)
        #expect(viewModel.chooseMethodHint == nil)

        await viewModel.pay()
        #expect(viewModel.receipt != nil, "BenefitPay needs no saved card to succeed")
    }

    // MARK: - The receipt as a PDF (F13)

    /// The receipt the PDF is built from: a month of Plus with VAT included, so every row on it has
    /// a value to print.
    private func receiptFixture() -> PaymentRecord {
        PaymentRecord(
            id: "r1",
            uid: "u1",
            plan: .plus,
            term: .monthly,
            amountFils: 1_150,
            vatFils: 150,
            currency: "BHD",
            method: .card,
            last4: "4242",
            tapChargeId: "chg_1",
            idempotencyKey: "u1:plus:monthly",
            status: .succeeded,
            paidAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }

    /// The same period part-paid by credit: BHD 1.150 in total, BHD 0.850 of it from the wallet and
    /// BHD 0.300 on the card.
    ///
    /// The VAT is deliberately different on the two bases — 27 inside the card charge, 105 inside the
    /// full total — so a receipt that split the wrong figure cannot pass.
    private func splitReceipt() -> PaymentRecord {
        var receipt = receiptFixture()
        receipt.amountFils = 300
        receipt.vatFils = 27
        receipt.walletFils = 850
        return receipt
    }

    @Test("A short receipt is exactly one PDF page, with no blank page after it")
    func shortReceiptIsOnePage() throws {
        let message = ReceiptMessage(receipt: receiptFixture(), name: "Layla")

        let url = try #require(message.pdfFile())
        defer { try? FileManager.default.removeItem(at: url) }

        let document = try #require(PDFDocument(url: url))
        #expect(document.pageCount == 1, "a one-page receipt must not carry a blank second page")
    }
}
