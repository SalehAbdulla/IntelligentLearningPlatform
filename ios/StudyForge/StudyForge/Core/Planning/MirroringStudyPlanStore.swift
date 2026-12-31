//
//  MirroringStudyPlanStore.swift
//  StudyForge
//
//  F06 — LOCAL-FIRST, WITH A BEST-EFFORT FIRESTORE MIRROR.
//
//  WHY A MIRROR AND NOT A SYNC
//  ---------------------------
//  The on-device file store is, and stays, the source of truth: a plan must be viewable offline and
//  is derived from the student's own profile answers, so a network round trip must never sit between
//  the student and their week. Firestore is added underneath as a COPY, purely so a plan can survive
//  a reinstall or be read on another device later. Nothing here reads Firestore.
//
//  WRITES ARE LOCAL FIRST, THEN MIRRORED OFF THE CALLER'S PATH
//  ----------------------------------------------------------
//  `add`/`delete` write the primary store first and let any error propagate unchanged — the caller's
//  behaviour is exactly what it was before the mirror existed. Only after the local write succeeds is
//  a best-effort mirror write started, detached from the caller. A missing session, an offline device
//  or a rules denial is logged and swallowed: the mirror is a copy, so losing it must never fail or
//  delay the action the student just took.
//
//  CHANGE NOTIFICATIONS ARE UNCHANGED
//  ----------------------------------
//  The storage layer posts `.studyPlanStoreDidChange` after a durable write. The primary store is that
//  storage layer, so this decorator posts NOTHING of its own (a second post would look like a second
//  write) and simply forwards its identity to the primary, so a reader holding this store still matches
//  the events the primary raises.
//

import Foundation
import os

/// A `StudyPlanStore` that keeps a local store as the source of truth and mirrors durable writes to a
/// second store (Firestore) on a best-effort basis.
///
/// Reads (`all()`, `plan(id:)`) touch ONLY `primary`. Writes go to `primary` first; the mirror write is
/// fire-and-forget and never throws back to the caller.
final class MirroringStudyPlanStore: StudyPlanStore, StudyPlanChangeForwarding, Sendable {

    /// The durable, on-device store — the source of truth for every read.
    private let primary: any StudyPlanStore

    /// The best-effort secondary store (Firestore). Written only; never read here.
    private let mirror: any StudyPlanStore

    /// The project has no logging facility; the system logger adds no dependency and is Sendable.
    private static let logger = Logger(
        subsystem: "com.studyforge.app",
        category: "StudyPlanMirror"
    )

    init(primary: any StudyPlanStore, mirror: any StudyPlanStore) {
        self.primary = primary
        self.mirror = mirror
    }

    // MARK: - StudyPlanStore (reads: local only)

    func all() async throws -> [StudyPlan] {
        try await primary.all()
    }

    func plan(id: String) async throws -> StudyPlan? {
        try await primary.plan(id: id)
    }

    // MARK: - StudyPlanStore (writes: local first, then mirror)

    func add(_ plan: StudyPlan) async throws {
        try await primary.add(plan)
        mirrorInBackground { mirror in
            try await mirror.add(plan)
        }
    }

    func delete(id: String) async throws {
        try await primary.delete(id: id)
        mirrorInBackground { mirror in
            try await mirror.delete(id: id)
        }
    }

    // MARK: - StudyPlanChangeForwarding

    /// The primary store is the one that posts `.studyPlanStoreDidChange`, so this decorator forwards
    /// its identity to it — EXACTLY ONE HOP — and never posts a second time for the same write.
    var changeSource: AnyObject { primary as AnyObject }

    // MARK: - Mirror

    /// Runs a mirror write OFF the caller's path. Any failure is logged and swallowed, because the
    /// mirror is a copy: a lost copy must not fail (or delay) the local write that already succeeded.
    private func mirrorInBackground(
        _ write: @escaping @Sendable (any StudyPlanStore) async throws -> Void
    ) {
        let mirror = self.mirror
        Task.detached(priority: .utility) {
            do {
                try await write(mirror)
            } catch {
                Self.logger.debug(
                    "Study plan mirror write failed: \(String(describing: error), privacy: .public)"
                )
            }
        }
    }
}
