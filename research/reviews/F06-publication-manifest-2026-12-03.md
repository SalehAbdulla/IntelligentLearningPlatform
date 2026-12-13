# F06 — combined publication manifest (3 December 2026)

**One dependency-ordered list for the whole F06 batch.** Replaces the earlier "76 + 13 = 89" framing,
which did not survive being checked.

## 1. Why the old count was wrong

The 76 came from `9 production files + 62 @Test cases + 4 harness + 1 evidence diff`. **62 `@Test`
cases are not 62 commits.** Repository rule 2 (`tools/commit.sh`, docs/12 §4) is *one file per commit*,
and those 62 cases live inside 12 shared test files: the largest rule-2-compliant count for that group
is **12**, not 62. Adding the newer work on top of a number that was already inflated by 50 produced 89
"independent commits" that never existed.

The manifest below is **file-scoped**: one commit per file, dependency ordered. Its length is **33**.

## 2. The manifest

Legend — **L** = verdict from `tools/check-lane.sh M3` today. `IN` = inside M3's lane. `SHARED` =
modifiable, but the change is a required regression update. `BLOCKED` = `FORBIDDEN` until PR #173.

### Group A — planning core (no dependencies)

| # | Commit subject | File | L | Depends on |
|---|---|---|---|---|
| 1 | `feat(F06): give the planner one definition of a subject's available days` | `Core/Planning/StudyPlanner.swift` | IN | — |
| 2 | `feat(F06): make a plan change carry a store identity a reader can resolve` | `Core/Planning/StudyPlanStore.swift` | IN | — |
| 3 | `feat(F06): announce a durable write from the file store` | `Core/Planning/FileStudyPlanStore.swift` | IN | 2 |
| 4 | `feat(F06): announce a durable write from the in-memory store` | `Core/Planning/InMemoryStudyPlanStore.swift` | IN | 2 |
| 5 | `feat(F06): forward the decorator's notification identity in one hop` | `Core/Planning/ReminderSyncingStudyPlanStore.swift` | IN | 2 |

### Group B — scoped re-planning and additive planning

| # | Commit subject | File | L | Depends on |
|---|---|---|---|---|
| 6 | `feat(F06): name which sessions a re-plan targets` | `Core/Planning/ReplanRequest.swift` | IN | — |
| 7 | `feat(F06): propose a re-plan for a named scope` | `Core/Planning/ReplanProposal.swift` | IN | 1, 6 |
| 8 | `feat(F06): add study time to one subject without moving anything else` | `Core/Planning/AddStudyTime.swift` | IN | 1, 6 |

### Group C — screens and view model

| # | Commit subject | File | L | Depends on |
|---|---|---|---|---|
| 9 | `feat(F06): own the week, preview and add-time state in one view model` | `Features/StudyPlan/StudyPlanViewModel.swift` | IN | 2, 5, 7, 8 |
| 10 | `feat(F06): draw the week by time and refresh it when the store changes` | `Features/StudyPlan/StudyPlanWeekView.swift` | IN | 9 |
| 11 | `feat(F06): show what a re-plan would change before writing it` | `Features/StudyPlan/StudyPlanReplanPreviewView.swift` | IN | 9 |
| 12 | `feat(F06): add a session by hand with every refusal stated` | `Features/StudyPlan/StudyPlanAddSessionView.swift` | IN | 9 |

### Group D — regression suites (each depends on its subject only)

| # | Commit subject | File | L | Depends on |
|---|---|---|---|---|
| 14 | `test(F06): pin the placement fix and its two corrected expectations` | `StudyForgeTests/StudyPlanAvailabilityTests.swift` | SHARED | 1 |
| 15 | `test(F06): pin re-plan history preservation after the placement fix` | `StudyForgeTests/StudyPlanReplanHistoryTests.swift` | SHARED | 1 |
| 16 | `test(F06): pin the availability flow end to end` | `StudyForgeTests/StudyPlanAvailabilityFlowTests.swift` | IN | 9 |
| 17 | `test(F06): pin the planner's per-day placement` | `StudyForgeTests/StudyPlanPlannerPlacementTests.swift` | IN | 1 |
| 18 | `test(F06): pin the calendar's week state and selection` | `StudyForgeTests/StudyPlanCalendarStateTests.swift` | IN | 9 |
| 19 | `test(F06): pin scoped re-plan collisions` | `StudyForgeTests/StudyPlanReplanCollisionTests.swift` | IN | 7 |
| 20 | `test(F06): pin the re-plan preview order and refusals` | `StudyForgeTests/StudyPlanReplanPreviewTests.swift` | IN | 7, 9 |
| 21 | `test(F06): pin drag and reschedule refusals` | `StudyForgeTests/StudyPlanRescheduleTests.swift` | IN | 9 |
| 22 | `test(F06): pin the add-session sheet's ten rules` | `StudyForgeTests/StudyPlanAddSessionTests.swift` | IN | 9 |
| 23 | `test(F06): pin the store-change contract through a decorator` | `StudyForgeTests/StudyPlanStoreChangeTests.swift` | IN | 2, 5 |
| 24 | `test(F06): pin targeted re-planning through preview and confirmation` | `StudyForgeTests/StudyPlanTargetedReplanTests.swift` | IN | 7, 9 |
| 25 | `test(F06): prove requested extra minutes increase scheduled time` | `StudyForgeTests/StudyPlanAddTimeTests.swift` | IN | 8, 9 |

