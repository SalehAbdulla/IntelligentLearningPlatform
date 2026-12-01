# TODO — Mohammed Almadhoon · M2 · `202401702`

> **Hand this entire file to your AI coding agent.** It is self-contained: identity,
> the rules, your features, your open TODOs, the git protocol, and the definition of
> done. Created 8 Oct 2026.
>
> Companion reading (the agent should open these): [doc 12](12-GIT-WORKFLOW.md) for the
> git contract, [doc 13](13-PER-MEMBER-TASKS.md) for the starter briefs,
> [doc 02](02-FEATURE-LIST-OWNERSHIP.md) §2 and §7 for ownership and the test rotation,
> and **[CONTRIBUTING.md](../CONTRIBUTING.md)** for the full guide: setup, conventions,
> testing, evidence, troubleshooting and VIVA readiness.
> **Registers:** decision status in [doc 20](20-DECISION-REGISTER.md) · feature seams in [doc 21](21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](23-TASK-ID-REGISTER.md) · project rules in [doc 24](24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.

---

> ## ⚑ 28 Oct 2026 — your work is done, it merges cleanly, and two things stand between it and your mark
>
> **Verified against the remote today, not read off a status line:**
>
> | What | Measured |
> |---|---|
> | Your branch | `feat/F03-ai-summary` — **36 commits**, 18–22 Oct, **21 files, +2,897/−1**: the whole F03 summary feature plus two test files |
> | Your PR | **#135** — `MERGEABLE`, **CI green** (`Repo checks`, `iOS build and test` 11–13 min, GitGuardian), waiting on **one approving review** |
> | Your messages | **all 36 are Conventional Commits**, under your student identity. The five that were not (`view`, `configure view`, `edit sheet`, `quate view`, `source sheet`) **are gone** — that finding is closed |
> | Your merge | **clean.** `git merge-tree --write-tree origin/develop origin/feat/F03-ai-summary` reports **no conflicts**, so there is nothing to repair before merging |
>
> **✅ UPDATE 1 Dec 2026 — the block above is a dated record, and its #135 action is CLOSED.**
> **PR #135 was MERGED on 2026-10-28**, verified live via the GitHub API (`state: MERGED`,
> `merged_at: 2026-10-28T15:11:44Z`). So:
> - **Do not action "get one review on PR #135"** below — **it is done and merged.**
> - F03's code **is on `develop`** (20 files, 7 screens). It is **not** awaiting a merge; only **runtime
>   verification** remains.
> - The other dated items in this block (`#131`, the 148-commits-behind warning) are likewise history and are kept
>   unedited. **Nothing above is rewritten** — the note records what changed.
>
> **One real risk in your lane, and it is not a mistake you made.** Your branch is **148 commits behind `develop`** (fork point `afd293f`, 23 Oct). The consequence is narrow but it matters: the `tools/check-lane.sh` on your branch predates the 23 Oct lane fix, so your **local** guard does not know that `Features/Library/MaterialLibraryView.swift` is yours — which is why `check-lane.sh M2` reports it OUT OF LANE. **PR #131 fixes exactly that**, and it is waiting on a review too.
>
> **Do these two things, in this order:**
>
> 1. **Get one review on PR #135.** Post the link in the group chat. A teammate reviewing it is worth more than the merge itself, because *their* review is *their* sprint evidence. Merging it turns 36 commits from "work that exists" into "work that counts".
> 2. **Before your next feature, branch from fresh `develop`** — not from the old branch:
>
>    ```bash
>    git switch develop && git pull
>    bash tools/new-branch.sh feat/F03-summary-polish
>    ```
>
>    Then take the **F03** starter brief in [doc 13 §Starter briefs](13-PER-MEMBER-TASKS.md).
>    **The F04 SM-2 brief ("Hard" tracked separately at `FlashcardReviewViewModel.swift:119`) moved to
>    Fatema (M5) on 23 Nov 2026 — read it for context, do not action it.**
>
> **And one thing only you can write:** `research/sprints/sprint-1/mohammed-contribution.md` is still an **empty template** — headers and column titles, no rows. Your 36 commits are attributable and real, but the Sprints component (**10%, assessed per person**) is read off that file. One row per session, with the commit as the evidence.

> ## ⚑ 28 Oct 2026 (second note) — tier 1 is the demo's blocker, and the SDK route is closed
> **STATUS, 28 Oct 2026: this is IMPLEMENTED — by the owner, as a recorded lane exception, because
> tier 1 was the demo's blocker.** `Core/AI/GeminiCloudProvider.swift` now calls the Gemini
> Developer API over `URLSession`, it is wired in `AppContainer`, the build is clean and **845 tests
> pass**. **Do not rebuild it.** The exception is recorded in [`docs/TODOLIST.md` §0](TODOLIST.md)
> beside the J02 entry, with the guard's refusal and the authorisation both on the record.
>
> **What is still yours in F15, and it is the part that needs your judgement:**
>
> 1. **The `AITier.swift:114` marker is now stale** — the engine it asks for exists, so the marker
>    is describing a gap that has closed. Deleting it is your one-line commit, in your file, and it
>    is the marker a reviewer looks for.
> 2. **`PromptTemplates.swift:22` — the Firestore-backed `PromptTemplateStore`.** Still open, still
>    yours, and still the difference between fixing a prompt with a document and fixing it with a
>    release.
> 3. **`AIRouter.standard` still registers `MockProvider` at tier 1.** That is deliberate: previews
>    and the test suites construct their own routers and depend on it, and the app no longer uses
>    `standard()`. If you want previews to exercise the real tier, that is your call in your file.
> 4. **A test for the new provider** in `StudyForgeTests/`: that the router chooses `.firebaseAI`
>    when the provider reports available, and falls through with a **named** reason when no key is
>    configured. `GeminiCloudProvider` takes an injected `AICloudConfiguration` and `URLSession`
>    precisely so this is testable with no network and no key.
>
> Everything below is kept as the reasoning of record — it is why the SDK route was rejected, and
> that reasoning still applies to anyone tempted to try it again.
>

