# 12, Git Workflow: Branches, Commits & Pull Requests

> **Tutor guidance (confirmed):** using AI to write code is **acceptable**. What *is* required is a **branch-based workflow with meaningful, well-scoped commits, pushed regularly.**
>
> This document is the team's git contract. It is not housekeeping, git history is the primary evidence for the **Sprints (10%, individual)** component and for traceability in the **60% must-pass VIVA**.

---

## 1. Why this matters beyond tidiness

| Reason | Detail |
|---|---|
| **The tutor requires it** | Branches + meaningful commits are the stated expectation, not a preference |
| **Sprints are assessed individually (10%)** | Git history is the only scalable, timestamped proof of who did what, when |
| **The VIVA is must-pass (60%)** | A marker may ask "show me where your feature was built." Branch and commit history answers instantly |
| **LO3, professional standards** | A clean, conventional history is exactly what "documentation and programming conventions" means in practice |
| **It protects the demo** | `main` stays working; risky work lives on branches, so nothing half-finished reaches the demo build |
| **It makes AI-assisted work reviewable** | Since AI writes much of the code, small commits are the mechanism that makes review actually possible |

> **The one-line version:** *a branch per piece of work, a commit per file, a meaningful message on every commit, pushed every day.*

---

## 2. Branch model

```
main        ●───────────────●────────────────●───────────────  (stable, demo-ready, protected)
             ╲             ╱ ╲              ╱
develop       ●───●───●───●    ●───●───●───●                  (sprint integration, protected)
               ╲   ╱ ╲   ╱      ╲   ╱ ╲   ╱
feat/*          ●─●   ●─●        ●─●   ●─●                     (one feature per branch)
```

| Branch | Purpose | Who pushes to it | Protected? |
|---|---|---|---|
| **`main`** | Stable, always builds and runs. This is the demo/release line | **Nobody directly**, only merged from `develop` or `release/*` via PR | ✅ Yes |
| **`develop`** | Integration: the current state of the sprint | **Nobody directly**, only merged from feature branches via PR | ✅ Yes |
| **`feat/<Fxx>-<slug>`** | One feature, one branch, one owner | The feature's developer | No |
| **`fix/<slug>`** | A bug fix | Whoever finds and fixes it | No |
| **`docs/<slug>`** | Documentation only | Whoever writes it | No |
| **`chore/<slug>`** | Tooling, config, dependencies | Whoever owns it | No |
| **`release/sprint-<N>`** | Sprint freeze: final QA before `main` | Sprint lead | No |

### 2.1 Branch naming

```
feat/F04-sm2-scheduling
feat/F02-vision-ocr-extraction
feat/F15-rag-retrieval
fix/F13-tap-webhook-idempotency
docs/design-document-background-research
docs/sprint-2-retrospective
chore/firebase-emulator-config
release/sprint-3
```

**Rules:** lowercase · hyphenated · feature branches **must** carry the feature ID (that is what makes your sprint evidence searchable) · delete the branch after merge.

### 2.2 Which branch do I branch from?

- **Feature / fix / chore / docs work → branch from `develop`.**
- **Hotfix to a broken demo → branch from `main`**, then merge back into **both** `main` and `develop`.
- **Releasing to `main` → open a PR from `develop` into `main`.** Never push or fast-forward `main` directly; §3.1 explains why this is now enforced rather than advisory.
- **`main` must not be left to drift.** `bash tools/check-release.sh` **fails** when a whole directory exists on `develop` and is absent from `main` — the exact condition that left `main` **233 commits behind and missing four evidence folders** on 15 Oct 2026, unnoticed across 30 releases because nothing checked it. It is wired into `tools/check-submission.sh`, so the pre-submission gate reports it. It does **not** fail on ordinary between-release drift, because a check that fires every afternoon gets ignored.

---

## 3. The golden rules

| # | Rule | Why |
|---|---|---|
| 1 | **Never commit directly to `main` or `develop`.** Always via a branch and a PR | Protects the demo build and creates review evidence |
| 2 | **One file per commit**, wherever the change is separable | The tutor's explicit requirement; makes history granular and attributable |
| 3 | **Every commit message is meaningful**, type, scope, and what changed | `update` or `fix stuff` is a non-commit |
| 4 | **Push at least once a day** while working | Continuous progress evidence is what the sprint component rewards |
| 5 | **Never rewrite pushed history** (no force-push to shared branches) | Others may have based work on it |
| 6 | **Never commit secrets**, `GoogleService-Info.plist`, keys, `.env` | Already gitignored; verify before every commit |
| 7 | **`main` must always build and run** | It is the demo line; a red `main` is the day's top priority |
| 8 | **Delete your branch after merge** | Keeps the branch list readable |

### 3.1 Enforcement, and the one deliberate exemption

Branch protection without `enforce_admins` was **advisory, not real**: a member could still
push straight to a protected branch, so the rule existed on paper only. Pull requests are what
produce the review evidence the Sprints and LO3 marks are read from, so the **PR requirement is
enforced for every member account**, and it is verified below.

**The repository owner is exempt from admin enforcement on purpose** (decided 8 Oct 2026).
There is one manager on this project, who already merges every PR; locking the manager out of
their own integration branch buys the team nothing. `enforce_admins` is therefore **off**, so
the owner may push directly, while every other account still has to go through a pull request.

| Setting | `main` | `develop` |
|---|---|---|
| Pull request required before merging | ✅ all members | ✅ all members |
| **Approvals required before merging** | none enforced | **✅ 1 — and any member may approve** (added 15 Oct 2026) |
| **Required status checks before merging** | none | **✅ `Repo checks` + `iOS build and test`** (added 22 Oct 2026) |
| Admin enforcement (`enforce_admins`) | ❌ off, owner exempt by decision | ❌ off, owner exempt by decision |
| Force-push blocked | ✅ | ✅ |
| Branch deletion blocked | ✅ | ✅ |

> **CI is a gate now, not a verdict somebody chooses to read (22 Oct 2026).** `develop` requires
> **`Repo checks`** and **`iOS build and test`** to pass before a pull request can be merged. This
> closes the dangerous half of [doc 09 R26](09-RISKS-OPEN-QUESTIONS.md): until now a red build
> could be merged, which is the one failure CI was added to prevent for the four members who
> cannot run Xcode. Two details are deliberate. **`strict=false`**, so a green pull request is not
> invalidated every time `develop` moves — a 12-minute re-run per merge is how a gate becomes
> something people route around. And **`enforce_admins` stays off**, so the owner hotfix path
> below still exists. What CI cannot check is whether the code is any *good*, which is what the
> required review is for.

> **Why `develop` requires one approval, and why it is not "only the owner may merge".** The
> Sprints component (10%) is read from the **review trail**, and the comprehension contract says
> *"no PR is merged for code you cannot explain"* — so someone has to actually read each pull
> request. GitHub will not let you approve your own PR, so making the owner the sole approver
> would make one person the single point of failure for four. The rule is therefore
> **"any member may approve anyone's PR"**, which also satisfies the rotation principle in
> [doc 02 §7](02-FEATURE-LIST-OWNERSHIP.md): every feature is read by at least three different
> people. `enforce_admins` stays off, so the owner can still merge without an approval.

