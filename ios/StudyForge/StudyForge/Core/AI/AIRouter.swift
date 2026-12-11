//
//  AIRouter.swift
//  StudyForge
//
//  The **three-tier AI router**. One place decides which engine runs a task, so no
//  feature ever hard-codes an engine.
//
//  THE POLICY IN ONE PARAGRAPH
//  ---------------------------
//  Each task declares a preference order (docs/04 §4). The router walks that order,
//  skipping any tier that is unavailable and any cloud tier whose budget is spent,
//  then executes on the first that works. If a tier fails MID-call it falls through
//  to the next, so a dropped connection degrades rather than breaking.
//
//  What this buys us:
//    · **Free**    — tier 0 covers the common case, so the tier-1 free quota lasts.
//    · **Offline** — with no network, tier 0 still generates.
//    · **Honest**  — the decision, and the reason for any fallback, is inspectable.
//

import Foundation

@MainActor
@Observable
final class AIRouter {

    /// Registered engines, keyed by tier. A missing entry means "not built yet".
    private let providers: [AITier: any AIProvider]

    /// The budget the router spends against.
    ///
    /// Deliberately reachable (F12, K07): the admin configuration moves the daily ceiling on the
    /// object that ENFORCES it, so there is one counter rather than a settings screen reading a
    /// number the router never consults.
    let governor: AICostGovernor

    /// The most recent routing decision, so the UI can explain what happened — for
    /// example why a generation went to the cloud rather than staying on device.
    private(set) var lastDecision: AIRoutingDecision?

    /// The engine-routing policy (F12, K07). Defaults to the shipped behaviour, so a build with no
    /// admin configuration behaves exactly as it did before the policy existed.
    var policy: AIRoutingPolicy = .onDeviceFirst

    init(providers: [AITier: any AIProvider], governor: AICostGovernor) {
        #if DEBUG
        if !governor.usesServerQuota,
           ProcessInfo.processInfo.arguments.contains("-F13DemoAI") {
            self.providers = providers.merging(
                [.firebaseAI: MockProvider(tier: .firebaseAI, latency: .zero)]
            ) { _, mock in mock }
            self.governor = governor
            return
        }
        #endif
        self.providers = providers
        self.governor = governor
    }

    /// The tiers to try, in order, for a task — the task's own preference passed through the
    /// policy. One place, so `decide` and `execute` can never disagree about the order.
    func order(for task: AITask) -> [AITier] {
        policy.ordered(task.tierPreference)
    }

    /// Convenience factory: the real engine set for this build.
    static func standard(governor: AICostGovernor) -> AIRouter {
        AIRouter(
            providers: [
                .onDevice: OnDeviceProvider(),
                // Tier 1 arrives with the Firebase SDK in S1. Until then the mock
                // stands in, so every AI screen stays developable in the Simulator
                // instead of being blocked until Sprint 3.
                .firebaseAI: MockProvider(tier: .firebaseAI, latency: .milliseconds(400)),
            ],
            governor: governor
        )
    }

    // MARK: - Status

    /// Every tier this build knows about, with its live availability. Drives the
    /// spike screen and any future diagnostics view.
    var tierStatus: [(tier: AITier, availability: AIAvailability)] {
        AITier.allCases.map { tier in
            (tier, providers[tier]?.availability ?? .unavailable(.notImplemented))
        }
    }

    /// Predicts the routing outcome WITHOUT running anything — used to disable a
    /// button with an honest reason rather than letting the user tap into a failure.
    func decide(for task: AITask) -> AIRoutingDecision {
        var reasons: [AITier: AIUnavailableReason] = [:]
        let order = order(for: task)

        // The policy removed every candidate, so there is nothing to walk. That is the POLICY's
        // answer rather than a missing engine, and saying so is the difference between "we could not
        // run this" and "we were told not to".
        guard !order.isEmpty else {
            return .noneAvailable([.firebaseAI: .policyOfflineOnly])
        }

        for tier in order {
            guard let provider = providers[tier] else {
                reasons[tier] = .notImplemented
                continue
            }
            if case .unavailable(let reason) = provider.availability {
                reasons[tier] = reason
                continue
            }
            if provider is GeminiCloudProvider, !governor.authorisesCloudGeneration {
                reasons[tier] = .quotaUnavailable
                continue
            }
            if tier != .onDevice {
                // An unreadable allowance outranks an exhausted one: it means "we cannot tell",
                // which must be reported as such rather than as "you have used it all up".
                if governor.usageState != .ok {
                    reasons[tier] = .quotaUnavailable
                    continue
                }
                if !governor.hasBudget {
                    reasons[tier] = .quotaExhausted
                    continue
                }
            }
            return .preferred(tier)
        }
        return .noneAvailable(reasons)
    }

    // MARK: - Generation

    func summarize(_ request: SummaryRequest) async throws -> AIGenerated<AISummary> {
        let fingerprint = AIQuotaClaim.fingerprint(task: .summarize, parts: [
            request.context.materialId, request.length.rawValue, request.style.rawValue,
            request.focusTopics, String(request.context.text.count),
        ])
        return try await execute(task: .summarize, payloadFingerprint: fingerprint) {
            try await $0.summarize(request)
        }
    }

    func makeFlashcards(_ request: FlashcardRequest) async throws -> AIGenerated<[AIFlashcard]> {
        let fingerprint = AIQuotaClaim.fingerprint(task: .makeFlashcards, parts: [
            request.context.materialId, String(request.count),
            request.difficulty.rawValue, request.cardType.rawValue,
            String(request.context.text.count),
        ])
        return try await execute(task: .makeFlashcards, payloadFingerprint: fingerprint) {
            try await $0.makeFlashcards(request)
        }
    }

