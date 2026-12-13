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

## 5. The seven test cases — all NOT RUN

New suite `Wizard clock injection (F06)` in `StudyForgeTests/StudyPlanWizardViewModelTests.swift`, pinned to
`Date(timeIntervalSince1970: 1_773_000_000)` = **2026-03-08T20:00:00Z**. That instant falls on a different local
calendar day depending on the machine's time zone, so no assertion names a calendar date: each is written against
`startOfDay(reference)` — the **pinned local day** — in the same `Calendar.current` the view model uses.

| # | Case | What it actually asserts | Type | EXPECTED on the historical code | EXPECTED after |
|---|---|---|---|---|---|
| 1 | `examDateSeedUsesTheInjectedClock` | the seeded date is not nil **and** its day equals the pinned local day + 7 | proof | fail | pass |
| 2 | `existingExamDateSurvivesReEnable` | a date set by the student is unchanged after re-enabling | regression | pass | pass |
| 3 | `disablingClearsTheExamDate` | a date exists after enabling, then is nil after disabling | regression | pass | pass |
| 4 | `generateSchedulesFromTheInjectedClock` | the plan is non-empty; **the pinned local day is among the session days**; **every** session day satisfies `today ≤ day < today + 3` (so sessions lie in a three-day window that begins on the pinned day — **not** that each of those days is occupied) | proof | fail | pass |
| 5 | `sameDayDeadlineStaysOnTheInjectedDay` | the plan is non-empty **and** the set of session days is exactly `[pinned local day]` (the planner clamps a same-day horizon to one day) | boundary | fail | pass |
| 6 | `generationUsesOneSnapshotAcrossMidnight` | the fixture's premises; the plan is non-empty; the set of session days is exactly `[pinned local day]`; **and the clock was read exactly once** | proof | fail | pass |
| 7 | `repeatedGenerationIsStable` | the plan is non-empty and two generations from the same pinned clock produce identical session timestamps and subjects (identifiers and `createdAt`/`updatedAt` are deliberately **not** compared) | stabiliser, not proof | pass | pass |

**Fixture detail worth recording.** `init` reads the injected clock once to seed its default deadline, so a
two-instant sequence armed at construction would be spent before `generate()` ran. The midnight case therefore
starts with a **steady** clock, **re-arms** it (resetting the read counter) immediately after construction and
setup, asserts the fixture's own premises (the first instant is before midnight, the second on the far side of it,
the deadline is legal against the first and illegal against the second) and asserts exactly one generation-time
read.

**Why the historical code is *expected* to fail — and the conditions that qualify that.** Cases 1, 4, 5 and 6
compare against a **pinned** day while the historical code read the wall clock. They are therefore expected to
fail on any execution date whose local day differs from the pinned local day — which is every ordinary run — and
the outcome also depends on the fixture holding (pinned instant, `Calendar.current`, one subject, eight weekly
hours, balanced intensity). If a run happened to execute on the pinned local day itself, some of these assertions
could pass by coincidence on the historical code. That is precisely why every outcome above is labelled
**EXPECTED**: none of it is an executed result, and none of it is guaranteed without a run.

## 6. Verified evidence figures recorded by this correction (30 November 2026)

These figures were published elsewhere and are stated here with their provenance. **This document does not edit
that source material**; the documents that carry the originals are corrected where they live (see the unpublished
edits declared in §1).

| Item | Previously recorded | Verified on 30 November 2026 |
|---|---|---|
| `StudyPlanTimeBlockTests` case count | 10 | **12** at commit `1c2b4d70`; its parent `7c7f0894` already carried 12, so “10” was a documentation miscount rather than an earlier head |
| CI run `42450771081` head | not recorded | `headSha = 1c2b4d70300904f2f96456b4ab9dce7cd4ec06ad`, branch `feat/F06-availability-time-blocks`, attempt 2, conclusion success; the time-block suite appears as started and passed in the run log |
| That run's aggregate test count | “956 tests” | **not re-verified**, therefore no longer restated |
| M3's F06 commit total | per-PR statements only | **78 unique SHAs** = **27 merged** (PR #130 9 · #151 3 · #152 6 · #153 5 · #154 4) + **13** (PR #165) + **38** (hardening branch); **plus 12 documentation commits**, counted separately and not folded in |
| Reminder work, previously conflated | one item | the **38** commits on `feat/F06-session-reminders-granular` are **test-only** (one file, +39/−39); the **production** reminder behaviour is **PR #154** (`c99ed1e5`, `dbfd0c92`, `b45d7b44`, tests `dd541418`, `710e3ecd`) |

## 7. Historical record — PR #130 “Exam Dates”

Attribution record for merged work that has never had a register row of its own. It is **not** a task identifier
and adds no item to the F06 register.

