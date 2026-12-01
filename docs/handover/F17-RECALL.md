# F17 · Active Recall Space — SwiftUI developer handover

> **Implementation owner:** **M5 Fatema** · **Primary tester:** **M1 Saleh** (doc 02 §2.3, group **M-H**) — corrected 1 Dec 2026; was recorded as M4
> **Historical authorship:** the `O` frames (`148`–`154`, `…_Tasbeeh_202305409`) are **M3 Tasbeeh's** design; the `Core/Recall` engine is **M5's own code**. Neither is reattributed.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) Group O · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · dark `83:2` · light (archived) `1:4` · exports [`docs/design/f17/`](../design/f17/)
> **Status:** 🟡 **Handover Prepared — runtime NOT RUN.** **14 of 14** references exported at 2× (780 × 1688): **7 dark + 7 archived light**. The engine exists; **the UI does not exist in this tree**. No build, no device pass.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §13.
## 1. Feature card

| | |
|---|---|
| **Feature** | F17 — Active Recall Space (Anki-style) |
| **Role** | Student |
| **Main task** | Answer **one queue built across every deck** today, with Anki's learning steps and daily ceilings, and see honest retention statistics |
| **Documented flow (doc 02 §6)** | 1 Open the Recall Space · 2 due-today queue across **every** deck · 3 counts by state (new / learning / young / mature) · 4 optionally filter by deck · 5 start · 6 reveal · 7 rate Again/Hard/Good/Easy with the next interval · 8 learning steps (1m → 10m) graduate the card · 9 session summary · 10 retention, heatmap and streak update |
| **Documented edge cases (doc 02 §4)** | Nothing due (show the next due time) · daily new-card or review limit reached · a learning card answered Again returns to step 1 · a card deleted by another screen mid-session · limits or learning steps changed mid-session · offline |
| **Screens** | **7** — O01–O07, group O, all 390 × 844 |
| **Code folders** | `Core/Recall` **2 files, 318 lines** · scheduler `Core/Scheduling` **1 file** · **`Features/Recall` does not exist** |
| **Tests** | referenced in the model's TODOs; **none executed** |
| **Data** | `decks/{id}/cards` (`sr` gains `learningStep`), `recallSettings/{uid}` (owner-only) |

## 2. Screen inventory — verified frames and exports

Every ID and name was read from Figma by node traversal on 2026-11-25.

| Code | Exact frame name (dark) | Dark ID | Archived light | Tier | Dark export | Light export |
|---|---|---|---|---|---|---|
| **O01** | `DARK_148_RecallSpace_Home_DueToday_Tasbeeh_202305409` | **`164:2`** | `157:119` | P0 | `O01-recall-space-home-due-today-dark-164-2.png` | `O01-recall-space-home-due-today-light-archived-157-119.png` |
| **O02** | `DARK_149_RecallSpace_Session_Front_Tasbeeh_202305409` | **`163:270`** | `157:152` | P0 | `O02-recall-space-session-front-dark-163-270.png` | `O02-recall-space-session-front-light-archived-157-152.png` |
| **O03** | `DARK_150_RecallSpace_Session_Back_Rate_Tasbeeh_202305409` | **`163:293`** | `157:175` | P0 | `O03-recall-space-session-back-rate-dark-163-293.png` | `O03-recall-space-session-back-rate-light-archived-157-175.png` |
| **O04** | `DARK_151_RecallSpace_Daily_Limits_Tasbeeh_202305409` | **`163:326`** | `157:208` | P1 | `O04-recall-space-daily-limits-dark-163-326.png` | `O04-recall-space-daily-limits-light-archived-157-208.png` |
| **O05** | `DARK_152_RecallSpace_Stats_Tasbeeh_202305409` | **`163:361`** | `157:243` | P1 | `O05-recall-space-stats-dark-163-361.png` | `O05-recall-space-stats-light-archived-157-243.png` |
| **O06** | `DARK_153_RecallSpace_Filter_By_Deck_Tasbeeh_202305409` | **`163:434`** | `157:316` | P1 | `O06-recall-space-filter-by-deck-dark-163-434.png` | `O06-recall-space-filter-by-deck-light-archived-157-316.png` |
| **O07** | `DARK_154_RecallSpace_EmptyState_Tasbeeh_202305409` | **`163:469`** | `157:351` | P0 | `O07-recall-space-empty-state-dark-163-469.png` | `O07-recall-space-empty-state-light-archived-157-351.png` |

Link form: `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=164-2` (dash, not colon). Archived light is **historical evidence**, pending `SHARED-D1`.

## 3. Observed design evidence

**Method.** Layer trees read node-by-node on 2026-11-25. **Prototype connector data was NOT read.** Doc 03's summaries are quoted, never merged into observation.

### O01 — Recall Space home (`164:2`)

Hero card (334 × 152): **`42`** with **`cards due today`**, `Across all 6 of your decks`, `Next due in 3 h`. Four state counters (76 × 82): **`12 New · 6 Learning · 18 Young · 6 Mature`**. Primary **`Start session`** (334 × 54). A reassurance strip `Everything due is gathered from every deck`. **`Decks in the queue`** heading with a **`Statistics`** link on the same row. Four deck rows, each with a due count and a 146 wide progress track: `Chemistry 14 due`, `Biology 9 due`, `Physics 11 due`, `Mathematics 8 due`. Footer strip `New and review limits apply across all decks`. Gear icon in the header.
**Observed arithmetic:** 12 + 6 + 18 + 6 = **42** and 14 + 9 + 11 + 8 = **42** — the frame's numbers are internally consistent, which makes them a usable acceptance fixture.

