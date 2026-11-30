# 20 · Decision Register

> **What this file is.** The **single status record** for every decision that affects Swift/SwiftUI
> development in this repository: global `D`, question `Q` and risk/decision `R` identifiers, plus every
> **feature-local** identifier, kept in their own namespace and never renumbered into the global series.
>
> **What this file is not.** It is **not** a second decision log. [doc 09](09-RISKS-OPEN-QUESTIONS.md) §2
> keeps the **exact wording and rationale** of `D1`–`D28` and doc 09 §3 the `Q1`–`Q14` questions; that text
> is not copied here and must not be reworded here. This file records only **what status each item holds,
> on what evidence, and what is still missing**.

---

## 1. Authority order when this register and another file disagree

```
doc 02 (ownership)  →  doc 03 (what a screen must do)  →  doc 19 (structure)
       →  doc 09 (decision wording and rationale)  →  doc 20 (this: status and approval evidence)
       →  feature handover (implementation detail)  →  docs/design/** (appearance only)
```

A status here never overrides a recorded decision's **wording**; it only says how far that decision has
been carried. If a row here contradicts doc 09, **the wording in doc 09 stands and this row is the one to
correct**.

---

## 2. The nine statuses, and why they are separate axes

A single item can be *decided* and not *built*, or *built* and not *approved*, or *approved* and not
*tested*. Collapsing those into one label is how a project comes to believe something works. So each row
carries up to four **independent** columns.

| Status | Means exactly | Does **not** mean |
|---|---|---|
| **VERIFIED** | Checked against an artifact in this repository, and the artifact is named | approved, or correct, or built |
| **PRELIMINARILY APPROVED** | One member (currently Tasbeeh) has approved the direction | **team** approval, implementation, or testing |
| **TEAM APPROVED** | The team — or the tutor where the tutor holds the decision — approved it, and the evidence is named | implemented, or tested |
| **PENDING** | No answer is recorded | "not important"; doc 09's safe default still applies |
| **CONFLICTING** | Two applied documents disagree and no document resolves it | that either side is wrong |
| **REJECTED** | Decided against; must not be reintroduced | "deferred" — deferred work may still be built |
| **SUPERSEDED** | Replaced by a later decision that is named | deleted — the history is kept |
| **IMPLEMENTED** | Code or configuration exists **and the path is named** | correct, verified, or tested |
| **TESTED** | An executed check with an available result exists | that it passes on device or in every language |

**House rules that follow from this:**

1. **No row carries a status it has no evidence for.** An empty cell is honest; a guessed one is not.
2. **`PRELIMINARILY APPROVED` never collapses into `TEAM APPROVED`.** The ownership redistribution in
   [doc 22](22-OWNERSHIP-CHANGE-PROPOSAL.md) and the decision packages in §7 are in this state.
3. **A feature is never "blocked" as a whole** because one part is pending — §9 lists what can proceed.
4. **Runtime evidence is absent project-wide.** No SwiftUI behaviour is `TESTED` anywhere in this register;
   a working Figma prototype is **not** runtime evidence for the app (doc 19 §15).
5. **Design approval is not requirement approval.** Every extracted reference is `PENDING_REVIEW` unless a
   handover links it (`docs/design/README.md`).


---

## 3. Global decisions `D1`–`D28` — wording lives in doc 09 §2

These are **recorded** decisions. Their wording, rationale and rejected alternatives are in
[doc 09 §2](09-RISKS-OPEN-QUESTIONS.md) and are not reproduced here. What this table adds is the
**approval evidence that could actually be located**.

