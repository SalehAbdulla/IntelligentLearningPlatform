# F05 — Quiz Generation & Analytics

> **Owner:** M2 Mohammed · **Primary tester:** M1 Saleh · **Secondary:** M3 Tasbeeh
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (E01–E09 + E08b) · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2, §7
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only, exported to [`docs/design/f05/`](../design/f05/).
> **Status:** 🟡 Handover Prepared — frame layer content inspected; **runtime visual verification pending**.

## 1. Ownership, testers, evidence basis

| Item | Value |
|---|---|
| Developer | M2 Mohammed (`docs/02` §2) |
| Primary tester | M1 Saleh (`docs/02` §7) |
| Develop code today | `Features/Quizzes` — **6 files on develop** (`QuizListView/VM`, `QuizGenerateView/VM`, `QuizTakeView/VM`); the session/shaper/scorecard/insights/attempt log/review/localisation surface is **PR-only** |
| Unmerged code | PR **#168** `c68c941` and ancestors (§6) |
| Evidence used | Figma **layer inspection** of E01/E02/E04/E08 (strings + font sizes) + source-tree reading |
| Evidence **not** used | **No claim** about which Figma version Mohammed consulted — his PRs carry no design references. |

## 2. Allocated screens

| ID | Screen | Dark frame | Archived light | Export |
|---|---|---|---|---|
| E01 | Quizzes List (history) | `DARK_51_Quizzes_List_Mohammed_202401702` `85:1744` | [light](../design/f05/E01_quizzes-list_light-archived_1-1214.png) | [E01](../design/f05/E01_quizzes-list_dark_85-1744.png) |
| E02 | Quiz Generate — Config | `DARK_52_Quiz_Generate_Config_Mohammed_202401702` `85:1787` | [light](../design/f05/E02_quiz-generate-config_light-archived_1-1254.png) | [E02](../design/f05/E02_quiz-generate-config_dark_85-1787.png) |
| E03 | Quiz Generating | `DARK_53_Quiz_Generating` `85:1822` | [light](../design/f05/E03_quiz-generating_light-archived_1-1286.png) | [E03](../design/f05/E03_quiz-generating_dark_85-1822.png) |
| E04 | Quiz Take — MCQ | `DARK_54_Quiz_Take_MCQ_Mohammed_202401702` `85:1848` | [light](../design/f05/E04_quiz-take-mcq_light-archived_1-1309.png) | [E04](../design/f05/E04_quiz-take-mcq_dark_85-1848.png) |
| E05 | Feedback — Correct | `DARK_55_Quiz_Feedback_Correct` `85:1406` | [light](../design/f05/E05_quiz-feedback-correct_light-archived_4-142.png) | [E05](../design/f05/E05_quiz-feedback-correct_dark_85-1406.png) |
| E06 | Feedback — Incorrect | `DARK_56_Quiz_Feedback_Incorrect` `85:1435` | [light](../design/f05/E06_quiz-feedback-incorrect_light-archived_4-168.png) | [E06](../design/f05/E06_quiz-feedback-incorrect_dark_85-1435.png) |
| E07 | Submit Confirm | `DARK_57_Quiz_Submit_Confirm` `85:1730` | — | [E07](../design/f05/E07_quiz-submit-confirm_dark_85-1730.png) |
| E08 | Results Scorecard | `DARK_58_Quiz_Results_Scorecard_Mohammed_202401702` `85:1879` | [light](../design/f05/E08_quiz-scorecard_light-archived_1-1337.png) | [E08](../design/f05/E08_quiz-scorecard_dark_85-1879.png) |
| E08b | All Attempts | `DARK_58b_Quiz_All_Attempts` `815:2` | — | [E08b](../design/f05/E08b_quiz-all-attempts_dark_815-2.png) |
| E09 | Review Answers & Explanations | `DARK_59_Quiz_Review_Answers_Explanations` `85:1915` | [light](../design/f05/E09_quiz-review-answers_light-archived_1-1370.png) | [E09](../design/f05/E09_quiz-review-answers_dark_85-1915.png) |

Frame links: `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-1744` (dash form of the node id).
**Inventory: 18 PNG (10 dark + 8 light)**, all **2× PNG, 780×1688**. Light frames are **reference-only**. **No light frame was located in the inspected Figma scope for E07 and E08b** — unlocated, not asserted to be absent.

## 3. Latest design requirements (from inspected layer content)

**Type scale:** 28 (screen title / big score) · 22 (question, quiz name) · 17 (row title, CTA) · 15 (option, percentage, timer value) · 13 (labels, body) · 12 (countdown, meta) · 11 (missed-topic chips).

