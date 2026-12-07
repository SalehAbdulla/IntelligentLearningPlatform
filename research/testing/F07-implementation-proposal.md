# F07 Progress Tracking — implementation proposal (read-only preflight)

**Status: NOTHING CREATED, NOTHING MODIFIED.** No branch, worktree, commit, push or PR exists for this
proposal. F07's app code was not touched. This document is the request.

Author: Tasbeeh Saeed (M3, 202305409) · 2 December 2026 · companion to `F06-tasbeeh.md` §32.12.

---

## 1. What F07 already is — measured, not assumed

F07 is **not** greenfield. It is among the more complete features in Group G, and any document calling it
"not built yet" is stale. Verified in the working tree:

| Layer | File | State |
|---|---|---|
| Model | `Core/Progress/ProgressSnapshot.swift` | ✅ `ProgressSnapshot`, `DailyActivity`, `SubjectProgress`, `TopicMastery` (with `isWeak`), computed `hasData`, `goalFraction`, `weakTopics`, `peakDayMinutes` |
| Maths | `Core/Progress/ProgressCalculator.swift` | ✅ snapshot, `activityDays`, `streak`, `currentWeek`, `minutesInCurrentWeek`, `quizStatistics`, `topicMastery`, `cardStatistics`, `masteryPercent`, `subjectProgress` |
| View model | `Features/Progress/ProgressDashboardViewModel.swift` | ✅ reads **all five** stores concurrently (`materials`, `decks`, `quizzes`, `studyPlans`, `profile`) and hands them to the calculator |
| Screen | `Features/Progress/ProgressDashboardView.swift` | ✅ stat row, weekly activity bars, goal bar, `SFRadarChart` topic map, weak-topic list, subjects-in-progress, empty state |
| Home | `Features/Progress/StudentHomeViewModel.swift` + `Features/Home/SignedInHomeView.swift` | ✅ shipped, PR #133 / `afd293f` |
| Tests | `ProgressCalculatorTests`, `ProgressSnapshotTests`, `ProgressDashboardViewModelTests` | ✅ three suites |

**F06 → F07 integration already exists at the model seam.**
`ProgressDashboardViewModel.load()` passes `plan: try await plans.first` into `ProgressInput`, and
`ProgressCalculator.subjectProgress(_:)` derives per-subject completion from that plan. So subject progress
and "hours this week" already read F06's plan.

**The branch state is settled.** `origin/feat/F07-student-home` has **zero** commits ahead of `develop` — it
was merged, and it is not a place to build. F07 needs a **new branch off current `develop`**.

---

## 2. The gap, against the approved screens

Screens from `docs/03` §G. "Design" = the frame the inventory names; **I have not re-opened Figma in this
preflight**, and I say so rather than implying I have.

| ID | Frame | Tier | Built | Missing |
|---|---|---|---|---|
| **G10** | `69_Progress_Dashboard_{M3}` | P0 | ✅ | Nothing identified against the inventory's element list |
| **G11** | `70_Progress_WeaknessRadar_{M3}` | P0 | ◐ | The **radar** and the weak-topic list exist. The two **actions** on each weak-topic card do **not**: *Make quiz* and *Add to plan* — which is the measure → adapt loop the screen exists for |
| **G12** | `71_Progress_Achievements_{M3}` | P1 | ✗ | Badge grid (earned colour / locked dimmed + unlock hint), streak calendar heatmap, next-milestone card. Nothing modelled, nothing drawn, no keys |
| **G13** | `72_Progress_ExportReport_{M3}` | P1 | ✗ | Export sheet: date-range picker, include-toggles, Share as PDF, success toast. Nothing modelled, nothing drawn, no keys |

**Behavioural gaps with no screen attached** — the real F07 work:

- `ProgressDashboardView` loads once and has **no refresh trigger**. Complete a session in F06 (G08 →
  *Mark done*), return to Progress, and the numbers are whatever they were. The loop *measure → adapt* is
  therefore **half-closed**: correct, but never re-taken. A marker can reproduce this in thirty seconds.
- `plans.first` takes the **first** plan the store returns, not the active one. With one plan this is
  invisible; with a replan history it is a coin toss.
- `weeklyGoalHours` comes from the profile via `try?` — correct and deliberate, but **untested** when the goal
  is absent, when it is 0, and when the week crosses a month boundary.

---

## 3. Missing business logic, precisely

| # | Gap | Where | Why it matters |
|---|---|---|---|
| 1 | No refresh after an F06 write | `ProgressDashboardView` | The dashboard can show stale numbers after the student acts on the plan it describes |
| 2 | `plans.first` is order-dependent | `ProgressDashboardViewModel.load()` | Nondeterministic subject progress once more than one plan exists |
| 3 | No "make a quiz from these weak topics" path | G11 | The screen's stated purpose |
| 4 | No "add these weak topics to the plan" path | G11 | Closes the loop back into F06's `StudyPlanStore` |
| 5 | No achievement model | G12 | Badges need a **rule** (streak ≥ n, mastery ≥ n, cards mastered ≥ n) before they need a view |
| 6 | No export model | G13 | A PDF needs a deterministic snapshot and a range, not a view |
| 7 | The radar's ≥ 3-axis guard lives in the **view** | `ProgressDashboardView.topics` | A guard in a view cannot be tested on Windows; it belongs in the snapshot as `canDrawRadar` |

