# F10 · Resource Bookmarking & Collections — SwiftUI developer handover

> **Developer:** M4 Shahad Abdulla (`202305767`) · **Primary tester:** **M2 Mohammed** (`docs/02` §7)
> **Handover status: Handover Prepared — Visual Verification Pending.** All 5 dark defaults, 4 archived light frames and 4 dark variants are verified and exported (§3–§5); **no runtime evidence exists**. Nothing here is a `Verified Pass`.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) §I, §M · **Index:** [README](README.md)
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §8.
## 1. Feature card

| | |
|---|---|
| Feature | **F10** Resource Bookmarking & Collections |
| Purpose | Save anything for later and actually revisit it |
| Screens | **I15–I18** + **M05** (5) |
| Code | `Features/Bookmarks` (6: `CollectionList`, `CollectionDetail`, `BookmarkSaveSheet` + VMs) · `Core/Bookmarks` (6: `BookmarkCollection`, `BookmarkStore`, File/Firestore/InMemory, `BookmarkFirestoreMapper`) · `Features/Search` (2: `GlobalSearchView/VM`) |
| Collections | `collections`, `bookmarks` |
| Tests | `BookmarkStoreTests`, `BookmarkViewModelTests` |

## 2. Structure now → target

| Layer | Now (flat) | Target |
|---|---|---|
| Views | `CollectionListView`, `CollectionDetailView`, `BookmarkSaveSheet` (+ `Features/Search/GlobalSearchView`) | `Features/Bookmarks/Views/` |
| ViewModels | the three matching VMs (+ `GlobalSearchViewModel`) | `…/ViewModels/` |
| Services / Models | `Core/Bookmarks/*` | **stay** |
| `Features/Bookmarks/Services` | — | **not created**: `BookmarkStore` is shared by every bookmarkable screen |

## 3. Verified findings (this pass) — replacing the earlier filename-level table

**Figma (read-only enumeration; names + IDs verified):**

| Screen | Dark frame | Dark ID | Light frame | Light ID |
|---|---|---|---|---|
| **I15** Collections list | `DARK_95_Bookmarks_Collections_Shahad_202305767` | **`85:1321`** | `95_Bookmarks_Collections…` | `1:2388` |
| **I16** Collection detail | `DARK_96_Bookmark_Collection_Detail_Shahad_202305767` | **`85:1350`** | `96_Bookmark_Collection_Detail…` | `1:2414` |
| **I17** Save sheet | `DARK_97_Bookmark_Save_Sheet_Shahad_202305767` | **`85:1382`** | `97_Bookmark_Save_Sheet…` | `1:2443` |
| **I18** Empty state | `DARK_98_Bookmarks_EmptyState_Shahad_202305767` | **`936:1483`** | **none exists** | — |
| **M05** Global search | `DARK_132_Global_Search_Saleh_202300540` | **`85:2446`** | `132_Global_Search…` | `1:810` |

**Variants (not extra screens):** `95b_…Formulas` `1863:391` · `95c_…CreateCollection` `1863:458` · `95d_…MustRevisit` `1874:385` · `96b_…NotesViewer` `1863:526`.

**Four corrections I owe:**
1. `1863:391` is a **populated collection variant**, not the default I16 — the default is `85:1350`.
2. `1863:458` (`CreateCollection`) is a **create sheet**, a state of I15/I17 — **not** the I15 screen.
3. `1863:526` (`NotesViewer`) is a **note-reading state**, not the save sheet.
4. The **save sheet** is `85:1382`, which I had never identified.

**Source (file-level only — line references not re-verified this pass, so none are quoted):** `Features/Bookmarks/{CollectionListView,CollectionListViewModel,CollectionDetailView,CollectionDetailViewModel,BookmarkSaveSheet,BookmarkSaveViewModel}.swift` · `Core/Bookmarks/{BookmarkCollection,BookmarkStore,FileBookmarkStore,FirestoreBookmarkStore,InMemoryBookmarkStore,BookmarkFirestoreMapper}.swift` · `Features/Search/{GlobalSearchView,GlobalSearchViewModel}.swift` · tests `BookmarkStoreTests`, `BookmarkViewModelTests`.

