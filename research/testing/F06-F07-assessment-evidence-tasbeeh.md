# F06 / F07 — assessment evidence (M3)

**Author:** Tasbeeh Saeed · `202305409` · GitHub `Tasbeeh37`
**Prepared:** 3 December 2026 · **Submission:** 5 December · **Individual explanation:** 6 December
**Branch of record:** `feat/F07-progress-completion` (F07) · `feat/F06-availability-grid` and siblings (F06)

---

## 0. Read this first — what each claim rests on

Evidence in this delivery is of five different strengths, and they are never mixed.

| Class | Meaning | Where it applies |
|---|---|---|
| **A. Published and on GitHub** | a commit exists on a remote branch; the link opens | F07 x17 + 5 follow-ups; F06 wizard-clock merged via PR #172 |
| **B. Committed locally, not pushed** | a real commit exists, no remote yet | `9a21c426` (PDF layout tests) |
| **C. Implemented, uncommitted** | code written and checked; no commit | the PDF report improvements; the F07 targeted-planning request |
| **D. Executed verification** | a command ran and its output is quoted | Windows harnesses (486 + 71 + 35 = 592 assertions, re-measured 4 December 2026), `swiftc -typecheck`, `swiftc -parse` |
| **E. NOT executed** | never run, never claimed | iOS build, simulator, screenshots, the Swift-Testing suites on macOS, actual PDF rendering |

**Every GitHub link in §2.1 and §3.1 was re-fetched from the GitHub API on 3 December 2026 and each
one resolves to the commit or pull request named beside it.** `9a21c426` is confirmed **absent** from
the remote, which is what class B says. No screenshot in this document is fabricated, and no iOS
execution is claimed anywhere.

---

## 1. What I contributed

| Feature | Screens | My role |
|---|---|---|
| **F06** Study Plan | G06 week view, G07 month calendar, G08 session detail, G09 re-plan preview, S05 add-session | sole developer (all F06 work on this delivery) |
| **F07** Progress Tracking | G10 dashboard, G10a subject details, G11 weakness radar, G12 achievements, G13 export report | sole developer |
| **F13** Payments | subscription screens | documentation + design specifications only this sprint |
| **F15** Study Companion | study-path screen (co-owned) | shared ownership |

I did not author commits by Saleh, Mohammed, Fatema or Shahad, and `.mailmap` was never altered.

---

## 2. F07 — Progress tracking

### 2.1 Published state

