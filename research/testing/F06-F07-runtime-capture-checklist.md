# Runtime screenshot capture checklist — Sprint 1 assessment (5 December 2026)

**Scope.** These are the captures you can take from the running SwiftUI app. Nothing here is a Figma frame
and nothing is generated. Every row states which branch must be checked out, because that is what decides
whether the screen exists at all.

**Honest constraint that shapes the whole document.** F06 and F07 live on **separate branches**. On F07 alone
the Plan tab does not exist; on F06 alone the Progress tab does not exist. Screens that need both are marked
**INTEGRATED** and cannot be captured from either branch alone.

Seed argument for every row: `-seedDemo` (a verified student, a **finished profile** and a populated
**library**). No Firebase project is required in Debug.

**What `-seedDemo` does NOT seed — and it changes every F06 row below.** Decks, quizzes and **`studyPlans` are
in-memory and EMPTY**, and the seeded path **bypasses `ReminderSyncingStudyPlanStore`** (the default
`InMemoryStudyPlanStore` is used instead). So no plan exists when the app opens, and **a plan you build is lost
on relaunch** — capture every F06 screen in **one app session, without relaunching**. `-tab` accepts
`home|library|study|progress|profile`.

---

## Data preparation — producing REAL data in one session

Shipped functionality only; no production code is changed and nothing is stubbed. Because `-seedDemo` gives
in-memory stores, **do all of this without relaunching** — a relaunch returns the app to empty.

### What each F07 figure is computed from (verified in `Core/Progress`)

| Dashboard element | Fed by | Rule |
|---|---|---|
| Headline mastery % | decks + quizzes | blended 50/50 when **both** exist; otherwise whichever exists (`ProgressCalculator.masteryPercent`) |
| Card mastery | `Deck.cards[].sr.interval` | a card is **mastered at interval ≥ 30 days** (`masteredIntervalDays = 30`) |
| Topic mastery / radar | `Quiz.questions[].topic` + `attempts[].responses[].isCorrect` | only **answered** questions count; ≥3 topics needed for a polygon |
| Streak / heatmap / weekly minutes | completed plan sessions | distinct activity days |
| Subject % (and `mastery-subject-75/90`) | the **plan** | completed ÷ total sessions **per subject** |
| Achievements | one snapshot of everything above | thresholds: streak 7 / 30 · subject 75 / 90 % · cards 50 / 250 |

### Steps

1. **F06 plan** — Home → tap the plan hero card → the **empty state** (this *is* the F06 empty-state capture).
   Tap the new-plan control → wizard `subjects` → `availability` → `deadline` → `intensity` → Generate. Pick
   **≥3 subjects** (topic mastery is per topic) and make the selected availability cover the hours you request,
   otherwise the wizard legitimately refuses with the shortfall sheet and writes nothing.
2. **F06 calendar** — the generated week view; flip the segmented control to month.
3. **Session completion** — open a session → **Mark done** (`StudySessionDetailView`). This is what moves streak,
   weekly minutes, heatmap, `sessionsCompleted` and per-subject %.
4. **Quiz attempts** — Library (seeded from `Material.samples`) → open a material → generate a quiz → answer →
   submit. Questions carry their own `topic`, so answering across ≥3 topics is what makes the radar exist.
5. **Flashcards** — generate/review a deck from a material and rate cards; only cards reaching
   **`sr.interval ≥ 30` days** count as mastered.
6. **Achievements** — open Progress. The six rules are evaluated from the snapshot on load, so a badge unlocks
   when its metric crosses the threshold; there is no separate claim step.

### What is realistically reachable in one session

| Target | Reachable? |
|---|---|
| F06 empty state, wizard steps, week view, month view | **Yes** |
| F07 dashboard with non-zero mastery and subject bars | **Yes**, via steps 1–4 |
| Subject detail | **Yes**, once one subject has sessions |
| Radar (≥3 topics) | **Only if** generated questions span ≥3 topics **and** you answer them |
| `mastery-subject-75/90` | **Yes** — mark ≥75 % of one subject's sessions done |
| `cards-50` / `cards-250` | **Unlikely** — needs 50 / 250 cards each at interval ≥ 30 days |
| `streak-7` / `streak-30` | **No**, unless completions fall on 7 / 30 distinct calendar days (the date field used was not confirmed) |

> **Never claim a badge or a radar polygon you did not see.** If generation is unavailable, the honest result for
> those rows is "not captured", exactly as the matrix already says.

### Empty and failure states — reachable, never fabricated

| State | How to reach it |
|---|---|
| F06 empty plan | launch `-seedDemo`, open the plan before creating one |
| F06 shortfall / refusal | wizard: request more hours than the availability allows → nothing written |
| F06 add-time refusal | Add Study Time: request more than the plan's remaining capacity |
| F07 empty dashboard + six locked badges | `-seedDemo -tab progress` before any activity |
| AI unavailable | Gemini reports unavailable without a key; generation announces unavailability rather than inventing content |
| Reminders | **no UI exists** — capture nothing (Group 4) |

---

## Group 1 — `feat/F07-progress-completion` (`745c0012`; head is now `0e2b12da`) — capture these first, no rebuild needed after

