import Foundation

struct SummaryTimeoutError: Error, Equatable {}

@MainActor
@Observable
final class SummaryScreensViewModel {

    var length: SummaryLength = .standard
    var style: SummaryStyle = .bullets
    var language: OutputLanguage = .english
    var focusDraft = "" {
        didSet {
            guard focusDraft != oldValue else { return }
            focusError = nil
            let limited = String(
                focusDraft.replacingOccurrences(of: "\n", with: " ").prefix(SummaryLimits.focusMaxPointCharacters)
            )
            if limited != focusDraft {
                focusDraft = limited
            }
        }
    }

    private(set) var focusPoints: [String] = []
    private(set) var focusError: String?

    private(set) var step: SummaryStep = .configure
    private(set) var engine: SummaryEngine = .onDevice
    private(set) var summary: GeneratedSummary?
    private(set) var savedSummaryID: String?
    private(set) var hasUnsavedChanges = false
    private(set) var isSaving = false
    private(set) var servedFromCache = false
    private(set) var error: AppError?
    private(set) var resultFailure: SummaryResultFailure?
    private(set) var savedSummaries: [Summary] = []
    private(set) var isLoadingSaved = false
    private(set) var savedLoadFailed = false
    private(set) var isDeleting = false
    private(set) var regeneration: SummaryRegeneration?
    private(set) var completedGenerations = 0

    let material: Material

    private let router: AIRouter
    private let store: any SummaryStore
    private let learningStyle: LearningStyle
    private let cache: SummaryResponseCache
    private let timeout: Duration

    @ObservationIgnored private var generationTask: Task<Void, Never>?
    @ObservationIgnored private var generationID = UUID()
    @ObservationIgnored private var restorePoint: SummaryRestorePoint?
    @ObservationIgnored private var savedCreatedAt: Date?

    init(
        material: Material,
        router: AIRouter,
        store: any SummaryStore,
        learningStyle: LearningStyle = .visual,
        cache: SummaryResponseCache = .shared,
        timeout: Duration = SummaryLimits.generationTimeout
    ) {
        self.material = material
        self.router = router
        self.store = store
        self.learningStyle = learningStyle
        self.cache = cache
        self.timeout = timeout
        self.engine = predictedEngine
    }

    var fileName: String {
        material.source == .pdf && !material.title.lowercased().hasSuffix(".pdf")
            ? "\(material.title).pdf"
            : material.title
    }

    var canAddFocusPoint: Bool {
        !hasReachedFocusLimit && !trimmedFocusDraft.isEmpty
    }

    var hasReachedFocusLimit: Bool {
        focusPoints.count >= SummaryLimits.focusMaxPoints
    }

    private var trimmedFocusDraft: String {
        focusDraft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var materialWordCount: Int {
        SummaryLimits.wordCount(of: material.text)
    }

    var materialError: String? {
        if material.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return SummaryCopy.materialEmpty
        }
        if let pages = material.pageCount, pages > SummaryLimits.maximumSourcePages {
            return SummaryCopy.materialTooManyPages(maximum: SummaryLimits.maximumSourcePages, actual: pages)
        }
        let words = materialWordCount
        if words < SummaryLimits.minimumSourceWords {
            return SummaryCopy.materialShort(minimum: SummaryLimits.minimumSourceWords, actual: words)
        }
        if words > SummaryLimits.maximumSourceWords {
            return SummaryCopy.materialLong(maximum: SummaryLimits.maximumSourceWords, actual: words)
        }
        return nil
    }

    var materialSizeLine: String {
        SummaryCopy.materialSize(words: materialWordCount, pages: material.pageCount)
    }

    var isMaterialNearLimit: Bool {
        materialError == nil && materialWordCount >= SummaryLimits.maximumSourceWords * 8 / 10
    }

    var canGenerate: Bool {
        step == .configure && materialError == nil
    }

    var isSaved: Bool {
        savedSummaryID != nil && !hasUnsavedChanges
    }

    var isRegenerating: Bool {
        regeneration != nil
    }

    var settingsLine: String {
        SummaryCopy.settings(length: length.optionTitle, style: style.optionTitle, language: language.optionTitle)
    }

    /// The ceiling and what is left of the month's allowance — both read from the governor, so the
    /// allowance line cannot disagree with the counter that enforces it.
    ///
    /// F03 called this pair `dailyLimit` / `remainingToday`; the governor's limit is
    /// `plan.monthlyAIGenerationLimit`, so the monthly names are the true ones and every summary
    /// screen uses them.
    var monthlyLimit: Int { router.governor.limit }