### O02 — Session front (`163:270`)

Header `Recall Space` with ✕ and a back chevron; 334 × 6 progress track with a 117 fill and the label `7 of 20`; a **state chip** `Learning` (96 × 26); card 334 × 320 with a deck/topic line `Chemistry · Topic 4` and the question `What does Le Chatelier's principle predict when pressure increases?`; `Tap anywhere to reveal the answer`; an info strip `Card 7 of 20 · Chemistry deck`; a footer line **`Close any time — your progress is saved`**.
**Observed:** the state chip sits *above* the card, and the deck name appears **twice** (topic line and info strip) — a redundancy the build should resolve deliberately.

### O03 — Session back + ratings (`163:293`)

Answer card 334 × 250: the answer line, the explanation, and evidence `Source: p.12`. Four 76 × 68 ratings — **`Again <1m` · `Hard 10m` · `Good 1d` · `Easy 1d`**. Caption `Each button shows when the card comes back`. Strip **`Intervals come from the SM-2 engine`**.
**Observed:** `Hard` and `Easy` both read `1d`, and because the card is in the **Learning** state the buttons show **sub-day** values (`<1m`, `10m`) — exactly the learning-step behaviour `RecallLearning.outcome` implements. **Only one hit-area layer exists** (`Hit area · Good`, 60 × 44, overlapping the `Good` text); the other three buttons are drawn without targets.

### O04 — Deck options (`163:326`)

`Deck options` with a check icon; subtitle **`These apply to the Recall Space, not to one deck.`**; five label/value rows — `New cards / day → 20`, `Maximum reviews / day → 200`, `Learning steps → 1m → 10m`, `Graduate after → 1 day`, `Mature after → 21 days`; `Save options`; footnote **`Defaults match Anki: 1 min then 10 min, 20 new cards.`**
**Observed:** these five values are **exactly** `RecallSettings`' five fields and its defaults (`[1, 10] / 20 / 200 / 1 / 21`), and the subtitle matches the model's per-learner decision. **No stepper, picker or edit affordance is drawn** — the rows are read-only in the drawing.

### O05 — Statistics (`163:361`)

`Recall statistics` with a download icon; **`86%`** + `True retention over 30 days`; **`Card maturity`** card with a 200/66 two-segment bar, a legend **`Mature 134`** / **`Young 88`** and the line `222 cards in the Recall Space` (134 + 88 = 222 ✓); **`Reviews this month`** heatmap of **48** 22 pt cells (4 rows × 12) with `Darker means more cards reviewed`; **`7-day streak`** + `Longest streak this term: 19 days`.
**Observed gap:** "true retention" has no definition in the frame (does it count `Again` only, or `Again` + `Hard`?) — the formula is a **requirement**, and F17-D2 must fix it.

### O06 — Filter the queue (`163:434`)

`Filter the queue` with ✕; `Scope the Recall Space to one or more decks.`; four 334 × 62 rows each with a 24 pt checkbox — `Chemistry · 14 cards due` (**checked**), `Biology · 9 cards due` (**checked**), `Physics · 11 cards due`, `Mathematics · 8 cards due`; `Apply` / `Clear`; live count **`23 cards due in the selected decks`**.
**Observed arithmetic:** 14 + 9 = **23** ✓. The frame permits **multi-deck** selection while `RecallQueueBuilder.build(deckFilter:)` takes **one** `String?` — a real model/design mismatch → **F17-D2**.

### O07 — Empty state (`163:469`)

Two concentric discs (200 / 120) with a check glyph; **`Nothing due right now`**; `You have reviewed everything the scheduler asked for today.`; a card `Next card in 2 h 15 m` + `Tomorrow: 42 cards across 6 decks`; a second card **`7-day streak kept`** + `A rest day does not break it`; **`Browse decks`**; gear icon.

## 4. Existing code (verified at `bff7759`)

**`Core/Recall/RecallQueue.swift` — 146 lines.** `RecallQueueItem` (`id, deckId, deckTitle, card, state, learningStep`); `RecallQueue` (`items`, `counts`, **`deferredByLimit`**, `isEmpty`, `count(of:)`); `RecallQueueBuilder.build(decks:settings:learningSteps:now:deckFilter:)` — sorts decks by title, admits a card only if `card.sr.isDue(now:)` **or** it is learning, orders **learning → reviews (oldest due first) → new**, caps reviews by `maxReviewsPerDay` and new cards by `newCardsPerDay`, and reports overflow as `deferredByLimit`. Learning cards are deliberately **not** capped.

**`Core/Recall/RecallSettings.swift` — 172 lines.** `RecallCardState` (`new, learning, young, mature`); `RecallSettings` (five fields, every one clamped in `init`, plus `state(for:isLearning:)`); `RecallLearning` (`Outcome.stay/graduate/restart`, `outcome(step:rating:settings:)`, `firstStep`).
**Scheduler — `Core/Scheduling/SpacedRepetition.swift`:** `ReviewRating`, `SpacedRepetitionState`, `nextState`. **F17 calls it; it never edits it.**

