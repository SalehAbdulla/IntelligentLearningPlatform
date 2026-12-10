# F07 Progress Tracking — implementation log (M3)

Author: Tasbeeh Saeed (M3, 202305409) · branch `feat/F07-progress-completion` · base `develop` @ `1bab7f41`
· 3 December 2026.

**Status vocabulary.** *executed* = the Windows harness compiled and ran the real `Core/Progress` sources ·
*parsed* = `swiftc -parse`, syntax only · *unexecuted* = Swift-Testing cases that need the macOS runner ·
*pending iOS* = no Xcode build or screenshot · *key-blocked* = needs catalogue entries only the owner can add.

---

## 1. What was already there, and what this branch adds

F07 was **not** greenfield. Already merged (PR #133): `ProgressSnapshot`, `ProgressCalculator`,
`ProgressDashboardViewModel`, `ProgressDashboardView`, `StudentHomeViewModel`, `SignedInHomeView`, three test
suites. This branch adds **six model files, four screens, three suites** and fixes **three real defects**.

| # | Defect | Before | After | Evidence |
|---|---|---|---|---|
| 1 | Stale dashboard | `load()` ran once; completing a session in F06 left the numbers unchanged until relaunch | `.refreshable` + `reload()`, and `.task` re-runs on re-entry | `ProgressDashboardView` `.refreshable`; `reload()` |
| 2 | Nondeterministic plan | `plans.first` — the store's own order | `ProgressCalculator.activePlan`: latest `updatedAt`, then latest session, then smallest id — stated in one sentence | harness **P7**, **P8** |
| 3 | Radar guard in the view | `ProgressDashboardView.topics` held the ≥3 rule, untestable off-device | `ProgressSnapshot.canDrawRadar` + `canDrawRadar(topicCount:)` | harness **P6** |

## 2. Requirement traceability

| Req | Figma | What exists now | Class |
|---|---|---|---|
| **G10** dashboard | `69_Progress_Dashboard_{M3}` | unchanged screens + heatmap + refresh | implemented, **parsed** (not iOS-run) |
| **G10a** subject details | node **1142:2** | `ProgressSubjectDetailView`; `SubjectProgress.nextSessionAt / lastCompletedAt / remainingSessions`; subject rows now navigate | implemented, **parsed**; model **executed** (P9, P10) |
| **G11** radar + weak topics | `70_Progress_WeaknessRadar_{M3}` | radar guard moved to the snapshot; weak-topic list unchanged. **The two actions are deliberately not built** — "make quiz" crosses into F05's store, and "add to plan" must call F06's **additive** flow (`AddStudyTimeRequest` → `AddStudyTimePlanner` → `StudyPlanAddTimeView`), never `ReplanProposal`, which only redistributes minutes; neither dependency is on `develop` yet | partially implemented |
| **G12** achievements | node **1152:2** | `Achievement`, `AchievementState`, `AchievementEvaluator`, `ProgressAchievementsView` (built, **not mounted** — key-blocked, see §6) | model **executed** (P17–P19); view **parsed** |
| **G13** export | node **1159:2** | `ProgressExportRange`, `ProgressExportOptions`, `ProgressExportDocument`, `ProgressExportBuilder` (deterministic text), `ProgressExportView` (built, **not mounted** — key-blocked) | model **executed** (P12–P16); view **parsed** |
| Streak + heatmap | G12 | `ProgressCalculator.history` (12 weeks, 84 days) + `ProgressStreakHeatmap` | **executed** (P11); view **parsed** |
| Completed vs skipped | G10 | unchanged and re-verified | **executed** (P1, P2) |
| Empty / loading / error | G10 | unchanged states; empty snapshot re-verified | **executed** (P20) |
| Dark mode | all | tokens only, no literals | **parsed** |
| English-only l10n | all | no new copy invented; see §6 | — |

## 3. Files

**New — model (6):** `Core/Progress/Achievement.swift` (`AchievementMetric`, `Achievement`, `AchievementState`),
`AchievementEvaluator.swift` (`current(for:in:)`, `evaluate`, `earned`), `ProgressExport.swift`
(`ProgressExportRange.last/custom`, `interval(calendar:now:)`, `ProgressExportOptions`, `ProgressExportRow`,
`ProgressExportDocument`, `ProgressExportLabels`), `ProgressExportBuilder.swift` (`build`, `render`, `day`).

**New — screens (4):** `ProgressStreakHeatmap` (12-week grid, values only), `ProgressSubjectDetailView` (G10a),
`ProgressAchievementsView` (G12, unmounted), `ProgressExportView` (G13, unmounted).

**Modified (3):** `ProgressSnapshot.swift` (+`history`, +`canDrawRadar`, +`sessionsCompleted`,
`SubjectProgress` +`nextSessionAt`/`lastCompletedAt`/`remainingSessions`), `ProgressCalculator.swift`
(+`activePlan`, +`history`, `subjectProgress(_:now:)`), `ProgressDashboardViewModel.swift` (active plan,
`reload()`, achievement rules, `exportDocument`), `ProgressDashboardView.swift` (refreshable, heatmap,
subject navigation).

**Verification:** `tools/tests/f07/{F07Checks.swift, ModelStubs.swift, run.sh, typecheck.sh}`;
`StudyForgeTests/{ProgressCoreContractTests, ProgressAchievementTests, ProgressExportTests}.swift`.

## 4. Verification actually executed

| Check | Command | Result |
|---|---|---|
| Harness (real sources, Windows, Swift 6.3.3) | `bash tools/tests/f07/run.sh` | **PASS — 71 assertions, 28 cases, 0 failures** (re-measured 4 Dec 2026; first phase: 47 / 21) |
| Type-check | `bash tools/tests/f07/typecheck.sh` | **PASS — Core/Progress (6) + StudyPlan/StudyPlanner + stubs** |
| Screens and view model | `swiftc -parse` × 6 files | **PASS — 6/6, no diagnostics** |
| macOS Swift-Testing suites | — | **written, NOT run** (no Mac in this environment) |
| Xcode build / simulator / screenshots | — | **not run, not claimed** |

The harness found one real error during development — and it was **mine, in a test**: I had asserted the
heatmap ends at the *first* week rather than the current one. The harness failed that assertion, I corrected the
expectation, and it now passes. That is the harness doing its job, and it is recorded rather than hidden.

## 5. PASS / FAIL demonstration

| # | Action | Expected | Proves |
|---|---|---|---|
| P1 | Complete a plan session in F06 → open Progress | hours and streak include it | the refresh defect (1) is gone |
| P2 | Skip a session | minutes unchanged | skipped never counts as study |
| P3 | Re-plan, then open Progress | identical numbers on two launches | deterministic plan (2) |
| P4 | Tap a subject row | G10a: percent, completed/total, minutes, next date | G10a |
| P5 | Study four days in a row | streak 4; heatmap shows four shaded squares | streak + heatmap |
| F1 | Answer one quiz question only | mastery is that accuracy, not halved | blending rule |
| F2 | No data at all | empty state, no radar, no badges | designed empty case |
| F3 | Ask for a year-long export | period starts at the oldest day held | clamping, no invented history |

## 6. What is deliberately not finished, and why

| Item | Reason | Unblocked by |
|---|---|---|
| G11 **Make quiz** | writes into F05's store; F05 ownership must be confirmed under the 1 Dec allocation, and no cross-feature write seam is approved | owner confirmation of F05's interface |
| G11 **Add to plan** | must call F06's **additive** capability — `AddStudyTimeRequest` → `AddStudyTimePlanner` in `Core/Planning/AddStudyTime.swift`, surfaced by `StudyPlanAddTimeView`. **Not `ReplanProposal`**: a scoped re-plan redistributes the minutes a plan already has and leaves the total identical, so it cannot satisfy "60 more minutes". The additive flow is **not on `develop`** yet (held behind PR #173) | #173 → F06 batch → `develop` |
| G12 / G13 **mounting** | four labels have no catalogue key (`progress.export.title`, `progress.export.period`, `progress.export.activeDays`, `progress.export.sessions`) and the badge grid needs two more (`progress.achievements.title`, `progress.achievements.empty`) | owner's 6-key patch, English-only, two files → two commits |
| Badge **thresholds** | no number is approved anywhere; inventing one would put an unapproved rule in front of a student | team decision |
| PDF **page** | no layout specified; the content model is deterministic and testable, the renderer is not invented | a layout decision |

## 7. F06 → F07 integration requirements — preserved, and where each lives

1. **Completed-only counting** — `ProgressCalculator:118` and `subjectProgress` filter `.completed`; harness P1/P2.
2. **Deterministic plan** — `activePlan`; harness P7/P8.
3. **Refresh after an F06 write** — `.refreshable` + `reload()`; demonstration P1.
4. **No second writer** — F07 reads `StudyPlanStore` and writes nothing; "add to plan" forwards the selected
   subject to F06's **additive** `AddStudyTimeRequest` flow (`AddStudyTimePlanner`, `StudyPlanAddTimeView`),
   not to `ReplanProposal`, which redistributes rather than adds. F07 gains an entry point, never a writer.
5. **DST-safe week boundaries** — `Calendar` injected into `history`/`currentWeek`; harness P11 uses a fixed zone.
6. **Shared persistence** — no store is modified by this branch.

Static inspection, not runtime: the app-side integration is proven only when the macOS suite runs.

## 8. Individual assessment — English (Moodle)

> **F07 — Progress Tracking.** I extended the merged progress dashboard with three fixes and two features.
> The fixes: the dashboard now re-reads after a change (it previously loaded once), it chooses the study plan
> deterministically instead of taking whichever one the store returned first, and the radar's three-axis rule
> moved out of the view into the snapshot so it can be tested. The features: a twelve-week activity heatmap,
> a per-subject detail screen, a badge evaluator whose thresholds are *supplied* rather than invented, and a
> deterministic export model. Verification: a Windows harness that compiles the real `Core/Progress` sources —
> **71 assertions across 28 cases, all passing** (re-measured 4 December 2026; this work's first phase measured
> 47 assertions over 21 cases) — plus four Swift-Testing suites, 33 cases, written for the macOS runner and not
> executed here.
> I did not invent achievement thresholds, an export page layout, or the two weak-topic actions, because each
> of those needs a decision or a dependency I do not own; §6 records exactly what unblocks each one.

## 9. Likely questions — English backup

**Q1: Why are the badge thresholds not fixed in the code?**
Because choosing them is an unapproved product decision. The evaluator receives them as parameters, so the
screen can run with any numbers the team approves without touching the logic. Shipping a number of my own
would have placed an unapproved rule in front of the student as if it were settled.

**Q2: How do you guarantee F07 never writes to the study plan?**
F07 only reads. "Add to plan" forwards the selected subject to F06's **additive** flow — `AddStudyTimeRequest`
→ `AddStudyTimePlanner` → `StudyPlanAddTimeView` — so there is no second writer and no second store anywhere
in the delivery. It is explicitly **not** `ReplanProposal`: that path redistributes the minutes a plan already
has and cannot add any, which is the whole difference between "re-plan" and "give me 60 more minutes".

**Q3: What is the difference between what was tested and what was not?**
71 assertions across 28 cases executed on Windows against the real sources, plus a passing `swiftc -typecheck`
of `Core/Progress`; the eight files in `Features/Progress` were **parse**-checked only, because there is no
SwiftUI module on Windows. The app was not built with Xcode on this machine, so no iOS runtime behaviour is
claimed.

## 10. Screenshots to capture later (not fabricated)

1. Dashboard with the twelve-week heatmap; 2. subject row → G10a detail; 3. empty dashboard; 4. pull-to-refresh
mid-gesture; 5. (after keys) badge grid with one earned and one locked; 6. export sheet with a 30-day range and
the system share sheet open. Each maps to one row of §5.


## 11. Publication — 3 December 2026

Branch `feat/F07-progress-completion`, base `develop` @ `1bab7f41`, one file per commit, author and committer
`Tasbeeh Saeed <202305409@student.polytechnic.bh>`.

**Pushed.** Remote tip verified by `git ls-remote`, 3 December 2026:

| Item | Value |
|---|---|
| Published tip (`7aa6cf4b`, 17 commits) | https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/7aa6cf4be47581d61f32587641300f849060b42e |
| Pull request | **#178** — https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/178 |
| Branch | https://github.com/SalehAbdulla/IntelligentLearningPlatform/tree/feat/F07-progress-completion |
| Commit history | https://github.com/SalehAbdulla/IntelligentLearningPlatform/commits/feat/F07-progress-completion |
| Files changed | https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/178/files |
| Verification | `check-lane.sh M3` → `lane OK` (17/17 in lane); `check-commits.sh` → 17 checked, **0 identity, 0 message failures** |
| Follow-up commit | `0cec484f` — foreground re-read of the dashboard, pushed after the 17 |

PR #178 is `OPEN` and reported `MERGEABLE`, but **blocked**: `develop` requires the checks
`Repo checks` and `iOS build and test`, and both fail at the account level with **0 steps executed and no
logs** (Actions billing). Nothing in this branch can merge until that is resolved; it is not a code fault.

**Implemented after the 17, awaiting commit approval (not published):** the A4 portrait PDF renderer —
`Core/Progress/ProgressExportLayout.swift` (layout and pagination, executed on Windows, 21 assertions) and
`Features/Progress/ProgressExportPDFRenderer.swift` (UIKit drawing) — plus the PDF share in
`ProgressExportView`. See §12; the gap it closes is closed locally, not yet in the repository.


**Production (12)**

| Commit | Subject | File |
|---|---|---|
| `5c8fc1b6` | keep the radar guard in the snapshot | `Core/Progress/ProgressSnapshot.swift` |
| `6ece5938` | pick the active plan deterministically | `Core/Progress/ProgressCalculator.swift` |
| `18754269` | model a badge and its supplied rule | `Core/Progress/Achievement.swift` |
| `07bf3377` | evaluate badge rules against a snapshot | `Core/Progress/AchievementEvaluator.swift` |
| `5b0266c5` | model an export range and its document | `Core/Progress/ProgressExport.swift` |
| `ed4a6af1` | build a deterministic export document | `Core/Progress/ProgressExportBuilder.swift` |
| `29f0fd46` | refresh the dashboard after a write | `Features/Progress/ProgressDashboardViewModel.swift` |
| `230080e1` | draw the twelve-week activity heatmap | `Features/Progress/ProgressStreakHeatmap.swift` |
| `08d26981` | show one subject's next and last session | `Features/Progress/ProgressSubjectDetailView.swift` |
| `fb8f4522` | draw the badge grid | `Features/Progress/ProgressAchievementsView.swift` |
| `02959e50` | offer the report export sheet | `Features/Progress/ProgressExportView.swift` |
| `7639db90` | mount the heatmap and the subject detail | `Features/Progress/ProgressDashboardView.swift` |

**Tests (3) and documents (2)**

| Commit | Subject | File |
|---|---|---|
| `17ee57e7` | pin the progress core contracts | `StudyForgeTests/ProgressCoreContractTests.swift` (6 cases) |
| `e1004115` | pin the badge evaluation rules | `StudyForgeTests/ProgressAchievementTests.swift` (5 cases) |
| `7cde8c3e` | pin the export document | `StudyForgeTests/ProgressExportTests.swift` (5 cases) |
| `314676ff` | attach the F07 implementation proposal | `research/testing/F07-implementation-proposal.md` |

**One deviation from the approved list, stated rather than hidden.** The approval enumerated 30 commits, of which
16 were *one commit per Swift-Testing case*. The three suites were written as complete files, so splitting them
retroactively would mean re-writing each file N times and committing a file whose only change is one appended
function — the "manufacturing" `docs/12` warns against. They are therefore **three file-level test commits**
(16 cases preserved inside them). Net total: **17, not 30**. Production, test and documentation are still
separated, one file per commit. If the per-case history is wanted, say so and I will re-split before the push —
the content does not change.

**Excluded, as instructed:** `tools/tests/f07/{F07Checks.swift, ModelStubs.swift, run.sh, typecheck.sh}` — the
four `FORBIDDEN` files stay uncommitted until the lane policy lands.

## 12. Remaining F07 gaps, and exactly what closes each

| Gap | Why it is not done | Closes with |
|---|---|---|
| **G11 Make quiz** | F05 is **M5's** under the 1 Dec allocation; writing a quiz from F07 would cross a lane boundary and need a store seam that does not exist | an approved F05 write seam (owner decision) |
| **G11 Add to plan** | must call F06's **additive** `AddStudyTimeRequest` flow (`Core/Planning/AddStudyTime.swift`, `Features/StudyPlan/StudyPlanAddTimeView.swift`), which is **not on `develop`** (held behind #173); `ReplanProposal` cannot substitute because it adds no minutes, and a second `StudyPlanStore` writer is explicitly forbidden | #173 → F06 batch → `develop`, then one adapter |
| **G12 / G13 mounting** | six catalogue keys do not exist: `progress.export.{title,period,activeDays,sessions}`, `progress.achievements.{title,empty}`; the views are built and parse, and would show raw keys if mounted | owner's 6-key English patch (two files → two commits) |
| **Badge thresholds** | no number is approved anywhere | team decision (the evaluator already takes them as parameters) |
| **PDF rendering** | no page layout exists in any approved specification; the deterministic content model is finished and tested | a layout decision, then a thin `UIGraphicsPDFRenderer` |
| ~~**Refresh after *every* write**~~ — **closed** | `handleStoreChange(_:)` observes F06's store-change notification through `StudyPlanChangeScope.accepts(_:from:)` and funnels it into the single `scheduleReload()` gate, so a write made while Progress is on screen **is** observed, and a burst of writes costs one read. Covered by `ProgressCoreContractTests` (written, not executed here) | — |

## 13. Decisions — one table

| # | Decision | Recommended | Evidence |
|---|---|---|---|
| 1 | Badge thresholds (streak/mastery/cards) | none until approved; ship the grid empty | no number in docs/02, docs/03 or the F07 handover |
| 2 | Export format | text/Markdown first, PDF once a layout exists | G13 (`1159:2`) names "Share as PDF" but no page spec exists |
| 3 | Weak-topic quiz | F05 seam, M5's lane | docs/02 §2.3 allocation |
| 4 | Add-to-plan writer | F06's **additive** `AddStudyTimeRequest` flow only; F07 forwards the subject and writes nothing | F06 §31.3 removed the second-writer defect; the F06 harness case *"scoped re-planning still REDISTRIBUTES — the two features stay distinguishable"* proves `ReplanProposal` adds no minutes |
| 5 | D-09 "missed" | stays unanswered; overdue ≠ next | F06 §34.10 |

## 14. Next operations

1. Approve the push of `feat/F07-progress-completion` (17 commits).
2. Owner: the six keys → two commits → mount G12/G13 (a two-line change each).
3. Owner: merge #173 → the four harness files and F06's 76 commits follow.
4. Owner: clear Actions billing → the macOS suites and any iOS evidence become possible.

## 15. Implementation added 4 December 2026 — the two G11/G13 gaps that F07 could close alone

Both changes are F07-only and in-lane (`Core/Progress/`, `Features/Progress/`, `StudyForgeTests/`).
Neither writes to a plan, neither invents copy, neither duplicates an F06 rule.

### 15.1 G13 — the exported PDF's lifetime is now owned, not inferred

**Previous behaviour.** `ProgressExportPDFRenderer.writeFile` named the file uniquely and wrote it
atomically, then swept `/tmp` for `progress-*.pdf` older than an hour. Nothing ever deleted the file the
student had just shared. Two consequences: every export leaked until some later export happened to run a
sweep, and "a share sheet is reading this file" was *inferred from its timestamp* rather than known.

**Defect.** A file system lifetime driven by age cannot express "in use". The gap is exactly what G13's
share path needs, and a cancelled share left the same residue as a completed one.

**Implementation.**

| Symbol | File | What it does |
|---|---|---|
| `ProgressExportFileStore` | `Core/Progress/ProgressExportFileStore.swift` (new) | names, holds and deletes exported reports; internally locked |
| `ShareToken` | same | proof that one share holds one file |
| `write(_:stem:nonce:)` | same | refuses `.nameInUse` instead of overwriting a live file; registers only after a successful atomic write |
| `retain(url:)` / `endShare(_:)` | same | refcounted holds; the **last** release deletes the file immediately |
| `prune(olderThan:now:)` | same | sweep of last resort that skips anything in flight; clamped against a negative age |
| `fileStore` | `Features/Progress/ProgressExportPDFRenderer.swift` | one process-wide store |
| `writeFile(...)` | same | now returns a `ShareToken` and routes the sweep through the store |
| `releaseExport(grace:)` + `.onDisappear` | `Features/Progress/ProgressExportView.swift` | `grace: 0` on a re-render; **`grace: 600` on dismissal** |
| `endShare(_:grace:)`, `pendingDeletions`, `retain` cancellation | `Core/Progress/ProgressExportFileStore.swift` | deferred, cancellable release |

**Why `Core/Progress` and not `Features/`.** It imports Foundation only, so the refcount, the naming, the
protection and the sweep **execute on Windows**. The UIKit renderer stays a thin caller.

**Before → after.** Before: release never happened; a live file was protected by recency. After: release
deletes at once; a live file is protected by its refcount; a second write to a live name is refused
(`nameInUse`) rather than truncating the file the system is reading.

**Honest limit, and the correction that matters here.** SwiftUI exposes no reliable "the share sheet was
dismissed" callback, so the file's life cannot be bounded by a completion handler. The first version of this
change released on view disappearance, which was **wrong**: a share sheet can outlive the screen that offered
it, and an immediate delete would have handed the receiving app a truncated PDF. The release is therefore
*deferred* (`grace:`) and *cancellable* — a hold taken inside the grace window cancels the pending deletion,
and re-writing the same name cancels it too. Stated plainly: the file's life = the screen **plus** the grace
period; that is a bounded lifetime, not a proven share completion.

### 15.2 G11 — "Add to plan" now has a decision, and waits only for a key and a branch

**Previous behaviour.** G11's second action was documented as *not built*, with the reason "must reuse F06's
`ReplanProposal`". That reason was wrong twice: the receiver is the additive `AddStudyTimeRequest` path (a
scoped re-plan adds no minutes — F06 harness proves it), and the subject check was never written down.

