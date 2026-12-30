# F06 — Implementation Report: Wizard Clock Consistency (30 November 2026)

**Author:** Tasbeeh Saeed · `202305409` · M3 · GitHub `Tasbeeh37`
**Branch:** `feat/F06-wizard-clock-consistency` · **Base:** `develop` @ `4a7ab1b31c2bf67f181890d9968e40afe1a89c5a`

## 1. Objective

Bring the two remaining wall-clock reads in `StudyPlanWizardViewModel` onto the injected `now` dependency, and
give one generation a single clock snapshot so the deadline it validates and the schedule it builds are judged
against the same instant. Follow-up work on **PR #130** (exam dates) and **PR #151** (`F06 Task 01`); no new
feature, no new task identifier.

## 2. Isolated transfer

| Step | Method |
|---|---|
| Source | the reviewed working-tree changes in the separate integration worktree |
| Extraction | `git diff -- <the two Swift paths>` → a **path-scoped patch**, two files only |
| Destination | this branch, created from the approved base SHA in an existing approved worktree |
| Application | `git apply --check` (**exit 0**) then `git apply` (**exit 0**) |
| Integrity | both transferred files compare **byte-identical** to the reviewed sources |

No stash, force-checkout, reset, blanket staging, branch deletion, clone or new worktree was used. The
integration worktree and its 901 commits were not modified.

## 3. Files on this branch

| File | Change |
|---|---|
| `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardViewModel.swift` | +39 / −9 |
| `ios/StudyForge/StudyForgeTests/StudyPlanWizardViewModelTests.swift` | +231 / −0 (a new suite, 7 cases; no existing assertion altered) |
| `docs/F06-CLOCK-CONSISTENCY-EVIDENCE-2026-11-30.md` | new, 279 lines — the authoritative record |
| `docs/evidence/F06-wizard-clock-consistency/**` | this evidence set |

## 4. Verification performed here

| Check | Exit | Output |
|---|---|---|
| `git apply --check` on the path-scoped patch | 0 | the patch applies to the base cleanly |
| Byte comparison of both transferred files | 0 | identical |
| `python tools/check-strings.py` | 0 | `ALL CHECKS PASSED (920 keys x 2 languages)` |
| `bash tools/check-tokens.sh` | 0 | `OK — 21 colour tokens agree` |
| `git diff --check` | 0 | no whitespace or conflict-marker problems |
| `python tools/verify-docs.py` | 0 | `VERDICT: ALL CHECKS PASSED` |

The localisation and token counts are lower than on the integration branch (920 and 21 here versus 960 and 25
there) because this branch is based on `develop`, which carries fewer keys and tokens. That is a smaller base,
not a regression.

## 5. Not performed

| Item | Status |
|---|---|
| Swift compilation (`xcodebuild build`) | **NOT RUN** — no Xcode toolchain on the development machine |
| Swift tests (`xcodebuild test`) | **NOT RUN** |
| Simulator, device, VoiceOver, RTL, light-mode checks | **NOT PERFORMED** |

Every predicted test outcome in the documentation is labelled **EXPECTED**. No test result is claimed.

## 6. Preservation

| Item | State |
|---|---|
| Integration branch and its 901 commits | untouched; nothing imported into this branch |
| Three shared-document edits on that branch | preserved **unpublished**; their substance is recorded in `docs/F06-CLOCK-CONSISTENCY-EVIDENCE-2026-11-30.md` §6, and the substitution is declared in its §1 |
| Historical authorship | unchanged; no commit rewritten or reattributed |
| `develop`, `main` | never committed to, pushed to or merged into |

## 7. Limitations carried forward

1. No execution evidence exists for this change; the first real evidence will be the CI run on this branch.
2. `StudyPlan.createdAt`/`updatedAt` still read the wall clock — out of scope, recorded, and deliberately not
   compared by the tests.
3. The same `.now` pattern in `StudyPlanViewModel` is not corrected here.
4. The GitHub ↔ university-email association is **NOT VERIFIED** (the API scope available to the tooling is
   insufficient).
