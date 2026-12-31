//
//  PaymentCatalogue.swift
//  StudyForge
//
//  F13, what each subscription tier costs and what it unlocks.
//  (docs/02 F13; docs/03 §L L01–L02; docs/04 §6; docs/05 §2 `subscriptions`.)
//
//  WHY THE CATALOGUE IS CODE AND NOT A FIRESTORE DOCUMENT
//  -----------------------------------------------------
//  `createCharge` already resolves the amount SERVER-SIDE from this same table
//  (`backend/functions/src/index.ts`), which is what makes a client-tampered price
//  harmless. The client copy exists only to DISPLAY a price before the call; it is never
//  the authority. Keeping the two tables identical is a review checklist item, and the
//  numbers here are asserted in `PaymentCatalogueTests` so a drift is a red test rather
//  than a wrong total on a receipt.
//
//  WHY FUNDS ARE STORED IN FILS, NOT DECIMAL
//  -----------------------------------------
//  The Bahraini dinar has THREE decimal places (1000 fils = BHD 1.000), and money in a
//  `Double` is a rounding error waiting to happen. Every amount is an `Int` count of
//  fils, and formatting to a human string happens once, at the edge.
//

import Foundation

/// How often a plan is billed (L01's monthly / annual toggle).
enum BillingTerm: String, Sendable, Codable, CaseIterable, Identifiable {
    case monthly
    case annual

    var id: String { rawValue }

    /// Months covered by one term.
    ///
    /// Derived here rather than written at each call site, so the "per month" figure the
    /// annual toggle shows is computed from the term itself and cannot disagree with it.
    var months: Int {
        switch self {
        case .monthly: 1
        case .annual: 12
        }
    }
}

/// The currency the catalogue is priced in. A one-value namespace today, but naming it
/// stops `"BHD"` and `1000` from being typed at four call sites.
enum MoneyCurrency {
    /// ISO 4217 code. Not localised, it is an identifier, like a UID.
    static let bhd = "BHD"

    /// Fils per dinar. Bahrain uses three minor-unit digits, not two.
    static let minorUnitsPerMajor = 1000
}

/// One entitlement a plan grants, and how much of it.
///
/// WHY A TABLE AND NOT A SWITCH PER SCREEN
/// ---------------------------------------
/// Every limit the paywall, the compare table, the receipt and the subscription screen show is read
/// from here, so a number can only be changed in one place and no two screens can disagree about
/// it. The three features that are not a simple count (publishing a quiz, competitions, and the pair
/// of groups × members) are modelled with the same record rather than with extra flags: `isUnlocked`
/// says whether the tier has it at all, `cap` is how much, and `perUnit` is the second half of a
/// pair.
struct PlanEntitlement: Equatable, Sendable, Identifiable {

    /// What the row is about.
    enum Feature: String, Sendable, CaseIterable, Identifiable {
        case aiGenerations
        case savedMaterials
        case privateGroups
        case publishQuiz
        case competitions

        var id: String { rawValue }

        /// The row's label on the paywall and the compare table.
        var title: String {
            switch self {
            case .aiGenerations: L10n.subscriptionFeatureAI.string
            case .savedMaterials: L10n.subscriptionFeatureMaterials.string
            case .privateGroups: L10n.subscriptionFeatureGroupsMembers.string
            case .publishQuiz: L10n.subscriptionFeaturePublish.string
            case .competitions: L10n.subscriptionFeatureCompetitions.string
            }
        }
    }

    let feature: Feature

    /// Whether this tier has the feature at all. `false` is what the screens draw as "Locked".
    let isUnlocked: Bool

    /// How many a month, or how many in total — `nil` when the tier does not cap it.
    let cap: Int?

    /// The second number of a pair: members per private group. `nil` for every other feature.
    let perUnit: Int?

    var id: String { feature.rawValue }

    /// The value as the compare table's cell: a number, `Unlimited`, or `Locked`.
    var displayValue: String {
        guard isUnlocked else { return L10n.subscriptionLocked.string }
        guard let cap else { return L10n.subscriptionUnlimited.string }
        if let perUnit { return L10n.subscriptionGroupsMembersValue.string(cap, perUnit) }
        if feature == .competitions { return L10n.subscriptionPerMonthValue.string(cap) }
        return "\(cap)"
    }
}

/// The single source of plan pricing and entitlements (docs/04 §6's BHD table).
enum PaymentCatalogue {

    /// Bahrain VAT. A single constant, because a rate typed at three sites is three
    /// chances to disagree, and disagreement shows up as a receipt that does not add up.
    static let vatPercent = 10

    /// The VAT portion INSIDE a VAT-inclusive amount, in fils.
    ///
    /// VAT is extracted from the inclusive figure and never added on top (docs/04 §6), so
    /// `vatPortion + (total - vatPortion) == total` exactly: the VAT is the rounded remainder rather
    /// than a second rounded number.
    ///
    /// ONE function, because two callers need this arithmetic for two different bases: the gateway
    /// splits what it charges, and the receipt splits the period's FULL value (charge plus wallet).
    /// A second copy of this rounding would be a receipt whose subtotal and VAT do not add up to the
    /// total it prints.
    static func vatPortion(inFils total: Int) -> Int {
        Int((Double(total) * Double(vatPercent) / Double(100 + vatPercent)).rounded())
    }

    /// The plans shown on the paywall, in display order (L01).
    static let purchasablePlans: [SubscriptionPlan] = [.free, .plus, .pro]

    /// The plan carrying L01's "recommended" ribbon.
    static let recommendedPlan: SubscriptionPlan = .plus

