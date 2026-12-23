# 24, Team integration status

> Written **30 Nov 2026** by M1 (Saleh Abdulla, 202300540) after fetching every remote branch.
> This page answers one question at any moment: **what is merged, what is verified, and what is
> waiting on a decision?** It is the operational companion to [doc 21](21-FINAL-SPRINT-PLAN.md)
> (the plan) and [doc 23](23-FIRESTORE-AND-REALTIME.md) (the data layer).

---

## 1. The finding that matters most

**`origin/develop` has not moved since 7 November** (`4a7ab1b3`, PR #163). Every member has
continued working on branches, so three weeks of feature polish, tests and evidence sits unmerged.

| | |
|---|---|
| Upstream `develop` | `4a7ab1b3` · **7 Nov 2026** |
| Local `develop` (M1) | `1bab7f41` · includes the Firestore/cloud work **and** M3's F06 fix |
| Local `feat/F02-firestore-data-layer` | `1a914a07` · **986 tests / 145 suites green** |
| Pushed anywhere | **nothing since 7 Nov** |

That is a project-level risk, not a git detail: with `develop` stale, CI validates a three-week-old
tree, every branch drifts further from the integration line, and a marker running
`git log origin/develop` sees a project that stopped.

---

## 2. Branch register, verified 30 Nov

Ordered by merge priority. "Unmerged" is commits ahead of `origin/develop`.

| # | Branch | Owner | Unmerged | Last commit | Verified? | Risk |
|---|---|---|---|---|---|---|
| 1 | `feat/F06-wizard-clock-consistency` | **M3 Tasbeeh** | **23** | 30 Nov | ✅ **951 tests green in isolation, merged locally, 973 green after merge, zero file overlap** | none |
| 2 | `feat/F03-AI-SUMMARY` | M2 Mohammed | 99 | 28 Nov | ⬜ not yet reviewed | medium — largest branch |
| 3 | `feat/F04-flashcards` | M2 Mohammed | 84 | 28 Nov | ⬜ | medium |
| 4 | `feat/F05-quizzes` | M2 Mohammed | 78 | 28 Nov | ⬜ | medium |
| 5 | `feat/F15-companion` | M2 Mohammed | 70 | 29 Nov | ⬜ | medium — co-owned with M3 |
| 6 | `feat/F11-studio-polish` | M2 Mohammed | 91 | 28 Nov | ⬜ | medium |
| 7 | `feat/F03-summary-polish` | M2 Mohammed | 31 | 28 Nov | ⬜ — stacked on #2 | low |
| 8 | `feat/F09-group-revision-spaces` | M4 Shahad | 15 | 9 Nov | ⬜ | low — smallest |
| 9 | `feat/ios-native-polish` | **M3 Tasbeeh** | 901 | 30 Nov | ⬜ **decision needed** | **high — see §3** |

Mohammed's branches are **stacked**, not independent (F03-summary-polish sits on top of
F03-AI-SUMMARY). Merge them **in the order above** or the later ones will replay earlier cherry-picks
and conflict with themselves.

---

## 3. `feat/ios-native-polish` — a documentation dump, not a polish pass

Measured from the diff against `develop`:

| | |
|---|---|
| Commits ahead | 901 |
| Files changed | **732** |
| Insertions | **1,120,969** |
| Per-frame Figma JSON specs (`docs/design/specifications/**`) | **262 files**, ~8,000–13,000 lines each |
| Everything else (docs, `.github/workflows/ios.yml`, `CONTRIBUTING.md`, `tools/tests/*`) | **470 files** |

The specs are per-frame exports named with the frame and its student ID
(`DARK-65d-StudyPlan-Calendar-Month-Tasbeeh-202305409__841-2.json`). They are genuine evidence for
the mockup marks. They are also, at this size, **the end of readable history**: after landing them,
`git log --stat`, `git diff` and clone size all become unusable for the rest of the project.

**Decision required (Q15 in [doc 09](09-RISKS-OPEN-QUESTIONS.md)):**

| Option | Effect | Verdict |
|---|---|---|
| **A** — land all 732 files | everything in one place; every future diff is buried | workable, not advised |
| **B** — land the 470 docs/tooling files, keep the 262 spec JSONs on a dedicated `docs/design-specifications` branch, linked from [doc 03](03-SCREEN-INVENTORY.md) (the Figma feature map, `docs/17-FIGMA-FEATURE-MAP.md`, arrives on this branch rather than on `develop`) | keeps the evidence reachable without polluting the app's history | **recommended** |
| **C** — land none of it; the `.fig` stays the source of truth | smallest repo; the JSON evidence is not in git | acceptable if the `.fig` is submitted |