### Group E — executable harness (**BLOCKED until #173**)

| # | Commit subject | File | L | Depends on |
|---|---|---|---|---|
| 26 | `test(F06): add the app-error stub the harness needs` | `tools/tests/f06/AppErrorStub.swift` | BLOCKED | — |
| 27 | `chore(F06): compile every planning source in the harness` | `tools/tests/f06/run.sh` | BLOCKED | — |
| 28 | `chore(F06): type-check the planning core and the wizard view model` | `tools/tests/f06/typecheck.sh` | BLOCKED | — |
| 29 | `test(F06): execute 486 assertions over the real planning sources` | `tools/tests/f06/F06Checks.swift` | BLOCKED | 26, 27 |

### Group F — evidence

| # | Commit subject | File | L | Depends on |
|---|---|---|---|---|
| 30 | `docs(F06): record the store-change, scoped and additive planning work` | `research/testing/F06-tasbeeh.md` | IN | 29 |
| 31 | `docs(F06): audit the localisation keys against their consumers` | `research/reviews/F06-localisation-audit-2026-12-03.md` | IN | — |
| 32 | `docs(F06): publish the sanitised review packet for this batch` | `research/reviews/F06-review-packet-2026-12-03-sanitised.diff` | IN | 29 |
| 33 | `docs(F07): propose the progress-to-plan contract` | `research/testing/F07-implementation-proposal.md` | IN | — |

## 3. Overlaps reconciled

