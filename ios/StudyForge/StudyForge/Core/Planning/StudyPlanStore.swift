//
//  StudyPlanStore.swift
//  StudyForge
//
//  Where the student's study plans are kept, and the seam that hides WHERE.
//
//  LOCAL-FIRST, FOR THE SAME REASON DECKS AND QUIZZES ARE
//  ------------------------------------------------------
//  A plan must be viewable offline, and it is derived from the student's own profile answers. So
//  the durable home is a local file, and this protocol is the only place that knows that.
//

import Foundation

/// Reads and writes the student's study plans.
protocol StudyPlanStore: Sendable {

    /// Every plan, most recently updated first.
    func all() async throws -> [StudyPlan]

    /// One plan, or `nil` when nothing is stored under that id.
    func plan(id: String) async throws -> StudyPlan?

    /// Stores a plan, replacing any existing one with the same id. Marking a session done is the
    /// same call: the plan is rewritten with the updated session status.
    func add(_ plan: StudyPlan) async throws

    /// Removes a plan. Removing one that is already gone is not an error.
    func delete(id: String) async throws
}

extension Notification.Name {
    /// Posted once, **after** a plan has been durably written or removed.
    ///
    /// The `object` is the store that changed, so a reader can ignore events raised by a different
    /// store — a second account's container, a preview store, a test double. Without that scope a
    /// signed-in student could be refreshed by another student's write.
    static let studyPlanStoreDidChange = Notification.Name("StudyPlanStore.didChange")
}

/// A store that WRAPS another store, and therefore has to agree with it about identity.
///
/// THE DEFECT THIS EXISTS TO PREVENT (measured 3 December 2026)
/// -----------------------------------------------------------
/// The change notification is posted from the **storage layer** — `FileStudyPlanStore` and
/// `InMemoryStudyPlanStore` — so its `object` is the object that actually wrote. But the app never
/// hands a screen the storage layer: `AppContainer` wires
/// `ReminderSyncingStudyPlanStore(inner: FileStudyPlanStore())`. A reader therefore holds the
/// DECORATOR while the notification carries the INNER store, and
/// `notification.object === reader.storeIdentity` is **false in production** — for every write.
///
/// The fix is NOT to post from the decorator: that would announce one write twice. It is to make
/// "which object does this store's notification carry" a QUESTION the store answers.
protocol StudyPlanChangeForwarding {

    /// The object this store forwards its writes to — EXACTLY ONE HOP.
    ///
    /// ONE HOP IS THE CONTRACT, and it is what makes the resolution safe. An earlier version let an
    /// implementation answer with a RESOLVED identity (`StudyPlanChangeScope.identity(of: inner)`),
    /// which reads naturally but creates unbounded mutual recursion: `identity` calls
    /// `changeSource`, `changeSource` calls `identity`, and the bounded loop in `identity` bounds only
    /// its own iteration count, not the nested calls happening inside the accessor. A wrapper that
    /// (by mistake, or after a refactor) forwarded to something that forwarded back would recurse
    /// until the stack died — in the notification path, i.e. during a save.
    ///
    /// So: return the raw wrapped object. `StudyPlanChangeScope.identity(of:)` is the only thing that
    /// walks the chain, and it walks it iteratively with cycle detection.
    var changeSource: AnyObject { get }
}

/// Resolves, in exactly one place, which object a store's change notifications carry.
///
/// EVERY reader goes through this. `StudyPlanStoreChange.post(from:)` uses it to decide what to put in
/// `object`, and a consumer uses it to decide whether an event is its own — so the two sides cannot
/// drift apart the way they did while the post and the check were written independently.
enum StudyPlanChangeScope {

    /// How many forwarding hops are followed before the walk gives up.
    ///
    /// A safety net, not the mechanism: cycle detection below is what makes the walk terminate for
    /// every possible graph. The depth bound only stops a pathological chain of DISTINCT stores from
    /// costing unbounded time in a notification path.
    static let maximumHops = 8

    /// The object a change notification for `store` carries.
    ///
    /// Iterative, not recursive: each step takes ONE `changeSource` hop and the loop owns the walking.
    /// A cycle — including a store that forwards to itself, which would be a bug rather than a graph
    /// feature — is detected by object identity and stops the walk instead of spinning. The object
    /// that closes the cycle is returned as the identity, which is stable and comparable.
    ///
    /// A struct conformance is boxed fresh by `as AnyObject` on every call, so its identity is not
    /// stable and cannot scope anything. That is not a defect to work around: a value type stores
    /// nothing durably, so it never posts. Only the reference-typed stores are scoped.
    static func identity(of store: any StudyPlanStore) -> AnyObject {
        var current: AnyObject = store as AnyObject
        var seen: Set<ObjectIdentifier> = [ObjectIdentifier(current)]

        for _ in 0..<maximumHops {
            guard let asStore = current as? any StudyPlanStore,
                  let forwarding = asStore as? any StudyPlanChangeForwarding
            else { return current }

            let next = forwarding.changeSource
            let identity = ObjectIdentifier(next)

            // Cycle (or a store forwarding to itself): stop HERE rather than looping or recursing.
            if seen.contains(identity) { return next }

            seen.insert(identity)
            current = next
        }

        return current
    }

    /// Whether `notification` was raised by the store behind `store`.
    ///
    /// THE FILTER A CONSUMER MUST USE. Nil `object` (a sender that posted without one) is refused:
    /// an unscoped event cannot be attributed, and refreshing on it would let another account's
    /// write repaint this student's screen.
    static func accepts(_ notification: Notification, from store: any StudyPlanStore) -> Bool {
        guard notification.name == .studyPlanStoreDidChange else { return false }
        guard let origin = notification.object as AnyObject? else { return false }
        return origin === identity(of: store)
    }
}

/// The one place a change is announced, so every implementation behaves identically.
///
/// Posted from the **storage layer**, never from a decorator: a decorator that also posted would make
/// one write look like two, and a reader that reloads per event would reload twice for every save.
enum StudyPlanStoreChange {

    /// Announce a completed mutation. Call this only after the write returned without throwing —
    /// a failed write changed nothing and must not look like a change.
    ///
    /// Deliberately NOT wrapped in `MainActor.run`: the object is the store itself, which is not
    /// `Sendable`, so hopping it to the main actor would be a data race the compiler is right to
    /// refuse. `NotificationCenter.post` is thread-safe, and a reader declares its own queue.
    ///
    /// The carried object is resolved through `StudyPlanChangeScope`, so what is posted and what a
    /// reader compares against are produced by the same function.
    static func post(from store: any StudyPlanStore) {
        NotificationCenter.default.post(
            name: .studyPlanStoreDidChange,
            object: StudyPlanChangeScope.identity(of: store)
        )
    }
}

/// Failures from the plan layer, in the app's own vocabulary.
enum StudyPlanError: Error, Equatable {

    /// The local store could not be read or written.
    case storageFailed

    /// Maps to the app's single user-facing error type.
    var asAppError: AppError {
        switch self {
        case .storageFailed:
            .server(reference: "study-plan-store-failed")
        }
    }
}
