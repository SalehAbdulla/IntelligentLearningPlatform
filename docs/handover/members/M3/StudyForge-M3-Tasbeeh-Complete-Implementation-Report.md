# StudyForge · M3 Tasbeeh — Complete Implementation Report

> **Author:** Tasbeeh Saeed `202305409` · GitHub **Tasbeeh37** · `Tasbeeh Saeed <202305409@student.polytechnic.bh>`
> **Snapshot:** branch `feat/ios-native-polish` · HEAD `9c0e1006146e11efa6d8c1ae750fee24264124f4`
> **Scope:** F06, F07, F13 and M3's approved half of F15.
> **Status:** 🟡 Handover Prepared — **no runtime, device, VoiceOver, RTL or Light-mode verification has been performed.** This is a *planning and reconciliation record*, not a guarantee of the current integration baseline.
>
> **Provenance discipline.** Only **`F06 Task 01`**, **`F06 Task 02`** and **`F06 Task 03`** are **historical formal task IDs**, evidenced by test-file headers and PR bodies. `F06 Task 03 Part 1/Part 2` are historical subdivisions with recorded evidence. Everything labelled `F06-A`…`F06-F` and `F07-N*`/`F13-N*`/`F15-N*` is a **proposed or newly identified work item**, never a recovered historical ID.
>
> **GitHub Projects reconciliation: PENDING.** The `read:project` scope could not be obtained — `gh auth refresh -s read:project` was authorised, but the polling process was terminated before it could store the token. **No Project task has been read.** Everything here comes from the **repository register** per the approved fallback. **If a Project item later contradicts this document, the contradiction is reported and this document is corrected before any related description is edited.**

## 1. Identity, lane and permissions

| Item | Value |
|---|---|
| Identity | `Tasbeeh Saeed <202305409@student.polytechnic.bh>` — commits must resolve to this |
| Historic alias | `202300549@…` (two digits transposed) is kept in `.mailmap`; **deleting it would orphan 12 merged commits** |
| Lane | `Core/Planning/`, `Core/Progress/`, `Core/Payments/`, `Features/StudyPlan/`, `Features/Progress/`, `Features/Subscription/`, `Features/Coach/StudyPath*`, `Features/Home/SignedInHomeView.swift`, `Core/Tutor/CohortSnapshot.swift` |
| Extended access | **`PROJECT_WIDE=1`** — every feature, test and doc; **permissions only, ownership unchanged** |
| Refused to everyone | `*.xcodeproj`, `*.xcworkspace` |
| Merging | **Saleh alone** |

## 2. Verified baseline

| Check | Value |
|---|---|
| Branch / HEAD | `feat/ios-native-polish` @ `9c0e1006` |
| Working tree | 28 untracked scratch PNGs, empty index |
| Worktrees | 5 — main + `ILP-F06` (`f5f342f5`), `ILP-F06-Reminders` (`0743dfab`), `ILP-F06-Replan` (`ebb9232e`), `ILP-F06-T2` (`1c2b4d70`) |
| Stash | 1 — `7caa75d0`, *"F13 documentation work (awaiting commit approval)"* — **read only, never applied** |
| Test files | 92 in `StudyForgeTests/` |
| Localisation | **960 keys × 2** (`en`/`ar` parity verified) |

## 3. Figma inventory and export proposal

File `uzTHnydXGeZSmImS5k2cLv`; dark page `83:2` now reports **189 top-level children** (re-measured during this export; the file has gained 13 since the earlier read of 176, which is why every node ID was re-verified during export rather than trusted). **48 dark references are prepared locally and uncommitted at the time of writing** — `docs/design/f06/` **20**, `docs/design/f07/` **6**, `docs/design/f13/` **22** — each a 2× PNG at **780 × 1688**.

### 3.1 The 48-versus-58 discrepancy — resolved, and it was my arithmetic error

| Claim | Derivation | Verdict |
|---|---|---|
| **48** | F06 **20** (9 canonical + 5 supplementary + 6 exploratory) + F07 **6** + F13 **22** = **48** | ✅ **correct** |
| **58** | appeared once in a blocker table as *"(42 + 6 + 10 pending)"* | ❌ **wrong** — `42 + 6 = 48`; the extra **10 was a phantom with no entry behind it** |