| Field | Value |
|---|---|
| Feature | **F06** — Study Plan & Adaptive Re-planning |
| Contributor | **Tasbeeh Saeed** — academic ID **`202305409`** — **M3** |
| Original branch | `feat/F06-exam-dates` |
| Pull request | **#130**, from `Tasbeeh37/feat/F06-exam-dates` |
| Merge commit | **`196bf0b45b877121402bcb4af3d33e3b6bc5a494`**, merged **22 October 2026, 15:51 (UTC+03:00)** by **SalehAbdulla** |
| Base | `develop` |
| Commits | **9**, all authored by **Tasbeeh Saeed** |
| Status | **MERGED** — historical; not re-run; runtime **NOT RUN** |

| # | Commit | Authored (UTC+03:00) | Message | File |
|---|---|---|---|---|
| 1 | `4ca72a6525824aaa90b3e3a577101a7e0ecfeddc` | 2026-10-18 21:03:37 | feat(F06): store per-course exam dates on the plan | `Core/Planning/StudyPlan.swift` |
| 2 | `9472e06e06e9cf8880e6431710bf003c467745cb` | 2026-10-18 21:03:40 | feat(F06): never schedule a subject on or after its exam | `Core/Planning/StudyPlanner.swift` |
| 3 | `e280843e5d22b25749dae96797ff63a936bf9a56` | 2026-10-18 21:03:42 | feat(F06): collect per-course exam dates in the wizard | `Features/StudyPlan/StudyPlanWizardViewModel.swift` |
| 4 | `50335f660e8b668e14d5b8a352911a4a3aff2d4b` | 2026-10-18 21:03:44 | feat(F06): capture per-subject exam dates on the deadline step | `Features/StudyPlan/StudyPlanWizardView.swift` |
| 5 | `5c16fcaec4fa8220e37f2d4fe2503763e3d89102` | 2026-10-18 21:03:49 | test(F06): prove the planner respects and reacts to exam dates | `StudyForgeTests/StudyPlannerTests.swift` |
| 6 | `8a420e3c6640f00bf329ab864faef203810c501b` | 2026-10-18 21:03:51 | test(F06): cover exam-date storage and wizard capture | `StudyForgeTests/ExamDateTests.swift` |
| 7 | `649a1c3e28e4fea148ca2bf77c5dbe024f6aff35` | 2026-10-20 17:54:33 | test(F06): cover exam-date changes and fix identity comparisons | `StudyForgeTests/StudyPlannerTests.swift` |
| 8 | `72e1f39fdf19511f5cd6eeadaf0f39cd67d9fec8` | 2026-10-18 21:09:34 | docs(F06): drop a stray doc line left above `CourseExam` | `Core/Planning/StudyPlan.swift` |
| 9 | `50ae6ae416e799a69c254cd5acaacde486689406` | 2026-10-20 17:54:10 | docs(F06): remove stale exam-date TODO | `Core/Planning/StudyPlan.swift` |

**What it implemented.** `CourseExam` and `StudyPlanInput.examDates` on the plan, with hand-written decoding
(`decodeIfPresent ?? []`) so plans written before the field existed still load; per-subject planner horizons with
a `lastDay` clamp so no session lands on or after a subject's exam, and a reached exam constraining nothing; wizard
capture with a seven-day default, preservation of a chosen date and clearing on disable; the per-subject rows on
the deadline step.

