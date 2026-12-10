# F13 pre-commit closure

Base: `aca22b5985a4941f6811c89f6efd16559c324d9f` on `feat/F13-method-flows`. The folder contains review material only. Full diff means HEAD to the current F13 source and documentation working tree, including untracked source and tests. Incremental means the working tree at the start of pre-commit closure to the current files. Both exclude this evidence folder to avoid recursive patches. Mohammed's integration patch targets his branch separately.

## Verification

| Check | Actual result |
|---|---|
| Node 22.24.0 Functions compile and tests | 59 passed, 0 failed. |
| Node 22 Firestore and Storage rules | 71 passed, 0 failed. Local demo project with isolated ports. The Storage runtime emitted a Java diagnostic during shutdown after the suite exited successfully. |
| Node 22 C-10 integration | 1 passed against a local Firestore emulator. Calls the exported callable handlers with explicit auth contexts. Checks signed-out and student denial, invalid input, plan scope, individual override, account isolation, audit contents, removal and preserved usage. It does not exercise Firebase HTTP token validation or inject a Firestore transaction failure. |
| Working-tree localization | 939 declarations, 335 tracked Swift files checked by the repository tool. The English catalogue passed with 939 keys. |
| Swift | Changed sources and tests parsed on Windows. Xcode build, Swift test execution and StoreKit sandbox verification are pending. |

## Approved scope and outstanding decisions

| Area | Closure evidence and remaining work |
|---|---|
| Academic payment delivery | Card, BenefitPay (J-11) and Apple Pay are labelled simulations with success, failure, cancellation and pending controls. Only success grants the demo entitlement and receipt. Done returns to the origin. Targeted Swift parsing passed. Mac UI and unit-test verification remain pending. |
| Provider isolation | Tap sandbox verification and merchant credentials are outside current academic acceptance. Provider code stays available for future approved work. Staging and production reject simulator injection. |
| Trial and one-time passes | D29 Exam Boost and D30 Study-to-Unlock remain rejected in the later decision register. The old documentation stash is historical. It must not be applied as active scope. |
| Promo | Demo calculation remains local. Provider checkout now refuses demo promo orders before making a provider call. Server-side validation, charged-price parity and provider-specific offers require an agreed product rule before activation. |
| Cancellation | The simulator supports confirmed cancel-at-period-end. StoreKit and Tap renewal management and external cancellation UX need provider verification. Continue reading access through the paid end date. |
| Provider precedence | Dev simulation, staging Tap, and production StoreKit are selected explicitly. StoreKit uses only verified transactions with a token for the current account. There is no approved migration or precedence policy for tokenless legacy StoreKit or concurrent provider access. Keep legacy records and defer any rebind, merge or transfer. Confirm the token derivation contract before release. |
| Recovery | The academic simulator exercises all four outcomes without invoking provider integrations. Tap concurrency and provider recovery, and StoreKit transaction listening and verification, remain future release work. |
| C-10 | Server policy and audit update in one transaction without touching usage. Shahad still needs to wire the F12 UI to the callable and verify the real authenticated route. |
| F03 | The F13 base retains its current view-model API. The companion patch preserves Mohammed's latest view and uses his `leaveQuota()` API on successful refresh only. Review it with Mohammed before applying on his branch. |
| KNET | Checkout, routing, simulator and selectable methods exclude KNET. The raw value and receipt label survive for old data. A Swift regression covers decode and catalogue exclusion. |

## Mac and academic payment acceptance

1. Build the app and run the StoreKit gateway, Tap gateway, subscription-store, paywall, payment-flow, F03 summary and AI quota Swift suites. Test two app accounts using one StoreKit test account. Buy as A, switch to B, restore as B, and confirm that B remains Free and cannot see A's receipt. Switch back to A and restore. Repeat with a revoked, expired and tokenless test transaction.
2. On the integrated F03 revision, configure inputs, reach the quota screen, buy with a simulated entitlement, and press Done. Confirm the original inputs and manual Generate. Repeat with cancel, failed refresh, and an account switch during checkout.
3. Run Card, BenefitPay and Apple Pay in Development. Confirm simulation labels and all four outcomes. Only success creates a demo entitlement and receipt. Done returns to the origin, and repeated checkout completion creates no duplicate. J-11 places external sandbox checks in future provider work. No merchant credentials or network payment services are needed.
4. Exercise the labelled Apple Pay simulation, the legacy KNET receipt, demo promo refusal on a provider path, and cancel at period end. Recheck F06 plan reminders and F07 progress after integrating the shared AppContainer changes.

## D7 proposal for Saleh

Approve or reject a sandbox-only trial of a trusted cloud execution endpoint. Authenticate the StudyForge account, use the existing account/day allowance ledger, and key each provider execution by an operation ID and request fingerprint. Reserve once. The credentialed backend calls the provider and records an authenticated terminal outcome. Commit confirmed success, release confirmed failure, and hold uncertainty without retrying provider execution blindly. A reconciliation job queries supported provider status or consumes authenticated callbacks with the original attempt fence. If the provider lacks definitive status, retain the unresolved state and use a reviewed timeout and support policy. Local, saved-content and verified cache hits bypass reservations. Agree the cost ceiling, retention, allowed payload fields, provider idempotency support, and rollback criteria before implementation. No D7 execution or deployment was performed.

## Provenance and shared files

Tasbeeh Saeed's recovery commits `4b0c0cd6` and `c5e5efb5` remain on the backup ref. Her historical documentation stash `7caa75d0` remains unapplied. It covers eight files listed in the commit plan and contains superseded trial/pass proposals. Mohammed's F03 branch stays at the reviewed revision `defd51f370ba8697e2c9ad3834c034a7bf3eb986`. Review the separate handoff with him before landing it. The F13 changes avoid F06/F07 source paths. Resolve shared AppContainer and localization edits with the F06/F07 session owners before any integration. Preserve original Git authors and the distinction between earlier recovery work and this closure. No staging, commit, push, PR or deployment occurred.
