//
//  SystemMonitorViewModel.swift
//  StudyForge
//
//  F12 (K03) — presentation logic for system monitoring: the nightly job's real run record, and the
//  failures the admin area has logged.
//
//  WHAT IT HONESTLY COVERS, AND WHAT IT DOES NOT
//  --------------------------------------------
//  "Server jobs" is real server data (`aiConfig/rollupStatus`, written by the deployed function).
//  "Recorded errors" is what F12's own surfaces catch — NOT an app-wide crash reporter, because the
//  project has no error-reporting infrastructure and the central error mapper is another lane. The
//  screen states that limit rather than implying a coverage it does not have.
//

import Foundation

@MainActor
@Observable
final class SystemMonitorViewModel {

    /// The source tag to narrow the log to. `nil` means every source.
    var sourceFilter: String?

    private(set) var isLoading = false
    private(set) var error: AppError?

    /// The nightly roll-up's last recorded run, or `nil` when none has been recorded.
    private(set) var run: RollupRun?

    private(set) var entries: [SystemErrorEntry] = []

    private let health: any SystemHealthStore
    private let log: any SystemErrorLogStore

    /// How long after its last run the nightly job is considered overdue.
    ///
    /// A day plus a half, so one missed or slow scheduling window does not read as a fault while two
    /// genuinely does.
    static let staleAfterHours = 36

    let actorRole: AppRole

    init(health: any SystemHealthStore, log: any SystemErrorLogStore, actorRole: AppRole) {
        self.health = health
        self.log = log
        self.actorRole = actorRole
    }

    // MARK: Derived

    var canMonitor: Bool { actorRole == .admin }

    /// The sources that actually appear, sorted, so the filter never offers an empty one.
    var sources: [String] { Array(Set(entries.map(\.source))).sorted() }

    var visibleEntries: [SystemErrorEntry] {
        entries.filter { sourceFilter == nil || $0.source == sourceFilter }
    }

    /// Recorded errors grouped by the source already present in the error log.
    var chartData: [(label: String, count: Int)] { Self.chartData(entries: entries) }

    static func chartData(entries: [SystemErrorEntry]) -> [(label: String, count: Int)] {
        Dictionary(grouping: entries, by: \\.source)
            .map { (label: $0.key, count: $0.value.count) }
            .sorted { $0.label < $1.label }
    }

    var chartAccessibilitySummary: String {
        AdminCopy.systemChartAccessibility(
            chartData.map { "\($0.label) \($0.count)" }.joined(separator: ", ")
        )
    }

    var isFilteredEmpty: Bool { !entries.isEmpty && visibleEntries.isEmpty }

    /// Whether the nightly job looks overdue, or has never run at all.
    func isStale(now: Date = .now) -> Bool {
        guard let finished = run?.finishedAt ?? run?.startedAt else { return run == nil ? false : true }
        return now.timeIntervalSince(finished) > Double(Self.staleAfterHours) * 3_600
    }

    /// Whether anything here needs an operator's attention.
    var needsAttention: Bool {
        if run == nil { return true }
        return run?.didSucceed == false || isStale()
    }

    // MARK: Copy

    var title: String { AdminCopy.systemMonitorTitle }
    var healthHeading: String { AdminCopy.systemHealthHeading }
    var runLabel: String { AdminCopy.systemHealthRunLabel }
    var neverRunNotice: String { AdminCopy.systemHealthNeverRun }
    var successNotice: String { AdminCopy.systemHealthStatusOk }
    var failureNotice: String { AdminCopy.systemHealthStatusFailed }
    var staleNotice: String { AdminCopy.systemHealthStale }
    var startedLabel: String { AdminCopy.systemHealthStartedLabel }
    var durationLabel: String { AdminCopy.systemHealthDurationLabel }
    var usersLabel: String { AdminCopy.systemHealthUsersLabel }
    var errorsHeading: String { AdminCopy.systemErrorsHeading }
    var errorsEmptyTitle: String { AdminCopy.systemErrorsEmptyTitle }
    var errorsEmptyBody: String { AdminCopy.systemErrorsEmptyBody }
    var filterLabel: String { AdminCopy.systemErrorsFilterLabel }
    var allSourcesTitle: String { AdminCopy.systemErrorsAllSources }
    var sourceLabel: String { AdminCopy.systemErrorSourceLabel }
    var referenceLabel: String { AdminCopy.systemErrorReferenceLabel }
    var limitationNotice: String { AdminCopy.systemMonitorLimitation }
    var notAuthorizedTitle: String { AdminCopy.systemMonitorNotAuthorized }

    func sourceMenuTitle() -> String { sourceFilter ?? allSourcesTitle }

    func startedTitle(_ run: RollupRun) -> String {
        (run.startedAt ?? run.finishedAt)?.formatted(date: .abbreviated, time: .shortened)
            ?? AdminCopy.paymentMonitorUnknown
    }

    func durationTitle(_ run: RollupRun) -> String {
        guard let ms = run.durationMs else { return AdminCopy.paymentMonitorUnknown }
        return "\(ms / 1_000)s"
    }

    func usersTitle(_ run: RollupRun) -> String {
        run.usersActive.map(String.init) ?? AdminCopy.paymentMonitorUnknown
    }

    func occurredTitle(_ entry: SystemErrorEntry) -> String {
        entry.occurredAt.formatted(date: .abbreviated, time: .shortened)
    }

    // MARK: Loading

    func load() async {
        guard canMonitor else {
            error = .notPermitted
            return
        }

        isLoading = true
        defer { isLoading = false }
        error = nil

        do {
            run = try await health.lastRollup()
            entries = try await log.entries()
        } catch {
            self.error = AppError.from(error)
        }
    }
}