>
> **The problem, measured today.** In the Simulator the app's AI is stand-in output, not AI: tier 0
> (Apple Foundation Models) **cannot run in the Simulator**, and tier 1 is
> `MockProvider(tier: .firebaseAI, latency: .milliseconds(400))` inside `AIRouter.standard`.
> `MockProvider`'s own header says the mock exists *because* "tier 0 cannot run in the Simulator, and
> tier 1 needs Firebase credentials" — and its output is deterministic on purpose, so the same source
> text always yields the same cards. **The demo runs in the Simulator, so summaries, flashcards and
> quizzes are mock content**, and a marker who asks *"is that real AI?"* gets an honest no.
> This is `AITier.swift:114`, **your** open TODO, and it is now the highest-value work in your lane.
>
> **The obvious route is closed — for the whole team, not just you.** Firebase AI Logic needs the
> `firebase-ai` product added to `StudyForge.xcodeproj`, and `tools/check-lane.sh` makes
> **`*.xcodeproj` forbidden to every member, including the owner** (measured 28 Oct 2026: a new file
> under `Core/AI/` is refused for the owner, and the guard's own message is *"ask the team. Do not
> force it"*). **So do not plan on the SDK.** The project currently links only `FirebaseAuth`,
> `FirebaseFirestore` and `FirebaseFunctions`.
>
> **The route that works: call Gemini over `URLSession`. No SDK, no project edit, works in the Simulator.**
>
> | | |
> |---|---|
> | **New file** | `ios/StudyForge/StudyForge/Core/AI/GeminiCloudProvider.swift` — conforms to `AIProvider`, registered at `.firebaseAI` |
> | **Endpoint** | `POST https://generativelanguage.googleapis.com/v1beta/models/<model>:generateContent`, with the key in the **`x-goog-api-key` header** — not a URL query, which leaks into logs and proxies |
> | **Structured output** | send `generationConfig.responseMimeType = "application/json"` **and** a `responseSchema`, so the `@Generable` shapes in `AIGenerationModels.swift` map straight onto the response |
> | **Availability** | report `.unavailable(.notImplemented)` when no key is configured, so the router falls through with a **named** reason instead of failing at the tap |
> | **The key** | **not** in the app source. `Core/Config/` (M1's lane) holds the seam; the value comes from `Info.plist`/xcconfig and is never committed — and `tools/commit.sh` scans every staged file for keys and will refuse a commit that contains one |
> | **Wiring** | one line in `AppContainer.swift` — **a declared SHARED file**, so a 1–2 line edit, rebase before pushing: `ai: AIRouter = AIRouter(providers: [.onDevice: OnDeviceProvider(), .firebaseAI: GeminiCloudProvider()], governor: AICostGovernor())`. **You do not need to touch `AIRouter.standard`**, so your own previews keep working |
> | **Acceptance** | a test in `StudyForgeTests/` proving (a) the router chooses `.firebaseAI` when the cloud provider reports available and tier 0 is unavailable, and (b) with no key configured it reports unavailable and the router falls through with a named reason. Then **delete the `TODO(M2 · F15)` marker in `AITier.swift`** in its own commit |
> | **Branch / commit** | `bash tools/new-branch.sh feat/F15-cloud-ai-tier` · `feat(F15): serve tier 1 from the Gemini API instead of the mock` |
> | **Done when** | a summary generated **in the Simulator** is real model output, and the tier badge reads the cloud tier rather than the mock |
>
> **Why this is worth doing before anything else in your lane:** the demo *is* the assessment, and
> this is the one gap where the app looks finished and is not. Everything else in F15 is polish by
> comparison. **The costs are real and already handled:** an API key has to exist, and the free tier
> is rate-limited by RPM/RPD/TPM — which is exactly what `AICostGovernor` and the SHA-256
> content-hash cache were built for, so the refusal path is already written and tested.



> ## ⚠️ READ THIS FIRST IF YOU HAVE `feat/F03-AI-SUMMARY` CHECKED OUT
>
> **Your branch was rewritten on 23 Oct 2026 by Saleh (M1), with the authorisation recorded in
> [`docs/TODOLIST.md` §0](TODOLIST.md), and its name was corrected the same day** —
> `feat/F03-AI-SUMMARY` → **`feat/F03-ai-summary`**, because an uppercase slug is what
> `tools/new-branch.sh` refuses. **Your clone now points at commits that no longer exist on the
> remote, under a branch name that no longer exists either.** These commands fix both:
>
> ```bash
> git fetch origin
> git branch -m feat/F03-AI-SUMMARY feat/F03-ai-summary   # only if that name is checked out
> git branch -u origin/feat/F03-ai-summary feat/F03-ai-summary
> git reset --hard origin/feat/F03-ai-summary
> git remote prune origin
> ```
>
> **Before you run that: if you have any local work you have not pushed, stop and say so first.**
> The old line now exists in exactly two places — your clone, and a bundle Saleh holds
> (`.git/F03-before-rewrite.bundle`, head `5e4a94e`) — so moving your work across *before* the
> reset is much easier than after it.
>
> **What changed, and why.** The branch had been created from `main` instead of `develop`, so it
> carried **67 commits**: your 36, plus main's entire release line. Three measured consequences:
> the lane guard refused you a file that is yours, GitGuardian went red on one of Saleh's earlier
> commits (PR #34) that your branch happened to contain, and `tools/check-commits.sh` reported
> **5 message failures** — `view`, `configure view`, `edit sheet`, `quate view`, `source sheet` —
> plus a personal author address.
>
> The branch was **rebased onto `develop`**, the five subjects were **reworded from each commit's
> own diff**, and **author *and* committer were set to `Mohammed Almadhoon
> <202401702@student.polytechnic.bh>`** — the identity the Sprints mark is read from. Your pull
> request — now **#135**, because renaming the branch closed #132 — shows **36 commits instead of
> 67**, and the tool reports **0 message failures and 0 identity failures**.
>
> **Nothing about your code changed.** Verified before the push, not after: the branch's net
> change is **byte-identical** — the same 21 files, the same **+2897/−1**. Only the log moved, and
> your commit dates are unchanged, so the sprint timeline still reads honestly.
>
> **This is not a correction of you.** You were committing under the identity this file used to
> tell you to use, on a branch created the way the handover used to describe it. Both were
> documentation defects, and both are now fixed in this file.
>
> **One thing used to stay red, and it is fixed on `develop`:** `check-lane.sh M2` reported
> `Features/Library/MaterialLibraryView.swift` as OUT OF LANE because the guard predated the lane
> fix. **PR #131** carries that fix, and `tools/check-lane.sh` on `develop` lists the file in M2's
> `TOUCH` array — verified against this repository's **last-fetched** `origin/develop`, with no
> fetch run, so re-confirm it after any fetch. Once your branch contains `develop`, the guard
> passes. It stays a **one-line seam** shared with F02's owner: a 1–2 line edit, rebased before
> pushing, never forced.

---

## ⚡ The four things that actually go wrong — read this before anything else

**Every problem a member has hit so far has been one of these four.** They take ten minutes to get
right, and they are what the Sprints mark — **10%, assessed individually** — is read from.

| # | Do this | **Not** this | What goes wrong otherwise |
|---|---|---|---|
| **1** | `git config --local user.email "202401702@student.polytechnic.bh"` | `<your github email>`, or a personal Gmail | **This file used to say `<your github email>`, and that was wrong.** A commit under an address that is not your student address is **invisible to `git shortlog`** — the work exists and counts for nobody |
| **2** | `bash tools/new-branch.sh feat/F03-summary-polish` | `git switch -c` by hand | The tool branches from **current `develop`** and refuses an invalid name. A hand-made branch was once **84 commits behind** `develop`, carried 32 unrelated merge commits, and had uppercase in its name that no tool would accept |
| **3** | `bash tools/commit.sh <file> "feat(F03): …"` **once the diff has been approved by me** | `git commit -m "…"` | The tool refuses a non-conventional message, refuses `main`/`develop`, and scans for secrets. Messages like `configure view` and `updates` have been committed by hand instead, and none of them survive the rubric |
| **4** | `gh pr create --base develop --fill` **the same day, once the push and the PR are approved by me** | leaving it local and pushing later | **CI runs on every push to a feature branch now**, so a broken push goes red in ~11 minutes. A branch with **no PR** is invisible: one member's did not compile for hours and nobody knew, because the only thing that ever looked at it was a person doing it by hand |

> **The one-line version:** *set your identity, branch with the tool, commit with the tool, open the
> PR.* In that order, every time.

> **And expect your PR to sit "blocked" until it has one approving review.** `develop` requires it
> ([doc 12 §3.1](12-GIT-WORKFLOW.md)) and GitHub will not let you merge it yourself. **That is the
> process working, not a rejection.** Post the link in the group chat and it gets reviewed — but plan
> for the review to take a day, so a PR opened the night before a deadline will not be merged by it.

> **And open the PR even when the work is unfinished — once that push has been approved** (§5,
> step 5). A red PR is a working session. An unopened one is a lost afternoon — and the four things
> above are all things the tooling would have caught.

---

## 0.0 First, two minutes of setup

✅ **Your access is live.** Verified on 16 Oct 2026 against the API: `mohdalmadhon` holds **write**
on `SalehAbdulla/IntelligentLearningPlatform`, and the pending-invitation list is **empty**. You can
clone, branch, commit and open the pull request that your Sprints evidence is read from.

**Nothing external is blocking you any more.** The only thing that can hold your mark down now is
commits that do not exist — so the next step is yours, and it is small: confirm the clone, set your
own identity, then commit something real today.

```bash
gh auth status                        # or: git config --global user.name / user.email
git clone https://github.com/SalehAbdulla/IntelligentLearningPlatform.git
cd IntelligentLearningPlatform
git config --local user.name  "Mohammed Almadhoon"
git config --local user.email "202401702@student.polytechnic.bh"
python3 tools/verify-docs.py          # proves the clone is complete
```

> **`--local`, and the student address — not your GitHub or personal email.** This block used to say
> `<your github email>` and that was simply wrong: a commit under any other address does not appear
> under your name in `git shortlog`, so the work counts for nobody. `.mailmap` canonicalises the
> student address; it cannot rescue an address that was never yours.

Your access is **write**, deliberately: a pull request is required on `main` and `develop` for
every member, and only the repository owner is exempt from admin enforcement
([doc 12 §3.1](12-GIT-WORKFLOW.md)).

---

## 0. THE TWO RULES THAT KEEP US OUT OF CONFLICT — read this before anything

Three members will run AI agents against this repository **at the same time**. Two
things must never happen, because both cost the team marks and hours:

1. **Working on `main` or `develop`.** Both require a pull request, so a direct push from
   your account is *rejected by GitHub*. Work on a branch of your own, always.
2. **Editing a file that belongs to someone else.** That is what produces merge
   conflicts. Your lane below is exact, and there is a script that enforces it.

### Rule 1 — your own branch, and one branch name per feature

One branch **per feature**, branched from `develop`. Only these patterns are yours:

```
feat/F03-<slug>    feat/F05-<slug>    feat/F15-<slug>
```

```bash
bash tools/new-branch.sh feat/F03-summary-polish
bash tools/new-branch.sh feat/F15-prompt-template-store
```

Never `git switch develop` to "just quickly fix something". Never `git push origin main`.

### Rule 2 — your own files

**You may modify these** (and nothing else):

| Area | Yours |
|---|---|
| **F03 · F05 · F15 — directories I may change** (existing files and new ones alike; a right to change, **not** exclusive ownership — the carve-outs are the last two rows) | `Core/AI/` · `Core/Quizzes/` · `Core/Scheduling/` · `Core/Summaries/` · `Features/Quizzes/` · `Features/Summaries/` |
| F15 admin config | `Core/Admin/AIConfiguration.swift` — the one file of yours inside Fatema's (M5) `Core/Admin/` |
| F15 Coach UI (screens 73–76, 79, 80) | `Features/Coach/CoachHomeView.swift` · `CoachHomeViewModel.swift` · `CoachChatView.swift` · `CoachChatViewModel.swift` · `CitationSheetView.swift` |
| F03's entry point | `Features/Library/MaterialLibraryView.swift` — a one-line seam inside the owner's directory |
| Tests | `StudyForgeTests/AIRouterTests.swift` · `AIVocabularyTests.swift` · `SummaryFlowViewModelTests.swift` |
| **NOT yours, inside your own directories** | `Core/Tutor/CohortSnapshot.swift` is **M3's** (F07) — and the rest of `Core/Tutor/` (F11) is **Saleh's (M1)** |

> **Corrected 22 Oct 2026 — your lane used to be a list of individual files, and it was too small.**
> An audit of the tracked tree found **167 of the 394 app files were in no lane at all**, including
> `Core/Scheduling/SpacedRepetition.swift` — which *your own starter brief* tells you to hand-write —
> and the whole Coach UI behind screens 73–76, 79 and 80, which docs/03 assigns to you by name. Your
> lane is now the **directories** your five features live in, existing files and new ones alike, with
> the exception named above. Full detail: [doc 14 §2](14-COLLEAGUE-AI-AGENT-PROMPTS.md).

**You may add NEW files** inside: `Core/AI/` · `Core/Quizzes/` · `Core/Scheduling/` ·
`Core/Summaries/` · `Features/Quizzes/` · `Features/Summaries/` · `StudyForgeTests/` — and beside
my five Coach files in `Features/Coach/` (its `StudyPath*` pair is M3's).

> **⚠️ Dated note, 1 Dec 2026 — your FEATURES changed; your LANE did not.** From 1 Dec 2026 you are the
> implementation owner of **F03, F04, F11 and your half of F15** (groups **M-B**, **M-C**, **M-J**), and
> **F05 moved to M5 Fatema**. **This lane table still describes what `tools/check-lane.sh` grants today**, which
> is deliberately unchanged: access control needs **separate approval** ([doc 02 §2.1](02-FEATURE-LIST-OWNERSHIP.md),
> `OWN-12`). So for now **F04's and F11's directories are yours to own but not yet yours by lane**, and F05's
> directories are still in your lane although the responsibility has moved.
> **Practical consequences:** (a) run `bash tools/check-lane.sh M2` before you rely on a path, and if it refuses a
> file in F04/F11, **do not bypass it — ask Saleh**; (b) **stop editing `Features/Quizzes` and `Core/Quizzes`** as
> the owner, because Fatema now owns that responsibility — review it with her instead; (c) **PR #170 is still
> yours** and stays yours.

**Your F04 and F11 inheritance (1 Dec 2026):** both are **your own code returning to you** — F04 is
**119 of 134 commits**, F11 is **124 of 162** (the other 38 are M1's, and stay his). See the
[transition record](25-OWNERSHIP-TRANSITION-2026-12-01.md) §4.


**SHARED — allowed, but follow the protocol** (see below):
`App/AppContainer.swift` · `Resources/en.lproj/Localizable.strings` ·
`Resources/ar.lproj/Localizable.strings`

**OFF LIMITS, no exceptions:**

| Path | Owner |
|---|---|
| `Core/Planning/`, `Features/StudyPlan/`, `Features/Home/`, `Features/Progress/` | Tasbeeh (M3) |
| `Core/Groups/`, `Core/Bookmarks/`, `Core/Folders/`, `Features/Groups/`, `Features/Bookmarks/` | Shahad (M4) |
| `Core/Admin/`, `Features/Admin/` | Fatema (M5) — **F12 moved here on 23 Nov 2026** (was M4); `Core/Admin/AIConfiguration.swift` stays mine as the F15 exception in the table above |
| `docs/`, `deliverables/`, `backend/`, `tools/`, `.github/`, `README.md`, `.mailmap` | Saleh (M1) |
| `ios/StudyForge/StudyForge.xcodeproj/` | nobody, ever |

### Why there is almost no conflict here (know this, so you don't fight it)

The Xcode project uses **`PBXFileSystemSynchronizedRootGroup`** for both `StudyForge`
and `StudyForgeTests`. That means **Xcode syncs the folder automatically, so adding a
new `.swift` file does NOT require editing `project.pbxproj`** — which is normally the
single worst conflict source in an Xcode repository, and here it is simply gone.

> **So: create new Swift files directly in the folder (or from the terminal). Do NOT use
> Xcode's File → "Add Files…" dialog, and never hand-edit `project.pbxproj`.**

### The guard — run this before every commit and every push

```bash
bash tools/check-lane.sh M2
```

It refuses if you are on `main`/`develop`, lists every file your branch is about to
change, and tells you whether each one is **yours**, **new (yours)**, **SHARED**, or
**OUT OF LANE / FORBIDDEN**. Exit 1 means stop and fix it. Verified behaviour:

| Situation | Result |
|---|---|
| On `main` or `develop` | refused, exit 1 |
| Only your files changed | lane OK, exit 0 |
| A file from another member's area changed | STOP, exit 1 |
| A `docs/`, `deliverables/`, `tools/` or `backend/` file changed | STOP, exit 1 |
| A SHARED file changed | lane OK, plus the rebase protocol, exit 0 |

### The SHARED-file protocol

Only three files are shared. Keep any change to them **1–2 lines**, and before pushing:

```bash
git fetch origin && git rebase origin/develop   # always rebase before you push
bash tools/check-lane.sh M2                     # re-check
python3 tools/check-strings.py                  # only if a .strings file changed
```

If the push is rejected, rebase again. **Never force-push.**

---

## 1. Who you are (the agent must do this first)

```bash
git config --local user.name  "Mohammed Almadhoon"
git config --local user.email "202401702@student.polytechnic.bh"
```

Every commit must be attributable to me. My **Sprints mark is 10% and assessed per
person**, and the **VIVA is 60% and must pass**, so I have to be able to explain every
line I claim. Then read: `docs/12-GIT-WORKFLOW.md`, `docs/13-PER-MEMBER-TASKS.md`
(my section + the starter briefs), `docs/02-FEATURE-LIST-OWNERSHIP.md` §2 and §7, and
`research/sprints/sprint-1/goal.md` (my row is **S1-M2**).

---

## 2. My features — **at least two of them must ship**

| ID | Feature |
|---|---|
| **F03** | AI Summary & Notes |
| **F05** | Quiz Generation & Analytics |
| **F15** | AI Study Companion *advanced feature, co-owned with Tasbeeh (M3)* |

> **Ownership changed 23 Nov 2026.** **F04** moved to **Fatema (M5)** and **F11** to **Saleh (M1)**;
> the submitted Figma allocation is authoritative. Their existing TODOs are kept in §3 below as
> history — they are **not** yours to action. If you pick one up by mistake, `check-lane.sh M2`
> will refuse the file, which is the intended behaviour rather than a bug.

> **HARD ACCEPTANCE CRITERION.** By the end, **at least TWO** of the features above must
> carry a real, tested, committed change authored under my git identity. Touching only
> one feature does **not** satisfy the rubric. If only one is achieved, the agent must
> say so plainly rather than claiming otherwise.

Recommended pair: **F03 + F15**. **F03** already has the strongest recorded evidence in this file —
the 36-commit branch described above, whose pull request is **#135** — so it needs no new feature
work; **F15** carries the two open TODOs in §3 that are still mine. **Confirm the PR's current state
with `gh pr view 135` before quoting it:** this file records it as evidence, and it does **not**
assert whether that PR is open, reviewed, approved or merged. F04 is no longer available — it moved
to Fatema (M5) on 23 Nov 2026.

---

## 3. My open TODOs (confirm with `bash tools/todos.sh`)

**F04 — track "Hard" separately from "correct"** *— historical, and no longer mine: F04 moved to
Fatema (M5) on 23 Nov 2026. The task, the file evidence and the "Done when" below are preserved
verbatim as the record of what was assigned before that date. Read it for context; do not action it.*
`ios/StudyForge/StudyForge/Features/Flashcards/FlashcardReviewViewModel.swift:119`
A "Hard" grade is an SM-2 *success*, but it is not the same as "Good"/"Easy", so the
session summary currently folds it into `correctCount`.
*Done when:* a `hardCount` is exposed, shown on the summary
(`Features/Flashcards/FlashcardReviewView.swift`), and a test asserts that "Hard"
increments `hardCount` and **not** `correctCount`.

**F15 — `PromptTemplateStore`**
`ios/StudyForge/StudyForge/Core/AI/PromptTemplates.swift:22`
Introduce a `PromptTemplateStore` protocol and a Firestore-backed implementation so
prompts can improve without an app release (docs/04 §4). Keep the static templates as
the default conformer.
*Done when:* the store is injected, a fake store can override a template in a test, and
the default output is unchanged.
*Prefer a default-valued init parameter* so `AppContainer` (a SHARED file) does not need
to change at all. That is one less conflict for the whole team.

**F15 — the planned tier engine**
`ios/StudyForge/StudyForge/Core/AI/AITier.swift:114`
Implement the engine behind the existing `AIProvider` seam (`Core/AI/AIRouter.swift`).
Until it exists, `.notImplemented` is the honest state.
*Done when:* the engine conforms to `AIProvider`, is registered for its tier, and a
router test proves it is chosen when it reports available.

Each TODO comment already states its own *"Done when"*. Treat that as the acceptance
test, and **delete the TODO marker** once it is met — in its own commit.

**Blast-radius warning.** `PromptTemplates` is also referenced by
`Core/AI/OnDeviceProvider.swift`, `Core/Admin/AIConfiguration.swift` and
`StudyForgeTests/SummaryFlowViewModelTests.swift`. Keep the existing static API
**backward compatible** so those callers do not have to change; all four files are in my
lane either way, but smaller diffs mean fewer conflicts.

---

## 4. Make a solid plan FIRST, then continue implementing

Before changing a single file, produce a written plan and show it to me. Per feature:

- the feature ID, the files you will touch, and the seam you will use
- the exact test that proves it works (file name and test name)
- the exact commit sequence — **one row per file, with the real commit message**
- what could break, and how you will know

Then **continue implementing** without waiting for further approval, unless something is
genuinely ambiguous. Do not start coding before the plan exists.

---

## 5. Branch, validate, report, then commit on approval

```bash
# 1. IMPLEMENT AND VALIDATE — one branch per feature, from develop
bash tools/new-branch.sh feat/F03-summary-polish
bash tools/check-lane.sh M2                 # exit 0 before anything else happens

# 2. REPORT THE EXACT CHANGE — this artefact is what gets reviewed, never a summary of it
git status --porcelain
git diff --stat                             # the files, and their line counts
git diff                                    # the change itself, in full

# 3. WAIT FOR MY EXPLICIT APPROVAL OF THAT DIFF. Nothing is committed until the answer is yes.
#    Approval of a plan is not approval of a diff. Show the diff and the report, then ask me.

# 4. ONE COMMIT PER FILE, after that approval — never batch unrelated files together
bash tools/commit.sh <path> "feat(F03): expose the summary counts in the session summary"

#    ...or several files, each still its own commit with its own message
bash tools/commit.sh --multi \
  <p1> "feat(F03): expose the summary counts" \
  <p2> "test(F05): cover the empty-answer-set case" \
  <p3> "chore(F03): delete the satisfied TODO marker"

# 5. PUSH AND PR NEED MY SEPARATE, EXPLICIT APPROVAL — approving a commit is not approving a push.
#    Name the branch and the PR, ask me, and only after that answer:
git push
gh pr create --base develop --fill
```

> **No step above happens automatically, and none is skipped because the diff "looks obvious".**
> Implement → validate → show the exact diff → **approval** → one file per commit → **second
> approval** → push and PR. `gh pr checks` only means anything after step 5, so "CI is green" cannot
> be claimed before the push that starts it.
>
> **"Explicit approval" in this document means *mine*.** This is my handover file: when my agent acts
> for me it reports to me and asks me, and no other member authorises my work on **F03**, **F05** or
> **F15**. I do not need Tasbeeh's (M3) approval to work on my own assigned features. Two boundaries
> still apply, and neither of them is an approval: **F15** is co-owned, so the `StudyPath*` files stay
> hers and the Coach home/chat/citation files stay mine (§0 Rule 2); and **Saleh (M1)** is team leader
> and the only person who merges anything into `develop` or `main`.
>
> **The `F04` commits that used to sit in this block are history, not examples.** F04 moved to Fatema
> (M5) on 23 Nov 2026 — `test(F04): …` would file *her* credit under *my* commits, and
> `tools/commit.sh` would accept it, because the tool checks the **shape** of the message
> (`type(scope): subject`) and never who owns the scope. Current M2 scopes: **F03**, **F05**, **F15**.

Rules that are enforced, not advisory:

- `tools/commit.sh` **refuses** to commit on `main`/`develop`, refuses a non-Conventional
  message, and rejects "update"/"fix stuff" style messages.
- Scope every message with the feature ID: `feat(F03): …`, `feat(F05): …`, `test(F15): …`.
- Never commit secrets: `GoogleService-Info.plist`, keys, `.env`, `*.xcconfig.local`.
- Never rewrite pushed history. No force-push.

---

## 6. Verify before claiming anything is done

### If you are on a Mac

```bash
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'generic/platform=iOS Simulator' build CODE_SIGNING_ALLOWED=NO

# `name=iPhone 17` is ambiguous the moment a second iOS runtime has that device, and xcodebuild
# then fails with "Unable to find a device matching the provided destination specifier". The CI
# workflow resolves a UDID for exactly this reason (docs/18) — do the same:
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination "id=<udid>" test        # xcrun simctl list devices available  → copy the UDID
```

### If you are on Windows — **CI is your build machine**

**Xcode is macOS-only, so `xcodebuild` cannot run on your machine at all.** Do not try to
install it; there is no Windows version and no emulator that runs an iOS Simulator. Push your
branch instead — CI builds and tests it on a real macOS runner, for free.

```bash
bash tools/check-lane.sh M2      # lane still clean. Needs WSL or Git Bash — see docs/18
python3 tools/verify-docs.py     # docs, links and ownership integrity
python3 tools/check-strings.py   # only if you touched .strings or .stringsdict
bash tools/todos.sh              # my open count went DOWN, not up

git push                         # only after my approval — CI starts automatically
gh pr checks                     # THE VERDICT
```

The suite is **808 tests in 128 suites**, and my change should raise that number. If CI is red:

```bash
gh run view <run-id> --log-failed              # the failing steps
gh run download <run-id> -n xcodebuild-log     # the raw log, when that is not enough
```

> **Never write "the build passes" unless `gh pr checks` says so.** Quote the CI result or say
> that CI has not run yet. This is the one rule that makes the evidence worth anything, and it
> is the rule an AI agent breaks by default — it will happily tell you something works because
> the code looks right.

**Full guide for a Windows machine, written for your agent to read:**
[`docs/18-WINDOWS-CONTRIBUTING.md`](18-WINDOWS-CONTRIBUTING.md).

Never commit a red build. If CI or a test fails, fix it first.

---

## 7. My evidence — this is 10% of my mark, per person

| Artefact | What goes in it |
|---|---|
| `research/sprints/sprint-1/mohammed-contribution.md` | one row per work session, with the commit hash. Fill it in for what I actually did. **Never back-fill a whole sprint in one go**, and never claim more than the commits show |
| `research/testing/F02-*.md`, `F10-*.md`, `F12-*.md`, `F16-*.md` | test logs. **I am the primary tester for F02, F10, F12 and F16** ([doc 02 §7](02-FEATURE-LIST-OWNERSHIP.md)) — nobody tests a feature they developed. Record what I ran, the exact steps, the observed result, any defect found, and whether it is fixed. Finding a real defect beats a clean pass, but never invent one |
| `research/reviews/*` | notes on the AI-generated code I reviewed and corrected |
| `research/cheatsheets/mohammed.md` | keep the quick-reference current for my features |

`research/testing/` and `research/reviews/` **exist and are tracked** — a `README.md` in each, and
four logs by another member already in `research/testing/`. Add mine beside them: the directories are
in my lane, and the convention that avoids a collision is `<feature>-mohammed.md`
(e.g. `F12-mohammed.md`).

---

## 8. Rules of engagement

- **Stay in my lane** (§0). `ios/` minus the other members' folders, plus `research/`.
- **Do not edit `docs/`, `deliverables/`, `backend/`, `tools/`, or the `.xcodeproj`.**
  If a doc is wrong, say so rather than editing it.
- Match the existing code style: this codebase has heavy, deliberate comments explaining
  **why**. Read three neighbouring files before adding one.
- Tests use **Swift Testing** (`@Suite` / `@Test`), not XCTest. Follow the existing suites.
- Small, reviewable diffs. Do not refactor unrelated code.
- Do not weaken or delete an existing test to make a new one pass. If a test now looks
  wrong, explain why before changing it.
- No new third-party dependencies without asking.
- **Every line must be something I can explain out loud in the VIVA.** If you are about
  to write something I could not explain, stop and tell me instead.
- If you are blocked, say so plainly with the error, rather than working around it.

---

## 9. Definition of done — report against this checklist

```
[ ] A written plan was produced BEFORE any code was written
[ ] At least TWO of my features (F03 F05 F15) have a real, tested, committed change
[ ] Every changed file was committed SEPARATELY with a Conventional Commit message
[ ] `bash tools/check-lane.sh M2` exits 0 on my branch
[ ] Nothing was ever committed to main or develop
[ ] Everything is pushed to a feat/Fxx-* branch, only after my explicit approval of that push
[ ] Approval to edit never authorised a commit, and approval to commit never authorised a push or a PR — every one of those approvals is mine to give
[ ] `xcodebuild build` succeeds and the full unit suite passes (was 723, now more)
[ ] New tests exist, and they FAIL without the change
[ ] The satisfied TODO markers were deleted, in their own commit
[ ] `bash tools/todos.sh` shows a lower open count for M2
[ ] My contribution log has a row per session, with commit hashes
[ ] Test logs exist for F02, F10, F12 and F16
[ ] I have told the team anything in this checklist that was NOT achieved
```

## Design references (M06) — read before implementing

The verified design package is in the repository. Start every session by reading:

```text
1. docs/design/DESIGN-MANIFEST.json   -> your features: screens, node ids, deep links, PNGs, specs
2. docs/design/README.md              -> conventions, approval semantics, what is NOT published
3. docs/handover/<your feature>.md    -> the section "Verified design synchronization (M06)"
```

Your features: F03 · F05 · F15.

Before writing code, state for each screen you intend to touch: screen id, node id, whether the reference is
**new / changed / unchanged**, the existing Swift file you will change, and what you will **not** change. Wait
for approval of that table.

Hard rules: no Figma coordinates or Inter sizes in SwiftUI (tokens + Dynamic Type only); never implement a screen
the manifest labels `supplementary`, `deferred` or `rejected`; never treat `PENDING_REVIEW` as approval; F13 Apple
Pay and paywall changes wait on the J-10 and R25 decisions.

> **F03 supplementary design states (added 2026-11-29):** `D05b` rename sheet (`946:88`) and `D03b` delete
> confirmation (`946:66`) are now published as **supplementary** references — read `docs/handover/F03-SUMMARIES.md`
> §24 before touching the summary edit or delete path. Two prototype controls (Cancel on `D05b`, Delete on `D03b`)
> are **unwired**; do not invent their behaviour.

---

> ## SPRINT — 29 Nov → 5 Dec 2026 · **5 December is the submission deadline, not the start date**
>
> **You start implementing today.** Your full backlog, daily objectives, dependencies, pass/fail scenarios and
> evidence requirements are in `docs/handover/members/M2-MOHAMMED.md` §**Sprint plan**. Read that section before writing code.
>
> **Your features:** F03 · F05 · shared F15 (H01–H04, H07–H08) · **You test:** F02, F10, F12, F16
>
> **Start-today items:**
> > 1) F03 rename — extend `SummaryEditSheet` (60-char limit, Cancel) · 2) F05 quiz inline feedback + timer
>
> **Hard boundaries:** **H05/H06 are M3's** · **do not merge the Coach ⇄ Companion engines** (`P04-S2` CONFLICTING)
>
> **Never:** rebuild working code, weaken a test to make a build pass, or claim app behaviour from a Figma
> simulation. **Evidence per day:** one commit per file (Conventional message), a contribution-log row with hashes,
> pasted `xcodebuild`/test output.
>
> **Blocked, do not invent:** U3 AI quota numbers · U4 default privacy mode · U10 retention policy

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

Authority: [`IMPLEMENTATION-READINESS-2026-11-29.md`](IMPLEMENTATION-READINESS-2026-11-29.md) §3. **Assigned features (M2):** F03, F05, F15 (doc 02, authoritative). **Queue items you own:** 2 of the ten. **Implementation order:** F15 tier engine → F15 prompt store → F04 SM-2 "Hard" → F03/F05 verification.

Readiness counts (refs / indexed files / pending approvals): F03 11/22/11 · F05 10/10/10 · F15 8/19/8.

A missing `TODO`, an existing screen or a green build is **not** completion. F02/F11/F12 reassignments stay **inactive**; D29/D30 stay **rejected**; `docs/23` ids stay **provisional**.

**Actionable breakdown:** the per-feature Tasks/Subtasks/Parts view is [`docs/IMPLEMENTATION-TASKS-2026-11-29.md`](IMPLEMENTATION-TASKS-2026-11-29.md) — it names provisional
`docs/23` identifiers where they exist, describes the rest without inventing IDs, and points at the handover

## Requirement-level registers (2026-11-30) — the entry point moved

The per-task truth for your features is now in the handovers, not here:
**F03** → `docs/handover/F03-SUMMARIES.md` **§25** · **F05** → `F05-QUIZZES.md` **§14** · **F15** →
`F15-AI-COMPANION.md` **§27**. Each register gives, per task: status (`IMPLEMENTED-VERIFIED` /
`IMPLEMENTED-UNVERIFIED` / `PARTIAL` / `MISSING` / `BLOCKED-DECISION` / `BLOCKED-DEPENDENCY`), the file:line evidence,
what to preserve, what to modify, acceptance, pass/fail and the existing tests. Runtime is **`NOT RUN`** everywhere.
`NOT ANALYSED` means the comparison has not been made — it is **not** approval and **not** completeness.


section holding each acceptance criterion.
