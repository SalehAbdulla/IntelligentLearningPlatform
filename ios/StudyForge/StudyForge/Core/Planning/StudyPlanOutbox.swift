//
//  StudyPlanOutbox.swift
//  StudyForge
//
//  F06 — a durable, per-account queue of study-plan mutations that have not yet been acknowledged
//  by the server.
//
//  WHAT THIS IS NOT
//  ----------------
//  It is NOT a second database and NOT a cache of the plan. Firebase remains authoritative; this file
//  holds PENDING INTENT — "the student asked for this change and nobody has confirmed it yet" — and an
//  entry is removed only when the server confirms it. Nothing here is ever read to render a screen.
//
//  WHY IT EXISTS
//  -------------
//  A plan save is a multi-document commit (parent + sessions + evidence). A phone loses signal
//  mid-save, or the app is killed between the server committing and the client learning about it. Both
//  leave a mutation that must survive the process and be retried EXACTLY ONCE — not dropped, and not
//  applied twice.
//
//  THE THREE THINGS THAT MAKE REPLAY SAFE
//  --------------------------------------
//  1. **A durable operation id**, minted once when the mutation is first enqueued and never re-minted
//     for that mutation. A retry reuses it; a NEW mutation gets a new one.
//  2. **Server-side idempotency keyed on that id.** `publishStudyPlan` records `lastOperationId` and
//     returns the committed result for a replay. Local hashing is not idempotency — the server cannot
//     see a hash it was never given.
//  3. **Acknowledged-only pruning.** An entry is removed only after the server says it committed.
//     A crash between commit and acknowledgement leaves the entry, and the replay is a no-op.
//

import Foundation

/// What a queued mutation asks the server to do.
enum StudyPlanPublishIntent: String, Codable, Sendable {
    /// Write the plan and its sessions, archiving evidence in the same commit.
    case publish
    /// Remove the scheduling records, archiving evidence in the same commit.
    case delete
}

/// One pending mutation. Every field is durable: nothing needed for a correct replay is held in memory.
struct StudyPlanOperation: Codable, Equatable, Sendable, Identifiable {

    /// What state the entry is in. `inFlight` is deliberately NOT treated as failed: a crash while
    /// in flight is the exact case where the server may already have committed.
    enum State: String, Codable, Sendable {
        case pending
        /// The server answered `.staleWrite`. It is never force-applied — the student's intent must be
        /// re-applied against the document that actually exists.
        case conflicted
        /// The last attempt failed for a reason worth retrying with backoff.
        case retrying
    }

    /// THE identity of this logical mutation. Reused on every retry of it, and for nothing else.
    let id: String
    /// Which account asked. An entry may only be replayed for the account that created it.
    let ownerUid: String
    let planID: String
    let intent: StudyPlanPublishIntent
    /// The revision the caller held when it enqueued — the whole basis of the conflict check.
    let expectedRevision: Int
    /// The plan as JSON, or `nil` for `.delete`. Opaque to the outbox on purpose: this type must not
    /// learn the plan schema, or every schema change would ripple through the queue format.
    let planJSON: Data?

    let createdAt: Date
    var attempts: Int
    var state: State
    var lastError: String?
}

/// What the server did, as far as the outbox needs to know.
struct StudyPlanPublishResult: Equatable, Sendable {
    /// The authoritative revision after the write. The caller adopts this — never its own guess.
    let revision: Int
    /// True when the server recognised the operation id and wrote nothing again.
    let replayed: Bool
}

/// The server call. A protocol so the outbox can be tested without Firebase, and so the transport can
/// change without touching the queue.
protocol StudyPlanPublishing: Sendable {
    func publish(_ operation: StudyPlanOperation) async throws -> StudyPlanPublishResult
}

