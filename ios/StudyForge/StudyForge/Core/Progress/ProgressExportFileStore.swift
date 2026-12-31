//
//  ProgressExportFileStore.swift
//  StudyForge
//
//  F07 G13 — who owns the exported PDF on disk, and when it is allowed to disappear.
//
//  THE DEFECT THIS REPLACES
//  -----------------------
//  The renderer used to name its file uniquely (good), write it atomically (good) and then sweep the
//  temporary directory for anything older than an hour. Age is not a lifecycle: nothing ever deleted the
//  file the student had just shared, so every export leaked until an unrelated later export happened to
//  run, and "a file is being read by a share sheet right now" was inferred from its timestamp rather
//  than known. Two consequences, both real: a device that exports once and closes the app keeps the file
//  forever, and a share started at 23:59 could be deleted by a sweep that judged it by clock arithmetic.
//
//  WHAT THIS DOES INSTEAD
//  ---------------------
//  · **Naming.** `uniqueName(stem:nonce:)` keeps the human-meaningful window (`progress-2026-11-01-to-
//    2026-11-30`) and appends a nonce, so two exports of the same window never collide.
//  · **Ownership.** `write` returns a `ShareToken`; the file is *in flight* until every token for it has
//    been released by `endShare`. Completion and cancellation of a share sheet both land on the same
//    call, so "cancelled" cannot leak where "finished" would not.
//  · **Protection.** `prune` refuses to delete a file that is in flight, whatever its timestamp says,
//    and `write` refuses to overwrite one — with a fixed nonce that is the exact corruption the old
//    deterministic name allowed.
//  · **Refcount, not a flag.** Two screens exporting the same window must not let the first one's
//    dismissal delete the second one's file; that is why this counts holders rather than booleans.
//
//  WHY IT IS IN `Core/Progress`
//  ----------------------------
//  It imports Foundation only. That is what lets the naming, the refcount, the protection and the sweep
//  be COMPILED AND EXECUTED on Windows, instead of being claimed from a UIKit-free reading of the code.
//  The renderer in `Features/Progress/` stays a thin caller.
//

import Foundation

/// Why an export could not be written.
enum ProgressExportFileError: Error, Equatable {

    /// The target name is currently held by a share that has not finished. Writing would truncate a
    /// file the system is reading, so it is refused rather than attempted.
    case nameInUse(String)
}

/// The owner of exported report files: names them, counts the shares holding each one, and deletes a
/// file when the last holder lets go.
///
/// `@unchecked Sendable`: every mutation of `holders` happens inside `lock`, and the only I/O performed
/// outside it is a deletion of a file this store has already stopped tracking.
final class ProgressExportFileStore: @unchecked Sendable {

    /// Proof that one share is using one file. Created by `write`, consumed by `endShare`.
    struct ShareToken: Hashable, Sendable {
        let url: URL
        let id: UUID
    }

    /// Where exports are written. Injected so a test can use a directory it owns.
    let directory: URL

    private let fileManager: FileManager
    private let lock = NSLock()
    /// `lastPathComponent` → how many live shares are holding it.
    private var holders: [String: Int] = [:]
    /// `lastPathComponent` → a deletion that has been scheduled but not yet run.
    ///
    /// Needed because "the screen went away" is NOT the same fact as "the share is finished". A share
    /// sheet can outlive the screen that offered it — the student dismisses the export sheet while the
    /// system share sheet is still open — so a release tied to view disappearance has to be *deferred*
    /// and *cancellable*, never immediate.
    private var pendingDeletions: [String: DispatchWorkItem] = [:]

    /// The prefix `prune` is allowed to touch. Anything else in the temporary directory belongs to
    /// another feature and is never a candidate.
    static let managedPrefix = "progress-"

    init(directory: URL, fileManager: FileManager = .default) {
        self.directory = directory
        self.fileManager = fileManager
    }

    /// The app's store: the system temporary directory.
    static func standard(fileManager: FileManager = .default) -> ProgressExportFileStore {
        ProgressExportFileStore(directory: fileManager.temporaryDirectory, fileManager: fileManager)
    }

    /// `progress-2026-11-01-to-2026-11-30-3F9A1C2D.pdf`.
    ///
    /// The stem may already end in `.pdf` (it comes from `ProgressExportLayout.fileName`), so the
    /// extension is normalised here rather than trusted, and an empty nonce degrades to the plain stem
    /// instead of producing a trailing hyphen.
    static func uniqueName(stem: String, nonce: String) -> String {
        let base = stem.hasSuffix(".pdf") ? String(stem.dropLast(4)) : stem
        let suffix = nonce.trimmingCharacters(in: .whitespacesAndNewlines)
        return suffix.isEmpty ? "\(base).pdf" : "\(base)-\(suffix).pdf"
    }

