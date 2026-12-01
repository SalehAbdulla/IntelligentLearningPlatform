# Implementation readiness — 17 features, 5 members (2026-11-29)

**What this document is.** The single reconciled readiness view for F01–F17, built from evidence already in the
repository: `docs/handover/F01…F17`, `docs/design/DESIGN-MANIFEST.json`, `docs/SWIFT-FILE-MAPPING.md`,
`docs/20-DECISION-REGISTER.md`, `docs/21-CROSS-FEATURE-CONTRACTS.md` and the 68 rules in `docs/24-PROJECT-RULES.md`.

**What it is not.** It does **not** claim implementation completeness. A feature with screens, files and green
compilation is **not** complete, and a feature without `TODO` markers is **not** verified — `docs/SWIFT-FILE-MAPPING.md`
records exactly ten places where the code itself states what is missing. Everything below is either a count from a
repository file or a pointer to one.

**Ownership** is the authoritative table (doc 02). The proposed **F02 / F11 / F12** reassignments remain
**inactive proposals** (`docs/22`), and `docs/23` identifiers stay **provisional**.

> **Dated correction, 1 Dec 2026.** The sentence above is superseded: the allocation **changed on 1 Dec 2026**
> ([doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md), [doc 25](25-OWNERSHIP-TRANSITION-2026-12-01.md)). The Owner column
> below was realigned for **F02 → M1**, **F04 → M2**, **F05 → M5** and **F11 → M2**; the other thirteen cells were
> already correct. **No count in this matrix changed** — `refs`, `canon`, `D-Only`, the approval split, `Files`,
> `Q` and `Rej.` are design and source measures, not ownership measures, so the **262-reference population and its
> 212 / 42 / 8 split are untouched**. `docs/23` identifiers remain **provisional**.

## 1. Readiness matrix

Four independent axes, never one number: **refs** = reference entries · **canon** = canonical screens ·
**D-Only** = design-only entries, which are *not screens* · **Pend. / Appr. / Not-Appr.** = the
`implementationApproval` split, which is about **implementation approval**, not design existence · **Files** =
rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, an index size and nothing more · **Q** = *self-declared*
source `TODO`s · **Rej.** = frames in the manifest's `rejected` array.

**212 + 42 + 8 = 262.** That is the whole population: 212 awaiting review, 42 approved references, 8 not approved.

| F | Owner | Feature | refs | canon | D-Only | Pend. | Appr. | Not-Appr. | Files | Q | Rej. |
|---|---|---|---|---|---|---|---|---|---|---|---|
| F01 | M1 | Authentication & role-based onboarding | 37 | 17 | 0 | 37 | 0 | 0 | 47 | 0 | 0 |
| F02 | **M1** | Material upload & course library | 11 | 11 | 0 | 11 | 0 | 0 | 12 | 0 | 0 |
| F03 | M2 | AI summary & notes generation | 11 | 7 | 2 | 11 | 0 | 0 | 22 | 0 | 0 |
| F04 | **M2** | Flashcards & spaced repetition | 10 | 9 | 0 | 10 | 0 | 0 | 13 | 1 | 0 |
| F05 | **M5** | Quiz generation & analytics | 10 | 9 | 0 | 10 | 0 | 0 | 10 | 0 | 0 |
| F06 | **M3** | Study plan & adaptive re-planning | 34 | 14 | 0 | 20 | 14 | 0 | 12 | 0 | 0 |
| F07 | **M3** | Progress tracking | 7 | 5 | 0 | 1 | 6 | 0 | 3 | 0 | 0 |
| F08 | M4 | Shared study folders | 20 | 7 | 3 | 20 | 0 | 0 | 8 | 0 | 0 |
| F09 | M4 | Group revision spaces | 13 | 9 | 1 | 13 | 0 | 0 | 14 | 2 | 0 |
| F10 | M4 | Resource bookmarking | 9 | 9 | 0 | 9 | 0 | 0 | 12 | 0 | 0 |
| F11 | **M2** | Tutor content studio | 21 | 10 | 0 | 21 | 0 | 0 | 32 | 0 | 0 |
| F12 | M5 | Admin content management | 17 | 9 | 0 | 9 | 0 | 8 | 14 | 0 | 0 |
| F13 | **M3** | Subscription & payments (Tap) | 29 | 9 | 0 | 7 | 22 | 0 | 26 | 0 | 5 |
| F14 | M1 | Notifications & reminders | 9 | 9 | 0 | 9 | 0 | 0 | 17 | 0 | 0 |
| F15 | **M2 + M3** | AI study companion | 8 | 8 | 0 | 8 | 0 | 0 | 19 | 2 | 0 |
| F16 | M5 | Admin-moderated group chat | 9 | 6 | 0 | 9 | 0 | 0 | 21 | 3 | 0 |
| F17 | M5 | Active recall space | 7 | 7 | 0 | 7 | 0 | 0 | 2 | 2 | 0 |