/// Why a replay stopped.
enum StudyPlanOutboxOutcome: Equatable, Sendable {
    /// Every pending operation for the active account was acknowledged.
    case drained(acknowledged: [String])
    /// Stopped on a stale revision: the entry is now `.conflicted` and must be re-applied by the
    /// caller against the current document.
    case conflicted(operationID: String)
    /// Stopped on a transport or server failure. The entry stays queued.
    case failed(operationID: String, reason: String)
    /// Nothing to do for this account.
    case idle
    /// The account changed underneath the drain, so it stopped rather than replaying under the wrong
    /// identity.
    case accountSwitched
}

/// The durable queue itself.
///
/// ONE FILE PER ACCOUNT. The path is derived from the uid, so account B's queue is a different file:
/// B can never read, replay or delete A's pending work, and an A→B→A switch finds A's queue untouched.
///
/// The store is line-delimited JSON, which is what makes an INTERRUPTED WRITE survivable: a process
/// killed mid-append can only damage the final line, because every earlier entry already ends in a
/// newline. The damaged line is preserved verbatim and reported — never silently dropped, because that
/// line may be the only record of an intent the student actually expressed.
actor StudyPlanOutbox {

    /// Where the queue lives. Injected so a test can use a temporary directory.
    private let directory: URL
    private let fileManager = FileManager.default

    /// The account whose queue is active. Replay only ever runs for this uid.
    private(set) var activeAccount: String?

    /// Incremented on EVERY activation change — including A→B→A, where the uid returns to a previous
    /// value. Comparing the uid alone would let A's late response be acknowledged after A→B→A, which is
    /// precisely the transition this guards.
    private var activationGeneration = 0

    /// The in-flight drain, so an account switch can cancel it instead of letting it finish under the
    /// wrong identity.
    private var drainTask: Task<StudyPlanOutboxOutcome, Never>?

    /// A final line damaged by an interrupted write. Retained, re-written on compaction, and reported —
    /// never discarded, and never replayed as if it were a valid operation.
    private(set) var damagedTail: String?

    /// Every line that could not be decoded — the torn tail or a complete-but-corrupt record. Written
    /// back verbatim by compaction, because a line the queue cannot parse may still be the only record
    /// of an intent the student expressed.
    private var preservedLines: [String] = []

    init(directory: URL) {
        self.directory = directory
    }

    // MARK: Account lifecycle

    /// Points the queue at an account, cancelling any replay belonging to the previous one.
    ///
    /// A→B→A: switching to B cancels A's drain. Switching back to A resumes A's own file, still intact,
    /// because nothing about B's session touched it.
    func activate(account uid: String?) {
        guard uid != activeAccount else { return }
        drainTask?.cancel()
        drainTask = nil
        activeAccount = uid
        // Bumped even when the uid returns to a previous value (A→B→A): a pending A response from
        // BEFORE the switch is stale, and acknowledging it would prune an operation the server may
        // never have seen under this activation.
        activationGeneration &+= 1
    }

    // MARK: Enqueue

    /// Records a mutation that has not been acknowledged. Returns the durable operation id.
    ///
    /// The id is minted HERE, once. Callers must not invent one: reusing an id across two different
    /// mutations would make the second look like a replay of the first and the server would skip it.
    @discardableResult
    func enqueue(
        planID: String,
        intent: StudyPlanPublishIntent,
        expectedRevision: Int,
        planJSON: Data?,
        now: Date = .now
    ) throws -> String {
        guard let uid = activeAccount else {
            throw StudyPlanOutboxError.noActiveAccount
        }
        let operation = StudyPlanOperation(
            id: UUID().uuidString,
            ownerUid: uid,
            planID: planID,
            intent: intent,
            expectedRevision: expectedRevision,
            planJSON: planJSON,
            createdAt: now,
            attempts: 0,
            state: .pending,
            lastError: nil
        )
        try append(operation)
        return operation.id
    }

    // MARK: Replay

    /// Replays this account's queue in order, stopping at the first refusal.
    ///
    /// STOPPING IS DELIBERATE. Operations on one plan are ordered — a completion after a re-plan must
    /// not overtake it — so a failure stops the queue rather than skipping ahead and applying a later
    /// change to a document that never reached the earlier state.
    func drain(using publisher: any StudyPlanPublishing) async -> StudyPlanOutboxOutcome {
        guard let uid = activeAccount else { return .idle }
        // Captured BEFORE the first await: this is the activation the replay belongs to.
        let generation = activationGeneration

        let task = Task<StudyPlanOutboxOutcome, Never> { [weak self] in
            guard let self else { return .idle }
            return await self.performDrain(
                accountUID: uid,
                generation: generation,
                publisher: publisher
            )
        }
        drainTask = task
        let outcome = await task.value
        drainTask = nil
        return outcome
    }

    private func performDrain(
        accountUID uid: String,
        generation: Int,
        publisher: any StudyPlanPublishing
    ) async -> StudyPlanOutboxOutcome {
        var acknowledged: [String] = []

        for var operation in (try? load()) ?? [] {
            // A switch mid-drain must stop replay: continuing would send A's intent while B is signed
            // in, and the server would file it against the wrong account.
            if Task.isCancelled || activeAccount != uid || activationGeneration != generation {
                return .accountSwitched
            }
            guard operation.ownerUid == uid else { continue }
            guard operation.state != .conflicted else { continue }

            do {
                _ = try await publisher.publish(operation)

                // THE RESPONSE MUST BELONG TO THIS ACTIVATION (release-blocking fix).
                //
                // Checking only before the call was not enough: a slow A response can land after
                // A→B→A, when `activeAccount` is A again and the uid comparison passes. The generation
                // is what distinguishes "the same account" from "the same activation", so a stale
                // response cannot prune an operation the current activation never confirmed.
                guard !Task.isCancelled,
                      activeAccount == uid,
                      activationGeneration == generation
                else {
                    return .accountSwitched
                }

                // PRUNED ONLY AFTER THE SERVER SAID IT COMMITTED. A crash between the commit and this
                // line leaves the entry, and the replay recognises itself by operation id.
                try remove(operationID: operation.id)
                acknowledged.append(operation.id)
            } catch StudyPlanPublishError.staleWrite {
                guard activeAccount == uid, activationGeneration == generation else {
                    return .accountSwitched
                }
                // NEVER force-applied. The caller re-applies against the document that exists.
                operation.state = .conflicted
                operation.lastError = "stale revision"
                try? replace(operation)
                return .conflicted(operationID: operation.id)
            } catch {
                guard activeAccount == uid, activationGeneration == generation else {
                    return .accountSwitched
                }
                operation.attempts += 1
                operation.state = .retrying
                operation.lastError = String(describing: error)
                try? replace(operation)
                return .failed(operationID: operation.id, reason: String(describing: error))
            }
        }

        return acknowledged.isEmpty ? .idle : .drained(acknowledged: acknowledged)
    }
}

