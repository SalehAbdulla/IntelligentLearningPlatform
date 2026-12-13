# F06 — G06 + G07 integration packet (proposal only)

**Status: NOTHING CREATED.** This document is the request, not the action. No branch, worktree, merge,
rebase or transfer has been performed, and none may be without Saleh's approval.

Author: Tasbeeh Saeed (M3, 202305409) · 2 December 2026 · supersedes §24 of `F06-tasbeeh.md`.

---

## 1. Verified facts

```
git -C ILP-F06-Avail  merge-base --is-ancestor 1c2b4d70 79bad1b4   → TRUE
git -C ILP-F06-Avail  merge-base --is-ancestor 38617dd6 79bad1b4   → FALSE
git -C ILP-F06-Month  merge-base 38617dd6 79bad1b4                 → 4a7ab1b3
```

| Side | Branch | HEAD | PR | Base |
|---|---|---|---|---|
| **A (week + everything else)** | `feat/F06-availability-grid` | `79bad1b4` + uncommitted §21/§31 work | #176 | `1c2b4d70` (PR #165) |
| **B (month)** | `feat/F06-calendar-month-view` | `38617dd6` | #175 | `4a7ab1b3` — **before PR #165** |

The two are **siblings**. B does not contain the time-block model A depends on, and A does not contain the
month grid. Neither can be a fast-forward of the other.

**B carries 9 new source files A has never seen** (all under `Features/StudyPlan/`):

```
StudyPlanMonthView.swift · StudyPlanMonthGrid.swift · StudyPlanMonthRefresh.swift
StudyPlanMonthScreen.swift · StudyPlanMonthScreenProjection.swift · StudyPlanMonthScreenFormatting.swift
StudyPlanDayDetailView.swift · StudyPlanDayDetailScreen.swift
```

plus 5 test suites (`StudyPlanMonthGridTests`, `StudyPlanMonthViewModelTests`, `StudyPlanMonthRefreshTests`,
`StudyPlanMonthScreenTests`, `StudyPlanDayDetailScreenTests`). **None of these is touched by A.** They merge
cleanly and must be preserved unchanged.

---

## 2. The two files that collide, and the exact resolution

### 2.1 `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanViewModel.swift`

Both sides add calendar state to this one type. Measured from both trees:

| Declaration | Side A (week) | Side B (month) | Resolution |
|---|---|---|---|
| `private let calendar` | `Calendar` (as given) | `Calendar` (normalised by `StudyPlanCalendar.normalized`) | **KEEP B's**, because it forces Gregorian + Monday-first, which the week strip also needs |
| `init(store:now:calendar:)` default | `.current` | `StudyPlanCalendar.make()` | **KEEP B's default**, then seed BOTH period properties |
| `displayedWeekStart` | ✅ new | — | keep A's |
| `displayedMonth` | — | ✅ new | keep B's |
| `selectedDate` | ✅ new | ✅ new | **ONE property** — identical type and meaning; keep B's single declaration |
| `selectDate(_:)` | sets `selectedDate` only | sets `selectedDate` **and** `displayedMonth` | **Union**: also set `displayedWeekStart` |
| `advanceWeek(by:)` / `returnToThisWeek()` / `isShowingCurrentWeek` / `week` | ✅ new | — | keep A's |
| `showPreviousMonth()` / `showNextMonth()` / `displayedMonthNumber` / `displayedYear` / `dayDetail(for:)` / `selectedDayDetail` / `isSelectionInDisplayedMonth` | — | ✅ new | keep B's |
| `ReplanPreviewPhase`, `beginReplan/confirmReplan/cancelReplan`, `replanStaleRejected`, `latestStoredPlan`, `addManualSession` | ✅ new | — | keep A's |
| `persist(_:)` | `@discardableResult -> Bool` | `-> Void` | **KEEP A's**: `confirmReplan` and `addManualSession` read the return value |

**Exact edit 1 — replace B's `init` with:**

```swift
    init(
        store: any StudyPlanStore,
        now: @escaping () -> Date = { .now },
        calendar: Calendar = StudyPlanCalendar.make()
    ) {
        let resolved = StudyPlanCalendar.normalized(calendar)
        self.store = store
        self.now = now
        self.calendar = resolved
        // BOTH periods are seeded from the ONE injected clock, so the week strip and the month grid
        // open on the same day and a pinned-clock test sees the period it pinned.
        self.displayedMonth = StudyPlanCalendar.monthStart(containing: now(), in: resolved)
        self.displayedWeekStart = StudyWeekProjector.startOfWeek(containing: now(), calendar: resolved)
        self.selectedDate = nil
    }
```

**Exact edit 2 — replace B's `selectDate(_:)` with:**

