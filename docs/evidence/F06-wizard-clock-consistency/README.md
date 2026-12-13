# F06 — Wizard Clock Consistency · Evidence Index

**Contributor:** Tasbeeh Saeed · academic ID `202305409` · team member **M3** · GitHub `Tasbeeh37`
**Work date:** 30 November 2026 · **Branch:** `feat/F06-wizard-clock-consistency`
**Base:** `develop` @ `4a7ab1b31c2bf67f181890d9968e40afe1a89c5a`
**Status:** implementation and evidence complete at source level; **Swift compilation and every test remain NOT RUN**.

This folder holds the audit trail for one scoped correction to F06. It contains **only** work produced for this
correction: no unrelated team changes, no other branch's history, no secrets and no absolute local paths.

## Contents

| File | What it is |
|---|---|
| [`implementation-report.md`](implementation-report.md) | Stage 1 report: the isolated transfer, the files created, and the verification performed |
| [`pre-commit-verification.md`](pre-commit-verification.md) | The 16-commit plan with exact statistics, the composition proof, and the publication inventory |
| `diffs/f06-code-only.patch` | The path-scoped patch containing **only** the two Swift files, as applied to the base |
| `diffs/f06-commit-diffs.txt` | The 16 incremental unified diffs, one per planned commit |
| `verification/composition-replay.txt` | Machine output proving the 16 diffs replay to the final files byte-for-byte |
| `verification/repository-checks.txt` | Localisation, token, whitespace and documentation-link check results |

The correction itself is described in `docs/F06-CLOCK-CONSISTENCY-EVIDENCE-2026-11-30.md`, which is the
authoritative record; this folder is its supporting material.

## Provenance

| Item | Value |
|---|---|
| Original task lineage | `feat/F06-exam-dates` · PR **#130** (merged 22 October 2026, `196bf0b4`) and `feat/F06-wizard-deadline-validation` · PR **#151** (`F06 Task 01`) |
| Nature of this work | a follow-up **correction** of existing functionality — no new feature, no new task identifier |
| Commits on this branch | 3 production fixes · 7 tests · 6 documentation commits · 7 evidence commits |

## Deliberately excluded

| Excluded item | Why |
|---|---|
| The full `feat/ios-native-polish` working-tree diff | it contains three shared-document edits and unrelated content; it is not this branch's work |
| `docs/handover/F06-STUDY-PLANNER.md`, `docs/TODO-M3-tasbeeh.md`, `research/sprints/sprint-3/tasbeeh-contribution.md` edits | they belong to documents that do not exist on this branch's base; publishing them here would duplicate or misattribute them. They remain preserved, unpublished, pending their own base decision |
| Scratch output, caches, temporary copies | not evidence |

## How to reproduce the verification

1. Confirm the branch base: `git rev-parse HEAD` before committing → `4a7ab1b3…`.
2. Apply `diffs/f06-code-only.patch` to a clean checkout of that base with `git apply --check`, then `git apply`.
3. The result must equal the two Swift files on this branch, byte for byte.
4. `verification/composition-replay.txt` records the same check for all 16 commit diffs.
