# M2 — Mohammed · Developer Handover

> **Owner of:** **F03** AI Summary & Notes · **F05** Quiz Generation & Analytics · **F15** AI Study Companion *(shared with M3 Tasbeeh)*
> **Standard:** [doc 19](../../19-FEATURE-MVVM-HANDOVER.md) · **Ownership:** [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2, §7 · **Index:** [README](../README.md)
> **Status:** 🟡 Handover Prepared — all three feature specs written, frames and content inspected, **runtime verification pending**.

## 1. Assigned features

| Feature | Handover | Screens | Your role | Primary tester |
|---|---|---|---|---|
| **F03** AI Summary & Notes | **[F03-SUMMARIES.md](../F03-SUMMARIES.md)** | D01–D07 (7) | developer | M1 Saleh |
| **F05** Quiz Generation & Analytics | **[F05-QUIZZES.md](../F05-QUIZZES.md)** | E01–E09 + E08b (10) | developer | M1 Saleh |
| **F15** AI Study Companion *(advanced)* | **[F15-AI-COMPANION.md](../F15-AI-COMPANION.md)** | H01–H08 (8) | **shared with M3 Tasbeeh** | M4 Shahad |

**25 screens total.** Read each feature file in full before touching code — all three already have substantial implementations on `develop`.

## 2. Your testing responsibilities (from `docs/02` §7)

| Feature you test | Owner | Handover |
|---|---|---|
| **F02** Material Upload & Course Library | M4 Shahad | [F02-LIBRARY.md](../F02-LIBRARY.md) |
| **F10** Resource Bookmarking | M4 Shahad | [F10-BOOKMARKS.md](../F10-BOOKMARKS.md) |
| **F12** Admin Content Management | M5 Fatema | not yet written |
| **F16** Admin-Moderated Group Chat | M5 Fatema | not yet written |

Testing means: run the owner's pass **and** fail scenarios, record evidence, and report — **never** "looks fine".

## 3. What already exists (do not rebuild)

| Feature | Existing on `develop` |
|---|---|
| F03 | `Features/Summaries` — 20 files: flow VM, configure/generating/result views, `SummaryGrounding`, edit/folder/quota views, `SummaryResponseCache`, `Summaries.strings` (77 × 2) |
| F05 | `Features/Quizzes` — **6 files at `8672002` on `feat/ios-native-polish`** (`origin/develop` = `4a7ab1b`, identical); the richer surface (session VM, shaper, scorecard, insights, attempt log, review, `Quizzes.strings`, four suites) is **PR-only** |
| F15 | `Features/Coach` — **7 files at `8672002` on `feat/ios-native-polish`, wired at `SignedInHomeView.swift`:570**; the 25-file `Core/AI/Companion` surface is **PR-only** (absent from the tree) |

**Historical contributions preserved, ownership unchanged:** **F04** flashcard work in PR #169 stays **M5 Fatema's**; **F11** Tutor work in PR #168 stays **M1 Saleh's**. Do not adopt, restructure or delete either.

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

