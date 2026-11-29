# Contribution evidence — M3 · Tasbeeh Saeed

> **Snapshot:** branch `feat/ios-native-polish` @ `c24b5fddecc94918964329eafd0bda8ca34f6d3f`
> **Extracted:** 29 November 2026 · **Rows:** 880 · **Format:** UTF-8 CSV, one row per unique published commit.
>
> **Refresh history:** the first extraction was @ `afd13657` on 26 November 2026 (395 rows). On 29 November
> 485 rows were **appended** for commits published afterwards — the tail of the design/documentation package and
> the 19 commit-hygiene repair commits. No earlier row was rewritten; no history was rewritten to match a count.
>
> **This is evidence, not a scoreboard.** The individual Sprints mark is read from attributable, timestamped
> work; this directory exists so the attribution can be checked instead of trusted. It records **who authored
> what actually reached the published repository**, and it says where it cannot prove that.

| File | What it is |
|---|---|
| [`M3-Tasbeeh-contribution-ledger.csv`](M3-Tasbeeh-contribution-ledger.csv) | 395 commits, **28 columns**, raw **and** canonical identity per row |
| [`M3-Tasbeeh-attribution-audit.md`](M3-Tasbeeh-attribution-audit.md) | the 27 historical-email commits, the reconciliation and the GitHub findings |
| this file | methodology, refresh procedure and limitations |

## What counts as a published contribution

A commit is **published** if it is reachable from at least one `refs/remotes/origin/*` branch. Three things
are therefore **excluded by construction**:

1. **stash entries** (`refs/stash`) — a private shelf, never published;
2. **Cline checkpoint refs** (`refs/cline/checkpoints/…`) — local tooling state; they once inflated a count
   by 188 commits against `main`'s 184 (`docs/12` §12);
3. **local-only branches** — committed but never pushed. Work that exists only on a laptop is **not
   delivered**; see `docs/handover/README.md` §"Where artifacts live".

Rows are **deduplicated by full SHA**, so a commit reachable from twelve branches counts once. The population
scan covered 2 347 non-merge commits out of 2 527 total; merges carry no M3 authorship and are not rows.

## Raw identity versus canonical identity

Both are recorded, because they answer different questions:

| Column | Meaning |
|---|---|
| `raw_author_name` / `raw_author_email` | exactly what the commit object stores — never rewritten |
| `canonical_author_name` / `canonical_author_email` | what `.mailmap` resolves it to (`%aN`/`%aE`) |

`.mailmap` is a **display layer**: it makes `git shortlog` show one identity (880) while the raw history still
holds two addresses (853 + 27). The ledger keeps both so an alias can never mask a discrepancy again — which
is exactly what happened in the earlier temporary ledger, whose `email` column was raw but was read as
canonical.

## GitHub association versus Git metadata

Git metadata proves **authorship strings**; GitHub association proves **account linkage**. Neither implies
the other:

| Column | Source |
|---|---|
| `gh_author_login`, `gh_committer_login` | GitHub API (`repository.object → Commit.author/committer.user.login`) — `Tasbeeh37` when linked, the literal `null` when the API returned no user, `unknown` when the call could not be made |
| `gh_author_attribution_status` | `linked_to_M3` · `linked_to_other_account` · `confirmed_unlinked` · `verification_unavailable` · `not_checked` |
| `gh_committer_attribution_status` | the same vocabulary, recorded **independently** of the author column |

**Author and committer are separate facts** and are never collapsed: 368 commits are linked on both, and the
27 historical-email commits are `confirmed_unlinked` on both.

**A null association means GitHub did not return an associated user for this commit at the time of extraction.**
It is not a statement that the address belongs to nobody in general, and not a statement that the work is
someone else's. The account-email endpoint was unavailable in this session (`404`), so global email
association and ownership cannot be established either way, and **no future automatic attribution or
contribution-graph credit is guaranteed**. A correct university email, and a `.mailmap` alias, do **not** by
themselves prove GitHub association; only the API does.

## Contribution classification

`contribution_type` comes from the **changed paths**, with a diff check wherever the file type could mislead:

| Type | Rule |
|---|---|
| `design_reference` | every path under `docs/design/<feature>/` **with an image or PDF extension** (a Markdown file in that directory would be `documentation`) |
| `documentation` | `docs/**`, `research/**`, `*.md`; **and** `.swift` commits whose diff is comment-only |
| `tests` | `StudyForgeTests/**`, `*Tests.swift` |
| `localisation` | `*.strings`, `*.stringsdict` |
| `code` | remaining `.swift` sources |
| `tooling` / `backend` | `tools/**`, `.github/**` / `backend/**` |
| `a+b` | genuinely mixed commits — the composition is shown, not hidden |