    var remainingThisMonth: Int { router.governor.remaining }

    var predictedEngine: SummaryEngine {
        switch router.decide(for: .summarize) {
        case .preferred(let tier), .fellBack(_, let tier, _):
            return SummaryEngine(tier: tier)
        case .noneAvailable:
            return .onDevice
        }
    }

    var showsCloudAllowance: Bool {
        predictedEngine == .cloud || isQuotaBlocked
    }

    var isQuotaBlocked: Bool {
        guard case .noneAvailable(let reasons) = router.decide(for: .summarize) else { return false }
        return reasons.values.contains(.quotaExhausted)
    }

    var onDeviceUnavailableReason: AIUnavailableReason? {
        router.tierStatus.first { $0.tier == .onDevice }?.availability.reason
    }

    var canUseOnDevice: Bool {
        onDeviceUnavailableReason == nil
    }

    @discardableResult
    func addFocusPoint() -> Bool {
        let point = trimmedFocusDraft
        guard !point.isEmpty else { return false }
        guard !hasReachedFocusLimit else {
            focusError = SummaryCopy.focusLimitReached(SummaryLimits.focusMaxPoints)
            return false
        }
        guard point.rangeOfCharacter(from: .alphanumerics) != nil else {
            focusError = SummaryCopy.focusSymbols
            return false
        }
        guard !focusPoints.contains(where: { $0.caseInsensitiveCompare(point) == .orderedSame }) else {
            focusError = SummaryCopy.focusRepeated
            return false
        }
        focusPoints.append(point)
        focusDraft = ""
        focusError = nil
        return true
    }

    func removeFocusPoint(_ point: String) {
        focusPoints.removeAll { $0 == point }
        focusError = nil
    }

    @discardableResult
    func generate() -> Task<Void, Never>? {
        guard canGenerate else { return nil }
        // A point that was typed but never added is still something the student asked for.
        if !trimmedFocusDraft.isEmpty, !addFocusPoint() { return nil }
        return start(forceOnDevice: false)
    }

    @discardableResult
    func switchToOnDevice() -> Task<Void, Never>? {
        guard canUseOnDevice, materialError == nil else {
            if restorePoint != nil {
                restore(error: .onDeviceAIUnavailable, failure: .regenerate)
            } else {
                error = .onDeviceAIUnavailable
                step = .configure
            }
            return nil
        }
        return start(forceOnDevice: true, bypassCache: regeneration != nil)
    }

    @discardableResult
    func regenerate(_ scope: SummaryRegeneration) -> Task<Void, Never>? {
        guard step == .result, let current = summary, materialError == nil, !isSaving, !isDeleting else { return nil }
        restorePoint = SummaryRestorePoint(
            summary: current,
            savedSummaryID: savedSummaryID,
            hasUnsavedChanges: hasUnsavedChanges,
            savedCreatedAt: savedCreatedAt
        )
        regeneration = scope
        return start(forceOnDevice: false, bypassCache: true)
    }

    /// Recreates the summary around the key points at `indices`, dropping the others.
    /// Refused when nothing would be left, or when nothing would be removed.
    @discardableResult
    func recreate(keeping indices: Set<Int>) -> Task<Void, Never>? {
        guard let points = summary?.keyPoints else { return nil }
        let kept = points.enumerated().filter { indices.contains($0.offset) }.map(\.element)
        guard !kept.isEmpty, kept.count < points.count else { return nil }
        return regenerate(.keeping(kept))
    }

    func cancelGeneration() {
        guard step == .generating else { return }
        if restorePoint != nil {
            restore(error: nil, failure: nil)
            return
        }
        generationTask?.cancel()
        generationTask = nil
        generationID = UUID()
        engine = predictedEngine
        step = .configure
    }

    func leaveQuota() {
        if restorePoint != nil {
            restore(error: nil, failure: nil)
        } else {
            backToConfigure()
        }
    }

    func loadSaved() async {
        isLoadingSaved = true
        defer { isLoadingSaved = false }
        do {
            let all = try await store.all()
            let materialID = material.id
            var mine: [Summary] = []
            for saved in all where saved.materialId == materialID {
                mine.append(saved)
            }
            savedSummaries = mine
            savedLoadFailed = false
        } catch {
            savedLoadFailed = true
        }
    }