---

## 4. Merge protocol (used for M3's F06, reuse for the rest)

A branch is merged only after **all four** hold. This is what caught the F06 work order and what
will catch the next one:

1. **Review the diff, not the commit count** — `git diff --name-only origin/develop...origin/<branch>`
   and check for files outside the owner's lane, and for generated or binary noise.
2. **Build and test the branch in isolation**, before it meets anything else:
   `git checkout -b review/<name> origin/<branch> && xcodebuild test`. M3's branch: 951 green.
3. **Merge with `--no-ff`** so the branch stays readable as a unit, and re-run the suite **after**
   the merge — the combination is what ships, not the branch.
4. **Delete the review branch** and record the result here.

Verified so far: `F06-wizard-clock-consistency` → merged `1bab7f41`, **973 tests green**.

### 4.1 PR #173 `chore/lane-1dec-allocation` (M3's lane policy) — merged 5 Dec 2026

Merged as `aca22b59` after the four steps, with one deviation recorded deliberately:

| Step | Result |
|---|---|
| 1. Diff review | **one file only**, `tools/check-lane.sh` (+108/−14). Protected-branch refusal, `CARVE_OUTS` and the `xcodeproj` ban are unchanged |
| 2. Isolated test | guard syntax passes; permission matrix probed on a tree where the policy is the base |
| 3. `--no-ff` merge + re-run | merged, **973 tests green** on `develop` |
| 4. Recorded | here |

**What the matrix probe actually showed** (each row = one staged file on a correctly named branch):