    /// The five limits every plan is judged by, in the order the screens show them.
    ///
    /// ONE table, read by the plan cards, the compare matrix, the receipt's "unlocked" list and the
    /// subscription screen. The AI ceiling comes from `SubscriptionPlan.monthlyAIGenerationLimit`
    /// rather than from a literal here, because that is the number the governor ENFORCES — a second
    /// copy would be a screen promising an allowance the app does not give.
    static func entitlements(for plan: SubscriptionPlan) -> [PlanEntitlement] {
        [
            PlanEntitlement(
                feature: .aiGenerations,
                isUnlocked: true,
                cap: plan.monthlyAIGenerationLimit == .max ? nil : plan.monthlyAIGenerationLimit,
                perUnit: nil
            ),
            PlanEntitlement(
                feature: .savedMaterials,
                isUnlocked: true,
                cap: savedMaterials(for: plan),
                perUnit: nil
            ),
            PlanEntitlement(
                feature: .privateGroups,
                isUnlocked: true,
                cap: privateGroups(for: plan),
                perUnit: membersPerGroup(for: plan)
            ),
            // Publishing a quiz — and so earning stars from it — is a paid feature with no cap.
            PlanEntitlement(feature: .publishQuiz, isUnlocked: plan.isPaid, cap: nil, perUnit: nil),
            // Competitions are paid-only, and Plus's are limited per month; Pro's are not.
            PlanEntitlement(
                feature: .competitions,
                isUnlocked: plan.isPaid,
                cap: plan == .plus ? competitionsPerMonth : nil,
                perUnit: nil
            ),
        ]
    }

    /// One entitlement, or `nil` for a feature no plan has.
    static func entitlement(_ feature: PlanEntitlement.Feature, for plan: SubscriptionPlan) -> PlanEntitlement? {
        entitlements(for: plan).first { $0.feature == feature }
    }

    /// Saved materials a plan may hold, or `nil` for unlimited (docs/04 §6).
    static func savedMaterials(for plan: SubscriptionPlan) -> Int? {
        switch plan {
        case .free: 20
        case .plus: 200
        case .pro: nil
        }
    }

    /// Private group spaces a plan may own. Pro is FIVE rather than unlimited — the design caps it.
    static func privateGroups(for plan: SubscriptionPlan) -> Int? {
        switch plan {
        case .free: 1
        case .plus: 3
        case .pro: 5
        }
    }

    /// Members a private group may hold, per plan.
    static func membersPerGroup(for plan: SubscriptionPlan) -> Int? {
        switch plan {
        case .free: 5
        case .plus: 7
        case .pro: 10
        }
    }

    /// Competitions Plus may run a month. Pro's are uncapped; Free has none.
    static let competitionsPerMonth = 10

    /// Price in fils for a plan and term, or `nil` when the combination is not sold.
    ///
    /// Free has no annual term and never will, a paid annual price for a free plan is a
    /// distinction without a difference, and modelling it as `0` would invent a checkout
    /// for something that costs nothing.
    static func priceInFils(_ plan: SubscriptionPlan, _ term: BillingTerm) -> Int? {
        switch (plan, term) {
        case (.free, _): nil
        case (.plus, .monthly): 2_900
        case (.plus, .annual): 19_000
        case (.pro, .monthly): 7_500
        case (.pro, .annual): 49_000
        }
    }

    /// How much cheaper the annual term is than twelve monthly payments, as a whole percent.
    ///
    /// This is L01's "save %" badge and it is COMPUTED, not a hard-coded `17`: if a price
    /// changes, the badge follows. `nil` when there is no annual price to compare.
    static func annualSavingPercent(_ plan: SubscriptionPlan) -> Int? {
        guard
            let monthly = priceInFils(plan, .monthly), monthly > 0,
            let annual = priceInFils(plan, .annual)
        else { return nil }

        let twelveMonthly = monthly * 12
        guard twelveMonthly > 0 else { return nil }
        return Int((Double(twelveMonthly - annual) / Double(twelveMonthly) * 100).rounded())
    }

    /// A fils amount as a human string with three decimals and the locale's grouping,
    /// `1 900` fils renders as `1.900`.
    ///
    /// The currency CODE is deliberately not baked in here: L10n wraps this number, so the
    /// caller can decide where the code goes. The default is English because the app ships
    /// English only.
    static func amountString(_ fils: Int, locale: Locale = Locale(identifier: "en_US")) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 3
        formatter.maximumFractionDigits = 3
        formatter.locale = locale

        let value = Double(fils) / Double(MoneyCurrency.minorUnitsPerMajor)
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.3f", value)
    }
}

// MARK: - Per-plan entitlements

extension SubscriptionPlan {

    /// Whether this plan is a paid tier. Read by the paywall to decide what to show and
    /// by the receipt to decide what a purchase actually unlocked.
    var isPaid: Bool { self != .free }

    /// Saved materials the plan may hold, or `nil` for unlimited.
    ///
    /// Delegates to `PaymentCatalogue`, which is where every limit lives: this accessor exists so
    /// callers that already hold a plan do not have to reach for the catalogue, not as a second
    /// place to keep the numbers.
    var includedMaterials: Int? { PaymentCatalogue.savedMaterials(for: self) }

    /// Private group spaces the plan may own, or `nil` for unlimited.
    var includedGroupSpaces: Int? { PaymentCatalogue.privateGroups(for: self) }

    /// Members a private group may hold on this plan.
    var membersPerGroup: Int? { PaymentCatalogue.membersPerGroup(for: self) }

    /// The plans strictly below this one (cheapest first), the tiers a receipt's
    /// "unlocked features" delta is measured against (L08).
    var upgradedFrom: [SubscriptionPlan] {
        SubscriptionPlan.allCases.filter { $0.monthlyAIGenerationLimit < monthlyAIGenerationLimit }
    }
}