**Reading the four axes honestly.**

- **`refs` is design coverage, not delivery.** A feature with 8 references is not "8/8 done".
- **`Pend.` is a review status, not a defect** — 212 references are *verified but not yet approved*.
- **`Files` is an index size, and nothing more.** F07 shows three rows because the mapping indexes three files; the
  feature itself has `ProgressDashboardView.swift`, `ProgressDashboardViewModel.swift`, `StudentHomeViewModel.swift`
  and three test suites in `Features/Progress/` and `StudyForgeTests/`. Three rows is **not** evidence that F07 is
  nearly empty, and it must not be reported as such.
- **`Q = 0` means no `TODO` marker was found in the indexed files** — not that the feature is complete, and not that
  the backlog is empty.
- **F13's five rejected frames** are the D29 Exam Boost / D30 Study-to-Unlock family: excluded by decision.

### 1.1 What the 262 references actually are (added 2026-11-30)

`refs` counts **references**, not screens. Computed from `DESIGN-MANIFEST.json`:

| Axis | Values | Total |
|---|---|---|
| **`assetClass`** — the shape of the artefact | **155 canonical** (a documented screen) · **71 variant** (a state of a screen) · **30 supplementary** (supports a screen, is not one) · **6 design-only** (not a screen at all) | 262 |
| **`usageClass`** — what the artefact is *for* | **235 unclassified** (legacy reference, no evidence it shipped) · **17 sample** (populated demonstration content) · **6 test-only** (harnesses, never app screens) · **4 production** | 262 |

**Consequences for planning, stated because they have been misread:**

- **The implementation scope in screens is 155**, not 262 — and even that is an upper bound, because no frame is
  `APPROVED_REFERENCE` unless a handover links it (42 are; 212 are `PENDING_REVIEW`, 8 `NOT_APPROVED`).
- **17 `sample` frames are not screens.** They are the same screen with example data (F11 10 · F08 5 · F09 2). A member
  must not create a view per sample.
- **6 `test-only` frames are never shipped** (F03 2 · F08 3 · F09 1) and are `assetClass design-only`.
- **The 4 `production` frames are all F08** (`I03b`, `I03c`, `I06b`, `I02b`) — the folder edit/delete/access-denied/
  remove-member **states**. They close the design gap F08 §13 used to record, and they are **states of existing
  screens**, so they create **no new task** (`TASK-05`).
- **No frame has been shown to be a shipped screen on a device.** `production` is a usage classification, not runtime
  evidence; `usageClass` is *what the frame is for*, `implementationApproval` is *whether a handover may rely on it*, and
  neither is a build result.

### 1.2 Reconciled task-status matrix (2026-11-30) — every row sums to its unit count

**Unit = one register task, derived from each feature's own register** (F01 §14 · F02 §24 · F03 §25 · F04 §9/§14 ·
F05 §14 · F06 §23 · F07 §12/§15 · F08 §14 · F09 §14 · F10 §14 · F11 §14 · F12 §11/§14 · F13 §12/§15 · F14 §13 ·
F15 §7/§27 · F16 §9/§14 · F17 §9/§16). **Exactly one primary status per unit.** Decision blockers, dependencies,
design approval and testing status are recorded **separately below the table** — never as extra rows, and never as a
second status. **Rejected frames (D29/D30, 5) are not units.**

