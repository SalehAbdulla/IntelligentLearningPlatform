# F04 · Flashcards & Spaced Repetition — SwiftUI developer handover

> **Implementation owner (from 1 Dec 2026):** **M2 Mohammed** — **returned** to the member who wrote it · **Designated tester:** **M4 Shahad** (doc 02 §2.3, group M-B)
> **Historical authorship:** the `E` frames (`…_Mohammed_202401702`) **and** the flashcards code in **PR #169** are **M2's own** (119 of 134 code commits). Moving F04 to M2 in Dec 2026 **returned it to its author**; **no frame was renamed and no commit reattributed.** The 23 Nov 2026 assignment to M5 is preserved as history — **M5 authored 0 F04 commits**.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) Group E · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · dark **"6 · Screens (dark, default)"** (`83:2`) · light **"3 · Light screens (archived, out of scope)"** (`1:4`) · exports [`docs/design/f04/`](../design/f04/)
> **Status:** 🟡 **Handover Prepared — runtime NOT RUN.** 9 dark + 9 archived-light frames located, **18 of 18** design references exported at 2× (780 × 1688) and layer-inspected. No build, no simulator, no device pass.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §13.
## 1. Feature card

| | |
|---|---|
| **Feature** | F04 — Flashcards & Spaced Repetition |
| **Role** | Student |
| **Main task** | Turn studied material into reviewable cards and have them scheduled automatically |
| **Documented flow (doc 02 §4)** | Generate config → review/edit cards → start session → flip → rate Again/Hard/Good/Easy → SM-2 writes the next due date → session summary |
| **Sub-tasks (doc 02 §6)** | 1 Choose source + card config · 2 Generate cards · 3 Review/edit before saving · 4 Save to deck · 5 Start review session · 6 Flip + rate · 7 SM-2 next due date · 8 Session summary |
| **Documented edge cases** | Zero cards generated · duplicate cards vs existing deck · rating then closing early (partial save) · offline creation (queue for sync) |
| **Screens** | **9** — E01–E09, group E, all 390 × 844 |
| **Code folders** | `Features/Flashcards` **8 files** · `Core/Flashcards` **5 files** · scheduler in `Core/Scheduling` **1 file** |
| **Tests** | `DeckStoreTests` · `FlashcardGenerateViewModelTests` · `FlashcardReviewViewModelTests` |
| **Data** | `decks/{id}`, `decks/{id}/cards` (doc 05 §2) |

## 2. Screen inventory — verified frames and exports

Every ID and name below was read from the Figma file by node traversal on 2026-11-25; none is inferred. **All 18 exports exist** in [`docs/design/f04/`](../design/f04/) at **780 × 1688** (2× of 390 × 844).

| Code | Exact frame name (dark) | Dark ID | Light ID | Tier | Dark export | Light export |
|---|---|---|---|---|---|---|
| **E01** | `DARK_42_Decks_List_Mohammed_202401702` | **`85:800`** | `1:1020` | P0 | `E01-decks-list-dark-85-800.png` | `E01-decks-list-light-archived-1-1020.png` |
| **E02** | `DARK_43_Flashcards_Generate_Config_Mohammed_202401702` | **`85:850`** | `1:1067` | P0 | `E02-flashcards-generate-config-dark-85-850.png` | `E02-flashcards-generate-config-light-archived-1-1067.png` |
| **E03** | `DARK_44_Flashcards_Generating_Mohammed_202401702` | **`85:885`** | `1:1099` | P0 | `E03-flashcards-generating-dark-85-885.png` | `E03-flashcards-generating-light-archived-1-1099.png` |
| **E04** | `DARK_45_Deck_Detail_Mohammed_202401702` | **`85:904`** | `1:1115` | P0 | `E04-deck-detail-dark-85-904.png` | `E04-deck-detail-light-archived-1-1115.png` |
| **E05** | `DARK_46_Flashcard_Review_Front_Mohammed_202401702` | **`85:946`** | `1:1154` | P0 | `E05-flashcard-review-front-dark-85-946.png` | `E05-flashcard-review-front-light-archived-1-1154.png` |
| **E06** | `DARK_47_Flashcard_Review_Back_Rate_Mohammed_202401702` | **`85:962`** | `1:1167` | P0 | `E06-flashcard-review-back-rate-dark-85-962.png` | `E06-flashcard-review-back-rate-light-archived-1-1167.png` |
| **E07** | `DARK_48_Flashcard_Session_Summary_Mohammed_202401702` | **`85:988`** | `1:1190` | P0 | `E07-flashcard-session-summary-dark-85-988.png` | `E07-flashcard-session-summary-light-archived-1-1190.png` |
| **E08** | `DARK_49_Flashcard_Manual_Create_Edit_Mohammed_202401702` | **`812:158`** | `818:113` | P1 | `E08-flashcard-manual-create-edit-dark-812-158.png` | `E08-flashcard-manual-create-edit-light-archived-818-113.png` |
| **E09** | `DARK_50_Flashcards_Offline_EmptyState_Mohammed_202401702` | **`812:206`** | `818:146` | P1 | `E09-flashcards-offline-empty-state-dark-812-206.png` | `E09-flashcards-offline-empty-state-light-archived-818-146.png` |

Link form: `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-800` (dash, not colon).

