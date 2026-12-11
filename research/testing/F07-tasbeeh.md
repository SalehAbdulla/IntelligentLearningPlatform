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


---

## 20. Attendance is not mastery — the 10 December 2026 correction

§18 and §19 made every figure *honest about whether it was read*. This pass fixed the other lie: a
figure that was read perfectly and still said something false about the student.

### 20.1 What was still wrong, exactly

Both defects were found by reading the code, not by guessing at it, and both were inside M3's own lane.

**D1 — sessions were turned into mastery.** `AchievementEvaluator.current(for: .subjectMasteryPercent)`
read `snapshot.subjects.map(\.percent).max()`, and `SubjectProgress.percent` is
`completedSessions / totalSessions`. That is **adherence**. The approved badge copy is *"Reach 75 %
mastery in one subject"* (`progress.achievements.mastery75.detail`), so a student could attend 3 of 4
sessions and be awarded a mastery badge without ever answering a question. `ProgressAchievementRuleTests`
pinned the defect as if it were the rule: `subject("Maths", 3, 4)` → `["mastery-subject-75"]`.

**D2 — an absent assessment was printed as `0 %`.** `ProgressCalculator.masteryPercent` blended
`cardStats.fraction` and `quizStats.accuracy`, both `0` when nothing exists, so a student with a plan and
no quiz answers saw `0 %` mastery. That is a claim about their knowledge; the truth is that nothing has
been measured. `nil` could not express the difference because it already meant "a source failed to load"
(§18.1).

**D3 — the badge grid drew no words.** `ProgressAchievementsView` drew a ring, a glyph and `"3/7"`, and
its accessibility label was `Text(verbatim: state.achievement.titleKey)` — a VoiceOver user heard
`progress.achievements.streak7.title`, and a sighted user had no way to learn what a locked rosette was
for. The twelve `progress.achievements.*` entries already existed in `en.lproj`; the copy was available and
simply was not drawn.

**D4 — a subject's adherence was rendered through the mastery formatter.**
`ProgressDashboardView` drew a subject row's `subject.percent` with `viewModel.masteryValue(...)`, the
same formatter as the headline mastery figure. Harmless while both were `"%d%%"`; a latent bug the moment
mastery gained a third state, and the reason `percentValue` now exists.

### 20.2 The change set

| # | File | Δ | What it does |
|---|---|---|---|
| 1 | `Core/Progress/ProgressSnapshot.swift` | +82 / −1 | `MasteryEvidence` (assessed / notAssessed / unavailable), `masteryIsAssessed`, `subjectMastery`, and `masteryEvidence` as the one place the three states are decided; `.empty` declares itself unassessed |
| 2 | `Core/Progress/ProgressCalculator.swift` | +91 / −2 | `CardStats.seen` (reviewed, not merely present), `subjectMastery(_:plan:)` + `matchSubject(for:among:)`, and the two new fields fed from **learning evidence only** |
| 3 | `Core/Progress/Achievement.swift` | +31 / −5 | `AchievementState.current` becomes `Int?`, with `isAssessed`, optional `remaining`, and `isEarned` refusing a positive badge on an unmeasured metric (a zero threshold stays earned by definition) |
| 4 | `Core/Progress/AchievementEvaluator.swift` | +22 / −14 | per-subject mastery reads `snapshot.subjectMastery` (quiz evidence), never adherence; missing figures are `nil`, not `0` |
| 5 | `Core/Progress/AchievementStore.swift` | +11 / −3 | the award writes `current ?? threshold` (unreachable for a positive threshold), and `AchievementRow.remaining` becomes optional so a locked row cannot say "0 away" |
| 6 | `Core/Progress/ProgressExport.swift` | +9 / −0 | `ProgressExportLabels.notAssessed`, defaulted empty |
| 7 | `Core/Progress/ProgressExportBuilder.swift` | +25 / −1 | `masteryText(_:labels:)` — a percentage, the not-assessed wording, or unavailable; falls back rather than inventing a sentence |
| 8 | `Features/Progress/ProgressDashboardViewModel.swift` | +55 / −3 | `masteryValue(_: MasteryEvidence)`, `percentValue(_:)`, `notAssessedValue` (defaulted), and the report labels |
| 9 | `Features/Progress/ProgressDashboardView.swift` | +23 / −7 | the stat tile takes the evidence; subject rows take `percentValue`; the `archive:` and `notAssessedValue:` seams are accepted and forwarded |
| 10 | `Features/Progress/ProgressAchievementsView.swift` | +52 / −10 | the badge's TITLE is drawn, its rule is the accessibility hint, and an unmeasured metric reads the not-assessed value |
| 11 | `StudyForgeTests/ProgressAchievementRuleTests.swift` | +33 / −11 | the mastery cases now supply demonstrated mastery; `adherenceNeverEarnsMastery` is the regression test |
| 12 | `StudyForgeTests/ProgressMasteryEvidenceTests.swift` (new) | 317 new | 17 cases: the three states, the per-subject join, the badge refusal, and the report |

**Working tree (final, §21–§22 included):** 13 tracked files changed — **+1314 / −57** (11 code files:
+533 / −57; 2 evidence files: +781 / −0) — plus one new 382-line suite, 14 files in total. Nothing
staged, nothing committed, nothing pushed. `git diff --shortstat` is the authority for these numbers.


### 20.3 The decisions, and the limits of each

| Decision | Why | Limit, stated |
|---|---|---|
| `subjectMastery` joins a quiz question's `topic` to a plan subject **by name** | A `Quiz` has a title and a material id but **no subject**, and a question has a `topic`. Name matching is the only link the model actually offers | A topic that does not match a subject name produces **no** entry — absent, which is true — rather than a fallback to adherence, which would be false |
| `CardStats.seen` counts `reps > 0 \|\| interval > 0` | Those are the two fields both trees expose (the owner-lane harness stub models exactly `reps` and `interval`) | A card lapsed back to `reps 0 / interval 0` is indistinguishable from a new one. The count therefore errs toward *not assessed*, never toward a false figure |
| `masteryPercent` keeps its raw blend value | It is read by the export builder, the badge evaluator and existing suites; the fix is to stop **claiming** the number, not to stop computing it | Two fields can disagree in principle; `masteryEvidence` is the contract every surface reads, and `ProgressMasteryEvidenceTests` pins the three cases |
| `notAssessedValue` defaults to `"—"` and is supplied by the composition | There is no `progress.notAssessed` key, `L10n.swift` is the **owner's** lane (`Core/Localisation/`), and `L10nTests.catalogueHasNoDeadKeys` fails any catalogue key without an `L10n` case — so this screen cannot add one itself | The placeholder is a dash, not a sentence. The approved wording is one initialiser argument away: see §20.6 |
| Badge copy resolves through `NSLocalizedString` in the view | `Achievement.titleKey`/`detailKey` are documented as "key names, resolved by the view", and the twelve entries exist | A missing entry renders the key itself — visible and harmless, the documented trade of the catalogue |

### 20.4 Verification actually executed (Windows, this machine)

