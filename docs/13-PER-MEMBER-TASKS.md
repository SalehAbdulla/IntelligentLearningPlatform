# 13, Per-Member Task Todos

> Operational, tickable task list, one section per member. Derived from the allocation in [doc 10 §4](10-SPRINT-PLAN.md) and the ownership in [doc 02](02-FEATURE-LIST-OWNERSHIP.md). Every task below produces evidence a marker can **open**, because the Sprints component is assessed per person and the VIVA requires that every member can explain and demo any part.

> **Ready-to-hand AI-agent handover.** One self-contained file per member — hand it whole
> to an AI coding agent: [M2 Mohammed](TODO-M2-mohammed.md) ·
> [M3 Tasbeeh](TODO-M3-tasbeeh.md) · [M4 Shahad](TODO-M4-shahad.md) ·
> [M5 Fatema](TODO-M5-fatema.md). Each sets the member's
> git identity, requires a written plan before any code, enforces one commit per file and a
> push on completion, and requires **at least two of that member's features** to carry a
> real, tested, committed change. Each also pins an exact, **disjoint** file lane so four
> agents can run at once without merge conflicts —
> [doc 14](14-COLLEAGUE-AI-AGENT-PROMPTS.md) has the lane map, and
> `bash tools/check-lane.sh M2|M3|M4|M5` enforces it.

**Why this file exists, stated plainly.** As of writing, every commit in this repository is authored by **M1**. The Sprints component (10%) is assessed **individually**, and the VIVA (60%, must pass) requires **every member** to explain and demonstrate parts of the app. With no attributed commits, **M2, M3, M4 and M5 currently have no individual sprint evidence**, which is a real risk to both marks. This file, plus the per-member artefacts it points at, is the fix. Work started from here on is attributed; work already done by M1 stands as M1's and is not back-fillable.

---

## 0. Every member, before anything else (about 30 minutes)

- [ ] Set your git identity **repo-locally**, exactly as [doc 12 §12](12-GIT-WORKFLOW.md) specifies, so your commits are attributable:
  ```bash
  git config --local user.name  "Your Full Name"
  git config --local user.email "<studentID>@student.polytechnic.bh"
  ```
- [ ] Read [doc 10 §5](10-SPRINT-PLAN.md) (the only evidence that counts) and [§9](10-SPRINT-PLAN.md) (the comprehension contract).
- [ ] Confirm your identity in [`.mailmap`](../.mailmap) so `git shortlog` counts you correctly.
- [ ] Work on your **own branch** per feature, branched from `develop`: `bash tools/new-branch.sh feat/Fxx-short-slug`, and commit with `bash tools/commit.sh <path> "feat(Fxx): ..."`. Never commit to `main` or `develop`.
- [ ] Copy `research/sprints/TEMPLATE-contribution.md` to `research/sprints/sprint-<N>/<yourname>-contribution.md` and fill it **within 24 hours** of each work session. Do not back-fill a whole sprint at once, it reads as fabricated.
- [ ] Copy `research/cheatsheets/TEMPLATE.md` to `research/cheatsheets/<yourname>.md` and keep it current from now to the freeze.

> **The honest route for a feature already built by M1:** you cannot claim authorship of code you did not write. You **can** own it by reviewing it, finding and fixing a real defect, writing and running its tests, documenting it, and demoing it. That is legitimate contribution and it is exactly what the comprehension contract rewards.

---

## M1, Saleh Abdulla (`202300540`)

**Develops:** F01 (auth and roles), **F02** (upload and library), F14 (notifications) — group **M-A**.
**Tests:** **M-F** (F08, F09) and **M-H** (F05, F17).

- [ ] Keep F01/F11/F14 green; add any missing error and empty states.
- [ ] **F01 · task register** — the twelve tasks below are the authoritative breakdown
  (`docs/handover/members/M1/StudyForge-M1-Saleh-Complete-Implementation-Report.md` §7.6);
  the screen mapping, refs and hashes are in `docs/handover/F01-AUTHENTICATION.md`
  §14 and `docs/design/_fresh/m04-f01/F01-TASK-SCREEN-MAP.md`. **Seven are actionable
  now, five are blocked on a decision or another feature — do not start a blocked one.**