| ID | Subject (pointer only) | Record | Approval evidence located | Note |
|---|---|---|---|---|
| D1 | App name **StudyForge** | VERIFIED | — | Shipped identity; not re-audited here |
| D2 | Figma prototype is the critical path | VERIFIED | — | — |
| D3 | 3-tier AI router, on-device first | VERIFIED | — | Routing behaviour **not** re-audited here |
| D4 | SwiftData for cache and RAG vectors | VERIFIED | — | — |
| D5 | Tap sandbox only; StoreKit behind the same protocol | VERIFIED | — | Feeds F13 (§6) |
| D6 | Firestore over Realtime Database | VERIFIED | — | — |
| D7 | Minimal Cloud Functions | VERIFIED | — | — |
| D8 | Storage bucket in `us-central1` | **SUPERSEDED in practice** | — | Storage is bypassed by **D24**; recorded, not edited |
| D9 | 4 roles; *Study Group Member* is a capability | VERIFIED | — | — |
| D10 | 17 features, 2–4 per developer | VERIFIED | — | Under doc 22's proposal: 3 / 3+sh / 3+sh / 4 / 3 |
| D11 | Figma variables ↔ token parity | VERIFIED | — | `tools/check-tokens.sh`, run by hand |
| D12 | 154 frames inventoried, 96 P0 | VERIFIED | — | The fresh inventory is 252 dark frames — a **different denominator** (doc 23 §1) |
| D13 | Low-fi and hi-fi in the same Figma file | VERIFIED | — | — |
| D14 | Prompt templates in Firestore | VERIFIED | — | — |
| D15 | Two graded tracks only | VERIFIED | — | — |
| D16 | Proceed with 4 members (historical) | **SUPERSEDED** by D27 | Tutor-confirmed *(per doc 09)* | History preserved; seat since filled |
| D17 | AI-assisted code permitted; workflow is the requirement | VERIFIED | **Tutor-confirmed** *(per doc 09 §2)* | — |
| D18 | `main` ← `develop` ← feature branch, one file per commit | VERIFIED | — | Governs the commit plan in doc 23 §7 |
| D19 | Enforce git rules with tooling | VERIFIED | — | `tools/commit.sh` |
| D20 | Root structure `ios/` + `backend/` | VERIFIED | — | — |
| D22 | Firebase wired but not required to run | VERIFIED | — | — |
| D23 | Unit tests neither initialise nor link Firebase | VERIFIED | — | — |
| D24 | Storage bypassed; materials on-device, derived data to Firestore | VERIFIED | — | **Binds F02**: `T-F02-03`, `T-F02-04` |
| D25 | `users/{uid}` field allowlist + live rules probe | VERIFIED | — | — |
| D26 | Owner exempt from admin enforcement; PR gate for every member | VERIFIED | — | Protects the review trail this register relies on |
| D27 | Add M5 and F16/F17 on 14 Oct 2026 | VERIFIED | — | Historical ownership preserved; untouched by doc 22 |
| D28 | Group M not moved to M5 before the design submission | VERIFIED | — | **Identifier collision recorded:** an unrelated F13 "Option 1" note also uses `D28` — doc 23 §6 |

> **`D21` is absent from doc 09's log** — the series runs `D20` → `D22`. Recorded here as a numbering
> **gap**, not repaired by renumbering, because every document citing `D22`–`D28` would break.

---

## 4. Open questions `Q1`–`Q14` — wording lives in doc 09 §3

| ID | Record | Approval evidence | Remaining verification |
|---|---|---|---|
| Q1 group of five | VERIFIED | Tutor-confirmed *(per doc 09)* | Roster spelling of M4's surname (§6 E-2) |
| Q2 Tap Payments (`tap.company`) | VERIFIED | — | Sandbox **unverified** per the F13 handover |
| Q3 Sandbox only | VERIFIED | — | — |
| Q4 Name StudyForge | VERIFIED | — | — |
| Q5 Skills installed | VERIFIED | — | — |
| Q6 iPhone-first, 640 pt max content width | VERIFIED | — | — |
| Q7 Full localisation + RTL | VERIFIED | — | RTL rendering **needs macOS verification** |
| Q8 App is the 60 % must-pass component | VERIFIED | — | — |
| **Q9** Official sprint cadence + VIVA date | **PENDING** | — | **Institution only.** Blocks nothing today (doc 09 supplies a safe default) |
| Q10 Major "Programming", course `IT8108` | VERIFIED | — | — |
| Q11 `weeklyStudyGoalHours` + `targetGrade` on the profile; no exam dates | VERIFIED | — | Feeds the F01→F06 contract (doc 21 C-01) |
| Q12 Target grade A–D as a marked placeholder | VERIFIED | — | Becomes a migration once real students exist |
| Q13 Accounts are free students; roles out of band; A10 is a deviation | VERIFIED | — | — |
| **Q14** Stop advertising the two unenforced limits | **RECORDED AS ANSWERED 28 Oct 2026** (doc 09 §3) — the record is the only evidence, so treat it as a **preliminary direction, not verified team approval** | doc 09 §3 Q14 | **Not implemented.** This *is* R25 asked as a decision; **R25 stays PENDING** (§5) and formally open |

