//
//  SubscriptionValue.swift
//  StudyForge
//
//  F13 — what is left of a paid period, which changes that period allows, and the
//  one-discount-a-month rule.
//
//  WHY THE UNUSED VALUE IS A SHARE OF THE PRICE PAID, NOT OF THE LIST PRICE
//  ----------------------------------------------------------------------
//  A student who paid BHD 2.320 for the month (a 20 % code) has BHD 2.320 of value in it, not
//  BHD 2.900. Crediting the list price would refund a discount the student never paid, which is
//  money the app would be making up. So the share is taken from `paidFils` — the price after the
//  discount, however it was split between card and wallet.
//
//  WHY "DAYS LEFT AFTER TODAY"
//  ---------------------------
//  The day the student is standing in has already been served: they have had today's access. So the
//  count starts tomorrow, and the answer for an upgrade made on the first day of a 31-day period is
//  30 days, not 31. Rounding is DOWN throughout, for the same reason a promo rounds down: a credit
//  may never be larger than the value actually left.
//
//  WHY THE CANCEL-NOW FLOOR USES THE AI ALLOWANCE TOO
//  --------------------------------------------------
//  Access to a monthly Plus period is not only time, it is also the month's AI generations. A
//  student who has spent all 100 and cancels on day one has had the whole value of the month, so
//  the credit is the SMALLER of the two shares. Without that floor, "use the allowance, then cancel
//  for a refund" would be a way to get a free month.
//

import Foundation

/// The arithmetic of a paid period: days, shares and the credit a change returns.
enum SubscriptionValue {

    /// Whole calendar days from `start` to `end`, floored at 1 so a period can never divide by zero.
    ///
    /// Calendar arithmetic rather than `86_400` multiples: a period that spans a daylight-saving
    /// change is still one day shorter than a 24-hour count says it is, and a share computed from
    /// the wrong denominator is a credit that is wrong by a day's worth of money.
    static func daysInPeriod(from start: Date, to end: Date, calendar: Calendar = .current) -> Int {
        let first = calendar.startOfDay(for: start)
        let last = calendar.startOfDay(for: end)
        let days = calendar.dateComponents([.day], from: first, to: last).day ?? 0
        return max(1, days)
    }

    /// Whole days still to be served at `now`, counting from tomorrow.
    ///
    /// 0 once the period has ended, and 0 on the last day of the period — the student has today,
    /// and today is already theirs.
    static func daysLeft(after now: Date, periodEnd: Date, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: now)
        let end = calendar.startOfDay(for: periodEnd)
        guard end > today else { return 0 }

        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        let days = calendar.dateComponents([.day], from: tomorrow, to: end).day ?? 0
        return max(0, days)
    }

    /// The unused value of a period, in fils.
    ///
    /// `paidFils × daysLeft / daysInPeriod`, rounded down. Zero when the period is over or when the
    /// account paid nothing for it.
    static func unusedValueFils(
        paidFils: Int,
        periodStart: Date,
        periodEnd: Date,
        now: Date,
        calendar: Calendar = .current
    ) -> Int {
        guard paidFils > 0 else { return 0 }
        let total = daysInPeriod(from: periodStart, to: periodEnd, calendar: calendar)
        let left = daysLeft(after: now, periodEnd: periodEnd, calendar: calendar)
        guard left > 0 else { return 0 }
        return paidFils * left / total
    }


    /// What cancelling NOW returns to the wallet.
    ///
    /// The smaller of the time share and — for a MONTHLY Plus period — the AI-allowance share. See
    /// the file header for why the second floor exists. An annual period has no monthly allowance
    /// to compare against, so it uses the time share alone.
    static func cancelNowCreditFils(
        paidFils: Int,
        periodStart: Date,
        periodEnd: Date,
        term: BillingTerm,
        aiUsed: Int,
        aiLimit: Int,
        now: Date,
        calendar: Calendar = .current
    ) -> Int {
        let byTime = unusedValueFils(
            paidFils: paidFils,
            periodStart: periodStart,
            periodEnd: periodEnd,
            now: now,
            calendar: calendar
        )

        guard term == .monthly, aiLimit > 0, aiLimit != .max else { return byTime }

        let remaining = max(0, aiLimit - aiUsed)
        let byAllowance = paidFils * remaining / aiLimit
        return min(byTime, byAllowance)
    }

    /// The same calculation for a whole subscription, or 0 when there is no paid period to value.
    static func cancelNowCreditFils(
        for subscription: Subscription,
        aiUsed: Int,
        aiLimit: Int,
        now: Date,
        calendar: Calendar = .current
    ) -> Int {
        guard subscription.plan.isPaid,
              let start = subscription.periodStart,
              let end = subscription.periodEnd else { return 0 }

        return cancelNowCreditFils(
            paidFils: subscription.paidFils,
            periodStart: start,
            periodEnd: end,
            term: subscription.term,
            aiUsed: aiUsed,
            aiLimit: aiLimit,
            now: now,
            calendar: calendar
        )
    }
}