- [ ] **`T-F01-01` · M14 sign-out confirmation — Not Implemented (actionable).**
  `ios/StudyForge/StudyForge/Features/Notifications/SettingsView.swift` calls `signOut()` directly.
  Add a destructive `confirmationDialog`; **Cancel performs no call**; keep the existing
  `isSigningOut` state. *Frames verified (supersedes the earlier "not located" note):*
  `DARK_141_Logout_Confirm_Saleh_202300540` `85:2527` dark, `1:882` archived light, both exported to
  `docs/design/f01/`. *Pass:* tap → dialog, Cancel keeps the session. *Fail:* one tap ends the
  session. *Stop if:* it needs a new shared component or an `AuthService` change.
- [ ] **`T-F01-02` / `D1` · A01 splash dots — Pending Owner Decision — M1 (actionable, docs only).**
  Frames `84:13` (dark) and `1:64` (light, archived page) draw three dots;
  `SplashView.swift` draws the loading indicator instead. Rule remove-or-keep and record it
  in the handover design-state table. **No Swift changes either way.**
- [ ] **`T-F01-03` · A02–A04 page indicators — Implemented, verification pending (actionable).**
  The dots exist as `SFPageDots` in the `OnboardingView` footer and `TabView`'s own
  indicator is hidden with `indexDisplayMode: .never` — **do not rebuild them**. Verify
  count, active treatment, tap-to-switch, swipe-never-completes, EN + AR against `84:24`.
- [ ] **`T-F01-04` · A03 diagram arrangement (actionable, docs only).** Dark `84:42` arranges the
  four nodes horizontally; light `1:87` stacks them vertically at 44 pt, which is what
  `SFPipelineDiagram` renders. Record the light arrangement as the approved adaptation.
  **Do not commission or build a second diagram.**
- [ ] **`T-F01-05` · A06 link flow on device (actionable, evidence only).** Real inbox round-trip,
  countdown observed, wrong-address sign-out, server-side re-check as the only source of truth.
  `85:27` still draws OTP boxes — **redraw the frame (T5), never build OTP**.
- [ ] **`T-F01-06` · guard test: sign-up sends no role or plan (actionable).** Extend
  `AuthViewModelTests` so a role/plan field cannot be reintroduced silently.
- [ ] **`T-F01-07` · session restoration (actionable, evidence only).** Cold start with a persisted
  session, background → foreground, and sign-out clearing **session and `profileStatus`**; no
  log-in flash, one destination.
- [ ] **`T-F01-B1` / `T3` / `D3` · A05 legal links — Not Implemented, release blocker (blocked).**
  Terms / Privacy are underlined but not tappable and the sentence says they are not available
  (`auth.signUp.termsUnavailable`). **Blocked until the documents exist.** Then: real
  `Link`/`openURL` targets, remove the unavailable copy, keep the single-sentence RTL construction.
  Also redraw `85:2` (**T6**): name required, third rule is a **symbol** not uppercase.
- [ ] **`T-F01-B2` / `D2` · A04 privacy wording (blocked).** Frame `84:69` reads "Your data stays
  yours"; the app reads "Your material stays yours" and claims files are "never uploaded to be
  processed" — unsupported by `Core/AI/AIRouter`, which falls through to the cloud tiers and sends
  prompt text built from the material. **Blocked until the policy is ruled**; treat the current copy
  as unapproved.
- [ ] **`T-F01-B3` / `D4` · M14 offline-copies control (blocked).** The dialog is `T-F01-01`; the
  copies control ships only with a real capability, or is omitted. Never a control that pretends to work.
- [ ] **`T-F01-B4` / F07 · B02 / B03 / B04 integration (blocked on F07 `B05`).** The learning-style
  answer belongs to F03, the study-goals answers are consumed by F06's planner and nothing reads them
  yet, and "Go to dashboard" lands on the signed-in home because `B05` is F07's screen. Confirm the
  stored shapes with M2 and M3, and re-point the button only when `B05` exists.
- [ ] **`T-F01-B5` / `T8` / `D5` · light-mode sign-off (blocked).** All 15 archived light references are
  exported and mapped in the handover §8.2; **every screen needs a stated light position** before
  sign-off. Treating the archived page as an exclusion is not acceptable.