```swift
    /// Picks a day and moves EVERY period that shows it.
    ///
    /// B's rule (tapping an adjacent-month cell opens that month) is kept verbatim; the week start is
    /// moved too, because a selection made in the month grid must not leave the week strip showing a
    /// week that does not contain the selected day. One tap, one truth.
    func selectDate(_ date: Date) {
        let day = StudyPlanCalendar.day(of: date, in: calendar)
        selectedDate = day
        displayedMonth = StudyPlanCalendar.monthToDisplay(selecting: day, in: calendar)
        displayedWeekStart = StudyWeekProjector.startOfWeek(containing: day, calendar: calendar)
    }
```

**Exact edit 3 — nothing else in this file.** A's `private(set) var selectedDate: Date?` declaration is
**deleted**, B's kept; A's `displayedWeekStart`/`week`/`advanceWeek`/`returnToThisWeek`/`isShowingCurrentWeek`
block is inserted immediately after B's `selectedDate` block.

### 2.2 `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanView.swift`

Purely additive on both sides. **Start from B's file** and insert A's members.

**Edit 1 — one new `@State`, after B's `@State private var mode: PlanMode = .week`:**

```swift
    /// Whether the "Add session" sheet (S05) is open.
    @State private var isAddingSession = false
```

**Edit 2 — the toolbar.** Replace B's single `.primaryAction` item with A's two:

```swift
            ToolbarItem(placement: .primaryAction) {
                Button { isAddingSession = true } label: {
                    Label(viewModel.addSessionTitle, systemImage: "calendar.badge.plus")
                }
                .disabled(viewModel.plan == nil)
                .accessibilityLabel(viewModel.addSessionTitle)
            }
            ToolbarItem(placement: .primaryAction) {
                Button { isCreating = true } label: {
                    Label(viewModel.newPlanTitle, systemImage: "plus")
                }
                .accessibilityLabel(viewModel.newPlanTitle)
            }
```

**Edit 3 — A's two sheets**, appended beside B's existing `.sheet(item: $selectedSession)`:

```swift
        .sheet(isPresented: $isAddingSession) {
            if let plan = viewModel.plan {
                StudyPlanAddSessionView(viewModel: viewModel, plan: plan, day: viewModel.selectedDate ?? Date.now)
            }
        }
        .sheet(isPresented: Binding(
            get: { viewModel.isReplanPreviewPresented },
            set: { if !$0 { viewModel.cancelReplan() } }
        )) {
            StudyPlanReplanPreviewView(viewModel: viewModel)
        }
```

**Edit 4 — `weekView`/`weekHeader`/`sessionList`/`visibleDayGroups`.** A's versions **replace** B's inherited
`weekView`. B's `daySection`, `sessionRow`, `sessionAction` and `emptyState` are identical on both sides and
are left exactly as B has them.

**Edit 5 — ONE line inside A's `weekHeader`.** A's "return to this week" control is only meaningful on the
week segment, so:

```swift
            if mode == .week, !viewModel.isShowingCurrentWeek {
                Button(viewModel.weekHeading) { viewModel.returnToThisWeek() }
```

**Edit 6 — `planContent(_:)`.** B's switch already routes `.month` to `StudyPlanMonthView`; A's `weekView` is
the `.week` destination, so B's body is unchanged apart from calling A's `weekView`.

---

## 3. Files that merge with no conflict