---

## 5. Risks that also carry decisions `R1`–`R26` — wording lives in doc 09 §1

Only the rows whose **status matters to development** are listed; the full register is doc 09 §1.
Nothing here rewrites a risk, and none of these is a `D` identifier.

| ID | Subject | Status | Evidence / remaining work |
|---|---|---|---|
| R6 | Tap live onboarding needs a commercial registration and bank account | VERIFIED (accepted scope boundary) | Sandbox only |
| R7 | Guideline 3.1.1 vs a non-Apple gateway | VERIFIED (documented ethics finding) | StoreKit sits behind `PaymentGateway` |
| R12 | CI build gate | VERIFIED as described | The workflow exists; its **result is not verifiable on Windows** |
| R21 | Cloud Storage requires Blaze | **CLOSED** | Resolved by promoting D24 to the design |
| R22 | No paid Apple Developer account | **PARTIALLY RESOLVED** — device install works | **Still blocked:** Sign in with Apple (A05) and an associated domain (A09) |
| R23 | Members could not push | **CLOSED 16 Oct 2026** | All five accounts hold `write` |
| **R24** | `onError` standing in for a missing `onPrimary`; dark label at 3.6:1 | **PENDING — unowned** | Needs a `DesignSystem/` owner decision. Blocks no feature; recorded in doc 06 |
| **R25** | Paywall advertises three limits, one enforced | **PENDING** | Q14 = Option 2 is *decided, not implemented*. Blocks F13 `N8`/`N9` and the paywall rows only |
| R26 | Merge gate weaker/stronger than documented; CI advisory | **PENDING** | One-command fix deliberately not taken; outside this assignment |

---

## 6. Feature-local decisions — their own namespace, never renumbered

Feature-local ids (`F01-D1`, `F02-DC1`, `F06` `J-n`, `F12-D1`, …) are **not** global `D`, `Q` or `R`
identifiers and must never be cited as such. The **wording** of each lives in the named handover; this
table records only status, what it blocks, and what may proceed without it.

| Feature | Local ids | Status | Blocks | Proceeds independently |
|---|---|---|---|---|
| **F01** | `D1`–`D5` — A01 dots, A04 wording, A05 legal documents, M14 copies control, light sign-off | **PENDING** (owner M1; none approved) | `T-F01-02`, `T-F01-B1`…`B5` | every other F01 task |
| **F02** | `F02-DC1` viewer scope, `F02-DC2` compression | **PENDING** | `T-F02-03`, `T-F02-04` | `T-F02-01`, `T-F02-02` |
| **F04** | `F04-D1`–`D3` + shared `F17-D1` | **PENDING** — wording in `docs/handover/F04-FLASHCARDS.md` | see that handover | rest of F04 |
| **F06** | `J-4` partial plan, `J-13` overnight/availability, `J-20` break minimum, `J-21` five reminder keys, `J-22` recurrence (`F06-F`) | **PENDING** (owner M3). Task 01/02/03 are **historical**; `F06-A`…`F06-F` are **proposals**; `F06-N1`…`N6` are **new requirements** | `F06-N4`, `F06-N5`, and the decision-gated rows of the `F06-S1…S6` table | `F06-A`…`F06-C`, `F06-N1`–`N3` |
| **F08** | `F08-DC1` invitation architecture — **Option C (Phased Invitation Architecture) preliminarily selected**; Options A and B preserved as historical alternatives | **PRELIMINARILY APPROVED** — formal team approval pending | `T-F08-03` | `T-F08-01`, `T-F08-02` |
| **F08** | **Authorization decision** — Option C (Privacy-Preserving Account-Based Authorization) + safeguards `F08-PR01…PR10`. **No authoritative identifier exists**; `F08-DC2` is a *proposed* working label only | **PRELIMINARILY APPROVED** — formal team approval pending | I06 authorization; `T-F08-02` refusal state | I05 design work; `T-F08-01` |
| **F12** | `F12-D1`–`D4` | **PENDING** — wording in `docs/handover/F12-ADMIN.md` | see that handover | rest of F12 |
| **F13** | `J-10` payment flow, `J-11`, `N8`/`N9` paywall rows, plus `R25`/`C04`/`C08` | **PENDING / CONFLICTING** | paywall rows and Apple Pay references `163`–`168` | non-paywall F13 work |
| **F14** | `B10`–`B13` feature tag | **CONFLICTING** — doc 03 tags "−", doc 17 §6 records the ambiguity | `T-F14-03`, `T-F14-04` | `T-F14-01`, `T-F14-02` |
| **F15** | `F15-D2`/`D4` fallback copy + rating prompt; Coach/Companion duplication | **PENDING / CONFLICTING** | `T-F15-04`; the engine choice | `T-F15-01`–`03` |
| **F16** | `F16-D2`–`D5` | **PENDING** — wording in `docs/handover/F16-MODERATION.md` | see that handover | rest of F16 |
| **F17** | `F17-D1` (shared with F04), `F17-D2` | **PENDING** | see that handover | rest of F17 |

