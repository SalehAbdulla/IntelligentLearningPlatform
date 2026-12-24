//
//  PlatformStorageStatus.swift
//  StudyForge
//
//  F12 (K01) — what the dashboard can HONESTLY say about storage.
//
//  WHY THIS TYPE EXISTS, AND WHY IT HAS NO NUMBERS
//  ----------------------------------------------
//  The design's K01 card asks for "storage used vs quota". Neither number exists in this project, and
//  the investigation that established that is worth recording rather than repeating:
//
//    · NO USAGE TOTAL. A search for `storageUsed` / `quotaGB` / `bytesUsed` returns nothing across the
//      repository. The only byte measurement anywhere is `ImportMaterialViewModel`'s
//      `resourceValues(forKeys: [.fileSizeKey])` — a pre-upload guard that refuses one file larger than
//      `MediaUploadLimits.maxBytes`. That is a per-file check, NOT a total, and treating it as one
//      would be a fabricated figure.
//    · NO QUOTA. There is no allowance constant to compare against, so even a real byte total would
//      have nothing to be a percentage OF.
//    · MATERIALS ARE LOCAL-FIRST (D24). A material's source file stays on the device that imported it;
//      only derived artefacts sync. `Material.storagePath` names a cloud media host (D29), but its
//      presence is not proof of a stored size, and it says nothing about the files that never left
//      their device.
//
//  So the honest state is "not measurable from here", and this type carries exactly that — a reason,
//  and no number to mislead with. `StorageAggregateProvider` is the seam a real figure would arrive
//  through, and today the only conformer is the one that says it cannot be produced.
//

import Foundation

/// A `StorageAggregateProvider` that reports a REAL measurement, for previews and tests.
///
/// It exists so the *measured* branch of `PlatformStorageStatus` — the row, the percentage, the state
/// the card is FOR — can be exercised and photographed before a backend can serve it. It is never
/// installed by `AppContainer`: a build that shipped this would be showing a figure nobody measured,
/// which is the one thing the storage card must not do.
struct FixedStorageAggregateProvider: StorageAggregateProvider {

    let status: PlatformStorageStatus

    func storageStatus() async -> PlatformStorageStatus { status }
}

enum PlatformStorageStatus: Equatable, Sendable {

    /// No aggregate can be produced from this app, with the reason why.
    ///
    /// A reason rather than a bare `nil`, because "we cannot measure this" and "we have not looked yet"
    /// are different facts and an operator should not have to guess which one they are reading.
    case unavailable(reason: String)

    /// A real measurement, once a backend can produce one.
    ///
    /// Deliberately carries `usedBytes` AND `quotaBytes` together: a usage figure with no allowance is
    /// not a percentage, and the card exists to show the relationship. Neither is computed here.
    case measured(usedBytes: Int, quotaBytes: Int)

    /// The usage in bytes, or `nil` when nothing real has been measured.
    var usedBytes: Int? {
        if case .measured(let used, _) = self { return used }
        return nil
    }

    /// The allowance in bytes, or `nil` when nothing real has been measured.
    var quotaBytes: Int? {
        if case .measured(_, let quota) = self { return quota }
        return nil
    }

    /// Whether a real figure is being shown.
    var isMeasured: Bool { usedBytes != nil }

    /// The fraction of the allowance used, or `nil` when either figure is missing.
    ///
    /// Computed rather than stored, so the percentage can never disagree with the two numbers it is
    /// drawn from — and it is `nil` for the unavailable state rather than a misleading zero.
    var fraction: Double? {
        guard let used = usedBytes, let quota = quotaBytes, quota > 0 else { return nil }
        return Double(used) / Double(quota)
    }
}

/// Where a real storage aggregate would come from.
///
/// WHY THE SEAM EXISTS THOUGH NOTHING IMPLEMENTS IT WITH DATA YET
/// ------------------------------------------------------------
/// It is the contract the dashboard is written against, so adding the real source later is a change
/// BEHIND this protocol rather than an edit to the screen — the same shape every other F12 store uses.
/// It also makes the honest state testable: a test can assert that today's provider reports
/// "unavailable" with a reason, rather than asserting on a number nobody measured.
protocol StorageAggregateProvider: Sendable {

    /// The platform's storage position, or an `unavailable` status explaining why it cannot be known.
    func storageStatus() async -> PlatformStorageStatus
}

/// The provider this build ships: it reports the truth.
///
/// It returns `unavailable` and NEVER a number, because no backend aggregate exists. A cohort-wide
/// total cannot be computed on a device: it would require reading every account's materials, and the
/// files that never left their device are not reachable at all. Fabricating a figure here would be the
/// worst outcome — a storage card that is wrong is worse than one that admits it has nothing to show.
struct UnavailableStorageAggregateProvider: StorageAggregateProvider {

    func storageStatus() async -> PlatformStorageStatus {
        .unavailable(reason: AdminCopy.storageUnavailableReason)
    }
}