// MARK: - Durable storage

extension StudyPlanOutbox {

    /// One file per account, named from a STABLE digest of the uid.
    ///
    /// Not `hashValue`: Swift seeds its hasher per process, so the path would change on every launch and
    /// the queue would appear to vanish — and a vanished queue is a silently discarded user intent.
    private func fileURL(for uid: String) -> URL {
        directory.appendingPathComponent("study-plan-outbox-\(Self.digest(of: uid)).ndjson")
    }

    private var currentFileURL: URL? {
        activeAccount.map { fileURL(for: $0) }
    }

    /// FNV-1a: small, and stable across launches and platforms, which is all a filename needs.
    static func digest(of value: String) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in value.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x1000_0000_01b3
        }
        return String(hash, radix: 16)
    }

    /// Appends one entry and FORCES IT TO DISK before returning.
    ///
    /// A buffered append is not durable: the intent must survive the app being killed one instruction
    /// later. `synchronize()` is what makes "enqueued" mean something.
    private func append(_ operation: StudyPlanOperation) throws {
        guard let url = currentFileURL else { throw StudyPlanOutboxError.noActiveAccount }
        guard var data = try? JSONEncoder.outbox.encode(operation) else {
            throw StudyPlanOutboxError.storageFailed
        }
        data.append(0x0A)   // the trailing newline that makes a torn tail detectable

        if !fileManager.fileExists(atPath: url.path) {
            try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            guard fileManager.createFile(atPath: url.path, contents: data) else {
                throw StudyPlanOutboxError.storageFailed
            }
            return
        }
        do {
            let handle = try FileHandle(forWritingTo: url)
            defer { try? handle.close() }
            try handle.seekToEnd()
            try handle.write(contentsOf: data)
            try handle.synchronize()
        } catch {
            throw StudyPlanOutboxError.storageFailed
        }
    }

    /// Every complete entry, plus whatever could not be read — retained, never dropped.
    func load() throws -> [StudyPlanOperation] {
        preservedLines = []
        guard let url = currentFileURL, fileManager.fileExists(atPath: url.path) else { return [] }

        let data = try Data(contentsOf: url)
        guard let text = String(data: data, encoding: .utf8) else {
            throw StudyPlanOutboxError.storageFailed
        }

        // A file that does not end in a newline was interrupted mid-append: its tail is incomplete and
        // must not be parsed as if it were a whole operation.
        var body = text
        if text.hasSuffix("\n") {
            damagedTail = nil
        } else if let lastNewline = text.lastIndex(of: "\n") {
            let tail = String(text[text.index(after: lastNewline)...])
            if !tail.isEmpty {
                damagedTail = tail
                preservedLines.append(tail)
            }
            body = String(text[..<text.index(after: lastNewline)])
        } else {
            // No newline anywhere: the very first append was interrupted.
            damagedTail = text.isEmpty ? nil : text
            if !text.isEmpty { preservedLines.append(text) }
            return []
        }

        var operations: [StudyPlanOperation] = []
        for line in body.split(separator: "\n") where !line.isEmpty {
            guard let lineData = line.data(using: .utf8),
                  let operation = try? JSONDecoder.outbox.decode(StudyPlanOperation.self, from: lineData)
            else {
                // Complete but unreadable — preserved for diagnosis and re-written, never replayed.
                preservedLines.append(String(line))
                continue
            }
            operations.append(operation)
        }
        return operations
    }

    private func remove(operationID: String) throws {
        let remaining = try load().filter { $0.id != operationID }
        try compact(remaining)
    }

    private func replace(_ operation: StudyPlanOperation) throws {
        let updated = try load().map { $0.id == operation.id ? operation : $0 }
        try compact(updated)
    }

    /// Rewrites the queue: live entries first, then every preserved damaged line, VERBATIM.
    ///
    /// ATOMIC. `Data.write(options: .atomic)` writes a sibling file and renames it, so a crash during
    /// compaction leaves the previous queue intact instead of a half-written one — the same failure the
    /// line format is designed to survive.
    private func compact(_ operations: [StudyPlanOperation]) throws {
        guard let url = currentFileURL else { throw StudyPlanOutboxError.noActiveAccount }

        var data = Data()
        for operation in operations {
            guard var encoded = try? JSONEncoder.outbox.encode(operation) else { continue }
            encoded.append(0x0A)
            data.append(encoded)
        }
        for line in preservedLines {
            data.append(contentsOf: line.utf8)
            data.append(0x0A)
        }

        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            throw StudyPlanOutboxError.storageFailed
        }
    }
}

private extension JSONEncoder {
    /// ISO-8601 instants, so a queue written by one build is readable by the next.
    static var outbox: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

private extension JSONDecoder {
    static var outbox: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

/// Failures the queue itself can produce.
enum StudyPlanOutboxError: Error, Equatable {
    /// A mutation was enqueued before an account was activated.
    case noActiveAccount
    /// The queue file could not be created, written or read.
    case storageFailed
}

/// What the transport reported, in the queue's vocabulary.
enum StudyPlanPublishError: Error, Equatable {
    /// The server's revision no longer matches; the operation must be RE-APPLIED, not blindly retried.
    case staleWrite(expected: Int, stored: Int)
    /// Anything else — retried with backoff by the caller.
    case transient(reason: String)
}
