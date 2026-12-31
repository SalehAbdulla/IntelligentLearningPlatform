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
        // The code belongs to the third choice, which is the only one that draws the field.
        viewModel.select(.coupon)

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
        viewModel.select(.coupon)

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
        viewModel.select(.coupon)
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
        viewModel.select(.coupon)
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
        viewModel.select(.coupon)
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
        viewModel.select(.coupon)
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

    // MARK: - The one choice (L03)

    @Test("Full price is the default, and it spends nothing")
    func fullPriceIsTheDefault() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)
        let order = try #require(viewModel.order)

        #expect(viewModel.choice == .fullPrice)
        #expect(order.walletFils == 0, "a credit nobody chose to spend is not spent")
        #expect(order.totalFils == viewModel.listPriceFils)
    }

    @Test("The wallet is spent ONLY for the wallet choice, and it is the choice that covers the order")
    func walletIsSpentOnlyForTheWalletChoice() async throws {
        let store = InMemorySubscriptionStore()
        let wallet = InMemoryWalletStore(seededWith: [
            WalletEntry(uid: "u1", kind: .credit, amountFils: 2_000, reason: .unusedPeriod, createdAt: Date())
        ])
        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, store: store, wallet: wallet
        )
        await viewModel.load()

        // Full price: the balance is visible to the choice but is NOT applied.
        #expect(viewModel.availableWalletCreditFils == 2_000)
        #expect(try #require(viewModel.order).walletFils == 0)
        #expect(viewModel.walletRow == nil, "no wallet row on a summary that spends no credit")

        // The wallet choice spends the DEFAULT share — 30 % of BHD 2.900, which is BHD 0.870, not the
        // whole balance: the student asked for a fixed slice of the price, not for every fil they hold.
        viewModel.select(.wallet)
        let order = try #require(viewModel.order)
        #expect(order.walletFils == 870)
        #expect(order.totalFils == 2_030, "2 900 − 870")
        #expect(viewModel.walletRow?.value.contains("0.870") == true)

        // …and back to full price puts the money straight back.
        viewModel.removeChoice()
        #expect(try #require(viewModel.order).walletFils == 0)
    }

    @Test("The wallet offers 30, 50 and 70 per cent, and starts at 30")
    func walletPercentChoicesAreDefinedOnce() {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .pro, term: .monthly)

        // ONE list, and the default is its first entry — so the chips, the label and the arithmetic
        // cannot drift apart.
        #expect(CheckoutViewModel.walletPercentChoices == [30, 50, 70])
        #expect(viewModel.walletPercent == CheckoutViewModel.walletPercentChoices[0])
        #expect(viewModel.walletPercent == 30, "the conservative default: money not spent is kept")
    }

    @Test("Each share of a Pro month is that percentage of BHD 7.500, rounded down")
    func walletSharesOfProMonthly() async throws {
        // A balance large enough for all three, so the credit cap never interferes: this test is the
        // PERCENTAGE arithmetic on its own. Pro monthly is BHD 7.500 → 2.250 / 3.750 / 5.250.
        let wallet = InMemoryWalletStore(seededWith: [
            WalletEntry(uid: "u1", kind: .credit, amountFils: 10_000, reason: .unusedPeriod, createdAt: Date())
        ])
        let viewModel = CheckoutViewModel(uid: "u1", plan: .pro, term: .monthly, wallet: wallet)
        await viewModel.load()
        viewModel.select(.wallet)

        #expect(viewModel.walletBasePriceFils == 7_500, "the percentage is of the PRICE")

        #expect(viewModel.walletPercent == 30)
        #expect(viewModel.walletShareFils == 2_250)
        #expect(try #require(viewModel.order).walletFils == 2_250)

        viewModel.walletPercent = 50
        #expect(viewModel.walletShareFils == 3_750)
        #expect(try #require(viewModel.order).walletFils == 3_750)

        // The largest share still leaves a third of the month on the card: no offered percentage covers
        // the whole price, which is why this test no longer asserts a zero total.
        viewModel.walletPercent = 70
        #expect(viewModel.walletShareFils == 5_250)
        let largest = try #require(viewModel.order)
        #expect(largest.walletFils == 5_250)
        #expect(largest.totalFils == 2_250, "7 500 − 5 250")

        // The row names the share and shows the money: "Wallet (70%)", −BHD 5.250.
        #expect(viewModel.walletRow?.label == L10n.subscriptionWalletPercentLine.string(70))
        #expect(viewModel.walletRow?.value.contains("5.250") == true)
    }

    @Test("A share that fits leaves the rest of the balance in the wallet, and the row says so")
    func walletShareLeavesTheRemainderSaved() async throws {
        let wallet = InMemoryWalletStore(seededWith: [
            WalletEntry(uid: "u1", kind: .credit, amountFils: 3_000, reason: .unusedPeriod, createdAt: Date())
        ])
        let viewModel = CheckoutViewModel(uid: "u1", plan: .pro, term: .monthly, wallet: wallet)
        await viewModel.load()
        viewModel.select(.wallet)

        // 30 % of 7.500 is 2.250, and the account holds 3.000 — so the share fits and BHD 0.750 stays.
        let order = try #require(viewModel.order)
        #expect(order.walletFils == 2_250)
        #expect(order.totalFils == 5_250)

        #expect(viewModel.walletSplitNote == L10n.subscriptionChoiceWalletSplit.string(
            MoneyText.price(5_250), MoneyText.price(750)
        ))
    }

    @Test("A balance smaller than the share caps the wallet at the balance")
    func walletShareIsCappedByTheBalance() async throws {
        let wallet = InMemoryWalletStore(seededWith: [
            WalletEntry(uid: "u1", kind: .credit, amountFils: 2_000, reason: .unusedPeriod, createdAt: Date())
        ])
        let viewModel = CheckoutViewModel(uid: "u1", plan: .pro, term: .monthly, wallet: wallet)
        await viewModel.load()
        viewModel.select(.wallet)
        viewModel.walletPercent = 50

        // 50 % of 7.500 is 3.750, but the account holds 2.000: the wallet takes the balance, and the
        // card is asked for the rest rather than the order failing.
        #expect(viewModel.walletShareFils == 3_750, "the OFFER is still half the price")
        #expect(viewModel.walletAppliedFils == 2_000, "what is SPENT is the balance")

        let order = try #require(viewModel.order)
        #expect(order.walletFils == 2_000)
        #expect(order.totalFils == 5_500, "7 500 − 2 000")

        // The row names the share the student CHOSE and shows what was actually applied, and the
        // sentence under the chips states both amounts — nothing stays behind, because it was all spent.
        #expect(viewModel.walletRow?.label == L10n.subscriptionWalletPercentLine.string(50))
        #expect(viewModel.walletRow?.value.contains("2.000") == true)
        #expect(viewModel.walletSplitNote == L10n.subscriptionChoiceWalletSplit.string(
            MoneyText.price(5_500), MoneyText.price(0)
        ))
    }

    func walletIsDisabledAtZero() async {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)
        await viewModel.load()

        #expect(viewModel.availableWalletCreditFils == 0)
        #expect(viewModel.canUseWallet == false)
        #expect(viewModel.isChoiceEnabled(.wallet) == false)
        #expect(viewModel.choiceDetail(.wallet) == L10n.subscriptionChoiceWalletEmpty.string)

        // Neither has a precondition of its own — nothing is locked, and the wallet has credit.
        #expect(viewModel.isChoiceEnabled(.fullPrice))
        #expect(viewModel.isChoiceEnabled(.coupon))
    }

    @Test("The code field exists only for the coupon choice, and changing choice takes the code with it")
    func changingChoiceDropsTheCode() async throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .annual)
        await viewModel.load()

        #expect(viewModel.showsPromoField == false, "nothing to type a code into on full price")

        viewModel.select(.coupon)
        #expect(viewModel.showsPromoField)

        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()
        #expect(try #require(viewModel.order).discountFils == 3_800)

        // Remove clears the code AND restores the list price, so the summary cannot show a discount
        // the choice above it has no way to explain.
        viewModel.removeChoice()

        let order = try #require(viewModel.order)
        #expect(order.discountFils == 0)
        #expect(order.promoCode == nil)
        #expect(order.totalFils == 19_000)
        #expect(viewModel.promoInput.isEmpty)
        #expect(viewModel.canRemovePromo == false)
        #expect(viewModel.showsPromoField == false)
    }

    // MARK: - The lock, and the way out of it

    @Test("Choosing the wallet LOCKS the coupon, and the lock holds in the model")
    func walletLocksTheCoupon() async throws {
        let wallet = InMemoryWalletStore(seededWith: [
            WalletEntry(uid: "u1", kind: .credit, amountFils: 2_000, reason: .unusedPeriod, createdAt: Date())
        ])
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly, wallet: wallet)
        await viewModel.load()
        viewModel.select(.wallet)

        #expect(viewModel.isChoiceLocked(.coupon))
        #expect(viewModel.isChoiceLocked(.wallet) == false, "a choice never locks itself")
        #expect(viewModel.isChoiceLocked(.fullPrice) == false, "full price is the way out, never locked")
        #expect(viewModel.isChoiceEnabled(.coupon) == false)
        #expect(viewModel.choiceDetail(.coupon) == L10n.subscriptionChoiceLocked.string)

        // THE VIEW IS NOT THE RULE. A direct selection has to be refused too, and a refusal must leave
        // the order exactly as it was — no code cleared, no re-price.
        let before = try #require(viewModel.order)
        viewModel.select(.coupon)
        #expect(viewModel.choice == .wallet)
        #expect(viewModel.order == before)
        #expect(viewModel.showsPromoField == false, "no code field while the wallet holds the order")
        #expect(viewModel.canApplyRewardCoupon == false)
    }

    @Test("Choosing the coupon LOCKS the wallet, and the discount survives the attempt")
    func couponLocksTheWallet() async throws {
        let wallet = InMemoryWalletStore(seededWith: [
            WalletEntry(uid: "u1", kind: .credit, amountFils: 2_000, reason: .unusedPeriod, createdAt: Date())
        ])
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly, wallet: wallet)
        await viewModel.load()
        viewModel.select(.coupon)
        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()
        #expect(try #require(viewModel.order).discountFils == 580)

        #expect(viewModel.isChoiceLocked(.wallet))
        #expect(viewModel.isChoiceEnabled(.wallet) == false)
        #expect(viewModel.choiceDetail(.wallet) == L10n.subscriptionChoiceLocked.string)

        // A wallet selection is refused, and the discount is exactly where it was.
        viewModel.select(.wallet)
        #expect(viewModel.choice == .coupon)
        #expect(viewModel.order?.discountFils == 580, "a refused selection must not disturb the order")
        #expect(viewModel.order?.walletFils == 0, "and must not spend credit either")
    }

    @Test("A code typed on another choice buys nothing")
    func codeOutsideTheCouponChoiceIsIgnored() throws {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)

        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()

        let order = try #require(viewModel.order)
        #expect(order.discountFils == 0)
        #expect(order.totalFils == 2_900)
        #expect(viewModel.promoMessage == nil, "no message: the field was never on screen")
    }

    @Test("Remove returns to full price, unlocks both and resets everything either choice set")
    func removeChoiceResetsEverything() async throws {
        let wallet = InMemoryWalletStore(seededWith: [
            WalletEntry(uid: "u1", kind: .credit, amountFils: 2_000, reason: .unusedPeriod, createdAt: Date())
        ])
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly, wallet: wallet)
        await viewModel.load()

        // A wallet order at a chosen share…
        viewModel.select(.wallet)
        viewModel.walletPercent = 50
        #expect(try #require(viewModel.order).walletFils == 1_450, "50 % of 2 900")
        #expect(viewModel.showsRemove(for: .wallet))
        #expect(viewModel.showsRemove(for: .coupon) == false)

        viewModel.removeChoice()

        // …is gone: full price, both savings reachable, and the share back to its default.
        #expect(viewModel.choice == .fullPrice)
        #expect(viewModel.walletPercent == 30)
        #expect(viewModel.isChoiceEnabled(.wallet))
        #expect(viewModel.isChoiceEnabled(.coupon))
        #expect(viewModel.showsRemove(for: .wallet) == false)
        #expect(viewModel.showsRemove(for: .fullPrice) == false, "full price IS the removal")

        let walletOrder = try #require(viewModel.order)
        #expect(walletOrder.walletFils == 0)
        #expect(walletOrder.totalFils == 2_900, "the list price, untouched")

        // …and the same from an applied code.
        viewModel.select(.coupon)
        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()
        #expect(viewModel.canRemovePromo)

        viewModel.removeChoice()

        #expect(viewModel.choice == .fullPrice)
        #expect(viewModel.promoInput.isEmpty)
        #expect(viewModel.promoMessage == nil)
        #expect(viewModel.canRemovePromo == false)
        #expect(try #require(viewModel.order).totalFils == 2_900)
    }

    @Test("Pay full price is always enabled, and taking it is the same as Remove")
    func fullPriceIsAlwaysEnabled() async throws {
        let wallet = InMemoryWalletStore(seededWith: [
            WalletEntry(uid: "u1", kind: .credit, amountFils: 2_000, reason: .unusedPeriod, createdAt: Date())
        ])
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly, wallet: wallet)
        await viewModel.load()
        #expect(viewModel.isChoiceEnabled(.fullPrice))

        viewModel.select(.wallet)
        #expect(viewModel.isChoiceEnabled(.fullPrice), "never locked by either saving")
        viewModel.removeChoice()
        #expect(viewModel.isChoiceEnabled(.fullPrice))

        viewModel.select(.coupon)
        #expect(viewModel.isChoiceEnabled(.fullPrice))
        viewModel.removeChoice()
        #expect(viewModel.isChoiceEnabled(.fullPrice))

        // Pressing the option already selected still does the work, so the button is never inert.
        viewModel.walletPercent = 70
        viewModel.removeChoice()
        #expect(viewModel.choice == .fullPrice)
        #expect(viewModel.walletPercent == 30)
    }

    @Test("No credit still says so — unless the other saving has locked the wallet")
    func walletEmptyMessageSurvives() async {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)
        await viewModel.load()

        // Unlocked and empty: the "no credit" sentence, unchanged.
        #expect(viewModel.isChoiceLocked(.wallet) == false)
        #expect(viewModel.isChoiceEnabled(.wallet) == false)
        #expect(viewModel.choiceDetail(.wallet) == L10n.subscriptionChoiceWalletEmpty.string)

        // Locked AND empty: the lock is the reason worth giving, because it is the one the student
        // can do something about right now.
        viewModel.select(.coupon)
        #expect(viewModel.isChoiceLocked(.wallet))
        #expect(viewModel.choiceDetail(.wallet) == L10n.subscriptionChoiceLocked.string)
    }

    @Test("The choice labels and detail lines come from the catalogue")
    func choiceCopyIsLocalised() {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)

        #expect(viewModel.choiceHeading == L10n.subscriptionChoiceHeading.string)
        #expect(viewModel.choiceTitle(.fullPrice) == L10n.subscriptionChoiceFullPrice.string)
        #expect(viewModel.choiceTitle(.coupon) == L10n.subscriptionChoiceCoupon.string)
        #expect(viewModel.choiceDetail(.fullPrice) == L10n.subscriptionChoiceFullPriceDetail.string)
        #expect(viewModel.choiceDetail(.coupon) == L10n.subscriptionChoiceCouponDetail.string)

        // The wallet's label carries the amount, so the student can size the payment up.
        #expect(viewModel.choiceTitle(.wallet) == L10n.subscriptionChoiceWallet.string(
            MoneyText.price(viewModel.availableWalletCreditFils)
        ))
    }

    // MARK: The stars card (F13)

    private var ledgerNow: Date { Date(timeIntervalSince1970: 1_700_000_000) }

    /// A live Plus coupon for `u1`, at the Plus tier's own amount.
    private func offeredPlusCoupon() -> RewardCoupon {
        let issued = ledgerNow
        return RewardCoupon(
            code: "STARS-PLUS-A1",
            plan: .plus,
            amountFils: RewardTier.plus.amountFils,
            issuedAt: issued,
            expiresAt: issued.addingTimeInterval(TimeInterval(RewardCoupon.validityDays) * 86_400)
        )
    }

    @Test("The stars card is drawn only for the coupon choice, and says when stars are spent")
    func starsCardFollowsTheChoice() {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)

        #expect(viewModel.showsStarsCard == false)

        viewModel.select(.coupon)

        #expect(viewModel.showsStarsCard)
        #expect(viewModel.starsAfterPaymentNote == L10n.subscriptionStarsAfterPayment.string)
    }

    @Test("Earned, used before and available all come from the ledger passed in")
    func starsLedgerFigures() async {
        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly,
            rewardCoupons: InMemoryRewardCouponStore(),
            starBalance: { 120 },
            starLedger: { CheckoutViewModel.StarLedger(earned: 170, spent: 50) }
        )
        viewModel.select(.coupon)
        await viewModel.loadCoupons()

        #expect(viewModel.starsEarnedValue == 170.formatted())
        #expect(viewModel.starsUsedBeforeValue == 50.formatted())
        #expect(viewModel.starsYouHaveValue == 120.formatted())
    }

    @Test("A caller that only knows the balance reads it as earned, with nothing spent")
    func starsLedgerFallsBackToBalance() async {
        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly,
            rewardCoupons: InMemoryRewardCouponStore(),
            starBalance: { 100 }
        )
        await viewModel.loadCoupons()

        #expect(viewModel.starsEarnedValue == 100.formatted())
        #expect(viewModel.starsUsedBeforeValue == 0.formatted())
    }

    @Test("The percentage is the coupon's share of the SELECTED term's catalogue price")
    func starsPercentOff() {
        // BHD 0.580 off BHD 2.900 is 20 %; the same amount off the annual BHD 19.000 is 3 %.
        let monthly = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)
        let annual = CheckoutViewModel(uid: "u1", plan: .plus, term: .annual)

        #expect(monthly.starsPercentOffText == L10n.subscriptionStarsPercentOff.string(20))
        #expect(annual.starsPercentOffText == L10n.subscriptionStarsPercentOff.string(3))
    }

    @Test("An offered coupon says what it costs, what is left and what is paid instead")
    func couponOfferFacts() async {
        let now = ledgerNow
        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly,
            rewardCoupons: InMemoryRewardCouponStore(seededWith: ["u1": [offeredPlusCoupon()]]),
            starBalance: { 60 },
            now: { now }
        )
        viewModel.select(.coupon)
        await viewModel.loadCoupons()

        #expect(viewModel.couponStarsUsedText == L10n.subscriptionStarsCouponUses.string(
            RewardTier.plus.requiredStars
        ))
        // 60 available less the 50 the coupon costs.
        #expect(viewModel.couponStarsLeftText == L10n.subscriptionStarsLeft.string(10))
        #expect(viewModel.couponPayInsteadText == L10n.subscriptionStarsPayInstead.string(
            MoneyText.price(2_900 - RewardTier.plus.amountFils),
            MoneyText.price(2_900)
        ))
        // A coupon IS on offer, so the shortfall line must stay away.
        #expect(viewModel.starsShortfallText == nil)
    }

    @Test("With no coupon the card says how many stars are missing, and for what")
    func starsShortfall() async {
        let now = ledgerNow
        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .pro, term: .monthly,
            rewardCoupons: InMemoryRewardCouponStore(),
            starBalance: { 40 },
            now: { now }
        )
        viewModel.select(.coupon)
        await viewModel.loadCoupons()

        #expect(viewModel.couponStarsUsedText == nil)
        #expect(viewModel.starsShortfallText == L10n.subscriptionStarsMoreToGet.string(
            RewardTier.pro.requiredStars - 40,
            MoneyText.price(RewardTier.pro.amountFils),
            SubscriptionPlan.pro.displayName
        ))
    }

    @Test("Both tiers are quoted with the percentage for the selected term")
    func starsTierExamples() {
        let viewModel = CheckoutViewModel(uid: "u1", plan: .plus, term: .monthly)
        let examples = viewModel.starsTierExamples

        #expect(examples.count == RewardTier.allCases.count)
        // 580 of 2 900 and 1 500 of 7 500 are both 20 %.
        #expect(examples[0] == L10n.subscriptionStarsTierExample.string(
            RewardTier.plus.requiredStars,
            MoneyText.price(RewardTier.plus.amountFils),
            SubscriptionPlan.plus.displayName,
            20
        ))
        #expect(examples[1] == L10n.subscriptionStarsTierExample.string(
            RewardTier.pro.requiredStars,
            MoneyText.price(RewardTier.pro.amountFils),
            SubscriptionPlan.pro.displayName,
            20
        ))
    }
}
