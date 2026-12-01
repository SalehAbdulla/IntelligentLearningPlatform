# F03 — AI Summary & Notes Generation

> **Owner:** M2 Mohammed · **Primary tester:** **M4 Shahad** — group **M-B** ([doc 02 §2.3](../02-FEATURE-LIST-OWNERSHIP.md))
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (D01–D07) · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2, §7
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only, exported to [`docs/design/f03/`](../design/f03/).
> **Status:** 🟡 Handover Prepared — frame layer content inspected; **runtime visual verification pending**.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §23.
## 1. Ownership, testers, evidence basis

| Item | Value |
|---|---|
| Developer | M2 Mohammed (`docs/02` §2.3, group **M-B**) |
| Primary tester | **M4 Shahad** (`docs/02` §2.3, group **M-B**) — corrected 1 Dec 2026; was recorded as M1 |
| Secondary | M4 (F02 material source), M3 (F13 quota) |
| Develop code today | `Features/Summaries` (**20 source files**) on `feat/ios-native-polish` |
| Unmerged code | PR **#170** `b2081eb` and ancestors (§6) |
| Evidence used | Figma **layer inspection** of the exported frames (text strings + font sizes/styles) + source-tree reading on develop |
| Evidence **not** used | No claim that Mohammed consulted the dark frames, the archived light frames or any other version — his PRs contain **no design references**. Screens are specified from the frames only. |

> **Correction of a previous inconsistency:** F03 source **does exist on develop** under `Features/Summaries` (20 files). Earlier notes describing F03 as absent from develop were wrong.

## 2. Allocated screens

| ID | Screen | Dark frame | Archived light | Export |
|---|---|---|---|---|
| D01 | Summary Configure | `DARK_35_Summary_Configure_Mohammed_202401702` `85:658` | [light](../design/f03/D01_summary-configure_light-archived_1-893.png) | [D01](../design/f03/D01_summary-configure_dark_85-658.png) |
| D02 | Summary Generating | `DARK_36_Summary_Generating` `85:690` | [light](../design/f03/D02_summary-generating_light-archived_1-922.png) | [D02](../design/f03/D02_summary-generating_dark_85-690.png) |
| D03 | Summary Result | `DARK_37_Summary_Result_Mohammed_202401702` `85:721` | [light](../design/f03/D03_summary-result_light-archived_1-950.png) | [D03](../design/f03/D03_summary-result_dark_85-721.png) |
| D04 | Summary Provenance / Citation | `DARK_38_Summary_Provenance_Citation_Mohammed_202401702` `85:761` | [light](../design/f03/D04_summary-provenance-citation_light-archived_1-987.png) | [D04](../design/f03/D04_summary-provenance-citation_dark_85-761.png) |
| D05 | Summary Edit / Rename | `DARK_39_Summary_Edit_Rename` `812:2` | — | [D05](../design/f03/D05_summary-edit-rename_dark_812-2.png) |
| D06 | Summary Save to Folder | `DARK_40_Summary_SaveToFolder` `812:47` | — | [D06](../design/f03/D06_summary-save-to-folder_dark_812-47.png) |
| D07 | Summary Error — Quota Exceeded | `DARK_41_Summary_Error_QuotaExceeded_Mohammed_202401702` `85:780` | [light](../design/f03/D07_summary-quota-error_light-archived_1-1003.png) | [D07](../design/f03/D07_summary-quota-error_dark_85-780.png) |

Frame links: `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-658` (dash form; e.g. `85-721`, `812-2`, `812-47`).
**Inventory: 12 PNG (7 dark + 5 light)**, all **2× PNG, 780×1688**. Light frames are **reference-only** — current approval is not evidenced. **No light frame was located in the inspected Figma scope for D05 and D06** (their light counterparts are not present in the two screen pages inspected); they are unlocated, not asserted to be absent.

**Supplementary states (added 2026-11-29 — see §24): `D05b` rename sheet (`946:88`) and `D03b` delete confirmation (`946:66`).**
Total F03 references are now **9 = 7 canonical + 2 supplementary** (14 PNG on disk: 9 dark + 5 light). Neither supplementary frame has a light counterpart.

## 3. Latest design requirements (from inspected layer content)

**Type scale:** 28 Bold (D01 title) · 22 Semi Bold (D03/D07 title) · 17 Semi Bold (sheet title / primary row) · 15 (section labels, body) · 13 (chips, rows, buttons) · 12 (secondary body) · 11 Semi Bold (`p.12 cite`, confidence line).