**There are no additional ten references.** The 58 was a transcription slip in my own summary, not a second manifest; no frames were ever identified for it. **Nothing beyond the 48 has been exported**, exactly as instructed, and the phantom ten is recorded here rather than quietly dropped.

| Feature | Canonical | Supplementary | Exploratory | Export proposal |
|---|---|---|---|---|
| **F06** | 9 — `85:1984`, `85:2015`, `85:2091`, `85:2124`, `85:2153`, `85:2175`, `841:2`, `85:2217`, `703:2` | 27 | **154 `F06-S1…S6`** | **14** (9 + 5) **+ 6 exploratory = 20** |
| **F07** | 5 — `85:2237`, `1142:2`, `85:2291`, `1152:2`, `1159:2` | 1 — `1159:96` | — | **6** |
| **F13** | 9 — `85:2709`, `936:1682`, `85:2737`, `85:2764`, `85:2794`, `1888:385`, `85:2822`, `85:2834`, `85:2862` | 25 — `359:*`, `1781:*`, `1888:*`, `1950:*` | — | **22** |
| **F15** | 2 mine — `85:1053`, `85:1094` | — | — | in F15's own set |
| **Total** | | | | **48** |

**Corrected wording:** earlier "42, none of the 154" is now **"42 canonical/supplementary + 6 exploratory = 48"** — **six** of the 154 exploratory frames were exported, not zero. The other 148 stay unexported.

**Export status, exact:** **48 files written**, 0 failures, one automatic retry on `G12` (`read ECONNRESET`, succeeded on the second attempt). Per-feature counts: F06 **20/20**, F07 **6/6**, F13 **22/22**. Every PNG is linked from its feature handover — [F06](../../F06-STUDY-PLANNER.md) §2.2, [F07](../../F07-PROGRESS.md) §2.1, [F13](../../F13-PAYMENTS.md) §2.2. **F15's 12 existing references are reused, not re-exported.**

**Dark first, Light not excluded.** Light page `1:4` is titled *archived, out of scope*; that title **does not constitute approval to exclude Light Mode permanently**. A Light audit and parity manifest is a **required later workstream** and was **not performed** here.

## 4. Register — 39 work items

| Feature | Items | Historical IDs | Hist. subdivisions | Proposed | New | Rejected |
|---|---|---|---|---|---|---|
| F06 | 16 | 3 | 2 | 6 | 5 | — |
| F07 | 7 | 0 | 0 | 0 | 7 | — |
| F13 | 10 | 0 | 0 | 0 | 10 | 2 (D29, D30) |
| F15 | 6 | 0 | 0 | 0 | 6 | — |
| **Total** | **39** | **3** | **2** | **6** | **28** | **2 (excluded)** |

**Per-item descriptions live in the feature handovers** — [F06](../../F06-STUDY-PLANNER.md) §23, [F07](../../F07-PROGRESS.md) §12, [F13](../../F13-PAYMENTS.md) §12, F15 in [its handover](../../F15-AI-COMPANION.md). This report does not duplicate them.

## 5. Readiness totals — recalculated from the register

| Status | Count | Items |
|---|---|---|
| COMPLETE — code + CI (runtime unverified) | **3** | F06 Task 01, F06 Task 02, F13-N2 |
| IMPLEMENTED — VERIFICATION REQUIRED | **8** | F06-N1, F06-N2, F06-N6, F07-N1, F07-N2, F13-N3, F15-N1, F15-N5 |
| PARTIAL — UI ready / function blocked | **6** | F07-N3, F07-N4, F07-N5, F13-N5, F13-N6, F13-N7 |
| DELIVERED — UNCONSUMED | **1** | F06 Task 03 Part 1 |
| PUBLISHED — NOT INTEGRATED | **2** | F06 Task 03 Part 2, F06-N3 |
| READY — UI ONLY | **1** | F06-N5 |
| BLOCKED — DECISION | **12** | F06-B, F06-C, F06-E, F06-F, F07-N6, F07-N7, R25, F13-N8, F13-N9, F15-N2, F15-N4, F15-N6 |
| BLOCKED — INTEGRATION | **2** | F06-A, F06-D |
| BLOCKED — DEPENDENCY | **2** | F06-N4, F15-N3 |
| IMPLEMENTED — SANDBOX UNVERIFIED | **1** | F13-N1 |
| DELIVERED — DEMO ONLY | **1** | F13-N4 |
| **Total** | **39** | + 2 rejected, excluded |