- [ ] Write and commit **test logs** for the four features you test — **F08, F09, F05, F17** — in `research/testing/`. Those are the features docs/02 §7 assigns to you from 1 Dec 2026. **Disclosed conflict:** you authored 10 F08 commits (sole author), 22 F09, 17 F05 and 2 F17, so these are **not authorship-independent** tests — see [doc 02 §7.1](02-FEATURE-LIST-OWNERSHIP.md). Existing logs `F03-saleh.md`, `F07-saleh.md`, `F09-saleh.md`, `F15-saleh.md` are preserved as historical record and **F05/F08 logs are currently missing**.
- [ ] **Split the codebase so others can own it:** hand each member their feature's key files and a 5-line explanation, so they can begin reviewing and correcting.
- [ ] Author the **sprint review recording** and the per-sprint goal for the current sprint (`research/sprints/sprint-<N>/goal.md`).
- [ ] Keep the security model current: rules + emulator tests as F12/F13 land.
- [ ] Cheat sheet: `research/cheatsheets/saleh.md`.

## M2, Mohammed Almadhoon (`202401702`)

**Develops:** F03 (summary), **F04** (flashcards and SM-2), **F11** (tutor content studio), F15 (co: RAG and retrieval) — groups **M-B**, **M-C** and shared **M-J**. **F05 is no longer yours** — it moved to M5 on 1 Dec 2026; see [doc 25 §3](25-OWNERSHIP-TRANSITION-2026-12-01.md).
**Tests:** **M-G** (F10) and **M-I** (F12, F16).

- [ ] **Take ownership of your four features** (F03, F04, F11, and your half of F15). Open each in the app, read the code, and find at least one real improvement per feature; commit it yourself (`git log --author` must show you).
- [ ] Own the **AI-quality story**: write prompt-evaluation notes and an accuracy review of generated summaries, cards and quiz answers (this is a headline innovation, §13 items 1, 2).
- [ ] Hand-write the parts that matter: the **SM-2 interval maths** and the **retrieval scoring**, so there is at least one piece of your work with no AI tool behind it.
- [ ] Write and commit **test logs** for **F10, F12, F16** in `research/testing/` — your M-G and M-I groups. *(Corrected 1 Dec 2026: the previous line named F06, F12, F13, which contradicted the "Tests:" line in the same section.)*
- [ ] Demo your own features at the sprint review.
- [ ] Cheat sheet: `research/cheatsheets/mohammed.md`.

## M3, Tasbeeh Saeed (`202305409`)

**Develops:** F06 (study plan), F07 (progress), F13 (subscription and payments), F15 (co: planner and AI router) — groups **M-D**, **M-E** and shared **M-J**. *(Unchanged in content on 1 Dec 2026; the **labels** moved: M-E → **M-D** for F06+F07, M-I → **M-E** for F13.)*
**Tests:** **M-A** (F01, F02, F14) and **M-C** (F11).

- [ ] **Take ownership of your four features.** Read the code, make a real change in each, and commit it under your own name.
- [ ] Own the **architecture and payments** story: document the `PaymentGateway` abstraction and the Tap sandbox flow (the ethics finding in the design document §16.1 is yours to defend).
- [ ] Hand-write the parts that matter: the **scheduler / planner** logic and the **AI cost-governor** budget maths.
- [ ] Write and commit **test logs** for **F01, F02, F14, F11** in `research/testing/` — your M-A and M-C groups. *(Corrected 1 Dec 2026: the previous line named F02, F08, F10, F14, which contradicted the "Tests:" line in the same section.)*
- [ ] Run the **emulator rules tests** and record the result (security is a coding-convention and LO3 talking point).
- [ ] Demo your own features at the sprint review.
- [ ] Cheat sheet: `research/cheatsheets/tasbeeh.md`.

## M4, Shahad Ashoor (`202305767`)

**Develops:** F08 (shared folders), F09 (group spaces), F10 (bookmarks) — groups **M-F** and **M-G**. **F02 is no longer yours** — it returned to M1 on 1 Dec 2026; your 21 F02 frames stay yours and are not renamed.
**Tests:** **M-B** (F03, F04) and **M-J** (F15).