**File type is not contribution type.** Two of the 27 historical commits touch a `.swift` file under a
`docs(F06)` subject; their diffs are comment-only, so they are `documentation`, and the reason is written
into `attribution_evidence` rather than left implicit.

`feature_scope` comes from the paths (`docs/design/fNN`, `docs/handover/FNN`, `Features/<area>`), then from a
`type(FNN):` subject prefix, then `shared` for cross-cutting core, then `project` for repository-wide
documentation. **It is never inferred from who currently owns the feature**: a `feature_scope` label describes
**the area a change touches** — not ownership, and not proof that the feature was implemented by anyone in
particular.

## Sprint classification

The recorded Git author timestamp is converted to the project timezone **UTC+03:00** (Bahrain) and compared to
the published Sprint windows in [`docs/10-SPRINT-PLAN.md`](../../docs/10-SPRINT-PLAN.md) (the S1/S2/S3 table,
lines 50–52), boundaries inclusive:

| Sprint | Window |
|---|---|
| Sprint 1 | 2026-10-05 → 2026-10-18 |
| Sprint 2 | 2026-10-19 → 2026-11-01 |
| Sprint 3 | 2026-11-02 → 2026-11-15 |
| `outside_verified_period` | anything else — including work done **after** Sprint 3 |

Anything outside those windows is classified explicitly rather than folded into the nearest Sprint: work
authored on 25–26 November is **not** Sprint 3 merely because it belongs to the same project, and the 303
`outside_verified_period` rows are **not** evidence for an earlier Sprint — they are simply work outside every
published window.

The field is the **recorded Git author timestamp**, used as a consistent classification field. It is **not**
independent proof of when the underlying work was performed — the committer timestamp is recorded separately
for anyone who needs to distinguish them — and Git-based Sprint counts do **not** measure the design, research,
meetings, planning, documentation or other non-Git activity that also happened inside a Sprint.

## Reproducibility — the published snapshot

The population is **not** one branch. It spans **52 published remote branches**, so the ledger records the
branch tips it was computed from, not just `feat/ios-native-polish`.

| Field | Value |
|---|---|
| Population source | cached remote-tracking refs `refs/remotes/origin/*` — 52 branches; `refs/remotes/origin` is the symbolic `HEAD` and resolves to `main` |
| Extraction timestamp | **2026-11-26**, timezone **UTC+03:00** |
| Live cross-check | `git ls-remote --heads origin` at 2026-11-26T21:22:17+03:00 → **52/52 refs identical** |
| Snapshot HEAD of this branch | `afd136570ff3e2eb4b39be645f7136c7bc5bb7ad` |

**Cached versus live.** The rows were built from **cached** remote-tracking refs, which is what a clone
already holds; live refs were then read read-only and compared. They matched exactly at extraction. Cached
refs can lag and live branches can move, so the snapshot is pinned to the tips below rather than to
whatever `origin` points at today.