**Two recording rules that keep this section honest:**

- **A local id is never promoted into the `D` series.** Doing so would collide with `D1`–`D28` — and one
  such collision already exists on record (`D28` is both the Group-M decision and an unrelated F13 note),
  so it is documented in doc 23 §6 rather than "fixed" by renumbering either side.
- **`REJECTED` is not `deferred`.** `D29` Exam Boost and `D30` Study-to-Unlock are **REJECTED** and must
  not be reintroduced by a frame, a paywall row or a task title; the **12** deferred frames are merely
  unassigned and remain excluded from implementation scope (`DESIGN-MANIFEST.json → deferred`).
  *(Corrected 2026-11-30: this line said 14. The F03 amendment of 2026-11-29 moved `946:88` and `946:66` into
  F03 as `D05b`/`D03b`, taking the deferred count **14 → 12**; `docs/design/README.md` §table already records 12.)*

---

## 7. Decision Packages 01–05 — **all PRELIMINARILY APPROVED only**

Each package below records an **approved preliminary direction**. None of it is team-approved, none of it
is implemented, and none of it may be quoted as a requirement until a team approval is recorded. The
packages are grouped here so a developer can see exactly what is and is not settled for their feature.

| Package | Scope | Status | Detail lives in |
|---|---|---|---|
| **01** | F06 planner, reminders, session lifecycle | **PRELIMINARILY APPROVED** | [`handover/F06-STUDY-PLANNER.md`](handover/F06-STUDY-PLANNER.md) |
| **02** | F07 single shared student-progress contract | **PRELIMINARILY APPROVED** | [`handover/F07-PROGRESS.md`](handover/F07-PROGRESS.md) |
| **03** | F13 Honest Paywall (R25 Option 2) + one shared AI allowance | **PRELIMINARILY APPROVED**; Q14 already **TEAM APPROVED** | [`handover/F13-PAYMENTS.md`](handover/F13-PAYMENTS.md) |
| **04** | F15 as one shared feature; privacy modes; allowance reuse | **PRELIMINARILY APPROVED** | [`handover/F15-AI-COMPANION.md`](handover/F15-AI-COMPANION.md) |
| **05** | Project-wide standards (ownership integrity, task completion, traceability, native iOS, register, evidence, handover, granular publication) | **PRELIMINARILY APPROVED** | this file, doc 19, doc 21, doc 23, doc 06 §iOS |

**The invariants that are *not* open for reinterpretation inside a package** — these are the parts a
developer may treat as binding planning direction even before formal approval, because they only ever
*restrict* behaviour:

1. **F06** — never save an empty plan · a failed generation preserves the previous valid plan · breaks are
   excluded from study minutes · weekly hours are a target **and** a cap · blocked days retain their slots ·
   quiet hours are evaluated on the **notification fire time** · reuse the existing F14 notification
   services · no automatic permission prompt · no deletion of plans on scheduling failure · no effect on
   unrelated reminders. **Still pending:** exact default values, recurrence limits, partial-replan policy.
2. **F07** — "no assessment" is **not** zero mastery · never infer weakness from absent evidence · one
   shared student-progress contract · a global study streak is separate from F17's recall streak · login,
   app-opening, skipped sessions, duplicate events and AI generation alone are **not** study activity ·
   local-first metrics. **Still pending:** timezone, archive, deletion, correction, sync and aggregation
   policies.
3. **F13** — **no invented numeric AI limits** · do not advertise an unenforced material or group-space
   limit · do not delete learning data on a plan change · local operations, saved-content access, cache hits
   and failed validation are **not** new cloud generations · one allowance across F03/F04/F05/F15 · academic
   simulation ≠ sandbox ≠ production. **Still pending:** proration, trial duration, eligibility, grace
   periods, provider capability, StoreKit compliance re-check.