| Item | Link |
|---|---|
| Pull request | **[#178](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/178)** |
| First 17 commits (tip) | [`7aa6cf4b`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/7aa6cf4be47581d61f32587641300f849060b42e) |
| Foreground re-read | [`0cec484f`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/0cec484faa8c584ef7a912c86ed1774637095854) |
| Publication record | [`e4793db9`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/e4793db9252ab7b0a985c9bf8e9a3e74965ac9e9) |
| PDF layout (A4 + pagination) | [`c21cae0b`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/c21cae0b9203e0c2f54e16a55e7e3b6c29649882) |
| PDF drawing | [`82e07e1b`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/82e07e1beceb2114bd39b9dab2491a9b421bf4c6) |
| PDF share | [`56ff76c5`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/56ff76c5082e2505ebb4a33ad689848c912d6eb6) |
| Implementation log | [F07-tasbeeh.md](https://github.com/SalehAbdulla/IntelligentLearningPlatform/blob/feat/F07-progress-completion/research/testing/F07-tasbeeh.md) |

F07 was **not** greenfield: PR #133 had already merged the snapshot, calculator, view model and
dashboard. My work added six model files, four screens, three test suites and fixed three defects.

### 2.2 Three defects, before and after

| # | Before | After | Proof |
|---|---|---|---|
| 1 | `load()` ran once; completing an F06 session left the numbers stale until relaunch | `.task` + `.refreshable` + foreground re-read + store notification, all through one gate | harness P1 |
| 2 | `plans.first` — whichever plan the store returned first | `ProgressCalculator.activePlan`: latest `updatedAt`, then latest session, then smallest id | harness P7, P8 |
| 3 | the radar's "≥3 axes" rule lived in the View, untestable off-device | `ProgressSnapshot.canDrawRadar` | harness P6 |

### 2.3 What exists, and what it is worth

| Requirement | Figma | State |
|---|---|---|
| **G10** dashboard | `69_Progress_Dashboard_{M3}`, node `85:2237` | twelve-week heatmap + refresh; view parse-checked |
| **G10a** subject details | node **`1142:2`** | `ProgressSubjectDetailView`; model **executed** (P9, P10) |
| **G11** radar | `70_Progress_WeaknessRadar_{M3}`, `85:2291` | radar + weak-topic list; **the two actions are deliberately not built** |
| **G12** achievements | node **`1152:2`** | model + evaluator **executed** (P17–P19); grid built, **not mounted**, thresholds not approved |
| **G13** export | node **`1159:2`** | deterministic document **executed** (P12–P16); A4 PDF renderer written; **not iOS-run** |

**The achievements grid is not a completed feature.** It draws correctly and has no approved rule to
draw, so it ships empty by decision, not by accident.


---

## 3. F06 — Study plan

### 3.1 Published state

| Item | Link |
|---|---|
| Clock consistency (**merged**) | [PR #172](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/172) → in `develop` at `1bab7f41` |
| Calendar month view | [PR #175](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/175) |
| Availability grid | [PR #176](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/176) |
| Reminder reconciliation | [PR #177](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/177) |
| Availability time blocks | [PR #165](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/165) |
| Granular reminder history (38 commits) | [`0743dfab`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/tree/feat/F06-session-reminders-granular) |
| Redacted review packet | [`1af1e556`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/1af1e556f53e3ca9c73072cfbded304efdb21127) |

### 3.2 A real defect I found and fixed — double-booking

The planner gave every subject the same start minute for the same occurrence, so a two-subject plan
overlapped on **every** day. The suite that covered it asserted the per-subject formula
`(occurrence / span) * 30` and therefore could not notice: two subjects each produced "17:00", and
both were called correct. Separately, `date(bySettingHour:minute:)` was called with a minute above 59,
failed, and fell back to `?? now`, piling sessions onto one instant.

**Before:** day 0 → Maths 17:00, Physics **17:00** — an overlap nothing in the suite could express.
**After:** day 0 → Maths 17:00, Physics 17:30, Maths 18:00, Physics 18:30 — and `SessionCollisions`
reports zero overlapping pairs.

This is the strongest technical story in my delivery: a *passing* test that depended on an arithmetic
which silently collides once a second subject shares the day, found only by building a placement
engine able to state the invariant the old expectation could not. **Corrected on 4 December:** an
earlier draft of this sentence said the test "had been asserting that overlap as correct for a year".
Git history does not support either half — the file was added on 2026-11-05, 28 days before this
document, and it never asserted an overlap.

### 3.3 Uncommitted, and honest about why

The placement fix, availability/partial-plan policy, `ReplanProposal`, `ReplanRequest` (scoped
re-planning), `AddStudyTimeRequest` (additional study time), the store-change contract, the add-session
sheet, the week grid and eleven test suites (~2,400 lines) are **implemented and green but not
committed**, because two of their regression files sit outside my lane on `origin/develop`. Merging
PR #173 — a one-file lane correction I authored — puts them back inside it. **This is a process
blocker, not unfinished code.**

| Check | Result |
|---|---|
| `tools/tests/f06/run.sh` | **PASS — 486 assertions, 128 cases, 0 failures** |
| `tools/tests/f06/typecheck.sh` | **PASS — Core/Planning (19 files)** |
| `tools/check-strings.py` | **PASS — 923 keys × 1 language (English only)** on this branch |
| `swiftc -parse` on four screens + four suites | **8/8 OK** |

### 3.4 Two capabilities I added later, and why they are separate

An earlier version of this delivery described **scoped re-planning** as "targeted planning". It is not
additional study time, and saying so would have been wrong: a scoped re-plan **redistributes** the
sessions already on the plan, so the week's total minutes do not change. Both capabilities now exist,
side by side and deliberately not sharing a code path.

| | Scoped re-plan | Add study time |
|---|---|---|
| What the student asks | "move the sessions I am looking at" | "give me 60 more minutes on Maths" |
| Effect on the week | none — same minutes, different places | **+60 minutes, appended** |
| Today | `ReplanRequest` (days · subjects · sessions) | `AddStudyTimeRequest` (subject · extraMinutes · optional topic) |
| Refuses when | the week cannot hold the scope | the subject is unknown, the duration is ≤ 0 or unrepresentable, or the week is full |

**Before → after, measured.** Fixture: three selected hours (17:00–20:00), 30-minute sessions, one
existing Maths session.

| Request | Before | After | Proven by |
|---|---|---|---|
| 60 min on Maths | 30 min scheduled | **90 min scheduled**, 2 new sessions | harness 20.1 |
| 45 min on Physics | 30 min | **75 min**, sessions of 30 **and 15** — exactly 45 | harness 20.2 |
| 40 min | — | **refused**: `.indivisibleDuration(40, 30)` — 10 is not a length the control can produce | harness 20.3 |
| 0 / −30 min | — | **refused**: `.invalidDuration` | harness 20.4 |
| "Chemistry" | — | **refused**: `.unknownSubject` | harness 20.5 |
| 120 min into two separated hours | — | **120 min added**, every start inside the selection | harness 20.10 |
| 30 min into a full hour | — | **`insufficientCapacity`, 30-minute shortfall, nothing written** | harness 20.9 |
| a scoped re-plan of the same plan | 30 min | **30 min** — it redistributes, and the test asserts it does | harness 20.15 |

The topic is **provenance for the preview only**: harness 20.14 encodes the resulting plan and asserts
the topic's text appears nowhere in the JSON, so there is no schema change and nothing to migrate.

---

## 4. Verification — every number, and what it proves

| Command | Result | Class |
|---|---|---|
| `bash tools/tests/f07/run.sh` | **PASS — 71 assertions, 0 failures** | D |
| `bash tools/tests/f06/run.sh` | **PASS — 486 assertions, 128 cases, 0 failures** | D |
| `bash tools/tests/f06/typecheck.sh` | **PASS — 19 planning files** | D |
| `python tools/check-strings.py` | **PASS — 923 keys × 1 language (English only)** on this branch; the F06 branch still sits on an older base and prints 920 × 2, and the merge onto `develop` removes `ar` | D |
| PDF layout harness (Windows, real sources) | **PASS — 35 assertions, 0 failures** | D |
| F07 new-code harness: export file store + Add-to-plan planner (4 Dec 2026) | **PASS — 53 assertions, 0 failures** | D |
| F06 ⇄ F07 seam adapter, compiled against the real `Core/Planning` sources | **PASS — 8 assertions, 0 failures** | D |
| F07 approved achievement rules (six thresholds) + persistence boundaries (4 Dec 2026) | **PASS — 48 assertions, 0 failures** | D |
| `swiftc -typecheck` Core/Progress incl. the PDF layout | **PASS** | D |
| `swiftc -parse`, 8 progress files | **8/8 OK** | D |
| 17 Swift-Testing cases in `ProgressExportLayoutTests` | **written, NOT run** — no macOS runner | E |
| 29 Swift-Testing cases in the five F06 suites written for this work's **first phase** | **written, NOT run** — no macOS runner; superseded count below | E |
| 107 Swift-Testing cases in the seven F06 suites on `feat/F06-availability-grid` (re-counted 4 Dec 2026) | **written, NOT run** — no macOS runner | E |
| 33 Swift-Testing cases in the four F07 suites on this branch (re-counted 4 Dec 2026) | **written, NOT run** — no macOS runner | E |
| iOS build, simulator, screenshots, real PDF | **not run, not claimed** | E |

**What the 486 assertions prove, precisely.** They compile and execute the Foundation-only
`Core/Planning` sources — including the real stores — and observe real `NotificationCenter` delivery.
They do **not** link SwiftUI, so they prove the scheduling, the notification contract, the additive
arithmetic and the scoped-replan arithmetic, and nothing about layout, navigation or a running screen.

**Why the macOS suites cannot run:** `develop` requires the checks `Repo checks` and `iOS build and
test`, and every workflow run since 3 December fails with **0 steps executed and no logs** — before any
code runs. That is an account-level Actions block, not a defect in this work.

---

## 5. Integration contracts

**F07 → F06 (scoped re-planning).** F07 builds a `ReplanRequest` — `.subjects([...])` for the weak
topics it has measured, `.days([...])` for the days on screen, or `.sessions([...])` for explicit ids —
and calls `StudyPlanViewModel.beginReplan(_:)`. F06 proposes, previews, revalidates against the stored
document and writes **once**. F07 never writes a plan and never holds one.

**F07 → F06 (additional study time).** F07 builds an `AddStudyTimeRequest(subject:extraMinutes:topic:)`
and calls `beginAddStudyTime(_:)`. The plan gains `extraMinutes` of NEW sessions; nothing existing moves.
The topic is provenance for the preview and is never persisted. Same single-writer rule.

**F07 ↩ F06 (refresh).** `StudyPlanStore` announces `studyPlanStoreDidChange` after a durable write,
carrying the store as `object:`. The screen compares through
`StudyPlanChangeScope.identity(of:)`, **not** against the object the screen holds: `AppContainer`
installs `ReminderSyncingStudyPlanStore(inner: FileStudyPlanStore())`, and the announcement is raised
by the *inner* store, so the naive comparison is false for every production write. The decorator
forwards its identity (`changeSource`), so a reader holding the decorator matches an event raised by
the store it wraps. A failed write announces nothing.

**F07 → F05 (make quiz).** Not implemented by design: F05 is another member's lane and no seam exists.
The proposed contract is `QuizDrafting.draftQuiz(_:) async throws -> Quiz`, with F05 keeping its writer.


---

## 6. PASS / FAIL demonstrations for 6 December

Each is a thirty-second action with a stated expected result. **None of these has been recorded as
video or screenshot yet** — they are the script, not evidence that they were performed. Two of them
(`P1`, `P3`) require the F06 batch to be committed first, which is why they are marked.

| # | Action | Expected | Proves | Ready? |
|---|---|---|---|---|
| **P1** | Complete a session in F06, return to Progress | hours and streak include it, no relaunch | the stale-dashboard defect is gone | needs F06 batch |
| **P2** | Skip a session | minutes unchanged | skipped never counts as study | yes |
| **P3** | Re-plan, open Progress twice | identical numbers both times | deterministic `activePlan` | needs F06 batch |
| **P4** | Tap a subject row | G10a: percent, completed/total, minutes, next date | G10a | yes (model) |
| **P5** | Study four days in a row | streak 4; four shaded squares | streak + heatmap | yes |
| **P6** | Export 30 days → open the PDF | A4 page, period in the header, rows in two labelled groups, `1 / 1` in the footer | G13 report | **after the 2 caption keys land** |
| **P7** | Export with a long subject name | the name wraps onto a second line; the value stays right-aligned | the truncation defect is fixed | **iOS only** |
| **F1** | Answer one quiz question only | mastery is that accuracy, not halved | blending rule | yes |
| **F2** | No data at all | empty state, no radar, no badges | designed empty case | yes |
| **F3** | Ask for a year-long export | period starts at the oldest day held | clamping, no invented history | yes |
| **F4** | Move a pending session onto an occupied slot | refused, with the clash named | collision prevention | needs F06 batch |
| **F6** | Ask for 60 more minutes on Maths in a 3-hour block | the week grows by 60 minutes; 2 new sessions | additive planning | yes (harness 20.1) |
| **F7** | Ask for 40 more minutes on a 30-minute plan | refused: the exact request cannot be delivered | `.indivisibleDuration` | yes (harness 20.3) |
| **F8** | Ask for 30 more minutes in a fully-booked hour | refused, shortfall stated, nothing written | `insufficientCapacity` | yes (harness 20.9) |
| **F5** | Drag a session that is in progress | refused with `notPending` | the refusal is explicit, not silent | needs F06 batch |

**What I will say if asked for a screenshot I do not have:** that the check is class D (executed on
Windows against the real sources) and class E (not run on iOS), and quote the harness output. I will not
produce a mock-up.

---

## 7. Remaining blockers — with owners

| # | Blocker | Owner | Blocks |
|---|---|---|---|
| 1 | Actions billing (checks fail at 0 steps) | Saleh | every merge, and all macOS evidence |
| 2 | Required review on #173, #176, #178 | Saleh | the three PRs |
| 3 | **PR #173** — the lane correction | Saleh (merge) | the entire 17-file F06 batch and both harnesses |
| 4 | `L10n.swift` is owner-only | Saleh | 9 F07 keys, therefore G12/G13 mounting and the two PDF captions |
| 5 | Achievement thresholds + "do earned badges persist?" | team | any badge at all |
| 6 | F05 write seam | Fatema | G11 *make quiz* |
| 7 | #176 conflict (one file, semantic) | me, after #173 | #176 merging |

---

## 8. Moodle submission (English)

> **F06 — Study Plan, and F07 — Progress Tracking.**
> I built F07's progress layer on top of the merged dashboard: I fixed the screen that never refreshed,
> replaced a non-deterministic plan lookup with a rule I could state in one sentence, and moved the
> radar's three-axis guard out of the view so it could be tested without a device. I added a twelve-week
> activity heatmap, a per-subject detail screen, a badge evaluator whose thresholds are *supplied* rather
> than invented, a deterministic export document, and an A4 PDF report with pagination, wrapping and a
> retryable failure path.
> For F06 I found and fixed a real defect: the planner scheduled two subjects into the same minute, and
> the test that covered it asserted a per-subject formula that could not detect the collision. I
> replaced the slot maths, added collision detection, and wrote the test that states the invariant the
> old expectation could not. I also fixed a notification defect that made the store-change contract
> useless in the app: the event was posted by the storage layer while every screen held the decorator
> around it, so the identity check was false for every write, and I added targeted re-planning so
> another feature can ask for one subject or one day to be re-placed without disturbing the rest of
> the week.
> Verification: three Windows harnesses — **486**, **71** and **35** assertions, all passing (re-measured 4 December 2026; the earlier phases
> of this work recorded 434 and 47) — plus
> `swiftc -typecheck` and parse checks. I have **not** run the iOS app or the macOS test suites: the
> repository's required CI checks are failing at the account level before any step executes, so I
> report what ran and label what did not. One hundred and forty Swift-Testing cases are written and
> unexecuted — 107 for F06 across seven suites, 33 for F07 across four.
> Two things are deliberately incomplete: the achievements grid has no approved threshold, so it ships
> empty; and the two weak-topic actions need another member's feature, so they are not built. Both are
> recorded with what would unblock them rather than faked.

---

## 9. Lecturer Q&A — English backup

**Q1: What was actually tested, and what was not?**
Three harnesses ran on Windows against the real sources: 486 assertions for F06, 71 for F07, and 35 for the
PDF report layout — 592 in total, all passing, re-measured on 4 December 2026. The app was not run on iOS or
in the simulator, because the repository's required CI checks fail before any step executes, for an
account-level billing problem. So the 140 Swift Testing cases are **written and unexecuted**, and I say so
plainly rather than offering fabricated screenshots.

**Q2: Why are the achievement badges empty?**
Because the thresholds (7 days, 75%, …) are a product decision the team has not approved yet. The code
receives them as parameters, so the screen can run with any approved numbers without a logic change. Showing
a number of my own would have put an unapproved rule in front of the student.

**Q3: What is the most important defect you found?**
Three. First, the planner placed two subjects in the same minute, and the test that covered it asserted a
formula **per subject**, so it could not detect the collision. Second, the plan-change notification was
posted from the storage layer while the screens held the decorator around it, so the identity comparison was
**false for every write in the app** even though it passed in tests. Third, the bounded identity walk did not
protect against self-re-entry inside `changeSource` itself — so the contract became **one hop** and the whole
traversal became the walker's job, with cycle detection. I fixed all three.

**Q4: Does F07 write into F06's data?**
No. F07 is a reader only. Every mutation goes through the single `StudyPlanStore`, and there is no second
writer and no second store in the whole delivery.

**Q5: Why is some of the code not pushed?**
Because two test files fall outside my lane under the path policy on `develop`, and both are
correction-related to the planner change. Landing PR #173 (one file) returns them to my lane so the whole
batch can be published. The blocker is procedural, not technical.

**Q6: What is the difference between scoped re-planning and add-study-time?**
The first **redistributes** existing sessions: the total minutes do not change. The second **adds** new
minutes: the student asks for 60 more and the plan genuinely becomes 60 minutes longer. They are therefore
two separate types sharing no code path, and one test proves that scoped re-planning never increases the
total.

---

**Drafting and file editing by Cline, directed and reviewed by M3 Tasbeeh Saeed.**

**Honoured throughout:** F07 is a *reader* of F06's store. No second writer, no second store.
