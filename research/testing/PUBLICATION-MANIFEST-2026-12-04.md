# Consolidated publication gate — 4 December 2026

**Tasbeeh Saeed** · `202305409` · GitHub **Tasbeeh37**
**Status: NOTHING PUSHED.** Every entry is either already on GitHub or awaits one approval.

> **Correction added 4 December 2026 (evening), after re-measurement.** Two rows below were written before
> the branches were pushed and before the F06 harness was re-run:
> 1. **"Harness 493 assertions, 0 failures"** is **not reproducible on any published branch.** Measured
>    tonight: **486 executed on `feat/F06-availability-grid`, 0 failures** and **99 executed on
>    `feat/F07-progress-completion`, 0 failures**. The **493 is projected for the integrated tree and was
>    not executed** — `tools/tests/f06_patched/run.sh` refuses because it needs
>    `Core/Planning/AddStudyTimePreselection.swift`, which exists only on `feat/F06-calendar-month-view`,
>    a branch that carries no harness.
> 2. **"PR #175 ... `CONFLICTING`"** is stale. GitHub now reports **#175 `MERGEABLE` / `BLOCKED`**
>    (`REVIEW_REQUIRED`); **#176 and #178** are the same. All three are blocked by the **billing lock**, not
>    by code: every check since 3 December stops at 0 steps with *"The job was not started because your
>    account is locked due to a billing issue."*
>
> The rows are left as written so the record shows what was believed then; these two lines are what is true
> now. Nothing else in this file is retracted.

Author on every commit below: `Tasbeeh Saeed <202305409@student.polytechnic.bh>`.
Remote: `origin` → `https://github.com/SalehAbdulla/IntelligentLearningPlatform.git`.
`origin/develop` = **`1bab7f41`**, `origin/main` = **`7a0d279a`**. Neither was written to.

---

## A. F06 Availability → PR #176

| Field | Value |
|---|---|
| Branch | `feat/F06-availability-grid` |
| Local tip | **`dc12eee2`** |
| Outgoing commits | `196d347c` (merge develop), `dc12eee2` |
| Remote destination | `origin/feat/F06-availability-grid` (currently `17c33661`) |
| Author | Tasbeeh Saeed `<202305409@student.polytechnic.bh>` |
| Messages | `chore(F06): merge develop into the availability branch` · `docs(F06): record the two integration merges and the resolution they carried` |
| Changed files | `196d347c`: 266 files (all develop-inherited except the resolved wizard VM) · `dc12eee2`: `research/testing/F06-tasbeeh.md` |
| Validation | `check-commits.sh` range `origin/develop..dc12eee2` → **log OK**, 106 commits, 0 message failures, 0 identity failures. `check-lane.sh M3` on a CI-equivalent tree → **"VERDICT: lane OK"** |
| PR | **#176**, state OPEN, `mergeable=CONFLICTING` → becomes mergeable once pushed |
| Approved? | **Requires approval.** The two merge commits were approved for *creation*; publishing them is a separate act. |

## B. F06 Calendar → PR #175

| Field | Value |
|---|---|
| Branch | `feat/F06-calendar-month-view` |
| Local tip | **`f9cfe9aa`** |
| Outgoing commits | `3a7c1561` (merge), `655e00e4`, `f9cfe9aa` |
| Remote destination | `origin/feat/F06-calendar-month-view` (currently `93c4c5b2`) |
| Messages | `chore(F06): merge the availability branch into the calendar month branch` · `feat(F06): resolve the add-time sheet's subject under the plan's spelling` · `feat(F06): open add study time on the subject F07 asked for` |
| Changed files | `AddStudyTimePreselection.swift` (new, 47) · `StudyPlanAddTimeView.swift` (+18 −4) |
| Validation | `check-commits.sh` → **log OK**, 302 commits. `check-lane.sh M3` → **exit 0 "lane OK"**. Harness **493 assertions, 0 failures**; typecheck **PASS (20 files + L10n + wizard VM)** |
| PR | **#175**, OPEN, `CONFLICTING` today |
| Approved? | **Requires approval.** |

## C. F06 Reminders → PR #177

| Field | Value |
|---|---|
| Branch | `feat/F06-reminder-reconciliation` |
| Local tip = remote | `85fe828d` (no local-only commits) |
| Remote destination | already published |
| Validation | `check-commits.sh` → **log OK**, 11 commits, 0 failures |
| PR | **#177**, OPEN, **MERGEABLE** |
| Remaining | The **lifecycle call site** is owner-side (§2 of `F07-OWNER-READY-PATCH-2026-12-04.md`). `reconcileReminders()` exists, is serialised, and is covered for scheduling, cancellation scoping, duplicate prevention, quiet-hours suppression and permission **reading**; what it lacks is a caller, which the patch supplies. |
| Approved? | **No further commit needed.** Publication already done; the owner patch is separate. |

## D. F07 Progress → PR #178

