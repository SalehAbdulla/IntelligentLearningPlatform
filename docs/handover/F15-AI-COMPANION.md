# F15 — AI Study Companion

> **Owners:** **M2 Mohammed + M3 Tasbeeh (shared)** — no file-level split is approved; see §19 · **Primary tester:** M4 Shahad
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (H01–H08) · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2, §7
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only, exported to [`docs/design/f15/`](../design/f15/). Frames **77 and 78 are authored by M3 Tasbeeh** and remain hers.
> **Status:** 🟡 Handover Prepared — frame layer content inspected; **one functional failure recorded (§8)**; runtime visual verification pending.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §25.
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

## 25. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F15`. Specifications: `docs/design/specifications/f15/`.

### 25.1 Verified references (8)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| H03 | `85:1015` | `DARK_75_Coach_ExplainLevel_Toggle_Mohammed_202401702` | `H03_coach-explain-level_dark_85-1015.png` | `4f5caeb0fad8` | `DARK-75-Coach-ExplainLevel-Toggle-Mohammed-202401702__85-1015.json` | canonical | unchanged | — |
| H04 | `85:1037` | `DARK_76_Coach_Citation_SourceSheet_Mohammed_202401702` | `H04_coach-citation-source-sheet_dark_85-1037.png` | `783aff5bd636` | `DARK-76-Coach-Citation-SourceSheet-Mohammed-202401702__85-1037.json` | canonical | unchanged | — |
| H05 | `85:1053` | `DARK_77_Coach_StudyPath_Recommended_Tasbeeh_202305409` | `H05_coach-study-path_dark_85-1053.png` | `2638f8d69562` | `DARK-77-Coach-StudyPath-Recommended-Tasbeeh-202305409__85-1053.json` | canonical | unchanged | — |
| H06 | `85:1094` | `DARK_78_Coach_QuizMe_Voice_Tasbeeh_202305409` | `H06_coach-quizme-voice_dark_85-1094.png` | `12b03280d158` | `DARK-78-Coach-QuizMe-Voice-Tasbeeh-202305409__85-1094.json` | canonical | **changed** | — |
| H01 | `85:2336` | `DARK_73_Coach_Home_Mohammed_202401702` | `H01_coach-home_dark_85-2336.png` | `f84894f2b66a` | `DARK-73-Coach-Home-Mohammed-202401702__85-2336.json` | canonical | unchanged | — |
| H02 | `85:2365` | `DARK_74_Coach_Chat_Conversation_Mohammed_202401702` | `H02_coach-chat_dark_85-2365.png` | `32d4251f2d72` | `DARK-74-Coach-Chat-Conversation-Mohammed-202401702__85-2365.json` | canonical | unchanged | — |
| H07 | `815:67` | `DARK_79_Coach_RateResponse_Mohammed_202401702` | `H07_coach-rate-response_dark_815-67.png` | `6ffa434e4517` | `DARK-79-Coach-RateResponse-Mohammed-202401702__815-67.json` | canonical | unchanged | — |
| H08 | `815:111` | `DARK_80_Coach_OnDeviceUnavailable_Fallback_Mohammed_202401702` | `H08_coach-ondevice-unavailable_dark_815-111.png` | `bccf7d951f68` | `DARK-80-Coach-OnDeviceUnavailable-Fallback-Mohammed-202401702__815-111.json` | canonical | unchanged | — |

All 8 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 25.2 What changed against the previous design

No new references, but **one frame changed visually**: `H06` (`85:1094`, quiz-me voice) differs from the published export in a single 59 × 59 region that the specification identifies as the `🎤` emoji text node `85:1105`. It is a glyph-rendering difference, not a layout change, and the refreshed PNG was **not published** (excluded pending separate approval). The other 7 frames are byte-identical.

Visually changed: `H06` (85:1094) — see §25.4.

### 25.3 Task continuation (no new task ids)

This handover records its tasks as table rows without stable ids. They are **unchanged**: this sync adds no task,
subtask or part, and renumbers nothing. Where §25.5 adds a state, extend the existing row that owns the
screen named in the group label.

### 25.4 Implementation guidance (SwiftUI)