## 4. Per-screen specifications

### I15 · Collections list — exists
Requirement: collection cards · cover mosaic · item count · **offline badge** · create. References: `85:1321` / `1:2388` *(archived light)*. Existing: `CollectionListView` + VM. **Required change:** define the badge before implementing it — **F02 retains text only** (F02 §3h), so "offline available" must describe what actually persists. States: empty (→ I18) · populated · error. **Pass:** counts match the store. **Fail:** a badge promising bytes that were never kept.

### I16 · Collection detail — exists
Requirement: items · source-type icon · saved date · **swipe actions**. References: `85:1350` (+ variants `1863:391`, `1874:385`, `1863:526`) / `1:2414`. **Verified measurements** (from the variants): rows **64 pt**, **32 pt** leading icon, **16 pt** gutter, **74 × 22** subject chip trailing. **Required change:** confirm swipe actions exist; confirm a **deleted/inaccessible resource** renders as a tombstone — **unverified**. **Pass:** a row opens what still exists. **Fail:** a dead row that explains nothing.

### I17 · Save sheet — exists
Requirement: collection picker with checkmarks · create-new inline · save. References: `85:1382` / `1:2443`; create state `1863:458`. Existing: `BookmarkSaveSheet` + VM; raised from F02's library (`MaterialLibraryView.swift:126`). **Required change:** confirm duplicate prevention and that an inline-created collection receives the item. **Pass:** saving twice does not duplicate. **Fail:** a duplicate row per tap.

### I18 · Empty state — frame exists, source unverified
Requirement: explain bookmarks + "Browse library". Reference: `936:1483`; **no light frame** (verified absence). Existing: **not confirmed** — the list may render `SFEmptyStateView` inline. **Do not claim it until read.** **Pass:** zero collections shows it with a working CTA. **Fail:** a blank screen.

### M05 · Global search — exists, **shared**
Requirement: unified search across materials, decks, quizzes, folders, groups, notes. References: `85:2446` / `1:810`. Existing: `Features/Search/GlobalSearchView` + VM. **Ownership:** `docs/02` §3 puts M05 under **F10**; `docs/03` leaves its feature `-`. **Neither document is changed.** F10 owns the bookmark/search-result surface; the infrastructure is **shared, not exclusively M4's**. **Pass:** results group by type and open their destination. **Fail:** a feature's content silently missing from results.

## 5. Coverage and outstanding decisions

| Metric | Value |
|---|---|
| Allocated screens | **5** |
| Verified dark references (defaults) | **5 / 5** — `85:1321`, `85:1350`, `85:1382`, `936:1483`, `85:2446` |
| Verified light references | **4 / 5** — `1:2388`, `1:2414`, `1:2443`, `1:810` (I18 has **no** light frame) |
| **Exported PNGs** | **13** in `docs/design/f10/` — 5 dark defaults + 4 archived-light + **4 dark variants** (`1863:391`, `1863:458`, `1863:526`, `1874:385`), all 780×1688, 0 invalid |
| Implemented | I15, I16, I17, M05 (shared) |
| Unverified | I18 (frame exists; view body not read) |
| Runtime verification | **none** |

**Nothing is left unexported for F10.** Every verified reference now has a file; the only gap is I18's missing light frame, which does not exist in the file.

**Decisions:** ① offline-badge semantics (F02 keeps **text only**, so the badge must describe what persists) ② M05 ownership wording — `docs/02` gives it to F10, `docs/03` leaves it unowned; treated as shared ③ I18's absent light frame ④ whether the create-collection sheet (`1863:458`) is treated as I15's state or I17's.


## 6. Cline Implementation Instructions (self-contained)

**Never work on `develop` or `main`.**