| Member | File | Result |
|---|---|---|
| M5 | `Core/Groups/Moderation/GroupModeration.swift` | **yours** — the F16 self-carve defect is fixed |
| M4 | same file | refused (the carve-out still protects M5's screen) |
| M2 | `Core/Planning/StudyPlanner.swift` | refused |
| M5 | `Core/Quizzes/Quiz.swift` | **yours** — the F05 transfer works |
| M2 | same file | refused |
| M3 | `backend/firestore.rules` | allowed (project-wide grant) |
| M5 | `backend/firestore.rules` | refused |
| owner | `docs/` | allowed (repo-wide grant) |

**The deviation:** merged with `--admin` because both required checks fail from an **account-level GitHub
Actions billing lock** (runs terminate in ~2s with zero steps), not from the change. The approval and a
comment on the PR record why, so the bypass is attributable rather than silent. Local verification stood in
for CI: syntax, permission matrix, docs gates, and the suite.

**Consequence to be aware of:** `PROJECT_WIDE=1` for M3 and repo-wide app access for the owner mean the lane
guard no longer constrains those two members. `FEATURES` banners still print the ownership, so the record of
who owns what survives, but enforcement for M1 and M3 is now a matter of agreement rather than a rule.

### 4.2 The Sprint 4 notification-dependency set — merged 23 Dec 2026

Merged into `feat/F02-firestore-data-layer` under the four-step protocol, for the minimal set F14
notifications actually read from (M2's `F07-progress-and-achievements`, 569 commits, was **skipped**
as a bulk-doc risk — see §3's reasoning on `ios-native-polish`):

| Branch | Owner | Step 1 diff | Step 2 isolation | Step 3 merge | Verdict |
|---|---|---|---|---|---|
| `feat/F06-reminder-reconciliation` | M3 | 3 files, **in lane** (`Core/Planning/Reminder*`, `StudyReminderReconciliationTests`) | **8 tests green after one test fix** | `--no-ff` clean, merged | ✅ **merged** |
| `feat/F06-session-reminders-granular` | M3 | 1 file (`StudySessionReminderSyncTests`) | ⬜ | ⬜ | pending |
| `feat/F04-flashcards` | M2 | 18 files, Flashcards lane | **merged after reconciling a documented collision** | `--no-ff`, merged | ✅ **merged** |
| `feat/F03-summary-firestore` | M2 | 27 files, Summaries lane | **merged after the same duplicate-collision fix** | `--no-ff`, merged | ✅ **merged** |
| `feat/F09-group-revision-spaces` | M4 | 11 files, Groups lane | **auto-merged clean** (no conflicts) | `--no-ff`, merged | ✅ **merged** |
| `feat/F06-session-reminders-granular` | M3 | 1 test file (`StudySessionReminderSyncTests`) | auto-merged clean | `--no-ff`, merged | ✅ **merged** |

**Why the isolation test for `F06-reminder-reconciliation` needed a fix (worth recording).** M3's branch
predates `tools/test-ios.sh`, so its own tree cannot run the suite; the merge landed into mine and the
8-test suite was run there. On the current toolchain the strict-concurrency region checker **could not
type-check** `withTaskGroup { group.addTask { @MainActor in await coordinator.handle(event) } }` — a
compiler limitation ("pattern that the region-based isolation checker does not understand"), not a logic
defect. Fixed in `StudyReminderReconciliationTests` by launching the six overlapping reconciles as
independent main-actor `Task`s and awaiting them (same overlap, no region-checker limitation).
`ReminderReconciliation.swift` + `ReminderSyncingStudyPlanStore+Reconciling.swift` — the seam, the
closed event set and the coordinator — merged **unchanged**.

**The M1 handover is now unblocked:** `ReminderReconciliationCoordinator(reconciler: studyPlans)` plus
the three `handle(...)` calls (`permissionChanged`, `preferencesChanged`, `sceneBecameActive`) that the
`ReminderSyncingStudyPlanStore+Reconciling.swift` header prepared but did not apply — Phase 1.

**`feat/F04-flashcards` (M2) — a duplicate data-layer collision, reconciled.** M2 and I independently
wrote the same deck-Firestore pair: his `DeckFirestoreMapper` + `FirestoreDeckStore` (+ `DeckWriteGate`,
position-ordered cards) and mine (`1decc598`, `df02ca16`; my own mapper + store + `DeckFirestoreMapperTests`).
Add/add conflict in `DeckFirestoreMapper.swift` and `FirestoreDeckStore.swift`, plus a content conflict in
`AppContainer.swift` and a review-session conflict in `FlashcardReviewViewModel.swift`. Resolved as:

- **Data layer → M2's** (his is the flashcards lane and the newer design: `DeckWriteGate` deadline-retry
  and `position`-ordered cards). My duplicate `DeckFirestoreMapper.swift`, `FirestoreDeckStore.swift` and
  my `DeckFirestoreMapperTests.swift` were dropped; his `FlashcardDecksTests` + `FlashcardBugFixTests` stay.
- **`AppContainer` → mine** (keep the general `summaries`/`decks`/`quizzes` selection that also handles
  the real-project Firestore stores; F04's line was the narrower hard-coded pair).
- **`FlashcardReviewViewModel.rate` → both**: M2's persistence/retry (persist first, then update counts,
  keep the card on an error) with my `sessionDuration`/`sessionStartedAt` timer kept on completion.
- **Two real defects in M2's branch fixed to make it compile/pass**: `FlashcardReviewView` used `statTile`
  and `dynamicTypeSize` that were not defined anywhere on his branch (added both); `FlashcardBugFixTests`
  expected ~67% accuracy with one Hard, but his `accuracy` was `correctCount/reviewedCount` (33%) —
  changed `accuracy` to count Hard (`(correct + hard) / reviewed`) so the test's intent holds.
- **Commit hygiene on the merged history** (`tools/check-commits.sh --range 1cba77ee..HEAD` → **log OK**):
  two teammate commits the merge brought in failed the check — M2's `10cceb5b` was made under his Mac's
  local-account name (aliased to him in `.mailmap`, the same class as M4's Gmail alias) and a
  non-Conventional `F04` subject (`5119e29c`) is the one active entry in `commit-hygiene-allowlist.txt`.
  Neither could be reworded without a force-push (docs/12 §5).

### 4.3 The F02 library tail — closed in code (23 Dec 2026)

After the notification merges, three F02 gaps from the Sprint 4 goal were closed, each with tests:

| Task | What landed | Tests |
|---|---|---|
| **F02-f** — confirmed delete | a `confirmationDialog` names the material; delete is two taps (was one tap in the row menu) | `MaterialLibraryTests`, 2 |
| **F02-e** — browse state survives relaunch | `LibraryBrowseStateStoring` restores query/sort/filter on `load()`; an invalid stored sort falls back to default | `LibraryBrowseStateTests`, 4 |
| **F02-c** — reader resumes | `ReadingPositionStoring` remembers the `[page N]` per material; resumed via `scrollPosition(id:)`; a stale page falls back to the top | `ReadingPositionTests`, 7 |

F02-a (download the cloud copy), F02-b (generate-now → the F03/F04/F05 generators) and F02-d (import
success/failure) were already built and tested (`LibraryFilterTests`, `SummarySavedFlowTests`,
`FlashcardGenerateViewModelTests`, `QuizGenerateViewModelTests`, `ImportMaterialTests`).

**H-5 — the AX3 simulator run found real truncations on Home and on the dashboard header (23 Dec 2026).**
Setting Dynamic Type to AX3 (`xcrun simctl ui <udid> content_size accessibility-extra-extra-extra-large`)
on the iPhone 17 sim showed: the Home greeting clipped to "Good afternoon,…" and the streak to
"3-day…"; the Tutor Studio / Admin header clipped its greeting to "Good…" and the avatar monogram to a dot.
Cause: Home still passed `combinesLines: true` at AX sizes and `SFStreakWeekStrip` kept seven letters + the
label on one line; `SFDashboardHeader` kept title + trailing + avatar on one line with a one-line title and
a monogram that scaled past its 44 pt circle. Fixed: the greeting uses the stacked form when
`dynamicTypeSize.isAccessibilitySize`; the strip stacks its dots over the label; `SFDashboardHeader` stacks
the title over the trailing row and the monogram is capped to the circle (plus an AX3 preview added).
1324/191 still green; AX3 Home + AX3 Tutor Studio figures are in the Sprint 4 report (`assets/ax3-*.png`).

**The same AX3 pass on the other roots found three more.** Library title clipped to "Big-O cheat s…"
(the tile, `fixedSize` chip and menu squeezed the text to a third); Progress tiles wrapped mid-word
("Mas-tery", "strea-k") with the caption clipped; Study's large title to "Study comp…" and its scope
chip to "3 materia…". Fixed: the library row stacks at AX sizes (`MaterialLibraryView`), the shared
`SFStatRow` stacks one tile per line, and `CoachHomeView` uses the inline title bar at AX sizes with
the chip wrapping (rounded rect, not a capsule). Verified by OCR of the re-captured AX3 screens:
"Mastery / Day streak / This week", "Big-O cheat sheet", "Study companion", "3 materials · 28 pages".
1326/192 green; 4 more AX3 figures in the report (9 total).

### 4.4 The Sprint 4 submission pack — `uploadable` (23 Dec 2026)

`bash tools/check-sprint-pack.sh 4` → **sprint 4 is uploadable** (18 ✓, 0 ✗). What is in
`research/submissions/sprint-4-2026-12-23/` and what still needs the owner:

| File | State |
|---|---|
| `report.html` · `report.css` · `report.js` | written (cover, §1 goals, §2 features, §3 what broke, §4 the app, §5 cuts, §6 connections, §7 evidence) |
| `sprint-4-contribution-saleh-abdulla-202300540.pdf` | built — 7 pages (`bash tools/build-sprint-pdf.sh sprint-4`) |
| `evidence/commits.txt` · `files-changed.txt` | generated by `tools/build-sprint-evidence.py --sprint 4` (the `--sprint 4` range was added to that tool) |
| `evidence/tests.txt` | the measured run: **1324 tests in 191 suites** (owner must re-run before upload) |
| `evidence/firestore-read.txt` | a real read via `scripts/verify-writes.mjs` (service key present locally) |
| `evidence/deployed-rules.txt` | `check-deployed-rules.js` → **match** (rules deployed 2026-12-23 after 111 emulator rule tests passed) |

**Still owner/device:** re-run `bash tools/test-ios.sh` and paste the summary; the docs/26 §6
human test + more screenshots; push the branch so the evidence URLs resolve.

## 5. What is *actually* left before the app is done

Unchanged from [doc 21 §5A](21-FINAL-SPRINT-PLAN.md), with the integration work now in front of it:

| Gate | State |
|---|---|
| G1 clean repo builds | ✅ (a detached worktree build verified on 29 Nov) |
| G2 cloud media | ⏳ **waiting on the Cloudinary unsigned preset** — one console step |
| G3 database | 🟨 `materials` done and exercised live; 5 core collections + 6 others remain |
| G4 core loop on a clean install | ⬜ blocked by G3 |
| G5 hardening | ⬜ |
| G6 VIVA | ⬜ |