What the exemption does **not** change:

- **The conventions, by default.** `tools/commit.sh` and `tools/check-lane.sh` still refuse
  `main`/`develop` for every account, the owner included. The exemption is **not silent**: the
  owner gets past those two guards only by asking for it —
  `bash tools/commit.sh --owner <path> "<message>"` or
  `bash tools/check-lane.sh owner --allow-protected` — and both print a warning naming this
  decision before they do anything. A member running either command is refused exactly as
  before, and neither flag relaxes the one-file-per-commit, Conventional-Commit or
  secret-scanning rules.
- **The members.** Their pushes to `main`/`develop` are still rejected:
  `GH006: Changes must be made through a pull request`.
- **The normal path.** Every feature, including the owner's own, still goes through a branch and
  a PR. The exemption buys exactly one thing: an owner-side hotfix path for a broken `main`.

**The owner's lane, without any bypass.** `bash tools/check-lane.sh owner` runs the same guard
against the owner's lane — the project level (`docs/`, `deliverables/`, `tools/`, `research/`,
`CONTRIBUTING.md`, `README.md`, `.github/`, `.vscode/`) plus the F01/F11/F14 app areas — and
still refuses `backend/` and the `.xcodeproj`. It is the flag-free form, so it is the one to run
before an ordinary owner commit: it catches a stray edit to a member's feature file (OUT OF LANE,
exit 1) while leaving the owner's own files green. `--allow-protected` is the only argument that
also permits `main`/`develop`.

**Verified live on 8 Oct 2026**, with the §11.1 command, on both branches:

```
main     pr_required=true enforce_admins=false force_push=false deletions=false
develop  pr_required=true enforce_admins=false force_push=false deletions=false
```

**Updated 15 Oct 2026:** `develop` now additionally requires **one approving review**
(`approvals_required=1`), so a member can open a pull request but cannot merge it unreviewed.
`main` is unchanged, because only the owner ever releases to it. See §3.1 for the reasoning.

The check was run before the handover because the configuration had drifted from this section's
claim: `enforce_admins` was still **`true`**, which left the owner as protected as anyone else
and would have rejected the owner hotfix path below with `GH006`. It was corrected with the
surgical endpoint, which changes nothing but that one field:

```bash
gh api -X DELETE repos/SalehAbdulla/IntelligentLearningPlatform/branches/main/protection/enforce_admins
gh api -X DELETE repos/SalehAbdulla/IntelligentLearningPlatform/branches/develop/protection/enforce_admins
```

Before that change was applied, the collaborator list was checked (`gh api
repos/{owner}/{repo}/collaborators`): **no teammate account has admin**, so the exemption
exempts the owner alone. If the §11.1 command prints anything else at any point, the
configuration has drifted and this section is wrong.

**Emergency procedure.** A broken `main` can be fixed directly by the owner (the exemption is
already in place):

```bash
bash tools/check-lane.sh owner --allow-protected   # prints OWNER BYPASS, then checks the lane
bash tools/commit.sh --owner --push <path> "<message>"
```

Record what happened and why in the decision log. A member still needs a PR,
so if `develop` is broken and no reviewer is reachable, escalate to the owner rather than
disabling anything.

> **Lesson worth keeping:** a rule that can be silently bypassed is not a rule. That is why the
> PR requirement stays enforced for the members whose work is assessed, and why the guards live
> in executable tools (`tools/commit.sh`, `tools/check-lane.sh`) as well as in settings.

> **Updated 22 Oct 2026 — the guards now run where they cannot be skipped.** `tools/commit.sh`
> and `tools/check-lane.sh` are *local* tools: they refuse a bad commit only if the person runs
> them. One member's branch showed the gap precisely — five subjects that are not Conventional
> Commits, a personal author address, and no pull request for anything to notice it. So
> **`tools/check-commits.sh`** now checks identity, message and lane across a branch's commits,
> and the **`Repo checks`** CI job runs it on every push and every pull request. It reads its
> rules from the **base** branch (`--rules-ref`: that branch's message pattern, its lane guard,
> its allowlist and its `.mailmap`), so a pull request cannot relax the rule that judges it. The
> one place an exception is allowed is `tools/commit-hygiene-allowlist.txt`, which names
> individual commits with a written reason — a recorded exception, never a silent one.

```
remote: error: GH006: Protected branch update failed for refs/heads/develop.
remote: - Changes must be made through a pull request.
 ! [remote rejected] develop -> develop (protected branch hook declined)
```

That test was run from a **member account** (while admin enforcement was still on) and it is the
expected result for every member today, because the PR requirement is unchanged. The owner is the
one exception, by the 8 Oct 2026 decision above.

---

## 4. Commit message format

Conventional Commits, with a **scope that names the feature or area**.

```
<type>(<scope>): <subject>

[optional body, why, not what]
[optional footer, refs]
```

| Type | Use for | Example |
|---|---|---|
| `feat` | New feature or capability | `feat(F04): SM-2 interval calculation and lapse handling` |
| `fix` | Bug fix | `fix(F13): verify Tap webhook signature before writing entitlement` |
| `test` | Tests only | `test(F12): add negative security-rules test for subscription writes` |
| `docs` | Documentation | `docs(F06): plan wizard flow diagram and acceptance criteria` |
| `ci` | Pipeline, workflow and CI-only scripts | `ci(ios): build and test every batch on a macOS runner` |
| `refactor` | Restructure, no behaviour change | `refactor(F02): extract OCR chunking into MaterialExtractor` |
| `chore` | Config, dependencies, tooling | `chore: enable Firebase emulator suite locally` |
| `style` | Formatting only (rarely justified) | `style: apply swift-format to Features/Auth` |
| `perf` | Performance | `perf(F15): cache embeddings to avoid re-indexing on launch` |

**Scope values:** `F01`–`F15` for feature work · area scopes for everything else: `app`, `ios`, `firebase`, `tools`, `docs`, `ci`, `deps`, `release`.

**Subject rules:** imperative mood ("add", not "added") · no trailing full stop · under ~72 characters · says *what changed*, the body says *why*.

### 4.1 What "meaningful" means, bad vs good

| ❌ Not a meaningful commit | ✅ Meaningful |
|---|---|
| `update` | `feat(F03): add summary length selector (short / standard / exam-ready)` |
| `fix stuff` | `fix(F05): auto-submit quiz when the timer expires` |
| `changes` | `refactor(F06): move plan scheduling maths into StudyPlanner` |
| `wip` | `feat(F02): add Vision OCR page-offset extraction (WIP – no error path yet)` |
| `final` | `docs(design-doc): add competitor teardown table and references` |
| `asdfasdf` | `test(F04): cover SM-2 lapse case with a 21-day interval` |
| *5 files in one commit, no message* | *5 separate commits, each named for its own file* |

> **Test to apply before committing:** *could a marker read this message, open the diff, and understand what you did and why, without asking you?* If not, rewrite it.