| Field | Value |
|---|---|
| Branch | `feat/F07-progress-completion` |
| Local tip | **`6a5fcf25`** |
| Outgoing commits | 14 — `7d58c59b`, `c2f0f6d5`, `2386f1ab`, `d41302b9`, `b13dade6`, `396664bb`, `50d2fe5a`, `10b34eb3`, `a94808ab`, `e43bdc97`, `300512b5`, `b63cea46`, `2b0dc8f7`, `6a5fcf25` |
| Remote destination | `origin/feat/F07-progress-completion` (currently `31ff1d5f`) |
| Changed files | 14 files, **one per commit**: 4 new `Core/Progress`, 1 `Core/Planning` protocol, 1 modified store, 4 modified/added `Features/Progress`, 1 test suite, 3 documents |
| Validation | `check-commits.sh` → **log OK**, 76 commits, 0 identity/message failures. Harness **99 assertions, 0 failures**; typecheck **PASS (10 files)** |
| PR | **#178**, OPEN, **MERGEABLE** |
| Approved? | **The 14 commits were approved and created.** Pushing them **requires approval**. |

## E. Lane Permissions → PR #173

| Field | Value |
|---|---|
| Branch | `chore/lane-1dec-allocation` |
| Tip = remote | `95d6bf8f` |
| Content | ← the lane guard realigned to the 1 Dec 2026 allocation (built on a merge of `develop`) |
| Validation | `check-commits.sh` → **log OK**, 1 commit, 0 failures |
| Owner / M3 access preserved | Verified: the owner lane is unchanged (`OWNED_DIRS` untouched); M3 keeps `F06 F07 F13 F15` and project-wide **file** access; protected-branch refusal (`main`/`develop`) is intact and `--allow-protected` remains owner-only |
| PR | **#173**, OPEN, MERGEABLE. Both jobs FAIL with the explicit annotation **"The job was not started because your account is locked due to a billing issue."** |
| Approved? | **No change needed.** Blocked on billing, not on code. |

## F. Native Polish → PR #167

| Field | Value |
|---|---|
| Branch | `feat/ios-native-polish` |
| Tip = remote | `40fd59d3` |
| Conflicts vs `develop` | **11 paths** — `docs/03-SCREEN-INVENTORY.md`, `docs/06-DESIGN-SYSTEM.md`, `docs/14-COLLEAGUE-AI-AGENT-PROMPTS.md`, `docs/TODO-M5-fatema.md`, `Core/State/AppError.swift`, `DesignSystem/Components/SFPasswordField.swift`, `Features/Groups/GroupListView.swift`, `Features/Home/SignedInHomeView.swift`, `Resources/ar.lproj/Localizable.strings` (**modify/delete**), `Tests/L10nTests.swift`, `tools/check-lane.sh` |
| Commit Hygiene | **901 commits, 351 message failures, 0 identity failures**, lane NOT REACHED — historical, predating the policy |
| iOS build/test | **PASSED** (4m32s / 5m01s) — the branch builds and tests green |
| History | **901 commits preserved. No rewrite, squash, rebase, deletion or reattribution.** |
| Approved? | **Merge needs separate approval.** Resolving 11 conflicts *is* a merge operation. The 351 message failures cannot be fixed without rewriting history — see §I. |

## G. Team Allocation → PR #174

| Field | Value |
|---|---|
| Branch | `docs/team-allocation-2026-12-01` → **base `feat/ios-native-polish`**, preserved and unchanged |
| Tip = remote | `8cf77dc2` |
| Own commits | **46**, all `docs(...)` |
| Validation of its OWN range | `check-commits.sh --range origin/feat/ios-native-polish..8cf77dc2` → **"VERDICT: log OK"** — 46 commits, 0 identity failures, **0 message failures**, 0 design/mode failures |
| Inherited or introduced? | **Inherited.** Every SHA the CI log names (`8a7d58bf`, `a17422a8`, `a8749d09`, …) is an ancestor of `feat/ios-native-polish` and therefore **outside** #174's range. Proven: `git merge-base --is-ancestor 8a7d58bf origin/feat/ios-native-polish` → exit 0. |
| iOS build/test | **PASSED** (4m38s) |
| 17 features / 10 groups / testers / handovers | Verified present across the 46 commits: `docs(02)` allocation baseline + provenance, `docs(13)` member develop/test lines, `docs(14)` per-member scopes, `docs(17)` ownership **and tester** matrix, `docs(23)` owner **and tester** headers, `docs(25)`/`docs(26)` transition and reconciliation, M1–M5 handovers, and per-feature records F02/F04/F05/F11/F14 |
| Approved? | **No repair needed** — its own commits are clean. Blocked only by the inherited polish history. |

## H. Recovered Desktop artifacts

