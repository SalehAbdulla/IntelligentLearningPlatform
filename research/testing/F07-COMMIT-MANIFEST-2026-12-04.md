# F07 / F06 commit manifest — prepared 4 December 2026

**Tasbeeh Saeed** · `202305409`
**Status:** prepared, **not created.** Only the two F06 integration merge commits (`196d347c`, `3a7c1561`)
were approved for creation under the 4 December instruction. Everything below is a proposal, one commit per
file as `docs/12-GIT-WORKFLOW.md` rule 2 requires.

---

## 1. F07 — `feat/F07-progress-completion` (11 files)

Base: `31ff1d5f` (published). Working tree: 5 modified, 6 new, plus the untracked harness.

| # | File | Δ | Proposed message |
|---|---|---|---|
| 1 | `Core/Progress/ProgressMakeQuizRoute.swift` | **new** 104 | `feat(F07): add the make-quiz route from a weak topic to F05's generator` |
| 2 | `Core/Progress/ProgressMakeQuizPresenter.swift` | **new** 127 | `feat(F07): consume the make-quiz route, presenting exactly one generator` |
| 3 | `Core/Progress/ProgressWeakSpotActions.swift` | **new** 67 | `feat(F07): forward an add-to-plan intent only when the subject is real` |
| 4 | `Features/Progress/ProgressMakeQuizSheet.swift` | **new** 41 | `feat(F07): open F05's generator seeded with the material F07 chose` |
| 5 | `Core/Progress/AddToPlanIntent.swift` | +8 −0 | `refactor(F07): make the add-to-plan intent identifiable for sheet presentation` |
| 6 | `Features/Progress/ProgressSubjectDetailView.swift` | +12 −0 | `feat(F07): add the make-quiz hook to the subject detail screen` |
| 7 | `Features/Progress/ProgressAchievementsView.swift` | +25 −5 | `feat(F07): give the empty badge grid a sentence to show` |
| 8 | `Features/Progress/ProgressDashboardView.swift` | +179 −7 | `feat(F07): wire the weak-spot controls and mount the badge grid` |
| 9 | `StudyForgeTests/ProgressMakeQuizPresenterTests.swift` | **new** 175 | `test(F07): cover the make-quiz consumer's seven decisions` |
| 10 | `Core/Planning/StudyPlanReminderReconciling.swift` | **new** 46 | `feat(F06): name the reminder lifecycle capability the shell can call` |
| 11 | `Core/Planning/ReminderSyncingStudyPlanStore.swift` | +12 −0 | `refactor(F06): conform the reminder decorator to the lifecycle capability` |

Commits 10–11 are F06 files that F07's wiring needs; they belong on the F07 branch because the shell that calls
them is wired here.

## 2. F07 — harness, untracked today (4 files)

**`tools/tests/` is untracked on every worktree.** It is the only executable evidence in the delivery and it has
never been committed, so a fresh clone cannot run it. That is a real gap, not a formatting choice.

| # | File | Lines | Proposed message |
|---|---|---|---|
| 12 | `tools/tests/f07/ModelStubs.swift` | +19 −0 | `test(F07): stand in the material store the make-quiz consumer reads` |
| 13 | `tools/tests/f07/F07Checks.swift` | +173 −0 | `test(F07): pin route forwarding, store failure and duplicate presentation` |
| 14 | `tools/tests/f07/run.sh` | +19 −0 | `test(F07): compile the make-quiz sources in the progress harness` |
| 15 | `tools/tests/f07/typecheck.sh` | +8 −0 | `test(F07): type-check the make-quiz and add-to-plan sources` |
| — | `tools/tests/f06/*` (4 files) | — | committed with the F06 package, not here |

## 3. F07 — documentation (3 files)