| F | Units | IC | IU | NI | P | M | BD | BDep | DOC | DUC | PNM | DD | Σ |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| F01 | 12 | · | 1 | · | 2 | · | 5 | 1 | 3 | · | · | · | **12** |
| F02 | 6 | · | 1 | · | 3 | 2 | · | · | · | · | · | · | **6** |
| F03 | 6 | · | 4 | · | 1 | 1 | · | · | · | · | · | · | **6** |
| F04 | 12 | · | 4 | · | 3 | 3 | 1 | · | 1 | · | · | · | **12** |
| F05 | 9 | · | 6 | · | 1 | 2 | · | · | · | · | · | · | **9** |
| F06 | 16 | 2 | 3 | · | 4 | 4 | 1 | · | · | 1 | 1 | · | **16** |
| F07 | 7 | · | 3 | · | 1 | 3 | · | · | · | · | · | · | **7** |
| F08 | 12 | · | 4 | · | 4 | 4 | · | · | · | · | · | · | **12** |
| F09 | 10 | · | 6 | · | 2 | 2 | · | · | · | · | · | · | **10** |
| F10 | 5 | · | 4 | · | 1 | · | · | · | · | · | · | · | **5** |
| F11 | 11 | · | 8 | · | 2 | 1 | · | · | · | · | · | · | **11** |
| F12 | 14 | · | 1 | · | 7 | 3 | 2 | · | 1 | · | · | · | **14** |
| F13 | 10 | 1 | 2 | · | 3 | · | 3 | · | · | · | · | 1 | **10** |
| F14 | 5 | · | 2 | · | 2 | 1 | · | · | · | · | · | · | **5** |
| F15 | 8 | · | 5 | · | 2 | 1 | · | · | · | · | · | · | **8** |
| F16 | 12 | · | · | · | 2 | 9 | · | · | 1 | · | · | · | **12** |
| F17 | 14 | · | · | 8 | 3 | 1 | · | 1 | 1 | · | · | · | **14** |
| **Σ** | **169** | **3** | **54** | **8** | **43** | **37** | **12** | **2** | **7** | **1** | **1** | **1** | **169** |

`IC` implemented, code + CI shown historically (runtime not re-run) · `IU` implemented, source read, never run ·
`NI` implemented but not integrated · `P` partial · `M` missing · `BD` blocked by a decision · `BDep` blocked by a
dependency · `DOC` documentation/evidence-only unit · `DUC` delivered, unconsumed · `PNM` published, not merged ·
`DD` delivered for demo only.

**Verified mechanically, not by eye:** a reconciliation script over these 17 rows printed `F01 12 12 OK … F17 14 14 OK`,
`TOTAL units 169 sum 169 OK`, `ALL ROWS RECONCILE`.

**F16's 13 → 12, explained:** the register has **13 ids**; `T-F16-01` is a **closed design-evidence row** (*"a
documentation/design-evidence item, not an implementation task … counted separately"*, `F16` §9), so it is **not** a unit.
**13 ids − 1 design-evidence row = 12 implementation units.** The id itself is preserved, not renumbered or deleted.

**F17's unit split, explained:** its 14 ids are **8 `NI`** (view/model work exists only on the branch), **3 `P`**
(single-deck filter, non-persistent learning steps, O05 copy), **1 `M`** (statistics), **1 `BDep`** (AppContainer wiring),
**1 `DOC`** (device verification). Nothing is counted twice and no status is inferred from a filename.

**Recorded separately — never as statuses:** 12 decision blockers (`BD` rows above map to `D1–D5`, `D1`, `F06-F`,
`J-7`, `J-8`, `F08-DC1`, `F12-D1`, `F12-D1` again for quota, `U4`) · 2 dependency blockers (`F07 B05`, `#165`) ·
design approval: **42 `APPROVED_REFERENCE`, 212 `PENDING_REVIEW`, 8 `NOT_APPROVED`** · testing: **0 of 169 units carries
a run executed during Package 5**; the 92 `StudyForgeTests` files are an **inventory**, and §1.3 records which bodies
were read.