| Screen | Existing symbol (baseline) | Status **in the current integration baseline** (`bff7759`) | Status **on Fatema's published branch** |
|---|---|---|---|
| O01 | `RecallQueueBuilder.build` | engine only, no view | **`RecallSpaceView.swift` (353 lines) + `RecallSpaceViewModel.swift` (212)** |
| O02 | `RecallQueueItem.state`, `learningStep` | engine only, no view | **`RecallSessionView.swift` (424) + `RecallSessionViewModel.swift` (492)** |
| O03 | `RecallLearning.outcome` + `SpacedRepetition.nextState` | engine only, no view | **Implemented** — intervals computed in the session view model; ≥ 48 tests |
| O04 | `RecallSettings` | model only, no store, no view | **`RecallSettingsStore` + `File` (82) + `InMemory` (47)**, `RecallSettings` extended (+100 lines) |
| O05 | — | nothing | **nothing** — retention/heatmap/streak absent on both |
| O06 | `deckFilter: String?` | single-deck only | single-deck only (`selectDeck(_ deckId: String?)`) — **needs adaptation** |
| O07 | `RecallQueue.isEmpty`, `deferredByLimit` | engine ready, no view | **Implemented** (`isEmpty`, `nextDueAt`, `deferredByLimit` exposed) |

**The five distinctions this file must keep apart**

1. **In the integration baseline** — `Core/Recall` (2 files, 318 lines) + `Core/Scheduling`. Nothing else.
2. **Implemented on `origin/feat/F17-recall-space` (tip `0fe41b9`)** — 4 views/view models, the settings store (3 files), 4 test suites. Not in the baseline, **not integrated**.
3. **Requires adaptation** — multi-deck filtering, durable persistence of the learning-step map, statistics, `AppContainer` wiring.
4. **Not implemented anywhere** — O05's retention, maturity split, heatmap and streak.
5. **Runtime verification NOT RUN** — nothing on either side has been executed on a simulator or device.

**A settings store is not a settings screen, and a screen is not a finished screen.** `RecallSettingsStore` proves the persistence seam exists; it does **not** prove O04 renders, saves, clamps visibly or is reachable. The session tests prove the model's behaviour; they do **not** prove the view passes. Local file persistence proves nothing about server enforcement.

**Wiring:** `AppContainer` does **not** reference `RecallQueue`, `RecallSettings` or `SpacedRepetition` for F17 — the modules compile but nothing injects them. **`Features/Recall/` does not exist.** The feature is therefore **engine-complete and UI-absent** — the inverse of F12.

## 5. Historical code — M5's own published branch (verified 2026-11-25)

| Item | Value |
|---|---|
| Branch | **`origin/feat/F17-recall-space`** — **tip `0fe41b9`** |
| Commits not in `develop` | **25**, all authored **and** committed by `FatemaGhareeb <202304804@student.polytechnic.bh>` |
| Files / lines vs merge-base `afd293f` | **23 files, +4,458 / −25** |
| Sprint 2 slice (19 Oct – 1 Nov) | **22 commits**; at its last commit **`29c1ce3`** the branch is **16 files, +2,866 / −6** |
| Sprint 3 slice (2 – 15 Nov) | **3 commits** (`f3dae7a`, `84b26e0`, `0fe41b9`) adding **7 files, +1,592 / −19** |
| Integrated into `develop` / `main` | **0 / 0** at this snapshot — nothing merged |
| Pull request authored by her | **none found** (`gh pr list --author FatemaGhareeb` → empty). PR **#86** carries the same branch name but was authored by **SalehAbdulla**, merged 15 Oct — M1's scaffolding, not hers |
| Other branches | `origin/feat/F16-moderated-group-chat` (`88b9298`) and `origin/docs/f16-f17-frames-built` (`08ab36f`) hold **0 commits** not already in `develop` |

**Why the older figures were wrong.** "22 commits, 16 files, +2,866" is the **Sprint 2 snapshot at `29c1ce3`** (27 Oct), not the branch tip. The three Sprint 3 commits added the F16 moderation **screens** and the F17 **views**, taking the branch to 25 / 23 / +4,458. Any document quoting the smaller numbers is describing October.

**File inventory on the branch (23):** `Core/Recall/` — `RecallSettingsStore`, `FileRecallSettingsStore`, `InMemoryRecallSettingsStore`, `RecallSettings` (modified); `Features/Recall/` — `RecallSpaceView`, `RecallSpaceViewModel`, `RecallSessionView`, `RecallSessionViewModel`; `Core/Groups/Moderation/` — `ChatModerationStore`, `FileChatModerationStore`, `InMemoryChatModerationStore`; `Features/Groups/Moderation/` — `ModeratorPresenceBanner`, `ModerationSheet`, `HiddenMessageTombstone`, `ModerationCopy`; modified **M4 files** — `GroupChatView`, `GroupChatViewModel`; tests — `RecallSpaceViewModelTests`, `RecallSessionViewModelTests`, `ChatModerationStoreTests`, `GroupChatModerationTests` (**≥ 48 `@Test` cases**) plus a one-line compile fix in `CourseDetailViewModelTests`; docs — `research/cheatsheets/fatema.md`.

**Reuse position (stronger than a proposal, still not an approval):** this is the **only** implementation of O01–O07 and of N01–N06. Nothing should be rewritten. `T-F17-14` ("port instead of rewrite") is therefore **already satisfied** — the work is to *integrate* it, not to author it again.

## 6. States, rules, persistence, offline

| Screen | Loading | Empty | Error | Success |
|---|---|---|---|---|
| O01 | counter skeletons | O07 handles nothing-due; limits exhausted → show `deferredByLimit` as "N more tomorrow" | retry | counters + Start |
| O02 | queue build | empty queue → O07 | card vanished mid-session → skip with a notice | reveal |
| O03 | n/a | n/a | rating write fails → inline, card stays | next card |
| O04 | settings load | defaults = Anki set | save refused (out of range) → inline | saved |
| O05 | stats load | "No reviews yet" | retry | retention + heatmap + streak |
| O06 | n/a | no decks → empty picker | apply with nothing selected → Clear-equivalent | filtered queue with live count |
| O07 | n/a | always the empty state | n/a | next due time + streak |

