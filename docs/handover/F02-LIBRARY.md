# F02 · Material Upload & Course Library — SwiftUI developer handover

> **Developer (from 1 Dec 2026):** **M1 Saleh Abdulla** (`202300540`) — returned from M4 · **Designated tester:** **M3 Tasbeeh** (`docs/02` §2.3, group M-A)
> **Historical authorship, preserved:** all **21 published F02 frames** are **M4 Shahad Abdulla's** (`Shahad_202305767`) and **the code is M1's own** (21 commits; 3 by M2). **No frame is renamed** — a suffix records who drew it. Ownership changed; authorship did not.
> **Handover status: Handover Prepared — Visual Verification Pending.** All 11 dark frames and 10 archived light frames are verified and exported (§3c, §3f); **no runtime evidence exists**. Nothing here is a `Verified Pass`.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) §C · **Index:** [README](README.md) · Figma `uzTHnydXGeZSmImS5k2cLv`
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §7.
## 1. Feature card

| | |
|---|---|
| Feature | **F02** Material Upload & Course Library |
| Purpose | Turn a PDF / photo / scan / link into a searchable, tagged, offline-available library item |
| Screens | **C01–C11** (11) |
| Code | `Features/Library` (4) · **`Features/Tutor`** holds `CourseDetailView/VM`, `CourseEditorView` · `Core/Tutor` (`Course`, `CourseStore`, File/InMemory) · `Core/Materials` (6) |
| Collections | `materials`, `materials/{id}/chunks` — **no Storage upload (D24: the file stays on the device)** |
| Tests | `MaterialStoreTests`, `MaterialLibraryTests`, `ImportMaterialTests`, `CourseStoreTests`, `CourseCatalogueStoreTests`, `CourseDetailViewModelTests`, `CourseEditorViewModelTests` |

## 2. Structure now → target

| Layer | Now (flat) | Target |
|---|---|---|
| Views | `Features/Library/{ImportMaterial,MaterialLibrary}View.swift` (+ `Features/Tutor/CourseDetailView.swift`) | `Features/Library/Views/` |
| ViewModels | `ImportMaterialViewModel`, `MaterialLibraryViewModel` (+ `CourseDetailViewModel`) | `…/ViewModels/` |
| Services / Models | `Core/Materials/{MaterialStore,FileMaterialStore,InMemoryMaterialStore,TextExtractor}.swift`, `{Material,PageMarker}.swift`, `Core/Tutor/Course*` | **stay** (shared with F08/F09/F10) |
| `Features/Library/Services` | — | **not created** (no unique service) |

**No file has been moved.** Relocation is a separate approved migration (doc 19 §13).


## 4. Dependencies & boundaries