**What this matrix is, and is not — read before quoting it.** It is a **unit-for-unit statement of what the registers
record**, not a register of officially approved tasks and **not** a backlog of work that is authorised. **Nine features
have no historical task identifier at all** (F02, F03, F05, F08, F09, F10, F11, F14, F15): their units are **register
headings authored during this audit**, preserved with their source section so nothing is lost, and the identifier gap is
recorded for the owner under `TASK-03`/`TASK-04`. The **72 `T-Fxx-nn` ids** (F01 12, F04 12, F12 14, F16 13, F17 14,
plus `T-F07-N1…N7`) are **historical identifiers**, preserved and never renumbered; `T-F16-01` is additionally a
**closed design-evidence row** carried separately and **not** counted as a unit. `docs/23`'s **151 provisional ids remain
inactive** and none is used here. **No row grants implementation authorisation:** 12 units are blocked by a decision and
2 by a dependency, and every `MISSING`/`PARTIAL` row is an instruction *only* within its own feature's approval status.

### 1.3 Verification status, stated precisely (2026-11-30)

Six different things have been called "tested" in this repository. They are not interchangeable, and only the first has
historical evidence behind it.

| Claim | Status | Evidence |
|---|---|---|
| **Historical automated suites passed in CI** | **TRUE for the merged PRs named in the handovers** | F06 `#151` 5/5, `#152` 5/5, `#165` run `42450771081` **SUCCESS, 956 tests**; Package 4 `46312875848`, `46312879866` iOS build+test **pass** — preserved as historical, attached to those SHAs, **not** a guarantee about today |
| **Current source inspected (Stage B)** | **TRUE** at file+symbol level | ~45 files, cited `file:line` in each register |
| **Test *bodies* inspected** | **PARTIAL — 9 of 92 files** | table below; the other 83 are **filenames only** |
| **Test filenames discovered** | **TRUE — 92** | `ls ios/StudyForge/StudyForgeTests` |
| **Tests re-run during Stage B** | **NO** | no macOS/simulator; nothing executed |
| **Simulator / device / VoiceOver / RTL / AX5** | **NOT PERFORMED** | no such evidence exists for any feature |

**The nine test bodies read in this pass** (case counts and names verified by reading the file):

| Suite | `@Test` | Named cases used as evidence |
|---|---|---|
| `StudyPlanWizardValidationTests` | **7** | `deadlineMinimumIsStartOfToday`, `yesterdayIsRejected` — matches F06 §23's "7 cases" |
| `StudyPlanAvailabilityTests` | **10** | blocked-day coverage — matches §23's "10 cases" |
| `StudyPlannerTests` | **14** | `isDeterministic`, `sessionCountFollowsIntensity`, `subjectsCycleEvenly` |
| `ProgressCalculatorTests` | **9** | `noActivityNoStreak`, `streakCountsRun`, `streakResetsAfterAGap`; **no test for "no assessment ≠ 0 %"** — hence F07 §15 records it unproven |
| `AICostGovernorResetTests` | **1** | `budgetResetIgnoresLastRequestDate` |
| `GroupModerationTests` | **16** | `theModeratorCanNeverBeRemoved`, `theModeratorCanNeverBeDemoted` |
| `RecallQueueTests` | **12** | queue ordering and limits |
| `SpacedRepetitionTests` | **6** | `firstReviewIsOneDay`, `secondReviewIsSixDays`, `intervalGrowsByEase` |
| `MaterialLibraryTests` | **9** | `emptyLibrary`, `searchMatchesTitleTagsAndText` |

**Consequences recorded, not glossed:** `#165`'s 956-test success does **not** verify availability (its model is absent
from the baseline: `grep WeeklyAvailabilityGrid|TimeSlot` → 0); F17's ≥48 tests are **branch-only**; **no suite asserts a
cross-feature contract end to end**; and **"not re-run" is not "failed"** — where a register says `IU`, the code was read
and a suite exists, but it was not executed.

