# F15 — AI Study Companion

> **Owners:** **M2 Mohammed + M3 Tasbeeh (shared)** — no file-level split is approved; see §19 · **Primary tester:** M4 Shahad
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (H01–H08) · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2, §7
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only, exported to [`docs/design/f15/`](../design/f15/). Frames **77 and 78 are authored by M3 Tasbeeh** and remain hers.
> **Status:** 🟡 Handover Prepared — frame layer content inspected; **one functional failure recorded (§8)**; runtime visual verification pending.

## 1. Ownership, testers, evidence basis

| Item | Value |
|---|---|
| Developers | M2 Mohammed **and** M3 Tasbeeh (shared, `docs/02` §2) |
| Primary tester | M4 Shahad (`docs/02` §7) |
| Frame authorship | H01–H04, H07, H08 `…_Mohammed_202401702`; **H05, H06 `…_Tasbeeh_202305409`** |
| Code on develop | `Features/Coach` (**7 files**) **and** `Core/AI/Companion` (**25 files**) — both present (§19) |
| Unmerged code | stacked PRs #169 ⊂ #170 ⊂ #168 |
| Evidence used | Figma **layer inspection** of H01, H02, H04, H08 + source-tree reading + the recorded test failure (§8) |
| Not evidenced | No claim about which Figma version was consulted, and **no responsibility split beyond frame authorship** — inventing one is forbidden. |

## 2. Allocated screens

| ID | Screen | Dark frame | Archived light | Export |
|---|---|---|---|---|
| H01 | Coach Home | `DARK_73_Coach_Home` `85:2336` | not located in the inspected Figma scope | [H01](../design/f15/H01_coach-home_dark_85-2336.png) |
| H02 | Chat Conversation | `DARK_74_Coach_Chat_Conversation_Mohammed_202401702` `85:2365` | not located in the inspected Figma scope | [H02](../design/f15/H02_coach-chat_dark_85-2365.png) |
| H03 | Explain Level Toggle | `DARK_75_Coach_ExplainLevel_Toggle_Mohammed_202401702` `85:1015` | [light](../design/f15/H03_coach-explain-level_light-archived_1-2112.png) | [H03](../design/f15/H03_coach-explain-level_dark_85-1015.png) |
| H04 | Citation Source Sheet | `DARK_76_Coach_Citation_SourceSheet_Mohammed_202401702` `85:1037` | [light](../design/f15/H04_coach-citation-source-sheet_light-archived_1-2131.png) | [H04](../design/f15/H04_coach-citation-source-sheet_dark_85-1037.png) |
| H05 | Study Path Recommended **(M3)** | `DARK_77_Coach_StudyPath_Recommended_Tasbeeh_202305409` `85:1053` | [light](../design/f15/H05_coach-study-path_light-archived_1-2144.png) | [H05](../design/f15/H05_coach-study-path_dark_85-1053.png) |
| H06 | Quiz Me — Voice **(M3)** | `DARK_78_Coach_QuizMe_Voice_Tasbeeh_202305409` `85:1094` | [light](../design/f15/H06_coach-quizme-voice_light-archived_1-2182.png) | [H06](../design/f15/H06_coach-quizme-voice_dark_85-1094.png) |
| H07 | Rate Response | `DARK_79_Coach_RateResponse` `815:67` | not located in the inspected Figma scope | [H07](../design/f15/H07_coach-rate-response_dark_815-67.png) |
| H08 | On-Device Unavailable / Fallback | `DARK_80_Coach_OnDeviceUnavailable_Fallback_Mohammed_202401702` `815:111` | not located in the inspected Figma scope | [H08](../design/f15/H08_coach-ondevice-unavailable_dark_815-111.png) |

Frame links: `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2336` (dash form of the node id).
**Inventory: 12 PNG (8 dark + 4 light)**, all **2× PNG, 780×1688**. Light frames are **reference-only**. **No light frame was located in the inspected Figma scope for H01, H02, H07 and H08** (the light page carries 73-78 only) - unlocated, not asserted to be absent.

## 3. Latest design requirements (from inspected layer content)

**Type scale:** 22 (screen title) · 17 (conversation title, sheet title, primary row) · 15 (bubbles, buttons) · 13 (chips, composer, disclaimer) · 12 (secondary) · 11 (status chips, badges).

