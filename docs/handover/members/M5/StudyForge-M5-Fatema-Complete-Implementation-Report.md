# StudyForge · M5 Fatema — Complete Implementation Report

> **Prepared for M5 Fatema Ghareeb (`202304804`)** to be handed to her own Cline agent on her own machine. It consolidates the four feature handovers; it does **not** replace them and is **not** a second source of requirements.
> **Published snapshot:** `IntelligentLearningPlatform` · branch `feat/ios-native-polish` · HEAD **`bff775900637e96865f81acb5a1467b263131aaf`** (local and `origin` agree) · author `Tasbeeh Saeed <202305409@student.polytechnic.bh>`.
> **Contents:** §0 map · §1–6 foundation · §7 the 31 screens + 3 supplementary · §8 historical reuse · §9–12 the four features · §13 dependencies · §14 the 13 open decisions · §15 security register · §16 implementation waves · §17 testing · §18 execution guide · §19 start here.
> **Scope:** **31 canonical screens · 3 supplementary screens · 61 PNG references · 53 task IDs · 13 decisions · 21 security requirements (F04 2 · F12 8 · F16 7 · F17 4).** Task **status** totals: **A 3 · B 13 · C 16 · D 16 · I 5 = 53**; **readiness** totals: ready-for-implementation 15 · ready-for-verification 4 · partially actionable 11 · awaiting integration approval 17 · awaiting a product decision 4 · awaiting an interface agreement 1 · **closed 1** · awaiting another member's implementation **0**. All runtime verification is **NOT RUN**.
> **Fatema's published work:** `origin/feat/F17-recall-space` @ **`0fe41b9`** — **25 commits, 23 files, +4,458 / −25**, **not integrated**. This document is **Tasbeeh Saeed's** documentation contribution (`202305409@student.polytechnic.bh`), not Fatema's.

## 0. Report map and build status

| # | Section | Status |
|---|---|---|
| 0 | Report map and build status | ✅ |
| 1 | Executive summary, purpose, evidence vocabulary | ✅ |
| 2 | Repository, snapshot and branch instructions | ✅ |
| 3 | Ownership, testing duties and gates | ✅ |
| 4 | Documentation index and authority order | ✅ |
| 5 | Architecture rules this work must obey | ✅ |
| 6 | Measured baseline and scope boundaries | ✅ |
| 7 | The 31 canonical screens and 2 supplementary screens | ✅ |
| 8 | Historical reuse register (four sources) | ✅ |
| 9 | F04 — Flashcards & Spaced Repetition | ✅ |
| 10 | F12 — Admin Content Management | ✅ |
| 11 | F16 — Admin-Moderated Group Chat | ✅ |
| 12 | F17 — Active Recall Space | ✅ |
| 13 | Cross-feature dependency matrix | ✅ |
| 14 | Consolidated decision register (12 open) | ✅ |
| 15 | Consolidated security register | ✅ |
| 16 | Implementation waves 0–5 | ✅ |
| 17 | Testing and demonstration matrix | ✅ |
| 18 | Execution guide (Windows / macOS) | ✅ |
| 19 | Final handover — start here | ✅ |

## 1. Executive summary and evidence vocabulary

### 1.1 What this report is

A single implementation report for **M5's four features** — F04 Flashcards, F12 Admin, F16 Moderation, F17 Recall — assembled from the documentation already reviewed and committed, plus facts re-verified against `bff7759` on 2026-11-25. It is written so a Cline agent can execute it **without the earlier conversation and without Figma**.

### 1.2 What it deliberately is not

