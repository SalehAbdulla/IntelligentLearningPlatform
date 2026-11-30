# F13 — Subscription, Payments & Entitlements

> **Owners:** **M3 Tasbeeh** (implementation) · **M5 Fatema** (primary tester) · **M4 Shahad** (secondary tester) — [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3, §7
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (L01–L10, B13) · **Figma map:** [doc 17](../17-FIGMA-FEATURE-MAP.md)
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only. **22 dark references are prepared locally** in [`docs/design/f13/`](../design/f13/) at 2× (780 × 1688) — **exported 2026, uncommitted at the time of writing**; the index is §2.2. **No archived-light reference exists for F13** — Light Mode is a **required later workstream**, not an exclusion.
> **Status:** 🟡 **Handover Prepared.** 34 frames exist; 9 canonical screens built; several states orphaned; two decisions block everything below R25.
>
> **Provenance warning.** **F13 has no historical formal task IDs.** `R25` and `Q14` are real register IDs (a risk and an open question), not task IDs. `F13-N1`…`F13-N9` are **newly proposed identifiers**. **D29 and D30 are REJECTED** and are excluded from all work counts.
>
> **GitHub Projects reconciliation: PENDING** — `read:project` was not obtained. Written from the repository register per the approved fallback.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §14.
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

### 5.1 Decision Package 03 — the Honest Paywall and one shared AI allowance

> **Approval status.** **PRELIMINARILY APPROVED by Tasbeeh.** Not team-approved, **not implemented**, **not
> tested**. `Q14` (Option 2) **is** team-approved; `R25` stays **formally open** until the Option 2 change is
> **implemented and verified** — a decision is not a fix. This section adds no numerical limit and removes
> none.
>
> **Status column.** `DIRECTION` · `TEAM-APPROVED, NOT IMPLEMENTED` · `REJECTED` · `PENDING VALUE` ·
> `PENDING POLICY`.

#### 5.2 The paywall itself

| ID | Rule | Status |
|---|---|---|
| **P03-P1** | **R25 Option 2 — the Honest Paywall.** Stop advertising the two limits the app does not enforce (`includedMaterials`, `includedGroupSpaces`). Keep selling what *is* metered (AI generations/day) and what *is* genuinely unlimited (on-device AI on every tier). | **PRELIMINARILY APPROVED** — `Q14` recorded as answered 28 Oct (doc 09 §3); **formal team approval not verified**; **not implemented** |
| **P03-P2** | **Preserve Free, Plus and Pro** and the **verified historical pricing**. Pricing is not re-derived from memory or adjusted to taste. | DIRECTION |
| **P03-P3** | **Do not invent or silently change any numerical AI limit.** The enforced value comes from `PaymentCatalogue`; if it is not there, the number is not known. | PENDING VALUE |
| **P03-P4** | **Do not advertise** a material-upload or group-space limit that is not enforced at the point of write. | DIRECTION |
| **P03-P5** | **Do not introduce new F02 or F08 restrictions** as part of paywall work. Capping materials or group spaces is Option 1 — a **separate, cross-lane** decision that is not approved here. | DIRECTION |
| **P03-P6** | **A subscription change never deletes user learning data.** Downgrade revokes entitlement; it does not destroy plans, cards, attempts or history. | DIRECTION |
| **P03-P7** | **Preserve existing catalogue fields and valid tests.** Extend the catalogue; do not rename a field a test asserts. | DIRECTION |
| **P03-P8** | **`D29` Exam Boost and `D30` Study-to-Unlock remain REJECTED** and must not re-enter a paywall row, an offer or a task title. | **REJECTED** |

#### 5.3 One shared AI allowance across F03 / F04 / F05 / F15

| ID | Rule | Status |
|---|---|---|
| **P03-A1** | **One allowance contract** for every AI-consuming feature. No feature keeps a private counter. | DIRECTION |
| **P03-A2** | **Reuse** `PaymentCatalogue`, `AICostGovernor` and `AIRouter` (verified present: `hasBudget`, `remaining`, `resetsAt`; `record` ignores `.onDevice`). Do not add a second governor. | DIRECTION |
| **P03-A3** | **Separate three things that are easy to conflate:** the **user's allowance**, the **provider's cost**, and the **platform budget**. Only the first is user-facing. | DIRECTION |
| **P03-A4** | **Reserve** allowance for **one eligible logical cloud generation** before the request. | DIRECTION |
| **P03-A5** | **Commit** usage on confirmed success. | DIRECTION |
| **P03-A6** | **Release** on confirmed failure. | DIRECTION |
| **P03-A7** | **Reconcile** an **uncertain** outcome (timeout, dropped response) — never leave a reservation dangling and never double-charge on retry. | DIRECTION |
| **P03-A8** | **Prevent duplicate deductions and concurrent overspending**: two simultaneous requests cannot both spend the last unit. | DIRECTION |
| **P03-A9** | **Never charge as a new cloud generation:** a local operation, saved-content access, a **cache hit**, or a **failed validation**. | DIRECTION |
| **P03-A10** | **Preserve existing usage across a plan change** (upgrade, downgrade, renewal, restore). | DIRECTION |
| **P03-A11** | **Admin overrides are separate** from user role, subscription plan and entitlement, are authorised and audited, and removing one restores the plan's allowance without erasing usage. | DIRECTION · contract C-10 |

#### 5.4 Lifecycle, environments and StoreKit — what may **not** be invented

| ID | Rule | Status |
|---|---|---|
| **P03-L1** | **Do not invent** proration, trial duration, eligibility or grace-period rules. If the provider or the brief does not state it, it is unknown. | PENDING POLICY |
| **P03-L2** | **Do not claim provider capabilities** the team has not verified. | PENDING POLICY |
| **P03-L3** | Lifecycle states are named and distinct: **cancellation · renewal · upgrade · downgrade · restoration · refund · revocation · trial · pending payment · reconciliation**. Each must be represented, not collapsed into "active". | DIRECTION |
| **P03-L4** | **Separate academic simulation, sandbox and production.** A simulated flow is never presented as a real payment. | DIRECTION |
| **P03-L5** | **No real payments are performed** in this project, and no unverified provider integration may be claimed. | DIRECTION |
| **P03-L6** | **StoreKit is the proposed production path for iOS digital subscriptions**, subject to a **current compliance re-check** (Guideline 3.1.1) that has **not** been performed. | PENDING POLICY |
| **P03-L7** | **Preserve** the existing gateways (`PaymentGateway`, `TapPaymentsGateway`, `SimulatedTapGateway`), the state handling, the management screens and the tests. | DIRECTION |

#### 5.5 Acceptance criteria — pass / fail

| # | **Pass** | **Fail** |
|---|---|---|
| C1 | The paywall shows **only** limits the app enforces; the two unenforced rows are gone | An unenforced materials or group-space limit is still advertised |
| C2 | A free-tier on-device generation consumes **nothing** | An on-device generation is deducted from the allowance |
| C3 | A cancelled cloud generation **releases** its reservation | The reservation is consumed by a cancelled request |
| C4 | Two concurrent requests cannot both spend the last unit | Both succeed and the allowance goes negative |
| C5 | A cache hit costs no allowance | A repeated identical request is charged twice |
| C6 | An upgrade preserves the day's usage count | Usage resets or doubles on a plan change |
| C7 | An admin override never changes role, plan or entitlement | An override is implemented by editing the plan |
| C8 | A downgrade leaves plans, cards, attempts and history intact | Data is deleted to "match" the new tier |
| C9 | The simulated gateway is visibly a simulation | A simulated success is presented as a real payment |
| C10 | `D29`/`D30` appear nowhere in the paywall | Either is offered again |

#### 5.6 Still pending — nothing here may be filled with a plausible number

| Pending | Blocks |
|---|---|
| The **enforced numeric AI limits** and whether `PaymentCatalogue` already carries them | P03-P3, any quota copy |
| Proration, trial duration, eligibility, grace period | P03-L1 |
| Provider retention / deletion capability | P03-L2 |
| StoreKit **compliance re-check** for the shipping app | P03-L6 |
| `J-10` payment-flow decision; `J-11` | paywall + Apple Pay references `163`–`168` |
| `R25` closure — requires **implementation and verification**, not another decision | P03-P1 |

**Existing implementation to reuse:** §3 lists what already exists; `PaymentCatalogue` is the only source of
a plan limit, `AICostGovernor` the only allowance authority, `AIRouter` the only routing point. **Do not add a
second counter, a second router or a second catalogue.**

**Cross-feature contracts touched:** `docs/21` **C-09** (F03/F04/F05/F15 ↔ F13 allowance) · **C-10**
(F12 ↔ F13 authorised overrides).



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

## 14. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F13`. Specifications: `docs/design/specifications/f13/`.

### 14.1 Verified references (29)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| L01 | `85:2709` | `DARK_118_Paywall_Plans_Tasbeeh_202305409` | `L01-paywall-plans-dark-85-2709.png` | `2f81eb37a7c6` | `DARK-118-Paywall-Plans-Tasbeeh-202305409__85-2709.json` | canonical | unchanged | C04 C08 |
| L03 | `85:2737` | `DARK_120_Checkout_OrderSummary_BHD_Tasbeeh_202305409` | `L03-checkout-order-summary-bhd-dark-85-2737.png` | `3848d5c4d50e` | `DARK-120-Checkout-OrderSummary-BHD-Tasbeeh-202305409__85-2737.json` | canonical | unchanged | — |
| L04 | `85:2764` | `DARK_121_Payment_Method_Select_Tasbeeh_202305409` | `L04-payment-method-select-dark-85-2764.png` | `af43a8096194` | `DARK-121-Payment-Method-Select-Tasbeeh-202305409__85-2764.json` | canonical | unchanged | — |
| L05 | `85:2794` | `DARK_122_Payment_Card_Entry_Tasbeeh_202305409` | `L05-payment-card-entry-dark-85-2794.png` | `7917dc7835c5` | `DARK-122-Payment-Card-Entry-Tasbeeh-202305409__85-2794.json` | canonical | unchanged | — |
| L07 | `85:2822` | `DARK_124_Payment_Processing_Tasbeeh_202305409` | `L07-payment-processing-dark-85-2822.png` | `2f13104484ae` | `DARK-124-Payment-Processing-Tasbeeh-202305409__85-2822.json` | canonical | unchanged | — |
| L08 | `85:2834` | `DARK_125_Payment_Success_Receipt_Tasbeeh_202305409` | `L08-payment-success-receipt-dark-85-2834.png` | `ed44ecb820ac` | `DARK-125-Payment-Success-Receipt-Tasbeeh-202305409__85-2834.json` | canonical | unchanged | — |
| L09 | `85:2862` | `DARK_126_Payment_Failed_Retry_Tasbeeh_202305409` | `L09-payment-failed-retry-dark-85-2862.png` | `f56377120704` | `DARK-126-Payment-Failed-Retry-Tasbeeh-202305409__85-2862.json` | canonical | unchanged | — |
| L15 | `359:211` | `DARK_173_Payment_Processing_Failed_Tasbeeh_202305409` | `L15-payment-processing-failed-dark-359-211.png` | `d51732b4a9c2` | `DARK-173-Payment-Processing-Failed-Tasbeeh-202305409__359-211.json` | supplementary | unchanged | — |
| L16 | `359:246` | `DARK_174_Subscription_Manage_Monthly_Tasbeeh_202305409` | `L16-subscription-manage-monthly-dark-359-246.png` | `017ab31458ab` | `DARK-174-Subscription-Manage-Monthly-Tasbeeh-202305409__359-246.json` | supplementary | unchanged | — |
| L18 | `359:344` | `DARK_176_Subscription_Manage_Trial_Tasbeeh_202305409` | `L18-subscription-manage-trial-dark-359-344.png` | `7523cb3ddc6f` | `DARK-176-Subscription-Manage-Trial-Tasbeeh-202305409__359-344.json` | supplementary | unchanged | — |
| L19 | `359:393` | `DARK_177_Subscription_Cancel_Confirm_Tasbeeh_202305409` | `L19-subscription-cancel-confirm-dark-359-393.png` | `6d699a59c08e` | `DARK-177-Subscription-Cancel-Confirm-Tasbeeh-202305409__359-393.json` | supplementary | unchanged | — |
| L20 | `359:451` | `DARK_178_Subscription_Cancelled_Tasbeeh_202305409` | `L20-subscription-cancelled-dark-359-451.png` | `e50c61679e83` | `DARK-178-Subscription-Cancelled-Tasbeeh-202305409__359-451.json` | supplementary | unchanged | — |
| L21 | `359:491` | `DARK_179_Checkout_Pro_Tasbeeh_202305409` | `L21-checkout-pro-dark-359-491.png` | `667937ac750d` | `DARK-179-Checkout-Pro-Tasbeeh-202305409__359-491.json` | supplementary | unchanged | — |
| L02 | `936:1682` | `DARK_119_Paywall_FeatureCompare_Tasbeeh_202305409` | `L02-paywall-feature-compare-dark-936-1682.png` | `322c09b4f0de` | `DARK-119-Paywall-FeatureCompare-Tasbeeh-202305409__936-1682.json` | canonical | unchanged | C04 C08 |
| R01 | `1781:134` | `DARK_158_Restore_Loading_Tasbeeh_202305409` | `R01-restore-loading-dark-1781-134.png` | `a0df9bf24e32` | `DARK-158-Restore-Loading-Tasbeeh-202305409__1781-134.json` | supplementary | unchanged | — |
| R02 | `1781:162` | `DARK_159_Restore_Success_Tasbeeh_202305409` | `R02-restore-success-dark-1781-162.png` | `3085846abfa2` | `DARK-159-Restore-Success-Tasbeeh-202305409__1781-162.json` | supplementary | unchanged | — |
| R03 | `1781:185` | `DARK_160_Restore_NoPurchases_Tasbeeh_202305409` | `R03-restore-no-purchases-dark-1781-185.png` | `9e0a00eaa2b0` | `DARK-160-Restore-NoPurchases-Tasbeeh-202305409__1781-185.json` | supplementary | unchanged | — |
| R04 | `1781:206` | `DARK_161_Restore_Error_Tasbeeh_202305409` | `R04-restore-error-dark-1781-206.png` | `1edc5a77d806` | `DARK-161-Restore-Error-Tasbeeh-202305409__1781-206.json` | supplementary | unchanged | — |
| L06 | `1888:385` | `DARK_123_Payment_BenefitPay_Redirect_Tasbeeh_202305409` | `L06-benefitpay-redirect-dark-1888-385.png` | `6662217a6d95` | `DARK-123-Payment-BenefitPay-Redirect-Tasbeeh-202305409__1888-385.json` | canonical | unchanged | — |
| B01 | `1888:416` | `DARK_123a_Payment_BenefitPay_Success_Tasbeeh_202305409` | `B01-benefitpay-success-dark-1888-416.png` | `aa483f45bd48` | `DARK-123a-Payment-BenefitPay-Success-Tasbeeh-202305409__1888-416.json` | supplementary | unchanged | — |
| B02 | `1888:441` | `DARK_123b_Payment_BenefitPay_Cancelled_Tasbeeh_202305409` | `B02-benefitpay-cancelled-dark-1888-441.png` | `998ab6968491` | `DARK-123b-Payment-BenefitPay-Cancelled-Tasbeeh-202305409__1888-441.json` | supplementary | unchanged | — |
| `123c` (state) | `1888:464` | `DARK_123c_Payment_BenefitPay_Pending_Tasbeeh_202305409` | `123c-payment-benefit-pay-pending-dark-1888-464.png` | `e8b15853b57f` | `DARK-123c-Payment-BenefitPay-Pending-Tasbeeh-202305409__1888-464.json` | supplementary | **new** | — |
| A01 | `1950:430` | `DARK_162_ApplePay_Payment_Sheet_Tasbeeh_202305409` | `A01-applepay-payment-sheet-dark-1950-430.png` | `731e8e5a4cf9` | `DARK-162-ApplePay-Payment-Sheet-Tasbeeh-202305409__1950-430.json` | supplementary | unchanged | — |
| `163` (state) | `1950:458` | `DARK_163_ApplePay_FaceID_Simulation_Tasbeeh_202305409` | `163-apple-pay-face-id-simulation-dark-1950-458.png` | `0111bf59ce10` | `DARK-163-ApplePay-FaceID-Simulation-Tasbeeh-202305409__1950-458.json` | supplementary | **new** | — |
| `164` (state) | `1950:477` | `DARK_164_ApplePay_Verifying_Payment_Tasbeeh_202305409` | `164-apple-pay-verifying-payment-dark-1950-477.png` | `9a6748dd0872` | `DARK-164-ApplePay-Verifying-Payment-Tasbeeh-202305409__1950-477.json` | supplementary | **new** | — |
| `165` (state) | `1950:502` | `DARK_165_ApplePay_Payment_Success_Tasbeeh_202305409` | `165-apple-pay-payment-success-dark-1950-502.png` | `39c340443b7f` | `DARK-165-ApplePay-Payment-Success-Tasbeeh-202305409__1950-502.json` | supplementary | **new** | — |
| `166` (state) | `1950:525` | `DARK_166_ApplePay_Payment_Failed_Tasbeeh_202305409` | `166-apple-pay-payment-failed-dark-1950-525.png` | `6d208baa32fb` | `DARK-166-ApplePay-Payment-Failed-Tasbeeh-202305409__1950-525.json` | supplementary | **new** | — |
| `167` (state) | `1950:548` | `DARK_167_ApplePay_Payment_Cancelled_Tasbeeh_202305409` | `167-apple-pay-payment-cancelled-dark-1950-548.png` | `145928a3103c` | `DARK-167-ApplePay-Payment-Cancelled-Tasbeeh-202305409__1950-548.json` | supplementary | **new** | — |
| `168` (state) | `1950:571` | `DARK_168_ApplePay_Payment_Pending_Tasbeeh_202305409` | `168-apple-pay-payment-pending-dark-1950-571.png` | `6a919344191b` | `DARK-168-ApplePay-Payment-Pending-Tasbeeh-202305409__1950-571.json` | supplementary | **new** | — |

All 29 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 14.2 What changed against the previous design

Seven references are new: BenefitPay pending (`123c`) and the six Apple Pay simulation states (`163`–`168`). The 22 published payment frames are unchanged. **Both groups are blocked on the undecided payment flow (J-10) and are not approved behaviour.**

Newly published here: `123c` (1888:464) · `163` (1950:458) · `164` (1950:477) · `165` (1950:502) · `166` (1950:525) · `167` (1950:548) · `168` (1950:571).

### 14.3 Task continuation (no new task ids)

The task ids already used in this handover are **unchanged** — 9 found: `F13-N1`, `F13-N2`, `F13-N3`, `F13-N4`, `F13-N5`, `F13-N6`, `F13-N7`, `F13-N8`, `F13-N9`. This sync adds **no** new id, subtask or part.

Where §14.5 adds a state, extend **the task that already owns that screen** rather than opening a new
one: the screen listed in the group label is the anchor, and the existing task for that screen keeps its id, its
acceptance line and its commit scope.

### 14.4 Implementation guidance (SwiftUI)

- Do not implement 123c or 163–168 until J-10 is decided. The paywall rows are a separate open question: the frames still advertise Exam Boost / Study-to-Unlock, which are rejected (C08).
- **Preserve:** L01–L09 and the restore states. `PaymentCatalogue` is authoritative for entitlement values.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 14.5 States, navigation and validation

- **Apple Pay simulation (163–168) and BenefitPay pending (123c)** — Simulated Face ID, verifying, success, failure, cancellation and pending outcomes.

### 14.6 Acceptance scenarios for the newly published frames

| # | Pass | Fail |
|---|---|---|
| 1 | Nothing to pass yet — the flow is undecided (J-10). If approved, each outcome must map to a gateway result, never to a client-invented success. | Any of these states is wired to a real payment result, or success appears without a verified response. |


### 14.7 Unresolved and flagged

- C04 — R25: the design advertises limits the app does not enforce; Q14 answered "stop advertising".
- C08 — the paywall frames still advertise the rejected D29/D30 concepts.
- J-10 — payment flow undecided, so 123c and 163–168 are not implementation scope.
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

<!-- RECON-2026-11-29 -->
## 15. Sprint reconciliation — 2026-11-29 (18 points)

*Reconciled from repository evidence — manifest, specifications, Swift sources, git history. Not runtime-verified;
Figma simulation is not implementation evidence.*

1. **Requirements and approved decisions.** §4 stands unchanged. No item reconciled below depends on an unresolved
   decision (`docs/20-DECISION-REGISTER.md` §11 `U1–U10`); the design of every reference below already exists, so the
   work can start now. Implementing a `U` item's outcome without a recorded decision is out of scope.
2. **Authoritative ownership.** §3 stands unchanged and is the only authority. `docs/22-OWNERSHIP-CHANGE-PROPOSAL.md`
   is **not in force** and grants nobody anything.
3. **Tasks, subtasks and parts.** Existing official identifiers are preserved exactly; nothing is renumbered. The 151
   ids in `docs/23-TASK-ID-REGISTER.md` are **preserved as proposals — not activated, approved or authoritative** — do not cite them as tasks.
4. **Existing implementation and history.** **26 files indexed** · **0** self-declared `TODO`/`FIXME` markers · **26 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 29 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 29 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `—` | `1888:464` | supplementary / unclassified | PENDING_REVIEW | `123c-payment-benefit-pay-pending-dark-1888-464.png` | `DARK-123c-Payment-BenefitPay-Pending-Tasbeeh-202305409__1888-464.json` |
| `—` | `1950:458` | supplementary / unclassified | PENDING_REVIEW | `163-apple-pay-face-id-simulation-dark-1950-458.png` | `DARK-163-ApplePay-FaceID-Simulation-Tasbeeh-202305409__1950-458.json` |
| `—` | `1950:477` | supplementary / unclassified | PENDING_REVIEW | `164-apple-pay-verifying-payment-dark-1950-477.png` | `DARK-164-ApplePay-Verifying-Payment-Tasbeeh-202305409__1950-477.json` |
| `—` | `1950:502` | supplementary / unclassified | PENDING_REVIEW | `165-apple-pay-payment-success-dark-1950-502.png` | `DARK-165-ApplePay-Payment-Success-Tasbeeh-202305409__1950-502.json` |
| `—` | `1950:525` | supplementary / unclassified | PENDING_REVIEW | `166-apple-pay-payment-failed-dark-1950-525.png` | `DARK-166-ApplePay-Payment-Failed-Tasbeeh-202305409__1950-525.json` |
| `—` | `1950:548` | supplementary / unclassified | PENDING_REVIEW | `167-apple-pay-payment-cancelled-dark-1950-548.png` | `DARK-167-ApplePay-Payment-Cancelled-Tasbeeh-202305409__1950-548.json` |
| `—` | `1950:571` | supplementary / unclassified | PENDING_REVIEW | `168-apple-pay-payment-pending-dark-1950-571.png` | `DARK-168-ApplePay-Payment-Pending-Tasbeeh-202305409__1950-571.json` |
| `A01` | `1950:430` | supplementary / unclassified | APPROVED_REFERENCE | `A01-applepay-payment-sheet-dark-1950-430.png` | `DARK-162-ApplePay-Payment-Sheet-Tasbeeh-202305409__1950-430.json` |
| `B01` | `1888:416` | supplementary / unclassified | APPROVED_REFERENCE | `B01-benefitpay-success-dark-1888-416.png` | `DARK-123a-Payment-BenefitPay-Success-Tasbeeh-202305409__1888-416.json` |
| `B02` | `1888:441` | supplementary / unclassified | APPROVED_REFERENCE | `B02-benefitpay-cancelled-dark-1888-441.png` | `DARK-123b-Payment-BenefitPay-Cancelled-Tasbeeh-202305409__1888-441.json` |
| `L01` | `85:2709` | canonical / unclassified | APPROVED_REFERENCE | `L01-paywall-plans-dark-85-2709.png` | `DARK-118-Paywall-Plans-Tasbeeh-202305409__85-2709.json` |
| `L02` | `936:1682` | canonical / unclassified | APPROVED_REFERENCE | `L02-paywall-feature-compare-dark-936-1682.png` | `DARK-119-Paywall-FeatureCompare-Tasbeeh-202305409__936-1682.json` |
| `L03` | `85:2737` | canonical / unclassified | APPROVED_REFERENCE | `L03-checkout-order-summary-bhd-dark-85-2737.png` | `DARK-120-Checkout-OrderSummary-BHD-Tasbeeh-202305409__85-2737.json` |
| `L04` | `85:2764` | canonical / unclassified | APPROVED_REFERENCE | `L04-payment-method-select-dark-85-2764.png` | `DARK-121-Payment-Method-Select-Tasbeeh-202305409__85-2764.json` |
| `L05` | `85:2794` | canonical / unclassified | APPROVED_REFERENCE | `L05-payment-card-entry-dark-85-2794.png` | `DARK-122-Payment-Card-Entry-Tasbeeh-202305409__85-2794.json` |
| `L06` | `1888:385` | canonical / unclassified | APPROVED_REFERENCE | `L06-benefitpay-redirect-dark-1888-385.png` | `DARK-123-Payment-BenefitPay-Redirect-Tasbeeh-202305409__1888-385.json` |
| `L07` | `85:2822` | canonical / unclassified | APPROVED_REFERENCE | `L07-payment-processing-dark-85-2822.png` | `DARK-124-Payment-Processing-Tasbeeh-202305409__85-2822.json` |
| `L08` | `85:2834` | canonical / unclassified | APPROVED_REFERENCE | `L08-payment-success-receipt-dark-85-2834.png` | `DARK-125-Payment-Success-Receipt-Tasbeeh-202305409__85-2834.json` |
| `L09` | `85:2862` | canonical / unclassified | APPROVED_REFERENCE | `L09-payment-failed-retry-dark-85-2862.png` | `DARK-126-Payment-Failed-Retry-Tasbeeh-202305409__85-2862.json` |
| `L15` | `359:211` | supplementary / unclassified | APPROVED_REFERENCE | `L15-payment-processing-failed-dark-359-211.png` | `DARK-173-Payment-Processing-Failed-Tasbeeh-202305409__359-211.json` |
| `L16` | `359:246` | supplementary / unclassified | APPROVED_REFERENCE | `L16-subscription-manage-monthly-dark-359-246.png` | `DARK-174-Subscription-Manage-Monthly-Tasbeeh-202305409__359-246.json` |
| `L18` | `359:344` | supplementary / unclassified | APPROVED_REFERENCE | `L18-subscription-manage-trial-dark-359-344.png` | `DARK-176-Subscription-Manage-Trial-Tasbeeh-202305409__359-344.json` |
| `L19` | `359:393` | supplementary / unclassified | APPROVED_REFERENCE | `L19-subscription-cancel-confirm-dark-359-393.png` | `DARK-177-Subscription-Cancel-Confirm-Tasbeeh-202305409__359-393.json` |
| `L20` | `359:451` | supplementary / unclassified | APPROVED_REFERENCE | `L20-subscription-cancelled-dark-359-451.png` | `DARK-178-Subscription-Cancelled-Tasbeeh-202305409__359-451.json` |
| `L21` | `359:491` | supplementary / unclassified | APPROVED_REFERENCE | `L21-checkout-pro-dark-359-491.png` | `DARK-179-Checkout-Pro-Tasbeeh-202305409__359-491.json` |
| `R01` | `1781:134` | supplementary / unclassified | APPROVED_REFERENCE | `R01-restore-loading-dark-1781-134.png` | `DARK-158-Restore-Loading-Tasbeeh-202305409__1781-134.json` |
| `R02` | `1781:162` | supplementary / unclassified | APPROVED_REFERENCE | `R02-restore-success-dark-1781-162.png` | `DARK-159-Restore-Success-Tasbeeh-202305409__1781-162.json` |
| `R03` | `1781:185` | supplementary / unclassified | APPROVED_REFERENCE | `R03-restore-no-purchases-dark-1781-185.png` | `DARK-160-Restore-NoPurchases-Tasbeeh-202305409__1781-185.json` |
| `R04` | `1781:206` | supplementary / unclassified | APPROVED_REFERENCE | `R04-restore-error-dark-1781-206.png` | `DARK-161-Restore-Error-Tasbeeh-202305409__1781-206.json` |

7. **PNG and JSON specifications.** Every `darkPng` and `specification` above exists, and its SHA-256 is recorded in
   the manifest and re-verified after this edit (0 missing, 0 mismatched).
8. **Business rules.** §5 stands unchanged. The reconciled frames add *presentation* of states already governed by
   those rules; no new rule is inferred from a picture.
9. **Validation and authorization.** Unchanged. Where a state exists only in a supplementary frame, authority still
   comes from the rule and the server, never from the mock.
10. **Cross-feature dependencies.** `docs/21-CROSS-FEATURE-CONTRACTS.md` `C-01…C-13`; screen-id collisions
    (`C09`) mean a screen id is only meaningful together with its feature id.
11. **Required implementation changes.** Reuse the files below — **do not recreate working code**. Files marked
    `COMPLETE` carry an unfinished marker (`TODO`/`FIXME`/`fatalError`/placeholder) and are the real work queue;
    files marked `REUSE` need verification and tests only.

    Unfinished today: `CheckoutView.swift`, `CheckoutViewModel.swift`.
12. **Pass/fail scenarios.** Fail unless: the built screen matches its specification's `fingerprint` for text,
    layout, visibility and reactions; every documented state is reachable; every reaction lands on a real
    destination; authorization is enforced server-side as well as in the view. Pass = those hold and a test exists.
13. **Pending decisions.** None blocking the above. Items that would change *scope* are `U1–U10`; do not pre-empt.
14. **Definition of Done.** Screens implemented to spec · unfinished markers removed · tests added for each state ·
    no new business rule invented · design references cited by node id · ownership and task ids unchanged.
15. **December 5 deliverables.** The screens in point 6 that this feature owns, their states, and passing tests;
    everything in point 16 stays out of the sprint.
16. **Later work.** Re-extraction/hash diff of frames not re-verified in this pass, manual Present-Mode testing, and
    any feature work blocked on `U1–U10`.
17. **Evidence.** `docs/design/DESIGN-MANIFEST.json` (262 refs), `docs/design/specifications/**`, `git log`,
    `docs/design/_fresh/recon-audit.json` (audit result), `docs/SWIFT-FILE-MAPPING.md` (full file-level table).
18. **Status.** *Reconciled — documentation and design evidence only. No runtime claim, no authorization claim.*

## §19 Package 4 readiness (2026-11-29)

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F13**: **29** reference entries (**9** canonical, **0** design-only), **7** still `PENDING_REVIEW`, **2** flagged by a manifest conflict, **26** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F13's indexed files; F13's status comes from the §12 register's own status column (two `BLOCKED — DECISION`, one `IMPLEMENTED — SANDBOX UNVERIFIED`, one `COMPLETE — test + CI`, one `DELIVERED — DEMO ONLY`, three `PARTIAL`). Owner and pending decisions are in the readiness document §1 and §4.

## 15. Requirement-level verification of the 10-item register (2026-11-30)

**No code was changed; no price, allowance, tax rule or provider capability is invented here.** The numeric limits stay
**`U3` — open**. **Runtime `NOT RUN`.**

### `R25` / `Q14` — paywall honesty · **BLOCKED-DECISION, and confirmed unimplemented**
- **Decision record:** `docs/09` §3 Q14 *"DECIDED 28 Oct 2026 — Option 2"*, with `docs/20` §11 `U1` recording that the
  evidence is a **doc-09 record, not a team minute** — so the *direction* is preliminarily approved and the **formal**
  approval is unverified. `U1` also names the owner (M3 + team) and the block (paywall rows; Apple Pay refs 163–168).
- **Implementation status, verified in code:** the four lines are **still present** —
  `Features/Subscription/PaymentViewModel.swift:157–158` (`materials`, `groups` rows) and
  `Features/Subscription/PlanCompareView.swift:45–46` (`featureRow(...)`), reading
  `PaymentCatalogue.swift:124,133` (`includedMaterials`, `includedGroupSpaces`).
- **Therefore:** *decided, not approved as a team decision, not implemented*. The Option-2 change is 4 lines + 1 test;
  Option 1 would cross into `Features/Library` (M1) and `Features/Groups` (M4) and is **not** M3's to write.
- **Pass (Option 2):** `grep 'includedMaterials|includedGroupSpaces' Features/` returns nothing; the AI-allowance row
  **remains**; `PaymentCatalogue` values **unchanged**; `PaymentCatalogueTests` green. **Fail:** a catalogue value
  changes, or the allowance row disappears.

### The shared AI allowance — **PARTIAL, and the concurrency rule is not met by the current shape**
- **Code:** `Core/AI/AICostGovernor.swift` — `hasBudget` (`:61`), `remaining` (`:66`), `record(tier:task:)` (`:78`,
  which **ignores `.onDevice`**), `seed(usedToday:)` (`:85`), `resetIfNeeded()` (`:90`, calendar-day), `cacheKey`,
  `estimatedCostMicros`. `Core/AI/AIRouter.swift` checks `!governor.hasBudget` (`:102`, `:172`) and **records only after
  the call succeeds** (`:180`).
- **What that satisfies:** a **local (on-device) generation costs nothing** (`P04-A2`, verified in code); a **failed**
  cloud call is not charged (record is post-success); the refusal has `resetsAt` to name (C-09).
- **What it does not satisfy — read this before touching quota:** there is **no `reserve` / `commit` / `release` /
  `reconcile`**, so the check-then-record shape cannot stop **two concurrent requests both spending the last unit**.
  C-09's binding rules list exactly that. Adding reservation is **`T-F13`-adjacent work on M3's own lane**, but it
  changes the shared seam F03/F04/F05/F15 consume — raise it before implementing (`P04-A1`, `FC-09`).
- **Never** charge a cache hit, a saved-content read or a failed validation as a new generation (C-09); `cacheKey`
  exists for that distinction.

### Sandbox payment path — **IMPLEMENTED-UNVERIFIED (`F13-N1`)**
`Core/Payments/SimulatedTapGateway.swift` — injected decline returns a typed `PaymentFailureReason` and **writes no
entitlement** (`:72–76`), records a failed attempt for an honest history, `forceFailure(_:)` (`:123`) drives L09, and
`restoreEntitlements(uid:)` (`:116`) exists. `TapPaymentsGateway`/`ChargeCaller` are the real-sandbox path; the
**webhook delivery, charge creation and function invocation are `NOT RUN`** — never call this "fully verified".

### StoreKit behind the same protocol — **IMPLEMENTED-UNVERIFIED**
`actor StoreKitGateway: PaymentGateway` (`:24`), with `LiveStoreKitStore`/`StoreKitPurchasing` and
`StoreKitCatalogue`; `AppContainer` picks the gateway. *(D5, R7.)* The StoreKit **compliance re-check** and product
identifiers remain **open** — do not invent identifiers.

### Restore, cancel and manage — **IMPLEMENTED-UNVERIFIED**
`ManageSubscriptionViewModel` (4), `CheckoutViewModel` (3), `PaymentViewModel` (7), `PaywallViewModel` (8),
`PlanCompareView` (3). `SubscriptionStore` (5) + File/Firestore/InMemory implementations. **Rule:** a plan change must
**not delete learning data** and must **preserve the day's usage** (C-09) — verify against the store before changing it.

### Rejected scope, unchanged
**`D29` Exam Boost** and **`D30` Study-to-Unlock** stay **REJECTED**; their 5 frames are excluded in the manifest. The
`Apple Pay` references (`163`–`168`, `A01`, `B01`, `B02`, `123c`) are tied to those concepts in part — remove a claim
only as a **correction**, never as a new decision.

**Not inspected:** `FirestoreSubscriptionStore`, `ChargeCaller`, `backend/` function bodies, `PromoCode` semantics.
`FileSubscriptionStore`/`InMemorySubscriptionStore` beyond their protocols.