**Nothing is marked complete because a Figma prototype works.** **Nothing is marked integrated because a branch is published.** **Merged code plus a green CI job is `COMPLETE — code + CI`, never `verified`.**

## 6. Decision register — J-1 … J-23

Recommendations are **proposals**, never approved decisions. **No D-number is assigned by this document.**

### 6.1 F06 availability model — one package for Saleh

| # | Approved today | Unresolved question | Recommended (proposal) | Alternatives | Impact if unresolved |
|---|---|---|---|---|---|
| **J-1** | `blockedDays` excludes weekdays (PR #152) | Must ≥1 time block be selected to continue? | **No** — continue allowed; `weeklyHours` is the fallback | require ≥1 block | `F06-A` blocked; `F06-C` unspecified |
| **J-2** | `weeklyHours` drives the planner today | Is selected-slot capacity authoritative, or `weeklyHours`? Does a blocked weekday subtract from both? | **Slots when ≥1 is selected; `weeklyHours` otherwise. A blocked weekday removes slot capacity and is excluded from the fallback.** | `weeklyHours` always; subtract twice | `F06-B`, `F06-C`, `F06-D` blocked; no expected session count assertable |
| **J-12** | — | When both inputs exist, which wins? | **Same answer as J-2**, stated once | — | placement undefined |
| **J-3** | — | May a blocked weekday carry selected blocks? Which wins? | **Blocks may exist, kept but inert; the blocked day wins**, with a count on the chip | clear blocks / refuse selection | `F06-A` test must assert one behaviour |
| **J-4** | `docs/02` F06: *"plan exceeds available hours (warn)"* | **What is a partial plan?** Fewer sessions, fewer subjects, shorter horizon? Persisted with a flag? | **Fewer sessions, never fewer subjects; persisted `acceptedPartial: true`; re-plan re-opens the warning** — `964:137` shows `Scheduled 7h / Unscheduled 3h / accepted as partial` | trim horizon; drop weakest subject; refuse | `F06-C` blocked; 8 keys stay **DELIVERED — UNCONSUMED** |
| **J-13** | PR #152 *records* same-start collisions as a known limitation | Same-start collisions allowed? **Overnight sessions in scope?** | **No collision; overnight allowed and counted once** — `940:154` designs 22:30→01:00 as *"one logical session … never double-counted"*. *(My earlier "end by 24:00" recommendation is withdrawn — it contradicted the design.)* | no overnight; allow collisions | `F06-D`, `F06-E` blocked |
| **J-20** | — | Minimum break and inter-session gap? | **15 min minimum, 15-min gaps, breaks scale with duration** — `940:59`: *"A 15-minute break is required after 19:45"* | fixed break; no gap | `F06-D` placement rules undefined |
| **J-21** | one reminder preference exposed | Five preference keys (`PREFS-4OF5` `1018:2`…`186`)? | **Defer** — F14's scope, not F06's | implement now | `F06-N2` scope ambiguous |
| **J-22** | — | Are recurring sessions in scope? | **Out of scope for now** — `F06-F` is **proposed only**, evidence `975:2` | approve as P1 | `F06-F` stays blocked |

### 6.2 Everything else

| # | Question | Owner | Status |
|---|---|---|---|
| **J-5** | F07 Subject Details: plan subjects or course catalogue? | Saleh | open |
| **J-6** | Do `+Plan` / the radar card pre-scope the destination? | Saleh | open |
| **J-7** | **What is an achievement? No rule exists anywhere.** | Saleh | open |
| **J-8** | Export renderer and format | Saleh | open |
| **J-9** | Is F07 the single streak authority (M5's **I-3**)? | Saleh + M5 | open |
| **J-10** | Does Apple Pay ship — simulated or real? | Saleh | open |
| **J-11** | BenefitPay: demo, sandbox, or out? | Saleh | open |
| **J-14** | PR #167 `Repo checks` red on commit-hygiene | Saleh | open |
| **J-14b** | `docs/13` says M3 tests F02/F08/F10/F14; `docs/02` §7 says F01/F11/F14 | Saleh | **open — not overwritten** |
| **J-15** | Is `CompanionVoiceQuizView` the H06 surface, or a new build? | M2 | open |
| **J-16** | Who fixes offline grounding? | M2 | open |
| **J-17** | Arabic companion copy ownership | M2 | open |
| **J-18** | **Which R25 option is current — committed Option 2 or the stashed `D28` Option 1? Is `D31` adopted?** | Saleh | open |
| **J-19** | Quiet hours: **delay** (`991:172` "held until 07:00") or **suppress** (PR #154 merged)? | Saleh + M1 | open |
| **J-23** | Is `178`'s immediate downgrade a defect or a recorded deviation? | Saleh | open |

### 6.3 Two records that conflict — kept separate, not reconciled

| Record | State | Content |
|---|---|---|
| **Committed** | `docs/09` R25/Q14 + `docs/TODO-M3` §3 | **Option 2** — stop advertising; *"DECIDED 28 Oct 2026"* |
| **Stashed** | `stash@{0}` `7caa75d0`, `docs/09` patch | **`D28` — Option 1, enforce**, explicitly rejecting Option 2. **Never committed.** Its `D28` **collides** with the committed `D28` (Group M). It also proposes `D29`/`D30` **approving** Exam Boost and Study-to-Unlock, which Saleh has since **rejected** |

**Current code state, verified today:** the four disclosure lines remain (`PlanCompareView.swift:45–46`, `PaymentViewModel.swift:157–158`) and `PaywallHonestLimitsTests.swift` does not exist — so **neither** option has been implemented. **R25 is BLOCKED — DECISION.**

## 7. F13 — three environments, one coherent story

| Environment | Artefact | Role | Verified? |
|---|---|---|---|
| Prototype / demonstration | Figma `172`–`179` — *"Demo checkout"*, *"Mode: Demo only"*, *"Active (Demo)"* | demonstration artefact | design only |
| App demonstration build | `SimulatedTapGateway.swift` | demo runtime, no provider contact | DELIVERED — DEMO ONLY |
| Sandbox integration | `TapPaymentsGateway` + `createCharge` + `tapWebhook` | real sandbox path per `docs/09` D5 | **SANDBOX UNVERIFIED** |
| Production | — | **out of scope**, `docs/09` R6 | not claimed |

**These are not contradictory products — they are three environments, and the demo label is what makes them honest.** **Server-side verification is never stated as proven:** the rules and functions are static repository text with no sandbox transaction, webhook delivery or function log recorded.

## 8. F15 — M3's approved portion only

| Item | State |
|---|---|
| **H05** Study Path `85:1053` | `StudyPathViewModel.totalMinutes:35` **computes** the total (8+6+10+5 = 29); `addAllToPlan():87` exists → IMPLEMENTED, VERIFICATION REQUIRED |
| **H06** Quiz-Me Voice `85:1094` | no equivalent view on the base tree → BLOCKED on J-15 |
| Shared interfaces M3 holds | H05 → `StudyPlanStore` write · `AICostGovernor` quota read → F13 · `topicMastery` read → F07 |
| **Boundary** | **no approved M2/M3 file-level split** (F15 handover §20.2) → F15-N6 blocked |
| Offline grounding | `CompanionEngineTests:45` **red** on PR #168 → M2's; F15-N3 blocked |
| Prototype | `85:1053` and `85:1094` have **no inbound navigation on any page** — reachable directly, not by flow |

**M3 does not adopt ownership of a shared interface without evidence.**

## 9. Limitations — stated, not hidden

1. **GitHub Projects unread** — no Project task reconciled.
2. **No runtime, simulator, device, VoiceOver, RTL or Light-mode verification** was performed. Windows only.
3. **F06/F07/F13 have no exported design references**, so `docs/17`'s `0/0` columns are **accurate**, not a defect.
4. **`docs/17`'s `Canonical screen IDs` column** reads `—` for F06/F13 while `docs/03` assigns G01–G09 and L01–L10 — a genuine but narrow imprecision.
5. **`docs/03` G06–G09 name drift** is recorded; the correction is **held for separate approval**.
6. **The quiet-hours delay/suppress conflict is recorded, not resolved**; the implementation is unchanged.

## 10. Definition of Done

Builds on Simulator and device · every screen's pass **and** fail scenario demonstrated · the three checks (`verify-docs.py`, `check-strings.py`, `check-tokens.sh`) green · Arabic RTL screenshotted · AX5 + VoiceOver walked · dark **and** the Light question answered · one file per commit · historical authorship intact · the handover files updated where behaviour differs from what they specify · **and every line explainable in the VIVA.**