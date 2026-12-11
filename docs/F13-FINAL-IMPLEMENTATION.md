# F13 final implementation decisions

Tasbeeh confirmed team approval for the following scope.

- F03 returns to Summary after a successful entitlement refresh. Preserve the inputs and require the student to select Generate.
- U3 shares Free 15/day, Plus 100/day, and Pro unlimited plan allowance across F03, F04, F05, and F15. Apply abuse protection separately. On-device, cached, and saved-content operations are exempt.
- J-10 permits clearly labelled Apple Pay simulation only. PassKit is outside delivery scope.
- J-11 approves labelled BenefitPay simulation for academic delivery. Tap sandbox verification is optional future provider work. KNET remains decodable for historical receipts.
- C-09 charges confirmed cloud success, releases trusted confirmed failure, and reconciles uncertain outcomes.
- C-10 supports admin-configurable plan limits and authorized, audited per-user overrides. Changing or removing a limit preserves recorded usage.
- Payment, management, restore, and AI resolve entitlement for the same signed-in account. Staging shares its Firestore subscription store with the Tap gateway.

## Academic payment acceptance

Use the Development academic demo. For Card, BenefitPay, and Apple Pay, verify visible simulation labels and exercise success, failure, cancellation and pending. Only success grants the demo entitlement and writes a receipt. Done returns to the feature that opened checkout. Failure, cancellation and pending leave entitlement and billing history unchanged. Repeat Done and confirm there is one receipt. Verify that the demo gateway cannot be selected in staging or production.

No merchant credentials, provider calls, or real payments are required. Existing Tap and StoreKit integrations are reserved for separately approved provider work.

## Implementation and sprint evidence

This increment keeps the original recovery changes in the existing F13 worktree. Its separate incremental diff identifies the work for individual review and attribution. Payment selection excludes historical KNET receipts. The academic path uses labelled simulations for Card, BenefitPay and Apple Pay. The separate Tap integration still requires a sandbox secret if enabled for future provider work.

The entitlement and quota work shares the staging subscription store, checks the signed-in account before continuing, and adds server-authorized quota policy changes with an audit entry in the same transaction. Quota policy edits do not write to usage counters. F03 continuation is present in this worktree and still needs cross-branch integration review. F12 still needs the admin UI connected to the audited quota operations. StoreKit restore still needs verified account binding before product sign-off.

## D7 proposal for approval

Keep on-device execution and existing payment processing as they are. For cloud generation, propose an authenticated backend that reserves allowance by account and operation ID, invokes the provider, and records the provider outcome before settlement. Repeated requests for the same operation return its recorded state. Commit confirmed success, release confirmed failure, and keep uncertain operations pending for reconciliation. Reconcile from a trusted provider receipt or status; cases without definitive evidence remain unresolved under an agreed timeout and support policy. Reuse the existing quota ledger and preserve its anti-abuse bounds. Review data retention, cost, and concurrency before approving a trial.

This proposal adds no backend execution or deployment. The existing callable cannot verify a client-reported provider outcome. Coordination with Mohammed is needed for F03 and with Shahad for F12 authorization and audit integration. Keep F06/F07 files out of the change. Credit earlier implementation in Git and record this increment and actual verification in the sprint evidence after review.

## Verification recorded for this increment

- Backend Functions compiled and passed 59 unit tests on Windows with Node 24. The Functions package declares Node 22.
- Firestore and Storage passed 71 local emulator tests, including denial of direct quota-policy writes.
- The changed Swift sources passed Windows parsing. Xcode build, Swift unit tests, and Mac and device scenarios remain pending.
- No provider transaction, deployment, or payment was initiated.

## Cloud authorisation capability (11 December 2026)

A governor with no ledger — the preview and unit-test configuration — was treated exactly
like a development file ledger, because the router's gate tested the concrete ledger type
(`ledger is FirestoreAIUsageLedger`). That made a real `GeminiCloudProvider` unreachable
whenever the governor carried no ledger, which is how a good Simulator scenario with the real
engine started reporting `.quotaUnavailable` instead of choosing tier 1.

`AICostGovernor.authorisesCloudGeneration` now states the rule once — `ledger == nil ||
usesServerQuota` — and both routing checks (`AIRouter.decide`, `AIRouter.execute`) use it.

The matrix below is about the **AI usage ledger** only. It does not describe where a
subscription is persisted: `.staging` uses `FirestoreSubscriptionStore`, while `.dev` and
`.prod` use `FileSubscriptionStore`, so a Release build's entitlement is the StoreKit-verified
transaction plus a local mirror rather than a Firestore record.

| Configuration | Ledger | Cloud allowed | Why |
|---|---|---|---|
| Staging, production | `FirestoreAIUsageLedger` | yes | a server transaction is atomic across devices |
| Development (every Debug build) | `FileAIUsageLedger` | **no** | a device file cannot answer another device, so the allowance is unreadable rather than invented |
| Previews, unit tests | none | yes | the session counter is the whole truth, and `reserve` still refuses an overdraft |
| Release | `AppContainer.live` always supplies a ledger | n/a | the `-seedDemo`, `-seedProfileSetup` and `-seedUnverifiedSession` construction branches are `#if DEBUG` only, so they are absent from a Release build; `AppContainer.previewing()` is compiled in Release but fabricates a mock session and is reachable only from `#Preview` |