The archived-light frames carry the same screen names **without** the `DARK_` prefix (their node names were not re-read in this pass; the IDs are verified and the exports are filed). Light is **historical evidence**, pending `SHARED-D1`.

## 3. Observed design evidence

**How this section was produced.** Each dark frame's layer tree was read node-by-node (name, type, geometry, `hidden` flag) on 2026-11-25. Everything marked **Observed** is what the frame actually contains. Doc 03 §3's one-line summaries are **written descriptions**, reproduced below in a separate column so they are never mistaken for an inspection result. **Prototype connector data was NOT read in this pass** — the metadata exposes layers, not wires — so every interaction below is labelled *inferred from hit-area layers* or *proposed*.

| Code | Observed in the frame (layer-verified) | Doc 03 written description (not observation) |
|---|---|---|
| **E01** | Title `Decks`; `+ New deck` button (106 × 34 visual, 44 pt hit area); a cross-feature chip `Quizzes ›` beside the title; **3** deck cards, each with title (`Trees & Graphs` / `Organic Chem` / `Linear Algebra`), card count (`42 cards` / `30 cards` / `24 cards`), a 72 pt mastery ring reading **`64%` on all three cards**, a due pill (`18 due` / `0 due` / `6 due`) and `Last reviewed 2d ago`; back chevron; an **instance** `B2 / Floating Bottom Nav · Study` (358 × 82) pinned at the bottom | deck cards with card count, due-today badge, mastery ring, last-reviewed label; `+ New deck` primary |
| **E02** | `Make flashcards`; source line `Lecture 4 — Trees.pdf`; **Card count** segmented control `10 / 20 / 30 / 50` with four 83.5 × 44 hit areas and a `Pill · Count · 20` selected variant (**20 preselected**); **Difficulty** `Easy / Medium / Hard` (Medium selected); **Card type** `Q&A / Cloze / Image / Reverse` (Q&A selected); **Source range** row `Pages 1–40` plus a `Range · change` affordance over a 334 × 52 hit area; CTA whose **label tracks the count**: `Generate 20 cards` | card-count stepper, difficulty segmented control, card-type selector, source-range picker, Generate |
| **E03** | `Generating cards`; engine badge `On-device · private` with a bolt glyph; counter `12 of 20 cards`; progress track 334 wide with a 134 wide fill (**≈40 %**); one live card preview (`Q: What is a leaf node?` / `A: A node with no children.`); a config echo `Medium · Q&A · Pages 1–40` drawn at `x=354` (**outside the 390 frame — a design defect, see F04-D3**); `Cancel` (334 × 50); back chevron | streaming card-by-card progress, engine badge, cancel |
| **E04** | `Trees & Graphs`, `CS201 · 42 cards`; four counters **Due 18 · New 8 · Learning 4 · Mastered 12** (76 × 72 each); `Study now` primary; `Cards` section with **4** rows (`What is a binary tree?`, `Define tree height`, `In-order traversal order?`, `What is the root?`), each with an 8 pt mastery dot and a chevron over a 54 pt row; `Edit deck` over a 334 × 44 hit area | deck header, due/new/learning/mastered counters, card list with mastery dot, Study now, Edit deck menu |
| **E05** | Close `✕` with a 44 pt hit area; `7 / 20`; progress track 334 with a 117 fill (**≈35 %**); question card 334 × 420 containing `What is the time complexity of search in a balanced binary search tree?`; `Tap anywhere to reveal`; a **flag** glyph plus a hidden `Icon · flag (filled)` variant and a 44 pt hit area (**this is the "bookmark card" of doc 03, drawn as a flag**); a back chevron *and* the ✕ coexist | large question card, progress bar, reveal hint, bookmark icon, close-with-progress-saved |
| **E06** | Answer card 334 × 340: `O(log n)`, the explanation line, and a provenance chip `p.14 cite`; **four** 76 × 76 rating buttons with a second line each — `Again <1m`, `Hard 2d`, `Good 5d`, `Easy 11d`; prompt `How well did you recall?`; ✕ close. **No hit-area layer exists on any rating button** — the only interaction affordance in this frame is the ✕ | answer face + explanation, four ratings with next interval, provenance chip |
| **E07** | Success check disc; `Session complete`; three stats — **Reviewed 20 · Accuracy 85 % · Time 6m**; streak row `Streak extended to 13 days` with a flame glyph; `Next review: tomorrow, 08:00`; `Keep going` then `Done` (both 334 × 54, that order) | session stats, next due date, streak increment, Done / Keep going |
| **E08** | `Edit card` with a deck chip `Trees & Graphs`; `Front` label + 334 × 92 field prefilled with the question; a 300 × 44 hit area labelled **`Back`** sitting where the *answer* field's label should be, followed by the 334 × 104 answer field; `Deck` row `Trees & Graphs ▾`; `Tags` chips `#Balancing`, `#Complexity`; `Attach image` / `Delete card` side by side; `Save card`; `Cancel`. **No validation state is drawn** | front/back editors, image attach, tags picker, deck selector, Save |
| **E09** | `Organic Chem` + `Offline` chip; banner `You're offline` and `Last synced today, 08:12. Reviews are sa…` (**the layer's text overflows its frame and is truncated in the drawing**); empty card `No cards due today` + `You reviewed all 30 cards in this deck.`; `Study ahead anyway`; `Back to decks`; back chevron | empty state "No cards due today", offline banner, last-synced timestamp |

**Design defects and ambiguities found by inspection (recorded, not fixed in Figma):**

1. **E01** — the mastery ring reads `64%` on all three cards: the value is a placeholder, so the ring's real range and its accessibility label are undefined by the design.
2. **E03** — the config echo sits outside the frame; a faithful build must move or truncate it, and that deviation is recorded rather than silently "fixed" in Figma.
3. **E06** — the four rating buttons carry no hit-area layers, so the tap target is a build decision that must be ≥ 44 pt and proven on device.
4. **E08** — the layer named `Back` is the answer field's label **and** a 44 pt hit area; the build must not turn that row into a navigation control.
5. **E09** — the sync sentence is truncated inside its own text frame; the full copy must be authored in `L10n`, not clipped.

**What the frames do not contain at all:** a *generation error* state, a *duplicate-card* state, a *rating-failed* state, a *zero-cards-generated* state, any Arabic/RTL variant, any Dynamic-Type variant, and any light-mode state for E08/E09 beyond the archived copies. Those are **proposed requirements** in §6, never design evidence.

## 4. Existing code (verified at `bff7759`)

**Domain — `Core/Flashcards` (5 files):** `Deck`, `Flashcard` (carries `sr: SpacedRepetitionState`), `DeckStore` (protocol), `FileDeckStore`, `InMemoryDeckStore`.
**Scheduler — `Core/Scheduling` (1 file):** `SpacedRepetition` (`ReviewRating`, `SpacedRepetitionState`, `nextState`) — the **single** interval source, shared with F17.
**UI — `Features/Flashcards` (8 files):** `DeckListView`+`DeckListViewModel`, `DeckDetailView`+`DeckDetailViewModel`, `FlashcardGenerateView`+`FlashcardGenerateViewModel`, `FlashcardReviewView`+`FlashcardReviewViewModel`.

| Screen | Existing symbol | Status (source read, not run) |
|---|---|---|
| E01 | `DeckListView` / `DeckListViewModel` | implemented |
| E02 | `FlashcardGenerateView` / `FlashcardGenerateViewModel` | implemented |
| E03 | inside `FlashcardGenerateView` | **unverified** — no separate generating screen was found |
| E04 | `DeckDetailView` / `DeckDetailViewModel` | implemented |
| E05 / E06 | `FlashcardReviewView` / `FlashcardReviewViewModel` | implemented |
| E07 | inside `FlashcardReviewView` | **unverified** — no session-summary surface was identified |
| E08 | **absent** in this tree (PR #169 has it) | **missing** |
| E09 | empty states present; no offline/sync copy | partial |

**Reachability:** the deck screens' exact entry point was **not re-traced** in this pass — treat "reachable" as **unverified** until a `NavigationLink` trace or a device run confirms it. A file existing is not a wired screen.

## 5. Historical implementation — PR #169 (verified)

| Item | Value |
|---|---|
| PR | **#169** — OPEN · base **`main`** · head `feat/F04-Tech-Architecture-Cost` |
| **Head commit** | **`c88c7bed51fea13941615a43fad58110bcd50e34`** (verified via `gh pr view 169`) |
| Not the source | **`c68c941` is a *F15* commit**; it also carries F04 files, so it must **not** be cited as F04's source |
| Unique files | `FlashcardEditorSheet` · `FlashcardEdit` (**E08**) · `FlashcardImagePreparer` + `FlashcardImageStore` · `FlashcardReviewLog` + `FileFlashcardReviewLog` (**persistence**) · `FlashcardReviewStats` (**E07 data**) · `DecksHomeView`, `DeckOverviewView` (alternate E01/E04) · `ar.lproj/Flashcards.strings` (**feature-local catalogue**) |
| Tests in the PR | referenced by the PR; **not executed** |
| Authorship | **M2 Mohammed** — preserved; adoption must cite PR #169 / `c88c7be` |

**Integration options (proposal, not approval):** (a) adopt #169 as the baseline; (b) keep this 8-file tree and port E08 + imaging + review log; (c) a hybrid. **Recommended: (b)** — smallest diff, keeps the reachable tree, inherits Mohammed's work. **Blocked by F04-D1 / F04-D2**; no merge, cherry-pick, rebase or retarget is performed or approved.

## 6. States, rules, validation

| Screen | Loading | Empty | Error | Success |
|---|---|---|---|---|
| E01 | ring skeletons | "No decks yet" + New deck | retry banner | cards with due badge |
| E02 | n/a | Generate disabled until a range is chosen | inline validation | progress → E03 |
| E03 | streaming progress | zero cards → back to E02 | cancel keeps no partial deck | deck saved |
| E04 | counters load | "No cards in this deck" | retry | counters + Study now |
| E05/E06 | item load | n/a | rating failure inline | next interval shown |
| E07 | n/a | n/a | n/a | stats + next due |
| E08 | n/a | Save disabled while front/back are empty | inline | card in deck |
| E09 | n/a | "No cards due today." | offline banner | next due time |

**Rules:** a rating **requires** a revealed card; SM-2 writes `interval`, `ease`, `dueAt`; **one scheduler** shared with F17 (F17-D1) — no competing engine; offline creation must not claim sync (no queue exists).

**Validation (proposed):** card count within the segmented set {10, 20, 30, 50}; source range inside the material's page count; front/back non-empty after trimming; tag length bounded; duplicate detection by normalised front text (F04-D3 decides whether duplicates are blocked or merely flagged).

**Navigation and integration (proposed — no prototype connector data was read in this pass):**

| Screen | Entry | Exit |
|---|---|---|
| E01 | the Decks/Study entry from the signed-in home; the frame also draws the `B2 / Floating Bottom Nav · Study` instance | deck card → **E04** · `+ New deck` → a deck editor (no dedicated frame) · `Quizzes ›` → F05 · back → home |
| E02 | a material or summary detail (F02/F03) — the frame's source line `Lecture 4 — Trees.pdf` names a material | `Generate` → **E03** · back → the source screen |
| E03 | automatic, from E02's `Generate` | success → **E04** (deck saved) · `Cancel` → **E02** with no deck written |
| E04 | E01 deck card, or the end of E03 | `Study now` → **E05** (or **E09** when nothing is due) · `Edit deck` → the card editor · back → **E01** |
| E05 | E04 `Study now` | reveal → **E06** · `✕` → **E04** with progress saved |
| E06 | E05 reveal | a rating → the next **E05**, or **E07** when the queue empties · `✕` → **E04** |
| E07 | the last rating of a session | `Keep going` → **E05** · `Done` → **E04** |
| E08 | E04 `Edit deck` → a card row, or a deck's "add card" affordance | `Save card` → **E04** · `Cancel` → **E04** |
| E09 | E04 `Study now` with zero due cards | `Study ahead anyway` → **E05** · `Back to decks` → **E01** |


## 7. MVVM mapping and dependencies

`Views` ← the 4 view files · `ViewModels` ← the 4 VM files · `Models` ← `Deck`, `Flashcard` (**stay in `Core/Flashcards`**, shared with F17) · `Services` ← `DeckStore`, `FileDeckStore`, `InMemoryDeckStore` (**stay in `Core`**) · **no `Features/Flashcards/Services/`** unless generation moves into F04.

**Injected via `AppContainer`:** `decks` (`any DeckStore`), `materials` (F02), `ai`, `summaries` (F03), `studyPlans` (F06).

**Cross-feature contracts:** F02 materials (generation source) · F03 pipeline · **F07** mastery/activity/streak (E01's ring and E07's streak) · **F17** decks + `sr.learningStep` (**shared scheduler**) · F14 reminders.

**Localisation, RTL and accessibility (requirements, not observations).** Every visible string on E01–E09 comes from `L10n` with an `en` **and** an `ar` entry in the same commit — including the rating labels and their interval suffixes, the empty/offline copy, and the tombstone-free error text; **no feature-local `.strings` file** (the PR #169 catalogue is exactly the mistake to avoid). In RTL the rating row keeps its Again→Easy order (a learning order, not a reading order), the progress track fills from the leading edge, and `2d`/`<1m` stay LTR runs. Accessibility: each deck card is **one** element ("Trees & Graphs, 42 cards, 18 due, 64 percent mastery"); each rating button reads "Again, less than one minute"; the mastery ring must expose its value as text, because the frame draws all three rings at `64%`; and the E06 ratings need ≥ 44 pt targets that the frame does not draw.

## 8. Security and privacy

Material text is personal study content: it stays local (D24) and must never be logged. Generation must respect the AI quota and routing policy (F13/F15). F04 introduces no new permission model. `decks/{id}` and `decks/{id}/cards` remain owner-scoped per `backend/firestore.rules`; those rules are **static text read from the repository and are not proof of runtime enforcement** (nothing was deployed or executed in this pass).

## 9. Tasks — `T-F04-01…T-F04-12`

Categories are reconciled: **`impl`** changes shipped code · **`verify`** produces runtime evidence and **never** changes code · **`docs`** changes documentation only. Verification work is listed **once** per feature — the earlier draft split E01–E09 reachability across several rows.

| ID | Type | Screens | Readiness | Change | Blocked by |
|---|---|---|---|---|---|
| T-F04-01 | impl | E01–E07 | ready | diff this tree against PR #169 and classify each file as reuse / adapt / replace | — |
| T-F04-02 | impl | E08 | **blocked** | port `FlashcardEditorSheet` + `FlashcardEdit`, including the `Back`-label ambiguity in §3.4 | F04-D1 |
| T-F04-03 | impl | E02/E03 | **blocked** | generation config + streaming state; move the overflowing config echo | F04-D3 |
| T-F04-04 | impl | E05/E06 | ready | reveal gate before rating; ≥ 44 pt targets on the four ratings | — |
| T-F04-05 | impl | E06 | **blocked** | next-interval labels read from the shared scheduler | **F17-D1** |
| T-F04-06 | impl | E04 | ready | due/new/learning/mastered counters from card state | — |
| T-F04-07 | impl | E07 | ready | session summary from the review log | — |
| T-F04-08 | impl | E09 | ready | offline + empty copy (no sync claim) | — |
| T-F04-09 | impl | E08 | **blocked** | image attach (`FlashcardImagePreparer`) | F04-D1 |
| T-F04-10 | impl | E07 | **blocked** | review persistence (`FlashcardReviewLog`) | F04-D1 |
| T-F04-11 | impl | all | **blocked** | Arabic copy into `L10n` — **not** a second catalogue | F04-D1 |
| T-F04-12 | **verify** | E01–E09 | ready | reachability trace from the signed-in home, then the §12 pass/fail matrix on device | — |

**Task origins.** All twelve IDs above are **original scope** — they were defined in the earlier F04 handover and are restated here with reconciled categories; **none was invented by the M5 review**. The M5 review added **no** implementation task to F04: it added evidence (§3) and acceptance criteria (§12), which are documentation-preparation contributions, not tasks.

**Status and readiness (authoritative; supersedes the `ready`/`blocked` column above).**

| ID | Status | What exists | Readiness |
|---|---|---|---|
| T-F04-01 | **D** | no PR-#169 diff has been produced yet | **Ready for implementation** |
| T-F04-02 | **C** | `FlashcardEditorSheet`/`FlashcardEdit` exist in #169 | **Awaiting integration approval** (F04-D1) |
| T-F04-03 | **C** | E02 view exists; E03 streaming unverified; router exists | Partially actionable (config UI now; streaming after the F13 interface) |
| T-F04-04 | **A** | `FlashcardReviewView` in baseline | **Ready for verification** |
| T-F04-05 | **D** | no interval-label formatter; `SpacedRepetition.nextState` available | Partially actionable (day intervals now; sub-day labels after sign-off) |
| T-F04-06 | **A** | `DeckDetailView` in baseline | **Ready for verification** |
| T-F04-07 | **D** | no session-summary surface found; #169 carries `FlashcardReviewStats` | **Ready for implementation** |
| T-F04-08 | **C** | empty states present; no offline copy | Partially actionable |
| T-F04-09 | **C** | `FlashcardImagePreparer` in #169 | **Awaiting integration approval** |
| T-F04-10 | **C** | `FileFlashcardReviewLog` in #169 | **Awaiting integration approval** |
| T-F04-11 | **C** | `L10n` 960 × 2 exists; per-screen keys incomplete | Partially actionable (keys for existing screens now) |
| T-F04-12 | **I** | — | **Ready for verification** |

**Nothing here is Fatema's existing code.** The F04 baseline is **M2 Mohammed's**; #169 is his branch. Every `C` above is a *reuse of his work*, cited as such, never a re-authoring.


**Documentation task raised by this pass** (owned by M5, not by the implementer): record the five design defects in §3 in the feature's issue list before T-F04-02/T-F04-03 begin. They are **not** blockers.

## 10. Cross-screen pass / fail scenarios

**Pass:** config → 20 cards generate → saved → Study now → reveal → Good → interval `5d` (matching E06's label) → summary shows session + next due.
**Fail:** rating accepted before reveal · generated cards lost on cancel · duplicates silently added · deck due count disagrees with its cards · Arabic shows a raw key · two engines write different `dueAt` for one card · E01's ring renders `64%` as a literal constant.

## 11. Tests

**Existing:** `DeckStoreTests`, `FlashcardGenerateViewModelTests`, `FlashcardReviewViewModelTests` (**not run**).
**Required:** SM-2 interval table (T-F04-05) · reveal gate (T-F04-04) · counter consistency (T-F04-06) · summary correctness (T-F04-07) · offline copy (T-F04-08) · catalogue parity via `tools/check-strings.py` (T-F04-11) · **shared-scheduler contract with F17** · one negative test per fail scenario in §10.

## 12. Per-screen acceptance criteria, pass/fail, decisions and Definition of Done

Every row is a build gate. "Observed" refers to §3; a criterion the frame does not draw is marked **proposed** in §6.

| Screen | Acceptance criteria (all must hold) | Pass scenario | Fail scenario |
|---|---|---|---|
| **E01** | deck card shows count, due pill, ring and last-reviewed; ring derives from **F07 mastery**, never the literal `64%`; `+ New deck` opens the editor; `Quizzes ›` either navigates to F05 or is removed by decision | three decks with different counts render three different rings | the ring shows the same percentage for every deck |
| **E02** | count limited to 10/20/30/50; difficulty Easy/Medium/Hard; type Q&A/Cloze/Image/Reverse; range bounded by the material's page count; CTA label follows the count; Generate disabled while invalid | 10 / Easy / Cloze / pages 1–12 → CTA reads "Generate 10 cards" | CTA still reads "Generate 20 cards", or Generate fires with no range |
| **E03** | streaming counter visible; engine badge reflects the **actual** route; progress monotonic; Cancel leaves no partial deck; config echo inside the safe area | counter reaches "20 of 20" and the deck appears once | Cancel leaves half a deck, or the badge says "On-device" for a cloud call |
| **E04** | four counters sum to the deck's card count; rows show question text; `Study now` disabled when nothing is due; `Edit deck` reachable | 18 + 8 + 4 + 12 = 42 = header count | counters disagree with the list, or Study now starts an empty session |
| **E05** | question card fills the frame; progress reflects position; reveal on tap anywhere; flag toggles and persists; close saves progress | tap anywhere → answer appears; close → resume restores position | tapping reveals nothing while the ratings are already live |
| **E06** | four ratings each with the **computed** next interval; rating impossible before reveal; provenance chip shows the source page; explanation never truncated | Again `<1m`, Good `5d`; tapping Good writes `dueAt = now + 5d` | any label is hard-coded, or a rating is accepted face-down |
| **E07** | Reviewed / Accuracy / Time from the review log; streak increments once per session; next-review time is the earliest `dueAt`; `Keep going` → queue, `Done` → E04 | 20 reviews at 85 % shows 20 / 85 % / 6m | streak increments twice, or `Done` leaves the user on E07 |
| **E08** | front/back editors; Save disabled while either is empty after trimming; deck selector; tags; image attach; Delete confirms; the row labelled `Back` is a label, not navigation | save a card with an image and a tag → it appears in E04 and in E09's count | Save accepts an empty front, or tapping `Back` pops the screen |
| **E09** | empty copy names the deck; offline banner only when actually offline; last-synced shown only after a real sync; `Study ahead anyway` asks first | airplane mode → banner + last-synced; no due cards → "No cards due today" | the banner claims offline while online, or last-synced is invented |

**Pending decisions**

| ID | Decision | Evidence / recommendation | Blocks |
|---|---|---|---|
| **F04-D1** | Canonical baseline | **Retain the reachable implementation and selectively reuse PR #169** (E08, imaging, review log). **Pending Saleh's integration approval** — it touches M2's PR and determines how #169 is cited | T-F04-02/09/10/11 |
| **F04-D2** | Integration branch for #169 (it targets `main`) | **Saleh alone** approves the integration path (`docs/09` **D26**: the owner merges every PR). No merge or branch operation is performed or authorised by this document | the merge path |
| **F04-D3** | Card generation engine | **Resolved by existing approved architecture** — `docs/04` line 12 (*on-device first, cloud second*) and line 107 (routing policy, admin-configurable at K07). **Reuse the existing AI router; no second engine**; coordinate the quota with F13 (`docs/04` line 175, per-user daily AI budget) | T-F04-03's states, the E03 badge, the duplicate rule |
| **F17-D1** *(shared)* | One scheduler for F04 + F17 | No engine change; M2's `SpacedRepetition` stays untouched. Pending integration sign-off | T-F04-05's labels |

**F04-D3 is not an open product question.** It was recorded as one before `docs/04` §2/§107 were re-read; the project already decided on-device-first and already ships a router that implements it. What remains is the **interface** with F13's quota, which is a Tasbeeh conversation, not a new decision.

**Definition of Done:** builds on Simulator and device · `check-strings` + `check-tokens` pass · every screen's pass **and** fail scenario demonstrated · Arabic RTL verified · AX5 + VoiceOver walked · dark **and** approved light (SHARED-D1) · the nine screenshots filed · this file updated if behaviour differs · no second `.strings` catalogue · the five §3 design defects resolved by decision or recorded as accepted deviations.



## 13. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F04`. Specifications: `docs/design/specifications/f04/`.

### 13.1 Verified references (10)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| E01 | `85:800` | `DARK_42_Decks_List_Mohammed_202401702` | `E01-decks-list-dark-85-800.png` | `f5a4cb99eafb` | `DARK-42-Decks-List-Mohammed-202401702__85-800.json` | canonical | unchanged | — |
| E02 | `85:850` | `DARK_43_Flashcards_Generate_Config_Mohammed_202401702` | `E02-flashcards-generate-config-dark-85-850.png` | `68664f4efd4f` | `DARK-43-Flashcards-Generate-Config-Mohammed-202401702__85-850.json` | canonical | unchanged | — |
| E03 | `85:885` | `DARK_44_Flashcards_Generating_Mohammed_202401702` | `E03-flashcards-generating-dark-85-885.png` | `152251848076` | `DARK-44-Flashcards-Generating-Mohammed-202401702__85-885.json` | canonical | unchanged | — |
| E04 | `85:904` | `DARK_45_Deck_Detail_Mohammed_202401702` | `E04-deck-detail-dark-85-904.png` | `86a4db17bdbf` | `DARK-45-Deck-Detail-Mohammed-202401702__85-904.json` | canonical | unchanged | — |
| E05 | `85:946` | `DARK_46_Flashcard_Review_Front_Mohammed_202401702` | `E05-flashcard-review-front-dark-85-946.png` | `a53e5c69a02c` | `DARK-46-Flashcard-Review-Front-Mohammed-202401702__85-946.json` | canonical | unchanged | — |
| E06 | `85:962` | `DARK_47_Flashcard_Review_Back_Rate_Mohammed_202401702` | `E06-flashcard-review-back-rate-dark-85-962.png` | `5188343f0cfe` | `DARK-47-Flashcard-Review-Back-Rate-Mohammed-202401702__85-962.json` | canonical | unchanged | — |
| E07 | `85:988` | `DARK_48_Flashcard_Session_Summary_Mohammed_202401702` | `E07-flashcard-session-summary-dark-85-988.png` | `fbf757874c40` | `DARK-48-Flashcard-Session-Summary-Mohammed-202401702__85-988.json` | canonical | unchanged | — |
| `44b` (state) | `812:98` | `DARK_44b_Flashcards_Review_Generated_Mohammed_202401702` | `44b-flashcards-review-generated-dark-812-98.png` | `9476b8d348b3` | `DARK-44b-Flashcards-Review-Generated-Mohammed-202401702__812-98.json` | variant | **new** | — |
| E08 | `812:158` | `DARK_49_Flashcard_Manual_Create_Edit_Mohammed_202401702` | `E08-flashcard-manual-create-edit-dark-812-158.png` | `4ecc2e2f8205` | `DARK-49-Flashcard-Manual-Create-Edit-Mohammed-202401702__812-158.json` | canonical | unchanged | — |
| E09 | `812:206` | `DARK_50_Flashcards_Offline_EmptyState_Mohammed_202401702` | `E09-flashcards-offline-empty-state-dark-812-206.png` | `f5084336cb40` | `DARK-50-Flashcards-Offline-EmptyState-Mohammed-202401702__812-206.json` | canonical | unchanged | — |

All 10 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 13.2 What changed against the previous design

One reference is new: `44b` (`DARK_44b_Flashcards_Review_Generated`) — a *generated-cards review* state that was in the Figma file but never published. The other 9 are unchanged.

Newly published here: `44b` (812:98).

### 13.3 Task continuation (no new task ids)

The task ids already used in this handover are **unchanged** — 4 found: `F04-D1`, `F04-D2`, `F04-D3`, `F17-D1`. This sync adds **no** new id, subtask or part.

Where §13.5 adds a state, extend **the task that already owns that screen** rather than opening a new
one: the screen listed in the group label is the anchor, and the existing task for that screen keeps its id, its
acceptance line and its commit scope.

### 13.4 Implementation guidance (SwiftUI)

- Treat 44b as a state of the generation flow, not a new screen: reuse the existing card row and the generator view model, add only the review step if the flow lacks it.
- **Preserve:** The existing generation config (E02), progress (E03) and deck detail (E04) behaviour.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 13.5 States, navigation and validation

- **44b · generated review state** — The generated deck is shown for review before it is saved; the same card list as the generator preview, with the review action enabled.

### 13.6 Acceptance scenarios for the newly published frames

| # | Pass | Fail |
|---|---|---|
| 1 | After generation, 44b is reachable and the cards shown match what the generator produced; continuing saves once and opens E04. | The review state is skipped entirely, or saving from it creates a second deck. |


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
4. **Existing implementation and history.** **13 files indexed** · **1** self-declared marker (`FlashcardReviewViewModel.swift:119`) · **12 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. The remaining 12 files are **not** thereby complete. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 10 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 10 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `—` | `812:98` | variant / unclassified | PENDING_REVIEW | `44b-flashcards-review-generated-dark-812-98.png` | `DARK-44b-Flashcards-Review-Generated-Mohammed-202401702__812-98.json` |
| `E01` | `85:800` | canonical / unclassified | PENDING_REVIEW | `E01-decks-list-dark-85-800.png` | `DARK-42-Decks-List-Mohammed-202401702__85-800.json` |
| `E02` | `85:850` | canonical / unclassified | PENDING_REVIEW | `E02-flashcards-generate-config-dark-85-850.png` | `DARK-43-Flashcards-Generate-Config-Mohammed-202401702__85-850.json` |
| `E03` | `85:885` | canonical / unclassified | PENDING_REVIEW | `E03-flashcards-generating-dark-85-885.png` | `DARK-44-Flashcards-Generating-Mohammed-202401702__85-885.json` |
| `E04` | `85:904` | canonical / unclassified | PENDING_REVIEW | `E04-deck-detail-dark-85-904.png` | `DARK-45-Deck-Detail-Mohammed-202401702__85-904.json` |
| `E05` | `85:946` | canonical / unclassified | PENDING_REVIEW | `E05-flashcard-review-front-dark-85-946.png` | `DARK-46-Flashcard-Review-Front-Mohammed-202401702__85-946.json` |
| `E06` | `85:962` | canonical / unclassified | PENDING_REVIEW | `E06-flashcard-review-back-rate-dark-85-962.png` | `DARK-47-Flashcard-Review-Back-Rate-Mohammed-202401702__85-962.json` |
| `E07` | `85:988` | canonical / unclassified | PENDING_REVIEW | `E07-flashcard-session-summary-dark-85-988.png` | `DARK-48-Flashcard-Session-Summary-Mohammed-202401702__85-988.json` |
| `E08` | `812:158` | canonical / unclassified | PENDING_REVIEW | `E08-flashcard-manual-create-edit-dark-812-158.png` | `DARK-49-Flashcard-Manual-Create-Edit-Mohammed-202401702__812-158.json` |
| `E09` | `812:206` | canonical / unclassified | PENDING_REVIEW | `E09-flashcards-offline-empty-state-dark-812-206.png` | `DARK-50-Flashcards-Offline-EmptyState-Mohammed-202401702__812-206.json` |

7. **PNG and JSON specifications.** Every `darkPng` and `specification` above exists, and its SHA-256 is recorded in
   the manifest and re-verified after this edit (0 missing, 0 mismatched).
8. **Business rules.** §5 stands unchanged. The reconciled frames add *presentation* of states already governed by
   those rules; no new rule is inferred from a picture.
9. **Validation and authorization.** Unchanged. Where a state exists only in a supplementary frame, authority still
   comes from the rule and the server, never from the mock.
10. **Cross-feature dependencies.** `docs/21-CROSS-FEATURE-CONTRACTS.md` `C-01…C-13`; screen-id collisions
    (`C09`) mean a screen id is only meaningful together with its feature id.
11. **Required implementation changes.** Reuse the files below — **do not recreate working code**. Files marked
    `COMPLETE` carry an unfinished marker (`TODO`/`FIXME`/`fatalError`/placeholder) and are the real work queue;
    files marked `REUSE` need verification and tests only.

    Unfinished today: `FlashcardGenerateView.swift`, `FlashcardGenerateViewModel.swift`, `FlashcardReviewViewModel.swift`.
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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F04**: **10** reference entries (**9** canonical, **0** design-only), **10** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **13** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **1** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **One** self-declared marker exists (`FlashcardReviewViewModel.swift:119`, the SM-2 "Hard" gap) and the other twelve files are `NOT ANALYSED`; the absence of further markers would not have meant completeness. Owner and pending decisions are in the readiness document §1 and §4.

## 14. Implementation register — requirement-level audit (2026-11-30)

**Unit = one `T-F04-*` id; all twelve are preserved and none renumbered.** §9's *readiness* column says what may
happen next; this register records what **exists** (code read) and is a separate question. **Runtime `NOT RUN`.**

| ID | Status | Code evidence (read 2026-11-30) | Missing / next |
|---|---|---|---|
| `T-F04-01` | **BLOCKED-DECISION** (`F04-D1`) | this tree has `Features/Flashcards` (8) + `Core/Flashcards` (5); PR #169 is **not reachable offline**, so a per-file diff was **not** performed | the diff itself. Do not port blind |
| `T-F04-02` | **MISSING (evidence of a search)** · `BLOCKED-DECISION` | a name search for `FlashcardEditorSheet` returns **no matches** in the app target or the tests — that is *no symbol under that name*, not proof that no editor exists; widen the search to `Features/Flashcards` views before starting. `E08` exists as a frame (`812:158`) | the editor sheet + `FlashcardEdit` model, unless the widened search finds one |
| `T-F04-03` | **IMPLEMENTED-UNVERIFIED** | `FlashcardGenerateViewModel.swift` (`:24` `.configuring`, `:81` material gate, `:104` difficulty titles, `:128` `generate()`, `:161` `saveDeck()`) | verify the overflowing config echo (`E02` §3.4) |
| `T-F04-04` | **IMPLEMENTED-UNVERIFIED** | `FlashcardReviewViewModel.swift:105–106` `reveal()`; `:30` `isShowingAnswer`; `:125` resets after a rating | 44 pt on the four ratings is a **view** check (`FlashcardReviewView`) |
| `T-F04-05` | **PARTIAL** · `BLOCKED-DECISION` (`F17-D1`) | interval labels are **computed** — `rate()` calls `SpacedRepetition.nextState(card.sr, rating:now:)` (`:112`) and a formatter renders days/months | the **learning-step ladder** belongs to F17; until `F17-D1` is answered the labels must not be changed to a second ladder |
| `T-F04-06` | **IMPLEMENTED-UNVERIFIED** | `DeckDetailViewModel.swift:38–41` `dueCount`/`newCount`/`learningCount`/`masteredCount` from `Deck` | — |
| `T-F04-07` | **PARTIAL** | `FlashcardReviewViewModel` `.summary` phase (`:24`, `:137`) + `progress` guarded at 0 (`:56`) | **no `hardCount`**: `if rating != .again { correctCount += 1 }` folds Hard into correct — the §9 "Hard" gap |
| `T-F04-08` | **IMPLEMENTED-UNVERIFIED** | `.empty` phase when nothing is due (`:45`, `:150`); no sync claim in the copy | verify the AR copy does not promise sync |
| `T-F04-09` | **MISSING** · `BLOCKED-DECISION` | `grep FlashcardImagePreparer` → **0 hits** | image attach on `E08` |
| `T-F04-10` | **MISSING** · `BLOCKED-DECISION` | `grep FlashcardReviewLog` → **0 hits**; the deck itself is rewritten after **every** rating (`:127–133`), so a closed session keeps its progress but there is no review log to summarise | the log type + the summary's source |
| `T-F04-11` | **PARTIAL** · `BLOCKED-DECISION` | `L10n.deckDueLabel` etc. exist; the feature uses the **shared** catalogue (no feature-local `.strings`) | audit which of the twelve new strings are still untranslated |
| `T-F04-12` | **MISSING EVIDENCE** | nothing executed; no reachability trace exists in the repository | trace from the signed-in home, then the §12 matrix on device |

**The SM-2 "Hard" unit in detail (the one self-declared marker).** `FlashcardReviewViewModel.swift:119` carries a
`TODO(M2 · F04)` — written by **M2**, owned now by **M5**, authorship never transferred. The code's own *Done when* is:
a `hardCount` is exposed, shown on the summary, and **a test asserts "Hard" increments `hardCount` and not
`correctCount`**. Implement exactly that; the rating is still written by `SpacedRepetition.nextState` unchanged.

**Preserve:** `SpacedRepetition` (M2's, shared with F17 — `F17-D1` forbids an engine change), the per-rating persist,
the `AppError` mapping via `AppError.from(_:)`. **Do not** create a second scheduler, a second log or a feature-local
string catalogue (the PR #169 mistake §12 warns about).

**Not inspected:** `DeckListView(Model)`, `FlashcardGenerateView`, `Core/Flashcards` store bodies — `NOT ANALYSED`.