4. **F15** — **one** shared feature, both existing engines preserved · missing assessment ≠ weakness ·
   speech-recognition failure is **not** an incorrect answer · an empty material selection is a valid,
   distinct state · never widen source scope silently · no cloud fallback to fabricate evidence · no
   automatic upload of raw materials or raw audio · feedback is optional and never auto-attached · "Delete
   AI Data" has explicit scope and must not reset the allowance or resurrect deleted content. **Still
   pending:** the default privacy mode (`On-device Only` / `Ask Before Using Cloud` / `Allow Cloud
   Fallback`), provider retention, deletion capability, storage policy, shared-file architecture.
5. **Standards** — historical contribution is preserved through any ownership change · no task id is
   renumbered · design→code traceability is per identifier · evidence-based completion only.

---

## 8. The Batch 04 identifier register — status of its approval

| Item | Status | Evidence |
|---|---|---|
| Proposed register, 9 features / 35 tasks / 72 subtasks / 44 parts / **151 identifiers** | **PENDING** | Recomputed from `docs/design/_fresh/publication/proposed-ids.json`; reconciled copy in [doc 23](23-TASK-ID-REGISTER.md) |
| 27 ready · 4 blocked · 4 partial | **PENDING** | Per-feature counts reproduce exactly |
| Staged `§M07` append to 9 handovers | **NOT APPLIED** | `docs/design/_fresh/publication/batch04/apply/` holds 9 files; `docs/handover/` does not contain them |
| Collision with an existing identifier | **NONE — VERIFIED** | F02/F03/F05/F08/F09/F10/F11/F14/F15 carry **0** pre-existing `T-FXX-NN` ids in the working tree; F01/F04/F12/F16/F17 already have ids and are correctly out of scope |
| Owner fields correct for a *future* distribution | **NO — by design** | The JSON names today's owners (F02 → M4, F11 → M1). It becomes wrong only if doc 22's proposal is formally approved |

---

## 9. Readiness by feature — what can continue *today* without resolving anything

Derived from the applied handovers (`docs/handover/README.md` summaries) and the manifest. **No status
here is a test result.** "Continue" means *documentation/Swift work that no pending decision blocks*.

