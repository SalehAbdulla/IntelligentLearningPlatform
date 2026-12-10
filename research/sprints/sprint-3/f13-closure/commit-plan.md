# F13 granular publication plan

**Total: 49 proposed commits** (48 on the F13 publication sequence and one separate F03 handoff). All require explicit commit approval. The table is a plan only.

**Academic scope:** Card, BenefitPay (J-11) and Apple Pay are clearly labelled simulations. Exercise success, failure, cancellation and pending on each method. Success activates only the demo entitlement, writes one receipt and returns to the originating feature. KNET remains excluded from selection and transaction routing, with historical receipt decoding retained. Academic acceptance requires no Tap sandbox, merchant credentials, PassKit, real payments or external payment service. Tap and StoreKit code remain isolated for future approved provider work.

**Verified local identity:** Effective Git author and committer are both Tasbeeh Saeed <202305409@student.polytechnic.bh>. The repository's canonical `.mailmap` entry and existing recovery commits `4b0c0cd6` and `c5e5efb5` associate that university address with Tasbeeh. GitHub account-level verification of that address is private and was not established here. Recheck effective identity before staging any approved row. Preserve the original authorship of Saleh's historical baseline, Tasbeeh's recovery commits and stash, and Mohammed's F03 branch. The proposed author for new F13 commits is Tasbeeh, subject to attribution and approval. No author override is authorized.

**Authorship and provenance codes:** R = Tasbeeh historical recovery, preserving the existing backup commits. N = new closure work proposed under Tasbeeh's verified local identity after review. R+N = recovered material with subsequent fixes in the same path, credited separately in the commit body where applicable. H = Mohammed-owned F03 integration, with Tasbeeh's contribution credited as reviewed handoff evidence. A = academic or delivery documentation prepared for Tasbeeh's review. Preserve stash `7caa75d0` and all existing refs without rewriting or applying them.

**Verification codes:** B = prior Node 22 unit/callable/rules verification on the assembled delta; verify each intermediate commit. M = blocked on Mac build or relevant Swift tests; prior parsing alone does not clear it. D = documentation or patch review; no Mac build prerequisite for the document itself. F = Firebase single-writer approval, including backend functions/rules and Firestore store coordination; no deployment authorized. S = shared-file owner approval with F06/F07 where applicable. L = localization single-writer review, add the catalogue before enum use and recheck parity. P = owner approval for provider changes or later provider activation; sandbox execution is outside academic delivery. H = Mohammed's approval on the F03 branch. Codes combine when more than one gate applies.

## Numbered commit table

