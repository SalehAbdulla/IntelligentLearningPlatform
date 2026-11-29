# M3 · Tasbeeh Saeed — historical attribution audit

> **What this is.** The evidence behind the identity reconciliation recorded in
> [`M3-Tasbeeh-contribution-ledger.csv`](M3-Tasbeeh-contribution-ledger.csv), kept in the repository so the
> reasoning survives the machine that produced it. **Snapshot:** `afd136570ff3e2eb4b39be645f7136c7bc5bb7ad` · **extracted:** 2026-11-26 ·
> **read-only audit — no history was rewritten.**

## 1. Population reconciliation

Counted over every commit reachable from the 52 published `origin/*` branches, deduplicated by full SHA,
excluding stash, Cline-checkpoint and local-only refs.

| Measure | Value |
|---|---|
| Commits reachable from published remote branches | 2 347 non-merge (2 527 incl. merges) |
| **Set A** — raw author name exactly `Tasbeeh Saeed` | **395** |
| **Set B** — raw author email exactly `202305409@student.polytechnic.bh` | **368** |
| A ∩ B | **368** |
| **Set C = A − B** | **27** |
| **Set D = B − A** | **0** |

Exact string comparison was used on raw `%an`/`%ae`, not regex matching alone. The previously used
commands reproduce the same figures (`--author='Tasbeeh Saeed' --remotes` → 395; `--author=<email>` → 368).
No additional historical identity exists: no commit carries the personal address, none uses the bare name
`Tasbeeh`, and **no commit pairs the correct email with a different name** (Set D = 0).

## 2. The historical incorrect email

All 27 carry **`202300549@student.polytechnic.bh`**. It is recorded as a **historical incorrect email**.
The **mechanism and cause of the incorrect address are unknown**: no repository document explains how it
arose, and this audit does not assert one.

It is *not* `202305049@…`, which an earlier draft of this audit named in error; that address appears in
**no** commit, and it is corrected here.

## 3. The existing `.mailmap` mapping, and a date discrepancy

`.mailmap` already aliases the address:

```
Tasbeeh Saeed <202305409@student.polytechnic.bh> <202300549@student.polytechnic.bh>
```

Verified consequences:

- raw `%ae` shows **two** addresses — 368 correct + 27 historical;
- mailmap-aware `%aE` shows **395** on the canonical address, and `git shortlog -sne` collapses all 395
  into **one** line, so the alias works as a display layer;
- it rewrites **no** commit and establishes **no** GitHub account attribution.

**Discrepancy, recorded without inventing a cause.** The `.mailmap` comment dates the identity correction
to **23 October 2026**, yet the 27 historical-email commits include work authored up to **6 November 2026**.
This audit therefore does **not** claim that all 27 predate the correction; both facts are reported as found.

## 4. The 27 commits

Each is a published, merged commit authored **and** committed by `Tasbeeh Saeed` under the historical email.