    /// How many live shares are holding `url`.
    func isInFlight(_ url: URL) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return (holders[url.lastPathComponent] ?? 0) > 0
    }

    /// How many files this store is currently keeping alive. Used by the tests and by the screen's
    /// teardown assertion; not by the UI.
    var inFlightCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return holders.values.reduce(0, +)
    }

    /// Write `data` to a uniquely named file in `directory` and register it as in flight.
    ///
    /// The write is atomic, so a failure leaves NO partial file at the target path — and because the
    /// registration happens only after the write succeeds, a failure also leaves this store's bookkeeping
    /// untouched. That pair is what makes "persistence failure preserves the previous state" true rather
    /// than hoped for: there is no state to preserve.
    ///
    /// - Throws: `ProgressExportFileError.nameInUse` when the target name is currently being shared.
    ///   Refusing is the point: with a caller-supplied nonce this is the only way two exports can be
    ///   asked for the same name, and overwriting a file the system is reading hands the student a
    ///   truncated PDF.
    func write(_ data: Data, stem: String, nonce: String = UUID().uuidString) throws -> ShareToken {
        let name = ProgressExportFileStore.uniqueName(stem: stem, nonce: nonce)
        let url = directory.appendingPathComponent(name)

        // Check-and-claim under one lock, so two concurrent writes cannot both decide the name is free.
        lock.lock()
        // A name that is coming back into use must not be deleted out from under the new write.
        if let pending = pendingDeletions.removeValue(forKey: name) { pending.cancel() }
        if (holders[name] ?? 0) > 0 {
            lock.unlock()
            throw ProgressExportFileError.nameInUse(name)
        }
        holders[name] = 1
        lock.unlock()

        do {
            try data.write(to: url, options: .atomic)
        } catch {
            // Nothing was written, so nothing may stay registered.
            lock.lock()
            holders.removeValue(forKey: name)
            lock.unlock()
            throw error
        }

        return ShareToken(url: url, id: UUID())
    }

    /// Take a second hold on a file this store already manages — two screens showing the same report.
    ///
    /// Returns `nil` for anything this store does not own, so a stray URL can never extend a file's life
    /// or, worse, make `endShare` delete a file that belongs to another feature.
    ///
    /// A hold taken while a deferred deletion is pending **cancels that deletion**: the file is wanted
    /// again, so removing it would be the exact race this store exists to prevent.
    func retain(url: URL) -> ShareToken? {
        let name = url.lastPathComponent
        lock.lock()
        defer { lock.unlock() }
        if let pending = pendingDeletions.removeValue(forKey: name) {
            pending.cancel()
            holders[name] = 1
            return ShareToken(url: url, id: UUID())
        }
        guard let count = holders[name], count > 0 else { return nil }
        holders[name] = count + 1
        return ShareToken(url: url, id: UUID())
    }

    /// Release one hold. When the last hold goes, the file is deleted.
    ///
    /// The share sheet's completion and its cancellation are the same event here: whichever the system
    /// reports, the file stops being needed. A token this store has already forgotten (a double release,
    /// or a file deleted out of band) is a no-op rather than an error — teardown must not fail.
    /// Release one hold. When the last hold goes, the file is deleted — immediately by default, or after
    /// `grace` seconds when the caller cannot prove nobody is still reading it.
    ///
    /// **Why `grace` exists.** A share sheet can outlive the screen that offered it. Releasing on view
    /// disappearance alone would delete a file the system is still handing to another app, and the student
    /// would get a truncated PDF. With a grace period the file survives long enough for any real share to
    /// finish, and `retain(url:)` cancels the pending deletion if the same report is wanted again.
    ///
    /// Completion and cancellation are the same event here: whichever the system reports, the screen stops
    /// needing the file. A token this store has already forgotten (double release, or a file removed out of
    /// band) is a no-op — teardown must not fail.
    func endShare(_ token: ShareToken, grace: TimeInterval = 0) {
        let name = token.url.lastPathComponent
        lock.lock()
        guard let count = holders[name] else {
            lock.unlock()
            return
        }
        if count > 1 {
            holders[name] = count - 1
            lock.unlock()
            return
        }
        holders.removeValue(forKey: name)

        guard grace > 0 else {
            lock.unlock()
            // Outside the lock: deleting is I/O, and holding the lock across it serialises every export.
            try? fileManager.removeItem(at: token.url)
            return
        }

        // Deferred and cancellable. The stored work item is what makes cancellation possible at all.
        let fileManager = self.fileManager
        let url = token.url
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.lock.lock()
            self.pendingDeletions.removeValue(forKey: name)
            self.lock.unlock()
            try? fileManager.removeItem(at: url)
        }
        pendingDeletions[name] = work
        lock.unlock()
        DispatchQueue.global().asyncAfter(deadline: .now() + grace, execute: work)
    }

    /// How many deferred deletions are scheduled. Used by the tests to prove a release was deferred rather
    /// than performed; not used by the UI.
    var pendingDeletionCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return pendingDeletions.count
    }

    /// Delete managed exports older than `olderThan`, skipping anything currently in flight.
    ///
    /// This is the sweep of last resort — a crash or a killed share leaves a file nobody holds. Age
    /// alone is never sufficient: a file the system is reading is protected by its refcount, not by
    /// being recent.
    ///
    /// - Returns: the URLs actually removed, so a caller (or a test) can prove the sweep did work rather
    ///   than merely return without error.
    @discardableResult
    func prune(olderThan: TimeInterval, now: Date = Date()) -> [URL] {
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        guard let items = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: keys
        ) else { return [] }

        // A negative interval would put the cutoff in the future and delete everything unheld; clamp it.
        let cutoff = now.addingTimeInterval(-max(0, olderThan))
        var removed: [URL] = []

        for item in items where item.lastPathComponent.hasPrefix(ProgressExportFileStore.managedPrefix)
            && item.pathExtension.lowercased() == "pdf" {
            if isInFlight(item) { continue }
            guard let values = try? item.resourceValues(forKeys: Set(keys)),
                  let modified = values.contentModificationDate,
                  modified < cutoff
            else { continue }
            if (try? fileManager.removeItem(at: item)) != nil { removed.append(item) }
        }
        return removed
    }
}
