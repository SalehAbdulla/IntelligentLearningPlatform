# Sprint 1 — F06 Study Planning & F07 Progress Tracking

**Tasbeeh Saeed** · `202305409` · Section 01 · Group 03 · Development group M-D
**Sprint 1 report — 4 December 2026** (submission 5 Dec · individual demonstration 6 Dec)

---

## 1. Student information

| | |
|---|---|
| Name | Tasbeeh Saeed |
| Student ID | 202305409 |
| Section / Group | 01 / 03 |
| Development group | M-D |
| Git identity | `Tasbeeh Saeed <202305409@student.polytechnic.bh>` |
| Assigned features | **F06** Study Planning · **F07** Progress Tracking |

## 2. Sprint objectives

Deliver F06's planning loop (wizard → availability → generation → weekly/monthly calendar → session
actions → re-plan → add time) and F07's progress loop (dashboard → subject details → weakness analysis →
achievements → export), with the F06→F07 data contract proven rather than assumed, and every claim
labelled as *executed* or *not executed*.

## 3. Assigned features

| Feature | Screens | My role |
|---|---|---|
| F06 Study Planning | G01–G09, S05 | sole developer of this delivery |
| F07 Progress Tracking | G10, G10a, G11, G12, G13 | sole developer of this delivery |

## 4. Completed functionality

**F06** — weekly availability grid (7×18 cells, canonical slots), capacity calculation, planner
placement with per-day slot maths, collision prevention, insufficient-time warning, partial-plan flow,
G05 generating state, G06 weekly calendar, G07 monthly calendar (own branch), G08 session details,
G09 re-plan preview, S05 manual add-session (ten validation rules), drag & reschedule, **scoped
re-planning**, **additive study-time planning**, store-change notifications, reminder-reconciliation
seam (own branch).

**F07** — progress calculator (mastery, streak, minutes, per-subject, per-topic), twelve-week heatmap,
subject details, weakness radar + weak-topic list, **make-quiz adapter**, **add-to-plan**, achievements
with **new persistence**, deterministic export document, A4 PDF report, live refresh.

## 5. Personal contribution

I authored every F06 and F07 commit in this delivery. `.mailmap` was never altered, no other member's
commit was rewritten, and `develop`/`main` were never pushed to. The three defects below were found by
me and fixed by me; the two gaps were reported by review and closed in this sprint.

## 11. Testing and verification — what actually ran

| Command | Result | Class |
|---|---|---|
| `bash tools/tests/f06/run.sh` | **PASS — 486 assertions, 128 cases, 0 failures** | executed |
| `bash tools/tests/f07/run.sh` | **PASS — 71 assertions, 28 cases, 0 failures** | executed |
| F07 new-code harness — `ProgressExportFileStore` + `AddToPlanPlanner` | **PASS — 53 assertions, 0 failures** | executed |
| F06 ⇄ F07 seam adapter vs the real `Core/Planning` sources | **PASS — 8 assertions, 0 failures** | executed |
| F07 approved achievement rules + persistence boundaries | **PASS — 48 assertions, 0 failures** | executed |
| `bash tools/tests/f06/typecheck.sh` | **PASS — Core/Planning (19 files)** | executed |
| `bash tools/tests/f07/typecheck.sh` | **PASS — Core/Progress (6 files)** | executed |
| PDF layout harness (real sources) | **PASS — 45 assertions, 0 failures** (was 35; +10 pagination regressions) | executed |
| `python tools/check-strings.py` | **PASS — 923 keys × 1 language (English only)** | executed |
| `swiftc -parse` on 8 progress files + 4 suites | **exit 0** | grammar only |
| Swift-Testing suites — F07: 33 cases / 4 files; F06: 107 cases / 7 files | **written, NOT run** | not executed |
| iOS build / simulator / screenshots | **not run** | not executed |

**No iOS execution exists for this work.** The repository's required CI checks fail at account level
before any step runs (0 steps, no logs), and no macOS host is authorised to me. Every screenshot entry
in §6 is therefore marked **BLOCKED — capture on an authorised Mac**.

## 12. Integration between F06 and F07