### 1.4 Targeted source findings from the final pass (each changes an instruction)

> **How every `grep`-based finding in the registers must be read.** A keyword search is **evidence of a search, not proof
> of absence**: a capability implemented under another name, in another type, or behind a protocol will not be found. Every
> register finding that rests on a grep is therefore worded as *"no evidence in the file(s) searched"* — never as *"does
> not exist"* — and each names the scope searched so the owner can widen it. Only a read of the whole path, or a failing
> test, promotes a grep result to a verified absence.

| Finding | Evidence | Effect |
|---|---|---|
| **F06 collision prevention is absent** | `grep 'overlap\|conflict\|collision\|existing' Core/Planning/StudyPlanner.swift` → **0 hits** | `F06-E` stays **MISSING** |
| **F07's "not yet measured" is code-backed** | `ProgressSnapshot.hasData` (`:106`) → `ProgressDashboardViewModel.showsEmpty` (`:50`) | `G10`'s empty state exists; the rule still lacks a test |
| **F13 entitlement writes are server-only** | `FirestoreSubscriptionStore`: *"Cloud-Function-write-only … the two write methods therefore throw rather than pretend"* (`:10–11`, `:56–57`) | entitlement boundary **verified in code**; the webhook itself remains `NOT RUN` |
| **`CoachService` carries no raw material or audio** | read: the service returns `engineTier` and no store/save/audio call appears in the file | **One service, one file — not an application-wide privacy guarantee.** It is consistent with `PRIV-6`, but `PRIV-6` is a requirement on the whole routing path (`P04-R4`), and no grep can establish it. Recorded as *consistent*, never as *satisfied* |
| **Only F04 calls the shared scheduler** | `grep SpacedRepetition.nextState` → 2 hits, both `FlashcardReviewViewModel:92,112` | **C-04 cannot be violated yet** (F17 has no review path); O02/O03 must call `nextState` |
| **F09 creation frames are deferred, not absent** | manifest `deferred`: `950:137`, `2057:470`, `2057:575`, `2084:440` | F09 §14 records existence + non-publication + live-read limitation |

## 2. Self-declared `TODO` queue — a signal, not the backlog

Authority: `docs/SWIFT-FILE-MAPPING.md` §"The 10 genuine continuation items". Each row is a `TODO` **written in the
code by a named member**, with file and line. These ten are what the code itself declares missing; **they are not the
complete implementation backlog**, and a feature with none of them is not "finished".

The `TODO(Mx · Fnn)` tag records **who wrote the note**, which is not always the current owner: item 10 is
`TODO(M2 · F04)` inside an F04 file whose owner is **M5**. Treat the tag as history, the ownership table as authority.

| Member who wrote it | Items | Files named by the mapping |
|---|---|---|
| M2 | 3 | `AITier.swift:114`, `PromptTemplates.swift:22` (F15); `FlashcardReviewViewModel.swift:119` (F04) |
| M4 | 2 | `LiveQuizSession.swift:16`, `StudyGroup.swift:34` (F09) |
| M5 | 5 | `GroupModeration.swift:68/129/256` (F16); `RecallQueue.swift:141`, `RecallSettings.swift:51` (F17) |

`FirebaseBootstrap.swift:105`'s `fatalError` is a deliberate precondition guard and is **not** work.

## 3. Member roadmaps

Order inside each block is the implementation order; every step names the repository file that holds its evidence.
Nothing here is an effort estimate or a completion percentage.

### M1 — Saleh · F01, F11, F14 (owner; also merge, policy activation)

1. **F01** (47 indexed files, 37 refs, 0 queue items) — walk the auth/onboarding flow on device; the references are
   `PENDING_REVIEW`, so approval is a documentation action, not code.
2. **F11** (32 files, 21 refs) — Tutor studio: verify create/edit → publish → AI review queue against
   `docs/handover/F11-TUTOR.md` §7–§8.