| # | Proposed message | Exact path(s) | Dependency or split boundary | Authorship | Verification or approval gate |
|---:|---|---|---|---|---|
| 1 | `feat(F13): recover quota reservation decisions` | `backend/functions/src/aiQuota.ts` | F13 base | R+N | B |
| 2 | `test(F13): cover quota decisions on Node 22` | `backend/functions/src/aiQuota.test.ts` | 1 | R+N | B |
| 3 | `feat(F13): recover quota reservation callables` | `backend/functions/src/index.ts` | 1; reservation and settlement recovery hunks only | R | B/F |
| 4 | `feat(F13): authorize and audit quota configuration` | `backend/functions/src/index.ts` | 3 and 6 as one approved rollout; C-10 hunks only | N | B/F |
| 5 | `fix(F13): restrict future Tap checkout to sandbox methods` | `backend/functions/src/index.ts` | 3?4 for final file composition; Tap hunks only | N | B/F |
| 6 | `fix(F13): require audited writes for quota policy` | `backend/firestore.rules` | 4 for later rollout; no deploy between 4 and 6 | N | B/F |
| 7 | `test(F13): reject direct client quota writes` | `backend/rules-tests/firestore.rules.test.mjs` | 6 | N | B/F |
| 8 | `test(F13): verify audited quota policy in the emulator` | `backend/functions/scripts/c10-emulator.test.mjs` | 4, 6 | N | B/F |
| 9 | `fix(F13): validate subscription paid periods` | `ios/StudyForge/StudyForge/Core/Payments/Subscription.swift` | F13 base | R | M |
| 10 | `feat(F13): add additive checkout and entitlement contracts` | `ios/StudyForge/StudyForge/Core/Payments/PaymentGateway.swift` | 9; all final hunks except adding PaymentOutcome.pending | R+N | M |
| 11 | `feat(F13): expose atomic demo writes and entitlement observation` | `ios/StudyForge/StudyForge/Core/Payments/SubscriptionStore.swift` | 9?10; default witnesses keep current conformers buildable | R | M |
| 12 | `fix(F13): commit demo purchases atomically in file storage` | `ios/StudyForge/StudyForge/Core/Payments/FileSubscriptionStore.swift` | 11 | R | M |
| 13 | `feat(F13): mirror atomic demo persistence in memory` | `ios/StudyForge/StudyForge/Core/Payments/InMemorySubscriptionStore.swift` | 11 | R | M |
| 14 | `fix(F13): resolve and observe Firestore entitlement by account` | `ios/StudyForge/StudyForge/Core/Payments/FirestoreSubscriptionStore.swift` | 9, 11 | R | M/F |
| 15 | `fix(F13): keep KNET readable only in payment history` | `ios/StudyForge/StudyForge/Core/Payments/PaymentRecord.swift` | F13 base; raw case and receipt label remain readable | N | M |
| 16 | `fix(F13): distinguish quota unavailability and duplicates` | `ios/StudyForge/StudyForge/Core/AI/AITier.swift`<br>`ios/StudyForge/StudyForge/Core/AI/AIProvider.swift` | F13 base; exception E1 | R | M/S |
| 17 | `feat(F13): reserve shared AI allowance before generation` | `ios/StudyForge/StudyForge/Core/AI/AICostGovernor.swift`<br>`ios/StudyForge/StudyForge/Core/AI/AIRouter.swift`<br>`ios/StudyForge/StudyForgeTests/AICostGovernorTests.swift` | 9, 16; exception E2 | R+N | M/S |
| 18 | `test(F13): preserve the calendar-day reset regression` | `ios/StudyForge/StudyForgeTests/AICostGovernorResetTests.swift` | 17 | R+N | M |
| 19 | `test(F13): cover reservation and release in the AI router` | `ios/StudyForge/StudyForgeTests/AIRouterTests.swift` | 17 | R+N | M |
| 20 | `feat(F13): separate paywall restore and completion contexts` | `ios/StudyForge/StudyForge/Features/Subscription/PaywallViewModel.swift` | 10 | R+N | M |
| 21 | `fix(F13): bind StoreKit transactions to their app account` | `ios/StudyForge/StudyForge/Core/Payments/StoreKitPurchasing.swift`<br>`ios/StudyForge/StudyForge/Core/Payments/StoreKitGateway.swift`<br>`ios/StudyForge/StudyForgeTests/StoreKitGatewayTests.swift` | 10, 15, 20; exception E3; defer gateway pending catch hunk to 30 | N | M/P |
| 22 | `fix(F13): wire shared entitlement and isolate the demo gateway` | `ios/StudyForge/StudyForge/App/AppContainer.swift` | 11, 14, 17, 21; F06/F07 single-writer review | R+N | M/S |
| 23 | `chore(F13): add English demo and restore strings` | `ios/StudyForge/StudyForge/Resources/en.lproj/Localizable.strings` | F13 base; run parity after 24 | R | L |
| 24 | `chore(F13): expose localized demo and restore keys` | `ios/StudyForge/StudyForge/Core/Localisation/L10n.swift` | 23; F06/F07 single-writer review | R | M/L |
| 25 | `refactor(F13): define simulation outcomes for the demo views` | `ios/StudyForge/StudyForge/Features/Subscription/PaymentViewModel.swift` | F13 base; only nested DemoResult declaration, unused until 26?30 | R | M |
| 26 | `feat(F13): add the labelled Apple Pay demo sheet` | `ios/StudyForge/StudyForge/Features/Subscription/SimulatedApplePayView.swift` | 24?25 | R | M |
| 27 | `feat(F13): add Card simulation controls` | `ios/StudyForge/StudyForge/Features/Subscription/SimulatedCardEntryView.swift` | 15, 24?25 | R+N | M |
| 28 | `feat(F13): add the BenefitPay simulated redirect` | `ios/StudyForge/StudyForge/Features/Subscription/SimulatedPaymentRedirectView.swift` | 24?25 | R | M |
| 29 | `fix(F13): show only effective AI allowance in plan comparison` | `ios/StudyForge/StudyForge/Features/Subscription/PlanCompareView.swift` | F13 base | R | M |
| 30 | `feat(F13): connect pending checkout and demo outcomes` | `ios/StudyForge/StudyForge/Core/Payments/PaymentGateway.swift`<br>`ios/StudyForge/StudyForge/Features/Subscription/PaymentViewModel.swift`<br>`ios/StudyForge/StudyForge/Features/Subscription/PaymentView.swift` | 10, 15, 21?28; exception E4; pending outcome and remaining view model hunks | R+N | M |
| 31 | `fix(F13): report pending StoreKit purchases` | `ios/StudyForge/StudyForge/Core/Payments/StoreKitGateway.swift` | 21, 30; deferred pending-catch hunk only | N | M/P |
| 32 | `fix(F13): persist confirmed simulated purchases once` | `ios/StudyForge/StudyForge/Core/Payments/SimulatedTapGateway.swift` | 10?13, 15, 30 | R+N | M |
| 33 | `fix(F13): transmit the future Tap checkout method` | `ios/StudyForge/StudyForge/Core/Payments/ChargeCaller.swift`<br>`ios/StudyForge/StudyForge/Core/Payments/TapPaymentsGateway.swift`<br>`ios/StudyForge/StudyForgeTests/TapPaymentsGatewayTests.swift` | 10, 15, 30; exception E5; 5 before any future sandbox use | N | M/P |
| 34 | `fix(F13): return demo checkout to its originating surface` | `ios/StudyForge/StudyForge/Features/Subscription/PaywallView.swift` | 20, 22, 24, 30 | R+N | M |
| 35 | `fix(F13): scope management and default methods to the account` | `ios/StudyForge/StudyForge/Features/Subscription/ManageSubscriptionViewModel.swift` | 10, 15 | N | M |
| 36 | `fix(F13): reload the originating subscription management view` | `ios/StudyForge/StudyForge/Features/Subscription/ManageSubscriptionView.swift` | 22, 34?35 | N | M |
| 37 | `test(F13): cover simulation outcomes and receipt idempotency` | `ios/StudyForge/StudyForgeTests/PaymentFlowViewModelTests.swift` | 30, 32 | R+N | M |
| 38 | `test(F13): preserve legacy KNET receipt decoding` | `ios/StudyForge/StudyForgeTests/ManageSubscriptionViewModelTests.swift` | 15, 35 | N | M |
| 39 | `test(F13): cover paywall restore and checkout completion` | `ios/StudyForge/StudyForgeTests/PaywallViewModelTests.swift` | 20, 34 | N | M |
| 40 | `test(F13): verify honest paywall limits` | `ios/StudyForge/StudyForgeTests/PaywallHonestLimitsTests.swift` | 17, 20, 29?30 | R | M |
| 41 | `fix(F03): return to summary after confirmed entitlement refresh` | `ios/StudyForge/StudyForge/Features/Summaries/SummaryQuotaView.swift` | Mohammed?s F03 branch at reviewed defd51f3 or its successor; consume published F13 20, 22, 34; apply reconciled handoff only | H | M/H |
| 42 | `docs(F13): record simulated payment methods in the screen inventory` | `docs/03-SCREEN-INVENTORY.md` | Approved academic scope | A | D |
| 43 | `docs(F13): record sprint delivery and attribution` | `docs/21-FINAL-SPRINT-PLAN.md` | 42 and verified implementation status | A | D |
| 44 | `docs(F13): record final decisions and demo acceptance` | `docs/F13-FINAL-IMPLEMENTATION.md` | 42; keep Mac acceptance marked pending | A | D |
| 45 | `docs(F13): preserve the verified F03 handoff patch` | `research/sprints/sprint-3/f13-closure/f03-integration.patch` | 41?s review patch; record Mohammed?s approval before public handoff | A/H | D/H |
| 46 | `docs(F13): preserve the full review patch` | `research/sprints/sprint-3/f13-closure/f13-full.patch` | Reviewed source snapshot; F03 reference hunk is evidence only | A | D |
| 47 | `docs(F13): preserve the incremental closure patch` | `research/sprints/sprint-3/f13-closure/f13-incremental.patch` | Reviewed pre-closure baseline and final source snapshot | A | D |
| 48 | `docs(F13): publish sanitized academic verification evidence` | `research/sprints/sprint-3/f13-closure/README.md` | 43?47; verify scope and redactions before publication | A | D |
| 49 | `docs(F13): record the granular publication sequence` | `research/sprints/sprint-3/f13-closure/commit-plan.md` | 48 for the complete evidence package; approval required before staging any row | A | D |