| # | SHA | Author date | Subject | Files | PR | GitHub author |
|---|---|---|---|---|---|---|
| 1 | `4ca72a6525824aaa90b3e3a577101a7e0ecfeddc` | 2026-10-18 | feat(F06): store per-course exam dates on the plan | `ios/StudyForge/StudyForge/Core/Planning/StudyPlan.swift` | 130 | null (unlinked) |
| 2 | `9472e06e06e9cf8880e6431710bf003c467745cb` | 2026-10-18 | feat(F06): never schedule a subject on or after its exam | `ios/StudyForge/StudyForge/Core/Planning/StudyPlanner.swift` | 130 | null (unlinked) |
| 3 | `e280843e5d22b25749dae96797ff63a936bf9a56` | 2026-10-18 | feat(F06): collect per-course exam dates in the wizard | `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardViewModel.swift` | 130 | null (unlinked) |
| 4 | `50335f660e8b668e14d5b8a352911a4a3aff2d4b` | 2026-10-18 | feat(F06): capture per-subject exam dates on the deadline step | `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardView.swift` | 130 | null (unlinked) |
| 5 | `5c16fcaec4fa8220e37f2d4fe2503763e3d89102` | 2026-10-18 | test(F06): prove the planner respects and reacts to exam dates | `ios/StudyForge/StudyForgeTests/StudyPlannerTests.swift` | 130 | null (unlinked) |
| 6 | `8a420e3c6640f00bf329ab864faef203810c501b` | 2026-10-18 | test(F06): cover exam-date storage and wizard capture | `ios/StudyForge/StudyForgeTests/ExamDateTests.swift` | 130 | null (unlinked) |
| 7 | `72e1f39fdf19511f5cd6eeadaf0f39cd67d9fec8` | 2026-10-18 | docs(F06): drop a stray doc line left above CourseExam | `ios/StudyForge/StudyForge/Core/Planning/StudyPlan.swift` | 130 | null (unlinked) |
| 8 | `50ae6ae416e799a69c254cd5acaacde486689406` | 2026-10-20 | docs(F06): remove stale exam-date TODO | `ios/StudyForge/StudyForge/Core/Planning/StudyPlan.swift` | 130 | null (unlinked) |
| 9 | `649a1c3e28e4fea148ca2bf77c5dbe024f6aff35` | 2026-10-20 | test(F06): cover exam-date changes and fix identity comparisons | `ios/StudyForge/StudyForgeTests/StudyPlannerTests.swift` | 130 | null (unlinked) |
| 10 | `1bc7d7b0ea92b26d5f00127f7d8c14af053bbe11` | 2026-10-22 | feat(F07): implement student home view | `ios/StudyForge/StudyForge/Features/Home/SignedInHomeView.swift` | 133 | null (unlinked) |
| 11 | `1200751c13ebe0a96319ccd548388fdae6ec8cb4` | 2026-10-22 | feat(F07): add student home view model | `ios/StudyForge/StudyForge/Features/Progress/StudentHomeViewModel.swift` | 133 | null (unlinked) |
| 12 | `da71d061a1b239851837b20bc2db16cf214e2532` | 2026-10-22 | test(F07): add student home view model tests | `ios/StudyForge/StudyForgeTests/StudentHomeViewModelTests.swift` | 133 | null (unlinked) |
| 13 | `0852bed423c5eb456fa8428bb81e2c60a89612a6` | 2026-10-28 | test(F13): pin the AI daily budget reset to the clock, not the last request | `ios/StudyForge/StudyForgeTests/AICostGovernorResetTests.swift` | 147;164;165;166;167 | null (unlinked) |
| 14 | `d359640f7c01546c101a2ba0b796c284c8fb5c79` | 2026-11-05 | fix(F06): reject past study plan deadlines | `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardViewModel.swift` | 151;164;165;166;167 | null (unlinked) |
| 15 | `254ec86b6257318dbae9447cadb298b0dada089c` | 2026-11-05 | fix(F06): restrict deadline date picker | `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardView.swift` | 151;164;165;166;167 | null (unlinked) |
| 16 | `f5f342f52863aca927eaa225d5a538cc4a304779` | 2026-11-05 | test(F06): cover deadline validation | `ios/StudyForge/StudyForgeTests/StudyPlanWizardValidationTests.swift` | 151;164;165;166;167 | null (unlinked) |
| 17 | `634187308c7742fdc60a8bb60d045b25da0085b9` | 2026-11-05 | feat(F06): add blocked study days to the plan input | `ios/StudyForge/StudyForge/Core/Planning/StudyPlan.swift` | 152;164;165;166;167 | null (unlinked) |
| 18 | `f675a012ffd7920c214139852ae386bec2d87df5` | 2026-11-05 | feat(F06): keep blocked weekdays out of the schedule | `ios/StudyForge/StudyForge/Core/Planning/StudyPlanner.swift` | 152;164;165;166;167 | null (unlinked) |
| 19 | `f7bb0e06e214e8bbaa41f53e239fbefd3f8a670b` | 2026-11-05 | feat(F06): validate blocked days in the plan wizard | `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardViewModel.swift` | 152;164;165;166;167 | null (unlinked) |
| 20 | `9c2d123c51d232103673320b64264f180586c318` | 2026-11-05 | feat(F06): show weekday chips on the availability step | `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanWizardView.swift` | 152;164;165;166;167 | null (unlinked) |
| 21 | `9d10010e5110c080a560e9c3af252c45f0b298d1` | 2026-11-05 | test(F06): cover blocked study days end to end | `ios/StudyForge/StudyForgeTests/StudyPlanAvailabilityTests.swift` | 152;164;165;166;167 | null (unlinked) |
| 22 | `e42652667bd63f39095419e0dcc473ab2a94c8b8` | 2026-11-05 | test(F06): correct weekly hours in exam horizon test | `ios/StudyForge/StudyForgeTests/StudyPlanAvailabilityTests.swift` | 152;164;165;166;167 | null (unlinked) |
| 23 | `dccc88f752c9be3b7e7bb02fef56902373f9c6c8` | 2026-11-06 | feat(F06): preserve history in re-plan with exact-count refusal | `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanViewModel.swift` | 153;164;165;166;167 | null (unlinked) |
| 24 | `7738c3604559f3e477701a174363ed31f3e98071` | 2026-11-06 | test(F06): cover re-plan history preservation and history-free regeneration | `ios/StudyForge/StudyForgeTests/StudyPlanReplanHistoryTests.swift` | 153;164;165;166;167 | null (unlinked) |
| 25 | `45935f9d7eb5a6e9c7ae5984d9723f07c8e7dc4b` | 2026-11-06 | test(F06): precompute the fresh-count target to fix CI type-check timeout | `ios/StudyForge/StudyForgeTests/StudyPlanReplanHistoryTests.swift` | 153;164;165;166;167 | null (unlinked) |
| 26 | `0fa96c0d13471fe22c366208ab1953de61abc498` | 2026-11-06 | fix(F06): correct session collision duration units | `ios/StudyForge/StudyForge/Features/StudyPlan/StudyPlanViewModel.swift` | 153;164;165;166;167 | null (unlinked) |
| 27 | `ebb9232e2fc4aae1c2fba595e10e7c794eb2d8b4` | 2026-11-06 | test(F06): assert stable progress metrics after replan | `ios/StudyForge/StudyForgeTests/StudyPlanReplanHistoryTests.swift` | 153;164;165;166;167 | null (unlinked) |

