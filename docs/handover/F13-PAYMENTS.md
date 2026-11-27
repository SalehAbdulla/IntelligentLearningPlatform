# F13 — Subscription, Payments & Entitlements

> **Owners:** **M3 Tasbeeh** (implementation) · **M5 Fatema** (primary tester) · **M4 Shahad** (secondary tester) — [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3, §7
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (L01–L10, B13) · **Figma map:** [doc 17](../17-FIGMA-FEATURE-MAP.md)
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only. **22 dark references are prepared locally** in [`docs/design/f13/`](../design/f13/) at 2× (780 × 1688) — **exported 2026, uncommitted at the time of writing**; the index is §2.2. **No archived-light reference exists for F13** — Light Mode is a **required later workstream**, not an exclusion.
> **Status:** 🟡 **Handover Prepared.** 34 frames exist; 9 canonical screens built; several states orphaned; two decisions block everything below R25.
>
> **Provenance warning.** **F13 has no historical formal task IDs.** `R25` and `Q14` are real register IDs (a risk and an open question), not task IDs. `F13-N1`…`F13-N9` are **newly proposed identifiers**. **D29 and D30 are REJECTED** and are excluded from all work counts.
>
> **GitHub Projects reconciliation: PENDING** — `read:project` was not obtained. Written from the repository register per the approved fallback.

## 1. Three environments — not three contradictory products

This is the framing that resolves the apparent conflict between `docs/02`, the Figma set and the code. **All four rows are evidenced; none is inferred.**

| Environment | Artefact | Evidence | Status |
|---|---|---|---|
| **Prototype / demonstration** | Figma `172`–`179` — vocabulary *"Demo checkout"*, *"Mode: Demo only"*, *"Payment: Simulated"*, *"Active (Demo)"*, *"No real charge — this demo simulates Tap Payments"* | frame text; stash `docs/03` L15–L20 | design only, **not implemented** |
| **App demonstration build** | `Core/Payments/SimulatedTapGateway.swift` | file exists on the base tree | implemented — **DEMO ONLY** |
| **Sandbox integration** | `TapPaymentsGateway.swift`, `createCharge`, `tapWebhook`, `FirestoreSubscriptionStore` | merged PRs #30/#38/#39/#40 | implemented — **SANDBOX UNVERIFIED** |
| **Production** | — | `docs/09` **D5** (sandbox only), **R6** (no CR / bank account) | **out of scope; not claimed** |

**Approved role of each:** Figma = demonstration artefact · `SimulatedTapGateway` = demo runtime · Tap = sandbox integration · **production is not claimed anywhere and must not be.**

> **Server-side verification is NOT proven.** `backend/firestore.rules` and the functions are **static text in this repository**; no sandbox transaction, no webhook delivery and no function log is recorded here. Say *"written and reviewed, enforcement unverified"*, never *"the server enforces it"*.

## 2. Allocated screens — L01–L10 and what actually exists

| ID | Screen | Frame | ID | Prototype |
|---|---|---|---|---|
| L01 | Paywall Plans | `DARK_118_Paywall_Plans_Tasbeeh_202305409` | `85:2709` | ✅ → `120`, → `179` |
| L02 | Feature Compare | `DARK_119_Paywall_FeatureCompare_Tasbeeh_202305409` | `936:1682` | 🔴 **0 reactions** |
| L03 | Order Summary BHD | `DARK_120_Checkout_OrderSummary_BHD_Tasbeeh_202305409` | `85:2737` | ⚠️ **`SET_VARIABLE` only — no node navigation** |
| L04 | Method Select | `DARK_121_Payment_Method_Select_Tasbeeh_202305409` | `85:2764` | ✅ → `122` |
| L05 | Card Entry | `DARK_122_Payment_Card_Entry_Tasbeeh_202305409` | `85:2794` | ✅ → `124`; demo-failure → `173` |
| L06 | BenefitPay Redirect | `DARK_123_Payment_BenefitPay_Redirect_Tasbeeh_202305409` | `1888:385` | 🔴 **0 reactions** |
| L07 | Processing | `DARK_124_Payment_Processing_Tasbeeh_202305409` | `85:2822` | ✅ `AFTER_TIMEOUT` → `125` |
| L08 | Success / Receipt | `DARK_125_Payment_Success_Receipt_Tasbeeh_202305409` | `85:2834` | ✅ → `174` |
| L09 | Failed / Retry | `DARK_126_Payment_Failed_Retry_Tasbeeh_202305409` | `85:2862` | ✅ Retry → `124`, other method → `121` |
| **L10** | **Manage / Cancel** | **`127_Subscription_Manage_Cancel` — NO SUCH FRAME** | — | **superseded by `174`/`177`/`178`** |
| B13 | Settings → Subscription | part of `DARK_18_Settings_Main` | `85:365` | row exists in code |

### 2.1 Extension states (frames exist; **not** in `docs/03`'s L01–L10)

| Frame | ID | Prototype | Use |
|---|---|---|---|
| `DARK_173_Payment_Processing_Failed…` | `359:211` | `AFTER_TIMEOUT` → `126` | processing-failed state |
| `DARK_174_Subscription_Manage_Monthly…` | `359:246` | ✅ → `177`, `BACK` | manage (monthly) |
| `DARK_176_Subscription_Manage_Trial…` | `359:344` | ✅ → `177` | manage (trial) |
| `DARK_177_Subscription_Cancel_Confirm…` | `359:393` | ✅ → `178`, `BACK`, → `174` | cancel confirm |
| `DARK_178_Subscription_Cancelled…` | `359:451` | ✅ → `118` | cancelled |
| `DARK_179_Checkout_Pro…` | `359:491` | `SET_VARIABLE` | Pro checkout |
| `DARK_123a/123b/123c_Payment_BenefitPay_{Success,Cancelled,Pending}` | `1888:416/441/464` | 🔴 **0 reactions each** | BenefitPay outcomes |
| `DARK_158`–`161_Restore_{Loading,Success,NoPurchases,Error}` | `1781:134/162/185/206` | 🔴 **0 reactions each** | restore purchases |
| `DARK_162`–`168_ApplePay_*` | `1950:430`…`571` | `162` → `CONDITIONAL`; rest **0** | simulated Apple Pay |

**REJECTED — do not implement, do not restore:** `DARK_155_StudyToUnlock_Milestones` `359:2`, `DARK_156_StudyToUnlock_Completed` `359:54`, `DARK_172_Checkout_ExamBoost` `359:157`, `DARK_175_Subscription_Manage_ExamBoost` `359:294`. They are **D29/D30**, rejected by `docs/17` §8 and `docs/19` §144. `DARK_157_Trial_Activated` `359:106` is reached **only** from the rejected `155`/`156`, so it is unusable without them.

### 2.2 Exported design references — 22 dark PNGs in [`docs/design/f13/`](../design/f13/)

**2× PNG, 780 × 1688**, exported at scale 2. Naming `<CODE>-<slug>-<mode>-<nodeId>.png`. **Design authorship is M3's** (`Tasbeeh_202305409`); **the export date is not the design date**.

| Code | Frame (exact) | Node ID | PNG |
|---|---|---|---|
| L01 | `DARK_118_Paywall_Plans_Tasbeeh_202305409` | `85:2709` | [`L01-paywall-plans-dark-85-2709.png`](../design/f13/L01-paywall-plans-dark-85-2709.png) |
| L02 | `DARK_119_Paywall_FeatureCompare_Tasbeeh_202305409` | `936:1682` | [`L02-paywall-feature-compare-dark-936-1682.png`](../design/f13/L02-paywall-feature-compare-dark-936-1682.png) |
| L03 | `DARK_120_Checkout_OrderSummary_BHD_Tasbeeh_202305409` | `85:2737` | [`L03-checkout-order-summary-bhd-dark-85-2737.png`](../design/f13/L03-checkout-order-summary-bhd-dark-85-2737.png) |
| L04 | `DARK_121_Payment_Method_Select_Tasbeeh_202305409` | `85:2764` | [`L04-payment-method-select-dark-85-2764.png`](../design/f13/L04-payment-method-select-dark-85-2764.png) |
| L05 | `DARK_122_Payment_Card_Entry_Tasbeeh_202305409` | `85:2794` | [`L05-payment-card-entry-dark-85-2794.png`](../design/f13/L05-payment-card-entry-dark-85-2794.png) |
| L06 | `DARK_123_Payment_BenefitPay_Redirect_Tasbeeh_202305409` | `1888:385` | [`L06-benefitpay-redirect-dark-1888-385.png`](../design/f13/L06-benefitpay-redirect-dark-1888-385.png) |
| L07 | `DARK_124_Payment_Processing_Tasbeeh_202305409` | `85:2822` | [`L07-payment-processing-dark-85-2822.png`](../design/f13/L07-payment-processing-dark-85-2822.png) |
| L08 | `DARK_125_Payment_Success_Receipt_Tasbeeh_202305409` | `85:2834` | [`L08-payment-success-receipt-dark-85-2834.png`](../design/f13/L08-payment-success-receipt-dark-85-2834.png) |
| L09 | `DARK_126_Payment_Failed_Retry_Tasbeeh_202305409` | `85:2862` | [`L09-payment-failed-retry-dark-85-2862.png`](../design/f13/L09-payment-failed-retry-dark-85-2862.png) |
| L15 | `DARK_173_Payment_Processing_Failed_Tasbeeh_202305409` | `359:211` | [`L15-payment-processing-failed-dark-359-211.png`](../design/f13/L15-payment-processing-failed-dark-359-211.png) |
| L16 | `DARK_174_Subscription_Manage_Monthly_Tasbeeh_202305409` | `359:246` | [`L16-subscription-manage-monthly-dark-359-246.png`](../design/f13/L16-subscription-manage-monthly-dark-359-246.png) |
| L18 | `DARK_176_Subscription_Manage_Trial_Tasbeeh_202305409` | `359:344` | [`L18-subscription-manage-trial-dark-359-344.png`](../design/f13/L18-subscription-manage-trial-dark-359-344.png) |
| L19 | `DARK_177_Subscription_Cancel_Confirm_Tasbeeh_202305409` | `359:393` | [`L19-subscription-cancel-confirm-dark-359-393.png`](../design/f13/L19-subscription-cancel-confirm-dark-359-393.png) |
| L20 | `DARK_178_Subscription_Cancelled_Tasbeeh_202305409` | `359:451` | [`L20-subscription-cancelled-dark-359-451.png`](../design/f13/L20-subscription-cancelled-dark-359-451.png) |
| L21 | `DARK_179_Checkout_Pro_Tasbeeh_202305409` | `359:491` | [`L21-checkout-pro-dark-359-491.png`](../design/f13/L21-checkout-pro-dark-359-491.png) |
| R01 | `DARK_158_Restore_Loading_Tasbeeh_202305409` | `1781:134` | [`R01-restore-loading-dark-1781-134.png`](../design/f13/R01-restore-loading-dark-1781-134.png) |
| R02 | `DARK_159_Restore_Success_Tasbeeh_202305409` | `1781:162` | [`R02-restore-success-dark-1781-162.png`](../design/f13/R02-restore-success-dark-1781-162.png) |
| R03 | `DARK_160_Restore_NoPurchases_Tasbeeh_202305409` | `1781:185` | [`R03-restore-no-purchases-dark-1781-185.png`](../design/f13/R03-restore-no-purchases-dark-1781-185.png) |
| R04 | `DARK_161_Restore_Error_Tasbeeh_202305409` | `1781:206` | [`R04-restore-error-dark-1781-206.png`](../design/f13/R04-restore-error-dark-1781-206.png) |
| B01 | `DARK_123a_Payment_BenefitPay_Success_Tasbeeh_202305409` | `1888:416` | [`B01-benefitpay-success-dark-1888-416.png`](../design/f13/B01-benefitpay-success-dark-1888-416.png) |
| B02 | `DARK_123b_Payment_BenefitPay_Cancelled_Tasbeeh_202305409` | `1888:441` | [`B02-benefitpay-cancelled-dark-1888-441.png`](../design/f13/B02-benefitpay-cancelled-dark-1888-441.png) |
| A01 | `DARK_162_ApplePay_Payment_Sheet_Tasbeeh_202305409` | `1950:430` | [`A01-applepay-payment-sheet-dark-1950-430.png`](../design/f13/A01-applepay-payment-sheet-dark-1950-430.png) |

**Prefixes are meaningful:** `L` canonical/extension checkout states · `R` restore-purchases states (required by doc 03 L01) · `B` BenefitPay outcomes · `A` the **Apple Pay simulation**, exported as **evidence of an undecided flow (J-10)**, not as an approved specification.

**Deliberately not exported (12) — and the reason is requirements, never reactions:** `155`, `156`, `172`, `175` belong to **rejected D29/D30**; `157` is reachable only from those two; `123c` (pending) and `163`–`168` duplicate a state already carried by `A01` **within a flow that is undecided (J-10)**. **`L10` has no frame at all** — recorded in §2, not invented.

> **Two rules this list must not be read as breaking.**
> **(1) Zero prototype reactions is not a reason to call a state redundant.** A frame can carry an approved requirement without being wired — `DARK_159`–`161` (restore) have **no reactions at all** and are still **required by doc 03 L01**, which is precisely why all four *are* exported. Exclusion above rests on **rejection** or on **duplicate state**, never on an empty reaction list.
> **(2) A wired interaction is not an approved requirement.** The reactions on `174`/`177`/`178` prove that a reviewer can click through the screens; they prove nothing about business rules. Where the frame and the approved rule disagree — `178` draws an **immediate** downgrade while `Subscription.isEntitled` keeps access to period end — **the rule wins and the frame is a recorded deviation (J-23)**.

## 3. Existing source and reusable code — do not rebuild

| Concern | Path |
|---|---|
| Catalogue | `PaymentCatalogue.swift` — values 20/200/∞ and 1/5/∞; **`PaymentCatalogueTests` asserts them — never delete or change** |
| Gateway protocol | `PaymentGateway.swift` incl. `restoreEntitlements(uid:)` (`:148`) |
| Gateways | `TapPaymentsGateway.swift`, `StoreKitGateway.swift`, `SimulatedTapGateway.swift`, `ChargeCaller.swift`, `StoreKitPurchasing.swift`, `StoreKitCatalogue.swift`, `URLLauncher.swift` |
| Model | `Subscription.swift`, `PaymentRecord.swift` (**already has `.benefitPay`, `.applePay`**, and failure reasons incl. `.insufficientFunds`), `PromoCode.swift`, `MoneyText.swift` |
| Stores | `SubscriptionStore.swift`, `FileSubscriptionStore.swift`, `InMemorySubscriptionStore.swift`, `FirestoreSubscriptionStore.swift` |
| Views | `PaywallView/ViewModel`, `PlanCompareView`, `CheckoutView/ViewModel`, `PaymentView/ViewModel`, `ManageSubscriptionView/ViewModel` (9 files) |
| Settings row | `Features/Notifications/SettingsView.swift:76–82` → `ManageSubscriptionView` (B13) |
| Tests | `PaymentCatalogueTests`, `PaywallViewModelTests`, `PaymentFlowViewModelTests`, `CheckoutViewModelTests`, `ManageSubscriptionViewModelTests`, `StoreKitGatewayTests`, `TapPaymentsGatewayTests`, **`AICostGovernorResetTests`** |

**`Core/Payments/` holds 18 files; `Features/Subscription/` holds 9.** Nothing in this feature needs a new dependency.

## 4. Business rules — approved vs unapproved, kept apart

**Approved:** sandbox only, StoreKit behind the same protocol (`docs/09` D5) · AI generations/day **is** enforced by `AICostGovernor`, deliberately ignoring `.onDevice` · entitlement is server-written, never client-written (`docs/05`, D25 allowlist) · `Subscription.isEntitled` keeps paid access to period end · duplicate charge prevented by an idempotency key.

**Unapproved:** the R25 resolution (see §5) · Apple Pay scope · the demo-labelling rule set (stash `D31`, never committed) · promo parity between the displayed and the charged price · BenefitPay redirect behaviour · restore-purchases UX.

## 5. R25 / Q14 — two conflicting records, **decision-gated**

| Source | Position |
|---|---|
| `docs/09` R25 + `docs/TODO-M3-tasbeeh.md` §3 | **Option 2 — stop advertising** the two unenforced limits. Recorded as **"DECIDED 28 Oct 2026"**. |
| `stash@{0}` `7caa75d0`, `docs/09` patch | **`D28` — Option 1, ENFORCE**, explicitly *rejecting* Option 2. **Never committed.** |
| `docs/09` §2, committed | **`D28` already exists** — the Group M frame-rebalance deferral. The stash's `D28` **collides** with it. |

**Consequence:** R25 is **BLOCKED — DECISION**, not ready. Current state verified by grep today: the four disclosure lines are **still present** — `PlanCompareView.swift:45–46` and `PaymentViewModel.swift:157–158` — so **neither** option has been implemented. `PaywallHonestLimitsTests.swift` **does not exist**.

**This document takes no side and assigns no D-number.** The D-register is Saleh's.

## 6. States

| Screen | Loading | Empty | Error | Success | Offline |
|---|---|---|---|---|---|
| L01 | plan load | n/a | catalogue failure banner | three plan cards | cached |
| L02 | n/a | n/a | n/a | comparison table | n/a |
| L03 | n/a | no plan selected ⇒ disabled | validation (terms unchecked) | order summary + VAT | n/a |
| L04 | n/a | n/a | method unavailable | method cards | n/a |
| L05 | n/a | n/a | **decline reasons: insufficient funds / 3-D Secure timeout / network** | pay button | n/a |
| L06 | redirect spinner | n/a | redirect failure | return with result | n/a |
| L07 | processing | n/a | → L09 | → L08 | n/a |
| L08 | n/a | n/a | n/a | receipt + unlocked list | n/a |
| L09 | n/a | n/a | **is the error** | Retry / Try another method | n/a |
| Restore | `158` loading | `160` no purchases | `161` error | `159` success | n/a |

## 7. English / Arabic, RTL, Dark / Light

All copy through `L10n` (`subscriptionTitle`, `subscriptionFeatureMaterials`, `subscriptionFeatureGroups` exist). **Amounts are Western numerals with the BHD code**; `MoneyText` already formats them. Currency does not mirror but the surrounding text does. **Dark is the reference; Light is a required later workstream and is not excluded** — `SHARED-D1` stays open.

## 8. Accessibility

Card fields must not rely on placeholder-only labelling. Decline reasons must be announced, not colour-coded. The destructive Cancel action needs a distinct label from the confirm. ≥ 44 pt on every control — several frames omit hit areas (L02, L06).

## 9. Security and server-side obligations — **written, not proven**

| Obligation | State |
|---|---|
| Order creation + `createCharge` with server-enforced idempotency | **written** (PR #38); **no execution evidence** |
| `tapWebhook` signature verification | **written**; **no delivery evidence** |
| Entitlement write is server-only; client cannot self-grant | rules **written**; deployment **unverified** |
| Card data never reaches our servers | true by construction — the SDK field is hosted |
| Promo must equal the charged price | **not enforced** — `createCharge` ignores promo and charges list price |

## 10. Tests

Reuse the eight suites in §3. Add: `PaywallHonestLimitsTests` (**after R25 is confirmed**), BenefitPay outcome handling, restore-purchases states, and a demo-labelling assertion **only if `D31` is adopted**.

## 11. Cross-feature dependencies

**F15** routes quota exhaustion here · **F14** carries the trial/expiry notifications · **F12** admin AI config reads the same quota · **F07** displays nothing payment-related today · **M5's I-1** asks which plan value `AIConfiguration.effectiveQuota(planLimit:)` receives, and **I-2** what the read-only entitlement boundary is.

## 12. Work register — 10 items, full descriptions

### R25 / Q14 — Paywall honest limits
- **Provenance:** **EXISTING REGISTER IDs** — `R25` (risk) and `Q14` (open question) in `docs/09`. Not a task ID. · **Status:** **BLOCKED — DECISION**
- **Owner:** M3; decision Saleh. **Objective:** make the paywall advertise only what the app enforces.
- **Approved requirements:** **contested** — see §5. `docs/TODO-M3` §3 records Option 2 as decided 28 Oct; the uncommitted stash records Option 1 as `D28`.
- **Existing implementation:** `PlanCompareView.swift:45–46`, `PaymentViewModel.swift:157–158` — **four lines still present**. Pattern to follow for enforcement: `AICostGovernor`.
- **Remaining work:** whichever option Saleh confirms. Option 2 = 4 lines + 1 test. Option 1 = two write-site gates in **M1's** `Features/Library` and **M4's** `Features/Groups` → hand-off requests, **not M3 edits**.
- **Figma:** none — copy and behaviour, no frame.
- **Source / tests:** the two files; new `StudyForgeTests/PaywallHonestLimitsTests.swift`. **Never edit** `PaywallViewModelTests`, `PaymentFlowViewModelTests`, `PaymentCatalogueTests`.
- **Dependencies:** **Saleh's adjudication (J-18)**; Option 1 additionally M1 + M4.
- **Acceptance (Option 2):** grep for `includedMaterials|includedGroupSpaces` in `Features/` returns **nothing**; the `materials`/`groups` rows are gone; the AI-allowance row **remains**; catalogue values **unchanged**; `PaymentCatalogueTests` still green. **(Option 1):** a Free student's 21st import is refused with a message naming the limit.
- **Pass:** the enumerated assertions hold and CI is green. **Fail:** a catalogue value changes; a row is removed under Option 1; the AI-allowance row disappears under either.
- **Implementation:** **NOT STARTED.** **Verification:** **NOT RUN.** **PRs:** #127 (Q14 costing), #147 (adjacent).
- **Unresolved:** **J-18** — which option is current. **`D31` adoption** is separate.
- **DoD:** one file per commit; the new test fails without the change; CI green; no existing test altered.

### F13-N1 — Tap sandbox integration
- **Provenance:** **NEWLY IDENTIFIED** — merged #30/#38/#39/#40, no task ID. · **Status:** **IMPLEMENTED — SANDBOX UNVERIFIED**
- **Owner:** M3 (historical authorship M1). **Objective:** a real Tap sandbox checkout with server-created charge and webhook-verified entitlement.
- **Approved requirements:** `docs/09` D5/D7; `docs/02` F13 steps 4–8.
- **Existing implementation:** `TapPaymentsGateway.swift`, `ChargeCaller.swift`, `FirestoreSubscriptionStore.swift`, backend `createCharge` / `tapWebhook` / `refundCharge`.
- **Remaining work:** **evidence, not code** — a sandbox transaction, a webhook delivery log, and a function invocation record.
- **Figma:** L04–L08 (`85:2764`–`85:2862`).
- **Source / tests:** the four files; `TapPaymentsGatewayTests`, `StoreKitGatewayTests`.
- **Dependencies:** a Tap sandbox account (`docs/09` R22/R6).
- **Acceptance:** a sandbox payment produces a receipt and an entitlement; a replayed webhook does not double-grant.
- **Pass:** sandbox card → success → entitlement visible after relaunch. **Fail:** entitlement granted before the webhook; a duplicate charge on retry.
- **Implementation:** implemented. **Verification:** **`NOT RUN` — no sandbox run, no webhook delivery, no function log.** **Do not call this "fully verified".**
- **PRs:** #30, #38, #39, #40. **Unresolved:** sandbox credentials.
- **DoD:** recorded sandbox evidence, quoted.

### F13-N2 — AI daily budget reset regression
- **Provenance:** **NEWLY IDENTIFIED** — merged #147, no task ID. · **Status:** **COMPLETE — test + CI**
- **Owner:** M3. **Objective:** pin the daily budget reset to the **calendar day the injected clock reports**, never to the last request.
- **Approved requirements:** PR #147; `docs/09` R25-adjacent; the `AICostGovernor` design.
- **Existing implementation:** `StudyForgeTests/AICostGovernorResetTests.swift` — `budgetResetIgnoresLastRequestDate()`.
- **Remaining work:** none.
- **Figma:** none. **Source / tests:** that one file. **Dependencies:** none.
- **Acceptance:** 23:00 spend then 00:00:01 → allowance restored; 23:00 then 23:30 → **no** refill.
- **Pass / Fail:** pass = both assertions hold and the test fails if the reset is re-tied to a request timestamp.
- **Implementation:** complete. **Verification:** CI green on merge; runtime N/A (pure logic).
- **PRs:** #147, merged. **Unresolved:** none. **DoD:** met.

### F13-N3 — B13 settings subscription row
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **IMPLEMENTED — VERIFICATION REQUIRED**
- **Owner:** M3 for the row; M1 owns `SettingsView.swift`. **Objective:** Settings reaches subscription management.
- **Approved requirements:** `docs/03` B13 (current plan, renewal, Upgrade/Manage/Cancel, billing history).
- **Existing implementation:** `Features/Notifications/SettingsView.swift:76–82` → `ManageSubscriptionView(container:)`, labelled from `L10n.subscriptionTitle`, icon `creditcard`.
- **Remaining work:** none for the row — but B13's *full* spec (renewal date, billing-history link) is **not built**; only the row exists.
- **Figma:** part of `DARK_18_Settings_Main_Saleh_202300540` `85:365`.
- **Source / tests:** `SettingsView.swift`, `ManageSubscriptionView.swift`, `ManageSubscriptionViewModelTests`.
- **Dependencies:** none. **Acceptance:** the row is present, labelled and navigates.
- **Pass:** Settings → subscription → manage screen. **Fail:** a dead row.
- **Implementation:** row only — **renewal date and billing history absent**. **Verification:** CI green; **runtime NOT RUN**.
- **PRs:** none new. **Unresolved:** lane ownership for future edits.
- **DoD:** row verified at runtime; missing B13 elements tracked.

### F13-N4 — Simulated payment environment
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **DELIVERED — DEMO ONLY**
- **Owner:** M3. **Objective:** demonstrate the full payment flow with no provider contact.
- **Approved requirements:** `docs/09` D5 permits a sandbox; the demo environment is evidenced by the Figma vocabulary and `SimulatedTapGateway`.
- **Existing implementation:** `SimulatedTapGateway.swift`; `PaymentView`/`PaymentViewModel` drive it.
- **Remaining work:** none — **this must never be described as real payment**.
- **Figma:** `172`–`179` (demo vocabulary); `162`–`168` (Apple Pay simulation).
- **Source / tests:** `SimulatedTapGateway.swift`; `PaymentFlowViewModelTests`.
- **Dependencies:** none. **Acceptance:** the flow completes with zero network calls to a provider.
- **Pass:** demo pay → receipt. **Fail:** the demo path contacts Tap.
- **Implementation:** delivered. **Verification:** unit tests only; **runtime NOT RUN**.
- **PRs:** #30 adjacent. **Unresolved:** `D31`'s labelling rules — **not adopted**.
- **DoD:** a labelling review **only if** `D31` is adopted by Saleh.

### F13-N5 — BenefitPay redirect (L06)
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **PARTIAL**
- **Owner:** M3. **Objective:** hand off to BenefitPay in a browser and return with a result.
- **Approved requirements:** `docs/03` L06 (P1) — *"Web-redirect handoff state … 'You'll return to StudyForge automatically', cancel action, progress indicator."*
- **Existing implementation:** `PaymentRecord.PaymentMethod` **already declares `.benefitPay`** with the `b.circle` glyph and `requiresRedirect == true`; `URLLauncher.swift` exists.
- **Remaining work:** the redirect screen, return-with-result handling, and the three outcome states.
- **Figma:** `DARK_123_Payment_BenefitPay_Redirect…` `1888:385` plus `123a/b/c` `1888:416/441/464` — **all four have 0 reactions**; drawn but unwired.
- **Source / tests:** `Features/Subscription/PaymentView.swift`, `PaymentViewModel.swift`; new `BenefitPayFlowTests.swift`.
- **Dependencies:** **J-11.** **Acceptance:** a cancel returns to L04 with state intact.
- **Pass:** choose BenefitPay → redirect → return → outcome. **Fail:** the app cannot return; a cancel loses the order.
- **Implementation:** PARTIAL (model only). **Verification:** NOT RUN. **PRs:** none.
- **Unresolved:** **J-11.** **DoD:** all four states handled and demonstrable.

### F13-N6 — Restore purchases
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **PARTIAL**
- **Owner:** M3. **Objective:** re-obtain an existing entitlement on a new device or after reinstall.
- **Approved requirements:** `docs/03` L01 — *"restore purchases link"*.
- **Existing implementation:** `PaymentGateway.restoreEntitlements(uid:)` (`:148`) exists in the protocol and the gateways; **no view calls it**.
- **Remaining work:** the restore entry point on L01 plus the four states.
- **Figma:** `DARK_158/159/160/161_Restore_{Loading,Success,NoPurchases,Error}` `1781:134/162/185/206` — **all four 0 reactions**.
- **Source / tests:** `PaywallView.swift`, `PaywallViewModel.swift`; new `RestorePurchasesTests.swift`.
- **Dependencies:** none for the UI; **F13-N1 evidence** to prove restore works.
- **Acceptance:** four distinct states; no entitlement fabricated when none exists.
- **Pass:** no purchases → the `160` message, not an error. **Fail:** an empty restore shows success.
- **Implementation:** PARTIAL. **Verification:** NOT RUN. **PRs:** none.
- **Unresolved:** none. **DoD:** four states demonstrated.

### F13-N7 — Manage, cancel and trial states
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **PARTIAL**
- **Owner:** M3. **Objective:** manage an active subscription and cancel it with confirmation.
- **Approved requirements:** `docs/03` L10 (*renewal date, payment methods, cancel + retention dialog*); `Subscription.isEntitled` keeps access to period end.
- **Existing implementation:** `ManageSubscriptionView/ViewModel`; `174`/`176`/`177`/`178` **are wired**; `179` uses `SET_VARIABLE`.
- **Remaining work:** **L10 has no frame** (`127` does not exist) — the canonical spec must be reconciled to `174`/`177`/`178`. `178` draws **immediate downgrade**, which **contradicts** `isEntitled`.
- **Figma:** `174` `359:246`, `176` `359:344`, `177` `359:393`, `178` `359:451`.
- **Source / tests:** `ManageSubscriptionView.swift`, `ManageSubscriptionViewModel.swift`; `ManageSubscriptionViewModelTests`.
- **Dependencies:** **J-23.** **Acceptance:** cancel requires confirmation; access persists to period end.
- **Pass:** cancel → confirm → still entitled until period end. **Fail:** immediate loss of paid access.
- **Implementation:** PARTIAL. **Verification:** NOT RUN. **PRs:** none.
- **Unresolved:** **J-23**; the `docs/03` L10 row (separate approval).
- **DoD:** the deviation is either fixed in Figma or recorded in the design document.

### F13-N8 — Apple Pay simulated sheet
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **BLOCKED — DECISION**
- **Owner:** M3. **Objective:** *(if approved)* an Apple Pay sheet for the demo.
- **Approved requirements:** **none — no requirement text exists anywhere.**
- **Existing implementation:** only the `.applePay` enum case and `apple.logo` glyph.
- **Remaining work:** everything, once J-10 decides.
- **Figma:** `DARK_162_ApplePay_Payment_Sheet…` `1950:430` (carries `Sheet demo notice` and `DEMO · Continue to Face ID`), `163` Face-ID simulation `1950:458`, `164` verifying `1950:477`, `165` success `1950:502`, `166` failed `1950:525`, `167` cancelled `1950:548`, `168` pending `1950:571`. Only `162` is wired, via `CONDITIONAL`.
- **Source / tests:** would add a view and a gateway path. **Dependencies:** **J-10.**
- **Acceptance:** *(proposed)* never a real payment from a demo sheet.
- **Pass / Fail:** *(proposed)* demo sheet → simulated outcome. Fail = a real payment sheet appears.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** none.
- **Unresolved:** **J-10** — ship at all, and simulated or `PKPaymentAuthorizationController`.
- **DoD:** J-10 recorded first.

### F13-N9 — Demo labelling, cancellation-to-period-end, promo parity
- **Provenance:** **NEWLY IDENTIFIED** — from the **uncommitted** stash `D31`. · **Status:** **BLOCKED — DECISION**
- **Owner:** M3 proposes; Saleh decides. **Objective:** three rules — every demo surface states no real charge; cancellation never revokes before `periodEnd`; the displayed promo equals the charged price.
- **Approved requirements:** **NONE — `D31` was never committed.** Rule 2 is consistent with `isEntitled`; rule 3 is **not** currently true (`createCharge` ignores promo and charges list price).
- **Existing implementation:** `isEntitled` already implements rule 2 in the store; no demo labels exist; promo is display-only.
- **Remaining work:** the copy, the server promo fix (**M1's**), and the `178` correction.
- **Figma:** the `172`–`179` demo vocabulary; `178` for the deviation.
- **Source / tests:** `Features/Subscription/*`; backend `createCharge`. **Dependencies:** **J-18** (`D31` adoption).
- **Acceptance:** *(proposed)* no demo surface claims a real charge.
- **Pass / Fail:** *(proposed)* a grep finds a demo label on every payment surface; a promo test shows the charged price equals the displayed price.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** none.
- **Unresolved:** **J-18**; and who fixes promo server-side.
- **DoD:** **`D31` adopted by Saleh first** — this document does not adopt it.

---

**F13 register total: 10 items** — **0 historical task IDs** (`R25`/`Q14` are a risk and a question, not tasks) · 2 complete at code level · 1 sandbox-unverified · 1 demo-only · 4 partial · 2 blocked on decisions. **Plus 2 REJECTED (D29, D30) — excluded from every count.**

## 13. Pending owner decisions

| # | Question | Owner |
|---|---|---|
| **J-10** | Does Apple Pay ship? Simulated or real? | Saleh |
| **J-11** | BenefitPay: demo, sandbox, or out of scope? | Saleh |
| **J-18** | Which R25 option is current — the committed Option 2 or the stashed `D28` Option 1? Is `D31` adopted? | Saleh |
| **J-23** | Is `178`'s immediate downgrade a defect to fix, or a recorded deviation? | Saleh |
| — | **D29 Exam Boost and D30 Study-to-Unlock stay REJECTED.** No reinstatement, no code, no task. | — |

**None of these is recorded as decided. No D-number is assigned by this document.**