`Core/Materials` (primary owner F02) · `Core/Tutor/Course*` (F11's folder, read-only use) · `DesignSystem` (`SFCard`, `SFEmptyStateView`, `SFErrorView`, `SFLoadingView`, `SFOfflineBanner`, `SFChipFlow`, `SFMonogram`, `SFPrimaryButton`, `SFSegmentedField`). **F08/F09/F10 consume `Material`** — changing its shape is a cross-feature change to agree with those owners, not to make alone.

## 5. Cline Implementation Instructions

Use the corrected F01 ten-step protocol verbatim — [F01 §"Cline Implementation Instructions"](F01-AUTHENTICATION.md): read the authorities → verify the ground (**never work on `develop` or `main`**) → compare Dark and Light → name the exact files → **reuse verified components, and quote file+line proving none covers the case before adding one** → Feature-MVVM layers, relocation separate → approved requirements only → verify (visual, states, Dark/Light, Arabic RTL, **VoiceOver and Dynamic Type at AX5 as two separate passes**) → run and quote → report and stop for approval.

**Feature-specific "may change / must not":**

| Screen | May change | Must not |
|---|---|---|
| C01 / C02 | nothing structural — verify behaviour and record gaps | move code out of `Features/Tutor`; rename `Course*` types |
| C03–C07 | add the missing progress / success / error states with `SFLoadingView` / `SFErrorView` | introduce Cloud Storage (**D24 forbids it**); add a second upload service |
| C08 / C09 | verify list rendering; C09 stays library-scoped | build a competing **global** search (M05 owns it) |
| C10 | add only the affordances the frame shows | add annotations the frame does not have |
| C11 | add the sheet and its four routes | implement F03/F04/F05/F06 generation logic |

**Starter prompt (paste to Cline):**

```text
You are implementing F02 (Material Upload & Course Library) in StudyForge. Owner M4 Shahad; tester M2.
Read docs/19-FEATURE-MVVM-HANDOVER.md §1–§5, §13; then docs/handover/F02-LIBRARY.md in full; then
docs/03-SCREEN-INVENTORY.md §C (C01–C11). Design references: docs/design/f02/ — all 11 dark frames and 10 archived light frames are exported;
archived light is reference only, never an approval.
Work on a feature branch, never on develop or main. Report branch + HEAD before you start.
Before writing code: produce a table screen | exists | required change | deferred | files, and wait.
Reuse Core/Materials and the DesignSystem components. If you propose a new component, quote file+line
proving none covers the case. Never add Cloud Storage. Never move or rename files. Never resolve a
pending decision. Verify Dark and Light, Arabic RTL, VoiceOver, and Dynamic Type at AX5 separately.
Run MaterialStoreTests, MaterialLibraryTests, ImportMaterialTests and paste the real output.
Deliver diffs, screenshots and a one-file-per-commit plan with scope F02. Then stop for approval.
```

## 6. Outstanding decisions & missing evidence

| # | Item |
|---|---|
| 1 | **Frames not yet located:** C04–C09, C11 (dark) and **all** light frames for C01–C11. Searched: dark page `83:2` (frame order is by z-order, not screen number), and the light page `1:4`'s `GROUP F02` section. Blocking for visual sign-off, not for logic work. |
| 2 | **C01/C02 live in `Features/Tutor`** — documented in place; relocation needs a separate approval |
| 3 | **M05 boundary** — global search is F10's per `docs/02`, unowned per `docs/03`; C09 must stay library-scoped until ruled |
| 4 | No runtime evidence; the viewer's highlight tool (C10) has no test |

## 3a. Per-screen specifications (supersedes the §3 summary; source-verified unless marked)

Evidence base: `ImportMaterialView.swift` (238 L), `ImportMaterialViewModel.swift` (243 L), `MaterialLibraryView.swift` (282 L), `MaterialLibraryViewModel.swift` (112 L), `Core/Materials/*` (578 L), `Features/Tutor/CourseDetailView.swift`. No runtime claim.

### C01 · Courses list
- **Purpose:** enrolled courses with material counts and next deadline. **Requirement (doc 03 §C):** cards · colour tag · count · deadline chip · "+ Add course".
- **Verified reference:** ✅ `DARK_24_Courses_List_Saleh_202300540` `85:394` → `C01-courses-list-dark-85-394.png`. Measures: title 34 pt; **+ Add** pill 94×34; cards **334×96** with a **6 pt** leading colour bar; subtitle 16 pt; "Due Fri" chip 110×24; "Next deadlines" card 334×70.
- **Existing (verified):** course domain in `Core/Tutor/{Course,CourseStore,FileCourseStore,InMemoryCourseStore}.swift`; screens in `Features/Tutor/{CourseDetailView,CourseEditorView}`. **No list view found in either folder** — "insufficient evidence", not proof of absence.
- **Required change:** read `Features/Tutor/*` bodies for a list; if absent, build it in **`Features/Library`** (F02 owns the screen) on `CourseStore`.
- **Paths:** `Core/Tutor/*` read-only → proposed `Features/Library/Views/CourseListView.swift` + `ViewModels/CourseListViewModel.swift`.
- **States:** loading · empty · populated · error. **Nav:** card → C02; "+ Add" leaves F02.
- **Rules:** a course with no materials shows "0 materials"; the deadline comes from the nearest quiz/plan.
- **RTL/AX:** colour bar mirrors; card is one element. **VoiceOver:** name, "12 materials, 3 decks", deadline as a sentence. **Dynamic Type:** card grows at AX5; counts wrap.
- **Pass:** cards render with real counts; tap opens C02. **Fail:** counts hard-coded or chip decorative. **Acceptance:** counts equal the store; Dark/Light/Arabic/AX5.

### C02 · Course detail
- **Purpose:** one course's materials with decks/quizzes/plans/members tabs. **Requirement:** 5-tab bar · material list · "+" FAB.
- **Verified reference:** ✅ `DARK_25_Course_Detail_Saleh_202300540` `85:439` → `C02-course-detail-dark-85-439.png`. Measures: title 34 pt; meta 18 pt; tabs at 72 pt pitch with a **56×3** active underline; rows **334×60** with a 32 pt type tile; FAB **60×60** at (306, 726).
- **Existing (verified):** `Features/Tutor/CourseDetailView.swift:21` struct; **`:68` publish sheet**, **`:69` invite sheet**, **`:104/:110/:117` three NavigationLinks** — those are **tutor** surfaces, so this is the tutor's detail; the student five-tab detail is **unproven**.
- **Required change:** establish by reading whether the view branches on role; if it serves tutors only, build the student view in `Features/Library` rather than forking. Agree with the F11 owner.
- **Paths:** current `Features/Tutor/CourseDetailView.swift` (leave) → proposed `Features/Library/Views/CourseDetailView.swift` + VM only if not reusable.
- **States:** loading · empty tab · populated · error; FAB → C03. **Permissions:** publish/invite must never show to students.
- **RTL/AX:** tab strip scrolls and mirrors; FAB labelled "Add material". **VoiceOver:** tabs as a segmented control with selected state. **Dynamic Type:** tab labels must not collapse to initials at AX5.
### C03 · Upload source picker
- **Requirement:** grid of Files · Photos · Camera scan · Paste link · Paste text.
- **Verified reference:** ✅ `DARK_26_MaterialUpload_SourcePicker_Saleh_202300540` `85:471` → `C03-material-upload-source-picker-dark-85-471.png`. The frame draws **two** sources — "Paste text" and "PDF from Files" — each **334×78** with a 24 pt icon, plus Continue 334×54 and Cancel.
- **Existing (verified):** `ImportMaterialView.swift:16` struct; **`:97–115`** two `SFRadioCard`s (not a grid); **`:61–68`** `.fileImporter(allowedContentTypes: [.pdf])`; **`:38–42`** branches text-vs-PDF.
- **Approved deviation, stated in source** (`ImportMaterialViewModel.swift:8–14`): Photos, camera and link need Vision, a camera session and a network fetch this build does not have.
- **Required change:** none — frame and app agree on two sources. **Never add dead tiles.**
- **States:** idle · source selected · importing (Cancel disabled, `:58`) · error banner (`:44–46`).
- **Pass:** text → fields appear; PDF → Files picker limited to `.pdf`. **Fail:** a non-PDF file selectable, or a third source that does nothing.

### C04 · Compress progress
- **Requirement:** client-side downscale + compress progress with before/after size.
- **Frame:** **not located** (dark or light) → *pending visual evidence*.
- **Existing (verified):** **no compression anywhere in F02.** `TextExtractor` reads the PDF **in place** (`TextExtractor.swift:52–89`), and D24 keeps the file on the device (`TextExtractor.swift:7–12`), so there is nothing to upload and no byte-size step to show.
- **Required change:** **none for the current pipeline.** If compression is still wanted (e.g. shrinking a 200 MB scan before local indexing), it must be specified first — no size limit or downscale rule exists in code, and I will not invent one.
- **Status:** *approved-by-omission, pending an owner decision* — the frame describes a pipeline that does not exist.

### C05 · Extraction progress ("OCR")
- **Requirement:** on-device OCR/text-extraction progress with page count.
- **Frame:** **not located** → *pending visual evidence*.
- **Existing (verified):** extraction **is** implemented, but it is **PDFKit text extraction, not OCR** — `PdfKitTextExtractor.extractText` (`TextExtractor.swift:54–89`) walks pages and writes a `PageMarker` before each page (`:71–77`) so F15 can attribute citations. Errors are distinct: `MaterialError.unreadable` (`:59–61`) vs `MaterialError.noTextFound` (`:86`). Progress is a single `isImporting` flag (`ImportMaterialViewModel.swift:119–120`), **not a page-by-page progress bar**.
- **Required change:** if the frame's progress bar is required, drive it from per-page extraction; if scanned images must be read, that is **Vision OCR** — a new capability, not a bug fix.
- **States:** extracting · unreadable · no-text-found. **Pass:** a digital PDF imports with correct `pageCount`; a scanned image PDF throws `noTextFound`, not a crash.

### C06 · Upload success
- **Requirement:** success check + extracted character count + "Generate now" (summary/cards/quiz).
- **Frame:** **not located** → *pending visual evidence*.
- **Existing (verified):** success is **implicit** — `didImport = true` (`ImportMaterialViewModel.swift:176`, `:213`) closes the sheet and calls `onImported()` (`ImportMaterialView.swift:86–88`, `:227–231`). **No success screen, no character count, no "Generate now".**
- **Required change:** a confirmation step with the character count and generation shortcuts is **genuinely missing** if the frame is approved; do not add it before the frame is located.
- **Pass:** import closes the sheet and the library reloads with the new item. **Fail:** the sheet closes without the item appearing.

### C07 · Unsupported format / error
- **Requirement:** explicit error for unsupported format, too large, or no text found.
- **Frame:** **not located** → *pending visual evidence*.
- **Existing (verified):** errors surface as `SFErrorBanner` (`ImportMaterialView.swift:44–46`) mapping `AppError.from(error)` (`ImportMaterialViewModel.swift:160`, `:183`, `:215`). Two real cases exist (`unreadable`, `noTextFound`); **"file too large" has no rule in code** — no size limit is defined anywhere in F02.
- **Required change:** none for the two existing cases. A size limit must be decided by the owner, not invented.
- **Pass:** a corrupt PDF shows a readable, localised message and leaves the form filled. **Fail:** a silent failure, or an English-only message.

### C08 · Materials list
- **Requirement:** all materials with cover thumbnails, type icon, tag chips, offline badge, search entry.
- **Verified reference:** ✅ **none** — no `31_` frame located → *pending visual evidence*.
- **Existing (verified):** `MaterialLibraryView.swift:34` struct; **`:92`** `.searchable(text: $viewModel.query, prompt:)`; sheets at **`:102` import**, **`:109` summary**, **`:117` flashcards**, **`:126` bookmark save**; four designed states are asserted in the file header (`:6`). `MaterialLibraryViewModel.swift:30` `state: LoadState<[Material]>`, `:44` `visibleMaterials`, `:64` `hasNoMatches`, `:69` `isEmpty`.
- **Required change:** verify the row's thumbnails/type icon/tag chips/offline badge against the (missing) frame; the **states already exist** and must not be rebuilt.
- **States:** idle · loading · loaded · **empty** (`:69`) · **no matches** (`:64`) · error (`:76`).
- **RTL/AX:** rows one element each; `SFCard`/`SFEmptyStateView` carry the accessibility. **Dynamic Type:** tag chips wrap, never clip.
- **Pass:** a new import appears immediately after the sheet closes; searching filters live; empty and no-match states are distinct. **Fail:** the list shows the empty state while loading.

### C09 · Search & filter
- **Requirement:** search field with recent queries + a **filter sheet** (course, type, date, tags, offline).
- **Existing (verified):** search **is** implemented as `.searchable` (`MaterialLibraryView.swift:92`) over `viewModel.query` with filtering in `MaterialLibraryViewModel.swift:44–62`. **There is no filter sheet and no recent-query store** — filtering is text-only.
- **Required change:** a filter sheet is **genuinely missing**; recent queries are **missing**. Add them only against the frame, and keep them inside F02 — **global search is M05 (F10)**.
- **Scope boundary:** this screen filters *the library*; it must not become a cross-feature search.
- **Pass:** typing filters in place; clearing restores the full list. **Fail:** a filter control that silently does nothing.

### C10 · Material viewer
- **Requirement:** PDF/image viewer with page scrubber, highlight tool, bookmark, generate.
- **Verified reference:** ✅ `DARK_33_Material_Detail_Viewer_Saleh_202300540` `85:614` → `C10-material-detail-viewer-dark-85-614.png`. Measures: document panel **334×520** at y=104; page pill "Page 4 of 22" 334×44; two 44 pt buttons — Generate 160, Bookmark 158 — and prev/next 16 pt chevrons.
- **Existing (verified):** **no material viewer in F02.** `Features/Summaries/SummaryMaterialViewer.swift` is F03's *summary* viewer, not a document viewer. The library opens **sheets** for actions instead of a viewer (`MaterialLibraryView.swift:109–126`).
- **Required change:** a PDFKit viewer is **genuinely missing** — page scrubber, highlight, bookmark entry. Scope it to reading and bookmarking; generation belongs to F03/F04/F05.
- **States:** loading · page rendered · failed-to-render · bookmarked. **Permissions:** read-only document; no editing.
- **RTL/AX:** page scrubber direction stays LTR (a document is not mirrored); controls mirror. **VoiceOver:** page count announced as "Page 4 of 22". **Dynamic Type:** toolbar labels wrap; the page itself scales by zoom, not text size.
- **Pass:** opens a 22-page PDF at page 1, scrubber jumps to page 4, Bookmark saves. **Fail:** a black page with no error, or a scrubber that desynchronises from the page.

### C11 · Generate action sheet
- **Requirement:** one sheet offering Summarise · Make flashcards · Make quiz · Add to study plan.
- **Existing (verified):** **no action sheet.** The library wires three separate sheets — summary (`:109`), cards (`:117`), bookmark (`:126`) — each raised directly from a row action. `Features/Summaries` owns the summary sheet; F04/F05 own theirs.
- **Required change:** a single action sheet is a **presentation change**, not new capability: it would gather the three existing destinations behind one entry point. Build it only against the frame, and **do not re-implement** the destination sheets.
- **States:** sheet closed/open; each destination keeps its own loading and error handling.
- **Pass:** each of the four actions reaches its existing destination unchanged. **Fail:** a duplicate of an existing sheet, or an action that lands nowhere.

## 3c. Verified frame inventory (read-only enumeration, `use_figma`)

Produced by a strictly read-only script over `figma.root.children` returning only `name / id / type / width / height / parent section`. **No node was created, renamed, moved, modified or selected; no page was switched.** All 11 dark frames are 390×844 in `Section 1`/`Section 2` of page `6 · Screens (dark, default)`; all light frames are in `Section 1` of page `3 · Light screens (archived, out of scope)`.

| Screen | Dark frame | Dark ID | Light frame | Light ID | Dark export |
|---|---|---|---|---|---|
| C01 | `DARK_24_Courses_List_Saleh_202300540` | `85:394` | `24_Courses_List_Saleh_202300540` | `1:518` | ✅ |
| C02 | `DARK_25_Course_Detail_Saleh_202300540` | `85:439` | `25_Course_Detail_Saleh_202300540` | `1:560` | ✅ |
| C03 | `DARK_26_MaterialUpload_SourcePicker_Saleh_202300540` | `85:471` | `26_MaterialUpload_SourcePicker_Saleh_202300540` | `1:589` | ✅ |
| C04 | `DARK_27_MaterialUpload_Compress_Progress_Saleh_202300540` | `85:490` | `27_MaterialUpload_Compress_Progress_Saleh_202300540` | `1:605` | ✅ |
| C05 | `DARK_28_MaterialUpload_Processing_OCR_Saleh_202300540` | `85:509` | `28_MaterialUpload_Processing_OCR_Saleh_202300540` | `1:621` | ✅ |
| C06 | `DARK_29_MaterialUpload_Success_Saleh_202300540` | `85:529` | `29_MaterialUpload_Success_Saleh_202300540` | `1:638` | ✅ |
| C07 | `DARK_30_MaterialUpload_Error_UnsupportedFormat_Saleh_202300540` | `85:549` | `30_MaterialUpload_Error_UnsupportedFormat_Saleh_202300540` | `1:655` | ✅ |
| C08 | `DARK_31_Library_Materials_List_Saleh_202300540` | `85:565` | `31_Library_Materials_List_Saleh_202300540` | `1:668` | ✅ |
| C09 | `DARK_32_Library_Search_Filter_Saleh_202300540` | `936:1404` | **none exists** | — | ✅ |
| C10 | `DARK_33_Material_Detail_Viewer_Saleh_202300540` | `85:614` | `33_Material_Detail_Viewer_Saleh_202300540` | `1:714` | ✅ |
| C11 | `DARK_34_Material_GenerateActionSheet_Saleh_202300540` | `85:637` | `34_Material_GenerateActionSheet_Saleh_202300540` | `1:734` | ✅ |

**11/11 dark exported. 0/10 light exported** (IDs verified above; export is the next bounded step). **C09 has no light frame** — the enumeration returned no `1:xxx` for `32_`, so this is a *verified absence in the light page*, recorded rather than assumed.

**Project-wide reusable inventory retained in this report** (22 frames): the same enumeration also returned F09 `1692:135/236` and F10 `1863:391/458/526`, `1874:385`, which are already exported in their feature folders.

## 3d. Corrected technical conclusions

### C03 — sources: *deviation, approval not evidenced*
- **Designed (doc 03 §C):** Files · Photos · Camera scan · Paste link · Paste text — **five**.
- **Implemented:** **two** — pasted text and PDF-from-Files (`ImportMaterialView.swift:97–115`, `:61–68`).
- **Rationale in source** (`ImportMaterialViewModel.swift:8–14`): Photos/camera need Vision + a camera session; the link needs a network fetch. This is a *reason*, **not a recorded decision** — I found no `docs/09` question or owner sign-off naming the reduction. **Corrected status: implemented-as-two, rationale documented, approval NOT evidenced** → treat as an **unresolved gap** for the owner, not an approved deviation.

### C04 — compression: *pending owner confirmation, not "not applicable"*
- **Requirement stands** (doc 03 §C: client-side downscale + compress with a progress bar), and the frame **exists** (`85:490`, now exported) — so the design was deliberate.
- **D24** forbids the **cloud upload** dependency; it says nothing about local compression, so it **cannot** be used to retire this screen. My earlier "not applicable" was wrong.
- **Actual state:** no compression code in F02; PDFs are read in place (`TextExtractor.swift:52–89`). **Corrected status: required-but-unimplemented, pending owner decision** on whether local compression is still wanted and, if so, what triggers it (no size threshold exists in code).

### C05 — extraction vs OCR: *distinct capabilities*
- **Text-based PDFs:** extraction **is** implemented and works — `PdfKitTextExtractor` walks pages with `PDFDocument` and writes `PageMarker` before each page (`TextExtractor.swift:54–77`), returning `pageCount`; failures are `unreadable` (`:59–61`) and `noTextFound` (`:86`).
- **Scanned / image-based material:** **no OCR support exists.** No Vision framework is imported in `Core/Materials`, and `PDFDocument.string` returns nothing for image-only pages, so such a file fails with `noTextFound`.
- **Progress:** a single `isImporting` flag — **not** a per-page progress bar. **Corrected status: extraction implemented; OCR absent; progress UI absent.**


### C11 — generate sheet: *presentation missing, generation present*
- **Generation itself exists**: the library raises destination sheets — summary (`MaterialLibraryView.swift:109`), flashcards (`:117`), bookmark save (`:126`) — and each destination is owned by its feature (F03/F04/F10).
- **What is missing is only the unified entry point** — one action sheet offering Summarise · Make flashcards · Make quiz · Add to study plan (`85:637`).
- **Corrected status:** *generation: implemented across features; unified action-sheet presentation: missing.* Building it must **route to the existing sheets**, never re-implement them; "Make quiz" and "Add to study plan" are F05/F06 destinations and may not exist yet.

## 3e. Cline Implementation Instructions (self-contained)

Ten steps, adapted to F02 — no authentication content. **Never work on `develop` or `main`.**

1. **Read the authorities.** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) §1–§5 and §13 · this file in full (§3a specs, §3c inventory, §3d conclusions) · [doc 03](../03-SCREEN-INVENTORY.md) §C rows C01–C11 · `docs/design/f02/*.png` (11 dark exports). Authority order: doc 03 for *what*, doc 19 for *structure*, this file for *how*.
2. **Verify the ground.** Branch is a feature branch; `git status` clean apart from known untracked files; report branch + HEAD; confirm `Features/Library`, `Core/Materials`, `Features/Tutor/Course*` exist. **Never on `develop` or `main`.**
3. **Compare Dark and Light.** For each screen you touch, open the dark export and compare against the frame row in §3c. Light is exported too (§3f) and comes from the **archived** page — reference only, never an approval.
4. **Write the file-level plan before code.** For each screen: files to change, what changes inside them, what does **not** change. Get approval of that table first.
5. **Reuse with proof.** `SFErrorBanner`, `SFLoadingView`, `SFEmptyStateView`, `SFPrimaryButton`, `SFTextField`, `SFRadioCard`, `SFCard`, `SFDetailRow`, `SFChipFlow`, `SFOfflineBanner`, `SFMonogram`; services `MaterialStore`, `TextExtractor`, `CourseStore`. **Before adding a component, quote file+line showing none covers the case.**
6. **Feature-MVVM + DI.** Views in `Features/Library/Views`, state in `ViewModels`, models/services stay in `Core/Materials` (`Material`, `PageMarker`, `MaterialStore`, `TextExtractor`); injection through `AppContainer`; no singletons; **no file moves** (relocation is a separate approved migration).
7. **Respect the decision boundaries.** C03: two sources only, the reduction is **not approved** — do not add sources, do not claim approval. C04: **do not implement compression** until the owner decides. C05: **do not claim OCR**; do not add Vision without approval. C09: library-scoped only — **global search is M05**. C10: **read F03's viewer first**; do not duplicate. C11: route to existing sheets; do not re-implement generation.
8. **Verify functionally and visually.** States: idle · loading · empty · no-matches · success · error · duplicate prompt. Dark **and** Light. Arabic RTL (mirrored cards, wrapped tags). **VoiceOver** pass and, separately, **Dynamic Type at AX5** pass (nothing clipped at the largest size).
9. **Run and quote.** `MaterialStoreTests`, `MaterialLibraryTests`, `ImportMaterialTests`, `CourseStoreTests`, `CourseCatalogueStoreTests`, `CourseDetailViewModelTests` — paste real output. Demonstrate the pass **and** fail scenario per screen. No test covers the views; say "not run" where true.
10. **Report, then stop.** Exact `git diff` per file, screenshots, test output, and a **one-file-per-commit** plan with scope `F02`. Obtain approval before committing, pushing or opening a PR.