    func makeQuiz(_ request: QuizRequest) async throws -> AIGenerated<[AIQuizQuestion]> {
        let fingerprint = AIQuotaClaim.fingerprint(task: .makeQuiz, parts: [
            request.context.materialId, String(request.questionCount),
            request.questionType.rawValue, String(request.context.text.count),
        ])
        return try await execute(task: .makeQuiz, payloadFingerprint: fingerprint) {
            try await $0.makeQuiz(request)
        }
    }

    func makeStudyPath(_ request: StudyPathRequest) async throws -> AIGenerated<[AIStudyStep]> {
        let fingerprint = AIQuotaClaim.fingerprint(task: .studyPath, parts: [
            String(request.minutesAvailable),
            request.language.rawValue,
            request.learningStyle.rawValue,
            request.weakTopics.map(\.topic).joined(separator: ","),
        ])
        return try await execute(task: .studyPath, payloadFingerprint: fingerprint) {
            try await $0.makeStudyPath(request)
        }
    }

    /// Answers a grounded question (F15). Routed like every other task, so the admin's policy and
    /// the daily budget apply to the coach exactly as they do to a summary.
    func answer(_ prompt: AICoachPrompt) async throws -> AIGenerated<AICoachAnswer> {
        let fingerprint = AIQuotaClaim.fingerprint(task: .coachAnswer, parts: [
            prompt.question,
            prompt.depth,
            prompt.chunks.map(\.materialId).joined(separator: ","),
        ])
        return try await execute(task: .coachAnswer, payloadFingerprint: fingerprint) {
            try await $0.answer(prompt)
        }
    }
}

// MARK: - The policy

extension AIRouter {

    /// Walks the task's tier preference and executes on the first workable tier.
    ///
    /// Inherits the type's `@MainActor` isolation. Generation is `await`ed, so the
    /// main actor is yielded during the call rather than blocked by it.
    fileprivate func execute<T: Sendable & Equatable>(
        task: AITask,
        payloadFingerprint: String,
        using operation: (any AIProvider) async throws -> AIGenerated<T>
    ) async throws -> AIGenerated<T> {

        var reasons: [AITier: AIUnavailableReason] = [:]
        var fallbackFrom: AITier?
        let order = order(for: task)
        let accountGeneration = governor.accountGeneration

        guard !order.isEmpty else {
            throw AIError.unavailable(.policyOfflineOnly)
        }

        for tier in order {
            guard let provider = providers[tier] else {
                reasons[tier] = .notImplemented
                fallbackFrom = fallbackFrom ?? tier
                continue
            }

            if case .unavailable(let reason) = provider.availability {
                reasons[tier] = reason
                fallbackFrom = fallbackFrom ?? tier
                continue
            }

            // Reserve BEFORE the call, atomically (F13). The previous order — check the budget,
            // generate, then record — left a window in which two requests could both pass a check
            // against a remaining allowance of ONE and both proceed.
            var reservation: AIQuotaReservation?
            if provider is GeminiCloudProvider, !governor.authorisesCloudGeneration {
                reasons[tier] = .quotaUnavailable
                continue
            }
            if tier != .onDevice {
                let attempted = await governor.reserve(for: task, fingerprint: payloadFingerprint)
                guard let attempted, attempted.isGranted else {
                    // Refused, or no account to charge. Either way no cloud call is made.
                    reasons[tier] = attempted?.refusalReason ?? .quotaUnavailable
                    fallbackFrom = fallbackFrom ?? tier
                    continue
                }
                reservation = attempted
            }

            try Task.checkCancellation()
            guard governor.accountGeneration == accountGeneration else { throw AIError.cancelled }
            do {
                let result = try await operation(provider)
                // The generation reached the provider, so the unit is spent.
                if let reservation {
                    await governor.settle(reservation, outcome: .consumed)
                }
                guard governor.accountGeneration == accountGeneration else { throw AIError.cancelled }
                try Task.checkCancellation()
                lastDecision = decision(served: tier, fallbackFrom: fallbackFrom, reasons: reasons)
                return result

            } catch {
                // A remote failure may arrive after the provider accepted work. Keep the
                // existing reservation unresolved and avoid a second automatic dispatch.
                if reservation != nil, governor.usesServerQuota { throw error }
                if let reservation {
                    await governor.settle(reservation, outcome: .released)
                }
                guard governor.accountGeneration == accountGeneration, !Task.isCancelled else {
                    throw AIError.cancelled
                }

                if let aiError = error as? AIError,
                   case .unavailable(let reason) = aiError {
                    reasons[tier] = reason
                    fallbackFrom = fallbackFrom ?? tier
                    continue
                }
                throw error
            }
        }

        lastDecision = .noneAvailable(reasons)
        // Surface the most actionable reason, preferring the on-device explanation
        // because it is the one the user can usually act on.
        throw AIError.unavailable(reasons[.onDevice] ?? reasons.values.first ?? .notImplemented)
    }

    /// Reports a fallback honestly rather than claiming the preferred tier was used.
    /// The UI shows this, and a false claim about where material went would
    /// undermine the privacy promise.
    private func decision(
        served tier: AITier,
        fallbackFrom: AITier?,
        reasons: [AITier: AIUnavailableReason]
    ) -> AIRoutingDecision {
        if let from = fallbackFrom, let reason = reasons[from] {
            return .fellBack(from: from, to: tier, because: reason)
        }
        return .preferred(tier)
    }
}