- **D01** — `Summarise` (28 Bold) + material line `Lecture 4 — Trees.pdf` (13); four groups, each a 3-way control: **Length** (Short / **Standard** / Exam-ready), **Style** (**Bullets** / Narrative / Cornell), **Language** (**English** / Arabic), **Focus topics (optional)** with placeholder `e.g. AVL rotations, complexity` (15, full width). Selection is expressed by **font weight** (Semi Bold vs Regular), not colour alone.
- **D03** — `Trees — Summary` (22) + **`p.12 cite`** chip (11). Order: **TL;DR** (13) + body (13) → **Key points** (15) with 4 bullets (13, ~290 wide) → **Glossary** (15) with term (13 Semi Bold), definition (12) and per-item `Confidence: high · 0.92` (11). Footer **Edit** / **Save** (13 Semi Bold, 106 wide).
- **D04** — sheet `Source · p.12` (17), file name (13), quoted excerpt (13, ~302 wide), `Relevance 0.92` (12), primary row **Open in viewer** (17); presented **over** the summary.
- **D07** — `!` badge (30 Bold), `Daily limit reached` (22), `Your free AI generations reset in 3 h 12 m.` (15), two option rows — **Switch to on-device engine** / `Unlimited · private`, **Upgrade plan** / `Plus BHD 1.900 / term` — then **Try again later** (15, full width).
- **Facts to honour:** confidence appears both numerically (`0.92`) and as a word (`high`); citations are page-level (`p.12`); reset time uses **h and m**; price copy is **BHD 1.900 / term** (F13 owns it).


## 4. Native iOS layout and components

| Screen | Structure |
|---|---|
| D01 | `ScrollView` + `VStack(spacing: 20)`; four custom `LabeledSegmentedRow`s (not `Picker`, so weight-based selection is reproducible); focus `TextField` with `.submitLabel(.done)`; primary button in `.safeAreaInset(edge: .bottom)` |
| D02 | centred `ProgressView` + 3-step status list; **Cancel** in the nav bar; no content skeleton |
| D03 | `ScrollView` + `LazyVStack` of section cards; citation chips open D04 as `.sheet`; footer `.safeAreaInset` with two equal-width buttons |
| D04 | `.presentationDetents([.medium])` + grabber; quote `.textSelection(.enabled)`; **Open in viewer** -> F02 C10 |
| D05 | `.sheet`: `TextField` (rename) + `TextEditor` (body); **Cancel / Save** |
| D06 | `.sheet` listing F08 folders + `New folder`; single-select |
| D07 | centred `VStack`, three stacked actions; tertiary action dismisses |

Design tokens only; no hard-coded hex; nothing that breaks dark mode.

## 5. Existing source and reusable code (develop)

| Concern | Path |
|---|---|
| Flow container | `Features/Summaries/SummaryFlowViewModel.swift` |
| Configure / generating / result | `SummaryConfigureView.swift`, `SummaryGeneratingView.swift`, `SummaryResultView.swift`, `SummaryScreenStyle.swift` |
| Provenance | `SummaryGrounding.swift` (sections, sentences, coverage, summary, glossary, source), `SummarySourceSheet.swift` |
| Edit / save / quota | `SummaryEditSheet.swift`, `SummaryFolderSheet.swift` + `SummaryFolderPickerViewModel.swift`, `SummaryQuotaView.swift` |
| Cache | `SummaryResponseCache.swift` |
| Localisation | `ar.lproj/Summaries.strings`, `en.lproj/Summaries.strings` (77 keys each) |

**Reuse, do not rebuild:** grounding already produces page markers -> sections -> coverage; the quota view and the F08 folder sheet exist.

## 6. Develop vs unmerged implementation