| Direction | Contract | Status |
|---|---|---|
| F07 → F06 (scoped re-plan) | `ReplanRequest` → `beginReplan(_:)` → preview → `confirmReplan()` | implemented; writes once |
| F07 → F06 (add time) | `AddStudyTimeRequest` → `beginAddStudyTime(_:)` → preview → `confirmAddStudyTime()` | implemented; exactly one `store.add` |
| F07 → F06 (make quiz) | `WeaknessQuizRequest` → `WeaknessQuizPlanner.resolve` → F05's own generator | adapter implemented; F05 keeps the writer |
| F07 ↩ F06 (refresh) | `.studyPlanStoreDidChange` + `StudyPlanChangeScope.identity(of:)` | identity corrected, decorator forwards one hop |
| Single writer | `StudyPlanStore` | F07 never writes a plan |

## 13. Known limitations

1. **Nothing F06 is committed.** 27 in-lane commits are proposed; 6 paths (2 `OUT OF LANE`, 4
   `FORBIDDEN`) are blocked until **PR #173** merges. This is process, not code.
2. **No iOS runtime evidence.** No build, no simulator, no screenshots. The Windows harness proves
   `Core/Planning` and `Core/Progress` arithmetic; it does not link SwiftUI.
3. **46 Swift-Testing cases unexecuted** — they need the macOS runner.
4. **Add-time sheet has no approved copy.** It borrows four existing keys and documents the intended
   ones; the 18-key owner patch is prepared and **not applied**.
5. **Make Quiz needs a material that mentions the topic.** F05 has no "generate from topic" entry
   point, so a topic with no source reports `noSource` instead of inventing one.
6. **Achievement thresholds are unapproved.** They are supplied parameters, defaulting to empty in
   production.
7. **`ar.lproj` still exists on this branch.** An English-only key fails `check-strings.py` here

## 6. Screenshot capture matrix

**Every row is BLOCKED on an authorised iOS runtime.** No row is claimed as captured. Paths and
fixtures are exact so the capture is mechanical once a runner exists.

Common fixture: `-seedDemo` (fabricates a verified student — the app already ships this flag), subjects
*Maths* and *Physics*, availability 17:00–20:00 Mon–Thu, no exam dates.