3. **F14** (17 files, 9 refs) — notifications and Quiet Hours: confirm the scheduler honours the recorded quiet-hours
   conflict (F06 §9.4, J-19) before changing anything.
4. **Team-wide** — trusted-policy activation on `develop`, PR review/merge, and the `U1–U10` decisions in §4.

### M2 — Mohammed · F03, F05, shared F15

1. **F15 `AITier.swift:114`** — implement the tier engine behind the existing `AIProvider` seam (queue item 1).
2. **F15 `PromptTemplates.swift:22`** — `PromptTemplateStore` protocol plus a Firestore-backed store (item 2).
3. **F04 `FlashcardReviewViewModel.swift:119`** — track "Hard" separately from "correct" (item 10; SM-2
   correctness). **The `TODO(M2 · F04)` tag records that M2 wrote the note; F04 is owned by M5.** Coordinate the
   fix with M5 rather than treating the tag as an assignment.
4. **F03 / F05** — no queue items; verify summary grounding and quiz analytics against their handovers §7–§9.

### M3 — Tasbeeh · F06, F07, F13, shared F15 — **priority order: F06 → F07 → F13 → F15**

1. **F06** — exam-date rule, availability model, re-plan history and reminders are merged (#151–#154); **time
   blocks are open** (PR #165) and must land. F06 also carries the most flagged references (26) of any feature and a
   recorded quiet-hours conflict with F14 (J-19).
2. **F07** — **not** "nearly empty": `ProgressDashboardView`, `ProgressDashboardViewModel`, `StudentHomeViewModel`
   and three test suites exist. What the handover leaves open is the *breadth* (weakness radar G11, achievements G12,
   export G13) and the empty/error states, not the dashboard itself. Verify against F07 §7 before writing code.
3. **F13** — 26 indexed files, 29 refs, 5 rejected frames. **R25 has a documented decision and no implementation:**
   Q14 chose *Option 2* (stop advertising the two limits the app does not enforce) on 28 Oct, `0852bed` pinned the
   budget-reset behaviour with a test, and the Option-2 change itself was never written. `docs/09` therefore still
   records R25 as **open**, and it also needs the owner's formal sign-off — the decision is recorded, the work is not
   done. D29 and D30 stay rejected.
4. **F15 (shared M2 + M3) — five facts, kept apart.**
   • *Confirmed ownership:* F15 is shared (doc 02), and `T-F15-03` "study path and quiz-me (H05, H06)" is assigned to
     M3 in `docs/23` (§6, provisional).
   • *Existing implementation:* `Core/Coach/CoachPlanningService.swift` holds `CoachPlanningService`,
     `LocalCoachPlanner`, `StudyStep`, `StudyActivity`; `Features/Coach/StudyPathView.swift` and
     `StudyPathViewModel.swift` render the H05 surface. **All of it is authored by M1**, not by M3 or M2.
   • *Historical contribution:* M3 authored **0 of the 44** commits that touch `Features/Coach` or `Core/AI`. M3's F15
     artefacts are the frames `LF_77`/`LF_78` (H05/H06) and the handover reconciliation — real, and design work.
   • *Proposed boundary (not agreed):* M3 takes H05 path logic + H06 voice flow against M1's existing services; M2
     keeps H01–H04, H07, H08 and the tier/prompt seams.
   • *Unresolved:* whether `StudyPathViewModel`/`CoachPlanningService` stay M1's, and who implements H06 voice, which
     has **no** implementation yet. Agree both before either member writes F15 code.

### M4 — Shahad · F02, F08, F09, F10

1. **F09 `StudyGroup.swift:34`** — presence seam, `PresenceProvider` (item 7).
2. **F09 `LiveQuizSession.swift:16`** — reconnect/resync path (item 3).
3. **F08** (8 files, 20 refs, 3 design-only) — folder sharing and permissions; verify invite codes and member
   permissions.
4. **F02 / F10** — no queue items; verify library upload and bookmark collections against their handovers.

### M5 — Fatema · F04, F12, F16, F17

1. **F16 `GroupModeration.swift:68/129/256`** — localised action titles, `AppError` mapping, then the N01–N06 screens
   (items 4–6).
2. **F17 `RecallQueue.swift:141`, `RecallSettings.swift:51`** — build the O01 Recall Space on that queue, then its
   localised counters (items 8–9).
3. **F12** (14 files, 17 refs) — admin content management; verify the moderation queue wiring.
4. **F04** (13 files, 10 refs) — flashcards; land together with M2's SM-2 "Hard" fix (item 10).


## 4. Sequence to 5 December, decisions and limits

**Dependency order — not a calendar.** The dates below are the **published sprint boundaries in `docs/10`**, not
forecasts; no completion percentage, effort estimate or deadline is invented here.

| Step | Why it must come here | Who |
|---|---|---|
| 1 | **Trusted-policy activation on `develop`** — until it lands, the Commit Hygiene step judges this branch with the legacy vocabulary, which cannot pass `design(...)` or `ci(...)` (351 predicted message failures — a **local** prediction, not CI output). Separately, the **push** run used to fail one step *earlier*, before judging anything, because `JUDGE_HEAD` was never set on that path; that workflow defect is fixed in `.github/workflows/ios.yml` (2026-11-29) and is **not** a policy failure | M1 |
| 2 | **`U1–U10` decisions** (`docs/20` §11) — several gate F13/F14/F15 behaviour; they are *pending*, not approved | team |
| 3 | **The ten queue items** — each is a `TODO` the owning member wrote; they are the only evidence-backed code work | M2, M4, M5 |
| 4 | **F07 remainder** — dashboard, radar, achievements, export (M3) | M3 |
| 5 | **F06 time blocks** — PR #165 is open (M3) | M3 |
| 6 | **F13 R25** — either wire the two limits or stop advertising them (`docs/09` Q14 chose Option 2, unimplemented) | M3 |
| 7 | **F15 code boundary** — agree M2/M3 split before either writes code | M2 + M3 |
| 8 | **Reference approval** — 262 references are `PENDING_REVIEW`; approval is M1's documentation action | M1 |
| 9 | **Evidence + demo rehearsal** — tests, recordings, pass/fail scenarios | all |

**Parallel tracks.** M1 on F01/F11/F14 verification and policy; M2 on F15/F04; M4 on F09/F08; M5 on F16/F17/F12;
M3 on F06 → F07 → F13. No two members need the same file except M2/M3 on F15, which is why step 7 comes before any
F15 code.

**Integration contracts to honour** (`docs/21`, `C-01…C-13`): F13 entitlements ↔ F05/F11 AI quota; F14 notifications ↔
F06 sessions (Quiet Hours); F16 moderation ↔ F09 groups; F10 bookmarks ↔ F02 library. Changing one side of a contract
is a cross-feature decision, not a local edit.

**Demonstration scenarios** — required surface is the pass *and* fail path for each feature; the fail paths recorded in
the handovers are the ones to rehearse (denied permission, quota exhausted, offline/retry, empty state, invalid
input). Present Mode retesting of the prototype remains **deferred**.

**Deferred, non-critical:** the three commit-checker maintenance items (duplicate fixtures, header string, ANSI
parsing), and the 2634-path scratch hygiene pass.

**Pending decisions, explicitly not activated:** `U1–U10`; the F02/F11/F12 ownership proposal (`docs/22`); the
`docs/23` provisional identifiers; D29 Exam Boost and D30 Study-to-Unlock (**rejected**).

**Live Figma limits carried forward:** Cline has no Figma credentials in this environment, so the 19 untracked drafts
were not re-read, the 235 legacy references keep unverified live parity, `H06 85:1094` stays `PENDING_REVIEW`, and
annotation `1070:4` remains uncorrected. That is a statement about this tool's access only — not about the team's other
Figma access.

**What must not be read as readiness:** the absence of `TODO` markers, a keyword count, an existing screen, or a
successful compile. Only the ten-item queue, the handover §7–§9 rules, and executed tests count as evidence.

## 5. Daily roadmap, 29 November to 5 December 2026

*Written at 00:20 on **30 November 2026** (local), so the 29 November row is history and five days remain to the
5 December deadline.*

**Assumptions, stated so they can be challenged:** (a) M1 activates the trusted policy on `develop` first, because every
PR check stays red until then; (b) PR #165 merges, otherwise F06 time blocks slip a day; (c) the ten source `TODO`s plus the itemised handover sections are the *starting* code queue, **not** a complete
backlog, and nothing outside them is invented; (d) no new scope — D29 and D30 stay
rejected; (e) the 5 December date is the submission deadline in `docs/10`, not an estimate. **No completion percentage
appears anywhere in this table.**

| Date | Implementation | Testing | Coordination | Demo / submission |
|---|---|---|---|---|
| **29 Nov (Sun)** | Documentation reconciliation (this package); CI `JUDGE_HEAD` fix prepared | docs/whitespace/link checks | M1: policy activation PR; review the README/AGENTS split | — |
| **30 Nov (Mon)** | M3 **F06** time blocks (#165) · M2 **F15** tier engine · M4 **F09** presence seam · M5 **F16** localised titles | unit tests per change | M1 reviews; F15 M2/M3 boundary agreed **before** any F15 code | demo script outline |
| **1 Dec (Tue)** | M3 **F07** breadth (radar/achievements/export) · M2 **F15** prompt store · M4 **F09** reconnect/resync · M5 **F16** `AppError` mapping | targeted tests; CI green required to merge | contract check F16↔F09 | failing-path list |
| **2 Dec (Wed)** | M3 **F13** R25 Option 2 · M5 **F17** O01 recalled space · M2+M5 **F04** SM-2 "Hard" · M1 **F01/F11** device pass | unit + integration | R25 sign-off from M1; `U1–U10` decisions closed or explicitly deferred | screenshots for evidence |
| **3 Dec (Thu)** | integration pass: F06↔F14 quiet hours, F13↔F05/F11 quota, F16↔F09 moderation | full test run; regression on touched suites | M1 merge queue; PR bodies carry evidence | rehearsal 1 |
| **4 Dec (Fri)** | only critical fixes | pass **and** fail scenarios executed and recorded | final review; freeze documentation | rehearsal 2 + fallback plan |
| **5 Dec (Sat)** | no new code | final verification of the submission pack | submission owner signs off | **submit** |

**M3 order is fixed: F06 → F07 → F13 → shared F15.** If a day is lost, F15 is the first thing dropped, then F13's
Option-2 copy change; F06 and F07 are not negotiable for the demonstration.

## 6. CI state after the `JUDGE_HEAD` fix — verified from GitHub Actions logs

The push-path workflow defect (`JUDGE_HEAD: unbound variable`, which killed one of the two runs on `19230b77` before a
single commit was judged) is **fixed, published and verified**. Fix commits `3979bc8d` (`.github/workflows/ios.yml`) and
`46712ef9` (this documentation) are on the branch; runs inspected on `46712ef9`:

| Run | Event | Commit hygiene | iOS build and test |
|---|---|---|---|
| **`46311069776`** | push | fail — **judged 810 commits** | **pass** (4 m 39 s) |
| **`46311075416`** | pull_request | fail — **judged 810 commits** | **pass** (4 m 16 s) |

What the logs establish, on both events: the workflow **reaches the checker** (`range : origin/develop..46712ef9…`,
`810 non-merge commits, 810 distinct`) instead of crashing; **351 message failures** — **now confirmed by CI output**,
no longer only a local prediction; **identity failures 0**; **design/mode failures 0**; **lane validation
NOT REACHED** (the run stops at the message verdict, so the lane guard is never evaluated — it must **not** be reported
as passing); automated **iOS build and test passed on both runs**. Manual macOS verification is still outstanding and
remains M1's.

**Official policy activation remains exclusively Saleh's** (maintainer, `develop`). Until it lands, a red Commit
Hygiene check is the expected, documented outcome and not a defect in this branch.
