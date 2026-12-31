//
//  GroupLimits.swift
//  StudyForge
//
//  F09 — how many private revision groups a student may keep, and how many members each holds.
//
//  WHY THE LIMITS ARE A VALUE AND NOT A SET OF IFs
//  ----------------------------------------------
//  The numbers are a product decision that two screens and a join path all have to agree on, and a
//  decision spread across three call sites is one that drifts. `GroupLimits` is the single place the
//  numbers live, and `canCreateGroup` / `canAddMember` are pure functions of (count, plan) so the
//  boundary can be tested without a store, a session or a clock.
//
//  WHOSE PLAN DECIDES WHICH LIMIT
//  -----------------------------
//  Creating: the student's OWN plan, because they are the owner of any group they make.
//  Joining: the OWNER's plan, because the seats in a group are the owner's to give away. Both callers
//  read the plan through `effectivePlan(_:)`, so a lapsed subscription counts as Free in one place.
//
//  CURRENT COUNTS, NOT LIFETIME
//  ----------------------------
//  Every check takes a count read NOW. Deleting a group therefore frees a slot and a member leaving
//  frees a seat, with no bookkeeping to get out of step; and a plan downgraded below what already
//  exists keeps every group and member — it only blocks the next one, because taking anything away
//  would be the app deleting a student's work to fit a billing change.
//

import Foundation

/// What a plan allows: how many groups, and how many members in each.
struct GroupLimits: Equatable, Sendable {

    let maxGroups: Int
    let maxMembers: Int

    init(maxGroups: Int, maxMembers: Int) {
        self.maxGroups = maxGroups
        self.maxMembers = maxMembers
    }

    /// The limits a plan carries.
    ///
    /// Free is one group of five — enough to try the feature with a classmate; Plus is three of
    /// seven; Pro is five of ten. The numbers are the product decision recorded in the F09 brief.
    init(plan: SubscriptionPlan) {
        switch plan {
        case .free: self.init(maxGroups: 1, maxMembers: 5)
        case .plus: self.init(maxGroups: 3, maxMembers: 7)
        case .pro: self.init(maxGroups: 5, maxMembers: 10)
        }
    }

    // MARK: The checks

    /// Whether one more group may be created, given how many this student owns right now.
    func canCreateGroup(ownedCount: Int) -> Bool { ownedCount < maxGroups }

    /// Whether one more member may join, given how many are in the group right now.
    func canAddMember(currentCount: Int) -> Bool { currentCount < maxMembers }

    /// The same create check, as a pure function of the plan — the shape a test drives directly.
    static func canCreateGroup(ownedCount: Int, plan: SubscriptionPlan) -> Bool {
        GroupLimits(plan: plan).canCreateGroup(ownedCount: ownedCount)
    }

    /// The same join check, as a pure function of the plan.
    static func canAddMember(currentCount: Int, plan: SubscriptionPlan) -> Bool {
        GroupLimits(plan: plan).canAddMember(currentCount: currentCount)
    }

    // MARK: Reading the plan

    /// The plan a limit is actually decided by: the subscription's plan ONLY while it entitles, and
    /// Free otherwise.
    ///
    /// A lapsed or cancelled-and-expired subscription is not a plan the student holds, so it must not
    /// hand them a paid ceiling — the same rule `Subscription.isPremium` follows for the paywall. A
    /// `nil` subscription is a student who has never bought anything, which is Free.
    static func effectivePlan(_ subscription: Subscription?) -> SubscriptionPlan {
        guard let subscription, subscription.isEntitled else { return .free }
        return subscription.plan
    }
}
