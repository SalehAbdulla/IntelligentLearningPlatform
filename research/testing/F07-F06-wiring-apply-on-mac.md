# Applying the Add-to-Plan and Reminder-Lifecycle patches on the Mac

Base tree: `86895cf5a03354493dbd5c30f176157f9d1fb752` (the verified cumulative integration).

## Apply, in this order

```bash
git apply --check research/testing/F07-F06-add-to-plan.patch && git apply research/testing/F07-F06-add-to-plan.patch
git apply --check research/testing/F07-F06-reminder-lifecycle.patch && git apply research/testing/F07-F06-reminder-lifecycle.patch
```

Expected: two new files (`App/AddToPlanHandoff.swift`, `App/ReminderLifecycle.swift`) and two edits
(`App/SignedInShellView.swift`, `App/RootView.swift`). No other path is touched.

Revert either: `git apply -R research/testing/F07-F06-add-to-plan.patch` (same for the other).

## If the build fails, look here first

| Symptom | Likely line |
|---|---|
| `cannot find 'AddToPlanIntent'` / `onAddToPlan` | `SignedInShellView.swift` — the Progress tab hunk |
| `.sheet(item:)` needs `Identifiable` | `AddToPlanIntent` already has `var id: String` |
| `StudyPlanViewModel(store:)` / `load()` missing | `Features/StudyPlan/StudyPlanViewModel.swift:21`, `:485` |
| `preselectedSubject` unresolved | `Features/StudyPlan/StudyPlanAddTimeView.swift:48` |
| `ReminderReconciling` cast fails at runtime | the reconciler is only present when the container installs `ReminderSyncingStudyPlanStore`; check `AppContainer.studyPlans` |
| `container.ai` | `AppContainer.swift:138` — there is **no** `aiRouter` |

## Lane status of every touched file (deployed `origin/develop` rules)

| File | Status |
|---|---|
| `App/SignedInShellView.swift` | **RESTRICTED** — in no M3 lane |
| `App/RootView.swift` | **RESTRICTED** — in no M3 lane |
| `App/AddToPlanHandoff.swift` (new) | **RESTRICTED** — no `NEW=` entry for M3 |
| `App/ReminderLifecycle.swift` (new) | **RESTRICTED** — same |
| `App/AppContainer.swift` | SHARED — **not modified by either patch** |

So both patches stay **local and uncommitted** until the owner applies them.

## What is and is NOT verified

Verified: `git apply --cached --check` passes for each patch individually and cumulatively against the base
tree (exit 0), in an isolated temporary index; every symbol the patches use exists in that tree at the line
quoted above.

**Not verified:** no Swift typecheck of the patched tree was run on Windows, no iOS build has ever executed,
and nothing has run on a simulator. SwiftUI view files cannot be typechecked here. Apply-ability and symbol
presence do **not** prove iOS compilation or runtime correctness.

Scoped limitation: the patches wire `sceneBecameActive` only. `permissionChanged` and `preferencesChanged`
have **no call site in the app today**, so they are not dispatched; the reconciler re-reads preferences on
every reconcile, so the next activation still corrects stale state.

---

# Running it: two options

## Option 1 — each feature branch separately (no integration, no wiring)

```bash
git checkout -b feat/F07-progress-completion origin/feat/F07-progress-completion   # 745c0012
# …capture group 1 rows that are not INTEGRATED…
git checkout -b feat/F06-calendar-month-view origin/feat/F06-calendar-month-view   # b2f6d411
# …group 2…
git checkout -b feat/F06-availability-grid origin/feat/F06-availability-grid       # 18e83378
# …group 3…
```
Each switch needs a rebuild. **F07-08 (Add to plan) cannot be captured this way**, and F07-07 needs F05's
generator from `develop`.

## Option 2 — integrated local checkout (recommended for the full demo)

```bash
git switch -c local/integration-2026-12-05 1bab7f4135a7c23723e42226baa90f4929432968
git merge --no-ff 18e83378f215c9a76c6dcdd1cd0254e4c988d55c   # availability
git merge --no-ff b2f6d411a41d6577989120bc9b0855c265b6ab0b   # calendar
git merge --no-ff 85fe828d8069fa9374d6c1fb3958f227b183db52   # reconciliation
git merge --no-ff 0743dfab08dc91501b595e502ab24de73bc68e96   # session reminders (granular)
git merge --no-ff 745c0012c4e190662042668ea68e44da0afde88d   # F07 progress
```

**Conflict resolution — blob-based, NOT `git checkout <sha> -- path`.** The store file exists on both sides,
so write the approved blob explicitly and stage it:

```bash
F=ios/StudyForge/StudyForge/Core/Planning/ReminderSyncingStudyPlanStore.swift
git cat-file blob d1fb3be5ac7b2801a6bbbf3cb15e7c40606d6dc7 > "$F"
git add "$F"
git merge --continue
```
Verify before continuing: `grep -c 'extension ReminderSyncingStudyPlanStore: StudyPlanChangeForwarding' "$F"`
must print **1**, and `grep -c '<<<<<<<' "$F"` must print **0**.

Then apply the two patches in order (see the top of this file). The resulting build is the only one in which
**F07-08 (Add to plan)** can be captured.

## What Option 2 still cannot prove

`permissionChanged` and `preferencesChanged` are never dispatched (no call site exists), so reminder
reconciliation only runs on scene activation. Sign-out/account-switching is **not** handled by the current
patch: `ReminderLifecycle` keeps the coordinator it built from the first container, so if the app swaps
containers across accounts the coordinator would still point at the previous user's store. Do not demo
account switching as wired.