**Persistence.** `RecallSettings` is `Codable` and the rules make `recallSettings/{uid}` **owner-only**; **no store exists** and `AppContainer` has no slot for one. The learning-step position (`learningSteps: [cardId: Int]`) is **passed into** `build` and **never persisted** — so "close any time, your progress is saved" (O02) is currently **untrue for learning cards**. That is the single most important gap in the feature.

**Rules (in code, not executed):** a card enters the queue only when `isDue(now:)` or learning · learning cards are never capped · reviews are capped and the overflow is surfaced · `Again` restarts the step (`RecallLearning.outcome` → `.restart`) · `Good` advances and graduates at the last step · `Easy` graduates immediately · settings are clamped so an empty step list, a negative ceiling or maturity < graduation is unreachable.

**Input validation (proposed unless the frame draws it):** `newCardsPerDay` and `maxReviewsPerDay` are integers ≥ 0; `learningStepMinutes` drops non-positive values and falls back to `[1, 10]` when empty; `graduatingIntervalDays` is ≥ 1; `matureAfterDays` is ≥ `graduatingIntervalDays`; the filter needs ≥ 1 deck to Apply; a session cannot rate a card that is not in the queue.

**Navigation and integration (proposed — no prototype connector data was read):**

| Screen | Entry | Exit |
|---|---|---|
| O01 | a Recall Space entry from the Decks list (E01) — `T-F17-11` adds it | `Start session` → **O02** · `Statistics` → **O05** · gear → **O04** · deck row → **O06** scoped to that deck · empty queue → **O07** · back → Decks |
| O02 | O01 `Start session`, or `Keep going` | tap anywhere → **O03** · `✕` → O01 with progress saved |
| O03 | O02 reveal | a rating → the next **O02**, or the end-of-session summary · `✕` → O01 |
| O04 | O01 gear | `Save options` → O01 with the new ceilings applied to the next queue · back → O01 |
| O05 | O01 `Statistics` | export · back → O01 |
| O06 | O01 deck row, or a "Filter" affordance | `Apply` → O01 with the filtered queue and live count · `Clear` → O01 unfiltered · `✕` → O01 |
| O07 | O01 when `RecallQueue.isEmpty` | `Browse decks` → E01 · back → O01 |

**Offline.** Everything is local (`decks` is a local store), so the queue works offline by construction — but "offline" must not be *claimed* anywhere until a device pass confirms it. O07 is the frame doc 03 names as the offline-first demonstration.

## 7. MVVM mapping, localisation, RTL, accessibility, dependencies

**MVVM mapping (target).** `Features/Recall/Views/` ← `RecallSpaceView` (O01), `RecallSessionView` (O02/O03), `RecallSettingsView` (O04), `RecallStatsView` (O05), `RecallFilterView` (O06), plus the empty state as a subview of O01 rather than a screen · `ViewModels/` ← `RecallSpaceViewModel`, `RecallSessionViewModel`, `RecallSettingsViewModel`, `RecallStatsViewModel`, `RecallFilterViewModel` · `Models/` ← **stay in `Core/Recall`** (`RecallQueue`, `RecallQueueItem`, `RecallSettings`, `RecallCardState`) because F04 also reads the scheduler state · `Services/` ← a `RecallSettingsStore` protocol **only if** persistence is added (F17-D2); ≥ 1 real type or the folder does not exist.

