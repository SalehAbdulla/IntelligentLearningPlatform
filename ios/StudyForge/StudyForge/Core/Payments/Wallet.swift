//
//  Wallet.swift
//  StudyForge
//
//  F13 — the account's store credit: an append-only ledger, not a balance field.
//
//  WHY A LEDGER AND NOT A NUMBER
//  -----------------------------
//  A balance is a number that can be wrong. Every credit and every debit here is a row with a
//  DATE, a REASON and an AMOUNT, and the balance is the SUM of those rows — so the balance on
//  screen can always be explained by pointing at the rows underneath it. That is also what makes
//  "never twice for one period" checkable: the credit for a period is a row, and a row is either
//  there or it is not.
//
//  WHY THERE IS NO CASH OUT
//  ------------------------
//  Credit is only ever spent on a StudyForge purchase (`subscriptionDebit`). There is no case for
//  a withdrawal, so no screen can offer one and no caller can build one — the absence is the rule.
//
//  WHERE THE MONEY COMES FROM
//  --------------------------
//  Two sources, both of them value the student already paid for and did not use:
//   · `unusedPeriodCredit` — the remainder of a plan they upgraded away from;
//   · `cancelledNowCredit` — the remainder of a plan they ended early.
//  Nothing here mints money: a credit is always the unused part of a charge that already happened,
//  and it is written only after that payment or cancellation has succeeded.
//

import Foundation

/// Which way a ledger row moves the balance.
enum WalletEntryKind: String, Sendable, Codable, CaseIterable {
    /// Value returned to the account.
    case credit

    /// Value spent from the account.
    case debit
}

/// Why a row exists. An enum rather than free text so every row is one of a known set, and so the
/// wording lives in the catalogue instead of in whatever string a caller happened to build.
enum WalletReason: String, Sendable, Codable, CaseIterable {
    /// Unused value of a plan the student moved off by buying a bigger one.
    case unusedPeriod

    /// Unused value returned by ending a paid period early.
    case cancelledNow

    /// Credit spent on a purchase.
    case payment

    /// The row's human label.
    var title: String {
        switch self {
        case .unusedPeriod: L10n.walletReasonUnusedPeriod.string
        case .cancelledNow: L10n.walletReasonCancelledNow.string
        case .payment: L10n.walletReasonPayment.string
        }
    }
}

/// One movement of store credit.
struct WalletEntry: Identifiable, Equatable, Sendable, Codable {

    let id: String

    /// The owning account. Every read is uid-scoped, so two students on one device never share a
    /// wallet.
    var uid: String

    var kind: WalletEntryKind

    /// Always a positive amount in fils. The DIRECTION is `kind`, so a row can never be a negative
    /// credit that is really a debit.
    var amountFils: Int

    var reason: WalletReason

    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        uid: String,
        kind: WalletEntryKind,
        amountFils: Int,
        reason: WalletReason,
        createdAt: Date
    ) {
        self.id = id
        self.uid = uid
        self.kind = kind
        self.amountFils = max(0, amountFils)
        self.reason = reason
        self.createdAt = createdAt
    }

    /// The row's contribution to the balance: positive for a credit, negative for a debit.
    var signedFils: Int { kind == .credit ? amountFils : -amountFils }

    /// The row as the history shows it: "−BHD 1.450" for a debit, "BHD 1.450" for a credit.
    var amountValue: String {
        kind == .debit ? "−\(MoneyText.price(amountFils))" : MoneyText.price(amountFils)
    }
}

// MARK: - Rules

/// The arithmetic that keeps a ledger coherent. Pure functions, so the invariants are asserted in a
/// test rather than trusted to every caller.
enum WalletRules {

    /// The balance implied by `entries`.
    ///
    /// Clamped at zero: a ledger that somehow went negative must not present a negative balance to
    /// a student, and nothing in the app can be bought with negative credit anyway.
    static func balance(_ entries: [WalletEntry]) -> Int {
        max(0, entries.reduce(0) { $0 + $1.signedFils })
    }

    /// The balance for `uid`, from that account's rows only.
    static func balance(for uid: String, in entries: [WalletEntry]) -> Int {
        balance(entries.filter { $0.uid == uid })
    }

    /// The rows newest first — the order the history shows them in.
    static func history(for uid: String, in entries: [WalletEntry]) -> [WalletEntry] {
        entries
            .filter { $0.uid == uid }
            .sorted { $0.createdAt > $1.createdAt }
    }
}

// MARK: - Store

/// Reads and appends wallet rows.
///
/// Append-only on purpose: there is no `update` and no `delete`, because a ledger that can be
/// rewritten is not a ledger. A correction, if one is ever needed, is a new row.
protocol WalletStore: Sendable {

    /// The account's rows, newest first.
    func entries(for uid: String) async throws -> [WalletEntry]

    /// The account's balance, summed from its rows.
    func balance(for uid: String) async throws -> Int

    /// Appends one movement.
    func append(_ entry: WalletEntry) async throws
}

/// Failures from the wallet store, in the app's own vocabulary.
enum WalletError: Error, Equatable {
    case storageFailed
}