- **H01** — grounded context line `… materials · 82 pages` (12), a **`Try asking`** block of 14 pt Semi Bold chips (`Explain Chapter 4 simply`, `Quiz me on lecture 3`, `Summarise the key formulas`, `Compare lists vs trees`, 140–193 wide), composer placeholder **`Ask anything about your materials…`** (13, 250 wide), and the shared component **`B2 / Floating Bottom Nav · Study`** (Home · Library · Study · Progress · Profile, 11). The tab bar is a **design-system component**, not a per-screen build.
- **H02** — title `Trees, explained` (17) + **`grounded`** chip (11); user bubble `Explain AVL rotations simply` (15, 190 wide); answer (15, 268 wide) with **`p.12 cite`** chip (11); three level chips **`Exam-level` / `Standard` / `Like I'm 12`** (13, compact and full-width forms); composer `Ask a follow-up…` (13, 270); a prototype hotspot `Prototype · show AI unavailable`; and the persistent disclaimer **`AI can make mistakes - check the cited page.`** (13).
- **H04** — sheet `Source` (17), `Lecture 4 — Trees.pdf · p.12` (13), quote (13, ~300 wide), **`Relevance 0.94 · confidence high`** (12), primary row **`Open in viewer`** (17), dismiss **`Done`** (17).
- **H08** — `Private AI unavailable` (22), sub-heading `On-device Apple Intelligence isn't available` (12 Semi Bold), device/simulator body (12), option 1 **`Use cloud engine`** with `Encrypted · not stored · still cites` (11) and a **`Recommended`** badge (11), option 2 **`Continue offline`** with `Saved answers and your notes only` (11), settings note `You can change this anytime in Settings › AI &…` (12), plus compact 15 pt repeats of both labels.
- **Facts to honour:** every answer carries a **citation chip** and the **disclaimer**; the level toggle has exactly three levels; relevance and confidence are shown **together**; the fallback is **two explicit choices**, never a silent switch.

## 4. Native iOS layout and components