**Sprint distribution** — the recorded Git author timestamp is converted to UTC+03:00 and compared to the
published Sprint windows: **Sprint 1 = 7 · Sprint 2 = 6 · Sprint 3 = 14**, 27 total.

That timestamp is used as a **consistent classification field**; it is *not* independent proof of when the
underlying work was performed. Git-based Sprint counts measure committed work only — they do **not** measure
the design, research, meetings, planning, documentation or other non-Git activity that also happened inside
a Sprint.

**Contribution type from the changed files, not from the subject line:** 11 test changes and 16 app-source
changes. Two source changes carry `docs(F06)` subjects and were inspected:

- `72e1f39f` — one deletion of a `///` doc-comment line in `StudyPlan.swift`;
- `50ae6ae41` — 3 insertions / 4 deletions replacing a `// TODO` block with `///` documentation in the same file.

Both touch **comments only**, no executable code. They are classified `documentation`, which makes the
corrected split **14 code · 11 tests · 2 documentation** — **file type is not contribution type**.

## 5. GitHub account attribution

Checked per commit through the authenticated API (`Tasbeeh37`), reading author and committer association
separately from the raw Git identity.

| Association | Author | Committer |
|---|---|---|
| `linked_to_M3` (`Tasbeeh37`) | 0 | 0 |
| `linked_to_other_account` | 0 | 0 |
| **`confirmed_unlinked`** (API returned `null`) | **27** | **27** |
| `verification_unavailable` | 0 | 0 |

The 27 are **confirmed unlinked by inspection**, not merely unchecked. The whole 395-commit population was
verified the same way, and the per-row result is in the ledger: **368 linked_to_M3 · 27
confirmed_unlinked · 0 other-account · 0 unavailable**, identical for author and committer.

**What a null association means — and does not mean.** A null association means GitHub **did not return an
associated user for this commit at the time of extraction**. The account-email endpoint was unavailable in
this session, so global email association and ownership **cannot be established** either way, and no future
automatic attribution or contribution-graph credit is guaranteed. It is also **not** evidence that the work
was not M3's. The evidence that **supports** attribution is:

1. raw author **and** committer name are both `Tasbeeh Saeed`;
2. the address is a known historical alias, and `.mailmap` maps it to her canonical identity;
3. the work lies inside her own feature scope — F06 23 · F07 3 · F13 1;
4. all 27 sit inside PRs #130, #133, #147, #151–#153, #164–#167;
5. 27/27 are reachable from `origin/develop`, 12/27 from `origin/main`.

