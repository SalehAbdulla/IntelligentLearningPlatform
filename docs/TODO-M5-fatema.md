# TODO — Fatema Ghareeb · M5 · `202304804`

> **Hand this entire file to your AI coding agent.** It is self-contained: identity,
> the rules, your features, your open TODOs, the git protocol, and the definition of
> done. Created 14 Oct 2026, the day Fatema joined the group.
>
> Companion reading (the agent should open these): [doc 12](12-GIT-WORKFLOW.md) for the
> git contract, [doc 13](13-PER-MEMBER-TASKS.md) for the starter briefs,
> [doc 02](02-FEATURE-LIST-OWNERSHIP.md) §2, §4 and §7 for ownership and the test rotation,
> [doc 14](14-COLLEAGUE-AI-AGENT-PROMPTS.md) §2 for the lane map, and
> **[CONTRIBUTING.md](../CONTRIBUTING.md)** for the full guide: setup, conventions,
> testing, evidence, troubleshooting and VIVA readiness.
> **Registers:** decision status in [doc 20](20-DECISION-REGISTER.md) · feature seams in [doc 21](21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](23-TASK-ID-REGISTER.md) · project rules in [doc 24](24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.

---

## ⚑ 28 Oct 2026 — 22 commits, CI green, and no pull request. This is the only thing between your work and your mark.

**Verified against the remote today:**

| What | Measured |
|---|---|
| Your branch | `feat/F17-recall-space` — **22 commits**, authored 24–27 Oct, **16 files, +2,866**: F16's append-only moderation log and its `GroupChatViewModel` moderation seam, F17's `RecallSpaceViewModel` and `RecallSessionViewModel`, and **five test files** |
| Your CI | **your last two runs passed**, on 27 Oct — after eight red or cancelled runs on 26 Oct, so the branch is green *now* |
| Your PR | **none exists.** `gh pr list --head feat/F17-recall-space` returns only **#86**, merged on 15 Oct — and that was **M1's scaffolding on the same branch**, so it contains none of your work |
| Your merge | **clean.** `git merge-tree --write-tree origin/develop origin/feat/F17-recall-space` reports **no conflicts**, so nothing needs fixing first |

**That is the whole gap.** The feature exists, the tests exist, the CI is green — and because no pull request exists, none of it is reviewable, mergeable, or visible to anyone who is not already looking at the branch.

**Do this first, today — one command, about ten minutes:**

```bash
gh pr create --base develop --head feat/F17-recall-space --fill
gh pr checks --watch
```

Then **post the link in the group chat**: `develop` requires **one approving review**, and nobody can review a pull request that does not exist.

**Then, in the same week:**
- `research/sprints/sprint-2/fatema-contribution.md` is still an **empty template**. One row per session, each pointing at the real commit — that file is what the **10% Sprints mark** is read from, and it cannot be back-filled at the end without reading as fabricated.
- You are the **named tester** for **F01, F05 and F13**, and `research/testing/` holds **no log from you**. One log per feature, from a real run.
- Your cheat sheet (`research/cheatsheets/fatema.md`) is **already filled and dated** — the only one that is. Keep it current to the freeze.

---


## ⚡ The four things that actually go wrong — read this before anything else

**Every problem a member has hit so far has been one of these four.** They take ten minutes to get
right, and they are what the Sprints mark — **10%, assessed individually** — is read from.

| # | Do this | **Not** this | What goes wrong otherwise |
|---|---|---|---|
| **1** | `git config --local user.email "202304804@student.polytechnic.bh"` | your GitHub or personal email | A commit under an address that is not your student address is **invisible to `git shortlog`** — the work exists and counts for nobody |
| **2** | `bash tools/new-branch.sh feat/F17-recall-space` | `git switch -c` by hand | The tool branches from **current `develop`** and refuses an invalid name. A hand-made branch was once **84 commits behind** `develop`, carried 32 unrelated merge commits, and had uppercase in its name that no tool would accept |
| **3** | `bash tools/commit.sh <file> "feat(F17): …"` | `git commit -m "…"` | The tool refuses a non-conventional message, refuses `main`/`develop`, and scans for secrets. Messages like `configure view` and `updates` have been committed by hand instead, and none of them survive the rubric |
| **4** | `gh pr create --base develop --fill` **the same day** | leaving it local and pushing later | **CI runs on every push to a feature branch now**, so a broken push goes red in ~11 minutes. A branch with **no PR** is invisible: one member's did not compile for hours and nobody knew |

> **The one-line version:** *set your identity, branch with the tool, commit with the tool, open the
> PR.* In that order, every time.

> **And expect your PR to sit "blocked" until it has one approving review.** `develop` requires it
> ([doc 12 §3.1](12-GIT-WORKFLOW.md)) and GitHub will not let you merge it yourself. **That is the
> process working, not a rejection.** Post the link in the group chat and it gets reviewed — but plan
> for the review to take a day, so a PR opened the night before a deadline will not be merged by it.

> **You are the newest member, so this matters most for you:** your evidence cannot be created at the
> end of the project. One real commit a week, under your own name, beats a sprint's worth in December.

---

## 0.0 First, two minutes of setup — you cannot push until this is done

**Your GitHub access is already in place.** Verified against the GitHub API on **14 Oct 2026**:
`FatemaGhareeb` is an **accepted collaborator with write access** on
`SalehAbdulla/IntelligentLearningPlatform`, so nothing is blocking you. (M2 and M4 are still
pending — that is their problem, not yours, and it is tracked as [doc 09](09-RISKS-OPEN-QUESTIONS.md) R23.)

So all you have to do is clone and set your identity:

```bash
gh auth status                        # confirm you are signed in as FatemaGhareeb
git clone https://github.com/SalehAbdulla/IntelligentLearningPlatform.git
cd IntelligentLearningPlatform
git config --local user.name  "Fatema Ghareeb"
git config --local user.email "202304804@student.polytechnic.bh"
python3 tools/verify-docs.py          # proves the clone is complete
```

> **Set the identity repo-locally and exactly as above.** It is the identity the marker reads
> `git log --author="Fatema"` against, and `.mailmap` already canonicalises it. Committing
> under anyone else's identity is treated as fabrication.

Your access is **write**, deliberately: a pull request is required on `main` and `develop` for
every member, and only the repository owner is exempt from admin enforcement
([doc 12 §3.1](12-GIT-WORKFLOW.md)).

---

## 0. THE TWO RULES THAT KEEP US OUT OF CONFLICT — read this before anything

Four members will run AI agents against this repository **at the same time**. Two things must
never happen, because both cost the team marks and hours:

1. **Working on `main` or `develop`.** Both require a pull request, so a direct push from your
   account is *rejected by GitHub*. Work on a branch of your own, always.
2. **Editing a file that belongs to someone else.** That is what produces merge conflicts.
   Your lane below is exact, and there is a script that enforces it.

### Rule 1 — your own branch, and only two branch names

One branch **per feature**, branched from `develop`. Only these patterns are yours:

```
feat/F16-<slug>    feat/F17-<slug>
```

```bash
bash tools/new-branch.sh feat/F16-moderated-group-chat
bash tools/new-branch.sh feat/F17-recall-space
```

Never `git switch develop` to "just quickly fix something". Never `git push origin main`.

### Rule 2 — your own files

**You may modify these, and nothing else:**

| Area | Yours |
|---|---|
| **F17 — everything in these directories** | `Core/Recall/` · `Features/Recall/` |
| **F16 — the moderation model and its screens** | `Core/Groups/Moderation/` · `Features/Groups/Moderation/` |
| **F16 — the two chat files you extend** | `Features/Groups/GroupChatView.swift` · `GroupChatViewModel.swift` |

> **Corrected 22 Oct 2026 — your lane used to be TWO FILES, and that was a defect.** `Core/Recall/RecallQueue.swift`,
> `RecallSettings.swift` and `Core/Groups/Moderation/GroupModeration.swift` **already existed** but
> appeared in your lane only under *"new files"* — and the guard's new-file rule means *"does not
> exist yet"*. So **every file your five open TODOs live in was refused to you**: you would have hit
> `OUT OF LANE` on your first commit, exactly as M3 hit it on the Coach screens. Your lane is now
> the **directories** your two features live in, existing files and new files alike. An audit of the
> whole tree the same day found **167 of 394 app files were in no lane at all**; that is fixed, and
> the count is now zero.

**You may add NEW files** inside:

```
ios/StudyForge/StudyForge/Core/Groups/Moderation/      ← F16 model, policy, stores
ios/StudyForge/StudyForge/Core/Recall/                 ← F17 queue, settings, engine
ios/StudyForge/StudyForge/Features/Groups/Moderation/  ← F16 screens
ios/StudyForge/StudyForge/Features/Recall/             ← F17 screens
ios/StudyForge/StudyForgeTests/                        ← your test suites
```

**The one boundary to respect:** in `Core/Groups/` and `Features/Groups/`, M4 owns the top
level and **you own only the `Moderation/` subdirectory** (plus the two chat files above).
Do not add a file directly into `Core/Groups/` or `Features/Groups/`.

**Shared files** — anyone may touch these, but keep the change to **1–2 lines** and rebase
`develop` immediately before pushing:

- `ios/StudyForge/StudyForge/App/AppContainer.swift`
- `ios/StudyForge/StudyForge/Resources/en.lproj/Localizable.strings`
- `ios/StudyForge/StudyForge/Resources/ar.lproj/Localizable.strings`

If you touch a `.strings` file you **must** run `python3 tools/check-strings.py` (English and
Arabic key parity — 912 keys once PR #134 lands, 910 until then) before pushing.

**Off limits, always:** `docs/`, `deliverables/`, `backend/`, `tools/`, `.github/`,
`README.md`, `.mailmap`, and `ios/StudyForge/StudyForge.xcodeproj/` (nobody touches the
project file, ever — the folder is a `PBXFileSystemSynchronizedRootGroup`, so adding a new
`.swift` file does **not** require touching it).

**Enforce it, do not trust it:**

```bash
bash tools/check-lane.sh M5
```

Exit 0 = safe to commit and push. Exit 1 = stop and fix.

---

## 1. What you own

| | |
|---|---|
| **Handle** | M5 |
| **Features** | **F05** Quiz Generation & Analytics · **F12** Admin Content Management & Moderation · **F16** Admin-Moderated Group Chat · **F17** Active Recall Space |
| **Groups** | **M-H** (F05 + F17) · **M-I** (F12 + F16) |
| **Designated tester for** | **F06** (M3's study plan) · **F07** (M3's progress) · **F13** (M3's payments) — groups **M-D** and **M-E** |
| **Figma frames** | **F16/F17 carry no frame with your name.** Those frames — screens `142`–`154`, their dark variants and wireframes — were drawn by **M1 (F16)** and **M3 (F17)** and are credited to whoever drew them. **F12's frames were drawn by M4.** See [doc 03](03-SCREEN-INVENTORY.md) for the screens and who drew each frame |
| **Team role** | Recall, Admin & Content lead |

You own **four** features. **F16 and F17 are net-new** — each brings its own Swift module, frame
group, security rules and tests. **F12 arrived on 23 Nov 2026** from the submitted Figma
allocation (from M4); it already has working code and tests, so your work is
to review, extend and own it rather than author from scratch — the legitimate route described in
[doc 13 §0](13-PER-MEMBER-TASKS.md). You also carry a two-group testing rotation.

> **Realigned 1 Dec 2026 — read before acting.** **F04 moved to M2** (it was always his code) and
> **F05 was transferred to you**. **F05 is *not* net-new**: it is **M2's 91 commits** plus M1's 17, and it is
> **partially unmerged** — `Features/Quizzes` has only **6 files on `develop`** while the richer surface lives in
> the stacked PRs **#169 ⊂ #170 ⊂ #168**, all authored by `mohdalmadhon` and all targeting `main`.
> **PR #170 stays his.** Your job is to **review it, find and fix a real defect, run and extend its tests, document
> it and demo it — not to rebuild it.** Full brief: [handover/members/M5-FATEMA.md §1.2](handover/members/M5-FATEMA.md),
> and the [transition record](25-OWNERSHIP-TRANSITION-2026-12-01.md) §4.
>
> ⚠️ **Workload, stated honestly.** You now hold the **largest** register (F05 + F12 + F16 + F17) with a
> **5 Dec 2026 submission** — four days after the change. F16 has **no UI in the baseline** and F17's
> `Features/Recall` **does not exist yet**. This is **not** a balanced load; **escalate it to Saleh early.**
>
> **Your lane is unchanged** — `tools/check-lane.sh M5` still grants exactly what it granted before, because
> access-control changes need **separate approval** ([doc 02 §2.1](02-FEATURE-LIST-OWNERSHIP.md)).

### F05 · Quiz Generation & Analytics (P0 — **inherited, do not rebuild**)

- **What exists:** `Features/Quizzes` — 6 files on `develop` (`QuizListView`, `QuizListViewModel`,
  `QuizGenerateView`, `QuizGenerateViewModel`, `QuizTakeView`, `QuizTakeViewModel`) + `Core/Quizzes`.
- **What exists only in the unmerged stack:** `QuizSessionView`, `QuizBuilderScreen`, `QuizSessionViewModel`,
  `QuizQuestionShaper`, scorecard, insights, attempt log, review view, `Quizzes.strings`, and the suites
  `QuizSessionViewModelTests`, `QuizSessionTimingTests`, `QuizQuestionShaperTests`, `QuizzesHomeViewModelTests`.
- **Where:** stacked PRs **#169 ⊂ #170 ⊂ #168**, authored by `mohdalmadhon`, all targeting `main`.
- **Author:** **M2 Mohammed — 91 commits** (plus 17 by M1). **You authored none of it.**
- **Do not:** rebuild, delete, re-author, retarget or merge #170. Merging is **Saleh's** (`D26`).
- **Do:** read it, run its tests, **fix one real defect**, extend coverage, document, demo, and write your
  `research/testing/` log.
- **Screens:** 10 — E01–E09 + E08b. **Tasks:** `T-F05-01`…`03` ready; `T-F05-04` **blocked** on decision **C01**.

### F16 · Admin-Moderated Group Chat (P0)

**What it is.** Every group's chat carries a **permanent moderator** — an admin who is always a
member of the space, cannot be removed by the group owner, is visibly badged in the member list
and the message list, and can moderate any message.

**Flow.** Open a group's chat → the admin presence banner and shield badge render → post and
read messages → the moderator pins an announcement → long-press any message → **Hide for
everyone / Delete / Pin / Flag** → a reason sheet is captured → the message is replaced by a
"Removed by a moderator" tombstone → the action is written to the append-only audit log.

**Edge cases you must handle.** The group owner tries to remove or demote the moderator
(refused, with the reason shown) · the moderator hides a message while a member is typing ·
the member is muted or slow-mode is on · a moderation action is taken offline (queues, resolves
on reconnect) · a message that is already hidden is reported.

**Data.** `groups/{id}/messages/{msgId}` (gains `hiddenAt`, `hiddenBy`, `hiddenReason`,
`pinnedBy`) · `groups/{id}/moderation/{actionId}` · `groups/{id}/members/{uid}` (the moderator
role) · `auditLog/{id}`.

### F17 · Active Recall Space, Anki-style (P0)

**What it is.** A single **Recall Space** that gathers everything due across **every** deck —
Anki's "Study"/filtered-deck idea — with the mechanics the current per-deck review (F04) does
not have: **learning steps** (1m → 10m) before a card graduates, **daily limits** (new
cards/day, max reviews/day), the **new / learning / young / mature** card states, and
**retention, heatmap and streak** statistics.

**Flow.** Open the Recall Space → the due-today queue is built across every deck → counts are
shown by card state → optionally filter by deck or tag → start the session → reveal → rate
Again / Hard / Good / Easy with the next interval shown → learning steps graduate the card →
session summary → retention, heatmap and streak update.

**Edge cases you must handle.** Nothing due (show the next due time) · the daily new-card or
review limit is reached · a learning card answered Again returns to step 1 · a card is deleted
by another screen mid-session · the daily limits or learning steps change mid-session · offline.

**Data.** `decks/{id}/cards/{cardId}` (the `sr` state gains `learningStep`) ·
`recallSettings/{uid}`.

> **The one hard constraint on F17.** The SM-2 scheduler in
> `Core/Scheduling/SpacedRepetition.swift` is **hand-written, pure and tested**, and it is the
> single source of truth for intervals. F17 **calls** `SpacedRepetition.nextState`; it must
> **never** copy, re-implement or duplicate that maths. If you believe it needs to change,
> say so first — it is M2's headline "written by hand" evidence and F04 depends on it.
> F17 also gets **its own** `RecallSessionViewModel`; do **not** edit
> `Features/Flashcards/FlashcardReviewViewModel.swift`, which belongs to M2.

---

## 2. Your open TODOs

Run `bash tools/todos.sh M5` for the live list. Each task is marked in the code as
`// TODO(M5 · Fxx):` with a `// Done when:` acceptance line. The starting set:

- `Core/Groups/Moderation/GroupModeration.swift` — the moderator model and the
  "cannot be removed" policy (F16)
- `Core/Recall/RecallQueue.swift` — the cross-deck due-today queue and its state counts (F17)
- `Core/Recall/RecallSettings.swift` — learning steps and daily limits (F17)

Delete each marker in its own commit when the `Done when:` line is genuinely satisfied.

---

## 3. The git protocol — the tutor's stated requirement

```bash
bash tools/new-branch.sh feat/F17-recall-space     # from an up-to-date develop
# ... make ONE logical change ...
bash tools/check-lane.sh M5                        # must exit 0
bash tools/commit.sh --push \
  ios/StudyForge/StudyForge/Core/Recall/RecallQueue.swift \
  "feat(F17): build the cross-deck due-today queue"
```

Rules, from [doc 12](12-GIT-WORKFLOW.md):

1. **Never** commit to `main` or `develop`. `tools/commit.sh` refuses, and GitHub rejects it.
2. **One file per commit.** `tools/commit.sh` warns if you bundle more than one.
3. **Conventional Commit messages only** — `feat(F17): …`, `test(F16): …`, `fix(F16): …`.
   A message like `update` or `wip` is rejected.
4. **Push every day you work.** A single commit dump at the deadline reads as fabricated.
5. **Open a pull request** when the feature works: `gh pr create --base develop --fill`.
6. Disclose AI use in the PR body, and never commit a secret
   (`tools/commit.sh` scans for keys).

---

## 4. Verification commands — run these before you say "done"

**Always these, on any machine** (they are Python and bash, so they work on Windows):

```bash
bash tools/check-lane.sh M5            # lane is disjoint
bash tools/todos.sh M5                 # your open count has dropped
python3 tools/verify-docs.py           # docs still consistent
python3 tools/check-strings.py         # only if you touched .strings or .stringsdict
```

### If you are on a Mac

```bash
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'platform=iOS Simulator,name=iPhone 17' build

xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

### If you are on Windows — **CI is your build machine**

**Xcode is macOS-only, so `xcodebuild` cannot run on your machine at all.** Do not try to
install it; there is no Windows version and no emulator that runs an iOS Simulator. Push your
branch instead — CI builds and tests it on a real macOS runner, for free.

```bash
git push                         # CI starts automatically
gh pr checks                     # THE VERDICT
```

The suite is **808 tests in 128 suites**, and your change should raise that number. If CI is red:

```bash
gh run view <run-id> --log-failed              # the failing steps
gh run download <run-id> -n xcodebuild-log     # the raw log, when that is not enough
```

> **Never write "the build passes" unless `gh pr checks` says so.** Quote the CI result or say
> that CI has not run yet. An AI agent will happily tell you something works because the code
> looks right, and that is the one claim this project's evidence cannot afford.

**Full guide for a Windows machine, written for your agent to read:**
[`docs/18-WINDOWS-CONTRIBUTING.md`](18-WINDOWS-CONTRIBUTING.md).

Tests use **Swift Testing** (`@Suite` / `@Test`), never XCTest. Follow the existing suites in
`ios/StudyForge/StudyForgeTests/`.

---

## 5. My evidence — this is 10% of my mark, per person

| Artefact | What goes in it |
|---|---|
| `research/sprints/sprint-2/fatema-contribution.md` | one row per work session, with the commit hash. Fill it in within 24 hours of the work. **Never back-fill a whole sprint in one go**, and never claim more than the commits show |
| `research/testing/F01-fatema.md`, `F05-fatema.md`, `F13-fatema.md` | test logs. **You are the primary tester for F01, F05 and F13** — nobody tests a feature they developed. Record the exact steps you ran, the observed result, any defect found, and whether it is fixed. Finding a real defect beats a clean pass, but never invent one |
| `research/reviews/*` | notes on the AI-generated code you reviewed and corrected |
| `research/cheatsheets/fatema.md` | keep the quick-reference current for F16 and F17 |
| The Figma file | frames **142–154** (groups N and O) carry **M1's and M3's** names, not yours — you own the features, they drew the frames |

`research/testing/` and `research/reviews/` may not exist yet — create them, and name files
distinctly (e.g. `F01-fatema.md`) so nobody collides.

---

## 6. Rules of engagement

- **Stay in my lane** (§0). `Features/Groups/GroupChat{View,ViewModel}.swift`,
  `Core/Groups/Moderation/`, `Core/Recall/`, `Features/Groups/Moderation/`,
  `Features/Recall/`, and `StudyForgeTests/`.
- **Do not edit `docs/`, `deliverables/`, `backend/`, `tools/`, or the `.xcodeproj`.**
- **Do not edit the Figma file** — M1 owns it. If you find a design or accessibility problem
  there, write it up in `research/reviews/` and report it.
- **Do not edit `Core/Scheduling/SpacedRepetition.swift`** (§1), and do not edit any file in
  another member's lane to make your feature work. If F17 seems to need it, stop and tell me.
- Match the existing code style: this codebase has heavy, deliberate comments explaining
  **why**. Read three neighbouring files before adding one.
- Small, reviewable diffs. Do not refactor unrelated code.
- **Never** weaken or delete an existing test to make a new one pass. If a test now looks
  wrong, explain why first.
- No new third-party dependencies without asking.
- **Every line must be something I can explain out loud in the VIVA.** If you are about to
  write something I could not explain, stop and tell me instead.
- If you are blocked, say so plainly with the error, rather than working around it.

---

## 7. Definition of done — report against this checklist

```
[ ] A written plan was produced BEFORE any code was written
[ ] At least TWO of my features (F16 F17) have a real, tested, committed change
[ ] Every changed file was committed SEPARATELY with a Conventional Commit message
[ ] `bash tools/check-lane.sh M5` exits 0 on my branch
[ ] The shared-file edit (if any) is 1-2 lines, and I rebased develop before pushing
[ ] Nothing was ever committed to main or develop
[ ] Everything is pushed to a feat/F16-* or feat/F17-* branch
[ ] `xcodebuild build` succeeds and the full unit suite passes
[ ] New tests exist, and they FAIL without the change
[ ] F16: a test proves the moderator cannot be removed, and that a hidden message stays hidden
[ ] F17: a test proves the queue gathers cards from MORE THAN ONE deck
[ ] F17: the interval maths still comes from `SpacedRepetition.nextState` (not duplicated)
[ ] `FlashcardReviewViewModel.swift` and `SpacedRepetition.swift` are UNCHANGED
[ ] If a live Firestore round-trip could not be verified, that is stated plainly
[ ] The satisfied TODO markers were deleted, in their own commit
[ ] `bash tools/todos.sh M5` shows a lower open count for M5
[ ] My contribution log has a row per session, with commit hashes
[ ] Test logs exist for F01, F05 and F13
[ ] I have told the team anything in this checklist that was NOT achieved
```

## Design references (M06) — read before implementing

The verified design package is in the repository. Start every session by reading:

```text
1. docs/design/DESIGN-MANIFEST.json   -> your features: screens, node ids, deep links, PNGs, specs
2. docs/design/README.md              -> conventions, approval semantics, what is NOT published
3. docs/handover/<your feature>.md    -> the section "Verified design synchronization (M06)"
```

Your features: F04 · F12 · F16 · F17.

Before writing code, state for each screen you intend to touch: screen id, node id, whether the reference is
**new / changed / unchanged**, the existing Swift file you will change, and what you will **not** change. Wait
for approval of that table.

Hard rules: no Figma coordinates or Inter sizes in SwiftUI (tokens + Dynamic Type only); never implement a screen
the manifest labels `supplementary`, `deferred` or `rejected`; never treat `PENDING_REVIEW` as approval; F13 Apple
Pay and paywall changes wait on the J-10 and R25 decisions.

---

> ## SPRINT — 29 Nov → 5 Dec 2026 · **5 December is the submission deadline, not the start date**
>
> **You start implementing today.** Your full backlog, daily objectives, dependencies, pass/fail scenarios and
> evidence requirements are in `docs/handover/members/M5-FATEMA.md` §**Sprint plan**. Read that section before writing code.
>
> **Your features:** F04 · F12 · F16 · F17 · **You test:** F06, F07, F13
>
> **Start-today items:**
> > 1) F17 build `Features/Recall` UI and wire the **existing complete engine** into `AppContainer` · 2) verify F04's E08 (PR #169) before extending it
>
> **Hard boundaries:** **do not rewrite the recall engine or the F16 moderation policy** · **F12 rules are unexecuted — do not claim enforcement**
>
> **Never:** rebuild working code, weaken a test to make a build pass, or claim app behaviour from a Figma
> simulation. **Evidence per day:** one commit per file (Conventional message), a contribution-log row with hashes,
> pasted `xcodebuild`/test output.
>
> **Blocked, do not invent:** F17-D1/D2 · F16-D2–D5 · F04-D1–D3 · F12-D1–D4

<!-- MEMBER-REFRESH-2026-11-29 -->
## Reconciliation available (2026-11-29)

Feature reconciliation **§15** is now present in all 17 handovers. `docs/SWIFT-FILE-MAPPING.md` indexes **284**
Swift files (49 further files are shared and unassigned; 284 + 49 = 333 = the whole app target) and classes each
row as **`NEXT-STEP`** (the file itself records unfinished work, cited by file:line — **10** files) or
**`NOT ANALYSED`** (the requirement-by-requirement comparison has **not** been made — **274** files).
**`NOT ANALYSED` is not approval and not completeness.** An earlier revision of the same file used
`REUSE`/`COMPLETE`; those classes were **retracted** and must not be used. Read both before writing code.

Unchanged and not negotiable: ownership (`docs/02` + handover §3 only; `docs/22` is not in force), existing
task ids, tester assignments, repository-wide access, and the 68 project rules. Nothing here authorizes
recreating existing working code. `docs/design/ANNOTATION-1070-4-CORRECTION.md` lists the only dangling
repository references. Figma simulation is not implementation evidence.

<!-- FINAL-GATE-MEMBERS -->
## Final guidance (2026-11-29)

**The 10 TODO items in `docs/SWIFT-FILE-MAPPING.md` are evidence-backed tasks, not the remaining backlog.**
A feature with no TODO marker is **not** complete: requirements without a type, screens without a view, and
behaviours that deviate from a rule all produce no marker. Existing requirements, tasks, subtasks and parts
stay in force in full.

**F04:** the TODO at `FlashcardReviewViewModel.swift:119` keeps its historical M2 attribution; current
implementation belongs to **M5**, with M2 consulted on the SM-2 write path. Authorship is never transferred.

**Design status:** `H06 85:1094` is unverified and must be re-exported before use; the four F09 group-creation
frames have **no specification**; `946:30` is unresolved — implement nothing against it. Figma simulation is
not implementation evidence.

## Commit hygiene — required before you push (2026-11-30)

1. **Read the rules first.** `tools/commit.sh` (accepted types), `tools/check-commits.sh` (what CI judges),
   `tools/check-lane.sh` (your lane), `.mailmap` (identity).
2. `design(Fxx): …` is **artefacts only** — `docs/design/**` `.png/.json/.md/.svg`, never code, never an empty
   commit; both sides of a rename must be in scope.
3. Commit with the helper: `bash tools/commit.sh <path> "type(Fxx): subject"`.
4. **Before pushing, run the official check** on your outgoing range and paste its output into your PR:
   `bash tools/check-commits.sh --range origin/develop..HEAD --branch "$(git branch --show-current)"`.
5. **Never substitute your own assertions for the official check.** That is how 350 legitimate commits were rejected
   after publication: nobody ran the rule that judges them.
6. Approval boundaries are unchanged: explicit approval before commits, separate approval before push, separate
   approval before a pull request.

## Package 4 roadmap (2026-11-29)

Authority: [`IMPLEMENTATION-READINESS-2026-11-29.md`](IMPLEMENTATION-READINESS-2026-11-29.md) §3. **Assigned features (M5):** F04, F12, F16, F17 (doc 02, authoritative). **Queue items you own:** 6 of the ten. **Implementation order:** F16 N01–N06 (3 items) → F17 O01 (2 items) → F12 → F04 with M2.

Readiness counts (refs / indexed files / pending approvals): F04 10/13/10 · F12 17/14/9 · F16 9/21/9 · F17 7/2/7.

A missing `TODO`, an existing screen or a green build is **not** completion. F02/F11/F12 reassignments stay **inactive**; D29/D30 stay **rejected**; `docs/23` ids stay **provisional**.

**Actionable breakdown:** the per-feature Tasks/Subtasks/Parts view is [`docs/IMPLEMENTATION-TASKS-2026-11-29.md`](IMPLEMENTATION-TASKS-2026-11-29.md) — it names provisional
`docs/23` identifiers where they exist, describes the rest without inventing IDs, and points at the handover

## Requirement-level registers (2026-11-30) — the entry point moved

The per-task truth for your features is now in the handovers, not here:
**F04** → `docs/handover/F04-FLASHCARDS.md` **§14** · **F12** → `F12-ADMIN.md` **§14** · **F16** → `F16-MODERATION.md`
**§14** · **F17** → `F17-RECALL.md` **§16**.

Two of your §11 rows were **corrected against the code**: F12 suspend **is** implemented (`toggleSuspension` with
confirmation copy) and F12's **mandatory decision reason is enforced** in `ModerationQueueViewModel` (`reasonError`). The
F17 engine is real; `Features/Recall` and the `AppContainer` wiring are not. Runtime is **`NOT RUN`** everywhere.


section holding each acceptance criterion.