// MARK: - Plan changes

/// What a paid period allows a student to buy next.
///
/// WHY THIS IS A RULE AND NOT A SCREEN DECISION
/// --------------------------------------------
/// The paywall shows a button, the checkout prices the order and the gateway writes the
/// entitlement. If each of the three decided for itself what a change costs and whether it is
/// allowed, they could disagree — and the visible form of that disagreement is a student charged
/// for an upgrade the app then refuses. So the ladder, the one term change that is allowed and the
/// question "does this return unused value" all live here, and every screen asks.
///
/// THE THREE ANSWERS
/// -----------------
///  · Up the ladder (Free → Plus → Pro) is allowed, and the unused value of the period being left
///    comes back as credit — see `SubscriptionValue.unusedValueFils`.
///  · The SAME plan monthly → annual is allowed on the same terms, because it is the other way to
///    buy more of what the student already has: the annual period starts now and the unused monthly
///    value is credited exactly as an upgrade's would be.
///  · The same plan annual → monthly is refused until the period ends. A monthly period would
///    replace a year the student has already paid for, and the "credit" would be the whole year
///    handed back as wallet money the app cannot pay out.
enum PlanChange {

    /// The tiers, cheapest first. Order is what "up" means.
    static let ladder: [SubscriptionPlan] = [.free, .plus, .pro]

    /// Whether `plan` is a step up the ladder from `current`.
    static func isUpgrade(from current: SubscriptionPlan, to plan: SubscriptionPlan) -> Bool {
        let from = ladder.firstIndex(of: current) ?? 0
        let to = ladder.firstIndex(of: plan) ?? 0
        return to > from
    }

    /// Whether `plan` on `term` may be bought while the account holds `current` on `currentTerm`.
    ///
    /// Every "no" here is a sentence the paywall can show, which is why they are one rule rather
    /// than a chain of `if`s at three call sites.
    static func isAllowed(
        from current: SubscriptionPlan,
        currentTerm: BillingTerm,
        to plan: SubscriptionPlan,
        term: BillingTerm
    ) -> Bool {
        guard plan.isPaid else { return false }

        // Pro, once bought, blocks Plus until its period ends: the ladder only goes up while a Pro
        // period is live.
        if current == .pro && plan == .plus { return false }

        guard plan == current else { return true }

        // The same plan: the one change left is monthly → annual.
        return currentTerm == .monthly && term == .annual
    }

    /// Whether buying `plan`/`term` returns the unused value of the period being left.
    ///
    /// True for an upgrade and for the monthly → annual term change — they are the same transaction
    /// from the student's point of view: paying for more, now, and not losing what is left of what
    /// they had. False for anything that is not allowed, so a refused change can never also produce
    /// credit.
    static func returnsUnusedValue(
        from current: SubscriptionPlan,
        currentTerm: BillingTerm,
        to plan: SubscriptionPlan,
        term: BillingTerm
    ) -> Bool {
        guard isAllowed(from: current, currentTerm: currentTerm, to: plan, term: term) else {
            return false
        }
        if isUpgrade(from: current, to: plan) { return true }
        return current == plan && currentTerm == .monthly && term == .annual
    }

    /// The same questions, asked of the entitlement actually held.
    ///
    /// An account with no entitled paid period is Free for this purpose, which is what lets an
    /// EXPIRED Pro period be bought fresh instead of reading as "your current plan".
    static func current(of subscription: Subscription?) -> (plan: SubscriptionPlan, term: BillingTerm)? {
        guard let subscription, subscription.isEntitled, subscription.plan.isPaid else {
            return nil
        }
        return (subscription.plan, subscription.term)
    }
}

// MARK: - Discounts

/// One discount per account per calendar month.
///
/// Read off the RECEIPTS rather than kept in a second store: a payment that carries a discount IS
/// the record that the month's discount has been used, so there is nothing that can disagree with
/// the billing history. A declined charge leaves a `.failed` row, which does not count — nothing
/// was bought with it.
enum DiscountRules {

    /// Whether `payments` contains a SUCCESSFUL discounted charge in the same calendar month as
    /// `now`.
    static func hasUsedDiscountThisMonth(
        in payments: [PaymentRecord],
        now: Date,
        calendar: Calendar = .current
    ) -> Bool {
        payments.contains { payment in
            payment.status == .succeeded
                && payment.discountFils > 0
                && calendar.isDate(payment.paidAt, equalTo: now, toGranularity: .month)
        }
    }
}
