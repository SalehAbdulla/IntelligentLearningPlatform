# F04 · Flashcards & Spaced Repetition — SwiftUI developer handover

> **Implementation owner:** **M5 Fatema** (reassigned from **M2 Mohammed**, 23 Nov 2026) · **Primary tester:** **M4 Shahad** (doc 02 §2.3)
> **Historical authorship:** the `E` frames (`…_Mohammed_202401702`) **and** the flashcards code in **PR #169** are **M2's**; they are preserved, never reattributed.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) Group E · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · dark **"6 · Screens (dark, default)"** (`83:2`) · light **"3 · Light screens (archived, out of scope)"** (`1:4`) · exports [`docs/design/f04/`](../design/f04/)
> **Status:** 🟡 **Handover Prepared — runtime NOT RUN.** 9 dark + 9 archived-light frames located, **18 of 18** design references exported at 2× (780 × 1688) and layer-inspected. No build, no simulator, no device pass.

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