None of those items proves authorship on its own, and name matching is **not** treated as proof in either
direction: the ledger records the mechanism per row and reports the GitHub status separately.

## 6. Integration evidence, and what it does not say

| Evidence | Value |
|---|---|
| Reachable from `origin/develop` | 27 / 27 |
| Reachable from `origin/main` | 12 / 27 |
| PR association | #130 (9), #133 (3), #147 (1), #151, #152, #153, #164–#167 |

Reachability is **integration evidence** — the commits are in the published history. **27 reach `develop`;
only 12 also reach `main`**, so these are not uniformly merged into both branches. Reachability says nothing
about whether a feature is currently implemented, wired or runtime-verified; F06/F07/F13 status lives in
their handovers and task registers, not here.

## 7. Reconciliation with the earlier temporary ledger

`M3-Tasbeeh-contribution-ledger.csv` (outside the repository, 25 Nov 2026, 316 rows) was read only.

| Check | Result |
|---|---|
| Rows / unique SHAs | 316 / 316, all valid 40-hex |
| Inside the current 395-commit population | 316 — none outside |
| The 27 historical-email commits | **27 / 27 present**, recorded with the raw historical email |
| Commits needed to reach 395 | **79** |
| Its `email` column | raw, not normalised — 289 correct + 27 historical |

So the earlier ledger's claim about correct identity holds **only when read through `.mailmap`**: 289 rows
carry the correct address directly, 27 carry the historical one. The authoritative ledger now records raw
**and** canonical identities per row so that distinction cannot be lost again.

## 8. Limitations

- `GET /user/emails` returned **404** — the session token lacks the `user` scope. Account email association
  and verification status could **not** be inspected, and no scope change was requested. This audit does
  **not** claim that the historical address is verified on, or owned by, any account.
- GitHub association reflects the API at extraction time and can change if an address is later added.
- For 38 of the 395 commits, **no PR association was returned by the API**. The ledger records exactly that
  and does not infer why; association with a PR would not prove the commit was originally created for it.
- Sprint classification is a date-window mapping over the recorded Git author timestamp, not a claim about
  when work was performed or reviewed.

## 9. Recommendation

**Preserve history. Do not rewrite it.** The alias already corrects the display, and the items in §5 support
attribution. Rewriting published history would **alter the commit identities** those records depend on and
disrupt the existing evidence — it is not a remedy for a display problem the mailmap already solves.

The 27 are reachable from `develop` (27/27) and from `main` (12/27); that difference is recorded above and
is not presented as uniform integration.

If the owner of the `Tasbeeh37` account ever links the historical address to it, the API association may
change; refreshing the ledger's two status columns at that point is M3's decision, not an action taken here,
and no automatic attribution or contribution-graph credit is promised.
## 8. Refresh — 29 November 2026

The audit above was taken at `afd13657` (26 November, 395 rows). It was re-run against the published state at
`c24b5fdd` by **appending** rows, never by rewriting one.

| Measure | 26 Nov (`afd13657`) | 29 Nov (`c24b5fdd`) |
|---|---|---|
| Ledger rows (published, deduplicated by SHA) | 395 | **880** |
| Rows the GitHub API attributes to `Tasbeeh37` | 368 | **853** |
| Rows `confirmed_unlinked` | 27 | **27** — unchanged |
| Raw alias `202300549@…` | 27 | **27** — unchanged |
| Raw canonical `202305409@…` | 368 | **853** |

**The alias set did not grow.** Every commit added after 26 November used the correct address, so the 27 historical
commits remain the complete exception list and the reconciliation in §1 still holds without amendment.

**Scopes, so the numbers cannot be confused again** (full table in the ledger README §"Counting scopes"): **829** is
what `HEAD` reaches, **798** is the PR #167 range, **31** is already on `develop`, **880** is the union across all
published branches. `829 = 798 + 31` holds exactly, and the ledger records the 880-row population, not the 829.

**What the refresh did not do:** it did not re-query the account-email endpoint, did not retry committer-side global
association, did not alter any of the 27 historical rows, and did not touch git history.