---

## 5. The per-file commit workflow

Use `tools/commit.sh` (see §7) or do it by hand:

```bash
# ── 1. Start work: branch from develop ────────────────────────────────
git switch develop
git pull origin develop
git switch -c feat/F04-sm2-scheduling

# ── 2. Do the work (with whatever tools you like, AI is fine) ─────────

# ── 3. Commit ONE FILE at a time, each with its own meaningful message ─
git add ios/StudyForge/StudyForge/Core/Scheduling/SpacedRepetition.swift
git commit -m "feat(F04): implement SM-2 interval calculation"

git add ios/StudyForge/StudyForge/Features/Flashcards/FlashcardsViewModel.swift
git commit -m "feat(F04): wire SM-2 intervals into the review view model"

git add ios/StudyForge/StudyForge/Features/Flashcards/FlashcardReviewView.swift
git commit -m "feat(F04): show next-due interval under each rating button"

git add ios/StudyForge/StudyForgeTests/SpacedRepetitionTests.swift
git commit -m "test(F04): cover SM-2 lapse and interval-growth cases"

# ── 4. Push the branch (do this daily while working) ──────────────────
git push -u origin feat/F04-sm2-scheduling

# ── 5. Open a PR into develop, get it reviewed, merge ────────────────
gh pr create --base develop --title "feat(F04): flashcard spaced repetition" \
             --body-file .github/PULL_REQUEST_TEMPLATE.md
```

### 5.1 Why one file per commit (not one file per change)

A commit touching five files forces a reviewer to hold five unrelated thoughts at once, and it destroys attribution when several people work on the same feature area. One file per commit means:

- the diff is trivially reviewable
- `git log --follow <file>` gives a clean history per file
- blame is accurate
- a bad change is revertable in isolation
- the commit list reads as a **narrative of the work**, which is exactly what the sprint component assesses

**Exception:** a genuinely atomic multi-file change (e.g. a protocol and its only conformer) may share a commit, but say so in the message body.

---

## 6. Pull requests

Every branch reaches `develop` through a PR. Even if you review it yourself, **the PR body is evidence.**

| PR field | Requirement |
|---|---|
| **Title** | Conventional Commit style: `feat(F04): flashcard spaced repetition` |
| **Base** | `develop` (or `main` for a hotfix) |
| **Body** | Use `.github/PULL_REQUEST_TEMPLATE.md`, it asks for the feature ID, screens touched, rubric row affected, evidence, and a 3-sentence plain-English explanation |
| **Reviewer** | The named **tester** for that feature ([doc 02 §7](02-FEATURE-LIST-OWNERSHIP.md)) |
| **Evidence** | Test log, screenshots, or a recording |
| **CI** | Must build clean with zero warnings before merge |

**Merge style:** squash-merge is acceptable for a feature branch, but **do not squash your per-file commits into one**, the per-file history is the point. Use a regular merge commit, or rebase-merge which preserves individual commits.


---

## 7. Helper tooling

### `tools/commit.sh`, commit one file with a meaningful message, then push

```bash
# Commit a single file
bash tools/commit.sh <path> "feat(F04): implement SM-2 interval calculation"

# Commit several files, one commit each (path/message pairs)
bash tools/commit.sh --multi \
  SpacedRepetition.swift    "feat(F04): implement SM-2 interval calculation" \
  FlashcardsViewModel.swift "feat(F04): wire SM-2 intervals into the review view model"

# Commit and push the current branch
bash tools/commit.sh --push <path> "fix(F13): verify webhook signature"
```

The script enforces the rules for you: it **refuses to run on `main` or `develop`** (rule 1), **rejects a meaningless or non-conventional message** (rule 3), **blocks secret files and key contents** (rule 6), and warns if a commit bundles more than one file (rule 2).

### `tools/new-branch.sh`

```bash
bash tools/new-branch.sh feat/F04-sm2-scheduling
```
Creates a correctly-named branch from an up-to-date `develop` and pushes it with upstream tracking.

### `tools/review-packet.sh`, everything a reviewer needs, on one screen

```bash
bash tools/review-packet.sh            # list the open pull requests
bash tools/review-packet.sh 135        # the packet for one of them
```

**Why it exists.** `develop` requires one approving review, and the Sprints component is **10%,
assessed per person** — so a review is at once the project's bottleneck and a member's cheapest
legitimate piece of evidence. What stops reviews happening is not reluctance: it is that a
**36-commit, 2,897-line pull request looks like an afternoon**. It is not. It is three questions and
a diff, and this prints the three questions, the files where the risk actually is (biggest diffs
first), the tests that are the proof, the CI result, and the exact commands — including
`gh pr review`, because the last step is the one people stall on.

**It is not a review.** An approval produced by this output and not by reading the diff is worse
than no approval — it is the one thing on this project that cannot be undone. The tool removes the
excuse, not the work.

---

## 8. Command cheat sheet

```bash
# ── daily ──────────────────────────────────────────────────────────────
git switch develop && git pull                 # start from current integration
git switch -c feat/F07-progress-dashboard      # new branch for your work
git status                                     # what have I changed?
git add <one file> && git commit -m "type(scope): subject"
git push -u origin HEAD                        # push the branch, set upstream

# ── keep your branch current (do this daily on long branches) ─────────
git switch develop && git pull
git switch feat/F07-progress-dashboard
git rebase develop                             # or: git merge develop

# ── finish ────────────────────────────────────────────────────────────
gh pr create --base develop --fill            # open the PR
gh pr merge --merge --delete-branch          # merge, keep per-file commits, tidy up

# ── release to main (ALSO via PR, main is protected against direct pushes) ──
gh pr create --base main --head develop \
  --title "release(sprint-N): merge develop into main" \
  --body "Sprint N complete. Golden path verified. See research/sprints/sprint-N/."
gh pr merge --merge

# ── investigate (evidence for sprints and the VIVA) ───────────────────
git log --oneline --author="Saleh" --since="2 weeks ago"
git log --follow ios/StudyForge/StudyForge/Features/Flashcards/FlashcardsViewModel.swift
git log --grep="F04" --oneline
git shortlog -sn                              # commits per author
git diff develop...feat/F04-sm2-scheduling    # what this branch adds

# ── the two long checks: run by hand, 12–20 min each, see §4.4 ────────
bash tools/tests/check-commits.test.sh         # full commit-hygiene regression suite
gh pr view 167 --json baseRefOid -q .baseRefOid  # PR endpoints; then run Command 2 of §4.4

# ── recover ───────────────────────────────────────────────────────────
git restore <file>                            # discard uncommitted changes
git revert <sha>                              # undo a pushed commit safely
git stash && git stash pop                    # park work temporarily
```

---

## 9. What this workflow produces as evidence

| Assessed component | What git gives the marker |
|---|---|
| **Sprints (10%, individual)** | Commits per author over time · branches per member · PRs authored and reviewed · daily-push pattern showing continuous progress |
| **iOS App (60%, must pass)** | `main` always builds · feature branches map to the 17 features · `git log --grep="F04"` traces a feature end to end |
| **VIVA** | Point at a branch, show the commits, open the diff, the work is provable in seconds |
| **LO3 (professional standards)** | Conventional Commits, conventional branching, PR templates, no secrets in history |