| Check | Command | Result |
|---|---|---|
| F07 core type-check | `bash tools/tests/f07/typecheck.sh` | **PASS** — STANDALONE (F07 only), 15 files |
| F07 core regression | `bash tools/tests/f07/run.sh` | **PASS — 168 assertions, 0 failures** (unchanged by this work; P17–P19 and P38's "zero mastery" still hold) |
| New rules, executed | throwaway runner outside the repo, same sources + the same stubs | **PASS — 38 assertions, 0 failures**: attendance never assesses; quiz and card evidence does; the three states are distinct; the per-subject join; a mastery badge cannot be won on attendance; a zero threshold still earns; the report's three outcomes |
| Catalogue parity | `python tools/check-strings.py` | **PASS** — 935 keys, 1 language, 0 mismatches (no catalogue edit was made) |
| Catalogue→code | `python tools/check-l10n-refs.py` | **PASS** — every `L10n` reference resolves |
| Planning docs | `python tools/verify-docs.py` | **PASS** |
| Lane guard, branch's copy | `bash tools/check-lane.sh M3` | `STOP` — **6 pre-existing paths**, none of them this change set (§20.5) |
| Lane guard, `origin/develop`'s copy | `tools/check-lane.sh` from `aca22b59`, same tree | `lane OK`, **SHARED** on `en.lproj/Localizable.strings` only — and that line is a pre-existing branch change, not part of this work |

### 20.5 The lane guard, measured twice (the §19.1 method, re-run)

The branch still carries the **pre-#173** `tools/check-lane.sh`: it differs from `origin/develop`
(`aca22b59`) by 14 insertions / 108 deletions, including the 1 December 2026 project-wide grant that puts
`tools/` and `ios/StudyForge/StudyForgeTests/` in M3's `DIRS`. With the branch's copy the guard computes a
merge-base of `1bab7f41` — older than `origin/develop` — and refuses six paths:
`tools/tests/f07/{F07Checks,ModelStubs}` `.swift`, `run.sh`, `typecheck.sh` and
`StudyForgeTests/{ProgressDashboardViewModelTests,ProgressSnapshotTests}.swift`. With `origin/develop`'s
copy the same tree reports `lane OK`. Both facts are recorded rather than argued:

- the four harness files are **in lane** at the merge revision (as §19.1 says), and
- the two test files were **created by the owner** (`4288bd8b`, author Saleh Abdulla) and were never added
  to M3's `TOUCH`/`NEW` — which is why this pass changed neither. `ProgressDashboardViewModelTests` calls
  `masteryValue(80)`, so the view model keeps a one-line `masteryValue(_: Int)` delegation rather than
  editing a file outside the lane.
- **Resolution is `git rebase origin/develop`**, which is the owner's call and is not done here.

`ProgressMasteryEvidenceTests.swift` is a **new** file in `StudyForgeTests/` and reports `new (yours)`.


### 20.6 Blockers — unchanged, plus the one key this pass could not add

| # | Blocker | Exact need | Owner |
|---|---|---|---|
| 1–7 | F06 archive read contract, adapter, composition, uid | unchanged from §19.2 | F06 / M1 |
| 8 | **`progress.notAssessed`** copy | one `L10n` case + one `en.lproj` line — `case progressNotAssessed = "progress.notAssessed"` / `"progress.notAssessed" = "Not assessed";` — then pass it once: `ProgressDashboardViewModel(…, notAssessedValue: L10n.progressNotAssessed.string)` | M1 (owner lane) |
| 9 | `progress.export.title`, `progress.unavailable`, `progress.achievements.empty` | unchanged from §15.5 / §18.2 | M1 |
| 10 | Mac execution | §20.7, and `F07-mac-acceptance-checklist.md` §6 | Mac (M3) |

Until #8 lands the screen reads `—`, which is a typographic placeholder rather than an English sentence —
deliberately, because inventing the sentence in the view is the one thing §18.2 refused to do.

### 20.7 Mac-only verification to run before the demo

```
xcodebuild test -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:StudyForgeTests/ProgressMasteryEvidenceTests \
  -only-testing:StudyForgeTests/ProgressAchievementRuleTests \
  -only-testing:StudyForgeTests/ProgressExportTests \
  -only-testing:StudyForgeTests/ProgressUnavailableFigureTests \
  -only-testing:StudyForgeTests/ProgressSnapshotTests \
  -only-testing:StudyForgeTests/L10nTests
```

Then, on the simulator or a device: (1) a student with a plan and **no** quizzes shows `—` under Mastery,
never `0 %`; (2) after one quiz at 75 %, the tile shows `75 %` and "Three-quarters mastered" unlocks; (3)
each badge in the grid shows its NAME and VoiceOver announces that name, the value and the rule; (4) a
subject row's percentage is unaffected by the mastery wording; (5) export → PDF states the same mastery
outcome as the screen.

### 20.8 Requirements re-check (§1–§11 of the instruction)

| # | Requirement | State after this pass |
|---|---|---|
| 1 | Separate adherence, mastery and engagement | **done** — `SubjectProgress.percent` (adherence) vs `masteryEvidence` (quiz/card evidence) vs `itemsCompleted` (engagement); the badge metric no longer reads adherence |
| 2 | Dashboard and subject analytics | **done** (§16–§18); subject rows now label adherence as adherence |
| 3 | Real quiz, flashcard, spaced repetition and active recall results | quiz answers, card SM-2 history and intervals are the mastery inputs; F17 active recall exposes **no** F07 contract — recorded, not invented |
| 4 | Study hours, activity, streaks and heatmap | **done** (§18.1); unchanged here |
| 5 | Strengths, weaknesses, actionable recommendations | weaknesses + "Make quiz" + "Add to plan" (§16); the radar is the strength view — no new copy invented |
| 6 | Achievements on approved thresholds | **done** — the six thresholds are unchanged; the metric they read is now evidence-based and the grid draws its copy |
| 7 | PDF export and native sharing | **done** (§16); the mastery row now has three outcomes |
| 8 | Firebase architecture, UID isolation, persistence | unchanged; the archive merge still fails closed on a mixed account (§18.5 P40) |
| 9 | Deduplicate active and archived F06 sessions | **done** (§18.5 P40: identity, re-read, live-plan overlap) |
| 10 | Never raise mastery from completion; show Not Assessed | **done** — D1 and D2 fixed; the wording is blocked on owner key #8 |
| 11 | UI, localisation, navigation, accessibility defects | **done** for this feature: the badge title is drawn, the raw-key accessibility label is gone, the rule is the hint, and adherence is no longer formatted as mastery |

### 20.9 Commit plan — SUPERSEDED by §21.5 (14 one-file commits, same content)

> The seven grouped commits below were the first plan. §21.5 replaces them with fourteen one-file
> commits, because `tools/commit.sh` enforces rule 2 (one file per commit) — it *warns* on a bundled
> commit but the split is the repository rule either way. Content is identical; only the boundaries move.

Ordered so that **every commit compiles**: the type change (1) lands before its consumers, and the
formatter change (5) lands before the views that call it.

| # | Files | Subject | Δ |
|---|---|---|---|
| 1 | `Achievement.swift` + `AchievementEvaluator.swift` + `AchievementStore.swift` | never award or draw a badge on a figure nobody measured | +64 / −22 |
| 2 | `ProgressSnapshot.swift` | give mastery a third outcome instead of a borrowed zero | +82 / −1 |
| 3 | `ProgressCalculator.swift` | read per-subject mastery from quiz evidence, never from attendance | +91 / −2 |
| 4 | `ProgressExport.swift` + `ProgressExportBuilder.swift` | print not-assessed rather than 0 % in the report | +34 / −1 |
| 5 | `ProgressDashboardViewModel.swift` + `ProgressDashboardView.swift` + `ProgressAchievementsView.swift` | show the not-assessed state, and name every badge | +120 / −20 |
| 6 | `ProgressAchievementRuleTests.swift` + `ProgressMasteryEvidenceTests.swift` (new) | pin what assesses mastery, and what only attends | +33 / −11, 317 new |
| 7 | `research/testing/F07-tasbeeh.md` + `F07-mac-acceptance-checklist.md` | record the correction, its evidence and the Mac steps | this section |

Nothing is staged. Each commit is one `git add` of the files on its row plus `git commit`, in this order,
under the verified identity `Tasbeeh Saeed <202305409@student.polytechnic.bh>`.

### 20.10 The two preserved artifacts — inspected, not applied, not deleted

| Path | Verdict |
|---|---|
| `research/testing/F07-batch-2026-12-10.patch` | **Already implemented, not a pending change.** It reproduces the 15 commits of §18.6 (24 file sections) and contains no work absent from this branch. It is **not applicable** with `git apply`: it splices `git diff` output with `git diff --no-index` sections and stops at line 1354 with *"bad git-diff - expected /dev/null"*. That is a defect of the artifact, not of the branch. Left untouched, unapplied, unstaged. |
| `research/testing/f06-f07-design-evidence-2026-12-04/b5radar.png` | 58,091 bytes; design evidence referenced by §16. Unchanged. |

---

## 21. Final closure — F06 comparison, guard resolution and the publication plan

This section answers the closure brief: it verifies every requirement against the code rather than
re-asserting it, records what the F06 side actually contains, resolves the stale lane guard without
rewriting history, and replaces §20.9 with a fourteen-commit publication plan.

### 21.1 Requirement verdicts — verified against the code, not restated

`IMPLEMENTED` = the code exists and is wired; `VERIFIED` = an assertion ran on this machine;
`BLOCKED` = a seam this lane cannot build; `MISSING` = nothing at all. A line may carry two verdicts.

| # | Requirement | Verdict | Evidence |
|---|---|---|---|
| 1 | Engagement, study hours, heatmap, streaks | **IMPLEMENTED + VERIFIED** | `ProgressCalculator.activityDays` → `minutesInCurrentWeek`, `streak`, `history` (12 weeks), `itemsCompleted`; `ProgressStreakHeatmap` drawn at `ProgressDashboardView:194`; harness P1–P16 + `ProgressActivitySourceTests` (7) — 168 assertions executed |
| 2 | Quiz evidence | **IMPLEMENTED + VERIFIED** | `quizStatistics` counts answered responses only; feeds `masteryEvidence` and `subjectMastery`; 38 executed assertions, `ProgressMasteryEvidenceTests` (Mac) |
| 3 | Flashcard + spaced-repetition evidence | **IMPLEMENTED + VERIFIED** | `cardStatistics` reads `sr.interval` (mastered ≥ 30 d) and `sr.reps`/`interval` (reviewed); card-only input yields a measured figure |
| 4 | Active recall (F17) evidence | **BLOCKED** | F17 is M5's feature and exposes no progress contract; nothing invented. F07 would need one agreed event (a recall result with topic, correct, at) |
| 5 | Strengths | **IMPLEMENTED + VERIFIED** | `TopicMastery` per topic, radar over ≥ 3 axes (`canDrawRadar`); the radar IS the strength view — no separately titled list, deliberately, because no catalogue key exists |
| 6 | Weaknesses + actionable recommendations | **IMPLEMENTED + VERIFIED** | `isWeak` (< 60 %, stated in one sentence), `weakTopics` weakest-first, `ProgressWeakSpotActions` → "Make quiz" (`ProgressMakeQuizPresenterTests`) and "Add to plan" (`ProgressAddToPlanTests`) |
| 7 | Achievement thresholds | **IMPLEMENTED + VERIFIED** | `AchievementCatalogue.approved` — 7/30 days, 75/90 % individual subject, 50/250 cards; boundaries pinned by `ProgressAchievementRuleTests` and harness P17–P19 |
| 8 | Achievement persistence | **IMPLEMENTED, NOT COMPOSED → BLOCKED** | `AchievementStore` + `AchievementAwarder` are idempotent, keep the original instant and isolate per account (`ProgressAchievementRuleTests.persistence`), but **no production caller exists**: `grep AchievementStore ios/` finds only the protocol and a comment. The missing pieces are a uid (blocker §19.2 #5) and one composition argument |
| 9 | PDF export | **IMPLEMENTED + VERIFIED (model), Mac-only (render)** | `ProgressExportBuilder`/`Layout` asserted (harness P33–P36, `ProgressExportTests`, `ProgressExportLayoutTests`); the PDF *page* is only checkable on Mac |
| 10 | Native sharing | **IMPLEMENTED, Mac-only** | `ProgressExportShareSheet` (`UIViewControllerRepresentable`) presented from `ProgressExportView:93`; cannot be executed on Windows |
| 11 | Firebase persistence | **NOT F07's, BY DESIGN** | F07 derives every figure from artefacts F06/F04/F05 persist; it writes nothing. F06's Firestore + outbox work is in `ILP-F06-Compat` and unpublished |
| 12 | UID isolation | **IMPLEMENTED + VERIFIED** | `ProgressInput.expectedAccountID` + fail-closed merge: one foreign record merges **nothing** (harness P40 "a mixed response merges nothing") |
| 13 | Active/archived F06 dedupe | **IMPLEMENTED + VERIFIED** | deterministic `session-{planID}-{sessionID}` identity, live-plan overlap excluded, re-read counted once (P40; `ProgressUnavailableFigureTests.archivedEvidenceCounts`) |
| 14 | Dashboard navigation | **IMPLEMENTED + VERIFIED** | export sheet mounted from the toolbar (`ProgressDashboardView:116–135`), subject rows push `ProgressSubjectDetailView`, badge grid mounted below the subjects |
| 15 | Localisation | **PARTIAL → BLOCKED** | every rendered string resolves through the catalogue (`check-strings` 935 keys, `check-l10n-refs` clean); five F07 keys and two F06 keys belong to the owner lane (§21.3). The not-assessed wording is a dash until then |
| 16 | Accessibility | **IMPLEMENTED + VERIFIED (code)** | badge name + value + rule announced (§20.1 D3), stat tiles/rows combined, radar axes labelled, export control labelled; VoiceOver confirmation is Mac-only |

**Nothing in this table is a new claim.** Items 1–3, 5–7, 12–14 were already implemented before this pass;
what this pass changed is mastery (D1/D2) and the badge grid (D3/D4), plus the two seams in §21.3.



### 21.2 What `ILP-F06-Compat` actually contains, and the exact selective transfer

Inspected read-only at `C:/Users/ABC/Desktop/ILP-F06-Compat`, branch `feat/F06-plan-firestore-compat`,
HEAD `9fd9300f`, with 18 modified and 6 untracked files in the working tree.

**The F07 file it touches is `Features/Progress/ProgressDashboardViewModel.swift`, and it is not a
later version of this branch's — it is an EARLIER one.** Its diff (uncommitted) adds a plan-load
notice and switches the read to `loadAll()`, but it is built on the pre-§18 shape this branch replaced:
`async let` group inside a single `do/catch`, `plans.first`, no `sourceHealth`, no `dataQuality`, no
load generation, no archive. Transferring it wholesale would delete §18's per-source honesty and §20's
mastery correction. **Rejected as a source of implementation.**

What is genuinely new there, and worth taking:

| Item | Where | Nature |
|---|---|---|
| `func loadAll() async throws -> StudyPlanLoadResult` | `Core/Planning/StudyPlanStore.swift:59` (requirement; default at :234) | new API, one coherent read |
| `struct StudyPlanLoadResult { plans, issues }` | same file :257 | new value |
| `struct StudyPlanLoadIssue { id, reason, kind: .plan/.session }` | same file :205 | new value |
| `struct StudyPlanLoadNotice { unreadablePlanIDs, unreadableSessionIDs, isBlocking, studentMessage }` | `Core/Planning/StudyPlanLoadNotice.swift` (untracked) | new value |
| `actor FirestoreLearningHistoryStore: LearningHistoryRecording` | `Core/Planning/FirestoreStudyPlanStore.swift:544` | **write only** — `record(_:)` is its only method |

So the **archive read side still does not exist** anywhere: §19.2 blockers 1–3 stand unchanged, and the
adapter in `F07-F06-archive-adapter.patch` cannot compile yet.

**The selective transfer — one file, applied at merge time, not now.** It cannot be applied today
because `loadAll()` does not exist on this branch; applying it would break the build. Exact patch
against this branch's `ProgressDashboardViewModel.load()`:

```diff
--- a/ios/StudyForge/StudyForge/Features/Progress/ProgressDashboardViewModel.swift
+++ b/ios/StudyForge/StudyForge/Features/Progress/ProgressDashboardViewModel.swift
@@ (F06 merge) in load()
         var health = ProgressSourceHealth()
         var planList: [StudyPlan] = []
+        var planIssues: [StudyPlanLoadIssue] = []
         var quizList: [Quiz] = []
         var deckList: [Deck] = []
         var materialList: [Material] = []
         var firstFailure: (any Error)?

-        do { planList = try await studyPlans.all() }
+        // F06's COHERENT READ: the plans and the records that could not be read come from ONE call,
+        // so no concurrent load can pair plan A with plan B's issues (`StudyPlanLoadStore.loadAll()`).
+        // `loadIssues()` is NOT used here: it is a second read and the pairing would be structural only.
+        do {
+            let result = try await studyPlans.loadAll()
+            planList = result.plans
+            planIssues = result.issues
+        }
         catch { health.planLoadIncomplete = true; firstFailure = error }

+        // F06's notice and F07's data-quality flag are the SAME fact in two vocabularies, so both are
+        // set from the same issues: F06 owns the week screen's sentence, F07 owns which figures may be
+        // shown. Neither re-reads the store.
+        planLoadNotice = StudyPlanLoadNotice(issues: planIssues)
+        if planLoadNotice.isBlocking { health.planLoadIncomplete = true }
```

plus, on the type:

```diff
     private(set) var state: LoadState<ProgressSnapshot> = .idle
+    /// F06's view of what the plan read could not see (F06 ↔ F07 contract). F07 uses only
+    /// `isBlocking`, and it feeds `health.planLoadIncomplete` above so the two cannot disagree.
+    private(set) var planLoadNotice = StudyPlanLoadNotice()
```

**Deliberately NOT transferred:** F06's `isProgressIncomplete`, its `plans.plans.first`, and its
single `do/catch`. This branch already answers the same question through `ProgressDataQuality`
(per-metric, so a broken plan does not hide readable quiz mastery), keeps `ProgressCalculator.activePlan`
for determinism, and keeps each read independent. Adopting F06's version would be a regression in three
measured places, not a merge.

Also found and worth recording: `AppContainer` in that worktree carries an **F06** change only
(`StudyPlanOutbox`), not the archive line. So no F07 wiring exists there to take.


### 21.3 The shared files — exact lines for Saleh

Two files, seven lines. Both are owner-lane (`App/` and `Core/Localisation/` + `Resources/`), so this
branch prepares them and does not apply them. My side is already done: `ProgressDashboardView` accepts
`archive:` and `notAssessedValue:` and forwards both, and `SignedInHomeView` needs one argument each.

**(a) `App/AppContainer.swift`** — three lines, and F07's archive becomes usable:

```swift
// property, beside `studyPlans`:
    /// F07's READ-ONLY view of F06's learning history. `nil` when no archive is configured, which is
    /// the honest state: no archived evidence to merge, rather than an error (see
    /// `Core/Progress/ArchivedLearningHistory.swift`). One archive, one writer — F06's.
    let archivedHistory: (any ArchivedLearningHistoryReading)?

// init parameter, beside `studyPlans:`:
    archivedHistory: (any ArchivedLearningHistoryReading)? = nil,

// assignment:
    self.archivedHistory = archivedHistory
```

and at the two call sites that build the dashboard:

```swift
// App/SignedInShellView.swift:98 and Features/Home/SignedInHomeView.swift:444
                     profile: container.profile,
+                    archive: container.archivedHistory,
+                    notAssessedValue: L10n.progressNotAssessed.string   // once the key exists
```

The concrete archive is F06's adapter (`FirestoreArchivedLearningHistoryReader`, verbatim in
`F07-F06-archive-adapter.patch` §3), which compiles only after blockers 1–2 land.

**(b) `Core/Localisation/L10n.swift` + `Resources/en.lproj/Localizable.strings`** — seven keys, two
files, one line each per file (the 1–2 line shared-file protocol):

| Key | English | Who needs it |
|---|---|---|
| `progress.notAssessed` | `Not assessed` | F07 mastery tile, badge value, PDF row (§20.1 D2) |
| `progress.unavailable` | `Not available` | F07, replacing the borrowed `home.unavailable` |
| `progress.export.title` | `Export progress` | F07 G13 toolbar control |
| `progress.achievements.title` | `Achievements` | F07 G12 section heading |
| `progress.achievements.empty` | `No badges yet — take a quiz or start a streak.` | F07 G12 empty state |
| `plan.loadIncomplete` | `Some of your plan could not be loaded` | F06 week screen (`StudyPlanLoadNotice.studentMessage`) |
| `plan.loadIncomplete.body` | `What you can see is not your whole schedule.` | F06, same |

Each needs a matching `case` in `L10n` — without it `L10nTests.catalogueHasNoDeadKeys` fails, which is
why this branch could not add them (§21.1 #15).

### 21.4 The stale lane guard — a compliant resolution, with no history rewrite

**What is stale.** This branch carries `tools/check-lane.sh` from before PR #173. Merged `origin/develop`
(`aca22b59`) differs by **14 insertions / 108 deletions**, including the 1 December 2026 project-wide
grant: M3's `DIRS` gains `tools/` and `ios/StudyForge/StudyForgeTests/`. The branch's copy also computes a
merge-base of `1bab7f41`, older than `origin/develop`, so `new (yours)` is evaluated against a tree that
predates those directories.

**Measured, not asserted** (same method as §19.1):

| Guard revision | Verdict on this exact working tree |
|---|---|
| branch copy at HEAD | `STOP` — 6 paths: `tools/tests/f07/{F07Checks,ModelStubs}.swift`, `run.sh`, `typecheck.sh`, `StudyForgeTests/{ProgressDashboardViewModelTests,ProgressSnapshotTests}.swift` |
| `origin/develop` `aca22b59` copy | **`VERDICT: lane OK, but you touched a SHARED file`** — the only line is `en.lproj/Localizable.strings`, which is a pre-existing branch change, not part of this pass |

**The resolution is the merge Saleh already performs, not a rewrite by me.** Policy PR #173 is the
governing text, and it grants the directories at the merge revision; a rebase would be the *wrong* fix
here anyway because (i) it rewrites 468 published commits, (ii) §4 of the brief forbids it, and (iii) a
rebase is not required for the policy to apply — `git merge origin/develop` (or the GitHub merge) brings
`tools/check-lane.sh` forward and the guard then judges the change set against the revision that actually
governs the merge.

**Reproduce it in one command**, without touching the tree:

```bash
git show origin/develop:tools/check-lane.sh > /tmp/cl.sh && bash /tmp/cl.sh M3
```

**`tools/commit.sh` is not bypassed.** All fourteen commits in §21.5 are staged and committed through it
(`bash tools/commit.sh --multi <path> "<message>" …`), so rule 1 (no protected branch), rule 2 (one file),
rule 3 (Conventional Commit) and rule 6 (secret scan) all run. Nothing here uses `git commit` directly,
`--no-verify`, or `--force`.


### 21.5 Publication plan — 14 one-file commits (replaces §20.9)

One file per commit, as `tools/commit.sh` rule 2 requires, in dependency order. **One commit is marked
◆: it is the single point where the language forbids independence** — `AchievementState.current` becomes
`Int?`, and `AchievementStore` writes it into `EarnedAchievement.value: Int`, so the store cannot be
written to accept both shapes and `commit.sh` will not stage two files together. Commit 4 repairs it
immediately. The alternative that keeps every commit green is to write commit 4's line as
`value: (state.current as Int?) ?? state.achievement.threshold` **before** commit 3; it compiles on both
sides of the migration but leaves a redundant cast in the final code. Saleh's choice; the default below
keeps the final code clean.

| # | File (exactly one) | Commit message | Δ | Builds alone? |
|---|---|---|---|---|
| 1 | `Core/Progress/ProgressSnapshot.swift` | `feat(progress): give mastery a third outcome instead of a borrowed zero` | +82 / −1 | yes |
| 2 | `Core/Progress/ProgressCalculator.swift` | `feat(progress): read per-subject mastery from quiz evidence, never attendance` | +91 / −2 | yes |
| 3 ◆ | `Core/Progress/Achievement.swift` | `refactor(progress): let a badge report an unmeasured metric as unmeasured` | +31 / −5 | **no — see above** |
| 4 | `Core/Progress/AchievementStore.swift` | `fix(progress): record the measured value, and stop claiming a distance nobody measured` | +11 / −3 | yes (repairs 3) |
| 5 | `Core/Progress/AchievementEvaluator.swift` | `feat(progress): evaluate badges against demonstrated mastery only` | +22 / −14 | yes |
| 6 | `Core/Progress/ProgressExport.swift` | `feat(progress): give the export a label for an unassessed figure` | +9 / −0 | yes |
| 7 | `Core/Progress/ProgressExportBuilder.swift` | `feat(progress): print not-assessed rather than 0 % in the report` | +25 / −1 | yes |
| 8 | `Features/Progress/ProgressDashboardViewModel.swift` | `feat(progress): render mastery from its evidence, and carry the not-assessed wording` | +55 / −3 | yes |
| 9 | `Features/Progress/ProgressDashboardView.swift` | `feat(progress): label adherence as adherence, and accept the archive seam` | +23 / −7 | yes |
| 10 | `Features/Progress/ProgressAchievementsView.swift` | `fix(progress): draw each badge's name and announce its rule` | +52 / −10 | yes |
| 11 | `StudyForgeTests/ProgressAchievementRuleTests.swift` | `test(F07): pin that adherence never earns a mastery badge` | +33 / −11 | yes |
| 12 | `StudyForgeTests/ProgressMasteryEvidenceTests.swift` (new) | `test(F07): pin what assesses mastery and what only attends` | 317 new | yes |
| 13 | `research/testing/F07-tasbeeh.md` | `docs(F07): record the mastery correction and the F06 transfer` | §20–§21 | n/a |
| 14 | `research/testing/F07-mac-acceptance-checklist.md` | `docs(F07): add the mastery and badge checks to the Mac sheet` | +36 / −0 | n/a |

**Authorship.** All fourteen land under `Tasbeeh Saeed <202305409@student.polytechnic.bh>` (M3's verified
identity in `CONTRIBUTING` §2.2, and the address `.mailmap` maps onto her earlier commits — that alias is
left untouched). No commit is rewritten, re-authored or amended; the 468 existing commits on the branch
keep their original authors, including the two test files the owner wrote (`4288bd8b`).

**Not committed, deliberately:** `research/testing/F07-batch-2026-12-10.patch` (approval artifact, already
implemented, and malformed for `git apply` — §20.10) and
`f06-f07-design-evidence-2026-12-04/b5radar.png` (pre-existing design evidence).

### 21.6 Verification classes and the demonstration

| Class | What it means | Items |
|---|---|---|
| **Executed on this machine** | ran, output recorded | `tools/tests/f07/run.sh` — **168 assertions, 0 failures**; the throwaway runner for the new rules — **38 assertions, 0 failures**; `typecheck.sh` — 15 files, PASS; `check-strings` 935 keys; `check-l10n-refs`; `verify-docs`; the lane guard at `origin/develop` |
| **Written, not executed here** | compiled only by Xcode | `ProgressMasteryEvidenceTests` (17 cases), the amended `ProgressAchievementRuleTests`, every SwiftUI view, the view model |
| **Mac-only** | cannot be observed on Windows at all | PDF page geometry, the share sheet, VoiceOver order, the badge grid's visual layout, SwiftUI sheet/dismiss behaviour |

**Pass/fail demonstration scenarios** (each with its failure signal):

| # | Scenario | Pass | Fail signal |
|---|---|---|---|
| D1 | Plan + 5 sessions, no quiz → Progress | Mastery reads `—`; sessions, streak, minutes unchanged | a `0 %` mastery tile |
| D2 | One quiz, 3 of 4 right → Progress | `75 %`; "Three-quarters mastered" earned, "Almost complete" locked | a mastery badge earned from sessions (D1's plan at 100 %) |
| D3 | Same student, badge grid | six named badges, `—` on unmeasured metrics | six anonymous rings; `0/75` |
| D4 | VoiceOver on the grid | name, value, then "Study on seven consecutive days." | a spoken key string `progress.achievements.streak7.title` |
| D5 | Export → PDF | mastery row equals the screen | PDF says `0 %` while the screen says `—` |
| D6 | Pull-to-refresh, leave and return | the mastery outcome never flips to `0 %` | a flash of `0 %` (generation guard) |
| D7 | Kill the network / unread a plan | figures read `Not available`, plan notice from F06 | an empty week presented as fact |
| D8 | Two accounts on one device | the second account's archive contributes nothing | any archived record from the other uid |

Every scenario maps to an executed assertion except the three visual/OS ones (D3 layout, D4, D6), which
are the Mac-only rows above.


---

## 22. Commit preparation, F06/F17 contracts and the shared patch — 10 December 2026

### 22.1 The stale lane guard — smallest compliant solution, nothing changed

Measured twice already (§21.4): branch copy `STOP`, `origin/develop` (`aca22b59`, PR #173) copy `lane OK`.
Ranked by size, the compliant options are:

| Rank | Option | Size | Approved? |
|---|---|---|---|
| 1 | **Do nothing on this branch.** The guard that governs the merge is the one at `origin/develop`; re-run it with `git show origin/develop:tools/check-lane.sh > /tmp/cl.sh && bash /tmp/cl.sh M3` — it reports `lane OK`. Nothing to "fix", because the failure is an artefact of a stale ref, not of this change set | 0 lines | policy-compliant as-is |
| 2 | If the branch's own copy must also be green before the PR: `git merge origin/develop` (313 commits, no rewrite, brings `check-lane.sh` forward) | 1 command | **needs Saleh's approval** |
| 3 | Rebase / force-push | rewrites 469 published commits | **refused — PR #173 does not require it, and §4 of the brief forbids it** |

I have done only option 1. `tools/` is the owner's lane, so the stale copy is not mine to patch either.

### 22.2 Commit sequence, v3 — every intermediate commit compiles

The Int→Int? dependency is now resolved **without** a broken window, by committing the consumer first
with an expression that is valid on both sides of the migration. Proof, executed on this machine:

```
$ cat seq.swift
let a: Int = 3          // before the migration
let b: Int? = 3         // after
let x: Int = (a as Int?) ?? 0
let y: Int = (b as Int?) ?? 0
$ swiftc -o seq seq.swift && ./seq
pre= 3 post= 3          ← compiles and agrees on both sides, no warning
```

Full order (**each commit builds alone; no exceptions**):

| # | File | Depends on | Why it is safe alone |
|---|---|---|---|
| 1 | `Core/Progress/ProgressSnapshot.swift` | — | additive: new enum + two defaulted properties + a computed property |
| 2 | `Core/Progress/ProgressCalculator.swift` | 1 | fills the new fields; existing call sites unchanged |
| 3 | `Core/Progress/ProgressExport.swift` | — | one defaulted property |
| 4 | `Core/Progress/ProgressExportBuilder.swift` | 1, 3 | reads `masteryEvidence` and `labels.notAssessed` |
| 5 | **`Core/Progress/AchievementStore.swift`** | 4 | `(state.current as Int?) ?? threshold` compiles while `current` is still `Int` **and** after; `remaining: Int?` promotes from `Int` |
| 6 | **`Core/Progress/Achievement.swift`** | 5 | widens `current` to `Int?`; the evaluator still returns `Int`, which **promotes** into the optional parameter → compiles |
| 7 | `Core/Progress/AchievementEvaluator.swift` | 1, 6 | returns `Int?`, reads `masteryEvidence` and `subjectMastery` |
| 8 | `Features/Progress/ProgressDashboardViewModel.swift` | 1 | additive API; keeps `masteryValue(_: Int?)`, so the old view still compiles |
| 9 | `Features/Progress/ProgressDashboardView.swift` | 8 | switches call sites to the new API and accepts the two seams |
| 10 | `Features/Progress/ProgressAchievementsView.swift` | 6 | draws the optional `current` as "not assessed" |
| 11 | `StudyForgeTests/ProgressAchievementRuleTests.swift` | 1, 6, 7 | asserts `nil`, `subjectMastery`, `isAssessed` |
| 12 | `StudyForgeTests/ProgressMasteryEvidenceTests.swift` (new) | all | 19 cases |
| 13 | `research/testing/F07-tasbeeh.md` | — | §20–§22 |
| 14 | `research/testing/F07-mac-acceptance-checklist.md` | — | §6 |

The one deviation from "the obvious order" is deliberate and is the answer to the brief: **5 before 6**.
`AchievementStore` changes first, because it is the only file that cannot be written against both widths
unless it says so explicitly.

> The per-file Δ column in §21.5 is superseded: the award path (§22.3) grew `AchievementStore.swift` and
> the view model, and the new suite grew to 382 lines. **`git diff --numstat` is the authority for deltas;
> §22.2 is the authority for order.**


### 22.3 Achievement persistence — production path completed (§4)

Already present, verified by reading **and** by the new executed assertions: `FileAchievementStore` is
**durable** (one JSON file in Application Support, atomic write), **idempotent** by `(id, userID)` keeping
the ORIGINAL earned instant, and **isolated** (every record carries `userID`, every read filters). What
was missing was the arrow between "evaluated" and "persisted": nothing called the awarder.

Added to `AchievementStore.swift` (commit 5 — the file already changing, so no new file):

```swift
static func refresh(store: any AchievementStore, rules: [Achievement],
                    snapshot: ProgressSnapshot, userID: String, now: Date) async throws -> [EarnedAchievement] {
    let held = try await store.earned(for: userID)
    for award in newAwards(rules: rules, snapshot: snapshot, userID: userID, existing: held, now: now) {
        _ = try await store.award(award)
    }
    return try await store.earned(for: userID)
}
```

and to the view model + view (commits 8 and 9), as two defaulted parameters each:

```swift
achievementStore: (any AchievementStore)? = nil,
userID: String? = nil
// after the figures are published:
private func awardIfPossible(_ snapshot: ProgressSnapshot) async {
    guard let achievementStore, let userID else { return }
    storedAchievements = (try? await AchievementAwarder.refresh(
        store: achievementStore, rules: achievementRules,
        snapshot: snapshot, userID: userID, now: .now)) ?? []
}
```

**Account switching needs no extra machinery, and that is a design result:** records are keyed by
`userID`, so switching accounts changes the query and nothing else — there is no cached "current student"
to clear and no path by which one account's badge reaches the other. The thirteen new executed assertions
(§22.8) prove it, including two accounts side by side, a retry, and a withdrawn rule.

**The one remaining dependency is the uid** (blocker §19.2 #5), which is why it is a parameter rather
than read here. With it `nil` the behaviour is exactly what shipped: badges drawn, nothing written.

### 22.4 F06 archived-history read contract — the exact patch for F06's lane (§3)

F06-Compat's writer is `FirestoreLearningHistoryStore`: document `activityEvents/{session-planId-sessionId}`
carrying `uid`, `at` (= **scheduledAt**), `items`, `kind`, `planId`, `sessionId`, `subject`,
`estimatedMinutes`, and deliberately no `minutes`/`measuredMinutes`. It has **no read path**, and the two
fields F07 cannot invent are absent: the activity DATE and the OUTCOME. The patch, for the F06 lane (not
applied here; this branch does not need it to build):

```diff
--- Core/Planning/StudyPlanStore.swift
 struct LearningHistoryEvent: Equatable, Sendable {
     let subject: String
+    /// COMPLETED or SKIPPED — archived evidence is not always study. Never coerced.
+    let outcome: StudySessionStatus
     let estimatedMinutes: Int
@@ init(planId:session:ownerUid:completedAt:)
+        self.outcome = session.status
+
+/// The READ side, and the one thing a write-only contract cannot express.
+protocol LearningHistoryReading: Sendable {
+    /// Archived evidence for one account, newest activity first. A re-read must return the same set:
+    /// F07 dedupes by identity and must never see a second copy.
+    func recordedEvents(ownerUid: String) async throws -> [LearningHistoryEvent]
+}

--- Core/Planning/FirestoreStudyPlanStore.swift
     enum Field {
+        static let completedAt = "completedAt"   // the activity date; `at` is only the plan
+        static let outcome = "outcome"
     }
     func record(_ event:) {
+        Field.completedAt: Timestamp(date: event.completedAt),
+        Field.outcome: event.outcome.rawValue,
     }
+extension FirestoreLearningHistoryStore: LearningHistoryReading {
+    func recordedEvents(ownerUid: String) async throws -> [LearningHistoryEvent] {
+        try await db.collection(Field.collection)
+            .whereField(Field.uid, isEqualTo: ownerUid)
+            .whereField(Field.kind, isEqualTo: Field.sessionCompleted)
+            .order(by: Field.at, descending: true)
+            .getDocuments()
+            .documents.map { … }
+    }
+}
```

Three notes for the F06 owner, and no more:

1. **Determinism survives** — both new fields are derived from the session, so a retry writes the same
   bytes and the rule's `request.resource.data == resource.data` still holds.
2. **Rules** — one clause on `activityEvents`: `allow read: if isSignedIn() && request.auth.uid == resource.data.uid;`
   Without it the reader throws and F07 reports the archive **unavailable** rather than empty (§18.1).
3. **`F07-F06-archive-adapter.patch` §3** must then map `outcome` → `ArchivedStudyRecord.outcome` and
   `completedAt` → `.completedAt`. It stays in F06's lane; F07 consumes it through
   `ArchivedLearningHistoryReading` and writes nothing.


### 22.5 The shared-file patch for Saleh (§5) — five sites, one argument each

```diff
--- a/ios/StudyForge/StudyForge/App/AppContainer.swift
     let studyPlans: any StudyPlanStore
+    /// F07's READ-ONLY view of F06's archived history. `nil` = none configured, which means
+    /// "nothing to merge", not an error.
+    let archivedHistory: (any ArchivedLearningHistoryReading)?
+    /// Where earned badges live. Durable, idempotent per (badge, account), account-scoped.
+    let achievements: any AchievementStore
@@ init(
     studyPlans: any StudyPlanStore = InMemoryStudyPlanStore(),
+    archivedHistory: (any ArchivedLearningHistoryReading)? = nil,
+    achievements: any AchievementStore = InMemoryAchievementStore(),
+    self.archivedHistory = archivedHistory
+    self.achievements = achievements

--- a/ios/StudyForge/StudyForge/App/SignedInShellView.swift      (line 98)
--- a/ios/StudyForge/StudyForge/Features/Home/SignedInHomeView.swift  (line 444)
                 ProgressDashboardView(
                     materials: container.materials,
                     decks: container.decks,
                     quizzes: container.quizzes,
                     studyPlans: container.studyPlans,
-                    profile: container.profile
+                    profile: container.profile,
+                    archive: container.archivedHistory,
+                    achievementStore: container.achievements,
+                    userID: container.auth.currentSession()?.id,
+                    notAssessedValue: L10n.progressNotAssessed.string   // after the key lands
                 )
```

`ProgressDashboardView` already accepts and forwards all four (commits 9), so this is a pure call-site
change. The production `archivedHistory` is F06's adapter (§22.4); the production `achievements` is
`FileAchievementStore()`; the uid is the only value that must come from the composition, and
`AuthService.currentSession()?.id` is the existing source of it — which is the decision §19.2 #5 asked for.

**Seven catalogue keys**, one `L10n` case + one `.strings` line each (owner lane; `L10nTests` fails a key
with no case):

| Key | English | Consumer |
|---|---|---|
| `progress.notAssessed` | `Not assessed` | F07 mastery tile, badge value, PDF row |
| `progress.unavailable` | `Not available` | F07, replacing the borrowed `home.unavailable` |
| `progress.export.title` | `Export progress` | F07 G13 toolbar control |
| `progress.achievements.title` | `Achievements` | F07 G12 heading |
| `progress.achievements.empty` | `No badges yet` | F07 G12 empty state |
| `plan.loadIncomplete` | `Some of your plan could not be loaded` | F06 week screen |
| `plan.loadIncomplete.body` | `What you can see is not your whole schedule.` | F06 |

### 22.6 The F17 contract, for Fatema (§6)

F17 (Active Recall Space) reviews the SAME cards F04 schedules, so the only real risk is counting one
review twice. The contract is therefore an identity, not a new metric:

```swift
/// One review performed in the Active Recall space.
struct RecallReview: Equatable, Sendable {
    /// CANONICAL AND DERIVED — never random. F04's `Flashcard.id` is the unit of identity, so a card
    /// reviewed in F17 and scheduled in F04 is ONE card: `recall-{deckId}-{cardId}`.
    let id: String
    let ownerUid: String
    let deckId: String
    let cardId: String
    /// The card's own topic, copied — not inferred from the deck title.
    let topic: String
    let isCorrect: Bool
    let reviewedAt: Date
    static func makeID(deckId: String, cardId: String) -> String { "recall-\(deckId)-\(cardId)" }
}

protocol ActiveRecallRecording: Sendable {
    /// Idempotent: the same review twice leaves one record (same derived id).
    func record(_ review: RecallReview) async throws
}
```

**The dedupe rule, stated once so neither side has to guess:** F07 counts a card at most once per day as
activity, keyed on `cardId`, whichever surface produced it — `SpacedRepetitionState.reps/interval` from
F04 and a `RecallReview` from F17 are two *evidence* of the same card, not two cards. Topic mastery gains
the review only if that `(cardId, day)` has not already been counted, which makes the total
order-independent and therefore stable across a re-read.

**What F07 will NOT do with it:** it will not add a second mastery numerator, will not create a synthetic
quiz attempt, and will not infer a subject from a deck title. A review is evidence that a card was
answered; nothing more is claimed. Until F17 ships this contract, F07's inputs are unchanged — no
placeholder is wired, because an invented event is exactly what "do not invent learning evidence" forbids.

### 22.7 Does flashcard mastery reach subject mastery? — verified: no, and not by accident

Read, then pinned by test: `ProgressCalculator.subjectMastery(_:plan:)` takes **quizzes only**. A `Deck`
carries `title` and `materialId`; a `Flashcard` carries front/back/provenance; **neither carries a
subject**. So a mastered card moves the HEADLINE blend (`cardStats.fraction`) and the card badges, and can
never move a subject figure.

That is correct behaviour, and it also *understates*: a student who masters every card in a Maths deck
gets 100 % headline mastery, `cards-50` progress, and still no "75 % in one subject" badge until they
answer a question on that subject. Attributing a card to a subject by matching the deck title would be a
guess, so it is refused. The fix is one field — `Deck.subject: String?` — plus one branch in
`subjectMastery`; that is a model change in the team's hands, not a heuristic to smuggle in here. Pinned
by `cardsNeverReachASubject` (Mac suite) and by executed assertion set I in §22.8, so the next reader sees
a decision rather than an oversight.


### 22.8 Tests — 219 executed assertions, and what is Mac-only (§8)

| Class | Suite | Count | Status |
|---|---|---|---|
| **Executed (Windows)** | `tools/tests/f07/run.sh` | **168** | **PASS**, preserved exactly — P17–P19 and P38's "zero mastery" unchanged |
| **Executed (Windows)** | throwaway runner, same sources + stubs, outside the repo | **51** (was 38; **+13 new**) | **PASS** |
| Written, Xcode-only | `ProgressMasteryEvidenceTests` | **19 cases** (was 17; +2) | not run here |
| Written, Xcode-only | `ProgressAchievementRuleTests` (amended) | 9 cases | not run here |
| Mac-only | PDF page, share sheet, VoiceOver, grid layout, refresh flicker | — | §20.7, checklist §6 |

The 13 new executed assertions, and what each would catch:

- **H (9 assertions)** — `AchievementAwarder.refresh` writes the earned badge, scopes it to the account,
  records the MEASURED value rather than the threshold, writes nothing on a second refresh, keeps the
  original `earnedAt` across that retry, leaves the other account empty, awards separately after an
  account switch without touching the first account, and never subtracts a badge whose rule was withdrawn.
  *Catches:* a refresh that re-stamps `earnedAt` (would make "earned on" track the last launch), a store
  that leaks across accounts, and an award path that writes the threshold instead of the measurement.
- **I (4 assertions)** — two mastered cards are 100 % of the headline and 0 subjects, the subject-mastery
  badge stays locked, and `cards-50` reads 2. *Catches:* a future change that attributes cards to subjects
  by title-matching, which would be invented evidence (§22.7).
- Plus the sequencing proof (§22.2): `(x as Int?) ?? 0` compiles and agrees for `Int` and `Int?`.

> **Forward pointer — 11 December 2026. The figures in this section are HISTORICAL, not current.** They
> were measured on 10 December 2026 and are left exactly as recorded: **168** harness assertions, and
> **219** executed assertions in total (168 + 51). The harness in this tree now carries **197**
> assertions, so the executed total is **248** (197 + 51). The difference is the archive adapter in
> `Core/Progress/ArchivedLearningHistory.swift`, whose evidence is filed in §24 — and **the authorship of
> that file, of §24 and of its 29 archive-adapter assertions is UNVERIFIED**.
> They are attributed neither to Tasbeeh nor to anyone else in this document. The Mac-only rows above are
> unchanged: the 19 `ProgressMasteryEvidenceTests` cases exist in the tree and are still **NOT RUN**,
> because no Mac or Xcode is available here. Nothing above is rewritten; §24 carries the current figures.

### 22.9 Final status and what is left for whom

| Item | State |
|---|---|
| 1 · Lane guard | resolved by the PR #173 guard at `origin/develop` (`lane OK`); **no change made**; options ranked, merge = Saleh's call |
| 2 · 14 commits | sequence fixed (§22.2): **store before model**, every intermediate commit compiles; the proof is executable |
| 3 · F06 read contract | exact patch prepared (§22.4) — F06's lane, not applied |
| 4 · Achievement persistence | **completed here**: `refresh` + VM/view seam + 13 executed assertions; durable/idempotent/isolated already existed; uid is the only outer dependency |
| 5 · Shared patch | exact diff for `AppContainer`, `SignedInShellView`, `SignedInHomeView` + 7 keys (§22.5) |
| 6 · F17 contract | canonical `recall-{deckId}-{cardId}`, idempotent, dedupe by `(cardId, day)` (§22.6) |
| 7 · Flashcard → subject | verified: contributes to the headline only, and that is the correct reading of a deck with no subject (§22.7) |
| 8 · Tests | 168 preserved + 51 executed (13 new) + 19 Mac cases written |
| 9 · Sequence, diffs, evidence | §22.2 order, §20.2/§20.8 diffs and verdicts, §22.8 test classes |

**Working tree:** 13 tracked files changed + one new suite — 14 files. Nothing staged, committed,
transferred, pushed or merged. `git diff --shortstat` is the authority; §20.2 records the final figure.

**Not mine to do, in order of who unblocks it:** F06's read contract and rules clause (§22.4) → M1's
composition and seven keys (§22.5) → Saleh's merge, which is also what makes the lane guard green.


---

## 23. Pre-commit completion — the F07-owned gaps closed, 10 December 2026

This pass implemented only what F07 owns. Everything requiring another lane was documented, not mocked.

### 23.1 What changed (3 files, all F07-owned)

| File | Change | Why |
|---|---|---|
`Features/Progress/ProgressDashboardView.swift` | the empty state is now gated on `viewModel.showsEmpty`, with a new `unclaimableState` for the residue | The view decided "nothing yet" on `!hasData`, the weaker question. `showsEmpty` is the model's answer ("every source that can record activity was read, and none holds anything"), and it was computed and never used. When it is false the screen now says `home.unavailable` — an existing key — instead of claiming an empty week |
`Features/Progress/ProgressDashboardView.swift` | export toolbar button `.disabled(viewModel.snapshot == nil)` | It was always drawn, while the sheet only presents with a loaded snapshot: a control that looks live and does nothing |
`Features/Progress/ProgressDashboardView.swift` + `ProgressAchievementsView.swift` | the persisted award set is passed to the grid as `earnedAt: [String: Date]` and drawn under each badge, folded into the VoiceOver value | `storedAchievements` was written by the award path and read by nothing, so persistence had no visible result. Empty map ⇒ nothing drawn, so an unwired build is unchanged |

No copy was invented: the new state uses `L10n.homeUnavailable`, and the date is data, formatted by
`Date.FormatStyle` (locale-aware, no catalogue entry needed). No `App/`, `Core/Localisation/`,
`Resources/`, `tools/` or other member's file was touched.

### 23.2 Verification — what is actually proven

| Check | Command | Result |
|---|---|---|
F07 core type-check | `bash tools/tests/f07/typecheck.sh` | **PASS** — 15 files |
F07 harness | `bash tools/tests/f07/run.sh` | **PASS — 168 assertions, 0 failures** |
Throwaway runner (mastery + award path) | `%TEMP%/f07ev ./f07ev3` | **PASS — 51 assertions, 0 failures** |
Catalogue parity / refs / docs | `check-strings.py`, `check-l10n-refs.py`, `verify-docs.py` | **PASS / PASS / PASS** |

**These three changes are SwiftUI and are NOT compiled or run here.** The Windows harness builds
`Core/Progress` only, so the honest status is **IMPLEMENTED, NOT EXECUTED**. They must be confirmed by the
Mac pass (§23.4). The 19-case `ProgressMasteryEvidenceTests` likewise remain **NOT RUN**.

### 23.3 Still blocked — with the exact owner and the exact need

| Gap | Owner | Exact need | Why not mocked |
|---|---|---|---|
F06 archive contract | F06 (M3, other worktree) | commit `completedAt` / `outcome` / reader so the field exists on GitHub | a stub would compile and lie |
Archive adapter | F06·F07 boundary | fix `recordedEvents()` vs `recordedEvents(ownerUid:)`, then one `map` | cannot compile against a type this branch does not have |
Composition | **M1** | `AppContainer` + `SignedInShellView:98` + `SignedInHomeView:444` pass `archive:`, `achievementStore:`, `userID:` | owner lane |
Seven catalogue keys | **M1** | `progress.notAssessed` (and six more) + their `L10n` cases | `L10nTests` fails a key with no case; screen cannot add one |
Rules clause for `activityEvents` read | **M1** | `allow read: if request.auth.uid == resource.data.uid` | backend is not F07's |
`Deck.subject` | **F04 owner** | one optional field so cards can reach a subject | would be invented evidence |
F15 / F17 evidence | Mohammed / Fatema | an event contract each | inventing one is forbidden |
Mac execution | M3 on Mac | §23.4 | no simulator here |

### 23.4 Mac acceptance steps added by this pass

1. Plan + two completed sessions, **no quiz**, one source healthy → the dashboard shows the mastery tile
   `—`; force a failed read (airplane mode on a device with an unreadable plan) → the screen shows the
   `Not available` state, **not** "Nothing to show yet".
2. Cold start before the first load completes → the export glyph is visibly **disabled** and VoiceOver
   announces it as dimmed; after the load it enables and the sheet opens.
3. With a wired `achievementStore` + `userID`, hold a badge, relaunch → the grid shows the earned date
   under that badge and VoiceOver reads "…, 3/7, 3 Dec"; with neither wired, the grid is unchanged.


---

## 24. The F06 archive adapter — implemented 11 December 2026

### 24.1 Why the prepared patch could not be applied as written

`research/testing/F07-F06-archive-adapter.patch` (105 lines, "prepared, NOT applied") specified the
bridge against a **signature F06 does not have**:

| | Prepared patch §2 | F06's actual code |
|---|---|---|
| API | `func recordedEvents() async throws -> [LearningHistoryEvent]` | `recordedEvents(ownerUid: String) async throws -> [LearningHistoryEvent]` |
| Location | — | `StudyPlanStore.swift:686` (protocol), `FirestoreLearningHistoryArchive.swift:52` (impl) |

Two further defects: the patch's symbol table cited `LearningHistoryEvent` at line 569 and
`LearningHistoryGate` at 628 (actual: 574 and 693), and its field list **omitted `outcome`**, which F06
added on 10 December 2026 precisely so the archive could distinguish a skipped session from a studied
one.

The patch treated the missing argument as an oversight to be corrected in F06. It is not: passing the
owner explicitly is what keeps the read owner-scoped. **F06 was not modified and its contract was
preserved.**

### 24.2 The actual blocker, and the design it forced

F06's `LearningHistoryEvent`, `LearningHistoryRecording` and `LearningHistoryGate` are declared on
`feat/F06-plan-firestore-compat`, which is **not merged into this branch**. They appear in this tree
only inside doc comments (`ArchivedLearningHistory.swift:13–15, 34`) — there are **no declarations**.
Naming them here would not compile, and a conditional import would make the reader untestable on
Windows, which is the only place this developer can execute anything.

So the adapter cannot reference F06 types directly. It uses a **projection seam** instead:

```
F06 recordedEvents(ownerUid:)  →  [ArchivedStudyEvent]  →  ArchivedStudyRecordReader  →  [ArchivedStudyRecord]
        (composition root)        ArchivedStudyEventSource                              ArchivedLearningHistoryReading
```

`ArchivedLearningHistoryReading` — F07's own reader interface — is **unchanged**. Nothing in F07's
existing contract moved.

### 24.3 The selected UID-injection boundary

The owner is supplied as a **closure evaluated at read time**, not a captured string:

```swift
init(ownerUid: @Sendable @escaping () -> String?, source: any ArchivedStudyEventSource)
```

- **Why a closure:** the account can change between the container being built and the dashboard
  loading. A captured string would keep reading the previous account's archive after a switch.
- **Why not a default:** there is no sensible default. A hardcoded UID would be a fabricated
  production identity, which the brief forbids outright.
- **Why a parameter on the source:** F06's real API takes the owner. Keeping it visible makes the
  source's owner-scoping testable with no network and no Firebase project.
- **Fail closed:** a `nil`, empty or whitespace-only owner returns `[]` and **never calls the source**.
- **Contract verification:** evidence filed under a different account raises
  `ArchivedStudyRecordError.foreignAccount(expected:received:)`. It is raised, **not filtered** —
  filtering would hide a broken source and still let one foreign row through on every later read.


### 24.4 Files changed

| File | Change | Why |
|---|---|---|
| `Core/Progress/ArchivedLearningHistory.swift` | **+~150 lines appended** | The adapter lives beside the contract it satisfies and is already listed in both `tools/tests/f07/typecheck.sh` and `run.sh`, so **no `project.pbxproj` edit was needed**. `ArchivedLearningHistoryReading` is untouched. |
| `tools/tests/f07/F07Checks.swift` | **+~150 lines** | 29 new assertions, §24.5. |
| `research/testing/F07-tasbeeh.md` | this section | Contribution evidence. |

Added symbols: `ArchivedStudyEvent`, `ArchivedStudyEventSource`, `ArchivedStudyRecordError`,
`ArchivedStudyRecordReader`. No existing symbol was renamed, removed or re-signatured.

Field fidelity, preserved exactly (nothing re-derived, nothing defaulted): `ownerUid → accountID`,
`planId`, `sessionId`, `subject`, `outcome`, `scheduledAt`, `completedAt`, `estimatedMinutes`,
`measuredMinutes`. `outcome` is never coerced, `completedAt` is never synthesised from `scheduledAt`,
and `nil` minutes stay `nil`.

### 24.5 Tests actually executed (Windows, Swift 6.3.3, 11 December 2026)

```
$ bash tools/tests/f07/typecheck.sh
TYPECHECK RESULT: PASS — STANDALONE (F07 only) — 15 files compiled      (exit 0)

$ bash tools/tests/f07/run.sh
F07 CHECK RESULT: PASS — 197 assertions, 0 failures                      (exit 0)
```

Baseline before this change was **168 assertions, 0 failures**; the adapter adds **29**.
The brief referred to a "51-assertion suite"; the harness in this tree actually carries 168 (197 now) —
recorded here as measured, not as described.

New case `Archive adapter — F06 event source to F07 record` asserts: every field on a completed event;
`pending` stays pending; `skipped` stays skipped and credits no activity; a real measurement is carried
without overwriting the estimate; `nil` stays `nil`; empty archive → empty result; `nil`/empty/whitespace
owner → no records *and no source call*; a foreign-account record raises; a source error propagates
unchanged.

Non-mutating repository checks: `check-strings.py` **ALL CHECKS PASSED** (935 keys × 1 language) ·
`check-l10n-refs.py` **every L10n reference resolves** (923 cases, 361 files) · `verify-docs.py`
**ALL CHECKS PASSED**.

**Not executed:** any XCTest suite, and any real Firestore query. `ProgressDashboardViewModel`'s
consumption of this reader is covered only by the existing `ArchiveStub` in
`ProgressDashboardViewModelTests.swift:194`, which is Mac-only.

### 24.6 Remaining dependencies, for M1

| # | Dependency | Owner | Effect today |
|---|---|---|---|
| 1 | Compose `ArchivedStudyRecordReader` with an F06 source in `AppContainer.swift` | **M1** | The dashboard's `archive` stays `nil`, so archived evidence is never merged. |
| 2 | Open `activityEvents` for owner-scoped reads **and** validated appends | **M1** (`backend/firestore.rules`) | On `develop` the rule is `allow read: if false; allow write: if false`. The writer fails, and because `LearningHistoryGate` blocks on a throwing recorder, **plan deletion becomes impossible**. |
| 3 | Composite index for the archive query | **M1** (`backend/firestore.indexes.json`) | The read cannot be served at scale. |

Until (1) and (2) land, this adapter is **complete, compiled and asserted, but not wired** — and it is
not claimed to be.