| Remote branch | Tip SHA |
|---|---|
| `origin/chore/ios-device-signing` | `2f428068bee8bd6d23126cbb28526247fe361db5` |
| `origin/chore/lane-contribution-logs` | `9938c019c933fd6975de49ead1b51142f23fe6a7` |
| `origin/chore/lane-owner-tier1-ai` | `fac0d927fa7bba6508c10142642aa957b1742f09` |
| `origin/chore/mailmap-shahad-identity` | `3d0fa6ecede4b3bf7f1383e1ff6e35104812cab4` |
| `origin/develop` | `4a7ab1b31c2bf67f181890d9968e40afe1a89c5a` |
| `origin/docs/coach-lane-and-member-audit` | `74f9275f1c6ad2662c967357e629d0af0c42b15c` |
| `origin/docs/demo-ai-key` | `7b9125fb6f7482379481c429ee52c4bb102ba2a8` |
| `origin/docs/dossier-market-figures` | `fe232270acbe7b29d7bb54950a0fa0078a45511c` |
| `origin/docs/dossier-v5-cloud-ai-cost` | `8aba6d269f35594da0441d3831f6a471df890261` |
| `origin/docs/f16-f17-frames-built` | `08ab36fc5f1f20b604f6f5e989f6d200bbcb6655` |
| `origin/docs/figma-audit-rerun` | `9d6604a594b2405273dd399ac3a12d3fdf1559f6` |
| `origin/docs/figma-page-structure-verified` | `7df4f648536ad58aaafdff685b339d284d775535` |
| `origin/docs/handover-mockups-and-lane-guard` | `34b6fa4d1abba2466a2498314f990e7af594a0f2` |
| `origin/docs/interview-date-and-readme` | `dd036d9743ee4c9d7d01378ae2c31f140412eb93` |
| `origin/docs/M3-sprint-1-2-contribution-evidence` | `85f7e0e66503f632316070534ccbc31e1b3eb0da` |
| `origin/docs/phase5-nav-bar-and-counts` | `89f4d4850fbc526f7aebc7dad1c5ca258a648d20` |
| `origin/docs/pre-demo-checklist` | `f69654a499cb1675d2472b6e2a0b25c73912ec8e` |
| `origin/docs/readme-test-count` | `3903c60e12012f897b90916fc7b874cd2baaea76` |
| `origin/docs/reconcile-stale-checklists` | `264f009c18ec0f0db583c55bf0fd80931a9fb0bc` |
| `origin/docs/saleh-evidence` | `edf853e777c37a3c9b40f9c6fdf9dafcb19671d1` |
| `origin/docs/seed-force-password-note` | `92e774c55f1a0b3f6ab606fd6c4adc8f3e7b8e1f` |
| `origin/docs/sprint-2-contribution-log` | `e37ca238827947564d599b68e895815159adb5ad` |
| `origin/docs/team-kickoff` | `f7420b6bddd72c24545c0dbb3646b46f5ce6f394` |
| `origin/docs/tutor-interview-evidence` | `74ca60a9462c97cb804d52c791387b3cf2632c72` |
| `origin/docs/usability-run-order` | `98f85e67ececf9a109a3a7cf3086aeb83cfd5c1e` |
| `origin/feat/F01-F06-core-loop` | `d1d10ed6f116863326cc9478efda4d5277f84c41` |
| `origin/feat/F03-ai-summary` | `3c5e72faccf7fcfd3c0fb3e57446ee3707457aa4` |
| `origin/feat/F04-Tech-Architecture-Cost` | `c88c7bed51fea13941615a43fad58110bcd50e34` |
| `origin/feat/F05-Quiz-Generation` | `b2081ebc108e5109840d34650c78ac1082fefcb1` |
| `origin/feat/F06-availability-time-blocks` | `1c2b4d70300904f2f96456b4ab9dce7cd4ec06ad` |
| `origin/feat/F06-exam-dates` | `649a1c3e28e4fea148ca2bf77c5dbe024f6aff35` |
| `origin/feat/F06-replan-keeps-history` | `ebb9232e2fc4aae1c2fba595e10e7c794eb2d8b4` |
| `origin/feat/F06-session-reminders` | `710e3ecdf2c8c9f4c6fca3ffd976675054691482` |
| `origin/feat/F06-session-reminders-granular` | `0743dfab08dc91501b595e502ab24de73bc68e96` |
| `origin/feat/F06-wizard-availability` | `6611f6d3ba675713b304c6e8215296c3899d8175` |
| `origin/feat/F06-wizard-deadline-validation` | `f5f342f52863aca927eaa225d5a538cc4a304779` |
| `origin/feat/F07-student-home` | `da71d061a1b239851837b20bc2db16cf214e2532` |
| `origin/feat/F09-group-revision-spaces` | `5ad23cb4204b0fc1ae813b33db5c1c2e3f7a8ad3` |
| `origin/feat/F10-firestore-bookmarks` | `9eaabd87869b9b080d446778da82d877e62a2a60` |
| `origin/feat/F11-Content-Studio` | `0364f25e7a22e492abffaceb10fa1ebf327394f3` |
| `origin/feat/F11-tutor-content-studio` | `aed686e0e85d1ffdc27644d9d12e61d3b2c551b3` |
| `origin/feat/F13-ai-budget-reset-test` | `0852bed423c5eb456fa8428bb81e2c60a89612a6` |
| `origin/feat/F13-subscription-payments` | `878a2d56ae8177d3b71dbf2b57a6aef6dc7cd85f` |
| `origin/feat/F15-ai-study-companion` | `2846ff35d768a5cf5fe1549e55187dd79240401b` |
| `origin/feat/F15-Study-Companion` | `c68c9416012e16b51046bf939b72968814cb6e38` |
| `origin/feat/F16-moderated-group-chat` | `88b929811ccee64fda1879a0700de42de785deb0` |
| `origin/feat/F17-recall-space` | `0fe41b9b42f2a4ae0d70c8896e4a7a01a1b681a5` |
| `origin/feat/ios-native-polish` | `afd136570ff3e2eb4b39be645f7136c7bc5bb7ad` |
| `origin/fix/f06-availability-strings` | `d7cfc9eff4ffba1081c9e65627356b62e1306788` |
| `origin/fix/f06-exam-date-copy` | `571e63d1aad326e7206c249b1b4c410a26d583fc` |
| `origin/fix/run-ios-signing` | `9af876bba4ce07e7c4b75df2ad85f596a3b73946` |
| `origin/main` | `7a0d279aadfa35e0ff3f90dcb4b5496687b92d00` |

