# M2 — Mohammed · Developer Handover

> **Owner of (from 1 Dec 2026):** **F03** AI Summary & Notes · **F04** Flashcards & Spaced Repetition · **F11** Tutor Content Studio · **F15** AI Study Companion *(shared with M3 Tasbeeh)* — groups **M-B**, **M-C**, **M-J**
> **Independent testing (from 1 Dec 2026):** **M-G** (F10) and **M-I** (F12, F16)
> **Standard:** [doc 19](../../19-FEATURE-MVVM-HANDOVER.md) · **Ownership:** [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2, §7 · **Index:** [README](../README.md)
> **Registers:** decision status in [doc 20](../../20-DECISION-REGISTER.md) · feature seams in [doc 21](../../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Status:** 🟡 Handover Prepared — feature specs written, frames and content inspected, **runtime verification pending**.
>
> **Changed 1 Dec 2026.** **F04 and F11 returned to you; F05 moved to M5 Fatema** — see the
> [transition record](../../25-OWNERSHIP-TRANSITION-2026-12-01.md) §3–§4. Both F04 (119 of its 134 commits) and
> F11 (124 of its 162) are **your own work being returned to you**, so nothing is inherited from another author.
> **PR #170 and its 91 F05 commits remain yours** — Fatema owns the *responsibility* going forward, not your
> commits, your branch or your PR. **Do not close, retarget or transfer #170.**

## 1. Assigned features

| Feature | Handover | Screens | Your role | Designated tester |
|---|---|---|---|---|
| **F03** AI Summary & Notes | **[F03-SUMMARIES.md](../F03-SUMMARIES.md)** | D01–D07 (7) | developer | **M4 Shahad** |
| **F04** Flashcards & Spaced Repetition | **[F04-FLASHCARDS.md](../F04-FLASHCARDS.md)** | E01–E09 (9) | **developer — returned to you** | M4 Shahad |
| **F11** Tutor Content Studio | **[F11-TUTOR.md](../F11-TUTOR.md)** | J01–J10 + J07b (11) | **developer — returned to you** | **M3 Tasbeeh** |
| **F15** AI Study Companion *(advanced)* | **[F15-AI-COMPANION.md](../F15-AI-COMPANION.md)** | H01–H08 (8) | **shared with M3 Tasbeeh** | M4 Shahad |

**35 screens total.** Read each feature file in full before touching code — all four already have substantial
implementations. **F04 and F11 are your own code returning to you; do not rebuild either.**

## 2. Your testing responsibilities (from `docs/02` §7)

| Feature you test | Group | Owner | Handover |
|---|---|---|---|
| **F10** Resource Bookmarking | M-G | M4 Shahad | [F10-BOOKMARKS.md](../F10-BOOKMARKS.md) |
| **F12** Admin Content Management | M-I | M5 Fatema | [F12-ADMIN.md](../F12-ADMIN.md) — 459 lines |
| **F16** Admin-Moderated Group Chat | M-I | M5 Fatema | [F16-MODERATION.md](../F16-MODERATION.md) — 429 lines |

**F02 is no longer yours to test** (it moved to M3's M-A group). You have **zero commits in F10, F12 and F16**, so
these three tests **are** authorship-independent — see [doc 02 §7.1](../../02-FEATURE-LIST-OWNERSHIP.md).

Testing means: run the owner's pass **and** fail scenarios, record evidence, and report — **never** "looks fine".

## 3. What already exists (do not rebuild)

| Feature | Existing on `develop` |
|---|---|
| F03 | `Features/Summaries` — 20 files: flow VM, configure/generating/result views, `SummaryGrounding`, edit/folder/quota views, `SummaryResponseCache`, `Summaries.strings` (77 × 2) |
| F04 | `Features/Flashcards` + `Core/Flashcards` + `Core/Scheduling` — **your own 119 commits** (15 by M1). E08 exists **only in your PR #169**, not on `develop` |
| F11 | `Features/Tutor` + `Core/Tutor` — 13 files on the branch, **41 in your PR #168**; internally connected but **application-unreachable** (no non-preview entry point). `TutorDashboardView` is the reachable baseline |
| F15 | `Features/Coach` — **7 files at `8672002` on `feat/ios-native-polish`, wired at `SignedInHomeView.swift`:570**; the 25-file `Core/AI/Companion` surface is **PR-only** (absent from the tree) |

**Historical contributions preserved — and the previous sentence here was factually wrong, so it is corrected
rather than repeated.** It claimed *"F04 flashcard work in PR #169 stays M5 Fatema's; F11 Tutor work in PR #168
stays M1 Saleh's"*. Verified from Git on 1 Dec 2026: **PR #169 and PR #168 are both authored by you
(`mohdalmadhon`)**, F04's code is **119 of your commits**, and F11's is **124 of yours** plus 38 of M1's. The
*rule* the sentence was trying to state still holds and is what matters: **do not adopt, restructure, reattribute
or delete another member's work.** F11's 38 M1 commits stay M1's even though the feature is now yours.

## 4. Your open PRs (unmerged — do not modify without approval)

| PR | Head | Relationship | State |
|---|---|---|---|
| **#169** | `c88c7be` | base of the stack | CI green |
| **#170** | `b2081eb` | contains #169 | CI green |
| **#168** | `c68c941` | contains #170 | **red — F15 companion engine test (§F15 §8)** |

They are **stacked** (#169 ⊂ #170 ⊂ #168), all target **`main`**, and each is missing ~35 `develop` commits. **Integration strategy is a Saleh decision (§7.1)** — do not rebase, merge or re-target them yourself, and do not assume Git will re-apply the same ancestor commits twice for you.

## 5. Shared F15 coordination rules (with M3 Tasbeeh)

1. **One handover, two people.** [F15-AI-COMPANION.md](../F15-AI-COMPANION.md) is the single spec for both of you — do not create a second one.
2. **Design authorship is fixed:** H05 Study Path and H06 Quiz-Me Voice frames are **M3's** (`…_Tasbeeh_202305409`). Do not redesign them.
3. **Implementation boundary is not yet approved** (owner decision). Until it is, **do not edit files the other person is working in**; announce the file list in the PR description and coordinate before touching `Core/AI/Companion/*` or `Features/Coach/*`.
4. **Shared primitives** (`PageMarker`, `CompanionGrounding`, `CompanionIndex`, `CompanionAnswer`) are used by both of you — agree before changing a signature and note it in the F15 file. Coordination practice, **not** a policy restriction.
5. **The offline grounding failure (§F15 §8) belongs to whoever owns the engine** — confirm ownership before fixing it, and never make the test pass by weakening the assertion.

## 6. Recommended implementation order (dependency-based)

1. **F05** — largest, most complete, and it owns the scoring rules F09 consumes.
2. **F03** — depends on F02 material text and shares the `PageMarker` grounding with F15; do it after F05 so the grounding seam is settled.
3. **F15 last and shared** — only after the `Features/Coach` vs `Core/AI/Companion` decision and the offline failure are resolved.

## 7. Pending owner decisions (not approved recommendations)

1. PR base branches (`main` vs `develop`) and whether the stack is merged as one superset or split per feature.
2. **F04** flashcard code in #169 vs **M5 Fatema's** current assignment.
3. **F11** Tutor code in #168 vs **M1 Saleh's** current assignment.
4. **F15 M2/M3 implementation boundary**.
5. **Canonical Coach/Companion** navigation and architecture.
6. Offline grounding failure: fix before handover or accept as known.
7. F05 canonical surfaces (`QuizGenerateView` vs `QuizBuilderScreen`; `QuizSessionView` vs `QuizTakeView`).
8. Any new design/business-rule ambiguity found while implementing (raise it, do not decide it alone).

## 8. Work that can proceed independently (no owner decision needed)

- Verify each exported frame against its screen and record visible differences (evidence only, no code).
- Trace call sites and report the navigation graph for Coach/Companion and the two quiz surface pairs.
- Confirm the offline test's root cause **without changing behaviour** (log/breakpoint), and document it.
- Fill missing Arabic strings in `Summaries`/`Quizzes` string tables **only after** listing which keys are missing.
- Extend tests that describe current behaviour (they cannot contradict a pending decision).

## 9. Master Cline prompt (self-contained — paste as-is)

> You are working on **StudyForge** (`IntelligentLearningPlatform`, SwiftUI, Feature-Based MVVM) as **M2 Mohammed**. Your features: **F03** Summary (`docs/handover/F03-SUMMARIES.md`), **F05** Quizzes (`docs/handover/F05-QUIZZES.md`), **F15** AI Companion (`docs/handover/F15-AI-COMPANION.md`, **shared with M3 Tasbeeh**). Read `docs/handover/members/M2-MOHAMMED.md` first, then `docs/19-FEATURE-MVVM-HANDOVER.md` §1–§5, then the relevant feature file, and look at the exported frames in `docs/design/f03|f05|f15/`.
>
> Work in this exact order:
> 1. **Verify repository** — branch `feat/ios-native-polish`, clean tree, record `git rev-parse --short HEAD`. Stop and report if anything is unexpected.
> 2. **Read the handover and design references** for the single feature you are implementing. One feature per session.
> 3. **Audit existing implementation and unmerged work** — the feature already exists on `develop` and in your stacked PRs (#169 ⊂ #170 ⊂ #168); list what already satisfies the acceptance criteria and what does not. Never plan work that already exists.
> 4. **Present an implementation plan** — files to touch, per-screen gaps, tests to add — and **wait for explicit approval**.
> 5. **Implement only the approved scope.** Do not restructure folders, do not rename or delete duplicate surfaces, do not modify F04/F11 code, do not add rejected features (D29 Exam Boost, D30 Study-to-Unlock).
> 6. **Run the available checks**: `xcodebuild` build for the iOS scheme and the affected test suites. Record the **full output verbatim**. If a check cannot run on this machine, write **NOT RUN** — never imply a pass.
> 7. **Report in detail**: per-screen status table, exact `git diff`, test output, and pass/fail evidence for the feature's demonstration scenarios. Where runtime access permits, include **Dark, Light, Arabic RTL, VoiceOver and Dynamic Type AX5** evidence; otherwise mark those **NOT RUN**.
> 8. **Wait for explicit approval before any local commit.**
> 9. **Commit granularly** — one file per commit, meaningful message scoped to the feature, following the repository's existing message style.
> 10. **Wait for separate approval before any push or PR action.** Never push to `develop` or `main`. **Saleh alone** handles protected-branch integration and merges.
>
> Rules: never claim a test passes without output; never weaken a failing assertion; never invent design values not in the frames; raise ambiguities instead of deciding them.

## Sprint plan — 29 November → 5 December 2026 (final submission 5 Dec)

> **Start today.** The deadline is the submission date. Nothing here asks you to rebuild working code
> (`OWN-19`, `TASK-15`).

**Your features: F03 · F05 · shared F15.** Testing: F02, F10, F12, F16.

| # | Work | Existing id / reference | Reuse (do not recreate) | Decision state |
|---|---|---|---|---|
| 1 | **F03 rename**: 60-character limit, empty/whitespace refused, Save and Cancel | F03 §16 D05 + **§24 `D05b`** | `SummaryEditSheet` **already** has a rename `TextField` + Cancel/Save — **extend it, do not fork it** | 60 is *designed*, not an approved rule — implement as the design shows, note it |
| 2 | **F03 delete**: confirmation, success and failure copy; materials/decks/quizzes survive | F03 §16 D03 + **§24 `D03b`** | `SummaryStore` delete path | retention/comment policy **U10 pending** — implement the copy's claim only |
| 3 | F03: citation chips and the AI-drafted flag survive a rename | F03 §16 D05 rule | `SummaryResponseCache` | none |
| 4 | F05: quiz session — inline feedback under the option, timer authoritative on submit | `T-F05-02` (provisional) | `QuizSessionViewModel`, `QuizFeedbackView`, `QuizScorecardView` | none — **start now** |
| 5 | F05: review lists **every** question including unanswered | `T-F05-03` | `QuizReviewView` | none |
| 6 | F05: keep **both** screen-code schemes; rename nothing | `C01` + `T-F05-04` | — | documentation decision; do not renumber |
| 7 | F15: retrieval → grounding → citation chips (H01–H04, H07) | F15 §10 pipeline, §26.4 | `CompanionIndex`, `CompanionEngine`, `CompanionGrounding`, `CompanionAnswer` | **U3** quota numbers; **U4** default mode |
| 8 | F15: an answer with no supporting chunk is **dropped**, never invented | F15 §26.4 `P04-G3`/`G4` | `droppedSentences` | none |
| 9 | F15: `On-device Only` must not reach the network, and says so | F15 §26.5 `P04-R5` | `AIRouter` | default mode **U4 OPEN** — implement the mode, not a default |

**Critical boundary:** **H05 (study path) and H06 (voice quiz) are M3's** — coordinate, do not redesign. The Coach ⇄ Companion duplication is **CONFLICTING**: **do not merge, delete or rewrite either engine** until an architecture decision exists (`P04-S2`).

**Daily objectives:** **29 Nov** items 1 and 4 committed · **30 Nov** items 2 and 5 · **1 Dec** items 3 and 6 · **2 Dec** items 7 and 8 · **3 Dec** item 9 + fix regressions · **4 Dec** screenshots, Arabic RTL, AX5, demo · **5 Dec** submit.

**Dependencies:** F03 consumes **F02 materials (M4)** — never assume a file survives import (D24). F15 needs **F07 mastery (M3)** and **F06 study time (M3)**; do not duplicate either. Your F15 half must not change an interface M3 consumes without agreeing it.

**Pass/fail to demonstrate:** a 61-character name is refused **with a reason** · Cancel leaves the stored title unchanged · a delete confirmation states exactly what survives · a wrong answer shows inline feedback, not a modal · a viewer-mode question with no chunk gets *"no source found"*, not a paragraph.

**Evidence:** one commit per file, a contribution-log row per session with hashes, pasted test output. **Figma simulation is not app evidence** (`TRACE-10`).

**Outside this sprint:** F15 voice quiz, F15 study-path generation, F05 cross-device sync, F03 bulk regeneration.

---

## Design synchronization (M06) — start here

> Appended by the design-sync pass; nothing above changed. This block tells you where the **verified** design
> references for your features live, so a fresh Cline session can start from the repository alone.

| Feature | Verified refs | New frames | Specifications | Handover |
|---|---|---|---|---|
| F03 | 7 | 0 | `docs/design/specifications/f03/` | [F03-SUMMARIES](../F03-SUMMARIES.md) |
| F05 | 10 | 0 | `docs/design/specifications/f05/` | [F05-QUIZZES](../F05-QUIZZES.md) |
| F15 | 8 | 0 | `docs/design/specifications/f15/` | [F15-AI-COMPANION](../F15-AI-COMPANION.md) |

**Read these two first, then the handover section named "Verified design synchronization (M06)":**

- [`docs/design/DESIGN-MANIFEST.json`](../../design/DESIGN-MANIFEST.json) — feature → screen → node id → deep link
  → PNG → specification → approval status → conflicts.
- [`docs/design/README.md`](../../design/README.md) — naming conventions, approval semantics, what is **not** published.

**Unchanged and still binding:** your feature lane, your tester assignment and your documented tasks. Design
extraction is **not** approval; D29/D30 stay rejected; a frame that contradicts an approved requirement is listed
as *Figma Update Required* and the requirement wins.

---

## Design references added 2026-11-29 — F03 supplementary states (read before editing D05/D03)

Two frames that had been deferred were recovered from the existing extraction chunks and are now **F03
supplementary references**. They describe behaviour **your** feature owns, and neither needs a new screen:

| Ref | State | Node | Reference | Specification |
|---|---|---|---|---|
| **`D05b`** | Rename sheet — *state of **D05*** | `946:88` | [`D05b_summary-rename-sheet_dark_946-88.png`](../../design/f03/D05b_summary-rename-sheet_dark_946-88.png) | `docs/design/specifications/f03/DARK-187-Rename-Sheet-Saleh-202300540__946-88.json` |
| **`D03b`** | Delete confirmation — *state of **D03*** | `946:66` | [`D03b_summary-delete-confirm_dark_946-66.png`](../../design/f03/D03b_summary-delete-confirm_dark_946-66.png) | `docs/design/specifications/f03/DARK-186-Delete-Confirm-Saleh-202300540__946-66.json` |

**What to do with them:** *extend* `SummaryEditSheet.swift` rather than building a second rename surface; present
`D03b` as a confirmation state over D03. Full detail, verified prototype wiring and proposed acceptance criteria are
in [`F03-SUMMARIES.md`](../F03-SUMMARIES.md) **§24**.

**Two things the prototype does *not* say, so do not implement a guess:**
- `D05b`'s **Cancel** and `D03b`'s **Delete** carry **no prototype action** — the post-delete destination is
  unverified.
- The **`16 / 60`** counter shows a *designed* 60-character limit; it is **design evidence, not an approved rule**.

**Authorship:** both frames are `_Saleh_202300540`. That is the design author, recorded as-is. You remain F03's
implementation owner — the two are different facts (`OWN-08`, `OWN-09`).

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

## Package 4 roadmap (2026-11-29)

Authority: [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../../IMPLEMENTATION-READINESS-2026-11-29.md) §3. **Assigned features (M2):** F03, F05, F15 — per the authoritative ownership table (doc 02). **Queue items you own:** 2 of the ten. **Implementation order:** F15 tier engine → F15 prompt store → F04 SM-2 "Hard" → F03/F05 verification.

Readiness counts (refs / indexed files / pending approvals): F03 11/22/11 · F05 10/10/10 · F15 8/19/8.

**Do not read** a missing `TODO`, an existing screen, or a green build as completion. The proposed F02/F11/F12 reassignments remain **inactive**; D29 Exam Boost and D30 Study-to-Unlock remain **rejected**; task identifiers in `docs/23` remain **provisional**. For M3 the order above is mandatory: F06 → F07 → F13 → shared F15.

**Actionable breakdown:** the per-feature Tasks/Subtasks/Parts view is [`docs/IMPLEMENTATION-TASKS-2026-11-29.md`](../../IMPLEMENTATION-TASKS-2026-11-29.md) — it names provisional
`docs/23` identifiers where they exist, describes the rest without inventing IDs, and points at the handover

## Requirement-level registers (2026-11-30) — open these first

Read your features' **Implementation registers** before the sprint table; they state what exists, what is missing and the
pass/fail, per task.

| Feature | Register | In one line |
|---|---|---|
| **F03** | `F03-SUMMARIES.md` **§25** | grounding, provenance and quota are **implemented and readable** (`SummaryGrounding`, `SummaryQuotaView`); the **60-character rename limit is not implemented** and is **design evidence, not an approved rule**; **delete has no confirmation** (`D03b` is a published state, the dialog is absent) |
| **F05** | `F05-QUIZZES.md` **§14** | the take-engine is the strongest unit: **idempotent submit** and a **timer that submits rather than discards** (`QuizTakeViewModel:200–216`); **`E08b` and `E09` have no view at all** — review must list every question, including unanswered |
| **F15** | `F15-AI-COMPANION.md` **§27** | **two units are independent and unblocked today**: the tier engine (`AITier.swift:114`) and the prompt store (`PromptTemplates.swift:22`); the **§8 red test lives in `Core/AI/Companion`, which is not in this tree**, so it cannot be reproduced here; H06 has **no baseline view**; engine choice (`P04-S2`) and the M2/M3 split are **unapproved** |

**Do not** merge, delete or rewrite either engine (`P04-S2`); **do not** treat `H05/H06` as yours to redesign (M3's design
authorship); **do not** add a second retrieval, index or allowance. `U3` (numbers) and `U4` (default privacy mode) are
open — implement the **mode**, never a default.
section holding each acceptance criterion.