**Verification that exists:** the merge commit above; the F06 handover records the merge and the rules (“exam dates
live on the plan, not the profile; decoding is legacy-safe”, and determinism attributed to the PR #130 review); the
M3 backlog records it as done.
**Verification that does not exist:** a CI run identifier scoped to #130, and any runtime, simulator or device run.
Neither is claimed.

**Relationship to this correction.** The first “before” fragment in §3 is the seed default written by commit 3 of
this PR. The correction routes it through the injected clock that PR #151 later introduced. No exam-date behaviour
changes, and PR #130 never asserted the seed's clock source — that gap is what test cases 1–3 now cover.

## 8. Verification actually performed (30 November 2026)

| Check | Command | Result |
|---|---|---|
| Localisation parity | `python tools/check-strings.py` | see the Stage 1 report — recorded verbatim there |
| Design tokens | `bash tools/check-tokens.sh` | see the Stage 1 report |
| Whitespace / conflict markers | `git diff --check` | see the Stage 1 report |
| Patch applies cleanly to the base | `git apply --check` before applying | **exit 0** |
| Transferred content equals the reviewed content | byte comparison against the original working tree | **identical, both files** |
| Swift compilation | `xcodebuild` | **NOT RUN** — no Xcode toolchain on Windows |
| Swift tests (7 new, plus the existing F06 suites) | `xcodebuild test` | **NOT RUN** |

## 9. Limitations

1. **No compilation and no test execution** for any state — before, after, or any intermediate commit. Every
   predicted outcome in this document is EXPECTED.
2. `StudyPlan.createdAt` / `updatedAt` still come from the wall clock; recorded, out of scope, and deliberately not
   compared by the tests.
3. The same `.now` pattern in `StudyPlanViewModel` (`:149`, `:166`, `:287`) is **not** corrected here; it is a
   separate, recorded task.
4. **The three shared documents are not updated by this branch.** Their corrected substance is recorded in §6; the
   edits themselves remain uncommitted in a local working tree and are **not published**.
5. My university email is **not yet verified** as associated with the `Tasbeeh37` GitHub account — the GitHub API
   scope available to the tooling is insufficient. Recorded as **NOT VERIFIED**, not assumed.
6. PR #130 has no register row; §7 records it without creating one, and no task identifier is invented.

## 10. Assessment evidence — submission 5 December 2026, explanation 6 December 2026

### 10.1 Explanation for the lecturer

The study-plan wizard has to answer “what is today?” twice: once to refuse a deadline in the past, and once to lay
sessions onto the calendar. The class already receives that answer as an injected dependency — a closure returning
a date — which is why the deadline rule can be tested against a fixed date instead of the machine's clock. Two
call sites still read the system clock directly: the default exam-date seed and the scheduler call. That meant the
validator and the scheduler could disagree about which day it is — a real, if narrow, production inconsistency
across midnight — and a generated plan could not be reproduced from a pinned clock. The correction routes both call
sites through the dependency and gives one generation a single clock snapshot, so the deadline it checks and the
schedule it builds are judged against the same instant. The approved business rules are untouched.

### 10.2 Demonstration — every outcome below is EXPECTED, not executed

| Scenario | How to demonstrate | EXPECTED result |
|---|---|---|
| Pass — scheduling | run suite `Wizard clock injection (F06)` → `generateSchedulesFromTheInjectedClock` | passes; the pinned local day is among the session days and every session day is inside the three-day window that starts there |
| Pass — seeding | `examDateSeedUsesTheInjectedClock` | passes; the seeded day is the pinned local day + 7 |
| Pass — single snapshot | `generationUsesOneSnapshotAcrossMidnight` | passes; a non-empty plan, every session on the pinned local day, and exactly one clock read |
| Boundary | `sameDayDeadlineStaysOnTheInjectedDay` | passes; every session on the single pinned local day |
| Failure A — clock source (a **partial mutation**) | temporarily restore **only** `to: .now` and `now: .now` in the working file, re-run the suite, then restore the correction | cases 1, 4, 5 and 6 are EXPECTED to fail on an execution date whose local day differs from the pinned day. This mutates the corrected code; it does **not** reproduce the historical file, which also lacked the `at instant:` forms and the snapshot |
| Failure B — the shared snapshot (conceptual, **not executed**) | described only: a variant that keeps the injected clock at both call sites but re-reads it in the guard and again for scheduling | the schedule could be anchored at a **later instant** than the one the deadline was judged against — exactly what the snapshot prevents. No file, branch or history is changed for this demonstration |
| Regression | `existingExamDateSurvivesReEnable`, `disablingClearsTheExamDate`, `repeatedGenerationIsStable` | EXPECTED to pass before **and** after — they guard behaviour this change must not disturb |

**Nothing published is reverted and no branch is altered to demonstrate failure.** The failure paths are a
temporary local mutation and a description.

### 10.3 Viva questions and answers

1. *Why inject a closure rather than a `Date`?* A `Date` is frozen at construction; a closure is evaluated per call,
   so a long-lived view model still sees time move.
2. *Why does the computed property still call `now()` while the command does not?* SwiftUI may evaluate
   `deadlineIsValid` many times per render and needs live time; `generate()` makes two decisions that must agree,
   so it snapshots once.
3. *What exactly was the midnight defect?* Two independent clock reads — the guard's and the planner's. Across
   midnight the deadline could be validated against day *N* while sessions were placed on day *N+1*.
4. *Is production behaviour unchanged?* The business rules and the default dependency are unchanged; one
   inconsistency is removed. That is a reasoned expectation, not an observed result here.
5. *Is `generate()` a pure function?* No — it mutates `isSaving`, `savedPlan` and `error` and persists through
   `StudyPlanStore`.
6. *Why does the midnight test re-arm its clock?* `init` already spends one read seeding its default deadline.
7. *Which two assertions would you trust most?* The session-days comparison **and** `clock.reads == 1`: the schedule
   is anchored at the one instant the deadline was judged against.

### 10.4 Personal reflection prompts — to be completed by M3, not by this document

1. Which dependency in this feature would you inject next, and what would it buy?
2. Have you seen a bug where the same time was read twice in one operation? What went wrong, and how was it found?
3. Why is a test that passes both before and after dangerous if presented as proof of a change?
4. When is it right to leave a known inconsistency unfixed in a scoped task?
5. How would you explain “deterministic test” to a first-year student in one sentence?