1. **Read:** doc 19 §1–§5,§13 · this file · doc 03 §I (I15–I18) + §M (M05) · `docs/design/f10/*.png` (**13 files** — 5 dark defaults + 4 archived light + 4 variants).
2. **Verify ground:** feature branch · HEAD · `git status` · confirm `Features/Bookmarks/*`, `Core/Bookmarks/*`, `Features/Search/*` exist.
3. **Compare Dark/Light** per §3; light is archived reference only.
4. **Plan files before code** — I15/I16/I17 exist; the work is verification, the badge rule and any gaps.
5. **Reuse with proof:** `SFCard`, `SFEmptyStateView`, `SFDetailRow`, `SFChipFlow`, `SFErrorBanner`, `SFOfflineBanner`; `BookmarkStore`/`BookmarkCollection` stay in Core; **do not duplicate the store**.
6. **Feature-MVVM:** views in `Features/Bookmarks/Views`, state in `ViewModels`, DI via `AppContainer`, **no moves**.
7. **Boundaries:** do not claim exclusive ownership of `Features/Search` · do not invent offline guarantees, collection limits, supported resource types or deletion rules · do not assume a bookmark retains a PDF (it does not — F02 §3h).
8. **Verify:** empty · populated · save · duplicate · offline · deleted-resource; Dark + Light; Arabic RTL; **VoiceOver and Dynamic Type at AX5 separately**.
9. **Run:** `BookmarkStoreTests`, `BookmarkViewModelTests` — paste output; "not run" where true.
10. **Report and stop:** diffs, screenshots, one-file-per-commit plan with scope `F10`; approval before commit.

**May change / must not:** may verify I15–I17, build I18 after reading the list, refine M05's bookmark surface; must not restructure `Features/Search`, invent badge semantics, or move files.

**Starter prompt:**

```text
You are implementing F10 (Resource Bookmarking) in StudyForge. Owner M4 Shahad; tester M2.
Read docs/19 §1–§5,§13; docs/handover/F10-BOOKMARKS.md in full; docs/03 §I (I15–I18) and §M (M05).
I15, I16, I17 and the shared M05 search exist; I18 is unverified. Default frames are 85:1321, 85:1350,
85:1382, 936:1483, 85:2446 — only variants are exported so far, so do not invent missing visuals.
Feature branch only; never develop or main. Produce screen | exists | required | files; then wait.
Features/Search is SHARED — M05 is provisional for F10, not exclusive. Never duplicate BookmarkStore.
Do not assume a bookmark keeps the original PDF; F02 retains extracted text only.
Verify Dark and Light, Arabic RTL, VoiceOver, Dynamic Type at AX5 — separately.
Run BookmarkStoreTests and BookmarkViewModelTests; paste output. Deliver diffs, screenshots and a
one-file-per-commit plan with scope F10. Then stop for approval.
```




## 4a. Variants (progress record)

| Screen | Frame | ID | Status |
|---|---|---|---|
| I16 | `DARK_95b_Bookmark_Collection_Formulas_Shahad_202305767` | **`1863:391`** | **variant — a populated Maths collection** |
| I16 | `DARK_95d_Bookmark_Collection_MustRevisit_Shahad_202305767` | **`1874:385`** | **variant — the "Must revisit" collection** |
| I16 | `DARK_96b_Bookmark_NotesViewer_Shahad_202305767` | **`1863:526`** | **companion state — the notes viewer** for a bookmarked note |
| I15/I17 | `DARK_95c_Bookmark_CreateCollection_Shahad_202305767` | **`1863:458`** | **create-collection sheet** (name field + Create CTA) |

All 390 × 844, exported to `docs/design/f10/`. **Measurements from these (verified):** collection rows 64 pt tall with a 32 pt leading icon, 16 pt gutter, subject tag chip 74 × 22 at the trailing edge; the create sheet uses a 334 pt input at 47 pt height and a 54 pt primary CTA. **Defaults: I15 `85:1321` and I18 `936:1483`, both exported.**


## 5. M05 — shared search

