# F10 · Resource Bookmarking & Collections — SwiftUI developer handover

> **Developer:** M4 Shahad Abdulla (`202305767`) · **Primary tester:** **M2 Mohammed** (`docs/02` §7)
> **Handover status: Handover Prepared — Visual Verification Pending.** All 5 dark defaults, 4 archived light frames and 4 dark variants are verified and exported (§3–§5); **no runtime evidence exists**. Nothing here is a `Verified Pass`.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) §I, §M · **Index:** [README](README.md)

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