| # | File | Δ | Proposed message |
|---|---|---|---|
| 16 | `research/testing/F07-OWNER-READY-PATCH-2026-12-04.md` | **new** 484 | `docs(F07): prepare the owner-side wiring patch and the 20-key inventory` |
| 17 | `research/testing/sprint-1-report-tasbeeh.md` | +170 −41 | `docs(F07): add clone, build and launch instructions and correct the published references` |
| 18 | `research/testing/lecturer-demo-guide-tasbeeh.md` | +75 −18 | `docs(F07): add the reproduction section and correct the executed counts` |

## 4. F06 — `feat/F06-calendar-month-view` (3 files, separate approval)

Base: `3a7c1561` (local merge commit — the branch cannot advance without it).

| # | File | Δ | Proposed message |
|---|---|---|---|
| 1 | `Core/Planning/AddStudyTimePreselection.swift` | **new** 47 | `feat(F06): resolve the add-time sheet's subject under the plan's spelling` |
| 2 | `Features/StudyPlan/StudyPlanAddTimeView.swift` | +18 −4 | `feat(F06): open add study time on the subject F07 asked for` |
| 3 | `research/testing/F06-tasbeeh.md` | +150 −0 | `docs(F06): record the two integration merges and the resolution they carried` |

---

## 5. Reproducing every diff

Nothing here is summarised from memory: each row is one command away.

```bash
cd ../ILP-F07          # or ../ILP-F06-Month for section 4

# the whole working tree, tracked changes only
git diff

# one file, complete
git diff -- ios/StudyForge/StudyForge/Features/Progress/ProgressDashboardView.swift

# a new file's full content
git diff --no-index /dev/null ios/StudyForge/StudyForge/Core/Progress/ProgressMakeQuizPresenter.swift

# what is untracked, with line counts
git ls-files --others --exclude-standard | xargs wc -l

# the two merge commits that already exist
git log -1 --format='%H %an <%ae>%n%s' 196d347c
git log --oneline --graph -4 196d347c
```

## 6. What was deliberately kept out of the commits

| Kept out | Why |
|---|---|
| `research/reviews/F06-wizard-develop-resolution-2026-12-04/StudyPlanWizardViewModel.resolved.swift` | A resolved copy of a tracked source. Committing it would create two files claiming to be the wizard's implementation — exactly the duplicate resolved Swift evidence the instruction forbids. It stays untracked; the resolution lives in the production path and is explained in `F06-tasbeeh.md` §39. |
| The two F06 regression suites modified in `ILP-F06-Avail` | Untouched by either merge; carrying them inside a merge commit would have hidden unrelated work in it. |
| Any `.xcodeproj` change | None needed: the project uses `PBXFileSystemSynchronizedRootGroup`, so every new file under `StudyForge/` and `StudyForgeTests/` is compiled automatically. Verified, not assumed. |
| `f06-*.png` / `ach.png` / `a_*.png` etc. in the main worktree | Untracked scratch screenshots from an earlier session; not mine to commit and not evidence of anything. |

## 7. Verified state of both F06 branches

```console
$ git merge-tree --write-tree feat/F06-availability-grid    origin/develop   → exit 0
$ git merge-tree --write-tree feat/F06-calendar-month-view  origin/develop   → exit 0
$ git merge-base --is-ancestor origin/develop <each branch>                  → exit 0 (contained)
```

`origin/develop` = `1bab7f41`. Both F06 branches are conflict-free against it and already contain it, so a pull
request from either would merge cleanly today.

## 8. Ordering, if these are approved one at a time

1. **§2 harness first.** It is evidence, and it is the only part that changes no app behaviour. Committing it
   turns "99 assertions passed here once" into "any clone can reproduce 99 assertions".
2. **§1 items 1–4** (new Core files) before item 8 (`ProgressDashboardView`), because the dashboard references
   every one of them; committing item 8 first would leave a commit that does not compile.
3. **§3 documentation last**, so the numbers in it are already true when it lands.
4. **§4 separately.** It is the F06 branch, it sits on a local-only merge commit, and its own log entry (§39)
   describes merges the owner has not pushed yet — so it should follow whatever happens to those merges.

