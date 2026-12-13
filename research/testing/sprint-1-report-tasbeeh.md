# Sprint 1 — F06 Study Planning & F07 Progress Tracking

**Tasbeeh Saeed** · `202305409` · Section 01 · Group 03 · Development group M-D
**Sprint 1 report — 4 December 2026** (submission 5 Dec · individual demonstration 6 Dec)
**Course** IT8108 Mobile Programming · Semester 1, 2026/2027 · Tutors: Haetham Alhaddad (Coordinator), Ghassan AlShajjar

---

## 0. How this document meets the Sprint 1 assessment

The course's *Sprint Assessment Guidelines* (IT8108, Sem 1 2026/2027) set three requirements for every
sprint. This section states where each is answered, so a marker does not have to hunt.

| Requirement (quoted from the guidelines) | Where it is answered |
|---|---|
| **"In-Person Individual Explanation"** — explain what *you personally* worked on, show the work, explain how it supports the project, answer questions, *"demonstrate that they understand the work they are claiming"* | §5 (what I personally did, including the three defects I found and fixed), §13 (technical explanation in my own words), and the companion `lecturer-demo-guide-tasbeeh.md` which scripts the 12-minute walkthrough |
| **"Sprint Moodle Submission"** — *"evidence of what they completed"*, matching the in-person assessment | §6 (what actually ran, with exact counts and the commands), §12 (files created and modified), §14 (before → after, with evidence) |
| **"Meaningful Project Contribution"** — relevant, real progress, substantial, *clearly shows what the individual student contributed* | §5, §12 and §16 (commit manifest with SHAs and authorship) |
| **"Attendance & Submission Requirement"** — both are required, missing either scores 0 | Process, not documentation: I attend the individual session *and* upload this document |

Two further course documents are relevant and are answered explicitly:

- **Project Demonstration (60%, LO1/LO2/LO3), due 31 Dec 2026 23:55** — the demonstration must run on the
  **iOS Simulator** in Xcode, with a `README` displayed and evaluated, and *every* member speaking. §10
  gives the exact clone/build/launch path required to reach that state, and §15 states plainly what
  cannot yet be shown.
- **"The Xcode project must be built without warnings or errors"** — I have **not** built it. There is no
  macOS host authorised to me and CI is billing-locked (verified annotation in §6). This is stated as a
  limitation, not worked around.

### The one-sentence summary for the marker

> I built F06's planning loop and F07's progress loop; found and fixed three real defects in code I
> inherited; added a capability that did not exist (asking for **more** study time, kept strictly separate
> from re-planning); and executed **486 F06 assertions and 99 F07 assertions on Windows with zero
> failures** — 493 is the *projected* figure for an integrated tree and **was never executed** — but
> **nothing has
> run on iOS**, because I have no Mac and the required CI checks never start. I will not claim otherwise.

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

## 6. Testing and verification — what actually ran

| Command | Result | Class |
|---|---|---|
| `bash tools/tests/f06/run.sh` | **PASS — 486 assertions, 128 cases, 0 failures**, executed on `feat/F06-availability-grid`. The **493** often quoted for the integrated month branch is **projected, not executed**: `tools/tests/f06_patched/run.sh` refuses because it needs `Core/Planning/AddStudyTimePreselection.swift`, which exists only on `feat/F06-calendar-month-view`, and that branch carries no harness | executed (486) / **not executed** (493) |
| `bash tools/tests/f07/run.sh` | **PASS — 99 assertions, 36 cases, 0 failures** | executed |
| F07 new-code harness — `ProgressExportFileStore` + `AddToPlanPlanner` | **PASS — 53 assertions, 0 failures** | executed |
| F06 ⇄ F07 seam adapter vs the real `Core/Planning` sources | **PASS — 8 assertions, 0 failures** | executed |
| F07 approved achievement rules + persistence boundaries | **PASS — 48 assertions, 0 failures** | executed |
| `bash tools/tests/f06/typecheck.sh` | **PASS — Core/Planning (19 files) + L10n + wizard VM** | executed |
| `bash tools/tests/f07/typecheck.sh` | **PASS — Core/Progress (10 files) + StudyPlan/StudyPlanner** | executed |
| PDF layout harness (real sources) | **PASS — 45 assertions, 0 failures** (was 35; +10 pagination regressions) | executed |
| `python tools/check-strings.py` | **PASS — 923 keys × 1 language (English only)** | executed |
| `swiftc -parse` on 8 progress files + 5 suites | **exit 0** | grammar only |
| Swift-Testing suites — measured 4 Dec 2026: **83 cases / 11 `Progress*` files** + **72 cases / 7 `StudyPlan*` files** = **155 authored cases** | **written, NOT run** (parse-checked only) | not executed |
| iOS build / simulator / screenshots | **not run** | not executed |