`docs/02` §3 lists **M05 under F10**; `docs/03` §M lists M05's feature column as **`-`**. Both are recorded as they stand. Practically: **`GlobalSearchView` already exists in `Features/Search` and searches across features**, so **Shahad does not exclusively own it** — she owns the bookmark *surface* of search results. Do not claim it exclusively, do not move it, and agree any change to the result model with F02/F03/F08/F09.

## 6. Dependencies

`Core/Bookmarks` (primary) · `Core/Materials` (bookmarked artefacts) · `Features/Search` (M05, shared) · `DesignSystem` (`SFCard`, `SFEmptyStateView`, `SFDetailRow`, `SFChipFlow`, `SFErrorBanner`, `SFToast`-style success, `SFOfflineBanner`). **Every feature that offers a bookmark button calls `BookmarkStore`** — changing its shape is cross-feature.


## 7. Outstanding

M05 ownership wording · offline-availability badge semantics (which items are truly offline) · no runtime evidence.

## 8. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F10`. Specifications: `docs/design/specifications/f10/`.

### 8.1 Verified references (9)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| I15 | `85:1321` | `DARK_95_Bookmarks_Collections_Shahad_202305767` | `I15-bookmarks-collections-dark-85-1321.png` | `cddbba59b21a` | `DARK-95-Bookmarks-Collections-Shahad-202305767__85-1321.json` | canonical | unchanged | — |
| I16 | `85:1350` | `DARK_96_Bookmark_Collection_Detail_Shahad_202305767` | `I16-collection-detail-dark-85-1350.png` | `2d001e01ce03` | `DARK-96-Bookmark-Collection-Detail-Shahad-202305767__85-1350.json` | canonical | unchanged | — |
| I17 | `85:1382` | `DARK_97_Bookmark_Save_Sheet_Shahad_202305767` | `I17-bookmark-save-sheet-dark-85-1382.png` | `ad75d8110620` | `DARK-97-Bookmark-Save-Sheet-Shahad-202305767__85-1382.json` | canonical | unchanged | — |
| I18 | `936:1483` | `DARK_98_Bookmarks_EmptyState_Shahad_202305767` | `I18-bookmarks-empty-state-dark-936-1483.png` | `5e7cc022c688` | `DARK-98-Bookmarks-EmptyState-Shahad-202305767__936-1483.json` | canonical | unchanged | — |
| I16 | `1863:391` | `DARK_95b_Bookmark_Collection_Formulas_Shahad_202305767` | `I16-bookmark-collection-dark-1863-391.png` | `80f9b60a85c4` | `DARK-95b-Bookmark-Collection-Formulas-Shahad-202305767__1863-391.json` | canonical | unchanged | — |
| I15 | `1863:458` | `DARK_95c_Bookmark_CreateCollection_Shahad_202305767` | `I15-bookmark-create-collection-dark-1863-458.png` | `7933fa0b2dd3` | `DARK-95c-Bookmark-CreateCollection-Shahad-202305767__1863-458.json` | canonical | unchanged | — |
| I16 | `1863:526` | `DARK_96b_Bookmark_NotesViewer_Shahad_202305767` | `I16-bookmark-notes-viewer-dark-1863-526.png` | `e96271173d69` | `DARK-96b-Bookmark-NotesViewer-Shahad-202305767__1863-526.json` | canonical | unchanged | — |
| I16 | `1874:385` | `DARK_95d_Bookmark_Collection_MustRevisit_Shahad_202305767` | `I16-bookmark-must-revisit-dark-1874-385.png` | `fe918da9f744` | `DARK-95d-Bookmark-Collection-MustRevisit-Shahad-202305767__1874-385.json` | canonical | unchanged | — |
| M05 | `85:2446` | `DARK_132_Global_Search_Saleh_202300540` | `M05-global-search-dark-85-2446.png` | `dcf058a32539` | `DARK-132-Global-Search-Saleh-202300540__85-2446.json` | canonical | unchanged | — |

All 9 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 8.2 What changed against the previous design

No new or changed references: all 9 frames are byte-identical.

### 8.3 Task continuation (no new task ids)