- [ ] **Take ownership of your three features** (F08, F09, F10). Read the code, make a real change in each, and commit it under your own name.
- [ ] Own the **UI/UX and accessibility** story: run the VoiceOver, Dynamic Type (AX5), contrast and RTL passes and record the evidence (this is your contribution to the must-pass VIVA and to SDG 10).
- [ ] Own the **Figma prototype**: the frames already carry your student ID (`Shahad_202305767`); extend and wire them, and produce the `.fig` export checkpoint.
- [ ] Write and commit **test logs** for **F03, F04, F15** in `research/testing/` — your M-B and M-J groups. *(Corrected 1 Dec 2026: the previous line named F01, F04, F05, F11, which contradicted the "Tests:" line in the same section.)*
- [ ] Coordinate the **sprint review recording** so every member is filmed demoing their own work.
- [ ] Cheat sheet: `research/cheatsheets/shahad.md`.

## M5, Fatema Ghareeb (`202304804`)

**Develops:** **F05** (quiz generation and analytics — inherited, **do not rebuild it**), F12 (admin), F16 (admin-moderated group chat), F17 (active recall space) — groups **M-H** and **M-I**. **F04 moved to M2** on 1 Dec 2026.
**Tests:** **M-D** (F06, F07) and **M-E** (F13).

> **Joined 14 Oct 2026**, filling the brief's default fifth seat. Her two features were added with her and are **net-new**, so she authors them from her first commit — there is no "someone else wrote this" problem to work around, which is the whole point of this file.
>
> **Dated note, 1 Dec 2026 — the "two features" and "net-new" statements above are history.** She now owns
> **four** (F05, F12, F16, F17), and **F05 is *not* net-new**: it is inherited from M2 with **91 existing
> commits** and open PR #170. F16 and F17 remain net-new and the paragraph above still holds for those two.

- [ ] **Take ownership of your four features** (F05, F12, F16, F17). **F05 is inherited, not new** — read Mohammed's existing implementation in `Features/Quizzes` and the open stack (#169 ⊂ #170 ⊂ #168) before changing anything, and **do not restart it**. Read the surrounding code first (F09's `GroupChatView`, F04's `SpacedRepetition`), write a plan, then build F17's queue and settings and F16's moderator model; commit under your own name.
- [ ] Own the **spaced-repetition story**: be able to explain, out loud, how SM-2 computes the next interval and exactly where your Recall Space calls it. This is the F17 answer to the VIVA question *"what does this specific function do?"*.
- [ ] Hand-write the parts that matter: the **due-today queue ordering** and the **daily-limit / learning-step state machine**.
- [ ] Write and commit **test logs** for **F06, F07, F13** in `research/testing/` — your M-D and M-E groups. *(Corrected 1 Dec 2026: the previous line named F01, F05, F13, which contradicted the "Tests:" line in the same section.)*
- [x] Figma groups **N** and **O** (frames 142–154) — **drawn by M1 and M3** on 24 Oct 2026 and named for them. Your part is the feature spec and the review, not the drawing.
- [ ] Demo your own features at the sprint review.
- [ ] Cheat sheet: `research/cheatsheets/fatema.md`.

---

## Every sprint, every member, these artefacts

A member does not count as having contributed in a sprint until these exist for that sprint:

- [ ] `research/sprints/sprint-<N>/goal.md` includes your row in the per-member table (task ID, what you own, the evidence you will produce).
- [ ] `research/sprints/sprint-<N>/<yourname>-contribution.md` is filled in **as you go**, one row per session.
- [ ] At least one **authored commit or PR** on a feature you own or test (`git log --author="<you>"`).
- [ ] A **test log** for any feature you are the named tester of.
- [ ] You **demoed your own work** at the sprint review (recorded).
- [ ] `research/cheatsheets/<yourname>.md` is current.

## How a marker reads this

| They look at | They should find |
|---|---|
| `git shortlog -sne main` | five names, each with a real, spread-out commit count |
| `git log --author="<you>"` | commits through the sprint, not one dump on the last day |
| `research/sprints/sprint-N/` | a goal, a contribution log per member, a retro, a review recording |
| `research/testing/` | test logs where the tester is not the developer |
| `research/cheatsheets/` | one page per member that answers "where does this live and why?" |
| The Figma file | frames named with each member's own student ID |