**What the Windows harness does and does not compile.** `tools/tests/f07/run.sh` compiles and EXECUTES the
real `Core/Progress` sources — the Make Quiz route, its presenter and the Add to Plan seam — with the model
shapes stubbed. It does **not** compile the SwiftUI views: there is no SwiftUI module on Windows, so
`ProgressDashboardView`, `ProgressSubjectDetailView` and `ProgressMakeQuizSheet` are `swiftc -parse`d for
grammar only and are covered by the Swift Testing suites on the macOS runner. The F06 harness is narrower
still — it never compiles the wizard view model; that is `tools/tests/f06/typecheck.sh`, and it type-checks
rather than builds.

**No iOS execution exists for this work.** The repository's required CI checks fail at account level
before any step runs (0 steps, no logs), and no macOS host is authorised to me. Every screenshot entry
in §9 is therefore marked **BLOCKED — capture on an authorised Mac**.

## 7. Integration between F06 and F07

| Direction | Contract | Status |
|---|---|---|
| F07 → F06 (scoped re-plan) | `ReplanRequest` → `beginReplan(_:)` → preview → `confirmReplan()` | implemented; writes once |
| F07 → F06 (add time) | `AddStudyTimeRequest` → `beginAddStudyTime(_:)` → preview → `confirmAddStudyTime()` | implemented; exactly one `store.add` |
| F07 → F06 (make quiz) | `WeaknessQuizRequest` → `WeaknessQuizPlanner.resolve` → F05's own generator | adapter implemented; F05 keeps the writer |
| F07 ↩ F06 (refresh) | `.studyPlanStoreDidChange` + `StudyPlanChangeScope.identity(of:)` | identity corrected, decorator forwards one hop |
| Single writer | `StudyPlanStore` | F07 never writes a plan |

## 8. Known limitations

1. **The two F06 integration merges are published on their feature branches — they are just not merged into
   `develop`.** Verified with `git branch -r --contains`: `196d347c` (*merge develop into the availability
   branch*) is reachable from `origin/feat/F06-availability-grid` **and** `origin/feat/F06-calendar-month-view`;
   `3a7c1561` (*merge the availability branch into the calendar month branch*) is reachable from
   `origin/feat/F06-calendar-month-view`. So a fresh clone **does** contain both. What remains unpublished is the
   **F06×F07 combined integration**, which exists only as a verified dry-run tree — merging it into `develop` and
   opening a PR is the owner's decision (decision D26).
2. **No iOS runtime evidence.** No build, no simulator, no screenshots. The Windows harnesses prove
   `Core/Planning` and `Core/Progress` arithmetic; they never link SwiftUI.
3. **46 Swift-Testing cases unexecuted** — they need the macOS runner. `ProgressMakeQuizPresenterTests` (8
   cases) is new and is likewise written-not-run; its identical logic **is** executed by
   `tools/tests/f07/run.sh` P29–P33.
4. **Add-time sheet has no approved copy.** It borrows four existing keys and documents the intended ones;
   the owner patch is prepared and **not applied**.
5. **Make Quiz needs a material that mentions the topic.** F05 has no "generate from topic" entry point.
   Verified against F05's own source: `QuizGenerateViewModel.init` takes `initialMaterial: Material?` and
   `generate()` calls `router.makeQuiz(QuizRequest(context:…))` from that material's text — there is **no
   topic-only generation path anywhere in F05**. F07 therefore reports `noSource` for a topic no material
   covers, rather than inventing one. This is a capability limit of the integration, not a defect.
6. **Achievement thresholds are no longer unapproved — but the copy is.** The six rules are
   `AchievementCatalogue.approved` (approved 4 December 2026). The 20 catalogue keys below are **prepared
   and not applied**, so a badge's accessibility label currently reads its key name.
