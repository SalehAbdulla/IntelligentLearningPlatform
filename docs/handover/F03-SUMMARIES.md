# F03 — AI Summary & Notes Generation

> **Owner:** M2 Mohammed · **Primary tester:** M1 Saleh
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (D01–D07) · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2, §7
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only, exported to [`docs/design/f03/`](../design/f03/).
> **Status:** 🟡 Handover Prepared — frame layer content inspected; **runtime visual verification pending**.

## 1. Ownership, testers, evidence basis

| Item | Value |
|---|---|
| Developer | M2 Mohammed (`docs/02` §2) |
| Primary tester | M1 Saleh (`docs/02` §7) |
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
