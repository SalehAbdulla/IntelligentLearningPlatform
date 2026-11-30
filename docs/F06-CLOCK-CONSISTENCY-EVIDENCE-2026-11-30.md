# F06 — Wizard Clock Consistency: Correction and Contribution Evidence

**Author:** Tasbeeh Saeed · academic ID `202305409` · team member **M3** · GitHub `Tasbeeh37`
**Work date:** 30 November 2026 — not backdated
**Feature:** F06 — Study Plan & Adaptive Re-planning
**Branch:** `feat/F06-wizard-clock-consistency`
**Task lineage:** `feat/F06-exam-dates` (PR **#130**, merged 22 October 2026, merge commit `196bf0b4`) and
`feat/F06-wizard-deadline-validation` (PR **#151**, merge `b8242889`, **`F06 Task 01`**).
No new task identifier is created: this is follow-up work on functionality those two tasks shipped.
**Status:** implementation complete **at source level**; compilation and every test remain **NOT RUN**.

> **Why this file exists.** The F06 handover, the M3 backlog and the Sprint 3 contribution log are maintained on
> another branch and are not present on this branch's base. This document records the correction and the
> evidence it needs **self-contained**: it copies no historical document, links to no file outside this branch's
> base, and creates no second copy of any shared record.
>
> **What it does not claim.** No Swift test was executed — there is no Xcode toolchain on the machine used. Every
> predicted pass, fail or boundary outcome below is labelled **EXPECTED**. Nothing here proves that production
> behaviour is unchanged at runtime; that is a reasoned expectation read from the source.

## 1. Scope, provenance and identity

| Field | Value |
|---|---|
| Contributor | Tasbeeh Saeed — `202305409` — **M3** |
| Git author and committer | `Tasbeeh Saeed <202305409@student.polytechnic.bh>` |
| GitHub | `Tasbeeh37` |
| Files changed on this branch | `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardViewModel.swift` (+39/−9) · `ios/StudyForge/StudyForgeTests/StudyPlanWizardViewModelTests.swift` (+231/−0) · this document |
| Contributions | **3** production fixes · **7** new test cases · **6** documentation and historical-evidence commits |
| Work date | **30 November 2026** |

**Authorship, stated so it cannot be misread.** Everything on this branch is my own work. The original wizard
view model was written by **Saleh Abdulla (M1)** in October 2026 and one of the two corrected lines is his; the
injected clock dependency is mine (PR #151); the exam-date feature is mine (PR #130). No other member's
contribution is claimed, altered or reattributed, and no historical commit is rewritten.

> **Unpublished companion edits — declared, not abandoned.** Three documents that live on the
> `feat/ios-native-polish` branch are **not** present on this branch's base and are therefore **not** updated
> here: `docs/handover/F06-STUDY-PLANNER.md`, `docs/TODO-M3-tasbeeh.md` and
> `research/sprints/sprint-3/tasbeeh-contribution.md`. My edits to those three files exist **only as uncommitted
> changes in a local working tree**; they are **not published**, and **no claim is made that those documents
> have already been corrected on GitHub**. Their substance is recorded here in §6 so nothing is withheld from
> assessment, and their publication is a separate decision.

## 2. The defect

`StudyPlanWizardViewModel` takes its clock as an injected dependency — `init(store:now:)`, whose production
default is `{ .now }` — and uses it for `deadlineMinimum` and `deadlineIsValid`. Two call sites bypassed it:

| Site | Code before | Why it was wrong |
|---|---|---|
| `setExamDate(enabled:for:)` | `Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now` | the plan-level deadline default in `init` measures “a week out” from the **injected** clock, so the two defaults on the same wizard step could disagree about which day today is |
| `generate()` | `StudyPlanner.schedule(input, now: .now)` | the deadline was judged against the injected clock and the schedule built from the wall clock, so validator and scheduler could disagree about “today” |

**A subtler consequence.** `generate()` read the clock **twice** — once inside the guard (through
`deadlineIsValid`) and once for scheduling. Two reads can land either side of midnight, which is exactly the
inconsistency the deadline floor exists to prevent.

## 3. Before and after

```swift
// BEFORE — setExamDate(enabled:for:)
examDates[subject] = examDates[subject]
    ?? (Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now)

// AFTER — seed only when there is no date yet, from the injected clock
if examDates[subject] == nil {
    let clock = now()
    examDates[subject] = Calendar.current.date(byAdding: .day, value: 7, to: clock) ?? clock
}
```

```swift
// BEFORE — generate(): two independent clock reads
guard …, availabilityIsValid, deadlineIsValid else { return }        // reads now()
…
let plan = StudyPlan(input: input, sessions: StudyPlanner.schedule(input, now: .now))

// AFTER — one snapshot, used by both decisions
let clock = now()
guard …, availabilityIsValid, deadlineIsValid(at: clock) else { return }
…
let plan = StudyPlan(input: input, sessions: StudyPlanner.schedule(input, now: clock))
```

`deadlineMinimum` and `deadlineIsValid` keep their public meaning and gained private `at instant:` forms. The
public property keeps its **short-circuit**: `!hasDeadline || deadlineIsValid(at: now())` — with the deadline
switched off, the clock is not read at all, exactly as before.

## 4. Business rules preserved, and what is *not* claimed

**Preserved.** A deadline before the start of today is refused; today is legal; `generate()` re-checks the rule so
a skipped step cannot bypass it; enabling an exam row seeds a date a week out, keeps a date the student chose,
and clears on disable; the seven-day default is unchanged.

**Production behaviour — stated precisely, not as “completely unchanged”.** Every approved rule keeps its meaning
and the production default is still `Date.now`, so an ordinary run behaves as it did. What **changes** is a
potential production inconsistency: the deadline could be judged against one instant and the schedule built from
another, so a generation spanning midnight could validate against day *N* and place sessions on day *N+1*. The
single snapshot removes that. This is a **reasoned expectation from the source, not an observed result**.

**Not claimed.** `generate()` is not a pure function — it mutates `isSaving`, `savedPlan` and `error` and persists
through `StudyPlanStore`. The generated plan is not deterministic as a whole: session `id`s are fresh UUIDs and
`StudyPlan.createdAt`/`updatedAt` default to `Date.now`. What becomes reproducible is **session timing only**, and
only for equivalent inputs **and equivalent calendar conditions**, because the planner works in the local
calendar.