| Overlap | Resolution |
|---|---|
| `StudyPlanner.swift` carries both the placement rewrite **and** `availableDays` | one commit (#1). Splitting it would leave an intermediate commit that compiles a half-referenced helper; the harness compiles the file as a whole |
| `StudyPlanViewModel.swift` grew across three passes (week state, preview, add-time) | one commit (#9). Three would each be a partial type that fails to build until the last — every commit must be coherent |
| `StudyPlanStore.swift` appears in both the notification and contract stories | it **is** the contract (#2); nothing else in the chain duplicates it |
| `FileStudyPlanStore` / `InMemoryStudyPlanStore` look unrelated to notifications | they are the **posters** (#3, #4). Omitting them would leave the contract announcing nothing |
| The two SHARED test files are regression updates, not new coverage | #14/#15, placed immediately after the planner change they correct |
| "76 pending + 13 proposed = 89 independent commits" | **withdrawn.** 33 file-scoped commits. The gap is test *cases* counted as commits |

## 4. Withheld from publication — deliberately

| File | Why |
|---|---|
| `research/reviews/F06-review-packet-2026-12-02.diff` | unredacted; contains `tools/tests/f06` source. The **redacted** version is already published as `1af1e556`. |
| `research/reviews/F06-n5-targeted-2026-12-03.diff` | unredacted; 2 343 of its 4 820 lines are `F06Checks.swift`. Superseded by the sanitised packet (§32). |

Neither is deleted — both stay in the worktree as the local record. Publishing either would release the
content of a forbidden path, which is the lane restriction bypassed by another route.

## 6. The lane discrepancy — resolved file by file (4 December 2026)

The "29 in-lane commits" claim was made against the **resolved** guard (the policy PR #173 would install).
Measured against the **trusted** policy on `origin/develop`, six paths are outside M3's lane, so the
committable set is **27, not 29**.

| Path in the manifest | Verdict under `origin/develop` | Why |
|---|---|---|
| `StudyForgeTests/StudyPlanAvailabilityTests.swift` | **OUT OF LANE** | M3's `TOUCH` list on develop names `StudyPlannerTests.swift` but not this file; `DIRS` covers `Core/Planning/` and `Features/StudyPlan/` only |
| `StudyForgeTests/StudyPlanReplanHistoryTests.swift` | **OUT OF LANE** | same reason |
| `tools/tests/f06/AppErrorStub.swift` | **FORBIDDEN** | `tools/` is not in any M3 lane, and `check-lane.sh` refuses it by name |
| `tools/tests/f06/F06Checks.swift` | **FORBIDDEN** | as above |
| `tools/tests/f06/run.sh` | **FORBIDDEN** | as above |
| `tools/tests/f06/typecheck.sh` | **FORBIDDEN** | as above |

**Neither verdict is arguable from inside the branch.** `TOUCH` and `DIRS` are the trusted source, and
PR #173 (`chore/lane-1dec-allocation`) is the one-file correction that widens `DIRS` to
`ios/StudyForge/StudyForge/` and takes in `tools/tests/`. It is **open** (`mergeable_state: blocked`), so
the six paths stay out.

**Consequence for the batch:** groups A, B, C (now 6 files, `StudyPlanAddTimeView` added), D (10 in-lane
suites) and F (5 documents) are committable today = **27**; the two SHARED regression suites and the four
harness files wait for #173 = **6**.

### 6.1 The dirty tree is not the committed snapshot — checked

A passing harness over a dirty tree proves the tree compiles, not that an intermediate commit does. Two
things were checked instead:

| Check | Result |
|---|---|
| Does any in-lane commit depend on a blocked file to compile? | **No.** `StudyPlanAvailabilityTests` and `StudyPlanReplanHistoryTests` are both *modified* regression suites whose *subject* (`StudyPlanner`) is commit 1; the four harness files are leaf tools that nothing in `ios/` references |
| Is every commit's subject complete at that point? | **Yes for groups A–D, with one exception recorded**: `StudyPlanViewModel` (commit 9) references `AddStudyTimePlanner` (commit 8) and `ReplanProposal` (commit 7), both earlier. `StudyPlanAddTimeView` is commit **14** and depends on 9 — so the sheet, not the model, comes last |
| Swift-Testing suites referencing a type not yet committed | **No** — each suite names only types from commits ≤ its own position |

## 7. Add-study-time presentation — the gap closed in this pass

`AddStudyTimeRequest` had a model and view-model methods but **no screen**, which made G09 unable to show
any of its four outcomes. `Features/StudyPlan/StudyPlanAddTimeView.swift` now renders:

| Outcome | Rendered as |
|---|---|
| preview | `before → after` minutes plus the list of NEW sessions (subject, day, time, length) |
| insufficient capacity | the same comparison, plus `placed / requested` in minutes; **no Accept** |
| validation error | `xmark` card naming the offending subject or duration |
| confirmation result | the phase returns to `.idle` and the week refreshes; a refused write keeps the sheet open with the error |
| stale | "the plan changed" note, week untouched |

Reachable from `StudyPlanView`'s toolbar (⊕) and, in F07, from a weak topic's **Add to plan**.


1. **#173 merges** (Saleh) → Group E becomes committable and `check-lane.sh M3` returns clear.
2. Publish Groups A–F onto the **existing** `feat/F06-availability-grid` → updates **PR #176**. No new
   branch, no force-push, no rebase, no history rewrite.
3. Saleh merges #176 → `develop`. Then `feat/F06-calendar-month-view` merges `origin/develop` (never a
   rebase) and resolves exactly the **two** files in `F06-integration-packet.md` §2 → push → Saleh
   merges #175.
4. **Reminder hooks (owner handover):** `ReminderReconciliationCoordinator` already exists on
   **PR #177**. The three call sites are M1's (`App/RootView.swift`, the permission result handler, the
   preferences save path) — one line each, spelled out in
   `ReminderSyncingStudyPlanStore+Reconciling.swift` §"M1 wiring (PREPARED, NOT APPLIED)".
5. **Localisation (owner handover):** the audited **18**-key patch goes to the owner **after**
   `develop`'s `ar.lproj` deletion reaches the branch — `F06-localisation-audit-2026-12-03.md` §1 has
   the measured proof that an English-only key fails `check-strings.py` before that point.

| 13 | `feat(F06): mount the calendar, the add sheet and the change listener` | `Features/StudyPlan/StudyPlanView.swift` | IN | 9 |