**Reproducing this snapshot.** The 52 tip SHAs in the table are the **revision inputs**: pass them to
`git log` explicitly, deduplicate the result by commit SHA, and no branch checkout, fetch or switch is needed:

```sh
git log --no-merges --format=%H <tip-1> <tip-2> … <tip-52> | sort -u
```

- **Historical reproduction uses the recorded tips**, never today's moving remote-tracking refs — a live
  `refs/remotes/origin/*` sweep reproduces a *different* population the moment any branch moves.
- **Deduplication is by commit SHA**, so a commit on several branches counts once, and the 395-row total is
  reachable multiple ways.
- **A future refresh is a separate, deliberate re-baseline**: verify the live refs, record the new tips, then
  rebuild. It never overwrites this 395-row snapshot in place.
- **A missing object is reported, not substituted.** If a recorded commit is unavailable (branch deleted and
  the object pruned), that is a stated limitation of the reproduction — a newer tip must **not** be used in
  place of the recorded one.
- **The symbolic `origin/HEAD` is not a branch** and is excluded from branch membership; `main` is kept as a
  real branch entry. Branch membership therefore lists only the 52 published branches below.
## Refreshing this ledger

1. Confirm the branch and its HEAD, and record both in the header above.
2. Rebuild the population from the remote branches — never from local refs.
3. Re-verify GitHub association through the API in bounded batches; keep `verification_unavailable` where the
   API refuses instead of guessing.
4. Recompute classification and Sprint mapping with the rules above; do not hand-edit individual rows.
5. Update snapshot HEAD, extraction date and row count **together** — they are one fact.

**The snapshot is fixed.** It contains the 395 commits published at `afd1365`. The commits that create this
file are deliberately **not** part of it: a ledger cannot contain the commit that writes it. They appear in a
later refresh after publication, in the same pass that updates the snapshot line.

## Limitations, honestly

- `GET /user/emails` requires the `user` scope and returned **404**; account email ownership was not
  verifiable and is not claimed anywhere in these files.
- For **38 rows, no PR association was returned by the API**. The ledger records exactly that and does not
  infer why; association with a PR would not prove a commit was originally created for it.
- Sprint classification is a date-window mapping over the recorded Git author timestamp, not a claim about when
  work was performed or reviewed.
- `remote_branches` lists every published branch containing the commit; it can be long, and it evidences
  reachability only.
- Two commits combine kinds (`code+documentation`, `code+documentation+localisation`). They are reported as
  mixed rather than forced into one bucket.

## Evidence versus verification

This directory answers *"who wrote what, and did it reach the published repository?"* It does **not** answer
*"does the app work?"* Build, test, device, accessibility and Firestore-rules results are separate evidence
with their own status — see `docs/18` §"What each environment can actually verify". A green ledger row says
nothing about whether a feature is implemented, wired or runtime-verified.

## Counting scopes — refreshed 2026-11-29

The same author has four different commit counts depending on what is being counted. They are **not** in
conflict; each answers a different question, and quoting one as another is how a contribution claim becomes
wrong.

| Scope | Count | Definition |
|---|---|---|
| **A. Branch history** | **829** | non-merge commits authored by M3, reachable from `HEAD` of `feat/ios-native-polish` |
| **B. PR #167 range** | **798** | non-merge commits in `4a7ab1b3..c24b5fdd` — every one of them authored by M3 |
| **C. Already on `develop`** | **31** | `A − B`: authored earlier and merged before the PR base |
| **D. All published branches** | **880** | union across every `refs/remotes/origin/*`, deduplicated by full SHA — the ledger population |
| **E. Published design/documentation package** | **402** | `1bb9a86d..86aa8b33` |
| **F. Commit-hygiene repair increment** | **19** | `86aa8b33..c24b5fdd` |

**Arithmetic that must hold:** `829 = 798 + 31` ✔ (`git rev-list --count` on each scope). `880 − 829 = 51` are
commits on the other F06 feature branches, which is why the ledger is larger than the branch history. The ledger
records scope **D**, so a row count of 880 is not a claim that 880 commits sit on this branch.

## Refresh log — 29 November 2026

- **Appended:** 485 rows (3 on 26 Nov, 49 on 27 Nov, 348 on 29 Nov), all `outside_verified_period`, all `pr_numbers=167`.
- **Attribution re-queried:** GitHub lists author login `Tasbeeh37` for 853 of 880 rows; the 27 historical-alias
  commits remain `confirmed_unlinked`, unchanged.
- **Unchanged:** raw author strings and timestamps are never rewritten; the alias set is still exactly 27.
- **Not re-queried:** committer-side global email association (the account-email endpoint was unavailable at the
  original extraction and was not retried).