7. **`ar.lproj` still exists on this branch.** An English-only key fails `check-strings.py` here; it passes
   on `develop`, where the Arabic bundle was consolidated.
8. **The 20 localization keys are not applied.** `Core/Localisation/L10n.swift` and the `.strings` files
   are owner-lane. The exact patch is in `research/testing/F07-OWNER-READY-PATCH-2026-12-04.md` §5.

## 9. Screenshot capture matrix

**Every row is BLOCKED on an authorised iOS runtime.** No row is claimed as captured. Paths and
fixtures are exact so the capture is mechanical once a runner exists.

Common fixture: `-seedDemo` (fabricates a verified student with a finished profile and a populated library — the
app already ships this flag), subjects *Maths* and *Physics*, availability 17:00–20:00 Mon–Thu, no exam dates.
**`-seedDemo` seeds no plan**, so every F06 row below requires creating the plan with the wizard **in the same
session** — the in-memory store loses it on relaunch.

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
| 22 | Achievements | G12 `1152:2` | Progress (below Subjects) — **mounted 4 Dec** | none | six badges, locked + progress, unlocked + date | BLOCKED (grid reachable; copy needs keys) | `ProgressAchievementsView` | `f07-07-achievements.png` |
| 23 | Export report | G13 `1159:2` | Progress → Export | 30 days | period vs current labelled | BLOCKED | `ProgressExportView` | `f07-08-export.png` |
| 24 | Generated PDF | G13 | Export → Share | none | A4 page, `1 / 1` footer | BLOCKED | `ProgressExportPDFRenderer` | `f07-09-pdf.png` |
| 25 | Refresh after completion | G10 | complete in F06, return | none | numbers include it, no relaunch | BLOCKED | `ProgressDashboardViewModel` | `f07-10-refresh.png` |
| 26 | Empty state | G10 | no supported launch argument — reach it by state, not seeding (§10.2) | none | no radar, no badges | BLOCKED | `ProgressSnapshot.empty` | `f07-11-empty.png` |
| 27 | Error state | G10 | force store failure | none | `SFErrorBanner` + Retry | BLOCKED | `SFErrorBanner` | `f07-12-error.png` |
| 28 | **Add to plan — preselected subject** (new) | G11 `85:2291` | subject details → Add to plan | tap *Maths* (spelling `maths` in the fixture) | F06's Add Study Time opens with **Maths** selected — the plan's spelling, not the tap's | BLOCKED (needs F06 on `develop` + 1 key) | `AddToPlanPlanner` | `f07-13-add-to-plan-preselect.png` |
| 29 | **Add to plan — unknown subject** (new) | G11 | subject details → Add to plan | plan has only *Maths*; intent names *Chemistry* | refused **before** navigation; the plan's subjects are named back | BLOCKED | `AddToPlanPlanner` | `f07-14-add-to-plan-refused.png` |
| 30 | **Export file released after the share** (new) | G13 | Export → Share → dismiss the export sheet | share the 30-day PDF, then close the sheet | PDF still readable **during** the grace window; deleted afterwards; a second export gets a new name | BLOCKED (share sheet is a device behaviour) | `ProgressExportFileStore` | `f07-15-export-lifecycle.png` |
| 31 | **Achievements — none yet** (new) | G12 `1152:2` | Progress (below Subjects) | an account with 0 streak, 0 cards and no subjects — **not** a launch argument (§10.2) | six badges **all locked**, every one showing progress | BLOCKED for capture. The grid consumes **12** badge keys; all 12 are defined from `4b1a2a97`. The owner's Patch 4 defines **20** in total (those 12 + `title` + `empty` + 3 `progress.export` + `makeQuiz` + `addToPlan`), of which the other 8 are **not consumed yet** | `AchievementCatalogue` | `f07-16-badges-none.png` |
| 32 | **Achievements — threshold reached** (new) | G12 | Progress → Achievements | 50 mastered cards | open the grid | `cards-50` **unlocked** with its earned date; `cards-250` still locked | BLOCKED | `AchievementCatalogue` | `f07-17-badges-one.png` |
| 33 | **Achievements — all six** (new) | G12 | Progress → Achievements | 40-day streak, 100 % subject, 300 cards | open the grid | six unlocked, dates shown, **no duplicates after pull-to-refresh** | BLOCKED | `AchievementCatalogue` | `f07-18-badges-all.png` |