| ID | Screen / view | Data | Navigation | Action | Expected | PASS condition | File | Tests |
|---|---|---|---|---|---|---|---|---|
| F07-01 | Progress dashboard — `ProgressDashboardView` | `-seedDemo` | Tab bar → **Progress** | none | mastery %, streak, weekly bars, subjects | numbers render, no placeholder text | `f07-01-dashboard.png` | `ProgressCalculatorTests` |
| F07-02 | Weak-topic radar — `ProgressDashboardView` (radar block) | ≥3 topics | Progress → radar | none | ≥3-axis polygon + weakest list | polygon drawn, no overlap | `f07-02-radar.png` | `ProgressCalculatorTests` |
| F07-03 | Subject details — `ProgressSubjectDetailView` | seeded subjects | Progress → tap a subject | none | topic mastery bars | bars match dashboard % | `f07-03-subject.png` | `ProgressMakeQuizPresenterTests` |
| F07-04 | Achievements grid — `ProgressAchievementsView` | 0 badges | Progress → scroll to Achievements | none | 6 badges **locked** with progress | all six visible, none unlocked | `f07-04-badges-none.png` | `ProgressAchievementRuleTests` |
| F07-05 | Achievements earned | 50 mastered cards | same | none | `cards-50` unlocked with date | date shown, others locked | `f07-05-badges-one.png` | same |
| F07-06 | Export sheet — `ProgressExportView` | 30 days | Progress → Export report | choose "This month" | period labelled | label matches selection | `f07-06-export.png` | `ProgressExportLayoutTests` |
| F07-07 | Make quiz hand-off — `ProgressMakeQuizSheet` → F05 `QuizGenerateView` | seeded material | Progress → radar row → **Make quiz** | tap | F05 generator opens seeded with the material | generator opens, material preselected | `f07-07-make-quiz.png` | `ProgressMakeQuizPresenterTests` |
| F07-08 | Add to plan — **INTEGRATED ONLY** | plan with Maths | Progress → subject → **Add to plan** | tap | F06 Add Study Time opens with Maths selected | sees F06 sheet, subject preselected | `f07-08-add-to-plan.png` | `ProgressAddToPlanTests` |

**Note on F07-08:** with the patches unapplied the control does nothing (`onAddToPlan` is `nil`). Do not
claim it.

**Reliability of the F07 rows.** **F07-01** (dashboard) and the achievements **grid at rest** (**F07-04**) are
reachable from `-seedDemo`, but they will show **empty/zero** state. **F07-02 (radar), F07-03 (subject detail)
and F07-05 (a badge earned) need real activity** — quiz attempts and mastered flashcards — which has to be
generated through the AI router (`.onDevice` first; Gemini reports unavailable without a key). **That chain was
NOT proven to work offline**, so those three rows are unverified until the activity actually exists in the app.

## Group 2 — `feat/F06-calendar-month-view` (`b2f6d411`) — second rebuild

Where this table says "seeded plan", read **"the plan you created in this session"** — `-seedDemo` seeds no
plan, and that plan does not survive a relaunch.

| ID | Screen / view | Data | Navigation | Action | Expected | PASS | File |
|---|---|---|---|---|---|---|---|
| F06-01 | Add Study Time — `StudyPlanAddTimeView` | seeded plan | Plan → **Add study time** | +60 min → Confirm | total +60, calendar updates | before/after totals differ by 60 | `f06-01-add-time.png` |
| F06-02 | Add Study Time refusal — same | plan at capacity | same | +999 min | refused with reason, **no** write | plan unchanged | `f06-02-refused.png` |
| F06-03 | Calendar month — `StudyPlanView` month grid | seeded plan | Plan → month view | none | sessions on correct days | days match plan | `f06-03-month.png` |
| F06-04 | Session detail — `StudySessionDetailView` | one session | month → tap session | none | details shown | fields populated | `f06-04-session.png` |
| F06-05 | Re-plan preview — `StudyPlanView` | seeded plan | Plan → Re-plan | preview → Confirm | total **unchanged**, sessions moved | totals equal, times differ | `f06-05-replan.png` |

## Group 3 — `feat/F06-availability-grid` (`18e83378`) — third rebuild

| ID | Screen | Navigation | Action | Expected | PASS | File |
|---|---|---|---|---|---|---|
| F06-06 | Weekly availability grid — `WeeklyAvailabilityGrid` | wizard → availability | toggle cells | selection persists | cells stay selected | `f06-06-grid.png` |
| F06-07 | Time blocks — `StudyPlanView` block list | Plan → blocks | none | blocks match availability | no block outside availability | `f06-07-blocks.png` |
| F06-08 | Wizard clock — `StudyPlanWizardView` | wizard | set exam date | date seeded from injected clock | date equals what you set | `f06-08-clock.png` |

## Group 4 — reminders (`85fe828d`, `0743dfab`) — **no screenshots possible**

Reminder scheduling and reconciliation have **no UI**: there is no screen that shows a pending reminder and
no app call site dispatches a lifecycle event. `ReminderReconciliationCoordinator` is declared in
`Core/Planning/ReminderReconciliation.swift` but **never instantiated anywhere in `App/`** — the wiring exists
only as the unapplied `research/testing/F07-F06-reminder-lifecycle.patch`. Capture nothing here and say so. The
evidence is the harness (8 + 28 cases) and `StudyReminderReconciliationTests`.

---

## Priority order for the marker

1. **F07-01** — the feature you are presenting. Add **F07-02 / F07-03** only if the activity chain described
   above actually produced data.
2. **F06-01, F06-02** — the add-time capability, including the refusal.
3. **F06-05** — proves re-planning is *not* the same as adding time.
4. **F07-04** (or F07-05) — the achievements grid.
5. Everything else.

## Cannot be captured from separate branches

`F07-08` (Add to plan) requires F06 + F07 together **and** the wiring patches applied. `F07-07` needs F05's
generator, which is on `develop`. Both are stated per row rather than implied.