- Do not change the voice screen for this difference. If the emoji is replaced at all, do it as a copy/system-image change, not a layout change.
- **Preserve:** H01–H08 behaviour; the three explanation levels, citations and the on-device fallback.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 25.5 States, navigation and validation

- **H06 · quiz-me voice (emoji-only difference)** — No state change: the same voice UI with a different emoji rendering in the mic badge.

### 25.6 Acceptance scenarios for the newly published frames

| # | Pass | Fail |
|---|---|---|
| 1 | The voice screen matches the published reference; the mic badge is legible at AX5. | A layout change is inferred from the emoji difference, or the badge is replaced with a custom image. |


### 25.7 Unresolved and flagged

- The F15 H06 PNG refresh awaits separate approval (optional commit G15b).
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

---

## 26. Decision Package 04 — one shared feature, grounded paths, privacy-aware routing

> **Approval status.** **PRELIMINARILY APPROVED by Tasbeeh.** Not team-approved, **not implemented**, **not
> tested**. It adds to §9/§17/§20/§24 and overrides none of them. **No engine is chosen, removed, merged or
> rewritten** by this section.
>
> **Status column.** `DIRECTION` · `PENDING POLICY` (behaviour agreed, rule value unknown) ·
> `CONFLICTING` (two applied records disagree) · `OPEN` (no decision exists).

### 26.1 One feature, two existing halves, no unilateral merge

| ID | Rule | Status |
|---|---|---|
| **P04-S1** | **F15 is one shared feature.** Both the **Coach** and **Companion** implementations exist and **both historical contributions are preserved**. | DIRECTION |
| **P04-S2** | **Do not choose, remove, merge or rewrite an engine or a shared file without an approved architecture decision.** The duplication is recorded as `CONFLICTING` in §20 and doc 20 §6 — it is *not* resolved here. | **CONFLICTING** |
| **P04-S3** | Ownership split: **Mohammed (M2) primarily owns H01–H04 and H07–H08**; **Tasbeeh (M3) primarily owns H05–H06**. | DIRECTION |
| **P04-S4** | **Shared contracts require coordination between both developers** — neither may change an interface the other consumes without agreement (see §24.2). | DIRECTION |

### 26.2 Adaptive Study Path (H05 is M3's design — do not redesign)

| ID | Rule | Status |
|---|---|---|
| **P04-P1** | The path is built from **authorized learning evidence** plus **F07 metrics** — never from inference about topics the student has not been assessed on. | DIRECTION |
| **P04-P2** | **Missing assessment is not proof of weakness.** An unassessed topic may be *suggested as new material*, never labelled weak. | DIRECTION |
| **P04-P3** | Use **local-first planning** where supported. | DIRECTION |
| **P04-P4** | **Path duration is calculated from the actual planned activities** (the sum of their own durations) — the §23 evidence shows 8+6+10+5 = 29 min, so the total **must be computed, not hard-coded**. | DIRECTION |
| **P04-P5** | **"Add all to plan" routes through F06**: validation → preview → confirmation → de-duplication → historical protection. It never writes sessions directly. | DIRECTION · contract C-08 |

### 26.3 Guided Voice Quiz (H06 is M3's surface)

| ID | Rule | Status |
|---|---|---|
| **P04-V1** | **A text fallback must exist** for every voice step — the quiz is usable with the microphone unavailable or refused. | DIRECTION |
| **P04-V2** | **Microphone permission is explicit** and requested in context; the mic never listens without a visible state. | DIRECTION |
| **P04-V3** | The **transcription is editable** before it is used. | DIRECTION |
| **P04-V4** | **Confirmation is required before evaluation** — the transcript, not the audio, is what gets answered. | DIRECTION |
| **P04-V5** | **A speech-recognition failure is never graded as an incorrect answer.** It is a retry state with the text fallback offered. | DIRECTION |
| **P04-V6** | **Reuse the existing contracts**: F05 for evaluation, F07 for progress, F06 for study time — **without duplicate accounting** (one answer scores once, one minute is counted once). | DIRECTION · contracts C-05, C-06 |

### 26.4 Grounding and source scope

