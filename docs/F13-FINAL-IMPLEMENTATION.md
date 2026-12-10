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