---

## 4. Required tests

Named as they would be written, in the suite that already exists where possible.

| Suite | New cases |
|---|---|
| `ProgressCalculatorTests` | goal absent / goal 0 / goal exceeded; a week spanning a month boundary; `streak` across a DST shift (the seam `StudyPlanner` now has) |
| `ProgressSnapshotTests` | `canDrawRadar` false at 0/1/2 topics, true at 3; `weakTopics` ordering stable and deterministic |
| `ProgressDashboardViewModelTests` | a refresh after an F06 completion is observable; `plans.first` resolved deterministically with two plans |
| `ProgressWeakTopicActionTests` *(new)* | "make quiz" covers exactly the weak topics, bounded; "add to plan" writes **one** session and does not disturb completed ones — reusing `ReplanProposal`'s revalidation rather than inventing a second writer |
| `ProgressAchievementTests` *(new, G12)* | each badge fires at its boundary and not one unit below; a locked badge reports its unlock hint |
| `ProgressExportTests` *(new, G13)* | range selection inclusive at both ends and never empty; the exported snapshot is byte-identical for identical inputs |

**Executable on Windows:** every suite above except the three view ones is Foundation-only, so a
`tools/tests/f07/` harness can assert the maths, the radar guard, the badge rules and the export snapshot
**before** a PR — the same technique that produced F06's 362 assertions.

---

## 5. Proposed implementation tasks, in dependency order

One file and one commit per row, per `docs/12` rule 2.

| # | Task | Path | Type |
|---|---|---|---|
| 1 | Move the radar guard into the snapshot | `Core/Progress/ProgressSnapshot.swift` | feat |
| 2 | Resolve the active plan deterministically | `Core/Progress/ProgressCalculator.swift` | feat |
| 3 | Model a badge and its unlock rule | `Core/Progress/Achievement.swift` *(new)* | feat |
| 4 | Evaluate achievements against a snapshot | `Core/Progress/AchievementEvaluator.swift` *(new)* | feat |
| 5 | Model an export range and its contents | `Core/Progress/ProgressExport.swift` *(new)* | feat |
| 6 | Build the export document | `Core/Progress/ProgressExportBuilder.swift` *(new)* | feat |
| 7 | Refresh after an F06 write | `Features/Progress/ProgressDashboardViewModel.swift` | feat |
| 8 | The badge grid | `Features/Progress/ProgressAchievementsView.swift` *(new)* | feat |
| 9 | The streak heatmap | `Features/Progress/ProgressStreakHeatmap.swift` *(new)* | feat |
| 10 | The export sheet | `Features/Progress/ProgressExportView.swift` *(new)* | feat |
| 11 | Mount G11's two actions | `Features/Progress/ProgressDashboardView.swift` | feat |
| 12 | Mount achievements and export | `Features/Home/SignedInHomeView.swift` | feat |
| 13–18 | The six suites from §4 | `StudyForgeTests/…` | test |
| 19–21 | The Windows harness | `tools/tests/f07/{run.sh,typecheck.sh,F07Checks.swift}` | test |
| 22 | Evidence log | `research/testing/F07-tasbeeh.md` | docs |

**Deferred, with the reason.** *Make quiz* producing a **new** quiz needs F05's store contract confirmed:
`Core/Quizzes/` is **M2's** lane, so the write must cross an existing seam, not a new one. *Add to plan*
reuses F06's `ReplanProposal` rather than adding a second writer to `StudyPlanStore` — a second writer is
exactly the concurrency defect F06 §31.3 just removed.

**Localisation.** None of these tasks needs a new key to *work*; G12 and G13 will need keys to *speak*
(`progress.achievements.*`, `progress.export.*`). Those go to the owner in the same shape as §32.11 of the
F06 log — one patch, English-only, no second catalogue.

---

## 6. Branch and base — the approval request

```
Branch        feat/F07-progress-actions             (NEW — not created)
Base SHA      origin/develop @ 1bab7f41             (fetched 2 Dec 2026; re-resolve before creating)
Worktree      C:/Users/ABC/Desktop/ILP-F07-Progress (NEW — not created)
Sequence      1  git worktree add ../ILP-F07-Progress -b feat/F07-progress-actions origin/develop
              2  bash tools/check-lane.sh M3        # tools/ is refused until PR #173 is in the base
              3  rows 1-6, one file per commit, harness after each
              4  rows 7-12, parse-checked only
              5  rows 13-21
              6  open ONE PR against develop
```

**Base choice.** `origin/develop` — **not** `feat/ios-native-polish`, and **not** F06's branch. F07 reads
`StudyPlanStore` through the protocol, so it needs F06's *contract*, which `develop` already has, not F06's
source.

**The prerequisite is the same one F06 has.** `tools/check-lane.sh M3` on current `origin/develop` refuses
`tools/` outright, so a `tools/tests/f07/` harness cannot be committed until **PR #173** (which sets
`PROJECT_WIDE=1` for M3) is merged. Rows 1–18 do not depend on it; rows 19–21 do. **Start F07 now with rows
1–18 and add the harness the moment #173 lands** — do not wait for all of F06.

---

## 7. What I will NOT do without approval

Create the branch, create the worktree, modify any F07 file, add a key to the catalogue (owner-only), write
to `Core/Quizzes/` (M2's lane), or open the pull request.