This handover records its tasks as table rows without stable ids. They are **unchanged**: this sync adds no task,
subtask or part, and renumbers nothing. Where §8.5 adds a state, extend the existing row that owns the
screen named in the group label.

### 8.4 Implementation guidance (SwiftUI)

- M05 is counted here once; do not add it to another feature's screen list.
- **Preserve:** Bookmark collections, collection detail, save sheet, notes viewer and the shared M05 global search.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 8.5 States, navigation and validation

No state, navigation, validation or business rule changed for this feature: the sections above stand as
written. The verified references exist so an agent can measure copy and spacing from the specification
rather than from a screenshot.

### 8.6 Acceptance scenarios for the newly published frames

No new frame requires a new scenario. Re-run the pass/fail scenarios already listed above for this feature.

### 8.7 Unresolved and flagged

- None specific to this feature.
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

---

## 9. Continuation instructions — what to do next, in order

> **This is the thinnest handover of the seventeen** (two acceptance statements, one continuation line before
> this section). The steps below are therefore deliberately mechanical: they say what to read, what to reuse
> and what to refuse, so a new developer is not left guessing.

| # | Step | Stop if |
|---|---|---|
| 1 | Read **§3** (verified findings — replaces the earlier filename-level table), **§4a** (variant progress record), **§5** (M05 shared search) and **§7** (outstanding) first | you are inferring behaviour from a filename |
| 2 | Reuse `BookmarkCollectionsView`, `BookmarkStore`, `BookmarkCollectionDetailView`, `BookmarkNotesViewer`, `BookmarkSaveSheet` | a second bookmark store is needed |
| 3 | **M05 (`GlobalSearchView`) is F10-canonical and shared with F02/F08 — implement it once, here.** F02 and F08 cross-reference it; they must not build their own search | you are adding search to another feature |
| 4 | Notes are **read-only in the viewer**; editing happens at the source (§4). Do not add editing to the notes viewer | the design appears to invite editing there |
| 5 | Saving twice to the same collection must be **idempotent** — a duplicate bookmark row is a defect | a second save creates a second row |
| 6 | **I18 is unverified** and has no light frame. Treat it as unverified in any report; do not claim it works | you are about to sign I18 off |
| 7 | Verify: create a collection (appears once), save a resource (membership visible), open the notes viewer, mark must-revisit (survives relaunch), and the empty state | must-revisit does not persist |

**Cross-feature boundary:** bookmarks point at content owned by other features (materials, summaries,
quizzes). F10 stores the **reference and the collection membership**, never a copy of the artefact. The
Batch 04 proposals for F10 (`docs/23` §T-F10-*) remain **provisional and unapplied**.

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
4. **Existing implementation and history.** **12 files indexed** · **0** self-declared `TODO`/`FIXME` markers · **12 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 9 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 9 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `I15` | `85:1321` | canonical / unclassified | PENDING_REVIEW | `I15-bookmarks-collections-dark-85-1321.png` | `DARK-95-Bookmarks-Collections-Shahad-202305767__85-1321.json` |
| `I15` | `1863:458` | canonical / unclassified | PENDING_REVIEW | `I15-bookmark-create-collection-dark-1863-458.png` | `DARK-95c-Bookmark-CreateCollection-Shahad-202305767__1863-458.json` |
| `I16` | `85:1350` | canonical / unclassified | PENDING_REVIEW | `I16-collection-detail-dark-85-1350.png` | `DARK-96-Bookmark-Collection-Detail-Shahad-202305767__85-1350.json` |
| `I16` | `1863:391` | canonical / unclassified | PENDING_REVIEW | `I16-bookmark-collection-dark-1863-391.png` | `DARK-95b-Bookmark-Collection-Formulas-Shahad-202305767__1863-391.json` |
| `I16` | `1863:526` | canonical / unclassified | PENDING_REVIEW | `I16-bookmark-notes-viewer-dark-1863-526.png` | `DARK-96b-Bookmark-NotesViewer-Shahad-202305767__1863-526.json` |
| `I16` | `1874:385` | canonical / unclassified | PENDING_REVIEW | `I16-bookmark-must-revisit-dark-1874-385.png` | `DARK-95d-Bookmark-Collection-MustRevisit-Shahad-202305767__1874-385.json` |
| `I17` | `85:1382` | canonical / unclassified | PENDING_REVIEW | `I17-bookmark-save-sheet-dark-85-1382.png` | `DARK-97-Bookmark-Save-Sheet-Shahad-202305767__85-1382.json` |
| `I18` | `936:1483` | canonical / unclassified | PENDING_REVIEW | `I18-bookmarks-empty-state-dark-936-1483.png` | `DARK-98-Bookmarks-EmptyState-Shahad-202305767__936-1483.json` |
| `M05` | `85:2446` | canonical / unclassified | PENDING_REVIEW | `M05-global-search-dark-85-2446.png` | `DARK-132-Global-Search-Saleh-202300540__85-2446.json` |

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

    Unfinished today: `BookmarkSaveSheet.swift`, `BookmarkSaveViewModel.swift`, `CollectionListView.swift`, `CollectionListViewModel.swift`.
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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F10**: **9** reference entries (**9** canonical, **0** design-only), **9** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **12** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F10's indexed files, and that is **not** evidence of completeness — the requirement comparison is still owed. Owner and pending decisions are in the readiness document §1 and §4.