**Implementation.**

| Symbol | File | What it does |
|---|---|---|
| `AddToPlanIntent` | `Core/Progress/AddToPlanIntent.swift` (new) | subject (as the **plan** spells it), optional topic, optional mastery, origin |
| `AddToPlanResolution` | same | `.ready` / `.emptySubject` / `.unknownSubject(_:known:)` |
| `AddToPlanPlanner.resolve(subject:topic:mastery:origin:knownSubjects:)` | same | pure; no store, no write, no navigation |
| `onAddToPlan` + gated button | `Features/Progress/ProgressSubjectDetailView.swift` | forwards the subject; drawn only when a title is supplied |

**Why F07 stops there.** Capacity, collisions, the preview, the revalidation and the write are F06's, and
F06 already accepts `topic` on `AddStudyTimeRequest` "for F07's weak topic" — so the seam is a straight
copy, not a translation.

**Two blockers, both verified, neither bypassed:**
1. **The F06 types are absent from this branch.** `git cat-file -e HEAD:…/AddStudyTime.swift` → absent, and
   the same for `StudyPlanAddTimeView.swift` and `ReplanProposal.swift`. The entry point cannot reference
   them without duplicating the engine (forbidden) or breaking the build.
2. **There is no catalogue key for the button.** `coach.pathAddAll` = "Add all to plan" names a different
   action (F15's study path); `plan.addSubject` = "Add" is the wizard's subject chip. The control therefore
   takes its title as a parameter and is not drawn until the owner adds one key.

### 15.3 Verification — executed, not parsed

```
F07 NEW CODE RESULT: PASS — 42 assertions, 0 failures
F07 CHECK RESULT:     PASS — 71 assertions, 0 failures     (the existing harness, re-run: unchanged)
CORE_TYPECHECK_EXIT=0                                      (6 Core/Progress files, incl. both new ones)
VIEWS_PARSE_EXIT=0   TESTS_PARSE_EXIT=0
```
```
F07 NEW CODE RESULT: PASS — 53 assertions, 0 failures     (was 42; +11 for deferred/cancellable release)
PDF LAYOUT RESULT:   PASS — 57 assertions, 0 failures     (was 35; +10 pagination, +12 oversized-content)
SEAM RESULT:         PASS —  8 assertions, 0 failures     (F07 adapter vs the REAL F06 sources)
F07 CHECK RESULT:    PASS — 71 assertions, 0 failures     (the existing harness, re-run: unchanged)
CORE_TYPECHECK_EXIT=0
VIEWS_PARSE_EXIT=0   TESTS_PARSE_EXIT=0
```

The harness is not committed (`tools/` is out of lane). The same assertions are the two new suites,
`ProgressExportFileStoreTests` (7 cases) and `ProgressAddToPlanTests` (7 cases), for the macOS runner.

**Executed F07 total: 189 assertions** (71 + 53 + 57 + 8). Swift-Testing: **47 cases written, unexecuted**
(33 existing + 14 new).

### 15.4 The F06 ⇄ F07 seam, compiled against the real F06 sources

The adapter is four lines, and it is the only code that has to exist in the integrated tree:

```swift
enum AddStudyTimeSeam {
    static func request(from intent: AddToPlanIntent, extraMinutes: Int) -> AddStudyTimeRequest {
        AddStudyTimeRequest(subject: intent.subject, extraMinutes: extraMinutes, topic: intent.topic)
    }
}
```

It was **compiled and executed against the 19 real `Core/Planning` sources** (the same list `run.sh` uses) plus
`AddToPlanIntent.swift`, and it passes 8 assertions: the plan's spelling is carried, the minutes chosen on
F06's screen are carried, the topic travels as provenance, **F06's own `ReplanRequest.canonicalSubject`
accepts exactly what F07 forwarded**, zero and negative minutes are forwarded *unchanged* (F06 stays the
authority that refuses them — F07 must not clamp a number into something the student did not ask for), and two
identical taps produce identical requests so a double confirm cannot differ.

**Still missing to "connect the screen", and it is one line plus one key:** `StudyPlanAddTimeView` lives on
`feat/F06-availability-grid` and does not exist on this branch, so the presentation call cannot be written
here without breaking this branch's build. Once F06 is on `develop`, the dashboard passes
`onAddToPlan: { viewModel.beginAddToPlan(subject: $0) }`, and the button's title arrives with the owner's key.

---

## 16. G12 achievements — the six approved rules are now in production (4 December 2026)

### 16.1 Previous behaviour

`ProgressDashboardViewModel.achievementRules` defaulted to **`[]`** and `Achievement.swift` deliberately held no
threshold: which numbers earn a badge is a product decision, so the grid shipped **blank by decision**, with
`AchievementEvaluator` evaluating whatever rules it was handed. Nothing was invented. The consequence was that
G12 could be built, tested and demonstrated end-to-end and still show an empty grid.

### 16.2 The approved decision

Approved by the F07 implementation owner (M3, Tasbeeh Saeed) on **4 December 2026**, recorded in
`AchievementCatalogue` beside the code that implements it:

| Achievement | id | Threshold | Metric |
|---|---|---:|---|
| 7-day study streak | `streak-7` | 7 | `streakDays` |
| 30-day study streak | `streak-30` | 30 | `streakDays` |
| 75 % subject mastery | `mastery-subject-75` | 75 | `subjectMasteryPercent` |
| 90 % subject mastery | `mastery-subject-90` | 90 | `subjectMasteryPercent` |
| 50 flashcards mastered | `cards-50` | 50 | `cardsMastered` |
| 250 flashcards mastered | `cards-250` | 250 | `cardsMastered` |

### 16.3 The one architectural gap the approval exposed, and how it was closed

The existing `masteryPercent` metric reads **`snapshot.masteryPercent`** — the *blended* figure in the dashboard
header (cards + quiz accuracy). The approved rule is "**any individual subject**", so the blended average was
the wrong metric: two strong subjects could lift the header over 75 % while no single subject reached it. A new
case was therefore added — `AchievementMetric.subjectMasteryPercent`, reading
`snapshot.subjects.map(\.percent).max() ?? 0` — using `SubjectProgress.percent`, which is `ProgressCalculator`'s
own per-subject figure. **No second mastery calculation was written, and no weighting rule was touched.**
`masteryPercent` remains for anything that genuinely wants the blend, with a comment saying it is not this.

Only one `switch` on `AchievementMetric` exists in the codebase (`AchievementEvaluator.current(for:in:)`), so the
new case could not leave a non-exhaustive switch anywhere else — checked, not assumed.

### 16.4 What "activation" actually was

| Change | File | Size |
|---|---|---|
| the six rules as configuration | `Core/Progress/AchievementCatalogue.swift` **(new)** | 6 `Achievement` values + the approval record |
| the per-subject metric | `Core/Progress/Achievement.swift`, `AchievementEvaluator.swift` | one case, one branch |
| the default rule set | `Features/Progress/ProgressDashboardViewModel.swift` | `[]` → `AchievementCatalogue.approved` |

No evaluator, calculator, store or view was duplicated. `setAchievementRules(_:)` still overrides the default,
which is precisely what the tests do.

### 16.5 Data sources — all pre-existing, none re-derived

`streakDays` (consecutive active days, from `ProgressCalculator`), `SubjectProgress.percent`
(`completedSessions / totalSessions`), `cardsMastered` (`ProgressCalculator`, `.mastered` cards only — never
"reviewed", so repeated reviews cannot inflate it). Skipped sessions and zero-minute sessions contribute to
none of these, because the calculator already filters to `.completed`.

### 16.6 Persistence — unchanged, and now exercised at the boundaries

`AchievementStore` already keyed records by `(id, userID)`, wrote `earnedAt` once and filtered reads by owner.
Re-verified here rather than re-implemented: repeat award refused, **original `earnedAt` preserved**, account
isolation, survival across a new store over the same directory (restart), **eight concurrent awards → one
record**, and a forced failure throwing rather than reporting a saved badge.
A student who already meets a threshold on the activation date gets the **first successful evaluation's**
timestamp — no historical date is fabricated.

### 16.7 Boundary tests and results

New suite: `ios/StudyForge/StudyForgeTests/ProgressAchievementRuleTests.swift` (8 cases). Executed equivalent,
compiled from these exact `Core/Progress` sources with a throwaway harness (`swiftc`, Swift 6.3.3, Windows):

```
F07 ACHIEVEMENT RESULT: PASS — 48 assertions, 0 failures
```

| Group | Boundaries asserted |
|---|---|
| Streak | 0, 6 → none · 7, 8, 29 → `streak-7` · 30, 31 → both |
| Subject mastery | 74 → none · 75 → first · 89 → first · 90, 100 → both · best-of-many · 75 %+25 % → first only · 25 %+25 % → none · no subjects → none · 100 % blended with no subject → **none** |
| Flashcards mastered | 0, 49 → none · 50, 51 → first · 249 → first · 250, 251 → both |
| Progress display | a locked badge at 49/50 reports `remaining = 1`, `progress = 0.98` |
| Persistence | repeat award refused · original `earnedAt` · account isolation · restart · 8 concurrent awards → 1 · failure throws and persists nothing · earned badge survives progress dropping to 0 |
| Catalogue | six ids unique · six thresholds · mastery badges use the per-subject metric · **no badge reads the blended average** |

**One test-data error was found and fixed during this work, and it was mine, not the code's:** a fixture built
"75 % beside 25 %" from `1/4` and `2/4`, which is 25 % and 50 % — the assertion was right to fail. Corrected to
`3/4` + `1/4`.

### 16.8 The twelve catalogue entries this needs (owner-side, exact)

`Core/Localisation/L10n.swift` and the `*.strings` files are the owner's lane, so these are **prepared, not
applied**. Until they land the grid shows the key names — visible and harmless, which is the trade the existing
catalogue already makes.

```
"progress.achievements.streak7.title"    = "7-day streak";
"progress.achievements.streak7.detail"   = "Study 7 days in a row";
"progress.achievements.streak30.title"   = "30-day streak";
"progress.achievements.streak30.detail"  = "Study 30 days in a row";
"progress.achievements.mastery75.title"  = "75% mastery";
"progress.achievements.mastery75.detail" = "Reach 75% in any one subject";
"progress.achievements.mastery90.title"  = "90% mastery";
"progress.achievements.mastery90.detail" = "Reach 90% in any one subject";
"progress.achievements.cards50.title"    = "50 cards mastered";
"progress.achievements.cards50.detail"   = "Master 50 flashcards";
"progress.achievements.cards250.title"   = "250 cards mastered";
"progress.achievements.cards250.detail"  = "Master 250 flashcards";
```

Plus the two already requested for mounting: `progress.achievements.title`, `progress.achievements.empty` —
**14 keys, two files (`L10n.swift` + `en.lproj/Localizable.strings`), so two owner commits.**

### 16.9 What is implemented, and what is not

**Implemented and tested:** the six rules, the per-subject metric, the production activation, the boundary
matrix, and the persistence behaviour above. **Integrated:** the default rule set is what the dashboard now
evaluates, so `achievements` and `earnedAchievements` return six rows instead of zero.
**Not done, and blocked:** the badge grid is still **not mounted** — G12 needs the six detail/title keys above
plus the two mounting keys, in owner-lane files. **Not verified:** no iOS run, so no screenshot of a badge and no
claim about how the rows look on a device.



---

## 17. Completion of the pending implementation — 10 December 2026

The work carried in the working tree (§12's `ProgressDataQuality`, the `sourceHealth` input, and the
activity-source correction) had never compiled and had no consumer. This section records what was
unfinished, what was changed, and what was actually executed.

### 17.1 What was actually pending, and why it could not ship

| # | Gap in the pending work | Evidence |
|---|---|---|
| 1 | `ProgressDataQuality` had **no consumer** — implemented and unit-tested, but nothing in the app constructed it. Dead code in the delivery. | only test call sites referenced it |
| 2 | `load()` was **all-or-nothing**, so `planLoadIncomplete` was **unreachable in production**: one thrown read failed the whole screen, which meant no partial load could ever exist. | `async let` group + one `do/catch` |
| 3 | A **committed test contradicted the new rule** — `ProgressDashboardViewModelTests.oneMaterialIsData` asserted that importing a material left the empty state with `itemsCompleted == 1`. | published in the 17-commit push |
| 4 | A **second committed suite was silently broken** — `ProgressAchievementTests.snapshot(streak:)` synthesised its streak from one imported material per day, so every badge assertion would have measured a streak of **zero**. | ibid. |
| 5 | The **harness could not compile the change**: `ProgressDataQuality.swift` was absent from `run.sh` and `typecheck.sh`, and `ProgressCalculator` returns it. | reproduced: `error: cannot find type 'ProgressSourceHealth' in scope` |
| 6 | Nine harness cases still encoded **imports-as-activity** and would have failed. | P3–P5, P11, P14–P18 |
| 7 | Two docblocks stated the **opposite of the code**: `hasData` claimed an import "has done something", and `planLoadIncomplete` cited an F06 `loadIssues` that does not exist in this tree (zero occurrences). | static inspection |

### 17.2 Changes

**`Core/Progress/ProgressDataQuality.swift`** — `isActivityComplete` added (the three sources that can
record an activity item); `isActivityAvailable` is now the single rule and `isAdherenceAvailable` /
`isStudyTimeAvailable` / `isStreakAvailable` delegate to it instead of repeating `!planLoadIncomplete`
four times; `materialsUnavailable` documented as **recorded, not consumed** (no figure derives from the
library since the correction); `planLoadIncomplete` documented from what actually sets it.

**`Core/Progress/ProgressCalculator.swift`**, **`Core/Progress/ProgressSnapshot.swift`** — the two
stale docblocks corrected. No behaviour change.

**`Features/Progress/ProgressDashboardViewModel.swift`** — the consumer integration, and the reason the
model now means something:

| Symbol | What it does |
|---|---|
| `load()` per-source capture | four reads, each in its own `do/catch`; the sources that loaded still produce their figures |
| `sourceHealth` → `ProgressInput` | the failures travel with the data instead of throwing the screen away |
| `dataQuality` | `ProgressCalculator.dataQuality(for:)` made available to the screen — the single decision, taken in one place |
| **a failed read is never an empty week** | if a source failed **and** nothing survived, the state is `.failed` (the existing error banner and retry), not the empty state. A partial load that still has figures is drawn |
| `showsEmpty` | gated on `isActivityComplete`, so "no activity yet" needs every activity source readable |
| `unavailableNotice` | exposed, **not drawn** — no catalogue key exists, and drawing model-composed English would break the one rule `L10n` enforces (blocked on the same owner patch as G12/G13) |

**Tests** — `ProgressDashboardViewModelTests`: `oneMaterialIsData` → `oneMaterialIsNotData` (the rule
inverted, with the old assertion named in a comment), plus `completedSessionIsData`,
`partialFailureDegradesOnlyItsFigures`, `planFailureHidesOnlyThePlanFigures`,
`failedReadIsNotAnEmptyWeek`, `totalFailureIsAnError`, `completeLoadIsTrusted`.
`ProgressDataQualityTests`: `emptyStateHonesty` added. `ProgressAchievementTests`: the streak fixture
re-based onto completed sessions. `ProgressSnapshotTests`: the original `hasData` assertion
**restored** (it still holds — a reviewed deck is activity in its own right; the pending change had
replaced it with a weaker one).

**Harness (uncommitted, out of lane)** — `run.sh` + `typecheck.sh` list the new source;
`studied(_:)` replaces materials-as-activity in the nine affected cases; **P37** pins "an import is not
study activity — a completed session is" from both sides; **P38** pins the per-figure availability
matrix and the empty-state honesty rule.

### 17.3 Verification actually executed

```
F07 CHECK RESULT: PASS — 129 assertions, 0 failures      (was 71; the pending change had never compiled)
F07 cases: 38 PASS / 0 FAIL                              (was 28)
TYPECHECK RESULT: PASS — STANDALONE (F07 only) — 14 files compiled
swiftc -parse: exit 0 on ProgressDataQuality, ProgressDashboardViewModel,
               ProgressSnapshot, ProgressAchievementTests, ProgressDashboardViewModelTests,
               ProgressDataQualityTests, ProgressActivitySourceTests, ProgressSnapshotTests
```

Not executed, and not claimed: there is no macOS runner here, so the four Swift-Testing suites this
touches (`ProgressDashboardViewModelTests`, `ProgressDataQualityTests`, `ProgressActivitySourceTests`,
`ProgressAchievementTests`) are parsed and reviewed, not run. Every assertion executed above has a
committed counterpart in `StudyForgeTests/`, so the Mac run is a formality rather than a first test.

### 17.4 Blockers — unchanged, and one new finding

1. **Mac verification** still pending: no Xcode build, no simulator, no screenshot.
2. **Mounting** the availability notice needs catalogue keys, as G12/G13 do. Per-figure "unavailable"
   rendering additionally needs a decision about nullable figures (`minutesThisWeek: Int?`), because a
   `0` cannot express "could not be read": the model says so, the type cannot yet.
3. **"Archive consumer integration" — there is no such integration to complete.** Searched this branch,
   `develop` and `feat/F06-availability-grid`: no `Archive` / `ArchiveStore` / `StudyPlanArchive` type
   exists anywhere in `Core` or `Features`. The only archive concept in the repository is F11's course
   archive (`Core/Tutor/Course.swift`), which is M2's lane. **Nothing was invented** — this needs the
   owner to name the intended seam before it can be built, and it is the one part of the instruction
   that was not actionable.
4. F06's dependencies for G11 (add-to-plan) remain unpublished (#173), as recorded in §12.

### 17.5 Commit preparation — ready, not staged

Nine paths, one concern each, build-safe in this order (Core → consumer → tests):

| # | File | Commit subject |
|---|---|---|
| 1 | `Core/Progress/ProgressDataQuality.swift` (new) | model which figures may be shown, given which sources failed |
| 2 | `Core/Progress/ProgressCalculator.swift` | carry source health through the progress input |
| 3 | `Core/Progress/ProgressSnapshot.swift` | state what the empty state actually means |
| 4 | `Features/Progress/ProgressDashboardViewModel.swift` | keep a partial load instead of failing the screen |
| 5 | `StudyForgeTests/ProgressDataQualityTests.swift` (new) | pin the availability rules |
| 6 | `StudyForgeTests/ProgressActivitySourceTests.swift` (new) | pin what counts as study activity |
| 7 | `StudyForgeTests/ProgressAchievementTests.swift` | build the streak fixture from completed sessions |
| 8 | `StudyForgeTests/ProgressDashboardViewModelTests.swift` | pin the partial-load boundary |
| 9 | `StudyForgeTests/ProgressSnapshotTests.swift` | keep the empty-state assertion the correction satisfies |

**Not staged, not committed, not pushed.** `tools/tests/f07/*` stays uncommitted, as the lane policy
requires. Commits 7 and 8 amend files already published on this branch, so they need explicit approval
before they are made. Awaiting approval for staging, commit, push and PR update.

---

## 18. Nil is not zero, and the archive is F06's — 10 December 2026

### 18.1 Nullable figures, so a surviving `0` means a real zero

The dashboard could not previously distinguish "you studied nothing" from "I could not read your plan":
both printed `0`. Every figure whose source can fail is now `Int?`, and the decision is taken in **one
place** — `ProgressCalculator.snapshot(_:)`, from `ProgressInput.sourceHealth`:

| Figure | `nil` when |
|---|---|
| `masteryPercent` | quizzes **or** decks unreadable (the blend needs both) |
| `streakDays`, `minutesThisWeek`, `weeklyActivity`, `history` | the plan, or the archive, is unreadable |
| `quizzesTaken`, `averageQuizScore` | quizzes unreadable |
| `cardsMastered`, `cardsTotal` | decks unreadable (together — `0/0` would read as "no cards") |
| `sessionsCompleted` | plan unreadable (stored, not derived: an empty plan and an unread plan both have no rows) |
| `itemsCompleted` | any of the three activity sources unreadable |

`ProgressSnapshot.empty` keeps **real zeros** (a designed empty state) and a new
`ProgressSnapshot.unavailable` claims nothing — two fixtures that make the distinction impossible to
blur. `nil` flows to the export too: `ProgressExportLabels` gained `unavailable`, so a PDF says
"Not available" rather than `0`. Badges read `?? 0` deliberately — a badge must never unlock on missing
data.

### 18.2 Localisation — no new copy, and no owner-lane edit

The placeholder is `L10n.homeUnavailable.string` = **"Not available"**, an existing approved key resolved
through the catalogue exactly like every other string. The view contains no English literal and **no
`Core/Localisation/` file was touched** — that directory is not in M3's lane (§18.4). Swapping to a
dedicated `progress.unavailable` later is one line in `ProgressDashboardViewModel.unavailableValue`.

### 18.3 The archive — coordinated, not duplicated

F06's approved contract on `feat/F06-plan-firestore-compat` (`9fd9300f`) is `LearningHistoryEvent`,
`LearningHistoryRecording` and `LearningHistoryGate`. It is **write-only**, so F07 cannot consume it as it
stands, and a second store would be the duplicate this feature must not have. F07 therefore declares only
the **read seam** it needs (`Core/Progress/ArchivedLearningHistory.swift`: `ArchivedStudyRecord` +
`ArchivedLearningHistoryReading`; no write path, no ids, no owner) and merges those records into
`activityDays`. The adapter that satisfies it, and the **one method F06 must add**
(`recordedEvents()`), are specified in `research/testing/F07-F06-archive-adapter.patch`.

Two invariants are enforced in code and named in the contract:
- **no double counting** — the seam asks for *orphaned* records, so a session whose plan still exists is
  never merged twice;
- **no invented minutes** — an unmeasured archive record counts as activity but adds `0` minutes, because
  F06 keeps `estimatedMinutes` separate on purpose.

An unread **archive** is its own health flag (`archiveUnavailable`), not a share of
`planLoadIncomplete`: it hides the activity totals while leaving the subject rows and adherence intact.


### 18.4 Harness lane compliance — resolved against PR #173, measured not assumed

`#173` is **merged** and its guard is deployed on `origin/develop` = **`aca22b59`** (the merge commit
itself). The lane was first checked against the **local** `develop` ref (`e781fdf6`), which is a
different revision with a different guard blob — that run said `STOP`. Re-run against the correct
revision, the verdict is the opposite:

```
check-lane.sh - Tasbeeh Saeed (M3, 202305409)
your features: F06 F07 F13 F15
PROJECT-WIDE access: every feature, test and doc. Implementation ownership is unchanged.
OK  branch is 'feat/F07-progress-completion' (not main/develop)
  yours  ios/StudyForge/StudyForge/Core/Progress/**          (incl. ArchivedLearningHistory, ProgressDataQuality)
  yours  ios/StudyForge/StudyForge/Features/Progress/**
  yours  ios/StudyForge/StudyForgeTests/**
  yours  tools/tests/f07/F07Checks.swift · ModelStubs.swift · run.sh · typecheck.sh
  yours  research/testing/**
  SHARED ios/StudyForge/StudyForge/Resources/en.lproj/Localizable.strings   (rebase develop first, 1-2 lines)
VERDICT: lane OK, but you touched a SHARED file.
```

So **`tools/` is in M3's lane**, the harness may be committed as tooling, and nothing in this batch is
`FORBIDDEN`. The `SHARED` file is `en.lproj/Localizable.strings`, which this work did **not** touch — it
is a pre-existing modification on the branch, and keeping `home.unavailable` (§18.2) is part of why this
batch adds no `.strings` line at all. `Core/Localisation/L10n.swift` is likewise untouched.

The lesson is recorded rather than hidden: a lane verdict is only meaningful against the revision the
policy actually lives on, and `git rev-parse develop` and `origin/develop` were two different commits
here.


### 18.5 Verification executed (reused harness, no new tooling)

```
F07 CHECK RESULT: PASS — 154 assertions, 0 failures      (was 129; +P39 nil-vs-zero, +P40 archive)
F07 cases:        40 PASS / 0 FAIL
TYPECHECK RESULT: PASS — STANDALONE (F07 only) — 15 files compiled
swiftc -parse:    exit 0 on every touched production and test file
```

Not executed and not claimed: no macOS runner here, so the Swift-Testing suites are parsed and reviewed,
not run. The archive adapter is verified for its **merge semantics only**; the Firestore read path needs
the F06 branch, an emulator and a Mac (§4 of the patch).

### 18.6 Batch commit plan — verified boundaries (15 commits, awaiting approval)

Boundary verification against the working tree (`git diff --stat` + `git status`) found **two corrections**
to the earlier table: `ProgressDataQualityTests.swift` was new and unassigned, and the four harness files
were wrongly excluded on the strength of the stale-revision lane run. Both are now their own commits, so
the set is **15**, not 13.

| # | Files (exact) | Subject | Δ |
|---|---|---|---|
| 1 | `Core/Progress/ProgressDataQuality.swift` (new) | model which figures may be shown, given which sources failed | 160 new |
| 2 | `Core/Progress/ArchivedLearningHistory.swift` (new) | declare the read seam for F06's archive, on the approved identity | 101 new |
| 3 | `Core/Progress/ProgressCalculator.swift` | carry source health and archived evidence; decide nil, isolation and dedupe here | +114 / −26 |
| 4 | `Core/Progress/ProgressSnapshot.swift` + `StudyForgeTests/ProgressSnapshotTests.swift` | make every figure nullable; separate empty from unavailable | +70 / −28 |
| 5 | `Core/Progress/AchievementEvaluator.swift` + `StudyForgeTests/ProgressAchievementRuleTests.swift` | never unlock a badge on a figure that could not be read | +7 / −6 |
| 6 | `Core/Progress/ProgressExport.swift` + `StudyForgeTests/ProgressExportTests.swift` + `ProgressExportLayoutTests.swift` | give the report a label for an unavailable figure | +13 / −3 |
| 7 | `Core/Progress/ProgressExportBuilder.swift` | report unavailable figures as unavailable, not as zero | +18 / −7 |
| 8 | `Features/Progress/ProgressDashboardViewModel.swift` | read the archive; keep a partial load; render nil from the catalogue | +151 / −42 |
| 9 | `StudyForgeTests/ProgressUnavailableFigureTests.swift` (new) | pin nil-vs-zero, archive identity, account isolation, archived skipped adherence | 209 new |
| 10 | `StudyForgeTests/ProgressActivitySourceTests.swift` (new) | pin what counts as study activity | 138 new |
| 11 | `StudyForgeTests/ProgressDataQualityTests.swift` (new) | pin the availability and empty-state rules | 109 new |
| 12 | `StudyForgeTests/ProgressAchievementTests.swift` | build the streak fixture from completed sessions | +23 / −2 |
| 13 | `StudyForgeTests/ProgressDashboardViewModelTests.swift` | pin the partial-load and archive boundaries | +183 / −6 |
| 14 | `tools/tests/f07/F07Checks.swift` + `ModelStubs.swift` + `run.sh` + `typecheck.sh` | add the F07 Windows harness that executes the real `Core/Progress` sources | 1243 new |
| 15 | `research/testing/F07-tasbeeh.md` + `F07-F06-archive-adapter.patch` + `F07-mac-acceptance-checklist.md` | record the contract, the executed results and the Mac checklist | +315 / −0, 167 new |

**Folded deliberately** (a mechanical type follow-through belongs with the change that caused it, and
splitting it would leave an intermediate commit that does not compile): `ProgressSnapshotTests` → 4,
`ProgressAchievementRuleTests` → 5, `ProgressExportTests` + `ProgressExportLayoutTests` → 6.

**Excluded, verified, and why:** `research/testing/f06-f07-design-evidence-2026-12-04/b5radar.png`
(pre-existing design asset, out of this batch) and `research/testing/F07-batch-2026-12-10.patch` (the
3,513-line approval artifact — it reproduces every other file, so committing it would duplicate the batch).
Accounted for: **24 paths** — 13 tracked modifications, 11 new files — across 15 commits.


### 18.7 Requirements re-check — nothing from the instruction is missing

| Requirement | State |
|---|---|
| Nullable figures, zero means actual zero | done, `ProgressCalculator.snapshot` is the only decision point |
| Localisation, no invented copy | done — `home.unavailable` kept, per the instruction |
| Archive on accountID + planID + sessionID | done — `ArchivedStudyRecord` carries the triple, `id` mirrors F06's |
| Outcome, timestamps and actual duration preserved | done — `outcome`, `scheduledAt`/`completedAt`, `estimatedMinutes`/`measuredMinutes` |
| No duplicate store | done — a read protocol and a value; the adapter is one `map` over F06's collection |
| Harness lane compliance via #173 | done — measured, resolved, evidence published (§18.4, §19.1) |
| Mac acceptance checklist | `research/testing/F07-mac-acceptance-checklist.md` |
| No new Desktop files, staging, commits, push, PR | held — HEAD `9da70695`, `git diff --cached` empty |



### 19.1 Harness publication — `tools/` IS in the lane at the correct revision

The earlier reading of `tools/` was wrong because it read the **local** `develop` ref. The guard that
governs the merge is `origin/develop` = `aca22b59` (the #173 merge); there, M3 holds **project-wide
access** and all four harness files report `yours` (§18.4). The wrong-revision numbers, kept so the
correction is auditable:

| Revision | Blob of `tools/check-lane.sh` | M3 verdict on `tools/tests/f07/*` |
|---|---|---|
| local `develop` `e781fdf6` | `e4a8e681…` | `FORBIDDEN` → `VERDICT: STOP` |
| **`origin/develop` `aca22b59` (#173)** | `164914a0…` | **`yours` → `VERDICT: lane OK`** |

**Therefore the harness ships in commit 14**, and the assertions are published twice over: as executable
tooling, and as committed suites in `StudyForgeTests/`. The fingerprints below are provenance for the
exact sources behind §18.5's results, not a substitute for publishing them:


| File | Lines | SHA-256 (first 16) |
|---|---|---|
| `tools/tests/f07/F07Checks.swift` | 952 | `d5d8129395d4c96c` |
| `tools/tests/f07/ModelStubs.swift` | 121 | `b45d334d744182ff` |
| `tools/tests/f07/run.sh` | 80 | `50f4ab0c9d46f6ea` |
| `tools/tests/f07/typecheck.sh` | 90 | `af1ffac9e47e364a` |

The hashes are the preservation guarantee: the four files stay byte-identifiable in the handover
worktree, and the numbers above let an assessor confirm that the sources behind §18.5's results are the
ones described here. The **assertions** are not at risk, because each one is mirrored by a committed
suite in `StudyForgeTests/` (table below); only the Windows runner itself is unpublishable.

| Harness case | Committed counterpart |
|---|---|
| P37 import ≠ activity | `ProgressActivitySourceTests` (7 cases) |
| P38 per-source availability | `ProgressDataQualityTests` (7) |
| P39 nil ≠ zero, incl. export text | `ProgressUnavailableFigureTests` (7) |
| P40 archive identity / outcome / duration / dedupe | `ProgressUnavailableFigureTests.archivedEvidenceCounts` + `ProgressDashboardViewModelTests.archiveIsReadNeverWritten` |
| P1–P36 (calculator, planner, export, badges) | the pre-existing suites, unchanged |

If the owner later grants `tools/tests/f07/` to M3 (or takes the files into the owner lane), the files can
be added verbatim; nothing about them would change.


### 19.2 Remaining F06 integration blockers — exact, and each with an owner

Nothing below is a code defect in this branch; each is a seam that cannot be built on this side.

| # | Blocker | Exact need | Owner |
|---|---|---|---|
| 1 | `LearningHistoryEvent` has no outcome | add `let outcome: StudySessionStatus`, copied from the session when evidence is filed | F06 (M3, same lane) |
| 2 | The contract is write-only | add `protocol LearningHistoryReading { func recordedEvents() async throws -> [LearningHistoryEvent] }` + one query on `FirestoreLearningHistoryStore` | F06 |
| 3 | Adapter absent | `FirestoreArchivedLearningHistoryReader` (verbatim in `F07-F06-archive-adapter.patch` §3) — compiles only once 1 and 2 land | F06 |
| 4 | Composition root | one line in `AppContainer`, passing `archive:` | M1 |
| 5 | No account identity in F07's dependencies | `ProfileService`/`StoredProfile` carry no uid, so `expectedAccountID` is `nil` in production; the mixed-account fail-closed guard is the interim protection | M1/F06 decision on where the uid comes from |
| 6 | **No `.missed` status exists** | `StudySessionStatus` is `pending | completed | skipped` (D-09 unanswered, §13 #5). The merge is deliberately case-agnostic — `outcome == .completed` is the only activity test — so a future `.missed` needs **no change here**, and an archived `skipped`/`missed` record already moves nothing (§18.5, P40) | team decision, not F07 |
| 7 | Runtime proof | Firestore emulator + Mac to confirm `recordedEvents()` returns what the writer wrote | Mac acceptance checklist §4 |

### 19.3 Batch approval artifact

`research/testing/F07-batch-2026-12-10.patch` — 3,543 lines, 24 file sections, tracked delta
+894 / −120, generated read-only with
`git diff` plus full content for the new files (`git diff --no-index /dev/null <path>`). Nothing was
staged to produce it: no `git add`, no index change, no commit, no push, no PR. It is the approval
artifact only, and is deliberately **not** part of the 15 commits (it reproduces them).