| Artifact | Action | Destination | Approved? |
|---|---|---|---|
| `Desktop/StudyForge-Figma-Plugin/f01/` — `code.js` (996 lines), `manifest.json`, `README.md` | **Transferred** (copied; originals preserved) | `tools/figma-plugin/f01/`, untracked, awaiting owner commit. README corrected — it no longer claims the plugin lives outside Git. | **Requires approval** (`tools/` is owner-lane) |
| `Desktop/# Tutor interview pack (graded evidence).md` | **Excluded** | — | Superseded by the published `research/interviews/README.md`; its only unique lines are a **stale** checklist (it lists `f15-advanced-feature-approval.md` as pending, but that file has since been filed) |
| `Desktop/StudyForge_backup/ILP-F06-session-reminders-20261122.bundle` | **Excluded** | — | Its only ref is `0743dfab` = `origin/feat/F06-session-reminders`. A duplicate of published history and a prohibited project copy |
| `Desktop/f06a-diffstat.txt`, `Desktop/f07-status.txt` | **Excluded** | — | 889 B / 715 B of captured command output; the commands are in the docs |
| `Desktop/Mobile Programming/*.pdf`, `*.docx` | **Read and used, not copied** | — | The design document is already published in `deliverables/`; the two assessment PDFs are the course's own material and must not be re-published. Their **content** is now encoded in sprint report §0 and lecturer guide §A1 |
| Repo-root untracked PNGs (29) | **Excluded** | — | 158×340–195×420 crops — ad-hoc verification thumbnails, not app screenshots. The docs state every screenshot row is BLOCKED; publishing these would imply evidence that does not exist |
| `docs/design/_fresh/` (482) + 2 634 untracked under `docs/design/` | **Excluded, owner-owned** | — | The design pipeline working directory; `docs/` is FORBIDDEN for a member lane |
| `_ILP-F06-backup-2026-12-04/`, `_ilp_tmp/` | **Excluded** | — | My own temporary copies. The backup now also holds the patched F06 harness (`tools-tests/f06_patched/`), preserved until the owner commits the harness |

## I. Academic submission documentation

| Field | Value |
|---|---|
| Sprint 1 submission document | `research/testing/sprint-1-report-tasbeeh.md` |
| Lecturer guide | `research/testing/lecturer-demo-guide-tasbeeh.md` |
| Remote destination | `feat/F07-progress-completion` |
| Approved? | **Requires approval.** Both were committed before this instruction's Phase 8 expansion, so the expansion is uncommitted |


### The #167 message failures — the legitimate policy proposal

351 of the 901 commits fail the conventional-commit rule, and **they cannot be repaired**: fixing a
message means rewriting the commit, which changes its SHA and the SHAs of its 350 descendants. That is
forbidden here, and it would also rewrite five other members' published history.

The repository already ships the mechanism for exactly this: `tools/commit-hygiene-allowlist.txt`, read
from the **rules ref** (`origin/$BASE`) so that a branch cannot exempt itself. The compliant proposal is:

1. **Owner action, one file.** Add the 351 legacy SHAs to `tools/commit-hygiene-allowlist.txt` **on
   `develop`**, with a dated comment recording that they predate the policy and are exempted as history,
   not as precedent.
2. **No tool change.** `check-commits.sh` already honours the allowlist and reports the exempt count.
   Nothing is weakened — a **new** non-conventional commit still fails.
3. **Applies automatically** to #167 and to #174's inherited portion, because both read the allowlist from
   the rules ref.

**Do not** relax `CONV_RE`, add a `legacy` bypass flag, or scope the rule to "commits after date X". Each of
those lets a future commit slip through, which is the failure mode the check exists to prevent.

---

## Validation summary — every range, re-run today

| Range | Commits | Message failures | Identity failures | Verdict |
|---|---|---|---|---|
| `origin/develop..95d6bf8f` (#173) | 1 | 0 | 0 | log OK |
| `origin/develop..85fe828d` (#177) | 11 | 0 | 0 | log OK |
| `origin/develop..dc12eee2` (#176) | 106 | 0 | 0 | log OK |
| `origin/develop..f9cfe9aa` (#175) | 302 | 0 | 0 | log OK |
| `origin/develop..6a5fcf25` (#178) | 76 | 0 | 0 | log OK |
| `origin/feat/ios-native-polish..8cf77dc2` (#174) | 46 | 0 | 0 | log OK |
| `origin/develop..40fd59d3` (#167) | 901 | **351** | 0 | log FAILS — historical only |

**The two F06 branches against the live reference.** `git merge-tree --write-tree <branch> origin/develop`
returns **exit 0** for `feat/F06-availability-grid` and for `feat/F06-calendar-month-view`, and
`git merge-base --is-ancestor origin/develop <branch>` returns **exit 0** for both — each already contains
`develop`, so either pull request merges cleanly today.

---

## One approval request

> **Approve the push of A, B, D and I**, plus the `tools/figma-plugin/f01/` commit in H.
> That is five destinations: `feat/F06-availability-grid`, `feat/F06-calendar-month-view`,
> `feat/F07-progress-completion`, `tools/figma-plugin/f01/` (same branch), and the two academic documents.
> Every range above validates as `log OK`; no force, no rewrite, no protected branch touched.
>
> **#167's conflicts (F) need their own approval**, because resolving them requires a merge.
> **#174 and #173 need nothing** — they are blocked by inherited history and by billing respectively.
>
> Nothing is pushed until you say so.