- **E01** — `Quizzes` (28) + **`+ New quiz`** (13). Each attempt row: quiz name (17), score line **`8/10 · 80%`** (13), date (`Yesterday` / `Mon` / `Last week`, 12), **`Missed:`** (11) with topic chips (`AVL`, `Traversal`, `Eigen`, `Bonding`, 11) and a **`Retake`** action (12). History is the primary surface.
- **E02** — `Make a quiz` (28), material line (13), then **Question type** (MCQ / True/False / Short / **Mixed**), **Questions** (`10` at 17 — a stepper, not a field), **Difficulty** (Easy / **Medium** / Hard), **Timer** (`On` + `15 minutes`, 15), CTA **`Generate quiz`** (17, full width).
- **E04** — header `3 of 10` (13) and **`04:32`** (12) countdown; question (22, ~2 lines); four full-width options (15); footer **`Skip`** / **`Next`** (15) + **`Flag question`** (13). One question per screen.
- **E08** — **`8/10`** (28) with **`80%`** (15), quiz name (22), **`Completed in 8m 12s`** (13), **`Topic performance`** (15) with per-topic rows (name 13 + percent 12: Tree basics 90%, Traversal 75%, Balancing 50%, Complexity 67%), focus line `Focus: Balancing is your weakest topic` (13), then **`Review`** / **`Retake weak`** (15).
- **Encoded business facts:** analytics are **per topic**, the weakest topic is **named**, and **`Retake weak`** targets weak topics only — a distinct path from `Retake` on E01.

## 4. Native iOS layout and components

| Screen | Structure |
|---|---|
| E01 | `ScrollView` + `LazyVStack` of attempt cards; `+ New quiz` in `.toolbar` trailing; empty state `No quizzes yet` + CTA |
| E02 | grouped `VStack` with custom `SegmentedRow`s (weight-based selection), `Stepper` for count, `Toggle` for timer |
| E03 | centred progress + 3-step list, cancellable |
| E04 | pinned header (progress + countdown), question block, full-width option buttons, footer `HStack` |
| E05/E06 | inline result banner under the chosen option + explanation, then **Next** — no modal |
| E07 | `.confirmationDialog` stating flagged/unanswered counts before submit |
| E08 | `ScrollView`: score header, topic bars, focus line, two CTAs; `Retake weak` enabled only when a weak topic exists |
| E08b | `List` of attempts grouped by quiz → E08 |
| E09 | `List` of questions with your answer, correct answer, explanation and the `p.N` citation when present |

## 5. Existing source and reusable code (develop)

| Concern | Path |
|---|---|
| Develop (6 files, verified) | `QuizListView`/`QuizListViewModel`, `QuizGenerateView`/`QuizGenerateViewModel`, `QuizTakeView`/`QuizTakeViewModel` |
| Generation (two surfaces — §7) | `QuizGenerateView.swift`, `QuizBuilderScreen.swift`, `QuizGenerateViewModel.swift` |
| Taking (two surfaces — §7) | `QuizSessionView.swift`, `QuizTakeView.swift` |
| Session logic | `QuizSessionViewModel.swift` — timer (`remainingSeconds`, `isRunningLow`), flagging, low-confidence, citation labels, revision-plan membership, MCQ choose/check, typed submit, skip, next |
| Question shaping | `QuizQuestionShaper.swift` — **MCQ / trueFalse / shortAnswer / mixed** |
| Results / analytics | `QuizScorecardView.swift`, `QuizInsights.swift` |
| Attempts / review | `QuizAttemptsView.swift`, `FileQuizAttemptLog.swift`, `QuizAnswerReviewView.swift` |
| Shared UI | `QuizScreenComponents.swift`, `QuizAnswerMarker.swift` |
| Localisation | `ar.lproj/Quizzes.strings`, `en.lproj/Quizzes.strings` (143 keys each) |

**Reuse:** timing, flagging, low-confidence and revision plans already exist in the session view model; history already persists via the attempt log.

## 6. Develop vs unmerged implementation

