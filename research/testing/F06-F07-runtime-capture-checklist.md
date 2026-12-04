# Runtime screenshot capture checklist — Sprint 1 assessment (5 December 2026)

**Scope.** These are the captures you can take from the running SwiftUI app. Nothing here is a Figma frame
and nothing is generated. Every row states which branch must be checked out, because that is what decides
whether the screen exists at all.

**Honest constraint that shapes the whole document.** F06 and F07 live on **separate branches**. On F07 alone
the Plan tab does not exist; on F06 alone the Progress tab does not exist. Screens that need both are marked
**INTEGRATED** and cannot be captured from either branch alone.

Seed argument for every row: `-seedDemo` (fabricates a verified student + populated library). No Firebase
project is required in Debug.

---

## Group 1 — `feat/F07-progress-completion` (`745c0012`) — capture these first, no rebuild needed after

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

## Group 2 — `feat/F06-calendar-month-view` (`b2f6d411`) — second rebuild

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
no app call site dispatches a lifecycle event. Capture nothing here and say so. The evidence is the harness
(8 + 28 cases) and `StudyReminderReconciliationTests`.

---

## Priority order for the marker

1. **F07-01, F07-02, F07-03** — the feature you are presenting.
2. **F06-01, F06-02** — the add-time capability, including the refusal.
3. **F06-05** — proves re-planning is *not* the same as adding time.
4. **F07-04** (or F07-05) — the achievements grid.
5. Everything else.

## Cannot be captured from separate branches

`F07-08` (Add to plan) requires F06 + F07 together **and** the wiring patches applied. `F07-07` needs F05's
generator, which is on `develop`. Both are stated per row rather than implied.
