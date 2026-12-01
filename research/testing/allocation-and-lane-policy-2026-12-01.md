# Allocation audit, documentation and lane-policy evidence — 1 December 2026

**Author of the work recorded here:** M3 Tasbeeh Saeed (`202305409`) · GitHub **`Tasbeeh37`**
**Cline's role:** drafting and file editing, directed and reviewed by M3. Stated so the record is not overstated.
**What this file is not:** it is not a duplicate of the sprint contribution logs, and it does not restate any
feature requirement. It records *this* workstream's evidence with its own SHAs, dates and results.

---

## 1. What was actually done

| # | Workstream | Outcome |
|---|---|---|
| 1 | **Allocation audit** | Read-only preflight of repo, worktrees, branches, PRs, issues, authorship. Established that `feat/ios-native-polish` held **901 commits** the `develop` baseline did not, and that **three different allocations** existed in the repo at once |
| 2 | **Historical contribution audit** | Measured authorship per feature with `git log --all -- <path>` across all 17 features, mailmap-resolved — the basis of every preservation claim |
| 3 | **Documentation correction** | 27 commits + 15 uncommitted corrections (see §3) |
| 4 | **Lane-policy implementation** | `tools/check-lane.sh` realigned to the allocation; **PR #173** |
| 5 | **F16 self-carve defect** | Found pre-existing on both branches; fixed; regression-proven |
| 6 | **Verification** | **153** local fixture assertions + CI on two distinct runs |

## 2. Findings that changed decisions

| Finding | Evidence |
|---|---|
| `develop` and `feat/ios-native-polish` enforced **different** lane policies | `develop` 553 lines (no `PROJECT_WIDE`), polish 597 lines — compared before editing |
| **No GitHub issues, milestones or projects exist** | `gh issue list --state all` → `[]`; `gh api …/milestones` → `[]`; `gh project list` → empty |
| **PR #135 is MERGED** (F03), not awaiting review | live API `state: MERGED`, `merged_at: 2026-10-28T15:11:44Z` |
| **PR #154 is F06 session reminders, not F13** | live API `head=feat/F06-session-reminders` |
| **F17 has no PR** — branch only | `gh pr list --head feat/F17-recall-space` → none |
| **M5 was blocked by her own carve-out** | `Features/Groups/Moderation/` in both `CARVE_OUTS` and her `DIRS` |
| Three-page submission README is a **PDF not in this repo** | `git ls-files` — no such file; the Markdown bundle guide is a different artefact |

## 3. Commits and pull requests

| Item | Reference |
|---|---|
| Allocation documentation | **27 commits**, base `40fd59d3` → **`8c2ca304`**, +1,050/−189 across 27 `docs/` files, all authored `Tasbeeh Saeed <202305409@student.polytechnic.bh>` |
| Lane-policy commit | **`aa8beddd21aa96f3507aee2691a616e42484fb64`** — `tools/check-lane.sh`, **+100/−15** |
| Lane-policy PR | **[#173](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/173)** — `chore/lane-1dec-allocation` → `develop` |
| Correction commits | **15 uncommitted** documentation corrections, +67/−28 — awaiting commit approval |

## 4. Verification — local fixtures and CI are **separate** mechanisms

### 4.1 Local fixture tests — **not CI**

Run against throwaway `git init` repositories in `%TEMP%` (`lanetest`, `lanetest2`) mirroring the branch tree.
**They prove the script's logic; they say nothing about GitHub.**

| Round | Assertions | Passed |
|---|---|---|
| Implementation | 126 | **126** |
| Final verification | 27 | **27** |
| **Cumulative** | **153** | **153** |

Included: M1 17/17 and M3 17/17 feature paths, M2 17, M4 5, M5 16, carve regression 23, negatives 21,
protected branches 10, shared/research 8, branch patterns 14, post-integration 4.

**Disclosed failures during the work:** 4 were **test-harness contamination** (an untracked file `git checkout`
could not remove) — harness fixed, re-ran green; 1 was a **real defect** (the F16 self-carve) — fixed and
re-proven. Both are stated rather than smoothed over.

### 4.2 GitHub CI — **actual runs**

| Run | Event | Result |
|---|---|---|
| **46625437624** | `push` | **success** — iOS build and test ✅ · Repo checks ✅ · `lane OK for owner` |
| **46627796987** | `pull_request` | **success** — same two jobs ✅ |

**5/5 PR checks passed.** `bash -n` PASS · `check-tokens` PASS.

## 5. Technical explanation for demonstration

**The defect, in one sentence:** the lane guard is directory-based, and a newly assigned feature appeared for its
new owner only under `NEW=` — which admits files that *do not exist yet* — so **every existing file of a reassigned
feature was unreachable for the person now responsible for it.**

**The fix, in three parts:** (a) grant the directories (`DIRS`) rather than rely on `NEW`; (b) name existing test
files explicitly (`TOUCH`), because a suite is a file that already exists; (c) filter a member's **own** carve-out
entries out of the carve list, so a carve aimed at other members cannot block its owner.

**Why the last one mattered:** M5's F16 screens were listed in `CARVE_OUTS` *because they are hers*, and she was
refused them by that very list. The corrected list drops only entries that are also the member's own `DIRS`
entry — so **M4 is still blocked from F16**, and **M2 is still blocked from F07's `CohortSnapshot.swift`**.

## 6. Authorship discipline

**Not claimed by M3:** any commit, frame, test log or sprint entry authored by Saleh (1,822 commits),
Mohammed (649), Fatema (25) or Shahad (23). **`.mailmap` was never altered.** No frame was renamed.
**No hours, test executions or contributions are invented** — every number above is either a `git` count or a
recorded run ID.