**May change / must not** — unchanged from §5 (C01/C02 verify-only; C03–C07 states and errors; C08/C09 verification; C10 read-then-decide; C11 routing only).

**Starter prompt** — unchanged from §5; it already forbids Cloud Storage, file moves, invented visuals and unresolved decisions.

## 3f. Light references exported (Phase A) and C10 reuse assessment

**Ten light exports** now exist beside the eleven dark ones (all 780×1688, valid PNG):

| Screen | Light frame | ID | File |
|---|---|---|---|
| C01 | `24_Courses_List_Saleh_202300540` | `1:518` | `C01-courses-list-light-1-518.png` |
| C02 | `25_Course_Detail_Saleh_202300540` | `1:560` | `C02-course-detail-light-1-560.png` |
| C03 | `26_MaterialUpload_SourcePicker_Saleh_202300540` | `1:589` | `C03-source-picker-light-1-589.png` |
| C04 | `27_MaterialUpload_Compress_Progress_Saleh_202300540` | `1:605` | `C04-compress-progress-light-1-605.png` |
| C05 | `28_MaterialUpload_Processing_OCR_Saleh_202300540` | `1:621` | `C05-processing-ocr-light-1-621.png` |
| C06 | `29_MaterialUpload_Success_Saleh_202300540` | `1:638` | `C06-upload-success-light-1-638.png` |
| C07 | `30_MaterialUpload_Error_UnsupportedFormat_Saleh_202300540` | `1:655` | `C07-unsupported-format-light-1-655.png` |
| C08 | `31_Library_Materials_List_Saleh_202300540` | `1:668` | `C08-library-materials-light-1-668.png` |
| C10 | `33_Material_Detail_Viewer_Saleh_202300540` | `1:714` | `C10-material-viewer-light-1-714.png` |
| C11 | `34_Material_GenerateActionSheet_Saleh_202300540` | `1:734` | `C11-generate-action-light-1-734.png` |

