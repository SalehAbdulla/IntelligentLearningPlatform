//
//  EntitlementChange.swift
//  StudyForge
//
//  F13 — the neutral seam between a payment outcome and whatever else cares that the account's
//  entitlement may have moved.
//
//  WHY THIS EXISTS
//  ---------------
//  `PaywallView` and `PaymentView` used to call `AppContainer.refreshAIEntitlement()` directly.
//  That made the payment screens depend on an AI-specific container API whose body needs
//  `AIEntitlement`, `AIEntitlement.resolve` and `AICostGovernor.apply` — so the payment feature
//  could not be built, reviewed or shipped without the AI implementation sitting beside it.
//
//  The fix is not to stop refreshing. It is to stop the payment screens knowing WHO refreshes.
//  They publish "this account's entitlement may have changed, because X"; the composition root
//  decides what that means. An event is a request to re-read, NEVER a grant: the reader re-reads
//  `subscriptions/{uid}` and `AIEntitlement.resolve` decides, under the same rules as before.
//
//  ACCOUNT-SCOPED, NOT GLOBAL
//  --------------------------
//  Every event names its `accountId`. A subscriber must ignore an event for an account it is not
//  currently serving, which is what stops a purchase by student A from refreshing student B's
//  ceiling after a fast account switch.
//

import Foundation

/// Why an account's entitlement may have changed.
///
/// Deliberately small: these are the four things the payment feature can observe itself. Renewal,
/// expiry and refunds written by the server arrive through the subscription store's own change
/// stream, which this type does not replace.
enum EntitlementChangeReason: String, Sendable, Equatable, CaseIterable {

    /// A gateway confirmed a purchase. The only reason a receipt exists.
    case purchase

    /// Restore purchases completed. Published whether or not anything was restored: "nothing to
    /// restore" can also mean a refund has landed, which must also re-read.
    case restore
}

/// One account-scoped request to re-read the entitlement.
struct EntitlementChange: Sendable, Equatable {

    /// The account the change belongs to. A subscriber serving a different account must ignore it.
    let accountId: String

    let reason: EntitlementChangeReason

    /// What caused it — a receipt id, a charge id, or nothing for a restore that found no record.
    ///
    /// Used only for duplicate suppression, keyed by `accountId` + `token` so one account's
    /// identifier can never suppress another account's event.
    let token: String?

    init(accountId: String, reason: EntitlementChangeReason, token: String? = nil) {
        self.accountId = accountId
        self.reason = reason
        self.token = token
    }
}

/// What the payment screens are given. They never see an AI type.
protocol EntitlementChangePublishing: Sendable {
    func publish(_ change: EntitlementChange) async
}

/// The do-nothing publisher a screen uses when no hub has been wired yet.
///
/// Not a placeholder for "we will never refresh": it exists so the screens can be constructed in a
/// preview or a test without a hub, and so that removing the old direct refresh from a view can be
/// a separate, verified step rather than part of the same change.
struct NoEntitlementChanges: EntitlementChangePublishing {
    func publish(_ change: EntitlementChange) async {}
}