### 9.1 Reviewing your own evidence before each sprint review

```bash
# Everything I committed this sprint
git log --oneline --author="<my name>" --since="2 weeks ago"

# Changes I made myself (not AI-generated), see doc 10 §9 rule 4
git log --oneline --author="<my name>" --grep="hand:"

# My PRs
gh pr list --author="@me" --state all

# Any secret accidentally staged?
git log --all --name-only --pretty=format: | sort -u | grep -Ei 'plist$|\.env|secret|key\.'
```

If the first command returns a thin list, that sprint's individual mark is thin, and it is fixable that week, not at the VIVA.

---

## 10. Anti-patterns to avoid

| Anti-pattern | Why it hurts | Do this instead |
|---|---|---|
| Committing straight to `main` | Breaks the demo line; no review evidence | Branch from `develop`, PR back |
| One giant commit at the end of a sprint | Reads as fabricated; destroys granularity | Commit per file as you finish each file |
| `git commit -am "updates"` | Bundles unrelated files with a useless message | Stage and commit one file at a time |
| Force-pushing a shared branch | Destroys others' work and history | Revert instead; force-push only your own unshared branch |
| **A commit per file with no meaningful message**, technically split, still useless | The message is what makes the history readable | Name the file's role in the scope and subject (see §4.1) |
| Committing generated code you have never read | Fails the VIVA, not the commit | Review it, then commit it, and note what you changed |
| Long-lived branches (weeks) | Painful merges, stale code | Keep branches to a few days; rebase on `develop` daily |
| Committing `GoogleService-Info.plist` | Secret leak; must be rotated | It is gitignored, verify with `git status` before staging |

---

## 11. Setup checklist (Phase 0)

