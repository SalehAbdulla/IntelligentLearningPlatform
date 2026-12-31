//
//  AdminDashboardViewModel.swift
//  StudyForge
//
//  Presentation logic for K01 (`109_Home_Dashboard_Admin_{M4}`) — the platform's numbers at a glance.
//
//  WHY THE NUMBERS ARE READ FROM THE REAL STORES
//  ---------------------------------------------
//  A dashboard of invented figures is worse than no dashboard, so every count here comes from a store
//  the app actually writes: accounts from the directory, content from the material/summary/deck/quiz
//  stores, groups from the group store, and the AI figures from the governor the router spends
//  against. On a fresh install they are all zero — which is the honest state of a fresh platform, and
//  the screen says so rather than dressing it up.
//

import Foundation

@MainActor
@Observable
final class AdminDashboardViewModel {

    private(set) var isLoading = false
    private(set) var error: AppError?

    private(set) var accounts: [PlatformUser] = []
    private(set) var materialCount = 0
    private(set) var summaryCount = 0
    private(set) var deckCount = 0
    private(set) var quizCount = 0
    private(set) var groupCount = 0

    /// Reports still awaiting a decision — K01's reports-open banner. Read from the same moderation
    /// queue K04 shows, so the banner and the queue agree about the number.
    private(set) var openReportCount = 0

    /// The platform's storage position — K01's storage card.
    ///
    /// Held as a STATUS rather than a pair of numbers, because this build genuinely has neither: no
    /// aggregate exists to read (see `PlatformStorageStatus` for the evidence). The card therefore
    /// renders an unavailable state and names the dependency, instead of a figure nobody measured.
    private(set) var storage: PlatformStorageStatus = .unavailable(reason: "")

    private let directory: any AdminDirectoryStore
    private let materials: any MaterialStore
    private let summaries: any SummaryStore
    private let decks: any DeckStore
    private let quizzes: any QuizStore
    private let groups: any GroupStore
    private let moderation: any ModerationStore
    private let governor: AICostGovernor

    /// Where a real storage aggregate would come from. Defaulted to the provider that reports it cannot
    /// be produced, so a caller that does not care about storage — most tests — need not supply one.
    private let storageProvider: any StorageAggregateProvider

    init(
        directory: any AdminDirectoryStore,
        materials: any MaterialStore,
        summaries: any SummaryStore,
        decks: any DeckStore,
        quizzes: any QuizStore,
        groups: any GroupStore,
        moderation: any ModerationStore,
        governor: AICostGovernor,
        storageProvider: any StorageAggregateProvider = UnavailableStorageAggregateProvider()
    ) {
        self.directory = directory
        self.materials = materials
        self.summaries = summaries
        self.decks = decks
        self.quizzes = quizzes
        self.groups = groups
        self.moderation = moderation
        self.governor = governor
        self.storageProvider = storageProvider
    }

    // MARK: Numbers

    var accountCount: Int { accounts.count }
    var activeThisWeek: Int { accounts.filter { $0.isActive() }.count }
    var atRiskCount: Int { accounts.filter(\.isAtRisk).count }

    /// Accounts whose last recorded activity was TODAY — K01's DAU (docs/03 §K).
    ///
    /// `lastLoginAt` is the account's real activity timestamp: account CREATION (`joinedAt`) is not
    /// activity, so it is deliberately not used — a platform can sign up a hundred accounts in a day
    /// and have nobody come back. The day boundary is passed in rather than read inside, so a test can
    /// pin it and cannot flake across midnight.
    func dailyActiveCount(now: Date = .now) -> Int {
        let startOfDay = Calendar.current.startOfDay(for: now)
        return accounts.filter { $0.lastLoginAt >= startOfDay }.count
    }

    /// The governor's own counter and ceiling, read live rather than copied.
    var usedThisMonth: Int { governor.usedThisMonth }
    var aiLimit: Int { governor.limit }

    /// Whether the AI allowance is nearly spent — K01's alert banner.
    var isQuotaNearlySpent: Bool {
        aiLimit > 0 && Double(usedThisMonth) / Double(aiLimit) >= 0.8
    }

    /// Whether anything needs the admin's attention.
    var needsAttention: Bool { atRiskCount > 0 || isQuotaNearlySpent }

