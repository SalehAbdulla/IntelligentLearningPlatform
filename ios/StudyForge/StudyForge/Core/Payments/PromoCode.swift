//
//  PromoCode.swift
//  StudyForge
//
//  F13 — the discount entered on the order summary (docs/03 §L L03).
//
//  HONEST SCOPE NOTE
//  -----------------
//  In production `promoCodes/{code}` is a Cloud-Function-ONLY collection (docs/05 §2): a
//  client that could read the table could enumerate every code, and one that could write it
//  could mint its own. So the authority is the server, and the discount that matters is
//  applied again inside `createCharge`.
//
//  This local table exists for the same reason every other store does — so the field is
//  demonstrable with no Firebase project — and it is deliberately marked as sandbox data
//  rather than presented as the real thing.
//

import Foundation

/// A discount code: a percentage off (a typed promo) or a fixed amount off (a star coupon).
///
/// WHY ONE TYPE FOR BOTH
/// ---------------------
/// `Order.build` applies exactly one discount, and it already knows how to do it: a code and a
/// number of fils off. A star coupon is the same shape with a FIXED amount instead of a
/// percentage, so modelling it as a second discount type would give the order, the VAT split and
/// the receipt a second arithmetic to keep right. Here the two forms differ in one enum and nowhere
/// else, and the checkout keeps its single path.
///
/// WHY A STAR COUPON IS NOT A PERCENTAGE
/// -------------------------------------
/// Its value is published in money — BHD 0.580 off Plus, BHD 1.500 off Pro — and a percentage is
/// not the same promise: 20 % of an annual price is a different amount every time the price moves,
/// and a coupon that "lasts 30 days" would be worth less the day after a price cut. The fixed
/// amount is what the student was told they earned.
struct PromoCode: Identifiable, Equatable, Sendable, Codable {

    /// How a code takes money off the list price.
    enum Discount: Equatable, Sendable, Codable {

        /// Whole percent off — the ONLY form a TYPED code takes.
        case percent(Int)

        /// A fixed number of fils off — the form a star coupon takes.
        case fixed(Int)
    }

    /// The stored code, already upper-cased (see `normalise`).
    let code: String

    /// The discount this code applies.
    let discount: Discount

    var id: String { code }

    /// Whole percent off, or `nil` when the code carries a fixed amount instead.
    var percentOff: Int? {
        if case .percent(let value) = discount { return value }
        return nil
    }

    /// The fixed amount off in fils, or `nil` when the code carries a percentage instead.
    var fixedFils: Int? {
        if case .fixed(let value) = discount { return value }
        return nil
    }

    /// A percentage code. Clamped at construction so no code can discount more than 100 %.
    init(code: String, percentOff: Int) {
        self.code = PromoCode.normalise(code)
        self.discount = .percent(max(0, min(100, percentOff)))
    }

    /// A fixed-amount code — a star coupon's form.
    init(code: String, fixedFils: Int) {
        self.code = PromoCode.normalise(code)
        self.discount = .fixed(max(0, fixedFils))
    }

    /// The discount, in fils, on a VAT-INCLUSIVE list amount.
    ///
    /// A percentage is rounded DOWN: a promo may never discount more than its stated percentage
    /// once rounding is applied, so the charged total can only ever be the same or higher than the
    /// student was shown — never a surprise. (A discount that rounds UP is a receipt that does not
    /// match the order summary.)
    ///
    /// A fixed amount is capped at the list price, so a coupon larger than the order takes it to
    /// zero rather than below it — the same cap `Order.build` applies to store credit.
    func discountFils(on listFils: Int) -> Int {
        switch discount {
        case .percent(let percentOff):
            return Int((Double(listFils) * Double(percentOff) / 100).rounded(.down))
        case .fixed(let fils):
            return max(0, min(fils, listFils))
        }
    }

    /// Trims and upper-cases raw input so `" study20 "` matches `STUDY20`.
    ///
    /// Codes are case-insensitive to the user and case-sensitive in storage — a single
    /// normalisation point keeps the two from disagreeing.
    static func normalise(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }
}

/// The stand-in promo table used until the Cloud Function owns codes (see the note above).
enum PromoSandbox {

    /// Codes that work in the demo build.
    static let codes: [PromoCode] = [
        PromoCode(code: "STUDY20", percentOff: 20),
        PromoCode(code: "WELCOME10", percentOff: 10),
    ]

    /// Validates raw input, returning the matching code or `nil`.
    ///
    /// An unknown code returns `nil` rather than throwing: L03 treats a bad code as inline
    /// field feedback, not as a screen-level failure, so the checkout is not interrupted by
    /// a typo.
    static func validate(_ raw: String) -> PromoCode? {
        let normalised = PromoCode.normalise(raw)
        guard !normalised.isEmpty else { return nil }
        return codes.first { $0.code == normalised }
    }
}