**How to read a row.** *Action* carries the synthetic test data for that capture (the seeded fixture in the
paragraph above supplies the rest); *Expected* states the PASS condition, and where a row exists to prove a
refusal (#2, #5, #11, #15, #29) the PASS condition **is** the failure behaviour. No row is claimed as captured:
every `Result` is `BLOCKED`, which is why the sprint report has no screenshots section.



## 10. How to clone, build and launch

**Added 4 December 2026.** The earlier revision jumped straight to `xcodebuild` and assumed the reader
already had a checkout, which is the one step a marker or a lecturer cannot infer. Every command below is
written to be pasted in order; the verification column says how you know it worked.

### 10.1 Clone and check out

```bash
git clone https://github.com/SalehAbdulla/IntelligentLearningPlatform.git
cd IntelligentLearningPlatform
git fetch --all

# The branch this report describes. Shas are in §12. Use the REMOTE name, so the local branch
# tracks origin and cannot silently be a stale local copy.
git checkout -b feat/F07-progress-completion origin/feat/F07-progress-completion
```

| Step | Verify |
|---|---|
| clone | `git log -1 --format=%H` prints a 40-character sha |
| fetch | `git branch -r` lists `origin/feat/F07-progress-completion` |
| checkout | `git status` reports `nothing to commit, working tree clean` |

The repository convention is one worktree per branch (`docs/18-WINDOWS-CONTRIBUTING.md`). If you already
have the main clone, the same checkout is:

```bash
git worktree add ../ILP-F07 feat/F07-progress-completion
```

### 10.1.1 Run the verification that needs no Mac — **and why a clone cannot**

> **Corrected 4 December 2026.** The four commands below were previously presented as reproducible from a
> clean clone. **They are not.** `tools/tests/f06/` and `tools/tests/f07/` are **not on GitHub**: they exist
> only as untracked files in my Windows worktrees, because `tools/` is refused to a member lane until
> **PR #173** lands the 1 December allocation, and these files are additionally a scratch harness rather than
> a repository deliverable. The results they produced are recorded evidence; a reader with the clone cannot
> re-execute them.

```bash
bash tools/tests/f06/run.sh        # F06 core → 486 executed on the availability branch; 493 projected, NOT executed
bash tools/tests/f06/typecheck.sh  # + L10n + wizard VM    → type-check
bash tools/tests/f07/run.sh        # F07 progress core     → 99 assertions, executed
bash tools/tests/f07/typecheck.sh  # F07 core              → type-check
```

Requires the Swift toolchain (`swiftc`) **and** the untracked `tools/tests/` tree, on Windows, Linux or macOS;
no Xcode, no simulator, no network. A missing toolchain exits 2 with that sentence rather than failing an
assertion.

**What the Mac can run instead.** The same sources are compiled by Xcode from the published branches:

```bash
xcodebuild test -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
                -destination 'platform=iOS Simulator,name=<a device from: xcrun simctl list devices available>' \
                -only-testing:StudyForgeTests
```

or, without a terminal, open the project in Xcode and press **⌘U**. That path exercises the Swift-Testing
suites, **not** the harness: the harness's assertion counts are not reproducible on the Mac, and this report
never claims they are.

### 10.2 Launch in the Simulator

> **Corrected 4 December 2026.** Three defects in the earlier block: a hardcoded `iPhone 15 Pro` that a given
> Mac may not have, `open -a Simulator`, which **no longer works on Xcode 27** — this repository's own
> `tools/run-ios.sh` records that Simulator.app was replaced by **Device Hub** — and an unresolved
> `<bundle-id>` placeholder. The bundle identifier is verified in the target settings and is
> **`com.studyforge.app`**.

The project uses **file-system synchronized groups**, so no `.xcodeproj` edit is needed for the files this
sprint added: anything placed under `StudyForge/` or `StudyForgeTests/` is compiled automatically.

```bash
# 0. never hardcode a device: ask this Mac what it has, and note the UDID in parentheses
xcrun simctl list devices available

# 1. build
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj \
           -scheme StudyForge -configuration Debug \
           -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
           -derivedDataPath .build-dd CODE_SIGNING_ALLOWED=NO build

# 2. boot the device you chose in step 0, by UDID — never by a name this machine may lack
xcrun simctl boot <UDID>                       # UDID printed by step 0
open -a "$(xcode-select -p)/Applications/DeviceHub.app"   # Xcode 27: Simulator.app is gone; do NOT hardcode /Applications

# 3. install and launch on that UDID; the bundle id is fixed and verified
xcrun simctl install <UDID> .build-dd/Build/Products/Debug-iphonesimulator/StudyForge.app
xcrun simctl launch <UDID> com.studyforge.app -seedDemo
```

**Configuration is not a free choice.** Use **Debug**. `FirebaseBootstrap.configure` stops the app with
`fatalError` in any non-dev build when `GoogleService-Info.plist` is absent — and that file is **gitignored**,
so a fresh clone does not have it (`FirebaseBootstrap.swift:103-110`). In Debug/dev it falls back to
`syntheticOptions()` and connects the Firebase emulators, which is why the demo needs no project credentials.
**That fallback has never been executed on a Mac**; it removes the hard stop, it does not guarantee the app
launches.

**GUI fallback, when Xcode is not the default install** (App Store installs, Xcode-beta, a second Xcode):
open `ios/StudyForge/StudyForge.xcodeproj` in Xcode, pick the **StudyForge** scheme and any iOS Simulator
destination, press **⌘R** to run and **⌘U** to test; view the device with **Xcode ▸ Open Developer
Tool ▸ Simulator** (or Device Hub). No terminal path is required for either, and no install path is assumed.

`-seedDemo` is a DEBUG-only launch argument that fabricates a verified student with a **finished profile** and a
populated **library**, so no Firebase project, no account and no imported PDF is needed. It is compiled out of
Release. **It seeds no plan and no deck or quiz**: `studyPlans`, `decks` and `quizzes` are in-memory and empty,
and the seeded path **bypasses `ReminderSyncingStudyPlanStore`**, so a plan built in the app is **lost on
relaunch** — every F06 capture must be taken in **one session without relaunching**.

`-tab <home|library|study|progress|profile>` **does exist** (`SignedInShellView.swift:63`, values from `SFTab`), so
`-seedDemo -tab progress` opens the Progress tab directly. `-seedEmpty` does **not** exist. The supported set,
verified by reading every `ProcessInfo` check in `App/`, is `-seedDemo`, `-seedLibrary`, `-seedProfileSetup`,
`-seedUnverifiedSession`, `-onboardingPage`, `-profileSetupStep` and `-tab`.

| Symptom | Cause |
|---|---|
| `StudyForge.app` not found | the build failed earlier; re-read its output, do not re-run |
| app launches to the sign-in screen | `-seedDemo` was dropped from the `launch` line |
| "no such module" for a file this sprint added | a stale `.xcodeproj`; `git status` must be clean |

---

## 11. Integrated iOS build readiness

### 11.1 What the repository already produces — measured, not assumed

| Route | Finding |
|---|---|
| GitHub Actions artifacts | **only `xcodebuild-log`** (5 most recent, 2026-12-01, 210–274 KB). **No `.app`, `.ipa` or simulator archive has ever been uploaded.** |
| CI **before** 3 Dec 2026 | **Historical and real:** runs up to **2026-12-01** executed and produced the `xcodebuild-log` artifacts above. They describe **earlier commits**, *not* the 19 published on 4 December, so they cannot be cited for this work |
| CI **since** 3 Dec 2026 | **No CI has executed at all.** Every run stops at **0 steps** with *"The job was not started because your account is locked due to a billing issue."* This is a **billing startup failure, not a code failure** — no step, no test and no build ran, so the red checks on #175/#176/#178 carry **no information about the code** |
| macOS access authorised to me | **none** |
| Appetize | cannot compile Swift; it needs a prebuilt **simulator `StudyForge.app` ZIP**, not an IPA |
| Remote macOS services / university Mac | not accessed; no credentials, no purchase |

### 11.2 The single prerequisite

> **One authorised macOS host with Xcode 27** — where Simulator.app is replaced by Device Hub — **this
> repository checked out, at the four snapshots below.**
>
> The requirement comes from the project file, not from preference: `IPHONEOS_DEPLOYMENT_TARGET = 26.0` demands
> an **iOS 26 SDK**; `SWIFT_VERSION = 6.0` with `SWIFT_STRICT_CONCURRENCY = complete`; and
> `LastUpgradeCheck = 2700` / `objectVersion = 77` mean the project is **maintained by Xcode 27**. The
> **historical** finding in `docs/09-RISKS-OPEN-QUESTIONS.md` R12 — that only the Xcode 27 **preview** could
> build it while the then-stable Xcode could not — is a **past CI observation**. **No current build exists on
> either Xcode 26 or 27**, so neither is claimed as verified.

Nothing else is needed: the project builds unsigned locally with `CODE_SIGNING_ALLOWED=NO`, `-seedDemo`
fabricates a student, and every store is protocol-backed, so a demo needs no credentials. **CI cannot be
cited as that proof:** since 3 December 2026 every run stops at 0 steps with an account-level billing lock
(§11.1), so no green CI run exists for these commits.

**Exact source snapshots required for the integrated demo:**

| Tag | Worktree | Branch | Commit | Content |
|---|---|---|---|---|
| **A** | `ILP-F06-Avail` | `feat/F06-availability-grid` | **`196d347c`** (local) | F06 core, week view, add time, **+ `origin/develop` merged and the wizard resolution applied** |
| **B** | `ILP-F06-Month` | `feat/F06-calendar-month-view` | **`3a7c1561`** (local) | G07 month screen, **+ A merged automatically, conflict-free** |
| **C** | `ILP-F06-Reconcile` | `feat/F06-reminder-reconciliation` | `85fe828d` (**published**) | F14 reconciliation seam |
| **D** | `ILP-F07` | `feat/F07-progress-completion` | `31ff1d5f` (**published**) + 11 working-tree entries | F07 progress, achievements, export, Make Quiz consumer, Add to Plan seam |

**Published versus local — stated plainly.** `196d347c` and `3a7c1561` are the two integration merge
commits created on 4 December 2026. **They exist only on this machine**: no push was performed, because the
repository's own workflow routes every branch through a PR and merging protected branches is the owner's
action alone (`docs/12-GIT-WORKFLOW.md` §6, decision D26). The two published F06 tips they sit on are
`17c33661` and `93c4c5b2`, so a reader who clones today sees the branches **without** the integration.

Links for the published references (these resolve):

- `feat/F06-availability-grid` @ `17c33661` —
  https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/17c33661
- `feat/F06-calendar-month-view` @ `93c4c5b2` —
  https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/93c4c5b2
- `feat/F07-progress-completion` @ `31ff1d5f` —
  https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/31ff1d5f
- `develop` @ `1bab7f41` (the reference both F06 branches were verified against) —
  https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/1bab7f41

**Uncommitted changes included, declared:** A = 6 working-tree entries (evidence files and two regression
suites, deliberately kept out of the merge commits), B = 0, D = 11. Both are reproduced by
`git status --porcelain`. The integration is a **read-only composition** beyond the two approved merges — no
branch, no worktree and no additional merge is created by it.

### 11.3 Exact commands, once a Mac is authorised

```bash
# simulator build, unsigned, Debug
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj \
           -scheme StudyForge -configuration Debug \
           -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
           -derivedDataPath .build-dd CODE_SIGNING_ALLOWED=NO build

# Appetize-compatible package: a ZIP of the .app — NOT an IPA
cd .build-dd/Build/Products/Debug-iphonesimulator && zip -qry StudyForge-simulator.zip StudyForge.app

# screenshots, in matrix order — same UDID as §10.2, discovered in step 0
xcrun simctl list devices available                            # pick a device that exists HERE and note its UDID
xcrun simctl boot <UDID>
xcrun simctl install <UDID> StudyForge.app
xcrun simctl launch <UDID> com.studyforge.app -seedDemo        # bundle id verified, not a placeholder
xcrun simctl io <UDID> screenshot f06-07-week.png
```

**Verify before any upload:** `file StudyForge.app/StudyForge` must report an **arm64 simulator** slice.

## 12. Files created and modified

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

## 13. Technical implementation explanation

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

## 14. Before and after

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

## 15. Integration between F06 and F07

`AppContainer` hands every screen **one** `StudyPlanStore` — a
`ReminderSyncingStudyPlanStore(inner: FileStudyPlanStore())`. F07 reads it and writes only through F06's
view models. The change notification is raised by the storage layer and its identity is resolved through
`StudyPlanChangeScope.identity(of:)`, so a reader holding the decorator matches the event; a second
student's store is refused. `ProgressCalculator` counts `.completed` sessions only, so a skipped session
can never inflate study time.

An IPA carries a device binary and cannot run on Appetize.

### 15.1 Demo-only configuration, declared

| Item | Value | Status |
|---|---|---|
| `-seedDemo` student | synthetic, fabricated in-process | demo-only, compiled out of Release |
| `-seedEmpty` | **does not exist** — no such argument in the build; the empty state must be reached by state | removed 4 Dec 2026: previously listed as demo-only, which was wrong |
| Achievement rules | **`AchievementCatalogue.approved`** — six thresholds, approved 4 December 2026 | in production; the **12** badge keys the grid consumes are defined from `4b1a2a97`. The owner's Patch 4 defines **20**; the remaining 8 are not consumed yet |
| Payments | simulated gateway in `.dev` | demo-only |
| Firebase | not required; stores are local-first | — |

No production integration is fabricated on this path.


---

## 16. Commit manifest for this sprint

Every commit below carries `Tasbeeh Saeed <202305409@student.polytechnic.bh>` and was created on a
feature branch — never on `develop` or `main`.

### 16.1 Published on GitHub (links resolve)

| Commit | Branch | Message |
|---|---|---|
| `17c33661` | `feat/F06-availability-grid` | the F06 availability work |
| `93c4c5b2` | `feat/F06-calendar-month-view` | the F06 month integration |
| `31ff1d5f` | `feat/F07-progress-completion` | F07 progress foundations |
| `85fe828d` | `feat/F06-reminder-reconciliation` | the F14 reconciliation seam |

https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/17c33661
https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/93c4c5b2
https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/31ff1d5f
https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/85fe828d

### 16.2 Created locally on 4 December 2026 — **not yet pushed**

These exist on this machine only. They are **not** on GitHub, so the links above do not cover them.
Pushing is the repository owner's action by policy: the workflow routes every branch through a pull
request.

| # | Branch | Commit | Message |
|---|---|---|---|
| 1 | `feat/F07-progress-completion` | `7d58c59b` | `feat(F07): add the make-quiz route from a weak topic to F05's generator` |
| 2 | `feat/F07-progress-completion` | `c2f0f6d5` | `feat(F07): consume the make-quiz route, presenting exactly one generator` |
| 3 | `feat/F07-progress-completion` | `2386f1ab` | `feat(F07): forward an add-to-plan intent only when the subject is real` |
| 4 | `feat/F07-progress-completion` | `d41302b9` | `refactor(F07): make the add-to-plan intent identifiable for sheet presentation` |
| 5 | `feat/F07-progress-completion` | `b13dade6` | `feat(F07): open F05's generator seeded with the material F07 chose` |
| 6 | `feat/F07-progress-completion` | `396664bb` | `feat(F07): add the make-quiz hook to the subject detail screen` |
| 7 | `feat/F07-progress-completion` | `50d2fe5a` | `feat(F07): give the empty badge grid a sentence to show` |
| 8 | `feat/F07-progress-completion` | `10b34eb3` | `feat(F07): wire the weak-spot controls and mount the badge grid` |
| 9 | `feat/F07-progress-completion` | `a94808ab` | `test(F07): cover the make-quiz consumer's seven decisions` |
| 10 | `feat/F07-progress-completion` | `e43bdc97` | `feat(F06): name the reminder lifecycle capability the shell can call` |
| 11 | `feat/F07-progress-completion` | `300512b5` | `refactor(F06): conform the reminder decorator to the lifecycle capability` |
| 12 | `feat/F07-progress-completion` | `b63cea46` | `docs(F07): prepare the owner-side wiring patch and the 20-key inventory` |
| 13 | `feat/F07-progress-completion` | `2b0dc8f7` | `docs(F07): add clone, build and launch instructions and correct the published references` |
| 14 | `feat/F07-progress-completion` | `6a5fcf25` | `docs(F07): add the reproduction section and correct the executed counts` |
| 15 | `feat/F06-calendar-month-view` | `f9cfe9aa` | `feat(F06): open add study time on the subject F07 asked for` |
| 16 | `feat/F06-calendar-month-view` | `(parent)` | `feat(F06): resolve the add-time sheet's subject under the plan's spelling` |
| 17 | `feat/F06-availability-grid` | `dc12eee2` | `docs(F06): record the two integration merges and the resolution they carried` |

Plus the two approved integration merges, also local:

| Branch | Commit | Parents |
|---|---|---|
| `feat/F06-availability-grid` | `196d347c` | `17c33661` + `1bab7f41` (`origin/develop`) |
| `feat/F06-calendar-month-view` | `3a7c1561` | `93c4c5b2` + `196d347c` |

**Every one of these was checked with the repository's own validator**: `tools/check-commits.sh` reports
`VERDICT: log OK`, 0 identity failures and 0 message failures on each range (§6). The two F06 commits were
also proven compliant with `tools/check-lane.sh M3`, which returns **"VERDICT: lane OK"** on a
CI-equivalent working tree.


---

## 17. PASS and FAIL scenarios

A feature is only believable if a reviewer can see it **refuse**. Each row is an executed assertion from
`tools/tests/f06/run.sh` or `tools/tests/f07/run.sh`, not a description of one.

| Scenario | Expected — the FAIL behaviour *is* the requirement | Result |
|---|---|---|
| Two subjects, 8 h, no blocked days | **zero** overlapping intervals; the inherited planner produced 8 overlapping pairs | PASS |
| Request 60 extra minutes on a 30-minute plan | the plan's total grows 30 → 90 | PASS |
| Request more time than the week can hold | `insufficientCapacity` with the real numbers, **nothing written** | PASS |
| Scoped re-plan of the same plan | week total **unchanged** — proves re-plan ≠ add-time | PASS |
| Confirm a proposal made from a plan that has since changed | refused; the stale proposal is never applied | PASS |
| Generate a plan that places zero sessions | a failure with a reason; previous plan untouched | PASS |
| "Make quiz" on a topic some material covers | that material seeds F05's generator | PASS |
| "Make quiz" on a topic **no** material mentions | `noSource`, never a fabricated empty material | PASS |
| "Make quiz" with a blank topic | `invalidTopic`; no library read, no sheet | PASS |
| "Make quiz" when the library cannot be read | `storeUnavailable` — **not** `noSource` | PASS |
| Two taps on the same weak topic | exactly **one** generator opens | PASS |
| "Add to plan" on a subject the plan lacks | refused *before* navigation; F06 never receives it | PASS |
| Add-time opened from F07 for `"  maths  "` | preselected as the plan's own `Maths` | PASS |
| Badge reached at 49/50 cards | still locked, `remaining = 1` | PASS |
| The same badge awarded twice | no second record; the original `earnedAt` is preserved | PASS |

**The two FAIL demonstrations a reviewer should ask for.** Both are mutations, not claims:

1. Revert the per-day slot counter to the inherited per-subject arithmetic, and the collision case fails
   with **8 overlapping pairs** — the exact defect F06 existed to fix.
2. Delete the empty-plan guard, and a generation that places nothing **reports success with an empty
   plan** — the exact defect the guard prevents.

Full mutation transcripts, with the diff and the failing output, are in `research/testing/F06-tasbeeh.md`
§5.2–§5.4.

---

## 18. What is deliberately *not* claimed

| Not claimed | Why |
|---|---|
| That the app builds | No macOS host authorised to me; CI is billing-locked (annotation verified) |
| That the app runs | Same |
| Any screenshot | The 33-row matrix in §9 is entirely `BLOCKED`; no row is presented as captured |
| That the Swift Testing suites pass | 155 authored cases are written and parse-checked, **not executed** |
| That Make Quiz generates from a topic | **False by design** — F05 has no topic-only entry point; the quiz is generated from the *material* that covers the topic |
| That the 20 localization keys are live | They are prepared for the owner and **not applied**; the controls stay hidden until they land |
| That the F06/F07 wiring is reachable end to end | The owner-side composition patch is written but **unapplied** |