**Verified inventory at `8672002` (branch `feat/ios-native-polish`; `origin/develop` = `4a7ab1b` lists the same 6 files):** `Features/Quizzes` has **6 files** — `QuizListView`, `QuizListViewModel`, `QuizGenerateView`, `QuizGenerateViewModel`, `QuizTakeView`, `QuizTakeViewModel`. `QuizSessionView`, `QuizBuilderScreen`, `QuizSessionViewModel`, `QuizQuestionShaper`, the scorecard, insights, attempt log, review view and `Quizzes.strings` are **absent from develop** — they exist **only in the unmerged stack** (#169 ⊂ #170 ⊂ #168) with `QuizSessionViewModelTests`, `QuizSessionTimingTests`, `QuizQuestionShaperTests`, `QuizzesHomeViewModelTests`. Develop carries only `QuizGenerateViewModelTests`, `QuizStoreTests`, `QuizTakeViewModelTests`.

## 7. Required changes and missing functionality

**Develop (`feat/ios-native-polish` @ `8672002`; `origin/develop` @ `4a7ab1b` lists the same 6 files):** `QuizListView.swift:58` -> `QuizGenerateView(...)`, `:66` -> `QuizTakeView(quiz:store:)`; previews at `QuizGenerateView.swift:251/260`, `QuizTakeView.swift:328`. **PR head `c68c941` (real call sites, read from the tree):** `QuizBuilderScreen.swift:3` is the generation screen and is reached from `QuizzesHomeView.swift:67` **and** `Features/Summaries/SummaryResultView.swift:149` (make-a-quiz from a summary); `QuizSessionView.swift:48` is the session screen (its `:33` hit is a preview), so on the PR branch `QuizBuilderScreen` supersedes `QuizGenerateView`. Neither pair is dead code and neither is a filename-only duplicate: **the develop pair is wired on develop, the PR pair is wired on the PR branch.** Which pair ships is **Saleh's decision (§19.1)**; nothing is deleted or preferred here. line 58 -> `QuizGenerateView(...)`, line 66 -> `QuizTakeView(quiz:store:)`; previews at `QuizGenerateView.swift`:251/260 and `QuizTakeView.swift`:328. Those two are the **reachable, active** surfaces on develop. `QuizSessionView` and `QuizBuilderScreen` **do not exist on this branch**, so there is no competing pair here — the second pair arrives with the PRs and its canonical-flow decision belongs to Saleh (§19.1). Nothing is deleted or preferred in this handover.

Gaps to close against the frames:
1. E01 rows must show **score · date · missed topics · Retake** (a bare title row is insufficient).
2. E02 must offer **Mixed** and a **numeric stepper** for question count.
3. E04 must show **`n of N`** *and* a live countdown, plus **Flag question**.
4. E08 must render **per-topic percentages** and the **named weakest topic**; `Retake weak` filters to weak topics.
5. E08b must be reachable from E01 (all attempts).
6. E05/E06 must reuse `QuizAnswerMarker` so correct/incorrect styling is identical everywhere.

## 8. Business rules and validation

| Rule | Value |
|---|---|
| Question count | frame shows 10; actual bounds are defined in code — record them, do not invent |
| Types | MCQ, True/False, Short answer, Mixed — Mixed must emit more than one kind |
| Timer | optional; when on it is authoritative; `isRunningLow` drives the low-time visual |
| Scoring | **owned by F05** — percentage = correct/total, shown as `8/10` + `80%`; **F09 must consume these rules, never re-implement them** |
| Weak topic | lowest per-topic percentage, ties by topic order; no weak topic ⇒ `Retake weak` disabled |
| Flags | flagging never blocks submission; E07 reports flagged/unanswered counts |
| Retake | creates a **new attempt**; past attempts are immutable |
| Duration | `Completed in 8m 12s` is **measured**, not estimated |

## 9. Models, services and data flow

`Material` (F02) → `Quiz` / `QuizQuestion` shaped by `QuizQuestionShaper` → `QuizSessionViewModel` (answers, flags, timer) → scoring → `QuizAttempt` persisted by `FileQuizAttemptLog` → `QuizInsights` (per topic) → E08 / E08b / E09. `LiveQuizSession` (F09) **consumes** `Quiz` / `QuizQuestion` and the same scoring rules.

## 10. Navigation and prototype interactions

`E01` → `E02` → `E03` → `E04` →(answer) `E05` / `E06` → … → `E07` → `E08` → `E09`; `E08` → `Retake weak` → `E03`; `E01` row → `E08`; `E01` → all attempts → `E08b` → `E08`. `E04` can only be exited through `E07` once at least one answer exists.

## 11. States

| Screen | Loading | Empty | Error | Success | Offline |
|---|---|---|---|---|---|
| E01 | skeleton rows | `No quizzes yet` + `+ New quiz` | retry banner | rows | local log ⇒ available |
| E02 | n/a | no material ⇒ CTA disabled + reason | inline validation | → E03 | generation blocked with reason |
| E03 | progress | n/a | back to E02 + toast | → E04 | same |
| E04 | n/a | zero-question quiz guarded | — | answer recorded | timer keeps running |
| E05/E06 | n/a | no explanation ⇒ hide block | — | next question | — |
| E07 | n/a | n/a | n/a | submit | — |
| E08 | computing insights | no attempts ⇒ E01 | — | scorecard | from local attempt |
| E08b | list load | single attempt | — | grouped list | local |
| E09 | n/a | no reviewable answers | — | list | local |

## 12. English / Arabic, RTL, Dark / Light

`L10n` + `Quizzes.strings` (143 × 2). Arabic must be authored, not transliterated; numerals stay Western. RTL: option order, footer order (`Skip` leading, `Next` trailing) and progress mirror; the countdown keeps LTR digits. Dark is the default frame; light is archived reference only — verify tokens, do not add a second palette.

## 13. Accessibility, VoiceOver, Dynamic Type

- Options announce `Option B, selected`; E04 announces `Question 3 of 10, 4 minutes 32 seconds remaining` and updates **politely**, not every second.
- Low time is not colour-only: colour **and** label. Flag exposes its selected state.
- AX5: question and options wrap, never truncate; footer remains reachable; E08 topic rows reflow vertically.

## 14. Feature-Based MVVM target architecture

`Features/Quizzes/` keeps `Views/`, `ViewModels/`, `Models/`, `Components/` **without moving files**. One `@Observable` view model per screen; generation and scoring services injected via `AppContainer`; the view model — not the view — owns the timer.

## 15. Tests

**Existing:** `QuizSessionViewModelTests`, `QuizSessionTimingTests`, `QuizQuestionShaperTests`, `QuizzesHomeViewModelTests` — green on develop and in #169/#170; **#168's only failure is the F15 suite**, not these.
**Required additions:** per-topic percentage and weakest-topic selection; `Retake weak` filtering; attempt immutability; flagged/unanswered counts in E07; Mixed emitting ≥2 kinds; low-time boundary.

## 16. Acceptance criteria (per screen)

| Screen | Pass criteria |
|---|---|
| E01 | Row shows score, percentage, date, missed-topic chips, Retake; `+ New quiz` opens E02 |
| E02 | Five groups present; count adjustable; timer toggle reveals duration; Generate enabled |
| E03 | Progress + cancel; cancel returns to E02 with no orphaned attempt |
| E04 | `n of N` + live countdown + four options + Skip/Next + Flag |
| E05/E06 | Correct/incorrect styling from the shared marker; explanation shown |
| E07 | States flagged/unanswered counts; confirm submits, cancel returns |
| E08 | Score, percent, duration, per-topic rows, named weakest topic, Review + Retake weak |
| E08b | Every attempt listed per quiz; tapping opens E08 |
| E09 | Per question: your answer, correct answer, explanation, citation |

## 17. Pass / fail demonstration

**Pass:** E01 → `+ New quiz` → E02 (Mixed, 10, Medium, timer on 15 m) → E03 → answer all 10, flag one, skip one and return → E07 shows 1 flagged → submit → E08 shows score, per-topic percentages, weakest topic → `Retake weak` → E03 → E08 → Review → E09 → back → E08b lists both attempts.
**Fail:** let the timer expire → auto-submit with a clear notice; force a generation failure → return to E02 with a reason; open E01 with no history → empty state with CTA, no crash.

## 18. Cross-feature dependencies

**F02** material text · **F09** consumes `Quiz`/`QuizQuestion` + scoring (no duplicated rules) · **F03** summary can seed quiz context · **F13** quota for generation · **F07/F17** may read attempts.

## 19. Pending owner decisions

1. **Canonical surfaces:** `QuizGenerateView` vs `QuizBuilderScreen`; `QuizSessionView` vs `QuizTakeView` — decide after call-site tracing; **delete nothing until decided**.
2. Question-count bounds and timer presets (not visible in the frames).
3. Whether `Retake` on E01 reuses the same questions or regenerates.
4. PR #168's base branch and de-stacking (shared with F03/F15).
5. Ownership of the shared scoring rules between F05 and F09.

## 20. Ten-step Cline implementation protocol

1. Verify repo/branch/tree; record HEAD.
2. Read this file, doc 19 §1–§5, and `docs/design/f05/`.
3. Audit `Features/Quizzes`; **trace call sites** of the four overlapping views and report which are reachable.
4. Present a plan (canonical-surface proposal + per-screen gaps); **wait for approval**.
5. Implement only approved gaps; delete nothing without approval.
6. Run build + the four quiz test suites; capture output verbatim.
7. Report per-screen status, exact diff, test output, dark/light EN/AR screenshots.
8. **Wait** for approval before any local commit.
9. One file per commit, scoped to F05.
10. **Wait** for separate approval before push/PR. Never push to `develop` or `main`; Saleh merges.

## 21. Feature starter prompt (self-contained)

> You are implementing **F05 Quiz Generation & Analytics** in `IntelligentLearningPlatform` (SwiftUI, feature-based MVVM). Read `docs/handover/F05-QUIZZES.md` fully, `docs/19-FEATURE-MVVM-HANDOVER.md` §1–§5, and `docs/design/f05/`. F05 already exists in `Features/Quizzes` on `feat/ios-native-polish` (session VM with timer/flagging/low-confidence, `QuizQuestionShaper`, insights, `FileQuizAttemptLog`, 143-key localisation, four test suites). **Audit first and trace the navigation call sites of `QuizGenerateView`/`QuizBuilderScreen` and `QuizSessionView`/`QuizTakeView` — do not assume either is dead and delete nothing without approval.** Present a per-screen gap plan for E01–E09 + E08b, get explicit approval, implement only the gaps against the exported frames, reuse the existing scoring so F09 can share it, run build + quiz tests, then report diff, test output, per-screen status and dark/light EN/AR screenshots. Never commit or push without separate approvals, and never push to `develop` or `main`.

## 22. Screen detail — E03, E05, E06, E07, E08b, E09 (inspected, dark)

**E03 Quiz Generating** — `Generating quiz` (22), a live counter **`6 of 10 questions`** (28) — the largest element on screen, so progress is the hero — a success line `✓ Grounded in your material` (14) with the sub-label `Every question cites a source …` (12), `Cancel` (15), and a parameter echo `Mixed · Medium` (12). Reference: [dark](../design/f05/E03_quiz-generating_dark_85-1822.png). Existing on develop: none — `QuizGenerateViewModel` only; this state is **PR-only** today. Acceptance: the counter increments per generated question; cancel returns to E02 without an orphaned quiz; the grounding line is only shown once retrieval succeeded.

**E05 Feedback — Correct** — same question layout as E04 (question 20, four options 15) with the chosen option in a correct state, a banner `✓ Correct` (15), an explanation (13), a `p.12 cite` chip (11) and a single primary `Next question` (17). Reference: [dark](../design/f05/E05_quiz-feedback-correct_dark_85-1406.png) · [light, reference-only](../design/f05/E05_quiz-feedback-correct_light-archived_4-142.png).

**E06 Feedback — Incorrect** — question and options stay visible with **per-option markers**: the correct option carries `✓ correct` (11), the chosen wrong option carries `✕ yours` (11); banner `✕ Not quite` (15), explanation (13), `p.14 cite` (11), `Next question` (15) **and** a secondary `+ Add to revision plan` (14). Reference: [dark](../design/f05/E06_quiz-feedback-incorrect_dark_85-1435.png). Acceptance: both markers are present simultaneously; the citation page differs from E05's, i.e. it comes from the question, not a constant; the revision-plan action appears only on incorrect answers.

**E07 Submit Confirmation** — discrete confirmation: `Submit quiz?` (20), **`2 unanswered`** (14) as a count, the specific detail `Questions 4 and 7 are unanswer…` (12), `Submit now` (15) and `Review unanswered` (15). Reference: [dark](../design/f05/E07_quiz-submit-confirm_dark_85-1730.png). Acceptance: the count and the question numbers are real values; the review action jumps to the first unanswered question; no `Flag` count is shown here unless flags exist.

**E08b All Attempts** — `Trees quiz 1` (22) + `4 attempts` (11), a `Score over time` trend (12) with four points (`6/10 Oct 2`, `7/10 Oct 9`, `7/10 Oct 16`, `8/10 Yesterday`), then attempt rows: `Attempt 4 · 8/10` (14) with `Yesterday · 8m 12s` (11) and `80%` (11); a help block `How short answers are marked` (12) explaining that the AI compares the answer with the source; actions `Retake quiz` (15) and `Back to results` (15). Reference: [dark](../design/f05/E08b_quiz-all-attempts_dark_815-2.png). Acceptance: attempts ordered newest first; duration per attempt; the trend uses only attempts of this quiz.

**E09 Review Answers** — `Review answers` (22), then per question: `Q1` (13), the question (15), `✓ Correct answer: …` (13), `✓ Your answer: …` (13) or `✕ Your answer: …`, the explanation (12), a `p.12 cite` chip (11) and a **topic tag** `#Traversal` (12); Q2 uses `#Tree basics`. Reference: [dark](../design/f05/E09_quiz-review-answers_dark_85-1915.png) · [light, reference-only](../design/f05/E09_quiz-review-answers_light-archived_1-1370.png). Acceptance: correct and wrong answers are visually distinct on the same card; topic tags match E08's topics; every explanation carries a page when the source had one.



