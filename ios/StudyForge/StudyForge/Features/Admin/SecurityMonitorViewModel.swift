//
//  SecurityMonitorViewModel.swift
//  StudyForge
//
//  F12 (K04) — the security-event console.
//
//  THE PRODUCER IS REAL, AND SO IS THE LIMIT
//  ----------------------------------------
//  When this console is opened by a session that is NOT an administrator, that refusal IS the event:
//  it is recorded as an unauthorised access attempt, and the screen shows the caller nothing. That is a
//  genuine detection, not a demonstration — the guard and the record are the same code path.
//
//  Everything the app cannot see is named on the screen instead of implied: Firestore rule denials
//  happen server-side and are never pushed to the client, authentication failures live in another lane,
//  and there is no file-access monitoring anywhere in the project, so no claim is made about `.env`.
//

import Foundation

@MainActor
@Observable
final class SecurityMonitorViewModel {

    var kindFilter: SecurityEventKind?
    var query = ""

    private(set) var state: LoadState<[SecurityEvent]> = .idle
    private(set) var error: AppError?

    private let store: any SecurityEventLogStore

    let actorRole: AppRole

    /// The surface tag written when a non-admin reaches this console.
    static let surface = "security-monitor"

    init(store: any SecurityEventLogStore, actorRole: AppRole) {
        self.store = store
        self.actorRole = actorRole
    }

    // MARK: Derived

    var events: [SecurityEvent] { state.value ?? [] }
    var isLoading: Bool { state.isLoading }
    var canMonitor: Bool { actorRole == .admin }

    var visibleEvents: [SecurityEvent] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return events.filter { event in
            let matchesKind = kindFilter == nil || event.kind == kindFilter
            let matchesQuery = needle.isEmpty
                || event.surface.lowercased().contains(needle)
                || event.detail.lowercased().contains(needle)
                || event.actorRole.lowercased().contains(needle)
            return matchesKind && matchesQuery
        }
    }

    var isFilteredEmpty: Bool { !events.isEmpty && visibleEvents.isEmpty }

    var hasActiveFilters: Bool {
        kindFilter != nil || !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func clearFilters() {
        kindFilter = nil
        query = ""
    }

    func count(of kind: SecurityEventKind) -> Int { events.filter { $0.kind == kind }.count }

    // MARK: Copy

    var title: String { AdminCopy.securityTitle }
    var searchPlaceholder: String { AdminCopy.securitySearchPlaceholder }
    var emptyTitle: String { AdminCopy.securityEmptyTitle }
    var emptyBody: String { AdminCopy.securityEmptyBody }
    var filteredEmptyTitle: String { AdminCopy.securityFilteredEmptyTitle }
    var clearFiltersTitle: String { AdminCopy.securityClearFilters }
    var allKindsTitle: String { AdminCopy.securityAllKinds }
    var kindFilterLabel: String { AdminCopy.securityKindFilter }
    var notAuthorizedTitle: String { AdminCopy.securityNotAuthorized }
    var coverageNotice: String { AdminCopy.securityCoverageNotice }
    var surfaceLabel: String { AdminCopy.securitySurfaceLabel }
    var roleLabel: String { AdminCopy.securityRoleLabel }

    func kindTitle(_ kind: SecurityEventKind) -> String { AdminCopy.securityKind(kind) }

    func kindMenuTitle() -> String {
        kindFilter.map { AdminCopy.securityKind($0) } ?? allKindsTitle
    }

    func occurredTitle(_ event: SecurityEvent) -> String {
        event.occurredAt.formatted(date: .abbreviated, time: .shortened)
    }

    // MARK: Loading

    func load() async {
        guard canMonitor else {
            // THE DETECTION. A session that is not an administrator reached this screen; that is an
            // unauthorised access attempt, and it is recorded before anything is shown — or, rather,
            // not shown: the read below never happens, so no event is ever disclosed to this caller.
            await recordUnauthorizedAttempt()
            state = .failed(.notPermitted)
            error = .notPermitted
            return
        }

        state = .loading
        error = nil
        do {
            let events = try await store.events()
            state = events.isEmpty ? .empty : .loaded(events)
        } catch {
            let appError = AppError.from(error)
            state = .failed(appError)
            self.error = appError
        }
    }

    /// Records the refusal. A failure to record is NOT surfaced: the caller is being turned away, and
    /// a banner about the log would confirm to them that they had reached something real.
    private func recordUnauthorizedAttempt() async {
        try? await store.record(SecurityEvent(
            kind: .unauthorizedAccessAttempt,
            surface: Self.surface,
            actorRole: actorRole.rawValue,
            detail: AdminCopy.securityUnauthorizedDetail
        ))
    }
}