- **Not a new audit.** The frame audit and the exports are done; this report indexes them.
- **Not an implementation.** No Swift file is created or edited by it.
- **Not an ownership change.** Every historical author is preserved: **M2 Mohammed** (F04 frames + PR #169 code), **M4 Shahad** (F12 frames + `Core/Admin` + `Features/Admin`), **M1 Saleh** (F16 frames), **M3 Tasbeeh** (F17 frames), **M5 Fatema** (`Core/Recall`, `Core/Groups/Moderation`, her own 181/182 frames and the unmerged `feat/F17-recall-space`).

### 1.3 Status in one paragraph

All four features are **🟡 Handover Prepared — runtime NOT RUN**. Two are the inverse of each other: **F12 has UI and no proven enforcement**; **F17 has an engine and no UI**; **F16 has a model and no UI**; **F04 has both and a port decision open**. No build, no device pass, no VoiceOver/Dynamic Type walk and no Arabic RTL screenshot exists for any of the 31 screens, and the Firebase rules that carry the security story have **never been executed**.

### 1.4 Evidence vocabulary

| Label | Means | How the agent must treat it |
|---|---|---|
| **Verified fact** | Read from the repository at `bff7759`, or reproduced by the command shown | Safe to act on |
| **Observed (frame)** | Read from the Figma layer tree on 2026-11-25 | Design evidence, not a requirement |
| **Doc 03 description** | The written summary in the screen inventory | A description, **not** an inspection result |
| **Testing pending** | Code exists, behaviour never executed | Verify before describing it as working |
| **Missing** | Absent after reading the file | Implement only if in approved scope |
| **Pending owner decision** | Not ruled on | **Stop.** Never resolve it in code |

## 2. Repository, snapshot and branch instructions

**Verified at the time of writing:** `git rev-parse HEAD` and `git rev-parse origin/feat/ios-native-polish` both return `bff775900637e96865f81acb5a1467b263131aaf`; the branch is `feat/ios-native-polish`; the working tree carries **pre-existing untracked files** (screenshots at the repository root, `docs/17-FIGMA-FEATURE-MAP.md`, the `docs/design/f04/` folder and `docs/handover/F04-FLASHCARDS.md`) that **must be preserved**.

```bash
# 1. Clone read-only first; land exactly on the published snapshot
git clone https://github.com/SalehAbdulla/IntelligentLearningPlatform.git
cd IntelligentLearningPlatform
git switch feat/ios-native-polish
git rev-parse HEAD        # must print bff775900637e96865f81acb5a1467b263131aaf

# 2. Confirm the remote and upstream link
git remote -v
git status                # expect the preserved untracked files; do not 'clean' them

# 3. Open the project this report describes
#    ios/StudyForge/StudyForge.xcodeproj   (macOS + Xcode 16 or later)
```

**Branch model that binds this work.** Work happens on `feat/F16-<slug>` or `feat/F17-<slug>` (and the equivalent F04/F12 names), branched with `bash tools/new-branch.sh`, committed with `bash tools/commit.sh <file> "<conventional message>"`. **`main` and `develop` are never targets.** No push, PR, merge, rebase or stash operation happens without the lead's explicit approval.

## 3. Ownership, testing duties and gates

| Feature | Developer | Primary tester | Code location | History owner |
|---|---|---|---|---|
| F04 | **M5** | M4 Shahad | `Features/Flashcards` (8) · `Core/Flashcards` (5) · `Core/Scheduling` (1) | **M2** (frames + PR #169 code) |
| F12 | **M5** | M2 Mohammed | `Features/Admin` (14) · `Core/Admin` (21) | **M4** (frames + code) |
| F16 | **M5** | M2 Mohammed | `Core/Groups/Moderation` (1) · extends `Features/Groups` | **M1** (frames) · M4 (`Features/Groups`) · M5 (model) |
| F17 | **M5** | M4 Shahad | `Core/Recall` (2) · `Features/Recall` (**to build**) | **M3** (frames) · M5 (engine + unmerged branch) |

**M5's formal tester responsibilities — F06, F07 and F13** (doc 02 §2.3): F06 Study Plan, F07 Progress Tracking, F13 Subscription & Payments. She tests **none** of her own four features, and she must not edit F06/F07/F13 code to unblock her own work.

**Gates (per feature file §DoD and §9 of the member handover):** no commit without the repository's own script · no push · no PR · no Figma edits · no second `.strings` catalogue · historical authorship intact.

## 4. Documentation index and authority order

| Source | Path | Role |
|---|---|---|
| Feature list & ownership | [`docs/02`](../../../02-FEATURE-LIST-OWNERSHIP.md) | **first authority** on who owns what and who tests what |
| Screen inventory | [`docs/03`](../../../03-SCREEN-INVENTORY.md) | **second authority** on screen behaviour and frame naming |
| MVVM handover standard | [`docs/19`](../../../19-FEATURE-MVVM-HANDOVER.md) | **third authority** on structure and evidence vocabulary |
| Data model & security | [`docs/05`](../../../05-DATA-MODEL-SECURITY.md) | collections, roles, rule rationale |
| Design system | [`docs/06`](../../../06-DESIGN-SYSTEM.md) | tokens (25 colour tokens, checked by `tools/check-tokens.sh`) |
| Feature handovers | [`docs/handover/`](../..) | the specification per feature |
| This report | `docs/handover/members/M5/` | **planning only** — never a requirements source |

**Authority order when sources disagree:** doc 02 (ownership) → doc 03 (screen behaviour) → doc 19 (structure) → the feature handover → this report.

## 5. Architecture rules this work must obey

Dependencies point **downwards only**: `App → Features → Core → DesignSystem → Foundation`. What that means concretely for M5:

- **Views** hold layout, accessibility wiring and previews — never business rules, never a `Firebase` call.
- **ViewModels** hold state, validation and commands, are `@MainActor`, and map errors to `AppError` so the view never invents error copy.
- **Services** are protocol-first and live in `Core/` when two features share them; `Features/<F>/Services/` exists only with ≥ 1 real type.
- **Models shared with another feature stay in `Core/`** — that is why `Deck`, `Flashcard`, `RecallQueue`, `RecallSettings` and `ChatModerationState` are not moved into a feature folder.
- **Dependency injection** arrives through `AppContainer`; no singletons, no `.shared`, nothing constructed inside a view.
- **Localisation** from `L10n`, both catalogues, parity enforced; **tokens** from `ColorTokens`/`TypeScale`/`Spacing`/`Radius`/`Layout` only.
- **Accessibility** baseline and **RTL** are part of done, not polish.

## 6. Measured baseline and scope boundaries

**File counts (verified by directory listing at `bff7759`):** `Features/Flashcards` 8 · `Core/Flashcards` 5 · `Core/Scheduling` 1 · `Features/Admin` 14 · `Core/Admin` 21 · `Core/Groups/Moderation` 1 (262 lines) · `Features/Groups` 8 · `Core/Recall` 2 (146 + 172 lines). **`Features/Recall` does not exist.**

**Three checks that pass today** (run, not assumed): `python tools/verify-docs.py` → *ALL CHECKS PASSED* (154 frames, 17 master rows, 96/57/1 tier split, no dev/test clashes) · `python tools/check-strings.py` → *ALL CHECKS PASSED (960 keys × 2 languages)* · `bash tools/check-tokens.sh` → *OK — 25 colour tokens agree*.

**Four things this snapshot does not prove:** that any screen builds; that any screen is reachable; that any rule is enforced; that any Arabic layout mirrors.

**What the contribution audit changed.** Two features are not what the first draft described. **F17 has a complete implementation** — four view/view-model files, a settings store and two test suites — on `origin/feat/F17-recall-space`, and **F16 has its screens too** (banner, sheet, tombstone, copy, moderation store). Neither is in the baseline: **0 of her 25 commits are in `develop` or `main`**. What is missing is *integration and verification*, not authorship. §8.1 records the ledger; §14.1 records the corrected counts; §16 reorders the plan around integration.

**In scope:** the 31 canonical screens and 2 supplementary screens of F04, F12, F16, F17; their models and stores; their localisation; their security requirements; their tests.
**Out of scope:** F06/F07/F13 code (tested, never edited); F09's group screens beyond the F16 seam; PR #167 and PR #169 (read-only); anything in Figma.

## 7. The 31 canonical screens and 2 supplementary screens

`D` = dark frame, `L` = archived light, `—` = no reference located.

| # | Code | Screen | Frame ID (dark) | Light | Export prefix | Existing code | Status |
|---|---|---|---|---|---|---|---|
| 1 | E01 | Decks list | `85:800` | `1:1020` | `E01-decks-list` | `DeckListView`/VM | implemented |
| 2 | E02 | Generate config | `85:850` | `1:1067` | `E02-flashcards-generate-config` | `FlashcardGenerateView`/VM | implemented |
| 3 | E03 | Generating | `85:885` | `1:1099` | `E03-flashcards-generating` | inside generate view | unverified |
| 4 | E04 | Deck detail | `85:904` | `1:1115` | `E04-deck-detail` | `DeckDetailView`/VM | implemented |
| 5 | E05 | Review front | `85:946` | `1:1154` | `E05-flashcard-review-front` | `FlashcardReviewView`/VM | implemented |
| 6 | E06 | Review back + rate | `85:962` | `1:1167` | `E06-flashcard-review-back-rate` | same | implemented |
| 7 | E07 | Session summary | `85:988` | `1:1190` | `E07-flashcard-session-summary` | inside review view | unverified |
| 8 | E08 | Manual create/edit | `812:158` | `818:113` | `E08-flashcard-manual-create-edit` | **absent** (PR #169) | missing |
| 9 | E09 | Offline / empty | `812:206` | `818:146` | `E09-flashcards-offline-empty-state` | empty states only | partial |
| 10 | K01 | Admin home | `85:2881` | `1:2490` | `K01-home-dashboard-admin` | `AdminDashboardView` | implemented |
| 11 | K02 | Users list | `85:2927` | `1:2533` | `K02-admin-users-list` | `AdminUsersView` | implemented |
| 12 | K03 | User detail | `85:2970` | `1:2573` | `K03-admin-user-detail` | user sheet | partial |
| 13 | K04 | Moderation queue | `85:3004` | `1:2604` | `K04-admin-moderation-queue` | `ModerationQueueView` | implemented |
| 14 | K05 | Flagged report | `936:1507` | — | `K05-admin-flagged-reports` | review sheet | unverified |
| 15 | K06 | Taxonomy | `936:1550` | — | `K06-admin-taxonomy-manage` | `TaxonomyManageView` | implemented |
| 16 | K07 | AI configuration | `85:3040` | `1:2637` | `K07-admin-aiconfig-settings` | `AIAdminView` | implemented |
| 17 | K08 | Audit log | `936:1604` | — | `K08-admin-auditlog` | `AuditLogView` | implemented |
| 18 | K09 | Broadcast | `936:1646` | — | `K09-admin-broadcast-notification` | `BroadcastComposerView` | implemented |
| 19 | N01 | Moderator presence | `163:2` | `156:2` | `N01-moderator-presence-banner` | none | missing UI (design complete 2026-11-26) |
| 20 | N02 | Moderation menu | `163:43` | `156:34` | `N02-message-moderation-menu` | none | missing UI |
| 21 | N03 | Hidden tombstone | `163:75` | `156:66` | `N03-hidden-message-placeholder` | `visibleBody(of:)` only | missing UI |
| 22 | N04 | Reason sheet | `163:105` | `157:11` | `N04-moderation-reason-sheet` | model reasons only | missing UI |
| 23 | N05 | Slow mode / muted | `163:141` | `157:47` | `N05-slow-mode-muted-notice` | none | missing |
| 24 | N06 | Moderation log | `163:175` | `157:81` | `N06-moderation-audit-entry` | `state.actions` only | missing UI |
| 25 | O01 | Recall home | `164:2` | `157:119` | `O01-recall-space-home-due-today` | `RecallQueueBuilder` | engine only |
| 26 | O02 | Session front | `163:270` | `157:152` | `O02-recall-space-session-front` | `RecallQueueItem` | engine only |
| 27 | O03 | Session back + rate | `163:293` | `157:175` | `O03-recall-space-session-back-rate` | `RecallLearning` | engine only |
| 28 | O04 | Deck options | `163:326` | `157:208` | `O04-recall-space-daily-limits` | `RecallSettings` | model only |
| 29 | O05 | Statistics | `163:361` | `157:243` | `O05-recall-space-stats` | none | missing |
| 30 | O06 | Filter by deck | `163:434` | `157:316` | `O06-recall-space-filter-by-deck` | single-deck `deckFilter` | partial |
| 31 | O07 | Empty state | `163:469` | `157:351` | `O07-recall-space-empty-state` | `isEmpty`/`deferredByLimit` | engine only |

**Supplementary (design evidence only, scope pending F16-D4):**

| Code | Frame | ID | Export | What it draws |
|---|---|---|---|---|
| 181 | `DARK_181_GroupChat_ReportMessage_Fatema_202304804` | `950:184` | `N181-report-message-dark-950-184.png` | member-side report sheet, four reasons |
| 182 | `DARK_182_GroupChat_MessageActions_Fatema_202304804` | `950:220` | `N182-message-actions-dark-950-220.png` | member actions + a **moderator card** with `Mute` / `Slow mode` |

Full names, per-screen observed content and per-screen acceptance criteria are in the four feature handovers — this table is an index, not a substitute.

### 7.1 Where each required specification lives

Every one of the 31 canonical screens is covered for all of the following, in the file and section named. This table is the answer to *"is the report equivalent to the four handovers?"*: the **handovers carry the specification**, this report carries the index, the registers and the waves.

| Required for every canonical screen | F04 (E01–E09) | F12 (K01–K09) | F16 (N01–N06) | F17 (O01–O07) |
|---|---|---|---|---|
| Exact Figma frame names + IDs | §2 table | §2 table | §2 table | §2 table |
| Design reference (PNG path) | §2 export columns | §2 export columns | §2 export column | §2 export columns |
| Observed UI + prototype interactions | §3 (per-frame, incl. 5 defects) | §3 (per-frame, K05/K06/K08/K09 marked as templates) | §3 (per-frame, **N01 + N01b**, connectors read and user-verified) | §3 (per-frame, incl. arithmetic fixtures) |
| Existing code paths and symbols | §4 | §4 | §4 | §4 |
| Existing implementation status | §4 table | §4 table | §4 + status row in §7 of this report | §4 table |
| Remaining **original** tasks | §9 (all 12 are `orig`) | n/a — no prior handover existed (§11 "Task origins") | n/a (§9 "Task origins") | n/a (§9 "Task origins") |
| Newly required updates | §9 note (none added) | §11 register (14 `new`) | §9 register (12 `new`) | §9 register (14 `new`) |
| Required code changes | §9 "Change" column | §11 "Change" column | §9 "Change" column | §9 "Change" column |
| Feature-based MVVM responsibilities | §7 | §9 | §6 | §7 |
| Navigation and integration | §6 (per-screen entry → exit) | §6 (per-screen) | §6 (per-screen) | §6 (per-screen) |
| Business rules | §6 | §6 rules table | §5 (+ §5.1 immutability) | §6 rules |
| Input validation | §6 "Validation (proposed)" | §6 "Input validation" | §6 "Input validation" | §6 "Input validation" |
| Security and authorization | §8 | §7 (three layers) + §8 (SEC-F12-01…08) | §5.1 + §8 (SEC-F16-01…07) | §8 (SEC-F17-01…04) |
| Loading / empty / error / success | §6 table | §6 table | §6 table | §6 table |
| Offline behaviour | §6 rules (no sync claim) | §10 | §7 | §6 + §7 |
| Localisation and RTL | §7 | §10 | §7 | §7 |
| Accessibility | §7 | §10 | §7 | §7 |
| Pass and fail scenarios | §10 (cross-screen) + §12 (per screen) | §12 (per screen) | §10 (per screen) | §10 (per screen) |
| Required tests | §11 | §13 | §11 | §11 |
| Definition of Done | §12 | §14 | §12 | §12 |

**No specification is duplicated here on purpose.** Where this report states a behaviour (the `64%` ring, the `Back`-labelled hit area, the per-user quota mismatch, the **recovered** N01 dark frame, the unpersisted learning steps) it is a **pointer with the finding**, and the authoritative text stays in the feature file.

**Supplementary screens — 142b, 181 and 182.** `142b` `DARK_142b_Moderator_Info_Tasbeeh_202305409` (`2306:11`) is approved design with wired interactions and is covered by **`T-F16-13`**; **181/182** are covered in [F16](../../F16-MODERATION.md) §2–§3 and §9 (`T-F16-08`, `T-F16-12`), scoped by **F16-D4**. None of the three is counted among the 31 canonical screens.


## 8. Historical reuse register (four sources, all preserved)

| # | Source | What it contains | Authorship | Reuse position (proposal, **not** approval) | Decision |
|---|---|---|---|---|---|
| 1 | **PR #169** · OPEN · base `main` · head `feat/F04-Tech-Architecture-Cost` · head commit **`c88c7bed51fea13941615a43fad58110bcd50e34`** | `FlashcardEditorSheet`, `FlashcardEdit` (E08), `FlashcardImagePreparer`/`Store`, `FlashcardReviewLog`/`FileFlashcardReviewLog`, `FlashcardReviewStats` (E07), `DecksHomeView`/`DeckOverviewView`, `ar.lproj/Flashcards.strings` | **M2 Mohammed** | port E08 + imaging + log into this 8-file tree (smallest diff, keeps the reachable tree) | **F04-D1 / F04-D2** |
| 2 | **`Core/Admin` (21) + `Features/Admin` (14)** — on this branch | the whole F12 surface, local-first, wired in `AppContainer`; role-gated admin link in `SignedInHomeView` | **M4 Shahad** | keep as the baseline; add only K05 reason capture, K06 merge/usage, K08 filters/redaction, K03 activity log | **F12-D2 / D3 / D4** |
| 3 | **`feat/F17-recall-space`** @ **`0fe41b9`** (also `feat/F16-moderated-group-chat` @ `88b9298`, `docs/f16-f17-frames-built` @ `08ab36f`) | **22 commits, 16 files, +2,866**: `RecallSpaceViewModel`, `RecallSessionViewModel`, five test files, F16's append-only log and the `GroupChatViewModel` moderation seam. **No PR exists** | **M5 Fatema** | port the two view models instead of rewriting them | **F17-D1** |
| 4 | **`Core/Groups/Moderation` (262 lines)** + frames **181/182** | the moderation model/policy and M5's two supplementary screens | **M5 Fatema** | build the screens on the model; treat 181/182 as evidence until scoped | **F16-D2 / D4** |

**A warning that has already cost marks once:** PR #169 ships a **feature-local `ar.lproj/Flashcards.strings`**. Adopting it wholesale would create a **second catalogue** and break the parity the project's `check-strings.py` enforces. Reuse the *code*, not the catalogue.

**What "reuse" never means:** it never means merging, cherry-picking or rebasing; it never means re-authoring a frame or a file; and it never means that a piece of code that exists is therefore finished. Two of the four sources above are **unmerged branches**, so nothing in them is part of this snapshot until a decision says so.

### 8.1 Fatema's verified contribution ledger — 25 commits

**Identity:** every commit below is authored **and** committed by `FatemaGhareeb <202304804@student.polytechnic.bh>` (`.mailmap` lines 74–80 map the name). **Branch:** `origin/feat/F17-recall-space`, tip **`0fe41b9`**. **Integrated:** none — 0 commits in `develop`, 0 in `main`. **PR authored by her:** none found; PR #86 carries the same branch name but is **Saleh's** scaffolding, merged 15 Oct.

*Sprint 2 — 19 Oct to 1 Nov (22 commits; at `29c1ce3` the branch is 16 files, +2,866 / −6)*

| SHA | Date | Feature | Contribution | Files |
|---|---|---|---|---|
| `8f26ba7` | 24 Oct | F17 | `RecallSettingsStore` protocol + file + in-memory; `RecallSettings` extended | 4 |
| `90d2619` | 24 Oct | F17 | `RecallSpaceViewModel` — the cross-deck queue over `RecallQueueBuilder` | 2 |
| `c9d8eb3` | 24 Oct | F17 | 12 queue tests: cross-deck gathering, ceilings, rollback | 1 |
| `9591bb2` | 24 Oct | docs | cheat-sheet F17 file map corrected | 1 |
| `4c538d8` | 25 Oct | F16 | `ChatModerationStore` append-only seam (protocol + file + in-memory) | 3 |
| `a54de7e` | 25 Oct | F16 | `FileChatModerationStore` — per-group on-disk log | 2 |
| `7e13615` | 26 Oct | F16 | in-memory log for previews and tests | 2 |
| `74e892b` | 26 Oct | F16 | append-only proof + tombstone replay test | 1 |
| `a052539` | 26 Oct | F17 | `RecallSessionViewModel` (492 lines) — the learning-step driver | 2 |
| `f8e1806` | 26 Oct | F17 | step-to-graduation test | 1 |
| `c247daf` | 26 Oct | F16 | moderation seam in **M4's** `GroupChatViewModel` | 2 |
| `683746c` | 26 Oct | F16 | hide → read-back through the view model | 1 |
| `7bf2922` `2fe0046` `bf57866` `b4009c4` `3a9f750` `1768485` `b376b16` | 26 Oct | F17 | seven `RatingPreview` type/assertion fixes in the new tests | 1 each |
| `ba13f5c` | 27 Oct | F17 | preview assertions simplified | 1 |
| `15cae1e` | 27 Oct | F16 | hidden message body suppressed correctly | 2 |
| `29c1ce3` | 27 Oct | — | one-line compile fix in **M1's** `CourseDetailViewModelTests` | 1 |

*Sprint 3 — 2 Nov to 15 Nov (3 commits; +7 files, +1,592 / −19)*

| SHA | Date | Feature | Contribution | Files |
|---|---|---|---|---|
| `f3dae7a` | 14 Nov | F16 + F17 | *Complete M5 F16 and F17 features* — `ModeratorPresenceBanner`, `ModerationSheet`, `HiddenMessageTombstone`, `ModerationCopy`, `RecallSpaceView`, `RecallSessionView`, chat integration | 7 |
| `84b26e0` | 14 Nov | F16 | chat stays readable when the moderation log fails | 2 |
| `0fe41b9` | 14 Nov | F16 | same, for an unavailable log (branch tip) | 2 |

**Ledger totals:** 25 commits · **17 Swift implementation files** · **4 new test suites + 1 edit** (≥ 48 `@Test` cases) · **1 documentation file** · **0 backend/security files** · **2 Figma frames authored** (`181`, `182`). **Not counted here:** non-code contributions (design review, sprint demos, feature specs) — **the absence of a commit does not prove their absence.**


## 9. F04 — Flashcards & Spaced Repetition

**Requirement (doc 02 §4).** Turn studied material into reviewable cards and have them scheduled automatically: generate config → review/edit → save → start session → flip → rate Again/Hard/Easy/Good → SM-2 writes `dueAt` → summary.

**Owner** M5 · **tester** M4 · **9 screens** · **18 references** · **8 + 5 + 1 files** · **PR #169 is M2's**.

**What the frames actually contain** (full detail in [F04](../../F04-FLASHCARDS.md) §3): E01's mastery rings all read `64%`; E02's CTA label tracks the selected count; E03's config echo is drawn **outside** the frame; E04's counters (18/8/4/12) sum to its header (42); E06's four ratings carry **no hit areas**; E08 has a row labelled `Back` that is a *label* plus a hit area; E09 truncates its own sync sentence.

**Task register — `T-F04-01…12`** (authoritative detail in [F04](../../F04-FLASHCARDS.md) §9 "Status and readiness"): **A 2 · C 6 · D 3 · I 1**. Readiness: 2 ready-for-implementation · 3 ready-for-verification · 4 partially actionable · 3 awaiting integration approval. **No task is Fatema's code** — the baseline is **M2's**, and every `C` is a reuse of PR #169.

**The one number to remember:** F04 and F17 share **one** scheduler. If two engines write `dueAt`, both features are wrong.

## 10. F12 — Admin Content Management

**Requirement (doc 02 §6).** KPIs · search users · change role / suspend **with reason** · work the moderation queue · resolve flagged reports · manage taxonomy · configure AI routing + quotas · review the audit log. Required edge cases: self-suspension blocked, last admin protected, cascade warning on referenced content, **append-only audit**.

**Owner** M5 · **tester** M2 · **9 screens** · **14 references (5 light missing)** · **14 + 21 files, all M4's**.

**The distinction this feature lives or dies on (full text in [F12](../../F12-ADMIN.md) §7):**

| Layer | Evidence | Strength |
|---|---|---|
| UI gate | `if session?.role == .admin { adminLink }` — verified in `SignedInHomeView` | **cosmetic** |
| Role claim | `AppRole` + `CustomClaims` (`role`, default `.student`) — verified | real identity, unused at the write point today |
| Server rules | `isAdmin()`, append-only `auditLog`, admin-only `aiConfig`/`tags`/`reports` | **static text, never executed** |
| Data location | `FileAdminDirectoryStore` etc. — **local-first** | the reason client denial proves nothing |

**Task register — `T-F12-01…14`** (authoritative detail in [F12](../../F12-ADMIN.md) §11): **A 1 · C 4 · D 8 · I 1**. Readiness: 8 ready-for-implementation · 1 ready-for-verification · 3 partially actionable · 2 awaiting a product decision. **All F12 code is M4 Shahad's**; four of the twelve decisions this file used to carry are in fact **approved requirements** (`docs/02` §4, `docs/03` K04/K06/K08) and are now implementation tasks.

**Two frame facts worth repeating:** K04 draws **removed / dismissed**, not doc 03's "Approve / Remove / Escalate"; K07 says *per-user* quota while the model has **one** override.

## 11. F16 — Admin-Moderated Group Chat

**Requirement (doc 02 §6).** An admin is **always** in the group's chat; the moderator cannot be removed; every action is visible, reasoned and logged.

**Owner** M5 · **tester** M2 · **6 canonical + 3 supplementary screens** · **15 references** · **1 model file (262 lines) + F09's chat**.

**What exists vs what is drawn:**

| Capability | Drawn | Baseline | On her published branch |
|---|---|---|---|
| Moderator permanence | banner (light only) | `canRemoveModerator() == false` + rules | **`ModeratorPresenceBanner.swift`** |
| Action menu | N02, four actions with consequences | `ModerationActionKind` | **`ModerationSheet.swift`** (no Escalate) |
| Tombstone | N03 with reason + actor + time | `visibleBody(of:)` | **`HiddenMessageTombstone.swift`** + chat integration |
| Reasons | N04, four rows | `ModerationReason`, `requiresNote(.other)` | **reason rows + `ModerationCopy`** |
| Ledger | N06 | `state.actions` | **`ChatModerationStore` + File + InMemory** — **no log view** |
| Slow mode / mute | N05 + 182 | **nothing** | **nothing** |
| Member report | 181 | **nothing** | **nothing** |

**The sentence to get right:** *a client-side refusal is not proof of server-side immutability.* The rule is written twice — `firestore.rules` refuses every update/delete on a moderator member document, and `ModerationPolicy.canRemoveModerator()` returns `false` — and **neither has been executed**.

**Task register — `T-F16-01…T-F16-13`** (authoritative detail in [F16](../../F16-MODERATION.md) §9): **B 5 · C 2 · D 4 · I 2**. Readiness: 5 awaiting integration approval · 2 ready-for-implementation · 3 partially actionable · 2 awaiting a product decision (`F16-D4`) · **1 closed** (`T-F16-01`, the dark N01 reference — recovered, not missing). **N01–N05 are already written** on her branch; the work is integration, the missing log view (preparation only until the store lands), the member-side slow-mode/mute notice, **the N01b information sheet (`T-F16-13`, design and interactions complete, blocked by T-F16-02 integration and the copy keys)**, and the pending scope call on 181/182.

## 12. F17 — Active Recall Space

**Requirement (doc 02 §6).** One queue across **every** deck, Anki's learning steps and daily ceilings, honest statistics.

**Owner** M5 · **tester** M4 · **7 screens** · **14 references** · **2 engine files (318 lines) in the baseline** · **8 view/view-model + store files on `origin/feat/F17-recall-space` (`0fe41b9`), not integrated** · not wired in `AppContainer`.

**The engine, precisely:** `RecallQueueBuilder.build` admits a card only when `isDue` **or** learning; orders learning → reviews (oldest due) → new; caps reviews and new cards, reporting `deferredByLimit`; **never** caps learning cards. `RecallLearning.outcome` sends `Again` to step 0, `Hard` to the same step, `Good` one step forward (graduating at the end) and `Easy` straight out. `RecallSettings` clamps every field. `SpacedRepetition.nextState` remains the only interval maths.

**The gaps the frames expose:** O05's "true retention" has no formula; O06 allows **multi-deck** selection while the builder takes one `deckFilter`; O04 draws **read-only** rows for five editable settings; **`learningSteps` is never persisted**, so O02's "your progress is saved" is untrue for learning cards today.

**Task register — `T-F17-01…14`** (authoritative detail in [F17](../../F17-RECALL.md) §9): **B 8 · C 4 · D 1 · I 1**. Readiness: 9 awaiting integration approval · 3 ready-for-implementation · 1 awaiting an interface agreement (F07 streak) · 1 partially actionable. **`T-F17-14` is already satisfied** — the views and view models exist; the remaining work is the multi-deck filter, durable learning-step persistence, statistics, `AppContainer` wiring (**only after** integration) and the device pass.

## 13. Cross-feature dependency matrix

| From → To | Contract | Risk if ignored |
|---|---|---|
| F04 ↔ F17 | **one** `SpacedRepetition`; F17 adds steps *outside* it | two `dueAt` writers → cards rescheduled twice |
| F04 → F02/F03 | material + summary as the generation source | generating from nowhere |
| F04 → F07 | mastery ring (E01), streak (E07) | the ring becomes a literal |
| F17 → F07 | streak/heatmap truth | O05 and O07 disagree on the streak |
| F12 → F16 | `flag`ped messages enter K04 | the moderation queue never fills |
| F12 → F13 | `effectiveQuota(planLimit:)` overrides the plan | K07's stepper has no effect |
| F12 → F15/F03 | prompt template edited in K07 | a template that only one device sees |
| F16 → F09 | `GroupChatView`/VM extended; `GroupMessage` read-only | F09's screens break |
| F16 → F12 | shared `AuditAction` vocabulary | two audit vocabularies |
| F04/F12/F16/F17 → F01 | `AppRole`, `CustomClaims`, `session` | role checks read the wrong source |
| All → F14 | reminders (review due, mute expiry) | duplicated notification logic |

## 14. Consolidated decision register — **12 open**

| ID | Decision (retained for traceability) | Evidence / recommendation | Remaining approval | Blocks |
|---|---|---|---|---|
| **F04-D1** | Canonical F04 baseline | Retain the reachable implementation and **selectively reuse PR #169** (E08, imaging, review log); cite M2's `c88c7be` | **Saleh's integration approval** | T-F04-02/09/10/11 |
| **F04-D2** | Integration branch for #169 (targets `main`) | **Saleh alone** chooses the path (`docs/09` D26); no branch or merge operation performed | **Saleh** | merge path only |
| **F04-D3** | Generation engine | **Already approved**: `docs/04` line 12 (*on-device first, cloud second*) + line 107 routing policy; reuse the router; coordinate the quota with F13 (`docs/04` line 175) | F13 interface (Tasbeeh); **no product decision left** | T-F04-03 |
| **F12-D1** | Authorization **and** quota, separated | **Authorization stays server-side** (`docs/05`, rules, `isAdmin()`); the **per-user daily budget is documented** (`docs/04` line 175). Client-only checks are not authorization | **Saleh** for the exact write path + F13 contract | T-F12-01/09/14 |
| **F12-D2** | Reasons, Escalate, self-suspension, last-admin | **All four are approved requirements** (`docs/02` §4; `docs/03` K04). Implementation detail is open, the requirement is not | none for the requirement; Saleh for enforcement | T-F12-05, T-F12-07 |
| **F12-D3** | Taxonomy merge / reorder / usage | **Approved** (`docs/03` K06) — retained, not deferred | none; the merge cascade design is Fatema's | T-F12-08 |
| **F12-D4** | Audit filters / export / redaction | **Approved** (`docs/03` K08); export format and redacted-field list are **technical proposals** | none unless the format changes policy | T-F12-11 |
| **F16-D2** | Moderation persistence & enforcement | **Reuse her store**; local file = demo cache, `groups/{id}/moderation` + rules = authoritative. **Local persistence is not enforcement** | **Saleh** for rules deployment | T-F16-05/06/09/11 |
| **F16-D3** | Slow mode & mute | **Retained** — an approved edge case (`docs/02` F16; `docs/03` N05); the notice is required, the client timer is not enforcement | none for the notice | T-F16-07 |
| **F16-D4** | Supplementary frames 181 / 182 | **Recommend admitting both as completions of existing edge cases** (report a message; mute / slow-mode control); evidence preserved either way | **Saleh** for formal inventory inclusion | T-F16-08, T-F16-12 |
| **F16-D5** | Audit vocabulary — `DELETED` vs `HIDDEN` | The actions are distinct even though both suppress the body; N06's chips are HIDDEN / PINNED / FLAGGED with **no DELETED**. Recommendation: add the fourth state. **No fabricated audit event and no re-labelled existing row** before approval | **Fatema + Saleh** (log vocabulary) | T-F16-06 |
| **F17-D1** | Shared scheduler | Keep one engine and her learning-step approach; **no change to M2's `SpacedRepetition`** — her branch already calls it unchanged, with a test asserting it | **Saleh** (integration sign-off only) | T-F17-03/13/14 **+ T-F04-05** |
| **F17-D2** | Settings, persistence, statistics | **Reuse her settings store**; complete durable learning-step persistence, multi-deck filtering and statistics; **F07 is the recommended streak source**; the retention formula and window remain **proposals** | F07 interface (Tasbeeh) + formula confirmation | T-F17-04/05/06/08/10/12 |

**No new decision is declared approved here.** Six of the twelve are answerable from approved documents (`F04-D2`, `F04-D3`, `F12-D2`, `F12-D3`, `F12-D4`, and the quota half of `F12-D1`); three are **approval acts** (`F04-D1`, the write path of `F12-D1`, `F16-D4`); two are **interface agreements** (`F16-D2`'s rules, `F17-D2`'s streak); one contains the only genuinely new product question left (`F17-D2`'s retention formula).

**Numbering note.** **F16-D1 is absent** from the open register — the open IDs run **D2–D4**. The gap is preserved so existing references stay valid; its status is **unverified** in this pass and it is not silently re-used. **Do not renumber.**

### 14.1 Task-register reconciliation (exact counts, verified twice)

Counted row-by-row from the four feature files' "Status and readiness" tables, then recounted independently by parsing those tables. **53 unique IDs, each with exactly one status letter and exactly one readiness state.**

**Status** — what exists: **A** integrated in the baseline · **B** implemented on `origin/feat/F17-recall-space`, not integrated · **C** implemented, needs adaptation · **D** not implemented · **I** verification or design evidence.

| Feature | A | B | C | D | I | Total |
|---|---|---|---|---|---|---|
| **F04** | 2 | 0 | 6 | 3 | 1 | **12** |
| **F12** | 1 | 0 | 4 | 8 | 1 | **14** |
| **F16** | 0 | 5 | 2 | 4 | 2 | **13** |
| **F17** | 0 | 8 | 4 | 1 | 1 | **14** |
| **Total** | **3** | **13** | **16** | **16** | **5** | **53** |

**Readiness** — what may happen next. These are *not* statuses; a `B` task is **not** actionable merely because code exists.

| Readiness | F04 | F12 | F16 | F17 | Total |
|---|---|---|---|---|---|
| Ready for implementation | 2 | 8 | 2 | 3 | **15** |
| Ready for verification | 3 | 1 | 0 | 0 | **4** |
| Partially actionable | 4 | 3 | 3 | 1 | **11** |
| Awaiting integration approval | 3 | 0 | 5 | 9 | **17** |
| Awaiting a product decision | 0 | 2 | 2 | 0 | **4** |
| Awaiting an interface agreement | 0 | 0 | 0 | 1 | **1** |
| Awaiting another member's **implementation** | 0 | 0 | 0 | 0 | **0** |
| **Closed** (evidence obtained) | 0 | 0 | 1 | 0 | **1** |
| **Total** | **12** | **14** | **13** | **14** | **53** |

**30 tasks are actionable fully or partially; 22 remain gated; 1 is closed.** The list, grouped by readiness — no count is left to be reconstructed from prose:

| Readiness | Task IDs | n |
|---|---|---|
| **Ready for implementation** | T-F04-01, T-F04-07 · T-F12-02, T-F12-04, T-F12-05, T-F12-06, T-F12-07, T-F12-10, T-F12-12, T-F12-13 · T-F16-07, T-F16-10 · T-F17-06, T-F17-08, T-F17-10 | **15** |
| **Ready for verification** | T-F04-04, T-F04-06, T-F04-12 · T-F12-03 | **4** |
| **Partially actionable** | T-F04-03, T-F04-05, T-F04-08, T-F04-11 · T-F12-08, T-F12-11, T-F12-14 · T-F16-06, T-F16-11, T-F16-13 · T-F17-13 | **11** |
| **Awaiting integration approval** | T-F04-02, T-F04-09, T-F04-10 · T-F16-02, T-F16-03, T-F16-04, T-F16-05, T-F16-09 · T-F17-01, T-F17-02, T-F17-03, T-F17-04, T-F17-07, T-F17-09, T-F17-12, T-F17-14, T-F17-11 | **17** |
| **Awaiting a product decision** | T-F12-01, T-F12-09 · T-F16-08, T-F16-12 | **4** |
| **Awaiting an interface agreement** | T-F17-05 | **1** |
| **Closed** | T-F16-01 | **1** |

**Read "partially actionable" as partial, never as ready.** T-F04-03 builds E02's controls but not E03's streaming until the F13 quota interface exists; T-F04-05 can render day intervals but not sub-day labels until F17-D1 is signed off; T-F04-08 and T-F04-11 can extend copy but not complete a screen; T-F12-08 can add usage counts but not merge; T-F12-11 can add filters but not the redaction design; T-F12-14 can run the suite but cannot yet be judged against the final write path; **T-F16-06 may prepare the log view against `ChatModerationState.actions` but cannot wire it until the store is integrated**; T-F16-11 needs the emulator run that nothing has produced; **T-F16-13 has a finished design and two verified interactions but no entry point until T-F16-02 is integrated and no copy keys until T-F16-10 lands**; T-F17-13 can run the graduated-card half but not the learning-step half. **T-F16-01 is closed**: the dark N01 reference was recovered at `163:2`, not missing.

**Discrepancy resolution (recorded, not hidden).** The first pass reported `A3/B13/C13/D9/E5/G4/I5`; a later reading proposed `A3/B13/C11/D11/E5/G4/I5`. Both mixed **status** with **readiness** — `E` ("partially actionable") and `G` ("decision-gated") are readiness states, not implementation states, and two rows carried two letters. Under one status letter per task, the verified totals were **A 3 · B 13 · C 15 · D 16 · I 5 = 52**. On **2026-11-26** `T-F16-13` was added (status **C**, readiness **partially actionable**) and `T-F16-01` moved to **closed**, giving **A 3 · B 13 · C 16 · D 16 · I 5 = 53**. Nothing about the *work* changed; only the bookkeeping became honest.

**By origin:** **12 `orig`** (all of F04 — they predate the M5 review) + **40 `new`** (F12 14, F16 12, F17 14). No `new` task adds feature scope: each maps to doc 02 §6 or to a gap recorded in the feature file's §3.

**Readiness by dependency — 22 tasks are gated, 30 are actionable fully or partially.**

| Gate | Tasks waiting | Count |
|---|---|---|
| **F04-D1** — integration approval | T-F04-02, 09, 10 | 3 |
| **F04-D2** — merge path | *(no task ID)* | 0 |
| **F04-D3** — resolved by `docs/04` | *(none — only the F13 interface remains, inside T-F04-03's partial band)* | 0 |
| **F12-D1** — write path / quota | T-F12-01, 09 | 2 |
| **F12-D2/D3/D4** — approved requirements, not gates | *(none)* | 0 |
| **F16-D2** — store integration + rules | T-F16-02, 03, 04, 05, 09 | 5 |
| **F16-D4** — supplementary scope | T-F16-08, 12 | 2 |
| **F17-D1** — integration sign-off | T-F17-01, 02, 03, 04, 07, 09, 12, 14, **11** | 9 |
| **F17-D2** — F07 streak interface | T-F17-05 | 1 |
| **Total gated** | | **22** |
| Actionable fully or partially (15 impl + 4 verify + 11 partial) | | **30** |

*Half-gated, counted once:* **T-F16-06** is in the 11 partially-actionable tasks, not in the 22 — it is *preparation* now and *completion* after `F16-D2`, and counting it in both bands would inflate the register.

`F16-D4` remains **pending scope approval for supplementary frames 181 and 182**, and is exactly what `T-F16-08` / `T-F16-12` wait on. **No task waits on another member writing code** — the only cross-feature waits are the F13 quota contract and F07's streak, both interface agreements.

**Fatema's tester duties are not tasks in these registers.** F06, F07 and F13 are **M3's** features; M5's obligation is the three test passes in §17, reported separately so they can never be mistaken for implementation work or inflate the 52.


### 14.2 Cross-feature interface questions (four — none is a contract yet)

| # | Interface | Who owns it | What must be agreed | Evidence | M5 tasks touched |
|---|---|---|---|---|---|
| **I-1** | **F13 AI quota** — per-user daily budget and how a plan limit is read | **M3 Tasbeeh** | that `AIConfiguration.effectiveQuota(planLimit:)` is the single consumption point, and which plan value it receives | `docs/04` line 175 (*Per-user daily AI budget*) | T-F12-09, T-F12-10, T-F04-03 |
| **I-2** | **F13 subscription entitlement** — the webhook writes it, the paywall consumes it | **M3 Tasbeeh** | the entitlement boundary only: M5 reads it, never writes it | `docs/02` line 272, F13 flow **item 8 "Entitlement written"** | *(none in M5 — boundary only)* |
| **I-3** | **F07 authoritative streak** | **M3 Tasbeeh** | that F07 is the single source O05 and O07 read, so the streak is never computed twice | `docs/02` F17 item 10 | T-F17-05 |
| **I-4** | **F15/F03 prompt-template ownership and management** | **M2 + M3** (F15/F03), surfaced by **K07** | who owns the artefact templates an admin edits, and where they live | `docs/03` line 297 (K07 *prompt-template editor per artefact type*) | T-F12-10 |

**No API shape, field name, endpoint or response is proposed here.** Each row is an **agreement to be reached**, and inventing one would be the same error as inventing a test result.

### 14.3 Durable approval checklist — five groups, deliberately **not** one total

| Group | Count | Items | Owner |
|---|---|---|---|
| **A. Decision approvals** | **6** | F04-D1, F04-D2, F12-D1, F16-D2, F16-D4, F17-D1 | **Saleh** |
| **B. Tester-assignment confirmation** | **1** | `docs/02` says **F06/F07/F13**; her cheatsheet and sprint-2 log say **F01/F05/F13** | **Saleh** |
| **C. Design completion and design ownership** | **5** | N01 **dark** (author: **M1**); K05, K06, K08, K09 content (author: **M4**) — see §3 of each handover | **Saleh** approves; **M1/M4** author, or the deviation is recorded |
| **D. Cross-feature interface agreements** | **4** | I-1 quota · I-2 entitlement · I-3 streak · I-4 prompt template | **Tasbeeh** (I-4 shared with **M2**) |
| **E. Integration approval for existing work** | **1** | `origin/feat/F17-recall-space` @ `0fe41b9` — 25 commits, 23 files, +4,458/−25, unmerged | **Saleh** |

**These are five different kinds of gate and must never be summed into a single "17 approvals".** Group A changes what may be built; B changes who is accountable for three test passes; C changes what the screens are allowed to say; D changes only where shared values come from; E changes whether 13 already-written tasks exist in the baseline at all.



## 15. Consolidated security register

Security is kept **separate from feature acceptance** so a pretty demo cannot satisfy it.

| ID | Requirement | State |
|---|---|---|
| **SEC-F12-01** | Authorization decisions server-side; the UI gate is convenience | rule written; **not executed** |
| **SEC-F12-02** | `auditLog` append-only for everyone including admins | rule written; **not executed** |
| **SEC-F12-03** | Every privileged action writes exactly one audit entry with actor/target/time/reason | type exists; emission **unverified** |
| **SEC-F12-04** | A moderation decision without a reason is refused | not evidenced |
| **SEC-F12-05** | Audit export redacts personal fields and says so | not drawn, not evidenced |
| **SEC-F12-06** | Prompt templates come from remote config, never a device-only file | local editor exists |
| **SEC-F12-07** | A broadcast cannot be sent twice or without audience + subject | drawn; not evidenced |
| **SEC-F12-08** | Suspension preserves data and warns about referenced content (cascade) | **not implemented** |
| **SEC-F16-01** | Moderator document immutable to everyone | rule written; **not executed** |
| **SEC-F16-02** | Moderation fields immutable to the message author | rule written; **not executed** |
| **SEC-F16-03** | Moderation log append-only, member-readable | rule written; **not executed** |
| **SEC-F16-04** | Only the moderator may act, enforced server-side | client check only |
| **SEC-F16-05** | `other` without a note is refused before storage | client check only |
| **SEC-F16-06** | Slow mode and mute enforced server-side | **nothing exists** |
| **SEC-F16-07** | A report never reveals a moderator's private notes | no type, no rule |
| **SEC-F17-01** | `recallSettings/{uid}` owner-only | rule written; **not executed** |
| **SEC-F17-02** | A learner cannot raise their own ceiling above the offered maximum | client clamp only |
| **SEC-F17-03** | The queue never leaks another learner's cards | by construction; **not executed** |
| **SEC-F17-04** | Review history used for stats stays personal | **gap** |
| **SEC-F04-01** | Study material stays local and is never logged | design intent (D24); **not verified** |
| **SEC-F04-02** | Generation respects the AI quota and routing policy | policy types exist; **not verified** |

**The one rule that must never be broken in a report or a viva:** `backend/firestore.rules` is **static text**. `backend/rules-tests/firestore.rules.test.mjs` exists and has **NOT RUN**. Any sentence stronger than *"the rule is written and reviewed; enforcement is unverified"* is a false claim.

## 16. Implementation waves 0–5 (revised around integration, not authoring)

| Wave | Goal | Tasks | Gate |
|---|---|---|---|
| **0** | **Review and integrate the existing published contributions** — her branch is the deliverable, not a draft | T-F17-01/02/03/04/07/09/12/14 · T-F16-02/03/04/05/09 | **Saleh's integration approval**; the 13 `B` tasks close here, not by rewriting them |
| **1** | **Complete and adapt** the F16/F17 work that is not on the branch | T-F16-07 (notice), T-F16-10 (copy) · T-F17-06 (multi-deck), T-F17-08 (durable steps), T-F17-10 (copy), T-F17-05 (statistics) · **T-F16-06 preparation only** (view against `ChatModerationState.actions`; wiring after integration) | F07 interface for the streak; the rest needs no decision. **T-F17-11 is not in this wave** — it can only run after wave 0 |
| **2** | **Reuse and complete F04** — M2's code, never re-authored | T-F04-01 (diff vs #169), 07, 08, 03 · then 02/09/10/11 after approval · 04/06/12 verification | **F04-D1** for the ports; `docs/04` already settles the engine |
| **3** | **Complete F12** — M4's code, decisions already answered | T-F12-02/03/04/05/06/07/08/10/11/12/13 · then 01/09/14 | **F12-D1** for the write path only |
| **4** | **Cross-feature integration** — quotas, streak, prompt templates, reminders | T-F12-09 (with F13) · T-F17-05 (with F07) · T-F12-10 (AI governor) · T-F04-03 (F13 quota) | F13 and F07 **interface agreements** (Tasbeeh) |
| **5** | **Formal testing, runtime verification and evidence** | T-F04-12 · T-F12-14 · T-F16-11 · T-F17-13 · plus F06/F07/F13 test passes and the missing sprint/test logs | every pass **and** fail scenario demonstrated; Arabic RTL; AX5 |

**What may run in parallel:** waves 1 and 3 are independent (F16/F17 adaptation vs F12 completion), and wave 2's diff work (`T-F04-01`) may start at any time. Wave 4 cannot start before its two interfaces exist, and wave 5 cannot begin until the wave it verifies has landed.

**Two kinds of dependency, kept apart:** *approval* dependencies (waves 0, 2, 3 — Saleh, or Fatema's own sign-off) and *code* dependencies (wave 4 — F13's quota contract and F07's streak). **No task in this plan waits on another member writing code**; only those two interfaces wait on them at all, and both are agreements rather than implementations.

## 17. Testing and demonstration matrix

| Feature | Unit / model | Rules (emulator) | Device pass | Owner of the pass |
|---|---|---|---|---|
| F04 | SM-2 table, reveal gate, counters, summary, catalogue parity, shared-scheduler contract | decks owner-scoped | E01–E09 pass/fail | M5 builds, **M4 tests** |
| F12 | role change, append-only audit, refusal without reason, self-suspension, last admin, merge preserving usage, quota effective | admin surfaces, `auditLog`, `reports`, `tags`, `aiConfig` | K01–K09 | M5 builds, **M2 tests** |
| F16 | `canRemoveModerator == false`, `.notTheModerator`, `.reasonRequiresNote`, `visibleBody == nil`, one pin, one log row per action | moderator permanence, hidden-field immutability, append-only log | N01–N06 | M5 builds, **M2 tests** |
| F17 | multi-deck queue, limits + `deferredByLimit`, no cap on learning, all four ratings at three step positions, clamping | `recallSettings` owner-only | O01–O07 | M5 builds, **M4 tests** |
| **F06** *(M5 tests)* | plan generation, re-plan diff | — | wizard → plan → missed-session re-plan | **M5** |
| **F07** *(M5 tests)* | mastery/activity/streak agreement | — | mastery changes after a review | **M5** |
| **F13** *(M5 tests)* | entitlement from the webhook, never the client | payments collections | paywall → upgrade → restore → quota exhausted | **M5** |

**Her own tests are not her testing duty.** The ≥ 48 `@Test` cases on her branch are *her* implementation evidence, they have **never been executed** in this pass, and they cannot substitute for the independent F06/F07/F13 passes.

### 17.1 Tester assignment, sprint evidence and what is missing

| Item | State |
|---|---|
| Formal assignment, authoritative (`docs/02` §2.3, §7 lines 291, 292, 298) | **F06, F07, F13** |
| Her own records (`research/cheatsheets/fatema.md` line 13; `research/sprints/sprint-2/fatema-contribution.md` line 18) | **F01, F05, F13** — **conflict; doc 02 wins until Saleh rules** |
| Test logs in `research/testing/` | **none for her** (directory holds `F03/F07/F09/F15-saleh.md`) |
| Sprint 1 contribution log | **absent** (`sprint-1/` has four other members' files) |
| Sprint 2 contribution log | present but an **empty template** — zero work rows |
| Sprint 3 contribution log | **no `sprint-3/` directory exists**, although her three S3 commits (14 Nov) fall inside 2–15 Nov |
| Cheat sheet | 97 lines, only S1 ticked |

**Instruction for Fatema:** write the three missing logs **from the 25 commits in §8.1**, mark them *reconstructed from git history on the date written*, and never invent a session, a duration or a review that did not happen. Distinguish *developer checks* (she ran the code) from *independent formal testing* (she tested someone else's feature) — only the second counts toward the tester role.

## 18. Execution guide

**Verification commands (run from the repository root; all three pass today):**

```bash
python tools/verify-docs.py     # links, frame inventory, ownership integrity
python tools/check-strings.py   # 960 keys × 2 languages, parity
bash   tools/check-tokens.sh    # 25 colour tokens, docs/06 vs ColorTokens.swift
```

**Build and test (macOS):**

```bash
cd ios/StudyForge
xcodebuild -project StudyForge.xcodeproj -scheme StudyForge \
           -destination 'platform=iOS Simulator,name=iPhone 16' build
xcodebuild -project StudyForge.xcodeproj -scheme StudyForge \
           -destination 'platform=iOS Simulator,name=iPhone 16' test
```

**On Windows** there is no Xcode: CI is the build signal, and every device / VoiceOver / RTL item stays **NOT RUN** until a Mac is available. A Windows-only session must never be reported as a device pass.

**Commits:** one file per commit, conventional message, via `bash tools/commit.sh <file> "feat(F17): …"`. Nothing is pushed without approval.

## 19. Final handover — start here

1. Read **doc 02 §2.3** (who owns and tests what), then **doc 19 §1–§5** (structure), then this report's **§1.4** (evidence vocabulary).
2. Open your four feature files in this order: [F17](../../F17-RECALL.md) → [F16](../../F16-MODERATION.md) → [F12](../../F12-ADMIN.md) → [F04](../../F04-FLASHCARDS.md).
3. Read the **twelve decisions** in §14 and the **status/readiness** tables in §14.1. Six of the twelve are already answered by approved documents; do not write code that assumes an answer for the rest.
4. Start at **wave 0 — integration**, not authoring. Her 25 commits (`origin/feat/F17-recall-space` @ `0fe41b9`) are the deliverable; the first real work is integrating them, then completing what is missing (F16 log view, notice, copy; F17 multi-deck, durable steps, statistics, wiring).
5. Every claim you make afterwards carries one of the six labels in §1.4 — and *"the rule is written, the emulator has not run"* is the sentence that keeps the security story honest.

**Status of this package:** 61 PNGs exported and dimension-checked (780 × 1688) — 58 canonical (31 dark + 27 archived light) + 3 supplementary · **31 canonical screens + 3 supplementary** documented with exact frame names and IDs · **53 task IDs** (A 3 · B 13 · C 16 · D 16 · I 5) · **13 decisions** · **22 tasks gated, 30 actionable fully or partially, 1 closed** · all runtime verification **NOT RUN**.

**Authorship of this document:** written by **Tasbeeh Saeed (`202305409@student.polytechnic.bh`)**, prepared for commit under that identity (**local and uncommitted at the time of writing**). It documents Fatema's work; it is not her work.