**Injected via `AppContainer`:** `decks` (F04's `any DeckStore`), `progress`/`activity` (F07, for streak and heatmap), and — new — a `RecallSettingsStore` if F17-D2 chooses persistence. No view constructs its own queue.

**Cross-feature contracts:** **F04** decks and cards (`Flashcard.sr`) · **F04/F17 shared scheduler** (F17-D1) · **F07** streak/heatmap source of truth (O05 and O07 must not recompute a second streak) · F14 reminders ("next card in 2 h 15 m" must agree with the reminder engine) · F06 study plan (a planned session may deep-link into the queue).

**Localisation.** Every string on O01–O07 is new: state names, "cards due today", the limits strip, `Deck options` labels, the five settings names, retention/heatmap copy, and the empty-state sentence. All belong in `L10n` with `en` + `ar` in one commit; no feature-local `.strings` file (that is exactly the PR #169 mistake F04 must not repeat).

**RTL.** The heatmap must not mirror its row order (a calendar-like grid keeps its own direction); `1m → 10m` must render as an LTR run inside RTL text; the progress track fills from the leading edge; the four rating buttons keep their Again→Easy order (a learning order, not a reading order) and must **not** be reversed in Arabic.

**Accessibility.** Each rating button reads as "Again, less than one minute"; the heatmap exposes a summary ("48 days, 7 with reviews") because 48 individual cells are noise; the empty state's illustration is decorative and hidden from VoiceOver; the state chip must not rely on colour alone.

## 8. Security requirements (separate from feature behaviour)

| ID | Requirement | Evidence today |
|---|---|---|
| **SEC-F17-01** | `recallSettings/{uid}` is readable and writable **only** by its owner | rule written; **not executed** |
| **SEC-F17-02** | A learner cannot raise their ceiling above what the app offers (clamping is not only a UI affordance) | `RecallSettings.init` clamps in code; server-side clamp **absent** |
| **SEC-F17-03** | The queue never leaks another learner's cards into a session | queue is built from the injected `DeckStore`; **not executed** |
| **SEC-F17-04** | Review history used for retention/heatmap is personal and not shared with a tutor in raw form | no computation exists yet → **gap** |

## 9. Tasks — `T-F17-01…T-F17-14`

| ID | Type | Screens | Readiness | Change | Blocked by |
|---|---|---|---|---|---|
| T-F17-01 | impl | O01 | ready | `RecallSpaceView` on `RecallQueueBuilder.build`, with the frame's four counters | — |
| T-F17-02 | impl | O02 | ready | front face, progress, state chip, reveal-on-tap | — |
| T-F17-03 | impl | O03 | **blocked** | ratings with **computed** intervals from `RecallLearning` + `SpacedRepetition`; ≥ 44 pt targets on all four | F17-D1 |
| T-F17-04 | impl | O04 | **blocked** | `RecallSettingsView` + persistence (`RecallSettingsStore`) | F17-D2 |
| T-F17-05 | impl | O05 | **blocked** | retention formula, maturity split, heatmap, streak — and decide where streak truth lives (F07) | F17-D2 |
| T-F17-06 | impl | O06 | **blocked** | multi-deck filter (the model takes one `deckFilter`) | F17-D2 |
| T-F17-07 | impl | O07 | ready | empty state + next due time + streak preservation copy | — |
| T-F17-08 | impl | O02 | **blocked** | persist `learningSteps` so "progress is saved" is true | F17-D2 |
| T-F17-09 | impl | O01 | ready | surface `deferredByLimit` ("N more tomorrow") | — |
| T-F17-10 | impl | all | **blocked** | localisation keys in both catalogues | F17-D2 *(because the copy depends on the retention definition)* |
| T-F17-11 | impl | all | ready | `AppContainer` wiring + reachability from the Decks list (E01) | — |
| T-F17-12 | impl | all | **blocked** | mid-session card deletion and settings-changed-mid-session handling | F17-D2 |
| T-F17-13 | **verify** | O01–O07 | **blocked** | device pass: queue from more than one deck, full step-to-graduation session, pass/fail matrix | F17-D1 |
| T-F17-14 | impl | — | **blocked** | port `RecallSpaceViewModel`/`RecallSessionViewModel` from `0fe41b9` instead of rewriting | F17-D1 |

**Task origins.** F17 had **no handover before the M5 review**, so all fourteen IDs are **newly authored** from doc 02 §6 and the gaps §3 records. `T-F17-14` is a *porting* task (M5's own `0fe41b9` view models), not new scope. No F17 task is `orig`.

**Status and readiness (authoritative; supersedes the `ready`/`blocked` column above).** Status = what exists. Readiness = what may happen next. They are different questions, and a `B` task is **not** immediately actionable.

| ID | Status | What exists | Readiness |
|---|---|---|---|
| T-F17-01 | **B** | `RecallSpaceView` + `RecallSpaceViewModel` on the branch | **Awaiting integration approval** |
| T-F17-02 | **B** | `RecallSessionView` + VM | Awaiting integration approval |
| T-F17-03 | **B** | computed intervals in the session VM (16 step references) + tests | Awaiting integration approval (engine sign-off) |
| T-F17-04 | **B** | `RecallSettingsStore` + File + InMemory | Awaiting integration approval |
| T-F17-05 | **D** | nothing anywhere — no retention, maturity split, heatmap or streak | **Awaiting interface agreement** (F07 owns the streak) + product confirmation of the formula |
| T-F17-06 | **C** | single-deck `deckFilter`; frame wants multi-select | Ready for implementation |
| T-F17-07 | **B** | `isEmpty` / `nextDueAt` empty state + test | Awaiting integration approval |
| T-F17-08 | **C** | `learningSteps` held in memory only | Ready for implementation |
| T-F17-09 | **B** | `deferredByLimit` exposed + test | Awaiting integration approval |
| T-F17-10 | **C** | copy location unverified; O05 copy depends on the formula | Ready for implementation |
| T-F17-11 | **C** | no `AppContainer` wiring exists; the views live only on her branch | **Awaiting integration approval** — nothing can be wired before those views are in the baseline |
| T-F17-12 | **B** | deleted-mid-sitting and settings-mid-sitting tests pass in source | Awaiting integration approval |
| T-F17-13 | **I** | — | Partially actionable (graduated half can run) |
| T-F17-14 | **B** | already authored — nothing to port | Awaiting integration approval |

**The acceptance test is not the store, the test or the screen.** A settings store does not prove O04 renders or saves; a session test does not prove the view passes; a screen does not satisfy navigation, accessibility, localisation or integration. Each `B` task is closed only when its §10 **pass and fail** scenarios are demonstrated on the integrated build.


## 10. Per-screen pass / fail scenarios

| Screen | Pass scenario | Fail scenario |
|---|---|---|
| **O01** | 12/6/18/6 counters sum to 42 and match the four deck rows (14+9+11+8) | the hero total disagrees with the counters · a deck row shows a card that is not in the queue |
| **O02** | reveal on tap anywhere; progress 7/20 matches the position; close → reopen restores the same card | close loses a learning card's step · the state chip says `Learning` for a new card |
| **O03** | a learning card shows `<1m` / `10m`; a graduated card shows day intervals; choosing `Again` returns it to step 1 and it reappears in the same session | labels are hard-coded · `Easy` does not graduate · rating twice on one card |
| **O04** | set new/day to 5 → tomorrow's queue admits at most 5 new cards; an invalid value is refused | the value saves but the queue ignores it · learning steps become empty |
| **O05** | maturity 134 + 88 = 222; retention changes after a session; the heatmap's darkest day matches the most reviews | retention never changes · streak counted twice (O05 and O07 disagree) |
| **O06** | check Chemistry + Biology → live count 23 → Apply → the session contains only those two decks | Apply yields 42 (filter ignored) · count says 23 but the queue holds 42 |
| **O07** | nothing due → next due time and preserved streak are shown; `Browse decks` leaves the Recall Space | empty state shows 0 everywhere and loses the streak · next due time contradicts the scheduler |

## 11. Tests

**Required:** `RecallQueueBuilder` gathers cards from **more than one deck** (the model's own DoD) · limits admit at most `newCardsPerDay` / `maxReviewsPerDay` and report `deferredByLimit` · learning cards are never capped · ordering is learning → reviews (oldest due first) → new · `RecallLearning.outcome` covers all four ratings at step 0, mid-step and last step · graduation uses `graduatingIntervalDays` · `RecallSettings` clamps an empty step list, a negative ceiling and `matureAfterDays < graduatingIntervalDays` · the interval maths still comes from `SpacedRepetition.nextState` and is **not duplicated** · a full step-to-graduation session through the view model · one negative test per §10 fail row.

## 12. Pending decisions and Definition of Done

| ID | Decision | Evidence in the repository | Blocks |
|---|---|---|---|
| **F17-D1** | Keep one scheduling engine and Fatema's learning-step approach, without unnecessary engine changes | `docs/04` §1; `Core/Scheduling/SpacedRepetition.swift`; her branch calls it **unchanged** and a test asserts *"rescheduled by the SM-2 engine, field for field"* | T-F17-03, T-F17-13, T-F17-14 — **and F04's T-F04-05** |
| **F17-D2** | Reuse the existing settings store; complete durable learning-step persistence, multi-deck filtering and statistics. **F07 is the recommended shared streak source**; the retention formula and window remain **proposals** | `docs/02` F17 items 3, 4, 8, 10; her store + limits exist; streak is F07's data | T-F17-04/05/06/08/10/12 |

**What is settled and what is not.** Persistence of *settings* is settled — the store exists and is tested; nothing more is needed. Durability of the **learning-step map**, **multi-deck filtering**, **statistics**, and the **streak's owner** are not. The retention formula `(reviews − Again) / reviews` over 30 days is a **proposal offered for confirmation**, not an approved definition, and must not be presented as one.

**Shared with F04:** F17-D1 is the same decision F04's T-F04-05 waits on. It is recorded once here and cross-referenced there; it must not be resolved twice, in two directions. The recommendation is **no engine change** — M2's `SpacedRepetition` and its authorship stay untouched.

**Definition of Done:** builds on Simulator and device · `check-strings` + `check-tokens` pass · every O-screen's pass **and** fail scenario demonstrated · the queue proven to gather from more than one deck · a full learning-step → graduation session demonstrated · Arabic RTL verified (heatmap and rating order specifically) · AX5 + VoiceOver walked · dark **and** approved light · screenshots filed · `SpacedRepetition` unedited · M3's frame authorship and M5's branch authorship both intact.

## 13. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F17`. Specifications: `docs/design/specifications/f17/`.

### 13.1 Verified references (7)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| O02 | `163:270` | `DARK_149_RecallSpace_Session_Front_Tasbeeh_202305409` | `O02-recall-space-session-front-dark-163-270.png` | `9b853ff55f8d` | `DARK-149-RecallSpace-Session-Front-Tasbeeh-202305409__163-270.json` | canonical | unchanged | — |
| O03 | `163:293` | `DARK_150_RecallSpace_Session_Back_Rate_Tasbeeh_202305409` | `O03-recall-space-session-back-rate-dark-163-293.png` | `e2b3fea73007` | `DARK-150-RecallSpace-Session-Back-Rate-Tasbeeh-202305409__163-293.json` | canonical | unchanged | — |
| O04 | `163:326` | `DARK_151_RecallSpace_Daily_Limits_Tasbeeh_202305409` | `O04-recall-space-daily-limits-dark-163-326.png` | `c5b1f15be10f` | `DARK-151-RecallSpace-Daily-Limits-Tasbeeh-202305409__163-326.json` | canonical | unchanged | — |
| O05 | `163:361` | `DARK_152_RecallSpace_Stats_Tasbeeh_202305409` | `O05-recall-space-stats-dark-163-361.png` | `014f946e3cc9` | `DARK-152-RecallSpace-Stats-Tasbeeh-202305409__163-361.json` | canonical | unchanged | — |
| O06 | `163:434` | `DARK_153_RecallSpace_Filter_By_Deck_Tasbeeh_202305409` | `O06-recall-space-filter-by-deck-dark-163-434.png` | `8acdfec70e9f` | `DARK-153-RecallSpace-Filter-By-Deck-Tasbeeh-202305409__163-434.json` | canonical | unchanged | — |
| O07 | `163:469` | `DARK_154_RecallSpace_EmptyState_Tasbeeh_202305409` | `O07-recall-space-empty-state-dark-163-469.png` | `8fb6f77e57ab` | `DARK-154-RecallSpace-EmptyState-Tasbeeh-202305409__163-469.json` | canonical | unchanged | — |
| O01 | `164:2` | `DARK_148_RecallSpace_Home_DueToday_Tasbeeh_202305409` | `O01-recall-space-home-due-today-dark-164-2.png` | `e60701d4c8eb` | `DARK-148-RecallSpace-Home-DueToday-Tasbeeh-202305409__164-2.json` | canonical | unchanged | — |

All 7 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 13.2 What changed against the previous design

No new or changed references: all 7 frames are byte-identical.

### 13.3 Task continuation (no new task ids)

The task ids already used in this handover are **unchanged** — 2 found: `F17-D1`, `F17-D2`. This sync adds **no** new id, subtask or part.

Where §13.5 adds a state, extend **the task that already owns that screen** rather than opening a new
one: the screen listed in the group label is the anchor, and the existing task for that screen keeps its id, its
acceptance line and its commit scope.

### 13.4 Implementation guidance (SwiftUI)

- Specifications exist per frame; the SM-2 rating buttons are the part that must match exactly (interval labels included).
- **Preserve:** Recall home, session front/back, daily limits, stats, deck filter and empty state.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 13.5 States, navigation and validation

No state, navigation, validation or business rule changed for this feature: the sections above stand as
written. The verified references exist so an agent can measure copy and spacing from the specification
rather than from a screenshot.

### 13.6 Acceptance scenarios for the newly published frames

No new frame requires a new scenario. Re-run the pass/fail scenarios already listed above for this feature.

### 13.7 Unresolved and flagged

- None specific to this feature.
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

<!-- RECON-2026-11-29 -->
## 15. Sprint reconciliation — 2026-11-29 (18 points)

*Reconciled from repository evidence — manifest, specifications, Swift sources, git history. Not runtime-verified;
Figma simulation is not implementation evidence.*

1. **Requirements and approved decisions.** §4 stands unchanged. No item reconciled below depends on an unresolved
   decision (`docs/20-DECISION-REGISTER.md` §11 `U1–U10`); the design of every reference below already exists, so the
   work can start now. Implementing a `U` item's outcome without a recorded decision is out of scope.
2. **Authoritative ownership.** §3 stands unchanged and is the only authority. `docs/22-OWNERSHIP-CHANGE-PROPOSAL.md`
   is **not in force** and grants nobody anything.
3. **Tasks, subtasks and parts.** Existing official identifiers are preserved exactly; nothing is renumbered. The 151
   ids in `docs/23-TASK-ID-REGISTER.md` are **preserved as proposals — not activated, approved or authoritative** — do not cite them as tasks.
4. **Existing implementation and history.** **No dedicated module** is **not** the correct description. `Core/Recall` exists in this tree: `RecallQueue.swift` (146 lines) and `RecallSettings.swift` (172 lines), plus `Core/Scheduling/SpacedRepetition.swift`. What does **not** exist is a surface: `Features/Recall/` is absent and `AppContainer` wires neither `RecallQueue` nor `RecallSettings` (verified by `grep`). Presence of a module is still not evidence that the feature renders or runs, so every item stays **unverified at runtime** until a build/test run proves otherwise — but "source-presence only" must not be read as "nothing is implemented". It remains the accurate description for **F16**, whose model and policy exist with no UI.
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 7 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 7 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `O01` | `164:2` | canonical / unclassified | PENDING_REVIEW | `O01-recall-space-home-due-today-dark-164-2.png` | `DARK-148-RecallSpace-Home-DueToday-Tasbeeh-202305409__164-2.json` |
| `O02` | `163:270` | canonical / unclassified | PENDING_REVIEW | `O02-recall-space-session-front-dark-163-270.png` | `DARK-149-RecallSpace-Session-Front-Tasbeeh-202305409__163-270.json` |
| `O03` | `163:293` | canonical / unclassified | PENDING_REVIEW | `O03-recall-space-session-back-rate-dark-163-293.png` | `DARK-150-RecallSpace-Session-Back-Rate-Tasbeeh-202305409__163-293.json` |
| `O04` | `163:326` | canonical / unclassified | PENDING_REVIEW | `O04-recall-space-daily-limits-dark-163-326.png` | `DARK-151-RecallSpace-Daily-Limits-Tasbeeh-202305409__163-326.json` |
| `O05` | `163:361` | canonical / unclassified | PENDING_REVIEW | `O05-recall-space-stats-dark-163-361.png` | `DARK-152-RecallSpace-Stats-Tasbeeh-202305409__163-361.json` |
| `O06` | `163:434` | canonical / unclassified | PENDING_REVIEW | `O06-recall-space-filter-by-deck-dark-163-434.png` | `DARK-153-RecallSpace-Filter-By-Deck-Tasbeeh-202305409__163-434.json` |
| `O07` | `163:469` | canonical / unclassified | PENDING_REVIEW | `O07-recall-space-empty-state-dark-163-469.png` | `DARK-154-RecallSpace-EmptyState-Tasbeeh-202305409__163-469.json` |

7. **PNG and JSON specifications.** Every `darkPng` and `specification` above exists, and its SHA-256 is recorded in
   the manifest and re-verified after this edit (0 missing, 0 mismatched).
8. **Business rules.** §5 stands unchanged. The reconciled frames add *presentation* of states already governed by
   those rules; no new rule is inferred from a picture.
9. **Validation and authorization.** Unchanged. Where a state exists only in a supplementary frame, authority still
   comes from the rule and the server, never from the mock.
10. **Cross-feature dependencies.** `docs/21-CROSS-FEATURE-CONTRACTS.md` `C-01…C-13`; screen-id collisions
    (`C09`) mean a screen id is only meaningful together with its feature id.
11. **Required implementation changes.** Reuse the files below — **do not recreate working code**. A file is **never** classed from the absence of a marker (`docs/SWIFT-FILE-MAPPING.md` revision 2). The real work queue is the **two markers above** (`RecallQueue.swift:141` → O01 and its counters; `RecallSettings.swift:51` → localised O01 state labels plus the settings surface) and the **`T-F17-*` register in §9**, whose status column — not its readiness column — records what exists.

12. **Pass/fail scenarios.** Fail unless: the built screen matches its specification's `fingerprint` for text,
    layout, visibility and reactions; every documented state is reachable; every reaction lands on a real
    destination; authorization is enforced server-side as well as in the view. Pass = those hold and a test exists.
13. **Pending decisions.** None blocking the above. Items that would change *scope* are `U1–U10`; do not pre-empt.
14. **Definition of Done.** Screens implemented to spec · unfinished markers removed · tests added for each state ·
    no new business rule invented · design references cited by node id · ownership and task ids unchanged.
15. **December 5 deliverables.** The screens in point 6 that this feature owns, their states, and passing tests;
    everything in point 16 stays out of the sprint.
16. **Later work.** Re-extraction/hash diff of frames not re-verified in this pass, manual Present-Mode testing, and
    any feature work blocked on `U1–U10`.
17. **Evidence.** `docs/design/DESIGN-MANIFEST.json` (262 refs), `docs/design/specifications/**`, `git log`,
    `docs/design/_fresh/recon-audit.json` (audit result), `docs/SWIFT-FILE-MAPPING.md` (full file-level table).
18. **Status.** *Reconciled — documentation and design evidence only. No runtime claim, no authorization claim.*

## §19 Package 4 readiness (2026-11-29)

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F17**: **7** reference entries (**7** canonical, **0** design-only), **7** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **2** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **2** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **Two** self-declared markers exist (`RecallQueue.swift:141` O01, `RecallSettings.swift:51` localised counters), and the absence of a marker would still not have meant completeness. Owner and pending decisions are in the readiness document §1 and §4.

## 16. Requirement-level verification of `T-F17-01…14` (2026-11-30)

**Identifiers preserved; status column in §9 stays authoritative.** This section adds what the **engine** does today, read
directly. **Runtime `NOT RUN`.**

### The engine, as it is
- `Core/Recall/RecallQueue.swift` (146 lines): `RecallQueueItem(id, deckId, deckTitle, card, state, learningStep)`;
  `RecallQueue(items, counts, deferredByLimit, isEmpty, count(of:))`; `RecallQueueBuilder.build(decks:settings:
  learningSteps:now:deckFilter:)` — sorts decks by title, admits a card only if `card.sr.isDue(now:)` **or** it is
  learning, orders **learning → reviews (oldest due first) → new**, caps reviews by `maxReviewsPerDay` and new by
  `newCardsPerDay`, and reports overflow as **`deferredByLimit`**. Learning cards are deliberately **not** capped.
- `Core/Recall/RecallSettings.swift` (172 lines): `RecallCardState {new, learning, young, mature}`; five clamped fields;
  `state(for:isLearning:)`; `RecallLearning.Outcome {stay, graduate, restart}`, `outcome(step:rating:settings:)`,
  `firstStep`.
- `Core/Scheduling/SpacedRepetition.swift` is **called, never edited** (`F17-D1`).

### Task-by-task
| ID | Status now | Why |
|---|---|---|
| `T-F17-01` O01 screen | **B** — view only on the branch | engine complete; no `Features/Recall` in baseline |
| `T-F17-02` O02 front | **B** | same |
| `T-F17-03` O03 ratings + computed intervals | **B** · engine-signed | intervals come from `RecallLearning` + `SpacedRepetition`; **`F17-D1` gates any change** |
| `T-F17-04` O04 settings | **B** | `RecallSettings` is `Codable`; **no store in baseline** |
| `T-F17-05` O05 statistics | **D — nothing anywhere** | no retention, maturity split, heatmap or streak. The **formula is a proposal, not an approved definition** (`(reviews − Again) / reviews` over 30 days) |
| `T-F17-06` O06 multi-deck filter | **C — ready** | `build(...deckFilter: String?)` takes **one** deck; the frame permits multi-select (live count 14+9=23). A real model/design mismatch |
| `T-F17-07` O07 empty state | **B** | `isEmpty` + `nextDueAt` + `deferredByLimit` exist |
| `T-F17-08` learning-step durability | **C — ready** | `learningSteps` is **passed into** `build` and **never persisted**, so O02's *"close any time — your progress is saved"* is **currently untrue for learning cards**. This is the single most important gap in the feature |
| `T-F17-09` surface `deferredByLimit` | **B** | the engine exposes it; no view |
| `T-F17-10` localisation | **C** | O05 copy depends on the retention definition, so it follows `T-F17-05` |
| `T-F17-11` `AppContainer` wiring + reachability | **C** | verified: `AppContainer` references **neither** `RecallQueue` nor `RecallSettings` |
| `T-F17-12` mid-session deletion / settings change | **B** | tests exist on the branch |
| `T-F17-13` device verification | **I — partially actionable** | the graduated half can run once the views are integrated |
| `T-F17-14` port, don't rewrite | **B** | already authored on `0fe41b9`; the work is **integration** |

**Rules to preserve:** learning cards are never capped; reviews are capped and the overflow **surfaced**, not hidden;
`Again` restarts the step; `Easy` graduates immediately; settings are clamped so an impossible combination is
unreachable; the **recall streak is not F07's study streak** (C-04, `P02-B10`) — two counters, never merged.
**Persistence reality:** `recallSettings/{uid}` is owner-only in the rules and **unexecuted**; the store is local.

**Not inspected:** `Core/Scheduling/SpacedRepetition.swift` body and `RecallQueue`'s builder body beyond its signature
lines, and the branch-only views.