    func open(_ saved: Summary) {
        guard step == .configure else { return }
        generationTask?.cancel()
        generationTask = nil
        generationID = UUID()
        restorePoint = nil
        regeneration = nil
        length = saved.length
        style = saved.style
        language = saved.language
        summary = SummaryGrounding.summary(saved: saved, material: material, fileName: fileName)
        savedSummaryID = saved.id
        savedCreatedAt = saved.createdAt
        hasUnsavedChanges = false
        servedFromCache = false
        error = nil
        resultFailure = nil
        engine = SummaryEngine(tier: saved.tier)
        step = .result
    }

    @discardableResult
    func deleteSummary() async -> Bool {
        guard summary != nil, !isDeleting, !isSaving else { return false }
        guard let id = savedSummaryID else {
            backToConfigure()
            return true
        }
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await store.delete(id: id)
            savedSummaries.removeAll { $0.id == id }
            backToConfigure()
            return true
        } catch {
            self.error = AppError.from(error)
            resultFailure = .delete
            return false
        }
    }

    func backToConfigure() {
        generationTask?.cancel()
        generationTask = nil
        generationID = UUID()
        restorePoint = nil
        regeneration = nil
        summary = nil
        savedSummaryID = nil
        savedCreatedAt = nil
        hasUnsavedChanges = false
        servedFromCache = false
        error = nil
        resultFailure = nil
        engine = predictedEngine
        step = .configure
    }

    func dismissError() {
        error = nil
        resultFailure = nil
    }

    func save() async {
        guard let summary, !isSaved, !isSaving else { return }
        isSaving = true
        defer { isSaving = false }

        let id = savedSummaryID ?? UUID().uuidString
        let stored = summary.stored(id: id, createdAt: savedCreatedAt ?? .now)
        do {
            try await store.add(stored)
            savedSummaryID = id
            savedCreatedAt = stored.createdAt
            hasUnsavedChanges = false
            error = nil
            resultFailure = nil
            remember(stored)
        } catch {
            self.error = AppError.from(error)
            resultFailure = .save
        }
    }

    func editError(title: String, tldr: String, keyPoints: [String]) -> String? {
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return SummaryCopy.editTitleError
        }
        if tldr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return SummaryCopy.editTldrError
        }
        if keyPoints.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            return SummaryCopy.editPointsError
        }
        return nil
    }

    func applyEdits(title: String, tldr: String, keyPoints: [String], showsAIDraftLabel: Bool? = nil) {
        guard var edited = summary, editError(title: title, tldr: tldr, keyPoints: keyPoints) == nil else { return }
        edited.title = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(SummaryLimits.titleMaxCharacters))
        edited.tldr = String(tldr.trimmingCharacters(in: .whitespacesAndNewlines).prefix(SummaryLimits.tldrMaxCharacters))
        edited.keyPoints = keyPoints
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .prefix(SummaryLimits.keyPointMaxCount)
            .map { String($0.prefix(SummaryLimits.keyPointMaxCharacters)) }
        if let showsAIDraftLabel {
            edited.showsAIDraftLabel = showsAIDraftLabel
        }
        guard edited != summary else { return }
        summary = edited
        hasUnsavedChanges = true
    }

    /// The date this month's allowance is replaced, for the limit screen's body copy.
    ///
    /// A DATE rather than a countdown: the allowance renews on the 1st, so "3 h 12 m" would be
    /// nonsense on every day but the last one of the month.
    var renewsOn: String {
        router.governor.renewsAt.formatted(date: .abbreviated, time: .omitted)
    }

    private func start(forceOnDevice: Bool, bypassCache: Bool = false) -> Task<Void, Never> {
        generationTask?.cancel()
        let id = UUID()
        generationID = id
        error = nil
        resultFailure = nil
        summary = nil
        savedSummaryID = nil
        hasUnsavedChanges = false
        servedFromCache = false
        engine = forceOnDevice ? .onDevice : predictedEngine
        step = .generating

        var keptKeyPoints: [String] = []
        if case .keeping(let kept) = regeneration {
            keptKeyPoints = kept
        }

        let request = SummaryRequest(
            context: AIGenerationContext(
                materialId: material.id,
                text: material.text,
                language: language,
                learningStyle: learningStyle
            ),
            length: length,
            style: style,
            focusTopics: focusPoints.joined(separator: ", "),
            keptKeyPoints: keptKeyPoints
        )

        let task = Task { [weak self] in
            guard let self else { return }
            await self.run(request, id: id, forceOnDevice: forceOnDevice, bypassCache: bypassCache)
        }
        generationTask = task
        return task
    }

    private func run(_ request: SummaryRequest, id: UUID, forceOnDevice: Bool, bypassCache: Bool) async {
        let key = SummaryResponseCache.key(for: request)
        if !bypassCache, let cached = await cache.value(for: key) {
            guard id == generationID, step == .generating, !Task.isCancelled else { return }
            finish(with: cached, request: request, fromCache: true)
            return
        }

        guard id == generationID, step == .generating, !Task.isCancelled else { return }
        if !forceOnDevice, isQuotaBlocked {
            generationTask = nil
            engine = predictedEngine
            step = .quotaExceeded
            return
        }

        let previousPolicy = router.policy
        if forceOnDevice {
            router.policy = .offlineOnly
        }

        let outcome: Result<AIGenerated<AISummary>, any Error>
        do {
            outcome = .success(try await summarizeWithTimeout(request))
        } catch {
            outcome = .failure(error)
        }

        if forceOnDevice {
            router.policy = previousPolicy
        }

        guard id == generationID, step == .generating, !Task.isCancelled else { return }

        switch outcome {
        case .success(let generated):
            await cache.store(generated, for: key)
            guard id == generationID, step == .generating else { return }
            finish(with: generated, request: request, fromCache: false)
        case .failure(let failure):
            generationTask = nil
            let mapped: AppError = failure is SummaryTimeoutError ? .timedOut : AppError.from(failure)
            if !forceOnDevice, hitQuota(failure) {
                step = .quotaExceeded
            } else if restorePoint != nil {
                restore(error: mapped, failure: .regenerate)
            } else {
                error = mapped
                engine = predictedEngine
                step = .configure
            }
        }
    }

    private func finish(with generated: AIGenerated<AISummary>, request: SummaryRequest, fromCache: Bool) {
        generationTask = nil
        let fresh = SummaryGrounding.summary(
            from: generated,
            material: material,
            fileName: fileName,
            length: request.length,
            style: request.style,
            language: request.context.language
        )
        if let base = restorePoint, let scope = regeneration {
            summary = base.summary.regenerated(with: fresh, scope: scope)
            savedSummaryID = base.savedSummaryID
            savedCreatedAt = base.savedCreatedAt
            hasUnsavedChanges = base.savedSummaryID != nil || (scope != .all && base.hasUnsavedChanges)
        } else {
            summary = fresh
        }
        restorePoint = nil
        regeneration = nil
        servedFromCache = fromCache
        engine = SummaryEngine(tier: generated.tier)
        completedGenerations += 1
        step = .result
    }

    private func restore(error restoredError: AppError?, failure: SummaryResultFailure?) {
        guard let base = restorePoint else { return }
        generationTask?.cancel()
        generationTask = nil
        generationID = UUID()
        summary = base.summary
        savedSummaryID = base.savedSummaryID
        savedCreatedAt = base.savedCreatedAt
        hasUnsavedChanges = base.hasUnsavedChanges
        engine = base.summary.engine
        restorePoint = nil
        regeneration = nil
        error = restoredError
        resultFailure = restoredError == nil ? nil : failure
        step = .result
    }

    private func remember(_ stored: Summary) {
        if let index = savedSummaries.firstIndex(where: { $0.id == stored.id }) {
            savedSummaries[index] = stored
        } else {
            savedSummaries.insert(stored, at: 0)
        }
    }

    private func summarizeWithTimeout(_ request: SummaryRequest) async throws -> AIGenerated<AISummary> {
        let router = self.router
        let timeout = self.timeout
        return try await withThrowingTaskGroup(of: AIGenerated<AISummary>.self) { group in
            group.addTask {
                try await router.summarize(request)
            }
            group.addTask {
                try await Task.sleep(for: timeout)
                throw SummaryTimeoutError()
            }
            defer { group.cancelAll() }
            guard let first = try await group.next() else {
                throw SummaryTimeoutError()
            }
            return first
        }
    }

    private func hitQuota(_ failure: any Error) -> Bool {
        if let aiError = failure as? AIError, aiError == .unavailable(.quotaExhausted) {
            return true
        }
        if case .noneAvailable(let reasons) = router.lastDecision {
            return reasons.values.contains(.quotaExhausted)
        }
        return false
    }
}
