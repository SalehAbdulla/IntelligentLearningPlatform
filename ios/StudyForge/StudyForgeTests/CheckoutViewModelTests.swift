//
//  CheckoutViewModelTests.swift
//  StudyForgeTests
//
//  L03's arithmetic and the promo field. The whole point of this screen is that the numbers
//  add up in front of the student, so the first test is that they do.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Checkout (F13)")
@MainActor
struct CheckoutViewModelTests {

    @Test("Order: the VAT-exclusive subtotal plus VAT is the total, with no discount")
    func totalsAddUp() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .annual)
        let order = try #require(viewModel.order)

        #expect(order.totalFils == 19_000)
        #expect(order.subtotalFils + order.vatFils == order.totalFils)
        #expect(order.discountFils == 0)
    }

    @Test("VAT is the portion inside the total, not an addition to it")
    func vatIsInclusive() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .pro, term: .monthly)
        let order = try #require(viewModel.order)

        #expect(order.totalFils == 7_500)
        #expect(order.vatFils == 682)          // 7 500 * 10/110, rounded
        #expect(order.subtotalFils == 6_818)
    }

    @Test("A valid promo discounts the price and is echoed on the order")
    func validPromo() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)

        viewModel.promoInput = "  study20  "     // case- and whitespace-insensitive
        viewModel.applyPromo()

        let order = try #require(viewModel.order)
        #expect(order.discountFils == 580)       // 20 % of 2 900
        #expect(order.totalFils == 2_320)
        #expect(order.promoCode == "STUDY20")
        #expect(viewModel.promoIsError == false)
        #expect(viewModel.hasDiscount)
    }

    @Test("An unknown promo is inline feedback, not a failure — the order stays priced")
    func invalidPromo() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)

        viewModel.promoInput = "NOT-A-CODE"
        viewModel.applyPromo()

        let order = try #require(viewModel.order)
        #expect(viewModel.promoIsError)
        #expect(order.discountFils == 0)
        #expect(order.totalFils == 2_900)
        #expect(order.promoCode == nil)
    }

    @Test("Clearing a promo restores the list price")
    func clearPromo() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)
        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()

        viewModel.clearPromo()

        let order = try #require(viewModel.order)
        #expect(order.discountFils == 0)
        #expect(order.totalFils == 2_900)
        #expect(viewModel.promoInput.isEmpty)
        #expect(viewModel.promoMessage == nil)
    }

    @Test("Proceeding is gated on accepting the terms")
    func termsGate() {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)

        #expect(viewModel.canProceed == false, "the terms must be accepted first")

        viewModel.termsAccepted = true
        #expect(viewModel.canProceed)
    }

    @Test("The copy comes from the catalogue, and nothing claims what the model cannot support")
    func copyIsLocalised() {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .annual)

        #expect(viewModel.title == L10n.subscriptionCheckoutTitle.string)
        #expect(viewModel.termValue == L10n.subscriptionTermAnnual.string)
        #expect(viewModel.planValue == SubscriptionPlan.plus.displayName)
        #expect(viewModel.listPriceLabel == L10n.subscriptionListPrice.string)
        #expect(viewModel.paymentChoiceNote == L10n.subscriptionPaymentChoiceNote.string)
        #expect(viewModel.simulatedChargeNote == L10n.subscriptionSimulatedCharge.string)

        // The sandbox note names the two device-only codes and stops there. Neither "single use"
        // nor an expiry is modelled by `PromoCode`, so a note promising either would be a lie.
        #expect(viewModel.promoSandboxNote.contains("STUDY20"))
        #expect(viewModel.promoSandboxNote.contains("WELCOME10"))
        #expect(!viewModel.promoSandboxNote.lowercased().contains("single use"))
        #expect(!viewModel.promoSandboxNote.lowercased().contains("expires"))
    }

    // MARK: - The order summary the design specifies (L03)

    @Test("The list-price row is the catalogue's gross price, for either term")
    func listPriceRow() throws {
        let annual = CheckoutViewModel(uid: "u1", plan: .plus, term: .annual)
        #expect(annual.listPriceFils == 19_000)
        #expect(annual.listPriceFils == PaymentCatalogue.priceInFils(.plus, .annual))
        #expect(annual.listPriceValue.contains("19.000"))

        let monthly = CheckoutViewModel(uid: "u1", plan: .pro, term: .monthly)
        #expect(monthly.listPriceFils == 7_500)
        #expect(monthly.listPriceFils == PaymentCatalogue.priceInFils(.pro, .monthly))
        #expect(monthly.listPriceValue.contains("7.500"))
    }

    @Test("The discount row names the applied code, and gross − discount is the total")
    func discountRowNamesTheCode() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .annual)
        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()

        let order = try #require(viewModel.order)
        let row = try #require(viewModel.appliedDiscountRow, "a code was applied")

        #expect(row.id == "discount")
        #expect(row.label == L10n.subscriptionPromoLine.string("STUDY20"))
        #expect(row.label.contains("STUDY20"))
        #expect(row.value.contains("3.800"))
        #expect(viewModel.canRemovePromo)

        // The three numbers the screen shows must reconcile: this is the row the design adds.
        let list = try #require(viewModel.listPriceFils)
        #expect(list == 19_000)
        #expect(order.discountFils == 3_800)
        #expect(list - order.discountFils == order.totalFils)
    }

    @Test("The includes-VAT sentence quotes the order's own VAT portion")
    func includesVatNote() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .annual)
        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()

        let order = try #require(viewModel.order)
        #expect(order.vatFils == 1_382)      // 15 200 * 10/110, rounded

        #expect(viewModel.includesVatNote == L10n.subscriptionIncludesVat.string(
            PaymentCatalogue.vatPercent,
            MoneyText.price(order.vatFils)
        ))
        #expect(viewModel.includesVatNote.contains("10%"))
        #expect(viewModel.includesVatNote.contains("1.382"))
    }

    @Test("Clearing the code removes the discount row, and the Remove control with it")
    func clearingHidesTheDiscountRow() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .annual)
        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()

        #expect(viewModel.appliedDiscountRow != nil)
        #expect(viewModel.canRemovePromo)

        viewModel.clearPromo()

        #expect(viewModel.appliedDiscountRow == nil)
        #expect(viewModel.canRemovePromo == false)
        #expect(viewModel.hasDiscount == false)

        // …and the price is back to the list price, which the row above still shows.
        let order = try #require(viewModel.order)
        #expect(order.discountFils == 0)
        #expect(order.totalFils == viewModel.listPriceFils)
    }
}