| Screen | Structure |
|---|---|
| H01 | `ScrollView` greeting + grounded-context line; suggestion chips in a wrap layout; pinned composer via `.safeAreaInset`; tab bar from `DesignSystem` (`B2 / Floating Bottom Nav`) |
| H02 | `ScrollViewReader` message list (user trailing / assistant leading, RTL-mirrored); citation chips inline; level chips as a segmented control above the composer; disclaimer beneath it |
| H03 | inline 3-way toggle (`Exam-level` / `Standard` / `Like I'm 12`) that **re-asks** the same question at the new level, preserving the thread |
| H04 | `.presentationDetents([.medium])`; quote `.textSelection(.enabled)`; **Open in viewer** → F02 C10 |
| H05 | ordered path cards with completion state (M3's surface) |
| H06 | voice quiz: mic permission gate, listening state, spoken question, transcript (M3's surface) |
| H07 | `.sheet` with thumbs, reason chips and optional comment |
| H08 | centred `VStack` with the two stacked options (cloud primary + `Recommended`, offline secondary) and the settings note |

## 5. Existing source and reusable code

| Concern | Path |
|---|---|
| Engine / grounding / index (PR-only) | `Core/AI/Companion/CompanionEngine.swift`, `CompanionGrounding.swift`, `CompanionIndex.swift` |
| Chat / home | `CompanionChatView.swift`, `CompanionHomeView.swift` |
| Sources / rating / fallback | `CompanionSourceSheet.swift`, `CompanionRatingSheet.swift`, `CompanionFallbackView.swift` |
| Levels / copy / shared UI | `CompanionComponents.swift`, `CompanionCopy.swift` |
| Voice quiz | `CompanionVoiceQuizView.swift` |
| Markers | `PageMarker.forPage(_:)` — the citation primitive reused by F03 |
| Develop-era duplicates | `Features/Coach/CoachHomeView.swift`, `CoachChatView.swift`, `StudyPathView.swift` (7 files) |
| Existing tests | `CompanionEngineTests.swift` (+ companion suites) |

## 6. Develop vs unmerged implementation

| Surface | Develop | Unmerged | Classification |
|---|---|---|---|
| Home / chat | `Features/Coach` — **7 files, live on develop** | the PRs add `Core/AI/Companion` (25 files) | **DEVELOP = Coach only; Companion is PR-only** |
| Engine / grounding / index | `Core/AI/Companion/*` (25 files) | same | **EXISTING — reuse, do not rebuild** |
| Source sheet / rating / fallback | `Companion*` views | same | **EXISTING** |
| Study path / voice quiz | `StudyPathView`, `CompanionVoiceQuizView` | same | **EXISTING (M3's design authorship preserved)** |

**Verified at `8672002` (branch `feat/ios-native-polish`; `origin/develop` = `4a7ab1b`, same 7 `Features/Coach` + 10 `Core/AI` files; PR head `c68c941`):** `Features/Coach` = **7 files**; `Core/AI` = **10 files, no `Companion/` folder**. `CompanionHomeView`, `CompanionChatView` and `CompanionEngine` are **absent from the working tree** — the companion surface exists **only in the unmerged stack**, so this is **not** a develop-level duplication.

**Reachability (both refs):** on feat/ios-native-polish (8672002) SignedInHomeView.swift:570 -> CoachHomeView(container:), which mounts CoachChatView (:53, :154) and StudyPathView (:120). On PR head c68c941 the same wiring is at SignedInHomeView.swift:561. Core/AI/Companion is PR-only and has no entry point even there: CompanionHomeView.swift:3 is referenced in the entire iOS tree only by its own preview at :414, and CompanionChatView (:4) is mounted only from CompanionHomeView:80 - so the companion surface is added but unreachable, while Features/Coach remains the only wired graph at both refs. Replacing Coach with Companion is Saleh decision (section 20.1); nothing is renamed, merged or deleted.

## 7. Required changes and missing functionality

1. **Trace entry points** for `Features/Coach` vs `Core/AI/Companion` and report the reachable graph — required before any canon decision (§20.6).
2. **Fix or formally accept the offline grounding failure** (§8) — do not mark the feature green while it fails.
3. Verify H02 renders the **`grounded`** chip, the **`p.12 cite`** chip and the **disclaimer** in every answer state.
4. Verify H03's three levels actually **re-ask** and preserve the thread; a level that only re-labels existing text is a defect.
5. Verify H08 never switches engines silently: quota/entitlement (F13) and device capability both route here.
6. Verify H04's `Open in viewer` reaches F02 C10 with the quoted page (text-only material ⇒ text viewer, no PDF claim).

## 8. Recorded test failure (exact evidence — not fixed here)

| Item | Evidence |
|---|---|
| Suite | **Study companion engine (F15)** — 2 issues, 19.4 s, on PR **#168** (`c68c941`) |
| Test | `ios/StudyForge/StudyForgeTests/CompanionEngineTests.swift:45` — **"Offline mode quotes the material instead of calling a model"** |
| Expected | `:49` `answer.isOffline == true` · `:50` **`answer.isGrounded == true`** · `:51` **`answer.text.contains("rotation")`** |
| Actual | `CompanionAnswer(sentences: [], citations: [], droppedSentences: 0, engineTier: nil, isOffline: true)` — empty and ungrounded |
| Fixture | `:14` builds the source with `PageMarker.forPage(12)` + "A rotation restores…" — the material **does** contain the word |
| Source path | `CompanionEngine.ask(...)` at `:110`; **`:118` `guard !retrieved.isEmpty else { return .ungrounded(engineTier: nil, isOffline: answersOffline) }`**; extraction only at `:121`/`:143` |
| **Suspected cause** | **Retrieval returns nothing for the empty `scope: []` offline path**, so the engine short-circuits before composition. *Suspected, not confirmed* — confirm with a breakpoint/log before changing logic. |
| Acceptance | The test passes **and** an empty-scope offline ask still returns grounded text with a `p.12` citation; no production or test code is changed as part of this handover. |

## 9. Business rules and validation

| Rule | Value |
|---|---|
| Grounding | Answers are constructed from retrieved material sentences; **ungrounded sentences are dropped and counted** (`droppedSentences`) |
| Citation | Every answer carries at least one `PageMarker` (`p.N`); the chip opens H04 |
| Levels | Exactly three: `Exam-level`, `Standard`, `Like I'm 12` — a level change re-asks, it does not rewrite history |
| Engines | on-device (private, no network) vs cloud (explicit consent via H08); **never auto-switch** |
| Offline | Only saved answers/notes are available; the disclaimer stays visible |
| Quota | F13-owned; exhaustion routes to H08 (cloud option) or blocks cloud answers |
| Rating | H07 is optional, one rating per answer, editable |
| Rejected | **D29 Exam Boost** and **D30 Study-to-Unlock** are **rejected** — no boost/unlock code exists in any branch (verified: 0 hits) and none may be added |

## 10. Models, services and data flow

`Material` (F02) → `CompanionIndex` → `CompanionEngine.ask(question, scope, level, engine)` → retrieval → `CompanionGrounding` (sentence selection, `droppedSentences`) → `CompanionAnswer` (sentences, citations, engineTier, isOffline) → views (H02/H04) → optional `CompanionRatingSheet`. Study path and voice quiz read the same index. **No new AI service is introduced.**

## 11. Navigation and prototype interactions

Tab **Study** → `H01` → suggestion chip or composer → `H02` (answer streams) → cite chip → `H04` → `Open in viewer` → F02 C10 · level chip → `H03` → `H02` (re-asked) · long-press/overflow on an answer → `H07` · prototype hotspot on H02 → `H08` · `H08` → cloud engine (returns to H02) or offline mode (H01/H02 read-only banner) · `H05` study path → its steps · `H06` quiz-me voice (M3).

## 12. States

| Screen | Loading | Empty | Error | Success | Offline |
|---|---|---|---|---|---|
| H01 | index warm-up | no materials ⇒ `Add a material` CTA | index failure banner + retry | suggestions from real materials | read-only banner |
| H02 | streaming indicator | new thread ⇒ greeting + chips | `Couldn't reach the model` + retry, keeps the question | grounded answer + citations | saved answers only, disclaimer visible |
| H03 | n/a | n/a | re-ask failed ⇒ keep previous answer | new answer at the level | disabled |
| H04 | n/a | missing excerpt ⇒ hide quote | — | sheet | available if cached |
| H05 | path load | no path ⇒ generate CTA | retry | cards | cached path |
| H06 | mic permission prompt | n/a | permission denied explainer | transcript | unavailable |
| H07 | n/a | n/a | submit failed inline | thanks + dismiss | queued locally |
| H08 | n/a | n/a | this **is** the fallback | engine chosen | offline option is the only action |

## 13. English / Arabic, RTL, Dark / Light

Strings via `L10n` and the companion/`Coach` tables; the frames are **English**, so Arabic must be authored. RTL: bubbles mirror (user leading in RTL), the citation chip follows the sentence end, the level control order mirrors, and `p.N` numerals stay Western. Dark is the default frame; light frames are **archived reference** only. Material text is **F02 text-only** — the viewer opens text at a page offset, never a PDF rendering.

## 14. Accessibility, VoiceOver, Dynamic Type

- Answers announce as one block plus `cited page 12`; the citation chip is a separate focusable element.
- The level control exposes `selected`; changing it announces the new level before the answer streams.
- H08 exposes both choices with their sublabels; the `Recommended` badge is **not** the only cue.
- AX5: bubbles grow and wrap, the composer stays reachable above the keyboard, chips reflow to multiple rows.
- Contrast: 11 pt chips and the 12 pt disclaimer must meet 4.5:1 in both appearances.

## 15. Feature-Based MVVM target architecture

`Core/AI/Companion/` holds services (engine, grounding, index) and `Companion*` views; the **target** is one view model per screen (`CompanionHomeViewModel`, `CompanionChatViewModel`, …) injected via `AppContainer`. **No physical restructure is authorised** — add view models alongside the existing views, and never let a view call the engine directly.

## 16. Tests

**Existing:** `CompanionEngineTests` (including the failing offline case, §8) plus companion suites; F15's 2 issues are the only red in #168.
**Required additions:** empty-scope retrieval returns grounded text; `droppedSentences` accounting; level change re-asks (asserts a new request); no auto-switch between engines; H08 routing on quota exhaustion; rating persistence.

## 17. Acceptance criteria (per screen)

| Screen | Pass criteria |
|---|---|
| H01 | Grounded context line, suggestion chips, composer and the design-system tab bar render; the app has **one** reachable home (§20 canon decision) |
| H02 | Grounded answer with citation chip + disclaimer; streaming completes; retry keeps the question |
| H03 | Three levels; switching re-asks; thread preserved |
| H04 | Page, file, excerpt, `Relevance · confidence`, Open in viewer, Done |
| H05 | Ordered path cards with completion state (M3 verifies) |
| H06 | Mic gate, listening, spoken question, transcript (M3 verifies) |
| H07 | Rating submits once and is reflected on the answer |
| H08 | Two explicit choices; no silent switch; offline choice degrades read-only |
| Engine | **`CompanionEngineTests` fully green** — including the offline grounding case |

## 18. Pass / fail demonstration

**Pass:** H01 → "Explain AVL rotations simply" → H02 grounded answer with `p.12 cite` → chip → H04 → Open in viewer → F02 C10 at page 12 → back → switch to `Like I'm 12` → H02 re-answered → rate it in H07.
**Fail:** network off → saved content only, disclaimer visible; on-device AI unavailable (simulator) → H08 with both options; quota exhausted (F13) → H08 / blocked cloud, never a silent downgrade; **run `CompanionEngineTests` → must be green (currently red, §8)**.

## 19. Cross-feature dependencies

**F02** material text + viewer · **F13** quota/entitlement and the on-device/cloud choice · **F03** shares `PageMarker` grounding · **F05** shares quiz models for quiz-me · **F08/F09/F10** provide saved content · **F07** may consume companion activity.

## 20. Pending owner decisions

1. **`Features/Coach` vs `Core/AI/Companion`** — which is canonical (needs call-site evidence first).
2. **F15 M2/M3 implementation boundary** — no approved file-level split exists; H05/H06 design authorship is M3's.
3. **Offline grounding failure** — fix before handover, or accept as a known defect.
4. PR #168 base branch / de-stacking (shared with F03 and F05).
5. Arabic copy ownership for the companion strings.

## 21. Ten-step Cline implementation protocol

1. Verify repo/branch/tree; record HEAD.
2. Read this file, doc 19 §1–§5, and `docs/design/f15/`.
3. Audit `Core/AI/Companion` **and** `Features/Coach`; trace entry points and report the reachable graph.
4. Present a plan (canon proposal + gap list + offline-failure plan); **wait for approval**.
5. Implement only approved gaps; delete nothing.
6. Run build + companion tests; record the full output, failures included.
7. Report per-screen status, diff, test output, dark/light EN/AR screenshots.
8. **Wait** for approval before any local commit.
9. One file per commit, scoped to F15.
10. **Wait** for separate approval before push/PR. Never push to `develop` or `main`; Saleh merges.

## 22. Feature starter prompt (self-contained)

> You are implementing **F15 AI Study Companion** in `IntelligentLearningPlatform` (SwiftUI, feature-based MVVM), **shared between M2 Mohammed and M3 Tasbeeh** — H05/H06 are M3's design authorship. Read `docs/handover/F15-AI-COMPANION.md` fully, `docs/19-FEATURE-MVVM-HANDOVER.md` §1–§5, and `docs/design/f15/`. Companion code already exists in `Core/AI/Companion` (25 files) and there are develop-era duplicates in `Features/Coach` (7 files): **trace the navigation entry points and report which surface is reachable before proposing anything**; delete or rename nothing. `CompanionEngineTests` currently fails on the offline grounding case (file/line/expected/actual in §8) — treat empty-scope retrieval as a **suspected** cause, confirm it, then fix or escalate; never weaken the test. Keep citations, the disclaimer and the three levels; route quota and engine unavailability to H08 with two explicit choices and no silent switch. **D29 Exam Boost and D30 Study-to-Unlock are rejected and must not be added.** Present a plan, get approval, implement only approved gaps, run build + tests, then report diff, test output, per-screen status and dark, light, Arabic RTL, VoiceOver and AX5 evidence where runtime access permits — mark anything unavailable as **NOT RUN**. Never commit, push or open a PR without separate approvals, and never push to `develop` or `main`.

## 23. Screen detail — H03, H05, H06, H07 (inspected, dark)

**H03 Explain Level** — `Same answer, any depth` (22), a four-item control **`Like I'm 12` / `Standard` / `Exam` / `Arabic`** (13) — note **Arabic is a level chip here, not only an app locale** — then the easy version body (15), a labelled `Exam-level version` (13) block with its own text (13) and a `p.12 cite` chip (11). Reference: [dark](../design/f15/H03_coach-explain-level_dark_85-1015.png) · [light, reference-only](../design/f15/H03_coach-explain-level_light-archived_1-2112.png). Acceptance: all four chips exist; switching re-asks with the same question; citations survive the level change.

**H05 Study Path — Recommended (M3's design)** — `Your study path` (28), `Built from your weak topics` (13), then numbered steps with a type, a title and a duration: **1** `Read: Balancing` `8 min` · **2** `Flashcards: Trees` `6 min` · **3** `Quiz: Balancing` `10 min` · **4** `Review mistakes` `5 min`; footer `Add all to plan` with `Total ≈ 29 min`. Reference: [dark](../design/f15/H05_coach-study-path_dark_85-1053.png) · [light, reference-only](../design/f15/H05_coach-study-path_light-archived_1-2144.png). **Design authorship is M3's** — do not redesign; the total is the sum of the step durations (8+6+10+5 = 29), so it must be computed, not hard-coded.

**H06 Quiz Me Voice (M3's design)** — `Voice quiz` (28), `Hands-free revision` (13), a large mic glyph (30), state `Listening…` (22), the spoken question in quotes (15), the hint `Say repeat, next or stop` (12) and `Stop` (17). Reference: [dark](../design/f15/H06_coach-quizme-voice_dark_85-1094.png). Acceptance: listen/stop states are user-visible; the three voice commands are honoured; the mic never listens without a visible state.

**H07 Rate Response** — `Rate this answer` (22), `Your rating helps improve futu…` (12), `How helpful was it?` (12) with a rating control showing **`3 of 5`** (15), `What went wrong?` (12) with reason chips `Wrong` / `Too long` / `Off-topic` / `No source` (15), `Comment (optional)` (12) with a seeded example, then `Submit feedback` (15) and `Cancel` (15). Reference: [dark](../design/f15/H07_coach-rate-response_dark_815-67.png). Acceptance: a rating is required, reasons are optional and multi-select, the comment is optional, and one answer accepts one rating.

## 24. M3's verified scope and the shared interfaces (added 2026)

> **Scope of this addition:** it records **only** M3's portion and the interfaces that cross the boundary. It does **not** re-specify M2's screens, does **not** alter §1–§23, and does **not** create an M2/M3 file-level split — **none is approved** (§20.2).

### 24.1 What M3 actually has, verified against the base tree

| Item | Evidence | Status |
|---|---|---|
| **H05** `DARK_77_Coach_StudyPath_Recommended_Tasbeeh_202305409` `85:1053` | `Features/Coach/StudyPathView.swift`, `StudyPathViewModel.swift` — `totalMinutes:35` **sums the steps** (8+6+10+5 = 29, not hard-coded, as §23 requires) and `addAllToPlan():87` exists | **IMPLEMENTED — VERIFICATION REQUIRED** |
| **H06** `DARK_78_Coach_QuizMe_Voice_Tasbeeh_202305409` `85:1094` | **no equivalent view on the base tree.** `CompanionVoiceQuizView` exists only in the unmerged `Core/AI/Companion` stack | **BLOCKED — DECISION (J-15)** |
| Prototype | neither M3 frame has **inbound navigation on any page**; `DARK_73_Coach_Home` links only to `DARK_74` | reachable **directly**, not by flow |

### 24.2 The three interfaces M3 holds — agreements, not contracts

| # | Interface | M3's position |
|---|---|---|
| **1** | **H05 → F06 planner.** `addAllToPlan()` writes into `StudyPlanStore`. The Figma reaction `85:1053` → `DARK_65` (`85:2175`) shows the intended destination. | M3 owns both sides; the write is already coded. **The contract M5's `T-…` items depend on** is `StudyPlanInput`, not a new one. |
| **2** | **Quota.** `AICostGovernor` / `AIConfiguration.effectiveQuota(planLimit:)` is F13's. M5's **I-1** asks which plan value it receives. | **Answer it explicitly** — it is the read-only boundary M2's fallback routing (H08) and F12's config screen both consume. |
| **3** | **Entitlement.** M5's **I-2** — the read-only boundary a tester may observe. | F13 owns the write; **nobody else writes an entitlement.** |

### 24.3 What remains forbidden here

**`D29` Exam Boost and `D30` Study-to-Unlock are REJECTED** (§9) — confirmed still rejected against `docs/17` §8. No boost or unlock code exists in any branch and none may be added.
**No M2/M3 file-level split is approved** (§20.2) — M3 does not edit `Core/AI/`, `Core/Coach/`, `Features/Coach/{CoachHome,CoachChat,CitationSheet}*`, and M2 does not edit `StudyPath*`. A `Citation` or `StudyPath` contract change is raised **before code**.
**A change to H05's computed total formula is an interface change** and is raised with M2 first.