| # | Feature | Screen (Figma) | Navigation path | Action | Expected | Result | Source | Filename |
|---|---|---|---|---|---|---|---|---|
| 1 | F06 wizard subjects | G01 `85:1984` | Plan → **+** → step 1 | add *Maths*, *Physics* | two chips, step 1/4 | BLOCKED | `StudyPlanWizardView` | `f06-01-wizard.png` |
| 2 | Deadline validation | G03 `85:2091` | wizard → step 3 | exam date in the past | row refused, nothing written | BLOCKED | `StudyPlanWizardViewModel` | `f06-02-deadline.png` |
| 3 | Availability grid | G02 `85:2015` | wizard → step 2 | tap 18:00+19:00 ×4 days | 8 cells, capacity readout | BLOCKED | `StudyPlanAvailabilityGridView` | `f06-03-availability.png` |
| 4 | Blocked day | G02 | wizard → step 2 | block Friday | Friday cells disabled | BLOCKED | `TimeBlockSelection` | `f06-04-blocked.png` |
| 5 | Insufficient time | G02 | wizard → step 2 | 1 h selected, 8 h requested | shortfall sheet, **nothing written** | BLOCKED | `StudyPlanShortfallView` | `f06-05-shortfall.png` |
| 6 | Generated plan | G05 `85:2153` | wizard → Generate | wait | generating state → week | BLOCKED | `StudyPlanGeneratingView` | `f06-06-generating.png` |
| 7 | Weekly calendar | G06 `85:2175` | Plan | none | time-positioned blocks, 7 columns | BLOCKED | `StudyPlanWeekView` | `f06-07-week.png` |
| 8 | Monthly calendar | G07 `85:2217` | Plan → Month | none | month grid, exam marker | BLOCKED (#175) | `StudyPlanMonthView` | `f06-08-month.png` |
| 9 | Session details | G08 | tap a block | none | Start / Reschedule / Skip / Done | BLOCKED | `StudySessionDetailView` | `f06-09-detail.png` |
| 10 | Manual add session | S05 | Plan → calendar+ | fill the sheet | preview card, Save enabled | BLOCKED | `StudyPlanAddSessionView` | `f06-10-add-session.png` |
| 11 | Collision rejection | S05 | as #10 | pick an occupied slot | issue list, Save disabled | BLOCKED | `ManualSessionValidator` | `f06-11-collision.png` |
| 12 | Re-plan preview | G09 `703:2` | Plan → Re-plan | none | ✓/= counts, before → after | BLOCKED | `StudyPlanReplanPreviewView` | `f06-12-replan.png` |
| 13 | Reschedule | G06 | drag a block | drop on a free slot | block moves, plan sorted | BLOCKED | `SessionRescheduler` | `f06-13-drag.png` |
| 14 | **Add time — success** | (no frame) | Plan → ⊕ | Maths, 60 min → Generate | **"30 min → 1 h 30 min"**, 2 new sessions | BLOCKED | `StudyPlanAddTimeView` | `f06-14-add-time-ok.png` |
| 15 | **Add time — no capacity** | (no frame) | as #14 | request 5 h | shortfall numbers, no Accept | BLOCKED | `AddStudyTimePlanner` | `f06-15-add-time-fail.png` |
| 16 | F07 dashboard | G10 `85:2237` | tab **Progress** | none | stats, bars, subjects, heatmap | BLOCKED | `ProgressDashboardView` | `f07-01-dashboard.png` |
| 17 | Subject details | G10a `1142:2` | tap a subject row | none | percent, completed/total, next | BLOCKED | `ProgressSubjectDetailView` | `f07-02-subject.png` |
| 18 | Heatmap | G10 | Progress (top) | none | 12 weeks shaded | BLOCKED | `ProgressStreakHeatmap` | `f07-03-heatmap.png` |
| 19 | Weakness radar | G11 `85:2291` | Progress → topics | none | ≥3-axis polygon + list | BLOCKED | `ProgressDashboardView` | `f07-04-radar.png` |
| 20 | **Make quiz** | G11 | weak topic → Make quiz | none | F05 generator seeded with the material | BLOCKED | `WeaknessQuizRequest` | `f07-05-make-quiz.png` |
| 21 | **Add to plan** | G11 | weak topic → Add to plan | Maths, +60 min | before → after, Confirm | BLOCKED | `StudyPlanAddTimeView` | `f07-06-add-to-plan.png` |
| 22 | Achievements | G12 `1152:2` | Progress → Achievements | none | locked + progress, unlocked + date | BLOCKED | `ProgressAchievementsView` | `f07-07-achievements.png` |
| 23 | Export report | G13 `1159:2` | Progress → Export | 30 days | period vs current labelled | BLOCKED | `ProgressExportView` | `f07-08-export.png` |
| 24 | Generated PDF | G13 | Export → Share | none | A4 page, `1 / 1` footer | BLOCKED | `ProgressExportPDFRenderer` | `f07-09-pdf.png` |
| 25 | Refresh after completion | G10 | complete in F06, return | none | numbers include it, no relaunch | BLOCKED | `ProgressDashboardViewModel` | `f07-10-refresh.png` |
| 26 | Empty state | G10 | `-seedEmpty` | none | no radar, no badges | BLOCKED | `ProgressSnapshot.empty` | `f07-11-empty.png` |
| 27 | Error state | G10 | force store failure | none | `SFErrorBanner` + Retry | BLOCKED | `SFErrorBanner` | `f07-12-error.png` |
| 28 | **Add to plan — preselected subject** (new) | G11 `85:2291` | subject details → Add to plan | tap *Maths* (spelling `maths` in the fixture) | F06's Add Study Time opens with **Maths** selected — the plan's spelling, not the tap's | BLOCKED (needs F06 on `develop` + 1 key) | `AddToPlanPlanner` | `f07-13-add-to-plan-preselect.png` |
| 29 | **Add to plan — unknown subject** (new) | G11 | subject details → Add to plan | plan has only *Maths*; intent names *Chemistry* | refused **before** navigation; the plan's subjects are named back | BLOCKED | `AddToPlanPlanner` | `f07-14-add-to-plan-refused.png` |
| 30 | **Export file released after the share** (new) | G13 | Export → Share → dismiss the export sheet | share the 30-day PDF, then close the sheet | PDF still readable **during** the grace window; deleted afterwards; a second export gets a new name | BLOCKED (share sheet is a device behaviour) | `ProgressExportFileStore` | `f07-15-export-lifecycle.png` |
| 31 | **Achievements — none yet** (new) | G12 `1152:2` | Progress → Achievements | `-seedEmpty` (0 streak, 0 cards, no subjects) | none | six badges **all locked**, every one showing progress | BLOCKED (needs 14 keys) | `AchievementCatalogue` | `f07-16-badges-none.png` |
| 32 | **Achievements — threshold reached** (new) | G12 | Progress → Achievements | 50 mastered cards | open the grid | `cards-50` **unlocked** with its earned date; `cards-250` still locked | BLOCKED | `AchievementCatalogue` | `f07-17-badges-one.png` |
| 33 | **Achievements — all six** (new) | G12 | Progress → Achievements | 40-day streak, 100 % subject, 300 cards | open the grid | six unlocked, dates shown, **no duplicates after pull-to-refresh** | BLOCKED | `AchievementCatalogue` | `f07-18-badges-all.png` |

**How to read a row.** *Action* carries the synthetic test data for that capture (the seeded fixture in the
paragraph above supplies the rest); *Expected* states the PASS condition, and where a row exists to prove a
refusal (#2, #5, #11, #15, #29) the PASS condition **is** the failure behaviour. No row is claimed as captured:
every `Result` is `BLOCKED`, which is why the sprint report has no screenshots section.



## 9. Integrated iOS build readiness

### 9.1 What the repository already produces — measured, not assumed

| Route | Finding |
|---|---|
| GitHub Actions artifacts | **only `xcodebuild-log`** (5 most recent, 2026-12-01, 210–274 KB). **No `.app`, `.ipa` or simulator archive has ever been uploaded.** |
| CI since 3 Dec | fails at **0 steps** — account-level billing lock, so no artifact can appear until it clears |
| macOS access authorised to me | **none** |
| Appetize | cannot compile Swift; it needs a prebuilt **simulator `StudyForge.app` ZIP**, not an IPA |
| Remote macOS services / university Mac | not accessed; no credentials, no purchase |

### 9.2 The single prerequisite

> **One authorised macOS host with Xcode 15+, this repository checked out, at the four snapshots below.**

Nothing else is needed: the project already builds unsigned in CI, `-seedDemo` already fabricates a
student, and every store is protocol-backed, so a demo needs no credentials.

**Exact source snapshots required for the integrated demo:**

| Tag | Worktree | Branch | Content |
|---|---|---|---|
| **A** | `ILP-F06-Avail` | `feat/F06-availability-grid` @ `1af1e556` + working tree | F06 core, week view, add time, notification contract |
| **B** | `ILP-F06-Month` | `feat/F06-calendar-month-view` @ `38617dd6` | G07 month screen (resolution: integration packet §2) |
| **C** | `ILP-F06-Reconcile` | `feat/F06-reminder-reconciliation` @ `85fe828d` | F14 reconciliation seam |
| **D** | `ILP-F07` | `feat/F07-progress-completion` @ `d6fd78cd` + working tree | F07 progress, achievements, export, adapters |

**Uncommitted changes included, declared:** A = 34 working-tree entries; D = 16. Both are reproduced by
`git status --porcelain` and captured in the review packets. The integration is a **read-only
composition** — no branch, no worktree, no merge is created by it.

### 9.3 Exact commands, once a Mac is authorised

```bash
# simulator build, unsigned, Debug
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj \
           -scheme StudyForge -configuration Debug \
           -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
           -derivedDataPath .build-dd CODE_SIGNING_ALLOWED=NO build

# Appetize-compatible package: a ZIP of the .app — NOT an IPA
cd .build-dd/Build/Products/Debug-iphonesimulator && zip -qry StudyForge-simulator.zip StudyForge.app

# screenshots, in matrix order
xcrun simctl boot "iPhone 15 Pro"
xcrun simctl install booted StudyForge.app
xcrun simctl launch booted <bundle-id> -seedDemo
xcrun simctl io booted screenshot f06-07-week.png
```

**Verify before any upload:** `file StudyForge.app/StudyForge` must report an **arm64 simulator** slice.

## 7. Files created and modified

**F06 (`feat/F06-availability-grid`)** — created: `ReplanRequest.swift`, `ReplanProposal.swift`,
`AddStudyTime.swift`, `StudyPlanWeekView.swift`, `StudyPlanReplanPreviewView.swift`,
`StudyPlanAddSessionView.swift`, **`StudyPlanAddTimeView.swift`**, 12 test suites, 4 harness files, 4
evidence documents. Modified: `StudyPlanStore`, `FileStudyPlanStore`, `InMemoryStudyPlanStore`,
`ReminderSyncingStudyPlanStore`, `StudyPlanner`, `StudyPlanViewModel`, `StudyPlanView`, 2 regression
suites.

**F07 (`feat/F07-progress-completion`)** — created: **`AchievementStore.swift`**,
**`WeaknessQuizRequest.swift`**, `ProgressStreakHeatmap.swift`, `ProgressSubjectDetailView.swift`,
`ProgressAchievementsView.swift`, five `ProgressExport*` files, 4 test suites. Modified:
`ProgressDashboardView`, `ProgressDashboardViewModel`, `Core/Planning/StudyPlanStore`,
`ReminderSyncingStudyPlanStore`, `FileStudyPlanStore`, `InMemoryStudyPlanStore`.

## 8. Technical implementation explanation

Four decisions carry the delivery, each because the obvious alternative was wrong:

1. **The planner counts slots per DAY, not per SUBJECT.** The old arithmetic was
   `occurrence / allowedDayCount` inside each subject's loop, so two subjects both produced 17:00 and
   every day double-booked. The counter moves outside the subject loop; a single-subject plan stays
   byte-identical, which is what makes the change safe to ship.
2. **Wall-clock instants, not elapsed offsets.** `date(bySettingHour:)` with a minute above 59 returns
   `nil` and the old code fell back to `?? now`, collapsing sessions onto one instant. `StudyDay.instant`
   rounds the minute *inside* the day, so 18:00 stays 18:00 across a DST boundary.
3. **One writer; re-read then write.** Every mutation re-reads the stored document, validates and writes
   once. The screen's cached copy is never trusted, because a sheet sits open while other surfaces write.
4. **Two different promises about time.** Scoped re-planning *redistributes* (total unchanged); add study
   time *increases* (total + `extraMinutes`). Separate types, no shared code path, and one test exists
   purely to assert that the first never grows the week.

## 10. Before and after

| Area | Before | After | Evidence |
|---|---|---|---|
| Start times | two subjects both 17:00 — 8 overlapping pairs measured | per-day slots; 0 overlaps | harness §1 |
| Session length | planner read `intensity.sessionMinutes`, ignoring G04 | reads `input.effectiveSessionMinutes`; `.refused` never reaches the division | harness |
| Deep plans | 11 identical timestamps measured | wall-clock constructor, DST-safe | harness |
| Writes | screen cached the plan and wrote it back | re-read → validate → write once | `confirmReplan`, `confirmAddStudyTime` |
| Dashboard | loaded once, never refreshed | `.task` + `.refreshable` + foreground + store change, one gate | `ProgressDashboardViewModel` |
| Plan lookup | `plans.first` (non-deterministic) | `activePlan`: latest `updatedAt`, then session, then id | harness P7/P8 |
| Store change | event carried the inner store; no reader could match it | identity resolved through the decorator, one hop, cycle-safe | harness §18 |
| Achievements | evaluation only, nothing kept | persisted per student, idempotent, earned instant preserved | harness P25–P28 |
| Add time | did not exist | implemented end to end; +60 min verifiably added | harness §20 |

## 12. Integration between F06 and F07

`AppContainer` hands every screen **one** `StudyPlanStore` — a
`ReminderSyncingStudyPlanStore(inner: FileStudyPlanStore())`. F07 reads it and writes only through F06's
view models. The change notification is raised by the storage layer and its identity is resolved through
`StudyPlanChangeScope.identity(of:)`, so a reader holding the decorator matches the event; a second
student's store is refused. `ProgressCalculator` counts `.completed` sessions only, so a skipped session
can never inflate study time.

An IPA carries a device binary and cannot run on Appetize.

### 9.4 Demo-only configuration, declared

| Item | Value | Status |
|---|---|---|
| `-seedDemo` student | synthetic, fabricated in-process | demo-only, compiled out of Release |
| `-seedEmpty` | empty snapshot for the empty state | demo-only |
| Achievement rules | `[]` in production; six proposed thresholds are **test fixtures only** | unapproved |
| Payments | simulated gateway in `.dev` | demo-only |
| Firebase | not required; stores are local-first | — |

No production integration is fabricated on this path.

   (proven); the patch must wait for `develop`'s deletion to arrive.