| From A (week branch) | Note |
|---|---|
| `Core/Planning/*.swift` (16 files) | B did not touch `Core/Planning/StudyPlan.swift`'s duration logic; its change there is additive and already merged in spirit |
| `Features/StudyPlan/StudyPlanWeekView.swift` | B has no file of this name |
| `Features/StudyPlan/StudyPlanReplanPreviewView.swift`, `StudyPlanAddSessionView.swift`, `StudyPlanGeneratingView.swift`, `StudyPlanShortfallView.swift`, `StudyPlanAvailabilityGridView.swift` | new on A |
| `Features/StudyPlan/StudyPlanWizardView.swift`, `StudyPlanWizardViewModel.swift` | B did not touch them |
| `StudyForgeTests/StudyPlan*` (A's 11 files) | B's 5 suites are differently named |
| `tools/tests/f06/*`, `research/**` | B has none of these |

| From B (month branch) | Note |
|---|---|
| the 8 `StudyPlanMonth*` / `StudyPlanDayDetail*` sources | new on B |
| the 5 month test suites | new on B |
| B's `Core/Planning/StudyPlan.swift` change | additive; keep both hunks |

**Conflicts: exactly 2 files.** Both are enumerated above and both are resolved by construction, not by a
3-way merge tool.

---

## 4. The approval request — **SUPERSEDED by §5** (3 Dec 2026)

> This section proposed a **third branch** (`feat/F06-week-and-month`) plus a new worktree and a
> feature→feature merge. It is kept as the record of the proposal, not as the plan. §5 replaces it: no new branch,
> no worktree, no merge between the two feature branches.

```
Branch        feat/F06-week-and-month            (NEW — not created)
Base SHA      38617dd6  = feat/F06-calendar-month-view (PR #175)
Source refs   feat/F06-availability-grid @ <published tip after the §28 commits>
              (brings 1c2b4d70 / PR #165 with it, because A already contains it)
Worktree      C:/Users/ABC/Desktop/ILP-F06-WeekMonth    (NEW — not created)
Sequence      1  git worktree add ../ILP-F06-WeekMonth -b feat/F06-week-and-month 38617dd6
              2  git merge <A's published tip>              # expected conflicts: exactly the 2 files above
              3  apply §2.1 edits 1–3 and §2.2 edits 1–6
              4  bash tools/check-lane.sh M3                # with PR #173's guard
              5  bash tools/tests/f06/run.sh                # expect ≥ 362 assertions, 0 failures
              6  bash tools/tests/f06/typecheck.sh          # expect PASS
              7  open ONE PR against develop
Conflicts     2 files; strategy in §2 (keep B's declarations, add A's members, one `selectedDate`)
Preservation  #175's 8 sources + 5 suites are untouched; #176's 36 files are unchanged
              No commit is rewritten, no branch is force-pushed, no PR is closed
Publishes to  develop, via one new PR. #175 and #176 stay open until it merges
```

**What I will NOT do without approval:** create the branch, create the worktree, run the merge, resolve the
conflicts in a shared tree, or open the PR. Every step above is a proposal.

**One risk to record.** Step 2 merges A's whole branch, which carries the *uncommitted* §21/§31 work only
after it is published — so #176's commits must land first. If Saleh prefers, the merge can instead take
`79bad1b4` (the current published tip) and the §21/§31 work can follow on the integration branch; that
produces the same final state but leaves the week calendar off `develop` for one extra round trip. **The
first option is recommended.**



---

## 5. Corrected integration sequence — 3 December 2026 (supersedes §4)

**Status legend used in this packet and in `F06-tasbeeh.md` §34:**

| Label | Means |
|---|---|
| *published* | a commit on `origin/feat/F06-availability-grid`, link in §34.1 |
| *uncommitted* | present in the worktree only; not on any remote |
| *executed* | the Windows harness compiled the real `Core/Planning` sources and ran them |
| *snapshot-verified* | `git archive HEAD` → `swiftc -typecheck`, zero diagnostics |
| *unexecuted* | Swift-Testing cases that need the macOS runner; **never** claimed as passing |
| *pending iOS* | no Xcode build, simulator run or screenshot exists for it |
| *owner-blocked* | needs an owner action (PR #173, the 26-key patch, D-09) |

### 5.1 Verified ancestry (re-measured 3 Dec 2026)

```
merge-base(develop, #176) = 4a7ab1b3      #176 = 71 commits since that point
merge-base(develop, #175) = 4a7ab1b3      #175 = 195 commits since that point
merge-base(#175, #176)    = 4a7ab1b3      neither contains the other
```

| Side | Branch @ tip | PR | Commits since `4a7ab1b3` | Contains the other? |
|---|---|---|---|---|
| week / everything else | `feat/F06-availability-grid` @ `4466c111` | #176 (71 commits) | 71 | no |
| month | `feat/F06-calendar-month-view` @ `38617dd6` | #175 (195 commits) | 195 | no |

`git merge-tree --write-tree #176 #175` currently returns a tree with **no conflict rows** — but that is measured
*before* the held F06 view-model batch lands, and §2 of this packet is precisely the two-file collision those
commits will create. Treat §2 as the work list, not as an optional appendix.

### 5.2 The sequence (nothing below has been executed)

1. Publish the held F06 batch on `feat/F06-availability-grid` (§34.3 of `F06-tasbeeh.md`) → PR #176.
2. **Saleh merges #176 into `develop`.** One merge commit; no PR is closed, nothing rewritten.
3. On **#175's own branch**: `git fetch origin && git merge origin/develop` — a merge commit, **never a rebase**,
   so its 195 OIDs and author identities survive. Resolve **exactly two files** with §2.1 and §2.2 of this packet.
   Everything #175 changed in those two files beyond the month additions is now redundant, so its PR diff shrinks
   to the month feature alone.
4. Push #175 — its own branch and its own PR; **no third branch, no worktree, no transfer**.
5. **Saleh merges #175 into `develop`.**

### 5.3 Why the alternative is rejected

Merging #175 into #176 (or into a new `feat/F06-week-and-month`, as §4 proposed) carries 195 month commits inside
#176's diff, publishes the same work under two PRs, and leaves #175 to be closed unmerged. It also creates a
circular dependency: #176 would then need #175's tip, and #175 would need #176's planner.

### 5.4 The one constraint

Step 3 requires `develop` to contain #176, so it is **after** Saleh's first merge — a merge dependency, not a
development one. Nothing in step 1 is blocked by it; step 3 is already written out (§2.1, §2.2) so it can be applied
in one sitting the hour the merge lands.

### 5.5 What this packet does not claim

No conflict has been resolved in a real tree, no merge has been performed, and no iOS build exists for either
calendar mode. The month work is *published on its own branch* (#175, 100 commits as GitHub counts them) and
*unintegrated*; the week work is partly published (#176) and partly held (§34.3).