## 14. Implementation register — requirement-level audit (2026-11-30)

**Identifier status.** F10 has **no authoritative task identifier**; `docs/23`'s `T-F10-01…04` are **not activated**.
Units are keyed on screen code. **Runtime `NOT RUN`.**

### `I15` collections list and create · **IMPLEMENTED-UNVERIFIED**
`CollectionListView`, `CollectionListViewModel` (5 funcs); `BookmarkCollection { name, bookmarks, updatedAt }` with
`offlineCount`/`hasOffline` derived (`BookmarkCollection.swift:127–130`).

### `I16` collection detail · **PARTIAL — one requirement has no field**
`CollectionDetailView` (5 funcs), `CollectionDetailViewModel` (9). **`Bookmark` has `kind`, `referenceId`, `title`,
`savedOffline` (`:70–82`) and the collection has `notes`-style frames (`I16-bookmark-notes-viewer` `1863:526`,
`I16-bookmark-must-revisit` `1874:385`) — but there is no `mustRevisit` field on `Bookmark`** (`grep mustRevisit` →
0 hits in `Core/Bookmarks`). "Must revisit" is therefore a **designed state with no model**; record it as a requirement
gap, do not silently drop it.

### `I17` save sheet · **IMPLEMENTED-UNVERIFIED**
`BookmarkSaveViewModel.swift` — inline "create new" collection, "also save offline" (I17 `85:1382`),
`alreadySaved(in:)` (`:101–102`) building on `BookmarkCollection.contains(referenceId:kind:)`, and the stated rule that
saving twice is *"the expected second tap, not a mistake"*.
**Pass:** saving the same reference twice yields one bookmark and a checkmark. **Fail:** a duplicate row.

### `I18` empty state · **IMPLEMENTED-UNVERIFIED** (`936:1483`)

### `M05` global search — **shared, build once** · **IMPLEMENTED-UNVERIFIED**
`Features/Search/GlobalSearchView.swift` + `GlobalSearchViewModel.swift` (7 funcs). **C-13:** this is the single search
surface shared by **F02 / F08 / F10** — never a second one. Whether it indexes **folder items** is **unstated**
(C-13 pending) — do not assume it does.

**Offline honesty:** `savedOffline` marks a reference for offline use; the library keeps **text only** (D24), so the
badge must describe *what is actually available offline*. `M4`-side semantics remain open (`F10` offline-badge wording).

**Preserve:** `BookmarkKind`'s five cases and the `symbolName` mapping that deliberately mirrors `FolderItemKind`.
**Not inspected:** the two view bodies and `FirestoreBookmarkStore`/`FileBookmarkStore` beyond their protocols.