| Feature | Dev today | Tester | Refs | Applied implementation evidence | Blocked part | Safe to continue now |
|---|---|---|---|---|---|---|
| F01 | M1 | M3 | 37 | 12 of 15 screens implemented; M14 confirmation missing | `D1`–`D5` | session restore, guard test, page-dot verification |
| F02 | M4 | M2 | 11 | library + import present; viewer/filter absent | `DC1`, `DC2` | import pipeline, list/search |
| F03 | M2 | M1 | **11** (7 canonical + 2 supplementary + 2 design-only) | 20 files on `develop`; `SummaryEditSheet` implements D05 rename | — | all three tasks; `D05b`/`D03b` are **states**, not new screens |
| F04 | M5 | M4 | 10 | present; E08 lives on PR #169 (M2's) | `F04-D1`–`D3` | review/rating flow |
| F05 | M2 | M1 | 10 | present; two overlapping view pairs flagged | canonical surface | generation + attempt analytics |
| F06 | M3 | M5 | 34 | 6 of 9 screens; no month view, no time-block grid | `J-4`,`J-13`,`J-20`–`J-22` | availability grid, capacity, determinism |
| F07 | M3 | M5 | 7 | 1 of 6 screens | — | dashboard contract |
| F08 | M4 | M1 | **20** (7 canonical + 6 variant + 4 supplementary + 3 design-only) | **I05: design published (`85:1262`), implementation absent. I06: UI + local persistence present, per-user authorization absent.** I07 unverified. **I03 edit/delete: the state designs ARE published** — `I03b 2442:57` and `I03c 2446:49`, classified `supplementary` states of I03 with `usageClass` **production**; `I02b 2448:49` (access denied) and `I06b 2449:52` (remove member) likewise. All four are **PENDING_REVIEW** and **implemented nowhere**; `TEST_f08_{edit,delete,access}-harness` are `design-only`/`test-only`. Earlier text here and in the handover said "DESIGN MISSING" — that was true before 2026-11-29 and is corrected (handover §13) | `F08-DC1` (Option C, prelim.) · authorization (Option C, prelim.) + `F08-PR01…PR10` | list/create; invite-by-name; I05 design-ready (§10); edit/delete **state designs exist**, approval + model decision still needed |
| F09 | M4 | M1 | **13** published (9 canonical + 3 variant + 1 design-only) **plus 4 unpublished creation frames** | UI present; other players simulated. **Group creation:** the four frames **exist but are deferred and unpublished** (`950:137`, `2057:470`, `2057:575`, `2084:440`, all `design-only`) — no PNG, no specification, no approval; `create(ownerName:)` exists in code, and the "who can join"/"course" fields have **no model**. *(Corrected 2026-11-30: an earlier revision of this row said "no group-creation screen is designed at all" — that was wrong.)* | — | resync path |
| F10 | M4 | M2 | 9 | I15–I17 + shared M05 | — | collections, notes, save sheet |
| F11 | M1 | M3 | **21** (10 canonical + 11 variant, of which **10 are `sample` usage**) | 13 files on branch; 41 in PR #168 (M2's historical work) | J02 evidence unverified | dashboard, review queue |
| F12 | M5 | M2 | 17 | 9 dark frames inspected; rules static/unexecuted | `F12-D1`–`D4` | user list/detail |
| F13 | M3 | M5 | 29 | Tap sandbox integrated but **unverified** | `R25`, `C04`, `C08`, `J-10` | non-paywall subscription state |
| F14 | M1 | M3 | 9 | 9/9 dark frames inspected; sign-out confirm missing | `B10`–`B13` tag | inbox, permission states |
| F15 | M2 + M3 | M4 | 8 | two engines coexist; one failing engine test recorded | engine choice, `D2`/`D4` | retrieval + citation path |
| F16 | M5 | M2 | 9 | model + policy exist (262 lines), **no UI** | `F16-D2`–`D5` | moderation model work |
| F17 | M5 | M4 | 7 | engine complete (318 lines); `Features/Recall` absent | `F17-D1`/`D2` | recall engine tests |

---

---

## 10. Evidence gaps this register refuses to paper over

1. **No runtime evidence for the *app* is recorded in this repository.** No device, simulator, screenshot, VoiceOver or
   RTL result exists for any feature, and none was produced during Package 5. **This is not the same as "no testing
   evidence exists":** automated suites *did* pass in CI for named work and those results are preserved with their dates,
   SHAs and scope — `#151` 5/5, `#152` 5/5, `#165` run `42450771081` (956 tests, branch-only), Package 4
   `46312875848` / `46312879866` (iOS build + test). What has never been done is a manual run; what was not done in
   Package 5 is any re-execution. Every "implemented" claim above remains a **source read**, not a run. See
   `docs/IMPLEMENTATION-READINESS-2026-11-29.md` §1.3 for the six claims kept apart.
2. **A working Figma prototype is not app evidence** (doc 19 §15).
3. **No formal team-approval artifact exists** for the ownership redistribution or for Decision Packages
   01–05. Only Tasbeeh's preliminary approval is on record.
4. **The GitHub ↔ commit-email association was not verified.** It cannot be checked from this machine
   offline; the local identity is `Tasbeeh Saeed <202305409@student.polytechnic.bh>` and that is all this
   register asserts.
5. **CI and branch protection were not inspected** (out of scope, and not reproducible on Windows).
6. **`docs/design/_fresh/**` is scratch**, not evidence of approval, and is excluded from every commit.

---

## 11. Consolidated unresolved business decisions — one register, nothing else blocked

> **Added 2026-11-29** for the implementation sprint. Every item below is **PENDING**; none is team-approved. Each
> names what is decided, what is not, **which parts** it blocks, and **who** answers. Everything not listed in the
> *Blocks* column may proceed at once — this is the list a developer checks before asking "can I build this?".