`usesServerQuota` is unchanged and still governs the DEBUG `-F13DemoAI` mock swap and the
"hold the reservation unresolved" behaviour on a server-ledger failure, so error
reconciliation is untouched. Commits: `53ac1580` (the capability) and `4b4da30f` (the two
gate call sites), both one file each.

New coverage in `StudyForgeTests/AIRouterTests.swift`, suite **AI router — cloud authorisation
(F13)**: no ledger chooses the cloud tier; a file ledger refuses it with `.quotaUnavailable`;
and a stand-in provider is not gated, so the demo build keeps working under a strict ledger.
The server-authoritative half cannot be constructed in a unit test because `FirestoreAIUsageLedger`
builds a Firestore handle at init; it remains covered by the emulator suite and the backend tests.

## What the server actually owns (re-verified 11 December 2026)

`createCharge` takes a plan id, a term and a method — never an amount — resolves the price from
its own table, refuses a non-sandbox key, and enforces the idempotency key itself (a live charge
blocks a second one; a declined one stays retryable). `tapWebhook` verifies `X-Tap-Signature`
as HMAC-SHA256 with a timing-safe compare, accepts only `captured`, re-checks the amount and
currency against the same table, and writes the payment, the subscription, the audit entry and
the `plan` custom claim in one transaction. `refundCharge` is admin-only by custom claim and
moves the money and the access together. The client never grants access: `TapPaymentsGateway`
polls the store for the entitlement and receipt the webhook wrote, and a timeout returns
`.pending` rather than success.

**Not implemented, and not claimed:** email receipts and resend (no mail path exists), automatic
renewal, provider-side cancellation UX, and the material/group-space limits — `includedMaterials`
and `includedGroupSpaces` have **no consumer**, so those paid benefits are still display-only.

## Verification performed for this increment

- Cloud Functions: `npm test` → **59 passed, 0 failed** (local Node 24.18.0; the package declares 22),
  including the app/server parity suite for prices, VAT, currency and the refunded status.
- Rules and the C-10 emulator suite: 71 and 1 passed on 10 December, unchanged since.
- Repository checks: localisation references 939 keys over 338 files, string catalogue 939 keys,
  21 colour tokens — all pass.
- Swift: changed sources and the new test file parse on Windows. **Build and test execution still
  need Xcode**, and Fatema remains the named tester for F13, so the Mac pass and its log are hers.

## Outstanding owner handoffs

| Item | Owner | Why it is theirs |
|---|---|---|
| Wire `AIAdminViewModel.save()` to the audited `setAIQuotaLimit` callable | Shahad (F12) | the admin surface is F12's; today the override is local-only |
| Apply the locked-feature completion context in `SummaryQuotaView` | Mohammed (F03) | the F03 view and its `leaveQuota()` API are his; handoff parked in `stash@{0}` |
| Enforce `includedMaterials` / `includedGroupSpaces` | Saleh (F02) and Shahad (F08/F09) | the limits are F13's definitions, but the stores that would enforce them are theirs |
| Receipt email and resend | Saleh (M1) / product | needs a mail path, a template and a retention decision |

## Lecturer demonstration (Development build, no credentials)

Paywall from Home → Subscription, or Settings → Subscription; compare plans; choose Plus; checkout
shows subtotal, VAT and total; choose Card, BenefitPay or Apple Pay and exercise a confirmed,
failed, cancelled and pending outcome. Only a confirmed outcome grants the entitlement and writes
one receipt; Done returns to where checkout started; repeating Done adds no second receipt.
KNET appears only on a historical receipt row. No merchant credentials, provider call or real
money is involved — every method is labelled as a simulation.

## Accessibility in the payment sheets (11 December 2026)

The customer-facing payment screen was already doing the structural work: `PaymentView` combines
each method row into one element and adds the `isSelected` trait, hides the decorative glyphs,
combines the processing block, and documents the contrast ratio it rejected. Typography uses
semantic text styles (`Font.system(.body)` and friends), so Dynamic Type scales.

Two gaps were real and are now closed, both inside the three simulated-method sheets:

- The three sheet titles are headings (`.accessibilityAddTraits(.isHeader)`), so the rotor can
  jump to them instead of reading a title that sounds like body text.
- The Apple Pay sheet is a two-step flow: tapping "Confirm with Face ID" replaces the entry step,
  which strands VoiceOver focus on a control that no longer exists. Focus now moves to the confirm
  action through `@AccessibilityFocusState`.
- Each simulated sheet's primary action carries a hint drawn from the existing
  `subscription.demoNotice` copy ("Simulated payment. No money will be charged."), so the row is not
  a bare "Pay" that sounds like a real charge. No new key was added, and the hint never repeats the
  button's own label.
- The payment phases are announced: `PaymentViewModel.phaseAnnouncement` derives the spoken line from
  the catalogue for pending, cancelled, receipt and decline, and `PaymentView` posts it with
  `AccessibilityNotification.Announcement` on change. Choosing and processing stay silent — narrating
  a spinner interrupts the tap that caused it.
- The payment-methods and billing-history section titles on L10 are headings too.

**Still open, and deliberately not guessed at:** `BHD 1.900` is read as a currency code plus digits
rather than a spoken price. That needs a product decision on the spoken form and a VoiceOver pass to
judge it; neither can be measured on Windows. A spoken-price helper in `MoneyText` is the obvious
next step once someone can hear the current output. Nothing in this section has been heard on a
device yet — the announcement timing, the hint wording and the focus move all still need a real
VoiceOver session.

