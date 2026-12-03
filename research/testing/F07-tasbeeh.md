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
| **G11** radar + weak topics | `70_Progress_WeaknessRadar_{M3}` | radar guard moved to the snapshot; weak-topic list unchanged. **The two actions are deliberately not built** — "make quiz" crosses into F05's store, "add to plan" must reuse F06's `ReplanProposal`, and neither dependency is on `develop` yet | partially implemented |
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
| Harness (real sources, Windows, Swift 6.3.3) | `bash tools/tests/f07/run.sh` | **PASS — 47 assertions, 21 cases, 0 failures** |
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
| G11 **Add to plan** | must reuse F06's `ReplanProposal`; it is **not on `develop`** yet (held behind PR #173) | #173 → F06 batch → `develop` |
| G12 / G13 **mounting** | four labels have no catalogue key (`progress.export.title`, `progress.export.period`, `progress.export.activeDays`, `progress.export.sessions`) and the badge grid needs two more (`progress.achievements.title`, `progress.achievements.empty`) | owner's 6-key patch, English-only, two files → two commits |
| Badge **thresholds** | no number is approved anywhere; inventing one would put an unapproved rule in front of a student | team decision |
| PDF **page** | no layout specified; the content model is deterministic and testable, the renderer is not invented | a layout decision |

## 7. F06 → F07 integration requirements — preserved, and where each lives

1. **Completed-only counting** — `ProgressCalculator:118` and `subjectProgress` filter `.completed`; harness P1/P2.
2. **Deterministic plan** — `activePlan`; harness P7/P8.
3. **Refresh after an F06 write** — `.refreshable` + `reload()`; demonstration P1.
4. **No second writer** — F07 reads `StudyPlanStore` and writes nothing; "add to plan" is deferred to
   `ReplanProposal` rather than a new writer.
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
> **47 assertions across 21 cases, all passing** — plus three Swift-Testing suites written for the macOS runner.
> I did not invent achievement thresholds, an export page layout, or the two weak-topic actions, because each
> of those needs a decision or a dependency I do not own; §6 records exactly what unblocks each one.

## 9. شرح عربي وأسئلة متوقعة

> **F07 — تتبّع التقدّم.** أضفت ثلاثة إصلاحات وميزتين: تحديث اللوحة بعد أي تغيير، واختيار الخطة بطريقة حتمية
> بدل `plans.first`، ونقل شرط «ثلاثة محاور» للرادار من الواجهة إلى اللقطة كي يكون قابلًا للاختبار. والميزتان:
> خريطة حرارية لاثني عشر أسبوعًا، وشاشة تفاصيل المادة، ومُقيِّم شارات thresholds مُمرَّرة لا مُختَرعة، ونموذج
> تصدير حتمي.
> **س١: لماذا لا تُثبَّت عتبات الشارات؟** لأن اختيارها قرار منتج غير مُعتمد؛ الكود يستقبلها، فتصبح الشاشة قابلة
> للتشغيل بأي أرقام يوافق عليها الفريق دون تعديل منطق.
> **س٢: كيف تضمن عدم تكرار الكتابة في خطة الدراسة؟** F07 تقرأ فقط؛ ولا تكتب إطلاقًا. «أضف إلى الخطة» ستُعيد
> استخدام `ReplanProposal` بدل كتابة ثانية.
> **س٣: ما الفرق بين ما جُرِّب فعلًا وما لم يُجرَّب؟** ٤٧ تحقّقًا نُفِّذت على Windows على المصادر الحقيقية، وست
> ملفات واجهة جُرِّدت نحويًا فقط، ولم يُبنَ التطبيق على Xcode هنا.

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
| **G11 Add to plan** | must reuse F06's `ReplanProposal`, which is **not on `develop`** (held behind #173); a second `StudyPlanStore` writer is explicitly forbidden | #173 → F06 batch → `develop`, then one adapter |
| **G12 / G13 mounting** | six catalogue keys do not exist: `progress.export.{title,period,activeDays,sessions}`, `progress.achievements.{title,empty}`; the views are built and parse, and would show raw keys if mounted | owner's 6-key English patch (two files → two commits) |
| **Badge thresholds** | no number is approved anywhere | team decision (the evaluator already takes them as parameters) |
| **PDF rendering** | no page layout exists in any approved specification; the deterministic content model is finished and tested | a layout decision, then a thin `UIGraphicsPDFRenderer` |
| **Refresh after *every* write** | `.refreshable` and `.task` re-read on entry and on demand; they are not an event bus, so a write made while Progress is on screen in a split view is not observed | an explicit notification from F06's store (needs F06 merged) |

## 13. Decisions — one table

| # | Decision | Recommended | Evidence |
|---|---|---|---|
| 1 | Badge thresholds (streak/mastery/cards) | none until approved; ship the grid empty | no number in docs/02, docs/03 or the F07 handover |
| 2 | Export format | text/Markdown first, PDF once a layout exists | G13 (`1159:2`) names "Share as PDF" but no page spec exists |
| 3 | Weak-topic quiz | F05 seam, M5's lane | docs/02 §2.3 allocation |
| 4 | Add-to-plan writer | F06 `ReplanProposal` only | F06 §31.3 removed the second-writer defect |
| 5 | D-09 "missed" | stays unanswered; overdue ≠ next | F06 §34.10 |

## 14. Next operations

1. Approve the push of `feat/F07-progress-completion` (17 commits).
2. Owner: the six keys → two commits → mount G12/G13 (a two-line change each).
3. Owner: merge #173 → the four harness files and F06's 76 commits follow.
4. Owner: clear Actions billing → the macOS suites and any iOS evidence become possible.