    /// Whether reports are waiting on a decision — K01's reports-open banner. It is a separate
    /// banner from `needsAttention` because it has a destination (the K04 queue) and the other
    /// warnings do not.
    var hasOpenReports: Bool { openReportCount > 0 }

    // MARK: Copy

    var title: String { L10n.adminDashboardTitle.string }
    var manageHeading: String { L10n.adminManageHeading.string }
    var kpiUsers: String { L10n.adminKpiUsers.string }
    var kpiActive: String { L10n.adminKpiActive.string }
    var kpiAtRisk: String { L10n.adminKpiAtRisk.string }
    var kpiAIToday: String { L10n.adminKpiAIToday.string }
    var kpiDAU: String { AdminCopy.kpiDAU }
    var usersTitle: String { L10n.adminUsersTitle.string }
    var aiTitle: String { L10n.adminTitle.string }
    var moderationTitle: String { L10n.adminModerationTitle.string }

    /// The K01 payment monitor's row title — from F12's own table, like the rest of the admin copy.
    var paymentTitle: String { AdminCopy.paymentMonitorTitle }

    /// The K02 account recovery console's row title.
    var recoveryTitle: String { AdminCopy.recoveryTitle }

    /// The K03 system monitor's row title.
    var systemTitle: String { AdminCopy.systemMonitorTitle }

    /// The K04 security monitor's row title.
    var securityTitle: String { AdminCopy.securityTitle }

    // MARK: Storage card (K01)

    var storageLabel: String { AdminCopy.storageLabel }

    /// The value the card shows: a real measurement when one exists, and the honest label when it does
    /// not. There is no third branch and no fallback number.
    var storageValueTitle: String {
        guard let used = storage.usedBytes, let quota = storage.quotaBytes else {
            return AdminCopy.storageUnavailableValue
        }
        return AdminCopy.storageMeasured(Self.byteTitle(used), Self.byteTitle(quota))
    }

    /// The sentence under the card: the dependency when nothing is measured, empty otherwise — the
    /// measured form is self-explanatory and does not need a caveat bolted to it.
    var storageDetailTitle: String {
        if case .unavailable(let reason) = storage { return reason }
        return ""
    }

    /// Whether the card is showing a real figure, so the view can style it as measured or as a gap.
    var isStorageMeasured: Bool { storage.isMeasured }

    /// The fraction used, or `nil` — the view draws a bar only when there is something real to draw.
    var storageFraction: Double? { storage.fraction }

    /// Bytes as a short human figure, using `ByteCountFormatter` rather than hand-rolled arithmetic so
    /// the unit and its rounding come from the platform. Only ever called with a value a provider
    /// actually measured.
    private static func byteTitle(_ bytes: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
    var auditLogTitle: String { L10n.adminAuditLogTitle.string }
    var taxonomyTitle: String { L10n.adminTaxonomyTitle.string }
    var broadcastTitle: String { L10n.adminBroadcastTitle.string }

    func costUsedTitle(used: Int, limit: Int) -> String { L10n.adminCostUsed.string(used, limit) }

    /// "%d awaiting review" — reused from the moderation queue's own open-count copy, so the banner
    /// and the queue name the same number the same way rather than drifting apart.
    func openReportsTitle() -> String { L10n.adminModerationOpenCount.string(openReportCount) }

    // MARK: Loading

    func load() async {
        isLoading = true
        defer { isLoading = false }
        error = nil

        do {
            accounts = try await directory.users()
            materialCount = try await materials.all().count
            summaryCount = try await summaries.all().count
            deckCount = try await decks.all().count
            quizCount = try await quizzes.all().count
            groupCount = try await groups.all().count
        } catch {
            self.error = AppError.from(error)
            return
        }

        // Read separately and tolerantly: the reports banner is one strip, and a failure to read the
        // queue must not blank the numbers that ARE true. A queue that cannot be read shows no
        // banner rather than a wrong one.
        openReportCount = (try? await moderation.reports())?.filter(\.isPending).count ?? 0

        // Also separate, and for the same reason: the storage card reports its own state, and today
        // that state is "not measurable from here". It is never a number this app invented.
        storage = await storageProvider.storageStatus()
    }
}