**Provenance and status:** every light frame comes from page `1:4`, which Figma itself titles **"3 · Light screens (archived, out of scope)"**. They are **reference-only**: correct geometry and copy, but **not evidence of a current approval**, and not a substitute for a light review by the owner (D5 in F01's terms). The light page is a mirror of the dark set with a light palette.

**C09 Light — resolved as unavailable after two searches:** a first enumeration matched `32_` and `Library_` across all pages (returned only `936:1404`), and a second, broader pass matched `Library_Search|Search_Filter|Search and Filter|SearchFilter` plus `32_` across pages 0–6 including the light page — **no light frame exists for C09**. Recorded as a verified gap in the light page, not as a missing requirement.

### C10 — reuse assessment of F03's `SummaryMaterialViewer` (read this pass)

Read in full: `Features/Summaries/SummaryMaterialViewer.swift` (84 lines).

**What it is:** a **text-section** viewer. It builds sections with `SummaryGrounding.sections(of: material)` (`:10–12`), renders one card per `SummaryMaterialSection` with a page label and the section body (`:53–74`), auto-scrolls to the cited section via `ScrollViewReader` (`:36–40`), highlights the cited excerpt inside the text with an `AttributedString` background (`:76–83`), enables `textSelection` (`:65`), and closes with a Done toolbar item (`:45–49`).

**Reusable as-is:** the *page-attribution + scroll-to-citation + excerpt-highlight* pattern, the section card layout, `textSelection`, and the Done affordance. **Missing for C10:** any document rendering — no PDFKit, no page images, no page scrubber, no zoom, no document highlight tool, no Bookmark action (`85:614`'s two footer buttons are absent).

**Integration options:**

| Option | Assessment |
|---|---|
| **A. Extend F03's view** | Rejected — it would put a document reader inside F03's feature and couple F03 to PDFKit. Ownership boundary crossed. |
| **B. New F02 document viewer, reusing the *concepts*** | **Not implementable today** — §3h proves no bytes are retained, so a PDFKit view would render nothing. Viable only if §3h option B is approved. |
| **C. Share a common "citation scroll" component in `DesignSystem`** | Best long-term, but it changes a shared component — needs the F03 owner's agreement and a separate approval. |

**Boundary:** this is a **recommendation**, not a decision. **Reuse is not available without an owner decision**, and F03 must not be modified either way. Until then: **do not write a second summary viewer**, and do not treat the F03 view as covering C10.

## 3g. Final F02 statistics

| Metric | Value |
|---|---|
| Allocated screens | **11** |
| Screens with a verified **dark** default | **11 / 11** |
| Screens with a verified **light** reference | **10 / 11** (C09 has none) |
| Dark exports | **11** |
| Light exports | **10** |
| Total PNGs | **21** (all 780×1688, 0 invalid) |
| State/dialog frames in the file | **0** — the duplicate alert, error banner and importing state are app states with no frame |
| Implementation status | extraction/import/library **implemented**; viewer, filter sheet, action sheet **missing**; compression **pending owner decision** |
| Runtime verification | **none** — no test covers these views |

## 3h. C10 feasibility — the storage question changes the direction

I checked the assumption behind my earlier recommendation, and it does **not hold**.

| Question | **Verified answer** | Evidence |
|---|---|---|
| Does `Material` keep a file reference or bytes? | **No.** It stores `title`, `courseId`, `source`, `text`, `pageCount`, `tags`, `createdAt` — **nothing pointing at a file.** `docs/05` §3's `storagePath` deliberately has **no counterpart**. | `Material.swift:14–19` (*"where the bytes actually live is the store's business — which is why `docs/05` §3's `storagePath` has no counterpart here, deliberately"*), fields `:76–91` |
| Does the store persist the document? | **No.** `FileMaterialStore` persists **one JSON file**, `materials.json`, containing the `[Material]` array. No PDF is copied into the app container. | `FileMaterialStore.swift:30–33`, `:84–98` |
| Is the original reachable after a restart? | **No.** The only file ever read is the security-scoped URL the picker returned, during the import call. | `ImportMaterialViewModel.swift:138–139` (`startAccessingSecurityScopedResource` … `defer stop`), `:145` extraction |
| What survives? | **The extracted text only**, plus `pageCount`. | `Material.text` `:85`, `pageCount` `:88`; `TextExtractor` returns `ExtractedText` |

**Correction:** my earlier "recommended: new F02 `MaterialViewerSheet` on PDFKit" was **not feasible** — a PDFKit viewer would have nothing to render after import. **The recommendation is withdrawn.**

**Available options, none implementable without an owner decision:**

| Option | What it needs | Assessment |
|---|---|---|
| **A. Text viewer now** (like F03's) | nothing new — `Material.text` + `PageMarker` page boundaries already exist | **Works today.** Satisfies "read the material", `pageCount`, and the bookmark action; does **not** satisfy the frame's document rendering or highlight tool |
| **B. Persist the document at import** | copy the PDF into Application Support at import, add a `localFileName` to `Material`, delete on material delete | Requires a **storage-behaviour change** (and a `docs/05`/D24 review). Also affects F08/F09/F10, which read `Material` |
| **C. Re-pick the file each time** | nothing stored; the viewer asks for the file again | No storage change, but poor UX and breaks "open later from a bookmark" |

**Status: recommendation only, pending owner decision.** No storage policy, no cloud dependency and no new field was introduced. The C10 spec's "required change" now reads: *implement option A now if reading is required; options B/C need a decision.*

**Also confirmed for A1's sibling question:** `BookmarkStore` integration is unaffected — bookmarking references a material **id**, and it already works for text-only materials.

## 7. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F02`. Specifications: `docs/design/specifications/f02/`.

### 7.1 Verified references (11)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| C02 | `85:439` | `DARK_25_Course_Detail_Saleh_202300540` | `C02-course-detail-dark-85-439.png` | `11e7e9d4c383` | `DARK-25-Course-Detail-Saleh-202300540__85-439.json` | canonical | unchanged | — |
| C10 | `85:614` | `DARK_33_Material_Detail_Viewer_Saleh_202300540` | `C10-material-detail-viewer-dark-85-614.png` | `d8ccc33a6304` | `DARK-33-Material-Detail-Viewer-Saleh-202300540__85-614.json` | canonical | unchanged | — |
| C01 | `85:394` | `DARK_24_Courses_List_Saleh_202300540` | `C01-courses-list-dark-85-394.png` | `71c22dc88e5f` | `DARK-24-Courses-List-Saleh-202300540__85-394.json` | canonical | unchanged | — |
| C03 | `85:471` | `DARK_26_MaterialUpload_SourcePicker_Saleh_202300540` | `C03-material-upload-source-picker-dark-85-471.png` | `db3ea739696a` | `DARK-26-MaterialUpload-SourcePicker-Saleh-202300540__85-471.json` | canonical | unchanged | — |
| C04 | `85:490` | `DARK_27_MaterialUpload_Compress_Progress_Saleh_202300540` | `C04-compress-progress-dark-85-490.png` | `b97f9fb0f964` | `DARK-27-MaterialUpload-Compress-Progress-Saleh-202300540__85-490.json` | canonical | unchanged | — |
| C05 | `85:509` | `DARK_28_MaterialUpload_Processing_OCR_Saleh_202300540` | `C05-processing-ocr-dark-85-509.png` | `c1e61f360129` | `DARK-28-MaterialUpload-Processing-OCR-Saleh-202300540__85-509.json` | canonical | unchanged | — |
| C06 | `85:529` | `DARK_29_MaterialUpload_Success_Saleh_202300540` | `C06-upload-success-dark-85-529.png` | `4dbfab6dac8f` | `DARK-29-MaterialUpload-Success-Saleh-202300540__85-529.json` | canonical | unchanged | — |
| C07 | `85:549` | `DARK_30_MaterialUpload_Error_UnsupportedFormat_Saleh_202300540` | `C07-unsupported-format-dark-85-549.png` | `43ddfc537dc2` | `DARK-30-MaterialUpload-Error-UnsupportedFormat-Saleh-202300540__85-549.json` | canonical | unchanged | — |
| C08 | `85:565` | `DARK_31_Library_Materials_List_Saleh_202300540` | `C08-library-materials-dark-85-565.png` | `5d1e8983ed15` | `DARK-31-Library-Materials-List-Saleh-202300540__85-565.json` | canonical | unchanged | — |
| C11 | `85:637` | `DARK_34_Material_GenerateActionSheet_Saleh_202300540` | `C11-generate-action-sheet-dark-85-637.png` | `2e0c6f732e51` | `DARK-34-Material-GenerateActionSheet-Saleh-202300540__85-637.json` | canonical | unchanged | — |
| C09 | `936:1404` | `DARK_32_Library_Search_Filter_Saleh_202300540` | `C09-search-filter-dark-936-1404.png` | `a718f6a7cce6` | `DARK-32-Library-Search-Filter-Saleh-202300540__936-1404.json` | canonical | unchanged | — |

All 11 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 7.2 What changed against the previous design

No new or changed references: all 11 dark frames were already published and are byte-identical to the verified exports. This is a confirmation pass, not a redraw.

### 7.3 Task continuation (no new task ids)

This handover records its tasks as table rows without stable ids. They are **unchanged**: this sync adds no task,
subtask or part, and renumbers nothing. Where §7.5 adds a state, extend the existing row that owns the
screen named in the group label.

### 7.4 Implementation guidance (SwiftUI)

- Use §3c/§D of this handover as before; the manifest now gives each screen a specification file for exact spacing, copy and fill values.
- **Preserve:** The upload → compress → OCR → success/error chain and its current copy; no frame changed.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 7.5 States, navigation and validation

No state, navigation, validation or business rule changed for this feature: the sections above stand as
written. The verified references exist so an agent can measure copy and spacing from the specification
rather than from a screenshot.

### 7.6 Acceptance scenarios for the newly published frames

No new frame requires a new scenario. Re-run the pass/fail scenarios already listed above for this feature.

### 7.7 Unresolved and flagged

- None specific to this feature.
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

---

## 8. Continuation instructions — what to do next, in order

| # | Step | Stop if |
|---|---|---|
| 1 | Read **§3a** (per-screen specifications), **§3d** (corrected technical conclusions) and **§3h** (C10 feasibility) before opening Xcode. §3a supersedes the older §3 summary — do not work from the summary | you are planning from the §3 table |
| 2 | Reuse what exists: `ImportMaterialViewModel`, `TextExtractor`, `FileMaterialStore`, `MaterialLibraryView`, `MaterialLibraryViewModel`. **Extend them; do not fork a second import path** | a change would need a second material store |
| 3 | Implement the two genuinely missing surfaces: `MaterialDetailView` (**text viewer over `Material.text` + page markers — never a PDFKit viewer**) and `MaterialFilterSheet` | you are about to build a file viewer (`F02-DC1` is unresolved) |
| 4 | Keep the D24 boundary absolute: `Material` stores **text + pageCount only**, no Cloud Storage, no file retention. Every downstream feature (F03/F04/F05/F15) depends on this | a requirement appears to need the original file |
| 5 | Treat **compression** as an open decision (`F02-DC2`): the code path that runs at import must match the recorded policy, and compression must not change the extracted text | you must choose a quality or a threshold |
| 6 | Verify the import chain end-to-end with a supported file and an unsupported file (refusal with a named reason), then record the two results | only one path was exercised |
| 7 | For C10, follow §3h: a **text viewer is feasible; a PDFKit viewer is not**. Offer only actions the store can perform | an action is offered that the store cannot honour |

**Requirements remain fully documented without new identifiers.** Every step above cites an existing
section, not a proposed id; the Batch 04 proposals for F02 (`docs/23` §T-F02-*, owner fields as recorded)
stay **provisional and unapplied**.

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
5. **Previous versus updated Figma.** 11 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 11 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `C01` | `85:394` | canonical / unclassified | PENDING_REVIEW | `C01-courses-list-dark-85-394.png` | `DARK-24-Courses-List-Saleh-202300540__85-394.json` |
| `C02` | `85:439` | canonical / unclassified | PENDING_REVIEW | `C02-course-detail-dark-85-439.png` | `DARK-25-Course-Detail-Saleh-202300540__85-439.json` |
| `C03` | `85:471` | canonical / unclassified | PENDING_REVIEW | `C03-material-upload-source-picker-dark-85-471.png` | `DARK-26-MaterialUpload-SourcePicker-Saleh-202300540__85-471.json` |
| `C04` | `85:490` | canonical / unclassified | PENDING_REVIEW | `C04-compress-progress-dark-85-490.png` | `DARK-27-MaterialUpload-Compress-Progress-Saleh-202300540__85-490.json` |
| `C05` | `85:509` | canonical / unclassified | PENDING_REVIEW | `C05-processing-ocr-dark-85-509.png` | `DARK-28-MaterialUpload-Processing-OCR-Saleh-202300540__85-509.json` |
| `C06` | `85:529` | canonical / unclassified | PENDING_REVIEW | `C06-upload-success-dark-85-529.png` | `DARK-29-MaterialUpload-Success-Saleh-202300540__85-529.json` |
| `C07` | `85:549` | canonical / unclassified | PENDING_REVIEW | `C07-unsupported-format-dark-85-549.png` | `DARK-30-MaterialUpload-Error-UnsupportedFormat-Saleh-202300540__85-549.json` |
| `C08` | `85:565` | canonical / unclassified | PENDING_REVIEW | `C08-library-materials-dark-85-565.png` | `DARK-31-Library-Materials-List-Saleh-202300540__85-565.json` |
| `C09` | `936:1404` | canonical / unclassified | PENDING_REVIEW | `C09-search-filter-dark-936-1404.png` | `DARK-32-Library-Search-Filter-Saleh-202300540__936-1404.json` |
| `C10` | `85:614` | canonical / unclassified | PENDING_REVIEW | `C10-material-detail-viewer-dark-85-614.png` | `DARK-33-Material-Detail-Viewer-Saleh-202300540__85-614.json` |
| `C11` | `85:637` | canonical / unclassified | PENDING_REVIEW | `C11-generate-action-sheet-dark-85-637.png` | `DARK-34-Material-GenerateActionSheet-Saleh-202300540__85-637.json` |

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

    Unfinished today: `ImportMaterialView.swift`, `ImportMaterialViewModel.swift`, `MaterialLibraryViewModel.swift`.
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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F02**: **11** reference entries (**11** canonical, **0** design-only), **11** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **12** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.


## 24. Implementation register — requirement-level audit (2026-11-30)

**Identifier status (recorded, not resolved).** F02 has **no authoritative task identifier** in any applied document.
`docs/23-TASK-ID-REGISTER.md` proposes `T-F02-01…04` but states they are **not activated** — do not cite them as
tasks. The units below carry their **source heading** and **provenance**; the identifier gap is recorded as an open
documentation item for the owner (`TASK-03`/`TASK-04`). **Runtime is `NOT RUN` everywhere;** no unit is
`IMPLEMENTED-VERIFIED`.

### Material import pipeline — `C03`, `C04`, `C05`, `C06`, `C07` · **PARTIAL**
- **Provenance:** §3a (per-screen specs) + §5 (Cline instructions); original requirement `docs/02` §4 F02 row, §6 F02
  steps 1–6; edge cases: unsupported format · no detectable text · OCR partial failure · duplicate.
- **Existing code:** `Features/Library/ImportMaterialView.swift` (`:61` `.fileImporter`, `:63`
  `allowedContentTypes: [.pdf]`, `:110–112` the PDF source row) · `ImportMaterialViewModel.swift` (`:111`
  `importPastedText()`, `:131` `importPDF(at:)`, `:115` title trim, `:153` `pageCount: extracted.pageCount`) ·
  `Core/Materials/TextExtractor.swift` (`PdfKitTextExtractor`) · `MaterialError.unreadable`/`.noTextFound` mapped to
  `AppError.materialUnreadable` with **different copy per case** (a blank page is not a broken file).
- **What exists:** **two** sources — **pasted text** (`.text`) and **PDF** — with page count, title validation, tag
  parsing, and `C05`/`C06`/`C07` rendered in one sheet.
- **What is missing — evidence of a search, not proof of absence:** **no image/photo/scan import** (the picker's
  `allowedContentTypes` is `[.pdf]` and no image source case is offered — this one is a **read** of the picker and its
  view model, not a grep); **no OCR** — `PdfKitTextExtractor` reads a text layer and `C05` is named *OCR*, so the
  extractor's own code shows no recogniser, but a second extractor elsewhere in `Core/Materials` was **not** exhaustively
  ruled out; **no compression** — a `grep compress` over the feature and `Core/Materials` returns nothing, which means
  *no evidence under that name*, not *proven absent*.
- **Therefore:** `docs/02` §4's "PDF / photo / scan / link" and §6's "Run OCR" are **not** met. The requirement is not
  withdrawn — the gap is *photo/scan/link import + OCR*.
- **Preserve:** the duplicate seam, the error taxonomy, the single-sheet flow. **Do not** add a second importer.
- **Rules:** `TRACE-05`, `FC-17`, D24 (text + `pageCount` only, no Storage). **Design:** `C03 85:471`, `C05 85:509`,
  `C06 85:529`, `C07 85:549` — all `PENDING_REVIEW`.
- **Acceptance:** a supported file imports **once** and its text appears; an unsupported format is refused with a named
  reason **before** extraction; a blank scan says *no text*, not *unreadable*.
- **Pass:** a PDF with a text layer → one record, correct `pageCount`. **Fail:** a partial record on failure, or an
  image accepted and stored empty. **Tests:** `ImportMaterialTests`, `TextExtractorTests`, `MaterialStoreTests` exist.

### Duplicate resolution (hash match → replace or keep both) · **IMPLEMENTED-UNVERIFIED**
- **Requirement:** `docs/02` §6 F02 edge case — *"duplicate file (hash match → offer replace)"*.
- **Existing code:** `ImportMaterialViewModel.swift:63–70` (`duplicate`, `isResolvingDuplicate`), `:100–105`
  (`duplicateTitle`, `duplicateReplaceTitle`, `duplicateKeepBothTitle`, `duplicateBody`); the header states the key is
  the **extracted-text hash** (`textHash`, the same key the AI cache uses) because the raw file no longer survives
  import (D24).
- **Therefore:** the edge case **is implemented**, both resolutions included. Unverified only because nothing was
  executed in this pass — assert it with the existing suite before writing a new test.

### Course library list, search and empty state — `C01`, `C08`, `C09` · **PARTIAL**
- **Existing code:** `MaterialLibraryView.swift` (`:92` `.searchable`; sheets for F03/F04/F10/import) ·
  `MaterialLibraryViewModel.swift` (`:30` `LoadState<[Material]>`, `:51–53` in-memory filter, `:62–70` **empty is
  distinguished from no-search-match**). Search filters the **list**, never the store.
- **Missing:** **`C09`'s filter sheet** (no filter UI) and **`C01` course grouping** (the list is flat; no
  course-scoped library is wired from F02).
- **Acceptance:** cards show title, course, page count; search narrows; an empty course shows the empty state, not an
  error; clearing the query restores the list. `MaterialLibraryTests` exists.

### Material viewer — `C10` · **MISSING · BLOCKED-DECISION (`F02-DC1`)**
- **Requirement:** open a material and read it. **A PDFKit viewer is impossible** under D24 (§3h) — the only feasible
  viewer renders `Material.text` split by `PageMarker`.
- **Existing code:** **none** — no `MaterialDetailView`, and no navigation destination from the list.
  `Features/Summaries/SummaryMaterialViewer.swift` is the nearest text viewer and the reuse candidate.
- **Blocks nothing else.** Everything above may proceed.

### Compression policy — `C04` · **MISSING · BLOCKED-DECISION (`F02-DC2`)**
- **Requirement:** `docs/02` §6 F02 step 3 (*"Downscale/compress"*). **Existing code:** none (`grep` → 0 hits).
- **Note:** under D24 the bytes never leave the device and are not retained, so compression may have **no consumer**;
  the decision is whether to withdraw the requirement or implement it for the on-device import path only.

### Generate action sheet — `C11` · **PARTIAL**
- **Existing code:** three separate `.sheet` presentations on the library (`:109` summary, `:117` flashcards,
  bookmark save). **Missing:** the single `C11` action sheet offering all generation actions from one control.
- **Acceptance:** one action sheet offers exactly the actions the stores can perform, and never one they cannot.

**Not inspected in this feature:** `GlobalSearchViewModel.swift` (indexed under F02, canonical to F10 — contract C-13)
and the `FileMaterialStore`/`InMemoryMaterialStore` bodies beyond their protocol.
**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F02's indexed files, and that is **not** evidence of completeness — the requirement comparison is still owed. Owner and pending decisions are in the readiness document §1 and §4.