| Screen | Develop | Unmerged (#170 stack) | Classification |
|---|---|---|---|
| D01 | configure + flow VM | same files | **MATCHES AT SOURCE LEVEL** |
| D02 | generating view | same | **SOURCE PRESENT** |
| D03 | result + style | same | **MATCHES AT SOURCE LEVEL** (TL;DR / key points / glossary / edit / save present) |
| D04 | grounding + source sheet | same | **PARTIAL** - page attribution present; runtime path unverified |
| D05 | edit sheet | same | **SOURCE PRESENT** |
| D06 | folder sheet + picker VM | same | **SOURCE PRESENT** (F08 dependency) |
| D07 | quota view | same | **SOURCE PRESENT** |



## 7. Required changes and missing functionality

1. Verify D03/D04 render the **numeric confidence** (`0.92`) and the **word** (`high`) exactly as the frame shows; the grounding model must supply both.
2. Verify the **`p.12 cite` chip** is present on the result header and on every key point that has a page, and that tapping it opens D04 with the matching excerpt.
3. Verify **Open in viewer** on D04 routes to F02 C10; if F02 material has no page geometry, open the text viewer at the quoted page offset instead — **do not** claim PDF fidelity.
4. Verify D01 exposes **all three styles** (Bullets, Narrative, Cornell) and **three lengths**; if the generator ignores a value, surface that as a defect, not a silent fallback.
5. Verify D07's three actions: on-device switch (F13/F15 seam), upgrade (F13), retry — and that the reset countdown is **live**, not static text.

**Do not rebuild** the flow, grounding, cache, edit sheet or folder sheet: they exist (§5).

## 8. Business rules and validation

| Rule | Value |
|---|---|
| Focus topics | optional, free text, trimmed; empty ⇒ not sent |
| Language | `English` / `Arabic` — controls **generated** language, independent of app locale |
| Quota | F13-owned; a 429/quota error must land on **D07**, never a generic alert |
| Citation | every generated section keeps at least one page marker; ungrounded sentences are dropped and counted (`droppedSentences`) |
| Confidence | numeric 0–1 plus band (`high` ≥ 0.8, else `medium`/`low`) |
| Cache | re-opening the same material + same options reuses `SummaryResponseCache`; **Edit** invalidates the cached body |
| Empty material | generation is disabled with an inline reason, not an error sheet |

## 9. Models, services and data flow

`Material` (F02) → `SummaryFlowViewModel.request(SummaryRequest{materialId, length, style, language, focusTopics})` → AI service (`Core/AI` provider) → `SummaryGrounding` (page markers → sections, coverage) → `SummaryResult` → `SummaryResponseCache` → views. **Save to folder** writes through F08's store; **quota** is read from F13's entitlement service. No persistence of the summary itself beyond the cache unless D06 saves.

## 10. Navigation and prototype interactions

`F02 C10 (viewer) / C11 (generate action sheet)` → **D01** → **D02** → **D03** → *(chip)* **D04** · *(Edit)* **D05** → back to D03 · *(Save)* **D06** → F08 I02 · *(quota error on D01 or D03)* → **D07** → F13. D02 is cancellable back to D01. No screen navigates directly to another feature's root; all cross-feature moves go through the pushed destination.

## 11. States

| Screen | Loading | Empty | Error | Success | Offline |
|---|---|---|---|---|---|
| D01 | n/a | material missing name → row hidden | validation inline | generate enabled | banner `Offline — on-device only` |
| D02 | full (it *is* loading) | n/a | falls back to D01 + toast | → D03 | on-device path |
| D03 | skeleton cards | zero sections ⇒ plain `Couldn't ground this material` message | retry chip | rendered | cached body + `offline` badge |
| D04 | n/a | no excerpt ⇒ hide quote row | — | sheet | — |
| D05 | n/a | empty title blocked | field error | dismiss + refresh | — |
| D06 | folder list load | `No folders yet` + create | create failed inline | dismiss | folders are local ⇒ available |
| D07 | n/a | n/a | this **is** the error | n/a | retry disabled |

## 12. English / Arabic, RTL, Dark / Light

- All strings via `L10n` + `Summaries.strings` (77 keys × 2). Frame content is **English**; Arabic must be authored, not transliterated.
- RTL: leading/trailing padding, chip order, and the segmented controls must mirror; numerals stay Western (`0.92`, `p.12`) per the frames.
- Dark is the default (`page 6`); Light exists only as **archived reference** — do not implement a second palette, only verify tokens resolve in both appearances.

## 13. Accessibility, VoiceOver, Dynamic Type

- Citation chips: label `Page 12, source Lecture 4 — Trees`; confidence line: `Confidence high, 0.92`.
- Segmented rows: each option is a `.isSelected` trait button group (`accessibilityValue`), not a bare visual change — the frame encodes selection by font weight, so **weight alone is not an accessible cue**.
- Dynamic Type to **AX5**: D01's four groups and D03's glossary must not clip; buttons grow, never truncate; `ScrollView` everywhere.
- Contrast: 11–12 pt secondary text must still meet 4.5:1 in both appearances.

## 14. Feature-Based MVVM target architecture

`Features/Summaries/` keeps `Views/`, `ViewModels/`, `Models/` (+ `Components/`) **without moving existing files**. Views are dumb; each view has one `@Observable` view model; services (`SummaryService`, `GroundingService`) are injected through `AppContainer`; no view talks to `Core/AI` directly.

## 15. Tests

**Existing (verified in `ios/StudyForge/StudyForgeTests`):** `SummaryFlowViewModelTests`, `SummaryFolderPickerViewModelTests`, `SummaryScreensViewModelTests`, `SummaryStoreTests`. **No grounding-specific suite exists on develop** — a gap, not coverage. **Required additions:** grounding drops ungrounded sentences; confidence band mapping at 0.79/0.80; quota → D07 routing; cache reuse + invalidation after edit; folder save calls the F08 store once.

## 16. Acceptance criteria (per screen)

| Screen | Pass criteria |
|---|---|
| D01 | Four groups render with the frame's option sets; focus field accepts text; generate disabled until a material is bound |
| D02 | Progress + cancel; cancel returns to D01 with no orphaned request |
| D03 | TL;DR, key points, glossary with term/def/confidence render from real output; Edit and Save present |
| D04 | Sheet shows page, file, excerpt, relevance; Open in viewer resolves |
| D05 | Rename + body edit persists after dismiss |
| D06 | Selected folder receives the summary; list reflects it |
| D07 | Reached on quota error; countdown live; three actions behave per §7.5 |

## 17. Pass / fail demonstration

**Pass:** open a material → D01 (Standard/Bullets/English) → D02 → D03 shows ≥3 key points each with a page → tap `p.12 cite` → D04 → Open in viewer → F02 C10 at page 12 → back → Edit → rename → Save → D06 → F08 folder contains it.
**Fail (proves the error paths):** force quota (F13 sandbox) → D07 appears with countdown; kill network mid-D02 → on-device fallback or return to D01 with a reason; generate on a material with no extractable text → inline disabled state, not a crash.

## 18. Cross-feature dependencies

**F02** material text (input) · **F08** folder save (D06) · **F13** quota/upgrade (D07) · **F15** on-device engine (D07's first action) · **F05** can consume a summary as quiz context.

## 19. Pending owner decisions

1. PR #170's base branch and integration path (§20).
2. Whether the summary body is persisted beyond the cache (D06 saves to a folder; nothing saves a standalone summary).
3. Whether the `p.12` chip opens D04 or deep-links straight into F02 C10.
4. F13 copy ownership for `BHD 1.900 / term`.

## 20. Ten-step Cline implementation protocol

1. Verify repo/branch (`feat/ios-native-polish`), clean tree, record HEAD.
2. Read this file in full + doc 19 §1–§5 + the four D-frames in `docs/design/f03/`.
3. Audit `Features/Summaries` and PR #170 **before writing anything**; list what already satisfies §16.
4. Present a plan (files to touch, per-screen gap) and **wait for approval**.
5. Implement only approved gaps; no file moves.
6. Run `xcodebuild` build + the existing summary tests; record output verbatim.
7. Report: per-screen status, exact `git diff`, test output, screenshots (dark/light, EN/AR).
8. **Wait** for approval before any local commit.
9. Commit one file per commit, message scoped to F03.
10. **Wait** for a separate approval before push/PR. Never push to `develop` or `main`; Saleh merges.

## 21. Feature starter prompt (self-contained)

> You are implementing **F03 AI Summary & Notes** in `IntelligentLearningPlatform` (SwiftUI, feature-based MVVM). Read `docs/handover/F03-SUMMARIES.md` end to end, `docs/19-FEATURE-MVVM-HANDOVER.md` §1–§5, and the frames in `docs/design/f03/`. F03 already exists in `Features/Summaries` on `feat/ios-native-polish` and in unmerged PR #170 — **audit before writing**. Produce a per-screen gap plan (D01–D07), get approval, implement only the gaps using `L10n`, design tokens and F02/F08/F13 seams, run the build and existing tests, then report diff + test output + dark/light EN/AR screenshots. Do not restructure files, do not touch F02/F08/F13 code, do not commit or push without a separate explicit approval, and never push to `develop` or `main`.

## 22. Screen detail — D02, D05, D06 (inspected, dark)

**D02 Summary Generating** — `Generating summary` (22) + an engine line `On-device · private` (13) that must reflect the **actual** engine, `Cancel` (15) as the only action, and a one-line parameter summary `Standard · Bullets · English` (12) echoing D01. Reference: [dark](../design/f03/D02_summary-generating_dark_85-690.png) · [light, reference-only](../design/f03/D02_summary-generating_light-archived_1-922.png). No progress percentage is shown — do not invent one. Existing: `SummaryGeneratingView.swift`; state = the flow VM's `isGenerating`. Acceptance: cancel returns to D01 and leaves no orphaned request; the engine line never says on-device when the cloud path is used.

**D05 Summary Edit / Rename** — `Edit summary` (22) with an `AI-drafted` badge (11); `Title` label (12) over an editable field containing `Trees — Summary` (13); `Summary` label (12) over a body editor seeded with `TL;DR — A tree is a hierarchy…` (13); two 12 pt notes stating that the AI-drafted label is kept and that citation chips stay attached; an `On` toggle (11) for that badge; then **four** actions: `Regenerate part` (15), `Regenerate all` (15), `Save changes` (15), `Discard` (15). Reference: [dark](../design/f03/D05_summary-edit-rename_dark_812-2.png). Existing: `SummaryEditSheet.swift`. Acceptance: manual edits survive a regenerate with an explicit confirmation; citation chips are never dropped by an edit; Discard restores the cached body (`SummaryResponseCache`).

**D06 Summary Save to Folder** — `Save to folder` (22), `Search folders…` field (12), rows showing name (14) + meta (11) + state chip: `CS201 · Data Structures` / `12 items · Private` / `Selected`, `Exam revision` / `8 items · Private`, `Study group — Trees` / `5 members can see it` / `Shared`; `+ Create new folder` (14); footer `Private by default` (11) and `Shared folders show who will see it` (12); actions `Save here` (15) and `Cancel` (15). Reference: [dark](../design/f03/D06_summary-save-to-folder_dark_812-47.png). Existing: `SummaryFolderSheet.swift` + `SummaryFolderPickerViewModel.swift` (F08 `FolderStore`). Acceptance: single-select; shared rows disclose the audience before saving; create-new returns to the list with the new folder selected; no folder ⇒ the create row is the only enabled action. **Additional light reference exported:** [D04 provenance, light](../design/f03/D04_summary-provenance-citation_light-archived_1-987.png) (reference-only).

## 23. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F03`. Specifications: `docs/design/specifications/f03/`.

### 23.1 Verified references (7)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| D01 | `85:658` | `DARK_35_Summary_Configure_Mohammed_202401702` | `D01_summary-configure_dark_85-658.png` | `54c42844c0e3` | `DARK-35-Summary-Configure-Mohammed-202401702__85-658.json` | canonical | unchanged | — |
| D02 | `85:690` | `DARK_36_Summary_Generating_Mohammed_202401702` | `D02_summary-generating_dark_85-690.png` | `4136de729017` | `DARK-36-Summary-Generating-Mohammed-202401702__85-690.json` | canonical | unchanged | — |
| D03 | `85:721` | `DARK_37_Summary_Result_Mohammed_202401702` | `D03_summary-result_dark_85-721.png` | `55b1f123882e` | `DARK-37-Summary-Result-Mohammed-202401702__85-721.json` | canonical | unchanged | — |
| D04 | `85:761` | `DARK_38_Summary_Provenance_Citation_Mohammed_202401702` | `D04_summary-provenance-citation_dark_85-761.png` | `a0142acf4b96` | `DARK-38-Summary-Provenance-Citation-Mohammed-202401702__85-761.json` | canonical | unchanged | — |
| D07 | `85:780` | `DARK_41_Summary_Error_QuotaExceeded_Mohammed_202401702` | `D07_summary-quota-error_dark_85-780.png` | `9ad3e499e2a4` | `DARK-41-Summary-Error-QuotaExceeded-Mohammed-202401702__85-780.json` | canonical | unchanged | — |
| D05 | `812:2` | `DARK_39_Summary_Edit_Rename_Mohammed_202401702` | `D05_summary-edit-rename_dark_812-2.png` | `fccbd4692658` | `DARK-39-Summary-Edit-Rename-Mohammed-202401702__812-2.json` | canonical | unchanged | — |
| D06 | `812:47` | `DARK_40_Summary_SaveToFolder_Mohammed_202401702` | `D06_summary-save-to-folder_dark_812-47.png` | `13c625ab9944` | `DARK-40-Summary-SaveToFolder-Mohammed-202401702__812-47.json` | canonical | unchanged | — |

All 7 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 23.2 What changed against the previous design

No new or changed references: all 7 frames are byte-identical to what is already published.

### 23.3 Task continuation (no new task ids)

This handover records its tasks as table rows without stable ids. They are **unchanged**: this sync adds no task,
subtask or part, and renumbers nothing. Where §23.5 adds a state, extend the existing row that owns the
screen named in the group label.

### 23.4 Implementation guidance (SwiftUI)

- Specifications are now available per frame; use them to verify the citation sheet and the quota error copy rather than re-deriving it.
- **Preserve:** The summary configure → generating → result → provenance flow, and the quota error state.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 23.5 States, navigation and validation

No state, navigation, validation or business rule changed for this feature: the sections above stand as
written. The verified references exist so an agent can measure copy and spacing from the specification
rather than from a screenshot.

### 23.6 Acceptance scenarios for the newly published frames

No new frame requires a new scenario. Re-run the pass/fail scenarios already listed above for this feature.

### 23.7 Unresolved and flagged

- None specific to this feature.
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

---

## 24. Supplementary states recovered — `D05b` rename sheet and `D03b` delete confirmation

> **Added 2026-11-29.** Two frames deferred as *"no documented screen ID AND no documented feature assignment"*
> were read from the **existing** extraction chunks and verified to belong to **F03**. They are recorded as
> **supplementary references**, not canonical screens: **no canonical screen id was created and `docs/03` was not
> modified** (that needs separate approval).

| Ref | Frame | Node | PNG | Specification | Class | Approval |
|---|---|---|---|---|---|---|
| **`D05b`** | `DARK_187_Rename_Sheet_Saleh_202300540` | **`946:88`** | [`D05b_summary-rename-sheet_dark_946-88.png`](../design/f03/D05b_summary-rename-sheet_dark_946-88.png) | `DARK-187-Rename-Sheet-Saleh-202300540__946-88.json` | **supplementary** — state of **D05** (`812:2`) | `PENDING_REVIEW` |
| **`D03b`** | `DARK_186_Delete_Confirm_Saleh_202300540` | **`946:66`** | [`D03b_summary-delete-confirm_dark_946-66.png`](../design/f03/D03b_summary-delete-confirm_dark_946-66.png) | `DARK-186-Delete-Confirm-Saleh-202300540__946-66.json` | **supplementary** — state of **D03** (`85:721`) | `PENDING_REVIEW` |

**Why F03, on evidence rather than resemblance.** Each frame's own prototype wiring returns to an F03 screen:
`D05b`'s *Save name* CTA and its scrim both `NAVIGATE → 812:2` (**D05**), and `D03b`'s *Cancel* CTA and label
both `NAVIGATE → 85:721` (**D03**). The renamed entity is a **summary** (`"Trees - Summary"`) and the delete copy
speaks only about a summary. Neither references a folder, so neither belongs to F08.

**Authorship preserved:** both carry `_Saleh_202300540`, and that is the authorship recorded. The **current
implementation owner of F03 is M2 Mohammed** — a different fact, kept separate.

### 24.1 Verified interactions (nothing inferred)

| Frame | Control | Node | Trigger | Destination | Screen |
|---|---|---|---|---|---|
| `D05b` | Scrim (dismiss) | `946:102` | `ON_CLICK` | `812:2` | D05 |
| `D05b` | **"Save name"** CTA | `946:109` | `ON_CLICK` | `812:2` | D05 |
| `D05b` | Primary label | `946:110` | `ON_CLICK` | `812:2` | D05 |
| `D05b` | **"Cancel"** | — | **no reaction** | — | **unwired** |
| `D03b` | Hit area · Cancel CTA | `988:270` | `ON_CLICK` | `85:721` | D03 |
| `D03b` | **Cancel CTA** | `946:86` | `ON_CLICK` | `85:721` | D03 |
| `D03b` | Cancel label | `946:87` | `ON_CLICK` | `85:721` | D03 |
| `D03b` | **"Delete"** | — | **no reaction** | — | **unwired** |

**Precisely what is missing:** `D05b`'s **Cancel** and `D03b`'s **Delete** are drawn but carry no prototype
action. The post-delete destination, and whether Cancel discards or persists the edited name, are therefore
**unverified** — do not infer them from the frame.

**Verified text:** `D05b` — *"Rename"* · field `"Trees - Summary"` · counter `"16 / 60"` · `"Save name"` ·
`"Cancel"`. `D03b` — *"Delete this summary?"* · *"The summary is removed from your library. Materials, decks and
quizzes made from the same source stay where they are."* · `"Delete"` · `"Cancel"`.

### 24.2 Business behaviour — evidence versus proposal

| Behaviour | Status |
|---|---|
| Opening the rename sheet from D05's Rename action | **PARTIALLY VERIFIED** — `D05b` exists as the sheet state and D05 owns the entry; the opening action itself is not re-verified here |
| Editing the summary name in a text field | **VERIFIED** — a field node holds `"Trees - Summary"` |
| **60-character limit** | **VERIFIED as displayed** (`"16 / 60"`). The number is **evidence of the designed limit, not an approved rule** — treat 60 as *designed*, pending owner confirmation |
| **Save name** → returns to D05 | **VERIFIED** (`946:109 → 812:2`) |
| Cancel | **UNWIRED** — no reaction; behaviour unverified |
| Opening the delete confirmation from D03 | **PARTIALLY VERIFIED** — `D03b`'s Cancel returns to `85:721`, implying entry from D03; the opening action is not itself re-verified |
| Confirming deletion | **UNWIRED** — no reaction on `946:66`'s Delete; post-delete destination **unverified** |
| Cancelling deletion → returns to D03 | **VERIFIED** (`946:86 → 85:721`) |
| Source materials, decks and quizzes preserved | **VERIFIED as designed copy only** — the alert says they *stay where they are*. **Designed wording, not an executed deletion policy**; no implementation claim |

**Proposed SwiftUI navigation — a proposal, not Figma wiring:** present `D05b` as a `.sheet` over D05 and `D03b`
as a `.confirmationDialog`/`.alert` over D03, so dismissal returns to the originating screen as the prototype
shows; *Save name* returns to D05, *Cancel* returns to D05 without writing. For **Delete — do not invent a
destination**; the prototype has none.

### 24.3 Existing SwiftUI to reuse (read before writing anything)

| Layer | Existing |
|---|---|
| View | `SummaryEditSheet.swift` — the D05 sheet already implements a rename `TextField` + body `TextEditor` with Cancel/Save (§11, §22) |
| Store / cache | `SummaryStore` · `SummaryResponseCache` (cached body restored on Discard; citation chips preserved across edits) |
| Rules already in force | Manual edits survive a regenerate **with explicit confirmation**; **citation chips are never dropped by an edit** |
| Components | `SFPrimaryButton`, `SFTextField`, `SFErrorBanner`, and the sheet chrome D05 already uses |

**Do not create a second rename sheet.** `D05b` is a *state* of the existing D05 edit surface — extend
`SummaryEditSheet`; do not fork it. The same applies to deletion: `D03b` is a confirmation state, not a new screen.

### 24.4 Acceptance criteria (proposed — not executed)

| # | Pass | Fail |
|---|---|---|
| 1 | `D05b` presents over D05 and *Save name* returns to D05 | The sheet returns nowhere, or to a screen the prototype does not name |
| 2 | The name field is pre-filled with the current title; the counter reflects typed length against the **designed** 60 | The field starts empty, or a limit other than the designed one is enforced without approval |
| 3 | *Cancel* dismisses **without** changing the stored title | Cancel persists the typed name |
| 4 | `D03b` presents over D03; *Cancel* returns to D03 | Cancel navigates elsewhere |
| 5 | The deletion copy states that source materials, decks and quizzes survive | The copy implies a cascade the design does not claim |
| 6 | Citation chips and the AI-drafted flag survive a rename | A rename drops provenance |
| 7 | Nothing claims the delete path was executed or verified | The unverified delete destination is presented as designed |

**Runtime status: none.** No F03 screen has been executed; these are criteria, not results.

### 24.5 Inventory reconciliation — no historical count was rewritten

- **252** dark frames were extracted and remain the recorded extraction total.
- **233** references were previously published; the two added frames were always **inside the 252** and were
  withheld only because no feature had been assigned to them.
- **233 → 235 published · deferred 14 → 12 · rejected 5 unchanged.** The 252 total is **not** altered, and neither
  frame was re-extracted from Figma: their specifications were **assembled from the existing M02 chunks** and
  validated — 24/24 and 23/23 records, **all coverage checks passing**, and `frames2.tsv` sha256
  `340560aa…` identical to the value recorded in every published specification.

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
4. **Existing implementation and history.** **22 files indexed** · **0** self-declared `TODO`/`FIXME` markers · **22 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 11 references are live-verified for this
   feature (0 production, 0 sample, 2 test-only, 9 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `D01` | `85:658` | canonical / unclassified | PENDING_REVIEW | `D01_summary-configure_dark_85-658.png` | `DARK-35-Summary-Configure-Mohammed-202401702__85-658.json` |
| `D02` | `85:690` | canonical / unclassified | PENDING_REVIEW | `D02_summary-generating_dark_85-690.png` | `DARK-36-Summary-Generating-Mohammed-202401702__85-690.json` |
| `D03` | `85:721` | canonical / unclassified | PENDING_REVIEW | `D03_summary-result_dark_85-721.png` | `DARK-37-Summary-Result-Mohammed-202401702__85-721.json` |
| `D03b` | `946:66` | supplementary / unclassified | PENDING_REVIEW | `D03b_summary-delete-confirm_dark_946-66.png` | `DARK-186-Delete-Confirm-Saleh-202300540__946-66.json` |
| `D04` | `85:761` | canonical / unclassified | PENDING_REVIEW | `D04_summary-provenance-citation_dark_85-761.png` | `DARK-38-Summary-Provenance-Citation-Mohammed-202401702__85-761.json` |
| `D05` | `812:2` | canonical / unclassified | PENDING_REVIEW | `D05_summary-edit-rename_dark_812-2.png` | `DARK-39-Summary-Edit-Rename-Mohammed-202401702__812-2.json` |
| `D05b` | `946:88` | supplementary / unclassified | PENDING_REVIEW | `D05b_summary-rename-sheet_dark_946-88.png` | `DARK-187-Rename-Sheet-Saleh-202300540__946-88.json` |
| `D06` | `812:47` | canonical / unclassified | PENDING_REVIEW | `D06_summary-save-to-folder_dark_812-47.png` | `DARK-40-Summary-SaveToFolder-Mohammed-202401702__812-47.json` |
| `D07` | `85:780` | canonical / unclassified | PENDING_REVIEW | `D07_summary-quota-error_dark_85-780.png` | `DARK-41-Summary-Error-QuotaExceeded-Mohammed-202401702__85-780.json` |
| `TEST_f03_delete-harness` | `2440:85` | design-only / test-only | PENDING_REVIEW | `TEST_f03_delete-harness-dark-2440-85.png` | `TEST-ONLY-F03-Delete-Harness__2440-85.json` |
| `TEST_f03_rename-validation-harness` | `2403:2` | design-only / test-only | PENDING_REVIEW | `TEST_f03_rename-validation-harness-dark-2403-2.png` | `TEST-ONLY-F03-Rename-Validation-Harness__2403-2.json` |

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

    Unfinished today: `SummaryConfigureView.swift`, `SummaryCopy.swift`, `SummaryFlowView.swift`, `SummaryFlowViewModel.swift`, `SummaryFolderSheet.swift`.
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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F03**: **11** reference entries (**7** canonical, **2** design-only), **11** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **22** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F03's indexed files, and that is **not** evidence of completeness — the requirement comparison is still owed. Owner and pending decisions are in the readiness document §1 and §4.


## 25. Implementation register — requirement-level audit (2026-11-30)

**Identifier status.** F03 has **no authoritative task identifier**; `docs/23`'s `T-F03-01…03` are **not activated**
and must not be cited. Units below carry their screen code as the stable heading. **Runtime `NOT RUN` everywhere.**

### `D01` summary configuration · **IMPLEMENTED-UNVERIFIED**
- **Requirement:** `docs/02` §6 F03 steps 1–3 (open material → choose length/style/language). **Design:** `D01 85:658`.
- **Code:** `SummaryConfigureView.swift`, `SummaryScreensViewModel.swift` (15 funcs) + `SummaryScreenModels.swift`
  (`SummaryStep`, `SummaryEngine`, `SummaryLimits`).
- **Rule that matters:** a material with no name hides its row rather than showing a blank title (§8). **Verify** it is
  enforced in `SummaryScreensViewModel`, not in the view.
- **Acceptance:** Generate is enabled only with a source and a valid length; invalid input is inline.

### `D02`/`D03` generation and grounding · **IMPLEMENTED-UNVERIFIED**
- **Code:** `SummaryGeneratingView.swift`, `SummaryResultView.swift`, `SummaryGrounding.swift` (9 funcs:
  `sections(of:)`, `sentences(in:)`, `coverage(of:in:)`, `summary(...)`, `glossary(for:in:)`, `source(...)`,
  `targetSectionID(for:in:)`), `Features/Summaries/SummaryResponseCache.swift` (actor).
- **What the code does, read directly:** claims are selected by **coverage against the material's own word set**
  (`coverage(of:in:)`), glossary confidence is **computed and rounded** from that coverage, and a `SummarySource`
  resolves to a **page-then-excerpt** (never to "open the PDF" — D24/C-03).
- **Consequence for acceptance:** the `0.92` numeric confidence **and** the `high` word are both derivable from this
  code path; the frame's `p.12 cite` chip corresponds to `SummarySource.pageLabel`. Verify both render; do not add a
  second confidence model.
- **Pass:** a summary cites its source; cancelling stops the stream and leaves **no partial record**.
  **Fail:** an ungrounded claim is emitted, or a cancelled run persists a record. **Tests:** `SummaryStoreTests`,
  `SummaryScreensViewModelTests`.

### `D05`/`D05b` edit and rename · **PARTIAL**
- **Design:** `D05 812:2` (edit) and `D05b 946:88` (rename sheet) — both `PENDING_REVIEW`; `D05b` is a **state of
  `D05`**, not a new screen (no new task — `TASK-05`).
- **Code:** `SummaryEditSheet.swift` — Cancel (`:124`) with a discard confirmation when `hasChanges` (`:125–130`,
  `:145–148`), Done applies via `viewModel.applyEdits(title:tldr:keyPoints:showsAIDraftLabel:)` (`:134–139`), disabled
  when `error != nil || !hasChanges` (`:142`), and `interactiveDismissDisabled(hasChanges)` (`:150`). The AI-draft
  watermark is a preserved toggle (`:106–110`).
- **What exists:** rename, edit, cancel-with-guard, and preservation of the citation + AI-draft flag across a rename.
- **What is missing (verified):** the `16 / 60` counter and the **60-character limit**. `grep` finds no `60` anywhere in
  the sheet or in `SummaryLimits`. Per §24 that limit is **design evidence, not an approved rule** — implement it only
  as the frame shows, and record it as a design-following decision, never as a business rule.
- **Pass:** a 61-character name is refused **with a reason** (once the limit is implemented); Cancel leaves the stored
  title unchanged. **Fail:** rename loses the citation, or Cancel persists an edit.

### `D03b` delete confirmation · **MISSING**
- **Requirement:** delete asks first and states what survives (`D03b 946:66`). **Code:** a delete control exists
  (`SummaryEditSheet.swift:88`, `.accessibilityLabel(L10n.commonDelete)`), but **there is no delete
  `confirmationDialog`** — the only two `confirmationDialog`s in the feature are *discard changes*
  (`SummaryEditSheet:145`) and *discard* (`SummaryResultView:154`). `SummaryStore` has the delete path.
- **Missing work:** raise `D03b` as a confirmation over `D03`, with copy that names what survives. **Do not** claim
  dependent-comment retention (`U10` is **open**): implement the copy's claim only.
- **Pass:** deleting asks first; a cancelled delete keeps the summary and its citations. **Fail:** a silent delete, or
  a record left half-removed.

### `D06` save to folder · **IMPLEMENTED-UNVERIFIED**
- **Code:** `SummaryFolderPickerViewModel.swift` (`:43–51`: `isShared`, `canAdd(to:)`,
  **`alreadyContains(referenceId:kind:)`**), `SummaryFolderSheet.swift`.
- **Rule:** saving must not duplicate the summary (contract C-13's `FolderItem` reference model). The
  `alreadyContains` check is that rule in code.
- **Acceptance:** saving twice to the same folder yields one item; a folder the student may not write to is refused.

### `D07` quota exhaustion · **IMPLEMENTED-UNVERIFIED**
- **Code:** `SummaryQuotaView.swift` (`:24–30` title + `resetText(now:)`, `:43` on-device option with a reason
  subtitle, `:65` upgrade option).
- **Rule:** the refusal names **when** the allowance returns (C-09, F13's `AICostGovernor.resetsAt`). The code reads the
  reset time rather than inventing copy. **Numeric limits remain `U3` — open; do not write a number.**

**Not inspected:** `SummaryFlowView`/`SummaryFlowViewModel` streaming internals beyond their public surface, and
`FileSummaryStore` beyond its protocol. They stay `NOT ANALYSED`.