> **The controlling sentence:** a strong teammate does not raise your Sprints mark. Your own attributable, timestamped evidence is the only thing that counts, and it has to exist **before** the review, not be assembled after it.

---

## Starter briefs: turnkey first commits (prepared by M1, 7 Oct 2026)

> M1's task in section **M1** is "split the codebase so others can own it". These three briefs do that: each is one real TODO from the code, with the files, the seam, the acceptance criterion and the exact commit to make. The work stays the teammate's to read, change, test and commit, so the git history stays theirs.

### ~~M2: track "Hard" separately from "correct" in SM-2~~ → **moved to M5, 23 Nov 2026**

The F04 starter brief is now under **M5** below, because the submitted Figma allocation gives F04
to Fatema. It is preserved verbatim; nothing was rewritten.

### M3: per-course exam dates that feed the planner

- **TODO:** `ios/StudyForge/StudyForge/Core/Planning/StudyPlan.swift:100` (docs/09 Q11)
- **What it is:** exam dates belong on the *plan*, not the profile, so a date cannot go stale; they have to reach the planner.
- **Key files:** `Core/Planning/StudyPlan.swift` (the model), `Core/Planning/StudyPlanner.swift` (the scheduler, which should weight a near exam harder), `Features/StudyPlan/StudyPlanWizardView.swift` (capture UI).
- **Done when:** dates can be entered and stored on the plan, the planner uses them, and a test proves a nearer exam changes the plan.
- **Suggested:** branch `feat/F06-exam-dates`; commit `feat(F06): capture per-course exam dates and feed the planner`.

### M4: a Firestore-backed BookmarkStore

- **TODO:** `ios/StudyForge/StudyForge/Core/Bookmarks/BookmarkStore.swift:14` (docs/05 §2.5)
- **What it is:** the bookmarks screen shows an empty store today; a Firestore implementation behind the existing protocol is what makes it demonstrable and survives a reinstall.
- **Key files:** `Core/Bookmarks/BookmarkStore.swift` (the protocol), `App/AppContainer.swift` (the single injection point), `Features/Bookmarks/*` (already written against the protocol).
- **Done when:** the implementation exists (`collections/{id}`, `bookmarks/{id}`, owner-only), `AppContainer` can select it, and a test proves a round-trip. Delete the TODO marker.
- **Suggested:** branch `feat/F10-firestore-bookmarks`; commit `feat(F10): add a Firestore-backed BookmarkStore`.

### M5: track "Hard" separately from "correct" in SM-2 *(F04 — moved from M2 on 23 Nov 2026)*

- **TODO:** `ios/StudyForge/StudyForge/Features/Flashcards/FlashcardReviewViewModel.swift:119`
- **What it is:** a "Hard" grade is an SM-2 *success*, but it is not the same as "Good" or "Easy", so the session summary currently folds it into `correctCount`.
- **Key files:** `FlashcardReviewViewModel.swift` (rating to count), `Core/Scheduling/SpacedRepetition.swift` (the SM-2 maths), `Features/Flashcards/FlashcardReviewView.swift` (the summary that shows the counts).
- **Done when:** the summary reports Hard distinctly, and a Swift Testing case in `StudyForgeTests/FlashcardReviewViewModelTests.swift` proves a Hard grade is counted separately. Delete the TODO marker.
- **Suggested:** branch `feat/F04-hard-grade-tracking`; commit `feat(F04): track the Hard grade separately in the session summary`.
- **Lane:** `bash tools/check-lane.sh M5`. `Features/Flashcards/`, `Core/Flashcards/` and both flashcard test files moved into Fatema's lane on 23 Nov 2026, so this brief is now executable without a carve-out.

> Each brief ends the same way: a reviewed, tested, committed change under the teammate's own git identity, plus a two-line note in `research/sprints/sprint-<N>/<name>-contribution.md`. That is exactly the evidence the "How a marker reads this" section looks for.

<!-- ##APPEND## -->