| ID | Rule | Status |
|---|---|---|
| **P04-G1** | Answers are grounded in **authorized sources only** — the student's own material in the current scope. | DIRECTION |
| **P04-G2** | **Distinguish three states:** *all materials*, *selected materials*, and an **empty selection**. An empty selection is a state, not a silent widening to everything. | DIRECTION |
| **P04-G3** | **Never silently widen the source scope**, and **never invent a citation**. A claim without a supporting chunk is dropped (§10's `droppedSentences` is the mechanism). | DIRECTION |
| **P04-G4** | **No cloud fallback may fabricate evidence when no authorized source exists** — the correct answer is "no source found", not a plausible paragraph. | DIRECTION |
| **P04-G5** | Because D24 means **no original file survives import**, a citation resolves to a **text excerpt and page marker** — never to "open the PDF". | DIRECTION · contract C-03 |

### 26.5 Privacy-aware routing — the three modes

| ID | Rule | Status |
|---|---|---|
| **P04-R1** | Routing is **privacy-aware**: the tier is chosen with the student's privacy setting, not only on availability. | DIRECTION |
| **P04-R2** | The three modes are **`On-device Only` · `Ask Before Using Cloud` · `Allow Cloud Fallback`**. | DIRECTION |
| **P04-R3** | **The default mode is not confirmed** and must not be assumed — it is `OPEN` in doc 20 §7 and §9. | **OPEN** |
| **P04-R4** | **Never automatically upload raw materials or raw audio.** Only what the mode permits leaves the device, and the UI states which tier answered. | DIRECTION |
| **P04-R5** | No silent tier switch: if on-device cannot answer, the student is told and chooses. | DIRECTION |

### 26.6 The shared allowance (owned by F13, consumed here)

| ID | Rule | Status |
|---|---|---|
| **P04-A1** | **Reuse the shared F13 allowance** — `AICostGovernor` + `AIRouter`. No private counter, no second refusal message. | DIRECTION · contract C-09 |
| **P04-A2** | **A local (on-device) generation costs no allowance.** A cache hit costs no allowance. A cancelled cloud generation releases its reservation. | DIRECTION |
| **P04-A3** | Cloud **processing** is not cloud **synchronization** — D24 governs data residence, and neither may be described as the other. | DIRECTION |

### 26.7 Feedback — optional, never automatic

| ID | Rule | Status |
|---|---|---|
| **P04-F1** | Feedback is **optional** on every answer. | DIRECTION |
| **P04-F2** | Feedback **must not automatically attach private conversation content**; what is attached is chosen. | DIRECTION |
| **P04-F3** | Feedback **does not automatically change prompts**. Any prompt change is a deliberate, reviewed act. | DIRECTION |

### 26.8 "Delete AI Data" — an explicit scope

| ID | Rule | Status |
|---|---|---|
| **P04-D1** | Deletion has an **explicit, stated scope**, shown before it runs. | DIRECTION |
| **P04-D2** | It **must not delete unrelated learning records** (plans, cards, attempts, progress, materials' text). | DIRECTION |
| **P04-D3** | It **must not reset the allowance** and must not restore usage. | DIRECTION |
| **P04-D4** | **A late cloud response must not resurrect deleted content** — a deleted thread stays deleted when a response lands after deletion. | DIRECTION |
| **P04-D5** | **`D24` is preserved**: derived data may live in Firestore; raw materials never become a cloud copy. | DIRECTION |

### 26.9 Acceptance criteria — pass / fail

| # | **Pass** | **Fail** |
|---|---|---|
| P1 | Path duration equals the sum of its steps and changes when a step changes | A fixed total is displayed regardless of steps |
| P2 | "Add all to plan" opens F06's preview and writes nothing on cancel | Sessions appear without confirmation, or duplicates are created |
| P3 | An unassessed topic is offered as new material, never as "weak" | A missing attempt ranks a topic as the weakest |
| P4 | With the mic denied, the voice quiz works through the text fallback | The quiz is unusable, or the failure is scored wrong |
| P5 | The transcript is editable and confirmed before evaluation | Audio is answered automatically |
| P6 | An empty material selection says so | Answers silently draw on every material |
| P7 | A claim with no chunk is dropped; a citation never points at a non-existent source | A citation is invented or a deleted material is cited |
| P8 | `On-device Only` never reaches a network path and says so when it cannot answer | A cloud call happens anyway |
| P9 | A local answer costs no allowance | Local answers consume the daily allowance |
| P10 | Deleting AI data removes the stated scope only, and a late response does not recreate it | Deletion clears progress or resurrects content |
| P11 | Feedback stays optional and prompt behaviour is unchanged by it | Feedback is attached automatically or alters prompts |

### 26.10 Still pending — no engine and no policy may be inferred

| Pending | Blocks |
|---|---|
| **Engine/architecture decision** for the Coach ⇄ Companion duplication | P04-S2, any shared-file edit |
| **Default privacy mode** | P04-R3 |
| Provider **retention**, **deletion capability**, **storage policy** | P04-D1, P04-D5 |
| **Shared-file architecture** between the two halves | P04-S4 |
| `F15-D2` / `F15-D4` copy and fallback behaviour | §20, doc 20 §6 |

**Existing implementation to reuse:** §10 records the pipeline
`Material (F02) → CompanionIndex → CompanionEngine.ask(question, scope, level, engine) → retrieval → CompanionGrounding → CompanionAnswer → H02/H04 → optional CompanionRatingSheet`,
and that **study path and voice quiz read the same index**. **No new AI service is introduced**; no second
index, no second grounding layer.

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
4. **Existing implementation and history.** **19 files indexed** · **0 self-declared markers inside those rows**, plus **2 F15-tagged markers that live in files indexed under F11** (`AITier.swift:114`, `PromptTemplates.swift:22`) · **19 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`, and the four files it listed as "unfinished today" (`CoachChatView`, `CoachChatViewModel`, `CoachHomeView`, `CoachHomeViewModel`) **contain no marker** — they are `NOT ANALYSED`, which is a statement about the audit, not about completeness. `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 8 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 8 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `H01` | `85:2336` | canonical / unclassified | PENDING_REVIEW | `H01_coach-home_dark_85-2336.png` | `DARK-73-Coach-Home-Mohammed-202401702__85-2336.json` |
| `H02` | `85:2365` | canonical / unclassified | PENDING_REVIEW | `H02_coach-chat_dark_85-2365.png` | `DARK-74-Coach-Chat-Conversation-Mohammed-202401702__85-2365.json` |
| `H03` | `85:1015` | canonical / unclassified | PENDING_REVIEW | `H03_coach-explain-level_dark_85-1015.png` | `DARK-75-Coach-ExplainLevel-Toggle-Mohammed-202401702__85-1015.json` |
| `H04` | `85:1037` | canonical / unclassified | PENDING_REVIEW | `H04_coach-citation-source-sheet_dark_85-1037.png` | `DARK-76-Coach-Citation-SourceSheet-Mohammed-202401702__85-1037.json` |
| `H05` | `85:1053` | canonical / unclassified | PENDING_REVIEW | `H05_coach-study-path_dark_85-1053.png` | `DARK-77-Coach-StudyPath-Recommended-Tasbeeh-202305409__85-1053.json` |
| `H06` | `85:1094` | canonical / unclassified | PENDING_REVIEW | `H06_coach-quizme-voice_dark_85-1094.png` | `DARK-78-Coach-QuizMe-Voice-Tasbeeh-202305409__85-1094.json` |
| `H07` | `815:67` | canonical / unclassified | PENDING_REVIEW | `H07_coach-rate-response_dark_815-67.png` | `DARK-79-Coach-RateResponse-Mohammed-202401702__815-67.json` |
| `H08` | `815:111` | canonical / unclassified | PENDING_REVIEW | `H08_coach-ondevice-unavailable_dark_815-111.png` | `DARK-80-Coach-OnDeviceUnavailable-Fallback-Mohammed-202401702__815-111.json` |

7. **PNG and JSON specifications.** Every `darkPng` and `specification` above exists, and its SHA-256 is recorded in
   the manifest and re-verified after this edit (0 missing, 0 mismatched).
8. **Business rules.** §5 stands unchanged. The reconciled frames add *presentation* of states already governed by
   those rules; no new rule is inferred from a picture.
9. **Validation and authorization.** Unchanged. Where a state exists only in a supplementary frame, authority still
   comes from the rule and the server, never from the mock.
10. **Cross-feature dependencies.** `docs/21-CROSS-FEATURE-CONTRACTS.md` `C-01…C-13`; screen-id collisions
    (`C09`) mean a screen id is only meaningful together with its feature id.
11. **Required implementation changes.** Reuse the files below — **do not recreate working code**. A file is **never** classed from the absence of a marker (`docs/SWIFT-FILE-MAPPING.md` revision 2). The real work queue is: the **two F15-tagged markers** (`AITier.swift:114` tier engine, `PromptTemplates.swift:22` prompt store), the **recorded offline-grounding failure** (§8), the **§24.1 H06 gap** (no equivalent view in the baseline) and the **§7** items — every other indexed file is `NOT ANALYSED`, i.e. its requirement comparison is still owed by the owner.

    **No file in `Features/Coach` is "unfinished work" on the strength of a marker.** All seven are `NOT ANALYSED`; `CoachChatView` (5 funcs), `CoachChatViewModel` (9), `CoachHomeView` (2) and `CoachHomeViewModel` (3) must be read against H01/H02 and §9 before any verdict is recorded.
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

### 15.1 H06 live verification gap (recorded 2026-11-29)

`H06` — node **`85:1094`** (`DARK_78_Coach_QuizMe_Voice_Tasbeeh_202305409`) — is **not independently live-verified**:
the read failed (`Invalid fileKey argument`, RPC `-32602`). A local SHA-256 recomputed from the existing PNG repaired
manifest arithmetic; it is **not** live Figma evidence. The reference stays published and `PENDING_REVIEW`;
**no visual parity is claimed.**

## §19 Package 4 readiness (2026-11-29)

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F15**: **8** reference entries (**8** canonical, **0** design-only), **8** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **19** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **2** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **Two F15-tagged markers** exist (`AITier.swift:114`, `PromptTemplates.swift:22`) and one **recorded failing test** stands (§8); the absence of a marker would still not have meant completeness. Owner and pending decisions are in the readiness document §1 and §4.

## 27. Requirement-level verification — what exists, what is independent, what is blocked (2026-11-30)

**Authorship, preserved:** `Features/Coach` (7 files) and `Core/Coach` (12) plus `Core/AI` predate this register and are
**M1's**. `Core/AI/Companion` (25 files) is **PR-only** and **not in this tree**. M3's F15 artefacts are the **H05/H06
designs** (`LF_77`/`LF_78`). Nothing here transfers authorship, and the M2/M3 file split remains **unapproved** (§20.2).
**Runtime `NOT RUN`.**

### The engine duplication, stated precisely
- **In this tree:** `Core/Coach/CoachService.swift` — grounding is **enforced**, with the stated contract *"an answer with
  no supporting chunk is dropped"* / *"answered but cites nothing we supplied → the answer is discarded and the refusal is
  shown"*; citations are built from `generated.value.citedChunkIds` (`:138–141`).
  `Core/Coach/LocalRetrievalService.swift` — `index(materialID:chunks:)` (`:42`), `retrieve(query:scope:topK:)` (`:55`),
  cosine ranking (`:77`), and **`scope.isEmpty` means "search everything"** (`:59–61`).
- **Not in this tree:** `Core/AI/Companion/CompanionEngine.swift`, i.e. **the type the recorded failing test targets**.
  **Therefore the §8 failure cannot be reproduced or fixed in this working tree** — it belongs to PR #168's files. The
  correct statement is: *a recorded red test exists on a branch that is not checked out here; the baseline's `CoachService`
  is a different implementation.*
- **Suspected-cause note, now anchored:** `LocalRetrievalService.retrieve` treats an empty `scope` as *"all"*, so an
  empty-scope call is **not** naturally empty. §8's suspicion ("retrieval returns nothing for the empty `scope: []`
  offline path") therefore **does not transfer** to this implementation — confirm in `CompanionEngine`, not here.

### Independent work that may proceed **now** (no engine decision needed)
1. **`AITier.swift:114` — the tier engine.** Owned **M2**, behind the existing `AIProvider` seam; the marker's own *Done
   when* is a real availability decision replacing the current placeholder. It does not touch `Features/Coach` or
   `Core/Coach`, so it is **not gated** by `P04-S2`.
2. **`PromptTemplates.swift:22` — a `PromptTemplateStore` protocol + Firestore-backed store** (D14). Same reasoning.
3. **H05's computed total.** `StudyPathView`/`StudyPathViewModel` already **sum the steps** (the §23 evidence is
   8+6+10+5 = 29, and `P04-P4` requires computed, not hard-coded). Verify only; **do not** change the formula (it is an
   interface change — §24.3).
4. **`LocalCoachPlanner.studyPath(for:weakTopics:)`** (`:101`) with `minutesAvailable` (default 45) and per-topic
   `estimatedMinutes` — verify `P04-P1/P2` (no weakness inferred from absent assessment) against
   `ProgressCalculator.topicMastery`'s skip-unanswered behaviour (F07 §15).

### Blocked — do not start
| Item | Blocked by |
|---|---|
| H06 voice quiz UI (`CompanionVoiceQuizView` is PR-only; **no baseline view**) | `F15` engine decision + `J-15`; the design `85:1094` is also **not live-verified** (§15.1) |
| Choosing Coach vs Companion as canonical | `P04-S2` **CONFLICTING** — needs an architecture decision (M1) |
| An M2/M3 file-level split | §20.2 — **no approved split exists** |
| Default privacy mode (`P04-R3`) | `U4` **OPEN** |
| Any quota copy or numeric allowance | `U3` **OPEN** |
| Cloud fallback behaviour that "fabricates evidence" | forbidden outright: `P04-G4` — the correct answer is *"no source found"* |

### Per-screen status against the eight H frames
| Screen | Status | Evidence |
|---|---|---|
| `H01` home | **IMPLEMENTED-UNVERIFIED** (baseline `CoachHomeView`) — the *Companion* home is PR-only | §6 reachability: `SignedInHomeView → CoachHomeView` |
| `H02` chat | **IMPLEMENTED-UNVERIFIED** (`CoachChatView` 5 funcs, `CoachChatViewModel` 9) | citation + disclaimer obligations from §3 |
| `H03` explain level | **IMPLEMENTED-UNVERIFIED** (level chips in the chat surface) | §23 requires **four** chips on the frame (`Like I'm 12`/`Standard`/`Exam`/`Arabic`) vs §3's **three** — **a recorded inconsistency; resolve by re-exporting, do not guess** |
| `H04` citation sheet | **IMPLEMENTED-UNVERIFIED** (`CitationSheetView`) | `Open in viewer` → F02 `C10`, which is **itself blocked** (`F02-DC1`) |
| `H05` study path | **IMPLEMENTED-UNVERIFIED** (M3's design, M1's code) | computed total verified by reading |
| `H06` voice quiz | **MISSING** in baseline | view exists only on the PR branch |
| `H07` rate response | **PARTIAL** — model types exist (`AnswerFeedback`, `FeedbackReason`); no sheet in the baseline | `P04-F1/F2/F3`: optional, nothing auto-attached |
| `H08` on-device unavailable | **PARTIAL** — `CoachUnavailableView` exists inside `CoachChatView.swift` | two explicit choices + no silent switch (`P04-R5`) |

**Allowance, reused and never duplicated:** `P04-A1` — one governor (`AICostGovernor`), one refusal message. A local
answer costs nothing (verified: `record` ignores `.onDevice`). **Read F13 §15** before changing quota behaviour: the
shared seam has no reservation step, and that is a cross-feature change.

**Design parity that must not be overstated:** `H06 85:1094` is `PENDING_REVIEW` and **not live-verified** (§15.1: the
read failed with `Invalid fileKey argument`, RPC `-32602`). No visual-parity claim may be made for it.

**Not inspected:** `CoachChatViewModel`/`CoachHomeViewModel` bodies, `Core/Coach/{CoachStore,FileCoachStore,
InMemoryCoachStore,TextChunk,Embedding}` beyond their protocols — `NOT ANALYSED`.