| # | Decision | Decided | **Not decided** | Blocks (only these) | Owner |
|---|---|---|---|---|---|
| **U1** | `R25` paywall honesty | `Q14` **recorded as answered 28 Oct 2026** in [doc 09](09-RISKS-OPEN-QUESTIONS.md) §3 (Option 2 — stop advertising); the *direction* is therefore **preliminarily approved** in practice | **whether that counts as formal team approval** (the approval evidence is a doc-09 record, not a signed team minute), and whether it is *implemented*, and the exact row copy | paywall rows; Apple Pay refs `163`–`168` | M3 + team |
| **U2** | Payment entitlements | Free/Plus/Pro exist; entitlement is server-written | which entitlements are *enforced* vs *displayed* | subscription row (B13), plan comparison | M3 |
| **U3** | AI quotas / allowance numbers | one shared allowance contract; on-device is free | **the numeric limits** | quota copy in F03/F04/F05/F15 | M3 + team |
| **U4** | Cloud privacy default | three modes `PRIV-1`; no auto-upload `PRIV-6` | **which mode is the default** (`PRIV-2` OPEN) | F14 §11 mode row; F15 routing default | M1 + M2/M3 |
| **U5** | Group permissions | `A1–A13`; owner-only membership `A8` *preliminary* | confirmation of owner-only, and F09's moderation rights | F08 membership management; F09 host powers | M4 |
| **U6** | Course enrolment | enrolment mode chosen at creation (design) | who may change it later; roster sync semantics | F11 course editor; C-02 | M1 |
| **U7** | Bulk approval | the path exists in the design | **eligibility rule** for bulk approval | F11 review queue bulk action only | M1 |
| **U8** | Announcements | audience determines recipients (design) | scheduling window, delivery contract | F11 compose; F14 delivery | M1 |
| **U9** | Realtime quiz lifecycle | F09's live session is **simulated** | host disconnect, late join, early termination | F09 live session only | M4 |
| **U10** | Dependent comments / retention on delete | deletion copy states what survives *(F03)* | dependent-comment retention policy | F03 delete acceptance; F08 member/item survival | M2 + M4 |

**Reading rule for the sprint:** an implementation part is **Blocked** only if its own row above blocks it.
`TASK-16` and `FC-18` apply — *a pending decision blocks only its affected part*.

**F13's rejected scope is not a pending decision.** `D29` Exam Boost and `D30` Study-to-Unlock are **REJECTED**
(`docs/02`, `docs/09`, `TRACE-08`, `FC-13`); removing their claims from a design or a paywall is a **correction**,
not a decision.

## 12. 2026-11-29 — commit-hygiene repair decisions

| id | Decision | Status | Evidence |
|---|---|---|---|
| D-1129-01 | Repair scope for commit hygiene (design type, batching, endpoints, performance) | **user-approved; Saleh-approved scope**; not team-approved | `docs/12` §4.2–4.3 |
| D-1129-02 | `design` type restricted to `docs/design/**` `.png/.json/.md/.svg` | approved · implemented · partially verified | `tools/commit.sh` |
| D-1129-03 | Artefact-only: code, symlinks, gitlinks, empty commits refused | approved · implemented · checker verified both modes; helper `120000` only | §4.3 |
| D-1129-04 | Bounded batching (200) + exact coverage (two enumerations, uniqueness, judged-once) | approved · implemented · **verified on 402 real commits** | `real402.log` |
| D-1129-05 | Trusted CI endpoints: range ends at the PR-head event SHA, head fetched, `cat-file -e` fail-closed, `--expect-head` kept | approved · implemented · semantic test pending | `ios.yml:142-152` |
| D-1129-06 | Old/new mode correction (read `$1` and `$2`) | approved · implemented · checker verified | mode suite 11/12 |
| D-1129-07 | Performance: batched metadata + cached identity | approved · implemented · **runtime unmeasured** | `tools/check-commits.sh` |
| D-1129-08 | Fixture corrections: cwd, vacuous passes, bash regex, exit-code expectation | approved · implemented | suite history |
| D-1129-09 | Official checker must run before publication | approved · documented | `docs/12` §4.2, 5 entry points |
| D-1129-10 | Preserve all 402 commits, SHAs, authorship, timestamps | **in force** | `86aa8b33` |
| D-1129-11 | #164/#165 green and mergeable; #167 blocked by policy only | recorded | `docs/TEAM-READINESS-REPORT.md` §12 |
| D-1129-12 | `ci` is an accepted commit type (`.github/workflows/**` and CI-only scripts); vocabulary unchanged otherwise | **approved (Tasbeeh, 2026-11-29) · implemented · targeted tests PASS** | `docs/12` §4, §4.6.1 |
| R-1129-01 | Exam Boost and Study-to-Unlock remain **rejected** | **rejected, unchanged** | §11, `docs/02` |