| # | Item | Status |
|---|---|---|
| 1 | `develop` branch created from `main` and pushed | ✅ done |
| 2 | Branch protection on **`main`**: PR required for members, force-push blocked, deletion blocked. Admin enforcement **off**: the owner is deliberately exempt (8 Oct 2026) | ✅ done |
| 3 | Branch protection on **`develop`**: PR required for members, force-push blocked, deletion blocked. Admin enforcement **off**: the owner is deliberately exempt (8 Oct 2026) | ✅ done |
| 4 | `.github/PULL_REQUEST_TEMPLATE.md` committed | ✅ done |
| 5 | `tools/commit.sh` + `tools/new-branch.sh` committed, executable and behaviour-tested | ✅ done |
| 6 | Full cycle demonstrated end to end (branch → per-file commits → PR → merge) | ✅ [PR #1](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/1) |
| 7 | Direct push to a protected branch **verified to be rejected from a member account** | ✅ tested, `GH006: Changes must be made through a pull request` |
| 8 | Every member sets `git config user.name` / `user.email` and confirms with `git shortlog -sn` | 🟨 **M1 ✅ done** (`.mailmap` committed, 4 aliases → 1). **M2, M3, M4 ⬜**, convention in [§12](#12-author-identities) |
| 9 | Every member practises the cycle once on a throwaway branch | ⬜ **each member, S0** |

### 11.1 Verify the setup

```bash
# What each branch actually enforces right now, from the API
for b in main develop; do
  printf '%-8s ' "$b"
  gh api repos/SalehAbdulla/IntelligentLearningPlatform/branches/$b/protection \
    --jq '"pr_required=\(.required_pull_request_reviews != null) approvals=\(.required_pull_request_reviews.required_approving_review_count // 0) enforce_admins=\(.enforce_admins.enabled) force_push=\(.allow_force_pushes.enabled) deletions=\(.allow_deletions.enabled)"'
done
```

Expected after the 8 Oct 2026 decision, and the 15 Oct 2026 review requirement:

```
main     pr_required=true approvals=0 enforce_admins=false force_push=false deletions=false
develop  pr_required=true approvals=1 enforce_admins=false force_push=false deletions=false
```

- `pr_required=true` is what keeps the review trail for the members.
- `approvals=1` on `develop` (added 15 Oct 2026) means a member cannot merge their own PR
  unreviewed; **any** member may approve it, and the owner may merge without an approval
  because `enforce_admins` is off.

- `pr_required=true` is what keeps the review trail for the members.
- `enforce_admins=false` is the owner exemption, deliberate: the owner may push directly, and
  `git push origin develop` from a **member** account still returns
  `GH006: Changes must be made through a pull request`.
- `force_push=false` and `deletions=false` apply to everyone, the owner included.

If the API returns **404**, the protection is implemented as a **ruleset** rather than classic
branch protection, and the equivalent read is:

```bash
gh api repos/SalehAbdulla/IntelligentLearningPlatform/rulesets
```

```bash
# Everyone is committing under their own name, not a shared one
git shortlog -sn --all
```

### 11.2 Per-member onboarding (hand this to each teammate)

```bash
git clone https://github.com/SalehAbdulla/IntelligentLearningPlatform.git
cd IntelligentLearningPlatform

git config user.name  "Their Full Name"
git config user.email "2023xxxxx@<their student email>"

git switch develop && git pull

# practise the whole cycle once on a throwaway branch
bash tools/new-branch.sh chore/practice-<theirname>
echo "practice" > "practice-<theirname>.txt"
bash tools/commit.sh --push "practice-<theirname>.txt" "chore: practise the branch and commit workflow"
gh pr create --base develop --fill
gh pr merge --merge --delete-branch
```

> ⚠️ **Note on this repository's own history:** the initial planning commits, made before this workflow was agreed, went directly to `main`. That is recorded here for honesty. **All work from Sprint S0 onward follows the branch model above**, see [doc 09 §2](09-RISKS-OPEN-QUESTIONS.md), decisions D17–D19.


---

## 12. Author identities

Sprint contribution is read off commit history, so **your commits must be traceable to you**. Git records whatever `user.name` / `user.email` are configured at commit time, and getting this wrong is invisible until a marker tries to count your work.

### The convention

Every member commits as:

```
Full Name <studentID@student.polytechnic.bh>
```

Set it **repo-locally** so it does not affect your other projects:

```bash
git config --local user.name  "Your Full Name"
git config --local user.email "<studentID>@student.polytechnic.bh"
```

| Member | Name | Student ID |
|---|---|---|
| M1 | Saleh Abdulla | `202300540` |
| M2 | Mohammed Almadhoon | `202401702` |
| M3 | Tasbeeh Saeed | `202305409` |
| M4 | Shahad Ashoor | `202305767` |
| M5 | Fatema Ghareeb | `202304804` |

### Why a `.mailmap` exists

A person can easily accumulate several identities, a personal email from before the convention, a GitHub `noreply` address from merging a PR in the browser, or a typo. Each one splits your commit count in `shortlog`, so you appear to have contributed less than you did.

`.mailmap` fixes the **display** without rewriting history. Add a line per alias:

```
Canonical Name <canonical@email>  Alias Name <alias@email>
Canonical Name <canonical@email>  <alias@email>
```

> ⚠️ **A mailmap is a display layer only.** It does **not** rewrite commits, a raw `git log --format='%ae'` still shows the original address. To see canonical values you must use the mailmap-aware formats (`%aN`, `%aE`, **capital** letter). `git shortlog` is mailmap-aware by default.

### Verify

```bash
git shortlog -sne main                          # one line per member, correct emails
git log main --format='%aN <%aE>' | sort -u     # canonical  (mailmap-aware)
git log main --format='%an <%ae>' | sort -u     # raw        (ignores mailmap)
```

> ⚠️ Use **`main`**, not `--all`. `--all` includes every local ref, and tooling can
> leave extra ones behind, Cline checkpoints (`refs/cline/checkpoints/…`), for
> instance, showed **188** commits where `main` has **184**. Those refs are local and
> never pushed, but they inflate the count a marker would read.

All three lines above should agree on the *people* involved. If the third one shows more identities than the first two, an alias is missing from `.mailmap`, add it.

### 12.2 Attribution, ownership and access are different things

**Principle.** Git commits record the authorship of actual repository contributions — code, tests,
documentation and design-reference preparation. Commit authorship is **distinct** from current feature
ownership, original design authorship, later design modifications, testing responsibility and repository
edit permissions.

| Question | Authority |
|---|---|
| Who implements this feature now, and who tests it? | [`docs/02`](02-FEATURE-LIST-OWNERSHIP.md) §2.3 — the only ownership and tester authority |
| Who drew this frame? | the filename suffix (`_Saleh_`, `_Mohammed_`, `_Shahad_`, `_Tasbeeh_`, `_Fatema_`) — an **attribution indicator**, not proof of every later modification |
| Who authored this contribution? | the commit author, under §12's identity convention |
| Who may edit this path? | `tools/check-lane.sh` — see "Repository access" below |

Five things stay separate and none implies another: **current implementation ownership** (`docs/02` §2.3)
· **assigned testing responsibility** (`docs/02` §7) · **original design authorship** (frame suffix and
design history) · **actual contribution authorship** (Git) · **repository edit access** (the lane guard).

**Where the numbered rules live.** The consolidated project rules — `OWN-01…20`, `TASK-01…18`,
`TRACE-01…10`, `FC-01…20` — are maintained in a single destination,
[doc 24 · Project Rules](24-PROJECT-RULES.md). They are **not** reproduced here, and this section does not
restate them: this section records only how attribution, ownership and access differ from one another.
Doc 24's own status header is the authority for which of its 68 rows are filled, and its §4 lists the
existing material each rule may overlap so that a future rule does not silently become a second source.

#### Repository access

`tools/check-lane.sh` sets `PROJECT_WIDE=1` for the repository **owner (M1)** and for **M3**, each recorded
in the script as approved on **23 Nov 2026**. That grants *file access*; it does **not** transfer feature
implementation ownership, and each member's `FEATURES` still prints their own set.

That setting is a **local script configuration**. It is not evidence of GitHub branch-permission settings,
and it does not prove that every enforcement path is active — branch protection lives on GitHub, not here.

Saleh (M1) remains the repository owner and team leader and **alone** merges into protected integration
branches; the deliberate owner exemption in §3.1 is unchanged. For M3, direct pushes to `develop` and
`main` remain prohibited.

#### Recording newly authored contributions

Actual work newly authored by M3 is recorded under:

```
Tasbeeh Saeed <202305409@student.polytechnic.bh>        GitHub: Tasbeeh37
```

That covers actual contributions to **code, tests, architecture and requirements documentation, design
documentation and design-reference preparation, feature handovers, member implementation reports, master
Cline prompts, and contribution/testing evidence** authored by M3.

**Documentation prepared by M3 for another member's feature is M3's documentation contribution** and is
committed under M3's identity — it is not attributed to the feature's owner. Equally, another member's
original design, code, tests and historical commits are never attributed to M3, nor to whoever later
documented or modified the work. Where design history is asserted, rely on verified design history,
documented evidence and actual Git history.

#### Counting, and what a count proves

Keep three figures distinct and always state the rule beside the number:

| Measure | Means |
|---|---|
| **name-based** — `git rev-list --author="Tasbeeh Saeed"` | commits whose recorded author *name* matches |
| **email-based** — `--author=202305409@student.polytechnic.bh` | commits matching the university identity |
| **verified GitHub attribution** | commits GitHub has linked to an account — needs the API, never a local count |

A name-based count does **not** establish GitHub profile attribution.

#### History survives reassignment

When a feature changes owner, earlier commits, frames, tests and evidence stay attributed to their
authors. Do **not** rewrite, reattribute, delete or revert historical contributions because ownership
changed, and do **not** inflate any count with empty, trivial or duplicated commits.


## 4.2 `design` commits and large ranges (2026-11-30)

**Incident.** Publishing the 402-commit design handover exposed two policy defects at once: **350 legitimate
`design(...)` commits were rejected** because `design` was not an accepted type, and the checker **refused the
range outright** (`RANGE_LIMIT=200`) before evaluating a single commit. The official checker was **not run before
that publication**, which is why both surfaced only in CI.

**Root causes, all confirmed:** the type list in `tools/commit.sh`; the range-size guard; CI loading its rules
through `--rules-ref` (**the base branch**), so a rule change on a feature branch cannot judge that branch; a
test-harness defect that ran the helper outside the fixture repository; a vacuous-pass defect where a fixture with
zero commits returned success; and a **bash syntax error** — an unquoted `)` inside `[[ … =~ … ]]` — that
`bash -n` rejects.

**`design` type.** Allowed subject: `design(Fxx): …`. Permitted paths **only** `docs/design/**` with `.png`,
`.json`, `.md`, `.svg`. Enforced in **both** `tools/commit.sh` and `tools/check-commits.sh`, so a `design` subject
cannot carry code, a symlink or a submodule, and cannot be an empty commit. Renames and copies must have **both**
sides inside the scope.

**Bounded batching.** Ranges are judged in batches of at most **200** commits. Every commit is judged exactly once,
proven by two independent enumerations compared with `cmp`, a uniqueness count, and a `judged exactly once` total.
Any failed batch fails the run; nothing is skipped silently.

**Trusted endpoints.** `--expect-head` must resolve to the range end; `--expect-base-sha` must be an **ancestor** of
the judged base (an advanced base is legitimate); `--expect-base-ref <name>` requires the judged base to be **exactly**
`origin/<name>`; and when `--rules-ref` and `--expect-base-ref` are given together, `--rules-ref` must resolve to the
judged base. A base that does not contain the event's base commit is refused.

**Corrected 2026-11-29 — the sentence that stood here was wrong.** It claimed an advanced base is *accepted*. The
`--expect-base-ref` check is strict equality, so a range based on a commit **older** than `origin/develop` is refused
with `REFUSING: base 'base0' is not origin/develop` (exit 2). The regression suite asserts the opposite. One of the two
is wrong and the choice is **pending** (§4.5, blocker 2). Do not quote an "advanced base is accepted" guarantee until
it is settled.

**Validate before committing, and before pushing:**

```bash
bash tools/check-lane.sh M3                      # your lane
bash tools/commit.sh <path> "type(Fxx): subject" # the commit itself
bash tools/check-commits.sh --range origin/develop..HEAD --branch "$(git branch --show-current)"
```

**Never substitute your own assertions for an official check.** A passing private script is not a passing
repository rule — that is exactly how the 350 rejections reached CI.

## 4.3 Validation evidence — measured, 2026-11-29

| Evidence | Value |
|---|---|
| Published package | `1bb9a86d..86aa8b33` — **402 commits** (350 `design`, 52 `docs`) |
| **Version A** candidate (pre-mode-fix, pre-optimisation) | **`VERDICT: log OK`** — 402 judged exactly once, batches 200/200/2, 0 identity, 0 message, 0 design/mode, 0 exempt, **lane SKIPPED** |
| **Version A** installed | **`VERDICT: log OK`** — 402/402, same counters |
| **Version B** (both-mode fields, batched metadata, trusted CI head) | **NOT YET COMPLETE** — runner reached stage 2; stages 3–4 outstanding. Superseded by §4.5 |
| Object-mode focused suite | **11 passed · 1 failed** — helper symlink PASS (rc=1, mode diagnostic); **helper/gitlink `160000` NOT REACHED** end-to-end (staging refuses before the mode gate on Windows); the checker verifies both `120000` and `160000` |
| Regression suite | 37 pass · 1 pre-fix failure (superseded fixture). Superseded by the 2026-11-29 run in §4.5, which is itself invalidated |

**Checksums of the frozen Version B implementation** — 2026-11-28 values, **superseded**; the current checksums are in §4.5.

```
157d6c022e6048b8010937d87372f4715fef846a13db4fb5d5f9bfe290d4c9ec  tools/check-commits.sh
0fe3bb45a20fe455a2f5096dff483e7798ed47d3dfc668bf928a0d7ad904bb4f  tools/commit.sh
7c08c23f2892a69e8dd51dd17ea3094a4ef5ab708d12f55773eadb1e2b3b367c  .github/workflows/ios.yml
4daad6008a5afb6d960456f1225f8ff8e46ed9e42219028fef4b7e6886e32eee  tools/tests/check-commits.test.sh
```

**Defect found by the object-mode test:** both scripts read only `$1` (old mode) of `git diff --raw`, so an added
`120000` symlink read as `000000` and passed. Both now read `$1` **and** `$2`.

**Runtime.** Version A ≈3 s/commit (≈20 min for 402). Version B batches metadata and caches `.mailmap` identity;
the after-figure is **outstanding** and must not be quoted until the runner reports.

**Status vocabulary:** PASS / FAIL / SKIPPED / NOT REACHED reported separately; a SKIPPED lane is never a PASS.
**Official GitHub CI remains PENDING**; local candidate validation does not establish it.

## 4.4 The three permanent regression commands

Three commands decide whether a change to the commit-hygiene tooling is safe. Commands 1 and 2 are **long-running**
(12–20 minutes); Command 3 takes under a minute. All are run **by hand in an ordinary Git Bash terminal on Windows** —
not from inside an agent session, whose output is lost when the session ends. Each writes its own persistent log
and appends the **actual exit code, runtime and finish time**, so a result can be neither lost nor guessed.

**Do not run two copies of the same command at once.** Command 1 writes its diagnostics to the single shared file
`tools/tests/.out`, so two concurrent Command 1 runs overwrite each other's evidence (Command 3 uses a private temp
file). Fixtures themselves are isolated (`mktemp -d` per run) and the repository is otherwise untouched.

### Command 1 — full commit-hygiene regression suite

```bash
cd /c/Users/ABC/Desktop/IntelligentLearningPlatform || exit 9
unset SUITE_FAST                              # the full suite must not be narrowed
LOG="/c/Users/ABC/AppData/Local/Temp/ccfix/regression-$(date +%Y%m%d-%H%M%S).log"
mkdir -p "$(dirname "$LOG")"
S=$(date +%s)
bash tools/tests/check-commits.test.sh >"$LOG" 2>&1; rc=$?
printf 'RESULT_EXIT=%s\nruntime=%ss\nfinished=%s\n' "$rc" "$(( $(date +%s) - S ))" "$(date -u +%FT%TZ)" >>"$LOG"
printf '\nlog=%s\nexit=%s\n' "$LOG" "$rc"; tail -4 "$LOG"
```

Pass condition: the tail reads `RESULT: <n> passed, 0 failed` **and** `RESULT_EXIT=0`. Measured 2026-11-29: **1114 s**
for the then-current file. For a quick affected-case run only, `SUITE_FAST=1 bash tools/tests/check-commits.test.sh`
skips the 199/201/205-commit fixtures and prints `SKIP` for each; that is stated coverage, never a pass, and never a
substitute for this command. The suite copies the checker and helper into throw-away fixture repositories, so it exercises
the two files in `tools/`, not the fixtures.

### Command 2 — PR #167 commit-range validation

```bash
cd /c/Users/ABC/Desktop/IntelligentLearningPlatform || exit 9
git fetch --no-tags origin develop feat/ios-native-polish
BASE=$(gh pr view 167 --json baseRefOid -q .baseRefOid)
HEAD_SHA=$(gh pr view 167 --json headRefOid -q .headRefOid)
LOG="/c/Users/ABC/AppData/Local/Temp/ccfix/pr167-$(date +%Y%m%d-%H%M%S).log"
mkdir -p "$(dirname "$LOG")"
S=$(date +%s)
{ echo "base_sha=$BASE"
  echo "head_sha=$HEAD_SHA"
  echo "total=$(git rev-list --no-merges --count "$BASE..$HEAD_SHA")"
  echo "distinct=$(git rev-list --no-merges "$BASE..$HEAD_SHA" | sort -u | wc -l | tr -d ' ')"
  bash tools/check-commits.sh --range "$BASE..$HEAD_SHA" --branch feat/ios-native-polish \
    --expect-head "$HEAD_SHA" --expect-base-sha "$BASE" --expect-base-ref develop
  echo "CHECKER_EXIT=$?"
} >"$LOG" 2>&1
printf 'runtime=%ss\nfinished=%s\n' "$(( $(date +%s) - S ))" "$(date -u +%FT%TZ)" >>"$LOG"
PKG=1bb9a86d72e38b14327f86f7190eaa7d6410b973   # the published 402-commit package base
# the checker colourises its output: strip ANSI first, or every SHA is read as a miss
sed 's/\x1b\[[0-9;]*m//g' "$LOG" | awk '$1 ~ /^[0-9a-f]{12}$/ && ($2 == "ok" || $2 ~ /^FAILED:/) {print $1}' | sort > "${LOG%.log}.judged"
git rev-list --no-merges "$PKG..$HEAD_SHA" | cut -c1-12 | sort -u > "${LOG%.log}.pkg"
echo "package $PKG..$HEAD_SHA : $(wc -l < "${LOG%.log}.pkg") commits"
echo "package commits NOT judged in this run: $(comm -23 "${LOG%.log}.pkg" "${LOG%.log}.judged" | wc -l | tr -d ' ')  (must be 0)"
printf '\nlog=%s\n' "$LOG"; tail -12 "$LOG"
```

Why these options, and not `--rules-ref`:

- **The endpoints are read from PR #167, not assumed.** On 2026-11-29 `gh pr view 167` reported base
  `4a7ab1b31c2bf67f181890d9968e40afe1a89c5a` — identical to `origin/develop` **and** to the merge-base, so the PR base has
  not advanced — and head `86aa8b33631e70aec30c318efb7e6f0ccfd19910`, giving **779** non-merge commits, **779** distinct.
- **`--rules-ref` is deliberately omitted.** This pull request *changes* the rules, so the range must be judged with the
  working tree's vocabulary. Adding `--rules-ref origin/develop` makes the checker exit **2** before it judges a single
  commit (`DESIGN_PATHS missing … failing closed`), because the base commit's `tools/commit.sh` predates the `design`
  type. That is a measured defect in the CI step, not in this range — §4.5 blocker 3.
- `--expect-base-ref develop` requires `origin/develop` to be **exactly** `$BASE`. If develop has moved, the run refuses
  on purpose: re-read `gh pr view 167` and re-derive the endpoints. Do not widen the range to make it pass.
- Measured 2026-11-29: **709 s**, 4 batches, 779 judged exactly once.
- **The 402-commit package is proved inside this run, not beside it.** `1bb9a86d..HEAD` is a subset of `$BASE..$HEAD_SHA`,
  and the last three lines of the block assert that every one of those 402 SHAs appears as a judged line in this same log.
  When that count is `0`, a separate 402-commit run adds nothing and must not be run.

A result is a result only when the log contains both the `VERDICT:` line and the `CHECKER_EXIT=` line. A run that only
shows commit lines has not finished — that is exactly how earlier sessions mis-reported this check.


### Command 3 — trusted-policy and allowlist suite (under a minute)

```bash
cd /c/Users/ABC/Desktop/IntelligentLearningPlatform || exit 9
LOG="/c/Users/ABC/AppData/Local/Temp/ccfix/rules-ref-$(date +%Y%m%d-%H%M%S).log"
mkdir -p "$(dirname "$LOG")"
S=$(date +%s)
bash tools/tests/rules-ref.test.sh >"$LOG" 2>&1; rc=$?
printf 'RESULT_EXIT=%s\nruntime=%ss\nfinished=%s\n' "$rc" "$(( $(date +%s) - S ))" "$(date -u +%FT%TZ)" >>"$LOG"
printf '\nlog=%s\nexit=%s\n' "$LOG" "$rc"; tail -3 "$LOG"
```

Pass condition: `RESULT: <n> passed, 0 failed` and `RESULT_EXIT=0`. Measured 2026-11-29: **17 assertions, 0 failed**,
exit 0. It proves the properties in §4.6.2: an exemption recorded on the trusted ref is honoured, an exemption added
on the feature branch is ignored, a legacy trusted policy judges instead of aborting, an allowlisted design subject
still cannot escape a missing scope, and a policy that accepts `design` without `DESIGN_PATHS` is refused.

## 4.5 Measured state — 2026-11-29 (Task 1.10, final)

**Frozen candidate:** the six commit-hygiene files and the CI workflow at the checksums below. Nothing in the table was
measured on another version unless the row says so.

| Check | Result | Status |
|---|---|---|
| `bash -n` on the five scripts | 5 of 5, exit **0** | PASS |
| `git diff --check` (with `--no-pager`) | exit **0**, no whitespace errors | PASS |
| `tools/verify-docs.py` — tracked content only | exit **0**, `broken internal links : none`, `VERDICT: ALL CHECKS PASSED` | PASS |
| `tools/verify-docs.py` — whole local directory | exit **1**, 586 broken links, **all** under untracked `docs/design/_fresh/**` | local scratch only |
| Trusted-policy suite (`4a71d0b3…`) | **17 passed · 0 failed**, exit **0**, 35 s | PASS |
| Object-mode suite (`48e4a70b…`) | **11 passed · 0 failed**, exit **0**, 7 s | PASS |
| Regression suite, `SUITE_FAST=1` (`8484dd77…`) | **55 passed · 0 failed**, exit **0**, 176 s; 3 fixtures SKIPPED | PASS except the three skipped |
| Regression suite, full **Command 1** (`8484dd77…`) | **71 passed · 0 failed · 0 skipped**, exit **0**, **2025 s** | **PASS** |
| PR #167 range, candidate policy (`e71f5d81…`) | **`VERDICT: log OK`** — 779 judged once, 0 identity / 0 message / 0 design-mode / 0 exempt, exit **0**, **757 s** | **PASS** |
| 402-commit package, inside that run | **402 of 402 present, 0 missing, 0 duplicated** (ANSI-stripped membership) | **PASS** — no separate run needed |
| Official trusted-policy CI | not run | **PENDING — blocked by D-2** |

**D-1 applied 2026-11-29 (D-1129-12).** `ci` is accepted by the helper and by the checker; `tools/check-commits.sh`
needed no edit because it reads `CONV_RE` from `tools/commit.sh`. Coverage added: `ci` in the type loop, a `ci(ios)`
commit using the exact published subject shape, and an unlisted-type rejection (`build(ios): …`) through both the helper
and the checker. The vocabulary stays closed.

**Validation completed on the frozen candidate (2026-11-29, Tasks 1.9–1.10).** Both long runs finished against
exactly the checksums above. Each log records the candidate checksums at start **and** at end — identical — and
they were independently re-checked with `sha256sum -c` (6/6 OK). Logs: `…\Temp\ccfix\t19-suite.log`
(`RESULT: 71 passed, 0 failed`, `RESULT_EXIT=0`, 2025 s) and `…\Temp\ccfix\t19-pr167.log`
(`VERDICT: log OK.`, `CHECKER_EXIT=0`, 757 s). What that establishes is **local candidate validation**: the branch’s
own policy applied to the branch’s own commits. It is **not** official trusted-policy CI, which judges the same
commits with `origin/develop`’s policy and cannot pass until D-2 lands (§4.6.2).

### Workflow defect fixed 2026-11-29 — `JUDGE_HEAD` on the push path

The `pull_request` branch set `JUDGE_HEAD`; the `push` branch never did, and `--expect-head "$JUDGE_HEAD"` then aborted
with `JUDGE_HEAD: unbound variable` under `set -u` **before a single commit was judged**. That is why, on `19230b77`,
one of the two runs died at the step's line 26 while the other reached the checker and reported the legacy-policy
dependency. Do not read the two red runs as one cause.

Both paths now initialise `JUDGE_HEAD` and validate it with `git cat-file -e` before any use, `BASE_REF`/`HEAD_REF`/
`REF_NAME` are read as `${VAR:-}` so a missing event variable fails closed with a message instead of an unbound-variable
crash, and `--expect-base-ref` is passed **only** on the `pull_request` path — on push the judged base is the
merge-base, not `origin/$BASE`, so that assertion would refuse as soon as `develop` advances.

Verified at runtime, not by `bash -n`: push, pull_request and unset-variable executions behave as described; a wrong
`--expect-head` still exits 2 (`REFUSING: range ends at …`) and a non-tip `--expect-base-ref` still exits 2
(`REFUSING: base … is not origin/develop`).

### Maintenance items — non-blocking, deliberately deferred

1. **The 199- and 201-commit fixtures run twice in full mode.** `SIZES=(0 1 199 201)` plus a second
   `for n in 199 201` inside the `SUITE_FAST` `else` branch: the log shows `range of 199` at lines 153–155 **and**
   168–170, and `range of 201` at 160–163 **and** 175–178. Seven duplicate assertions (71 instead of 64) and
   2025 s instead of roughly 1400 s. Nothing fails — it is waste. Fixing it changes a frozen file, so it needs a
   re-freeze and one re-run; that is why it is deferred rather than done here.
2. **Cosmetic policy header.** The line prints `design scope declared` immediately followed by the scope regular
   expression, so it renders as one run-on value: `${DESIGN_PATHS:+declared}` is followed by the regex instead of
   standing alone. The information is right, the rendering is not. Same re-freeze cost as item 1, so both are
   deferred together.
3. **The checker colourises its output.** Anything that parses its log must strip ANSI first; Command 2 now does
   (`sed 's/\x1b\[[0-9;]*m//g'`). The first attempt at the 402-subset check reported all 402 SHAs missing before
   that was fixed.

**Checksums of the frozen candidate** — full manifest of every script under `tools/` is
`…\Temp\ccfix\t18-manifest.txt`. Verify these before quoting any figure above:

```
e71f5d811810d6a0c6f5dff7c3bafe3adc526e095c10827a55750867c5f3879c  tools/check-commits.sh
675215c67b69694deec3c4f10184b1bff1173d5be160a676ecdc1f9d248df8f7  tools/commit.sh
8484dd77a000f3b5895fd57ff10788a39a694f4152670b71882d655f2a083cfb  tools/tests/check-commits.test.sh
48e4a70b2437049108a5b53cb6a796e58324da6345f9035a74c0730ad55c9f5b  tools/tests/object-mode.test.sh
4a71d0b39c7805509e82ecf036ee3910d2af808717cfe8cea6814370a518d2a6  tools/tests/rules-ref.test.sh
7c08c23f2892a69e8dd51dd17ea3094a4ef5ab708d12f55773eadb1e2b3b367c  .github/workflows/ios.yml
```

**Candidate policy is not trusted policy.** Commands 1 and 2 judge with the **working tree** policy — the one this branch
proposes. Official CI judges the same commits with the **trusted** policy of `origin/develop` (`--rules-ref`). Until D-2
puts that policy on `develop`, a green Command 2 does **not** imply green CI, and a red CI does not imply the branch is
wrong. They answer different questions, and both have to be reported.

### Blockers and decisions

1. **RESOLVED — `ci` type.** Approved 2026-11-29 (D-1129-12) and applied; `8a7d58bf` now passes under the candidate
   policy with no history rewrite and no commit-specific exemption.
2. **RESOLVED — advanced base.** The assertion matches the documented contract (strict equality, plus the accepted case).
3. **PENDING (maintainer) — policy activation on `develop`.** D-2, outside this branch's authority: §4.6.2. No
   protected-branch, integration or CI operation was performed.
4. **RESOLVED — the symlink fixture** (real `120000`) **and trusted-policy compatibility** (allowlist read from the rules
   ref, legacy policy judges instead of aborting, design-without-scope refused).
5. **PENDING — Command 1 and Command 2 on the frozen files**, and official GitHub CI.
6. **PENDING — untracked scratch.** 2694 untracked paths, none ignored (§4.5 above).

## 4.6 The `ci` type and trusted-policy activation

### 4.6.1 `ci` as a supported Conventional Commit type (APPROVED 2026-11-29 — APPLIED)

**Status: approved by Tasbeeh Saeed and applied in this branch.** `ci` is a standard Conventional Commit type, and this
repository already contains a published commit that uses it; neither the helper nor the checker accepted it, so that
commit failed the rule it was written under. Adding `ci` is a vocabulary expansion, not a relaxation: `ci` commits carry
no design scope, are still identity-checked, still refused if they touch a secret, still counted per batch, and still
lane-checked. No historical commit was rewritten and no commit-specific exemption was created.

The change, if approved, is one policy line plus the documentation that must agree with it:

| File | Change |
|---|---|
| `tools/commit.sh` | `CONV_RE` gains one alternative, `ci`, immediately after `design`, so the type list reads feat fix test docs design ci refactor chore style perf |
| `tools/commit.sh` | the `check_message` help line lists `ci` among the types |
| `tools/check-commits.sh` | **no change**: it reads `CONV_RE` from `commit.sh`, so one edit governs both |
| `tools/tests/check-commits.test.sh` | the type loop becomes `feat fix test docs ci refactor chore style perf` |
| `docs/12` §4, `CONTRIBUTING.md`, `docs/24` | the accepted-type lists gain `ci` |

Effect: `8a7d58bf` now passes without rewriting history and without a commit-specific exemption. The alternative — naming
that one commit in `tools/commit-hygiene-allowlist.txt` — would be narrower, but leaves the vocabulary wrong for the next
`ci` commit. Applied in: `tools/commit.sh` (`CONV_RE` and the help line), `tools/tests/check-commits.test.sh` (type loop,
a `ci(ios)` case that reproduces the published subject, and an unlisted-type rejection case), `CONTRIBUTING.md`, §4 above,
`docs/24`, and `docs/20` D-1129-12.

### 4.6.2 Activation on `develop` (DEPENDENCY — not performed here)

CI judges with `--rules-ref "origin/$BASE"`, and the policy at base `4a7ab1b3` predates the `design` type. That is the
whole dependency: **a branch cannot be judged by a policy that has not landed.** With the compatibility fix CI no longer
aborts — it reports each `design(...)` commit as a message failure under the trusted rule and stops, which is the correct
answer rather than a crash.

Closing it needs the policy itself on `develop`, which is a protected branch:

- **Option A (one small PR):** `tools/commit.sh`, `tools/commit-hygiene-allowlist.txt` and the tests merge to `develop`
  first; #167 then judges itself against the new trusted policy. This keeps `--rules-ref` intact.
- **Option B:** #167 is split, so the policy lands as its own pull request before the 402-commit package.

Either needs the repository owner (M1) and team approval. **No protected-branch operation, force-push, history rewrite or
CI change was performed.** Do not "solve" this by dropping `--rules-ref`: a pull request that changes a rule would then
decide whether that rule applies, which is exactly what the flag prevents.

Two properties are now enforced by `tools/tests/rules-ref.test.sh` and must stay true after activation: an exemption
recorded on the trusted ref is honoured, and one added on the feature branch is not.