## Compile-time exceptions

- **E1 (16):** Adding the quota-unavailable and duplicate-generation enum cases makes the existing exhaustive `AIProvider` error mapping incomplete. Land the cases and their mappings together.
- **E2 (17):** `AICostGovernor` removes `record(tier:task:)`. The existing router and compiler-built governor tests still call that method. Change the governor, router and those specific tests together. The reset and router regression updates can follow separately.
- **E3 (21):** The StoreKit purchase method changes its signature and the verified transaction type gains an account token. The gateway and the compiled fake StoreKit conformer must agree with that interface in the same commit. The pending-outcome catch lands later because it depends on the enum case from 30.
- **E4 (30):** `PaymentOutcome.pending` requires the existing exhaustive view-model switch to change. The view model then adds pending and cancelled phases, which the existing exhaustive SwiftUI switch must render. Preparing `DemoResult` and the three demo views separately avoids including those views in this group.
- **E5 (33):** Adding the payment method argument to `ChargeCaller` changes a protocol requirement. The Tap gateway call and the test fake would fail to compile until updated together.

Rows 3?5, 10/30, 21/31 and 25/30 deliberately use exact staged hunks from the same path in separate proposed commits. Do not stage the whole file at the first occurrence. Before approval, verify the planned intermediate file at each boundary. If a boundary exposes an additional compile-time dependency, revise this plan instead of landing an unbuildable commit. Backend and rules changes require one coordinated rollout, but compile and review separately. F03's F13-base review hunk remains out of the F13 implementation commits; use the reconciled patch against Mohammed's source.

## Historical documentation suitable for a later sanitized publication

Preserve the eight-file stash as historical material. Useful candidates are the F13 pricing and VAT explanation and original provider trade-off from `docs/04-TECH-ARCHITECTURE-COST.md`; the entitlement lifecycle and server-write boundary from `docs/05-DATA-MODEL-SECURITY.md`; the dated decision evolution from `docs/09-RISKS-OPEN-QUESTIONS.md`; and Tasbeeh's explainable implementation notes from `research/cheatsheets/tasbeeh.md`. Extract selected text into a separately approved, credited historical note. Remove credentials, private screenshots, obsolete tester or student-ID claims, and commercial or product assertions that lack approval. Label historic proposals as superseded, including trials, Exam Boost and KNET.

The design document, mockup descriptions, ownership roster and screen inventory in the stash remain archival sources. They mix obsolete delivery claims with other owners' work and are excluded from the active proposed sequence. Optional historical-note publication is not counted above. No staging, commit, branch creation, stash application, push or PR is authorized by this plan.
