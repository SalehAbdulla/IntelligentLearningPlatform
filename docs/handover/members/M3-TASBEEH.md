# M3 — Tasbeeh Saeed · `202305409`

> **Entry point for M3.** Read this first; it links to the three feature handovers and the consolidated package.
> **Identity:** `Tasbeeh Saeed <202305409@student.polytechnic.bh>` · GitHub **`Tasbeeh37`** · frame suffix `Tasbeeh_202305409`
> **Ownership and testers are copied from [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2.3 and §7 and must not be changed here. If the two disagree, doc 02 wins.**
> **Registers:** decision status in [doc 20](../../20-DECISION-REGISTER.md) · feature seams in [doc 21](../../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.

## 1. Features

| ID | Feature | Role | My part | Handover |
|---|---|---|---|---|
| **F06** | Study Plan & Adaptive Re-planning | Implementation owner | full feature | [F06-STUDY-PLANNER.md](../F06-STUDY-PLANNER.md) |
| **F07** | Progress Tracking & Analytics | Implementation owner | full feature | [F07-PROGRESS.md](../F07-PROGRESS.md) |
| **F13** | Subscription & Payments (Tap) | Implementation owner | full feature | [F13-PAYMENTS.md](../F13-PAYMENTS.md) |
| **F15** | AI Study Companion *(advanced, co-owned)* | **Adaptation + planning layer only** — screens **H05** (`85:1053`) and **H06** (`85:1094`) | M2 owns retrieval/generation (H01–H04, H07, H08) | [F15-AI-COMPANION.md](../F15-AI-COMPANION.md) |

**Approved submission groups** ([doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2.3, 1 Dec 2026): **M-D** (F06 + F07) · **M-E** (F13) · **M-J** (F15, shared with M2).

> **Labels moved on 1 Dec 2026; my features did not.** F06+F07 was **M-E** and has become **M-D**; F13 was **M-I** and has become **M-E**; F15 stays **M-J**. Any older text in this repository that calls F06+F07 "M-E" or F13 "M-I" is referring to the superseded grouping — resolve it through the [transition record](../../25-OWNERSHIP-TRANSITION-2026-12-01.md) §3.

## 2. Testing duties — I test other people's features

**Designated tester: M-A (F01, F02, F14) and M-C (F11).** That is two groups and four features.

| Feature I test | Group | Developer | My commits in it | Independence |
|---|---|---|---|---|
| **F01** Authentication & Onboarding | M-A | M1 Saleh | **1** (`Features/Auth`) | 🟡 partial |
| **F02** Material Upload & Course Library | M-A | **M1 Saleh** *(new dev)* | **0** | ✅ independent |
| **F14** Notifications & Reminders | M-A | M1 Saleh | **1** (`Features/Notifications`) | 🟡 partial |
| **F11** Tutor Content Studio | M-C | **M2 Mohammed** *(new dev)* | **0** | ✅ independent |

> **Superseded and now resolved.** A previous note here recorded a contradiction between `docs/13` §M3
> (*"test logs for F02, F08, F10, F14"*) and doc 02 §7 (*F01, F11, F14*). **Both are now stale:** the 1 Dec
> allocation sets **M-A + M-C**, and `docs/13` was corrected in the same pass on 1 Dec 2026. The contradiction is
> closed by an authoritative change, **not** silently overwritten — the old values remain in Git history.
>
> **Disclosed, not hidden:** my single F01 and F14 commits mean those two tests are **partially** authorship-
> conflicted. F02 and F11 are clean. See [doc 02 §7.1](../../02-FEATURE-LIST-OWNERSHIP.md). No substitute
> reviewer was appointed and no assignment changed.

## 3. My lane

`Core/Planning/` · `Core/Progress/` · `Core/Payments/` · `Features/StudyPlan/` · `Features/Progress/` · `Features/Subscription/` · `Features/Coach/StudyPath*` · `Features/Home/SignedInHomeView.swift` · `Core/Tutor/CohortSnapshot.swift` · new files in `StudyForgeTests/` · my own contribution log and cheat sheet.

**Plus `PROJECT_WIDE=1`** (`tools/check-lane.sh:248–254`, granted 23 Nov 2026): every feature, test and doc — **permissions only, not feature ownership**. `.xcodeproj`/`.xcworkspace` remain refused. `main`/`develop` remain closed. **Merging is Saleh's alone.**

> **Note:** `docs/TODO-M3-tasbeeh.md` §8 still says *"Do not edit `docs/`"*. That line is **superseded** by `PROJECT_WIDE=1` and by [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2.1. Recorded, not yet corrected — the correction is one of the approved updates.

## 4. Where I am

| Feature | Screens canonical | Implemented | Register items | Blocks |
|---|---|---|---|---|
| F06 | 9 | 6 of 9 (no month, no grid) | **16** | the availability decision package |
| F07 | 5 (+1 supp.) | **1** | **7** | J-5…J-9 |
| F13 | 9 (+L10 frameless) | 9 (partial behaviour) | **10** | J-10, J-11, J-18, J-23 |
| F15 | 2 mine | H05 yes, H06 no | **6** | J-15…J-17, M2's stack |

**38 work items total** in my previous count, **39 now** — `F06-F` (recurring sessions) added as a **proposed, decision-gated candidate, not an approved requirement**.

## 5. Recommended order

**F06 → F07 → F13 → F15.** That priority is approved and is not to be reordered. Within F06 the availability package comes first, because capacity → placement → collision are serially dependent. **`F06-N5` (month view) and `R25` are the only two items touching no F06-availability code** — they may run in parallel *if* Saleh re-confirms R25, and are offered as **optional alternatives, never as a changed priority**.

## 6. Shared components I must reuse, not rebuild

`SFPrimaryButton`, `SFSecondaryButton`, `SFCard`, `SFHeader`, `SFErrorBanner`, `SFErrorView`, `SFEmptyStateView`, `SFLoadingView`, `SFPageDots`, `ColorTokens`, `TypeScale`, `Spacing`, `Radius`, `Layout`, `LoadState`, `AppError`, `L10n`, `AppContainer`.

**Never** a literal colour, size or padding; **never** a feature-local `.strings` catalogue; **never** a singleton.

## 7. Outstanding decisions (detail in the package report §6)

**F06:** J-1, J-2, J-3, J-4, J-12, J-13, J-20, J-21, J-22 · **F07:** J-5, J-6, J-7, J-8, J-9 · **F13:** J-10, J-11, J-18, J-23 · **F15:** J-15, J-16, J-17 · **Cross:** J-14, J-19, tester rotation.

**None may be resolved by me or by an agent.**

## 8. Consolidated package

- [**Complete Implementation Report**](M3/StudyForge-M3-Tasbeeh-Complete-Implementation-Report.md) — baseline, 39-item register, readiness, decision register, export manifest.
- [**Master Cline Prompt**](M3/StudyForge-M3-Tasbeeh-Master-Cline-Prompt.md) — the standalone agent brief.

A consolidated package **indexes** the feature handovers; it is **not** a second source of requirements. Authority order: [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) → [doc 03](../../03-SCREEN-INVENTORY.md) → [doc 19](../../19-FEATURE-MVVM-HANDOVER.md) → the feature handover → the consolidated report.

## 9. Evidence rules

Label every claim **Verified fact** · **Observed (frame)** · **Doc 03 description** · **Testing pending** · **Missing** · **Pending owner decision**. **Merged code and a green CI check do not establish runtime or end-to-end verification.** On Windows, CI is the build signal and every device, VoiceOver and RTL item is **NOT RUN**.

## 10. What "done" means for me

At least two of F06/F07/F13/F15 carry a real, tested, committed change under `202305409` · one file per commit with a Conventional subject · `check-lane.sh M3` exit 0 · nothing on `main`/`develop` · everything pushed to a `feat/Fxx-*` branch · `gh pr checks` green **quoted** · the planner still deterministic · satisfied TODO markers deleted in their own commit · my contribution log current · **and I can explain every line in the VIVA.**

## Sprint plan — 29 November → 5 December 2026 (final submission 5 Dec)

> **Start today.** Nothing here asks you to rebuild working code (`OWN-19`, `TASK-15`). Your F06 work is the most
> mature in the repository — protect it while extending it.

**Your features: F06 · F07 · F13 · shared F15.** Testing: F01, F11, F14.

| # | Work | Existing id / reference | Reuse (do not recreate) | Decision state |
|---|---|---|---|---|
| 1 | F06 availability grid round-trip (`F06-A`) | `F06-A` (proposed) + §9.5 `P01-B1/B5` | `StudyPlanWizardView`, `StudyPlanInput` | J-13 gated — grid, not overnight rules |
| 2 | F06 capacity arithmetic — weekly hours are a **target and a cap** | `F06-B` + `P01-B3/B4` | `StudyPlanner.plan(from:now:)` | default value **pending** — do not invent |
| 3 | F06 **never save an empty plan**; preserve the previous valid plan on failure | §9.5 `P01-B11/B12` | `StudyPlanStore` | none — **start now** |
| 4 | F06 determinism + the existing nine suites must stay green | F06 §16 tests | `StudyPlanWizardValidationTests`, `StudyPlanAvailabilityTests` | none |
| 5 | F07: one shared progress contract; **no assessment ≠ zero mastery** | §6.1 `P02-B1/B3/B4` | `ProgressCalculator`, `ProgressSnapshot`, `CohortSnapshot` | timezone **pending** |
| 6 | F07: dashboard + subject breakdown + weakness radar read that contract only | `F07-N2/N3/N4` | `ProgressDashboardView(Model)` | none |
| 7 | **F13: Option 2 — remove the two unenforced limit rows** | `P03-P1` (**preliminarily approved**; `Q14` recorded 28 Oct, formal approval not verified) | `PlanCompareView`, `PaymentViewModel`, `PaymentCatalogue` | **U1/U2** — implement the removal, invent no number |
| 8 | F13: allowance reserve → commit → release → reconcile; no charge for local/cache | §5.3 `P03-A4…A9` | `AICostGovernor`, `AIRouter` (already wired) | **U3** exact numbers |
| 9 | F13: keep the simulation honest; no real payment claim | §5.4 `P03-L4/L5` | `SimulatedTapGateway`, `PaymentGateway` | provider capability **pending** |
| 10 | F15: **H05 study path** + **H06 voice quiz** (yours) | F15 §26.2/§26.3 | `StudyPathView`, `CompanionVoiceQuizView` | engine conflict `CONFLICTING`; voice fallback required `P04-V1` |

**Hard rules that protect you:** `D29`/`D30` are **REJECTED** — never re-advertise them. No planner test may be weakened. `StudyPlanInput` is the single crossing point for `F06-A`. Do not add a second planner, session model or reminder scheduler.

**Daily objectives:** **29 Nov** items 3 and 4 committed · **30 Nov** items 1 and 2 · **1 Dec** items 5 and 6 · **2 Dec** item 7 (R25 Option 2) · **3 Dec** items 8, 9, 10 + regressions · **4 Dec** screenshots, RTL, AX5, demo · **5 Dec** submit.

**Dependencies:** F06 consumes **F01 profile goals (M1)** — a profile default must never overwrite an explicit plan value or a saved draft. F06 provides the study-time authority to **F07** and **F15**; F13 owns the allowance that F03/F04/F05/F15 consume. M2 owns H01–H04/H07–H08; agree any shared interface before changing it.

**Pass/fail to demonstrate:** no availability → cannot finalise, but a draft saves · 20 h requested in a 12 h-capable week → feasible plan or explicit shortfall · blocking a day restores its slots when unblocked · a failed generation leaves the previous plan readable · a new student sees *not yet measured*, never 0 % · the paywall no longer shows the two unenforced limits.

**Evidence:** one commit per file, contribution-log rows with hashes, pasted `xcodebuild` + suite output. **Figma simulation proves nothing about the app** (`TRACE-10`).

**Outside this sprint:** recurrence (`F06-F`, J-22), partial-plan policy (J-4), quiet-hours suppression policy (J-19), F07 export PDF polish, F15 path/voice polish.

---

## Design synchronization (M06) — start here

> Appended by the design-sync pass; nothing above changed. This block tells you where the **verified** design
> references for your features live, so a fresh Cline session can start from the repository alone.

| Feature | Verified refs | New frames | Specifications | Handover |
|---|---|---|---|---|
| F06 | 34 | 20 | `docs/design/specifications/f06/` | [F06-STUDY-PLANNER](../F06-STUDY-PLANNER.md) |
| F07 | 7 | 1 | `docs/design/specifications/f07/` | [F07-PROGRESS](../F07-PROGRESS.md) |
| F13 | 29 | 7 | `docs/design/specifications/f13/` | [F13-PAYMENTS](../F13-PAYMENTS.md) |
| F15 | 8 | 0 | `docs/design/specifications/f15/` | [F15-AI-COMPANION](../F15-AI-COMPANION.md) |

**Read these two first, then the handover section named "Verified design synchronization (M06)":**

- [`docs/design/DESIGN-MANIFEST.json`](../../design/DESIGN-MANIFEST.json) — feature → screen → node id → deep link
  → PNG → specification → approval status → conflicts.
- [`docs/design/README.md`](../../design/README.md) — naming conventions, approval semantics, what is **not** published.

**Unchanged and still binding:** your feature lane, your tester assignment and your documented tasks. Design
extraction is **not** approval; D29/D30 stay rejected; a frame that contradicts an approved requirement is listed
as *Figma Update Required* and the requirement wins.

<!-- MEMBER-REFRESH-2026-11-29 -->
## Reconciliation available (2026-11-29)

Feature reconciliation **§15** is now present in all 17 handovers. `docs/SWIFT-FILE-MAPPING.md` indexes **284**
Swift files (49 further files are shared and unassigned; 284 + 49 = 333 = the whole app target) and classes each
row as **`NEXT-STEP`** (the file itself records unfinished work, cited by file:line — **10** files) or
**`NOT ANALYSED`** (the requirement-by-requirement comparison has **not** been made — **274** files).
**`NOT ANALYSED` is not approval and not completeness.** An earlier revision of the same file used
`REUSE`/`COMPLETE`; those classes were **retracted** and must not be used. Read both before writing code.

Unchanged and not negotiable: ownership (`docs/02` + handover §3 only; `docs/22` is not in force), existing
task ids, tester assignments, repository-wide access, and the 68 project rules. Nothing here authorizes
recreating existing working code. `docs/design/ANNOTATION-1070-4-CORRECTION.md` lists the only dangling
repository references. Figma simulation is not implementation evidence.

<!-- FINAL-GATE-MEMBERS -->
## Final guidance (2026-11-29)

**The 10 TODO items in `docs/SWIFT-FILE-MAPPING.md` are evidence-backed tasks, not the remaining backlog.**
A feature with no TODO marker is **not** complete: requirements without a type, screens without a view, and
behaviours that deviate from a rule all produce no marker. Existing requirements, tasks, subtasks and parts
stay in force in full.

**F04:** the TODO at `FlashcardReviewViewModel.swift:119` keeps its historical M2 attribution; current
implementation belongs to **M5**, with M2 consulted on the SM-2 write path. Authorship is never transferred.

**Design status:** `H06 85:1094` is unverified and must be re-exported before use; the four F09 group-creation
frames have **no specification**; `946:30` is unresolved — implement nothing against it. Figma simulation is
not implementation evidence.

## Package 4 roadmap (2026-11-29)

Authority: [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../../IMPLEMENTATION-READINESS-2026-11-29.md) §3. **Assigned features (M3):** F06, F07, F13, F15 — per the authoritative ownership table (doc 02). **Queue items you own:** 2 of the ten. **Implementation order:** F06 (PR #165 time blocks, then close) → F07 remainder → F13 R25 → F15 shared boundary.

Readiness counts (refs / indexed files / pending approvals): F06 34/12/20 · F07 7/3/1 · F13 29/26/7 · F15 8/19/8.

**Do not read** a missing `TODO`, an existing screen, or a green build as completion. The proposed F02/F11/F12 reassignments remain **inactive**; D29 Exam Boost and D30 Study-to-Unlock remain **rejected**; task identifiers in `docs/23` remain **provisional**. For M3 the order above is mandatory: F06 → F07 → F13 → shared F15.

**Actionable breakdown:** the per-feature Tasks/Subtasks/Parts view is [`docs/IMPLEMENTATION-TASKS-2026-11-29.md`](../../IMPLEMENTATION-TASKS-2026-11-29.md) — it names provisional
`docs/23` identifiers where they exist, describes the rest without inventing IDs, and points at the handover

## Requirement-level registers (2026-11-30) — open these first

| Feature | Register | In one line |
|---|---|---|
| **F06** | `F06-STUDY-PLANNER.md` **§23** + **§25** (verification) | the reminder decorator **already implements** 30-min lead time, prefix-scoped cancellation, no-cancel-of-unrelated-F14 and "denied ⇒ nothing scheduled"; `StudyPlanViewModel.insufficientCapacity` **refuses and saves nothing**. **Still absent:** the time-block model (`WeeklyAvailabilityGrid` → 0 hits), the capacity *arithmetic*, block placement, collisions, month view. The **8 warning keys are merged and unused** |
| **F07** | `F07-PROGRESS.md` **§15** (and the §4 correction) | **the radar is built** — it is a section of `G10`, not a missing screen; weakness cards, goal bar and weekly bars render. **Genuinely absent:** `G10a`, `G12`, `G13`. `J-7` (what "earned" means) and `J-8` (export format) block the last two |
| **F13** | `F13-PAYMENTS.md` **§15** | R25 **confirmed unimplemented**: the four lines are still at `PaymentViewModel:157–158` and `PlanCompareView:45–46`. The allowance has `hasBudget`/`remaining`/`record` but **no reserve/commit/release** — so "two concurrent requests cannot both spend the last unit" is **not** guaranteed by the current shape. Do not invent a limit |
| **F15** | `F15-AI-COMPANION.md` **§27** | **two units are independent and unblocked today**: `AITier.swift:114` and `PromptTemplates.swift:22` (both tagged `TODO(M2 · F15)` and indexed under F11 — they are **F15** work). H05's total is **computed**, not hard-coded. H06 has no baseline view. Engine choice and the M2/M3 split are unapproved |

**Two corrections to carry forward:** the "four F09 group-creation frames with no specification" line was **right in
substance and is now precisely recorded** — the frames **exist as `design-only`, deferred, unpublished references**
(`950:137`, `2057:470`, `2057:575`, `2084:440`), so they have **no PNG, no specification and no approval**, and
`create(ownerName:)` exists in code without the "who can join"/"course" fields. The "F07 has no radar" line is
**retracted** — see F07 §15. **Nothing in these registers authorises a planner, session model, reminder scheduler,
allowance or streak weakening**; the nine existing F06 suites must stay green.


section holding each acceptance criterion.
