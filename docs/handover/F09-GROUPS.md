# F09 · Group Revision Spaces — SwiftUI developer handover

> **Developer:** M4 Shahad Abdulla (`202305767`) · **Primary tester:** **M1 Saleh** (`docs/02` §7)
> **Handover status: Handover Prepared — Visual Verification Pending.** All 7 dark frames and 7 archived light frames are verified and exported (§3–§4); **no runtime evidence exists**. Nothing here is a `Verified Pass`.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) §I · **Index:** [README](README.md)
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §10.
## 1. Feature card

| | |
|---|---|
| Feature | **F09** Group Revision Spaces |
| Purpose | Revise together, synchronously, in real time |
| Screens | **I08–I14** + **M13** (8) |
| Code | `Features/Groups` (8: `GroupList`, `GroupDetail`, `GroupChat`, `LiveQuiz` + VMs) · `Core/Groups` (`StudyGroup`, `GroupStore`, File/InMemory, `LiveQuizSession`) · **`Core/Groups/Moderation` = F16, out of bounds** |
| Collections | `groups`, `groups/{id}/messages`, `liveSessions` |
| Tests | `GroupStoreTests`, `GroupViewModelTests`, `GroupModerationTests` (F16's area — read only) |

## 2. Structure now → target

| Layer | Now (flat) | Target |
|---|---|---|
| Views | `Features/Groups/{GroupList,GroupDetail,GroupChat,LiveQuiz}View.swift` | `Features/Groups/Views/` |
| ViewModels | the four matching VMs | `…/ViewModels/` |
| Services / Models | `Core/Groups/*` | **stay** (`LiveQuizSession` is shared with the live-quiz flow) |

## 3. Verified frame inventory (read-only enumeration)

All F09 frames are 390×844. Dark frames live in page `6 · Screens (dark, default)` (**Section 2** for the seven base screens, **Section 1** for the variants); light frames live in page `1:4` *"3 · Light screens (archived, out of scope)"*.

| Screen | Dark frame | Dark ID | Light frame | Light ID |
|---|---|---|---|---|
| I08 Group list | `DARK_88_GroupSpace_List_Shahad_202305767` | **`85:1468`** | `88_GroupSpace_List_Shahad_202305767` | `56:807` |
| I09 Join by code | `DARK_89_GroupSpace_JoinByCode_Shahad_202305767` | **`85:1515`** | `89_GroupSpace_JoinByCode…` | `56:854` |
| I10 Board | `DARK_90_GroupSpace_Detail_Board_Shahad_202305767` | **`85:1545`** | `90_GroupSpace_Detail_Board…` | `56:884` |
| I11 Chat | `DARK_91_GroupSpace_Chat_Shahad_202305767` | **`85:1589`** | `91_GroupSpace_Chat…` | `56:928` |
| I12 Lobby | `DARK_92_GroupSpace_SharedQuiz_Lobby_Shahad_202305767` | **`85:1633`** | `92_GroupSpace_SharedQuiz_Lobby…` | `56:972` |
| I13 Live quiz | `DARK_93_GroupSpace_SharedQuiz_Live_Shahad_202305767` | **`85:1663`** | `93_GroupSpace_SharedQuiz_Live…` | `56:1002` |
| I14 Leaderboard | `DARK_94_GroupSpace_Quiz_Results_Leaderboard_Shahad_202305767` | **`85:1694`** | `94_GroupSpace_Quiz_Results_Leaderboard…` | `56:1033` |

**Variants located (I10 only — three, still one allocated screen):** `DARK_90b_GroupSpace_Members` `1666:207` (members sheet) · `DARK_90c_GroupSpace_Board_ChemLab` `1692:135` (empty board, ChemLab) · `DARK_90d_GroupSpace_Board_Maths` `1692:236` (empty board, Maths + `Viewer` pill).

**M13 — not located.** Searched by term `Home_Dashboard_Group`, by number `140_`, and by the `Groups_`/dashboard terminology across all seven pages; **no group-variant dashboard frame returned**. Recorded as **unlocated within this search scope**, not as absent. For reference, the student dashboard exists as `15_Home_Dashboard_Student` in the F01 set (`1:329` light), so the dashboard family exists under a `NN_Home_Dashboard_*` naming — the group variant may be named differently or may not have been drawn.

**Out of bounds (F16, not F09):** `DARK_142…147_GroupChat_*` (`163:2`, `163:43`, `163:75`, `163:105`, `163:141`, `163:175`) and `DARK_181/182_GroupChat_*` (`950:184`, `950:220`) — moderation surfaces owned by F16. **Documented, never touched.**

## 4. Exported references

Dark, `docs/design/f09/` (**9 files**, all 780×1688, 0 invalid): `I08-group-list-dark-85-1468.png` (1,034,510 B) · `I09-join-by-code-dark-85-1515.png` (1,050,992) · `I10-group-board-dark-85-1545.png` (1,176,887) · `I11-group-chat-dark-85-1589.png` (1,011,652) · `I12-quiz-lobby-dark-85-1633.png` (1,042,182) · `I13-live-quiz-dark-85-1663.png` (1,127,306) · `I14-leaderboard-dark-85-1694.png` (1,051,079) · plus the two earlier variants `I10-group-space-board-empty-dark-1692-135.png` and `I10-group-space-board-maths-dark-1692-236.png`.
**Light: 7 exported** (archived page — reference only, not an approval).



## 4a. I10 variants (progress record)

| Screen | Frame | ID | Status |
|---|---|---|---|
| I10 | `DARK_90c_GroupSpace_Board_ChemLab_Shahad_202305767` | **`1692:135`** | **variant — empty board** (no pinned resources) |
| I10 | `DARK_90d_GroupSpace_Board_Maths_Shahad_202305767` | **`1692:236`** | **variant — board with a `Viewer` role pill**; still shows the empty title/body, so both are empty-state variants, **neither is the populated default** |

Both are 390 × 844, exported to `docs/design/f09/`. **The populated board (pinned resources + next-session card) is still unlocated** — do not treat `1692:135` as the default design.

## 4b. Dependencies & boundaries

`Core/Groups` (primary) · `Core/Materials` and `Core/Folders` (board resources) · **`Core/Groups/Moderation` is F16's** — F09 may *call* it, never modify it · `Core/Notifications` (session reminders, F14) · `DesignSystem` (`SFCard`, `SFChoiceChip`, `SFMonogram` avatars, `SFRadarChart` if results use it, `SFErrorBanner`, `SFEmptyStateView`). **M13 depends on F07** delivering the student dashboard shell.

## 5. Source findings

`GroupListView.swift:5` — *"I08 + I09 … with a create sheet and a **join-by-code sheet**"* (`:52` join button, `:60` sheet, `:216` `joinSheet`, `:226` error, **`:236` `isEnabled: code.count == 6`**). `LiveQuizView.swift:5` — *"**I12 + I13 + I14** … Three states of one sheet"*. `GroupDetailView.swift:5` — board with presence, entry to chat and quiz. `GroupChatView.swift:5` — I11. **M13: unlocated in source** (`Features/Home` holds only `SignedInHomeView.swift`).

**Models** (`StudyGroup.swift`): `StudyGroup:123–132` has `name`, `coverSeed`, **`inviteCode`** · `GroupMember:26–38` name/isOwner/**isOnline** · `GroupMessage:49–57` · `GroupResource:94–102` kind/referenceId/title/pinnedBy.

## 6. Per-screen specifications

### I08 · Group list — ✅ implemented
Requirement: cards · cover gradient · member count · next-session countdown · live badge · create + join. Reference: `85:1468` / light `56:807`. Existing: `GroupListView.swift` (345 L), `create` `:210`. States: empty · populated · error. **Pass:** real member counts; join opens I09. **Fail:** countdown hard-coded.

### I09 · Join by code — ✅ implemented (sheet)
Reference: `85:1515` / `56:854`. Existing: `:216–237`, error `:226–227`, submit gated **`code.count == 6`** `:236`. **Verified rule: six characters.** **Pass:** a valid code joins and the group appears. **Fail:** a 5-character code is submittable; an invalid code fails silently.

### I10 · Group board — ✅ implemented, three variants
Reference: `85:1545` / `56:884` (variants `1666:207`, `1692:135`, `1692:236`). Existing: `GroupDetailView.swift` (305 L), `:94` `startQuizTitle`, `GroupDetailViewModel.swift:43` **`isOwner` — the quiz host gate**, `:78` pin picker. **Pass:** pinned items show `pinnedBy`; quiz control appears **only** for the owner. **Fail:** a non-owner can launch the quiz.

### I11 · Group chat — ✅ implemented
Reference: `85:1589` / `56:928`. Existing: `GroupChatView.swift` (164 L) + VM (97 L); Reduce-Motion aware (`:12`, `:18`). **Boundary:** moderation (report/hide/mute) belongs to **F16** (`163:*`, `950:*`) — never implement it here. **Pass:** send appends and scrolls. **Fail:** a message that appears but is not persisted.

### I12 · Quiz lobby — ✅ implemented (state 1 of the live sheet)
Reference: `85:1633` / `56:972`. Existing: `LiveQuizView.swift` + `LiveQuizViewModel.swift` (255 L), `LiveQuizSession.swift` (183 L). **Do not invent realtime transport or "ready" semantics** — the session type defines what exists. **Pass:** participants listed; host start is owner-gated. **Fail:** a start control visible to a non-host.

### I13 · Live quiz — ✅ implemented (state 2)
Reference: `85:1663` / `56:1002`. **Do not duplicate F05's quiz engine** — question rendering and scoring belong to F05/`Core/Quizzes`; F09 owns participation and presentation. **Pass:** answering advances and records. **Fail:** a second scorer appears.

### I14 · Leaderboard — ✅ implemented (state 3)
Reference: `85:1694` / `56:1033`. **Scoring must come from `LiveQuizSession`/F05 — never invented here.** **Pass:** ranks reflect submitted answers. **Fail:** hard-coded ranks.

### I12–I14 — the multiplayer truth (verified this pass)

Read in full: `Core/Groups/LiveQuizSession.swift` (183 lines).

| Claim | **Verified** | Evidence |
|---|---|---|
| The student's own answering and scoring | **real** | file header `:7–9` — *"The student's OWN answering, scoring and the leaderboard arithmetic are real"*; `selectedOption` `:113`, `answers` `:116` |
| Other participants | **SIMULATED, deterministically** | `:9–14` — *"The other players' answering is SIMULATED, because `liveSessions/{id}/answers/{uid_qIndex}` needs a realtime backend that does not exist yet"*; each has a fixed `skill` `:59–61` |
| Real-time multiplayer | **NOT implemented** in the inspected path | same header; no networking type is imported by the file |
| Session persistence | **absent, by design** | `:21–25` — *"A live quiz is a moment, not a record … discarded when the screen closes"* |
| Reconnect / resync | **UNRESOLVED** | `:16–19` — `TODO(M4 · F09)`: *"Add a reconnect/resync path … a `resync()` re-reads the answers and leaderboard"* |
| Leaderboard ordering | implemented, deterministic (score, then me, then name) | `:162–169` |
| Topic accuracy for I14 | implemented from recorded answers | `:172–183` |

**Consequences for the handover (do not overstate the feature):** the three UI states (lobby / live / results) exist and behave correctly **for one real player plus simulated peers**. I12's "ready" and I13's "per-player progress" are driven by `isReady`/`hasAnswered` on simulated players (`:51–57`), so a demo must say so out loud.

**Implementation tasks arising (F09, not F05/F16):**
1. **Reconnect/resync** — implement `resync()` per the TODO and prove it with a disconnect→reconnect test asserting identical scores.
2. **Host gating** — keep `isOwner` as the only gate for launching (already at `GroupDetailViewModel:43`); add a test for a non-host.
3. **State copy** — if the lobby says "waiting for players", the copy must not claim other real students are present.

**Pass/fail:** *Pass* — one real player completes a session; scores, timer (`questionSeconds` `:119`) and topic bars all come from recorded answers; a non-host cannot start. *Fail* — any screen, copy or demo claims live multi-student synchronisation, or a session is expected to survive app termination.

**Boundaries preserved:** scoring rules and `Quiz`/`QuizQuestion` belong to **F05** — F09 consumes them, never re-implements. Moderation stays **F16** (`Core/Groups/Moderation`, frames `163:*`, `950:*`).

### M13 — search and source-inspection scope (evidence, not inference)

**Figma — searched, not found:** term `Home_Dashboard_Group`, number `140_`, and dashboard terminology across all seven pages. What the search *did* return shows the dashboard family is **Student / Tutor / Admin only**: `DARK_15_Home_Dashboard_Student` `85:236` (light `1:329`), `DARK_99_Home_Dashboard_Tutor` `85:1948` (light `1:1400`), `DARK_109_Home_Dashboard_Admin` `85:2881` (light `1:2490`). **No group variant exists in the file as searched.**

**Source — inspected, not found:** `Features/Home` contains **only** `SignedInHomeView.swift`; no group dashboard, no F09 dashboard content.

**Unavailable evidence:** a group-dashboard frame (if one was drawn after this search scope) and any F07 dashboard-shell implementation to integrate with.

**Unresolved F07 boundary:** `docs/02` §3 allocates **M13 to F09**, but a dashboard is a **shell** owned by **F07**. Without an F07 shell, F09 has nothing to integrate into. **No design invented, no ownership transferred, F07 untouched.** Decision needed from M1 (F01/F14) and M3 (F07).


## 7. Coverage

| Metric | Value |
|---|---|
| Allocated screens | **8** (7 framed + M13) |
| Dark references verified | **7 / 7** (+3 I10 variants) |
| Light references verified and exported | **7** |
| Exports | **9 dark** PNGs in `docs/design/f09/` |
| Implemented | **I08–I14** — all seven framed screens |
| Unlocated | **M13** |
| Runtime verification | **none** |

## 8. Cline Implementation Instructions (self-contained)

**Never work on `develop` or `main`.**

1. **Read:** doc 19 §1–§5, §13 · this file · doc 03 §I · `docs/design/f09/*.png`.
2. **Verify ground:** feature branch, HEAD, `git status`; confirm `Features/Groups/*` and `Core/Groups/*` exist.
3. **Compare Dark/Light** against §3; light is archived reference only.
4. **Plan before code** — **every framed screen already exists**; the work is verification and gaps, not construction.
5. **Reuse with proof:** `SFCard`, `SFEmptyStateView`, `SFErrorBanner`, `SFMonogram`, `SFChoiceChip`, `SFRadarChart`, `SFOfflineBanner`; `StudyGroup`/`GroupStore`/`LiveQuizSession` stay in Core.
6. **Feature-MVVM:** views in `Features/Groups/Views`, state in `ViewModels`, **no moves**, DI via `AppContainer`.
7. **Boundaries:** no F16 moderation · no F05 quiz engine duplicate · no F07 dashboard · no invented scoring, expiry or realtime.
8. **Verify:** empty · loading · live · ended · non-host · offline; Dark + Light; Arabic RTL; **VoiceOver and Dynamic Type at AX5 separately**.
9. **Run:** `GroupStoreTests`, `GroupViewModelTests`; `GroupModerationTests` is **F16's** — reference only.
10. **Report and stop:** diffs, screenshots, one-file-per-commit plan with scope `F09`.

**May change / must not:** may verify I08–I14, fix defects, add missing empty/error states; must not build M13 without the F07 decision, touch `Core/Groups/Moderation`, add a quiz scorer, or move files.

**Starter prompt:**

```text
You are implementing F09 (Group Revision Spaces) in StudyForge. Owner M4 Shahad; tester M1.
Read docs/19 §1–§5,§13; docs/handover/F09-GROUPS.md in full; docs/03 §I (I08–I14, M13).
I08, I09 (6-character code sheet), I10 (3 variants), I11 and I12–I14 (three states of one live-quiz
sheet) are ALREADY implemented. Verify them; do not rebuild them. M13 is unlocated — do not invent it.
Feature branch only; never develop or main. Produce screen | exists | required | files; then wait.
Never touch Core/Groups/Moderation (F16). Never write a second quiz scorer (F05 owns it). Never create a
second dashboard (F07 owns the shell). Do not invent scoring rules, invite expiry or realtime guarantees.
Verify Dark and Light, Arabic RTL, VoiceOver, Dynamic Type at AX5 — separately.
Run GroupStoreTests and GroupViewModelTests; paste output. Deliver diffs, screenshots and a
one-file-per-commit plan with scope F09. Then stop for approval.
```



`docs/02` assigns **M13 to F09**; the frame is numbered `140_` and named `Home_Dashboard_Group_{M1}`, i.e. drawn by M1 and hosted where the student dashboard lives. `Features/Home` contains only `SignedInHomeView.swift`, so **M13 has no dedicated implementation**. Treat it as: *F09 supplies the group-specific content; F07 owns the dashboard shell*. **Do not create a second dashboard.** Unresolved boundary — flagged for the owners, not decided here.


## 9. Outstanding

Frame location for I08, I09, I11–I14, M13 (dark + all light) · M13 boundary with F07 · live-quiz realtime backend limitations · no runtime evidence.

## 9a. Acceptance criteria (per allocated screen)

| Screen | Acceptance |
|---|---|
| I08 | real member counts and next session shown; create and join both reach their sheets |
| I09 | submit disabled below 6 characters; a valid code joins; an invalid code shows the error, not silence |
| I10 | pinned resources show `pinnedBy`; the quiz control is owner-only; empty and populated variants both render |
| I11 | a sent message persists and appears after relaunch; moderation controls are absent (F16) |
| I12 | participants listed; start is owner-gated; copy never implies real remote students |
| I13 | answering advances and records; no second scorer is introduced |
| I14 | ranks derive from recorded answers; topic bars match those answers |
| M13 | **not acceptable to implement** until an F07 shell exists; when it does, F09 supplies content only |

## 9b. Evidence-based reuse (withdrawn inverted rule)

**Reuse `LiveQuizSession` (and F05's `Quiz`/`QuizQuestion`) — do not re-implement them.** The earlier wording in this file said a Cline must *not* reuse `LiveQuizSession`; that was inverted and is withdrawn. What is forbidden is **changing its shape** (or F05's) without the owning member's agreement. Confirm by reading `LiveQuizSession.swift:1–26` before extending it.

## 10. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F09`. Specifications: `docs/design/specifications/f09/`.

### 10.1 Verified references (10)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| I08 | `85:1468` | `DARK_88_GroupSpace_List_Shahad_202305767` | `I08-group-list-dark-85-1468.png` | `99dfd1dc579a` | `DARK-88-GroupSpace-List-Shahad-202305767__85-1468.json` | canonical | unchanged | — |
| I09 | `85:1515` | `DARK_89_GroupSpace_JoinByCode_Shahad_202305767` | `I09-join-by-code-dark-85-1515.png` | `bbf9dd86134b` | `DARK-89-GroupSpace-JoinByCode-Shahad-202305767__85-1515.json` | canonical | unchanged | — |
| I10 | `85:1545` | `DARK_90_GroupSpace_Detail_Board_Shahad_202305767` | `I10-group-board-dark-85-1545.png` | `c915c5b173da` | `DARK-90-GroupSpace-Detail-Board-Shahad-202305767__85-1545.json` | canonical | unchanged | — |
| I11 | `85:1589` | `DARK_91_GroupSpace_Chat_Shahad_202305767` | `I11-group-chat-dark-85-1589.png` | `c292cf288f12` | `DARK-91-GroupSpace-Chat-Shahad-202305767__85-1589.json` | canonical | unchanged | — |
| I12 | `85:1633` | `DARK_92_GroupSpace_SharedQuiz_Lobby_Shahad_202305767` | `I12-quiz-lobby-dark-85-1633.png` | `5ff40727f3ad` | `DARK-92-GroupSpace-SharedQuiz-Lobby-Shahad-202305767__85-1633.json` | canonical | unchanged | — |
| I13 | `85:1663` | `DARK_93_GroupSpace_SharedQuiz_Live_Shahad_202305767` | `I13-live-quiz-dark-85-1663.png` | `5b01f00ac408` | `DARK-93-GroupSpace-SharedQuiz-Live-Shahad-202305767__85-1663.json` | canonical | unchanged | — |
| I14 | `85:1694` | `DARK_94_GroupSpace_Quiz_Results_Leaderboard_Shahad_202305767` | `I14-leaderboard-dark-85-1694.png` | `e4f191278246` | `DARK-94-GroupSpace-Quiz-Results-Leaderboard-Shahad-202305767__85-1694.json` | canonical | unchanged | — |
| I10b | `1666:207` | `DARK_90b_GroupSpace_Members_Shahad_202305767` | `I10b-group-members-dark-1666-207.png` | `c373019abebd` | `DARK-90b-GroupSpace-Members-Shahad-202305767__1666-207.json` | variant | unchanged | — |
| I10 | `1692:135` | `DARK_90c_GroupSpace_Board_ChemLab_Shahad_202305767` | `I10-group-space-board-empty-dark-1692-135.png` | `d72f30bc7357` | `DARK-90c-GroupSpace-Board-ChemLab-Shahad-202305767__1692-135.json` | canonical | unchanged | — |
| I10 | `1692:236` | `DARK_90d_GroupSpace_Board_Maths_Shahad_202305767` | `I10-group-space-board-maths-dark-1692-236.png` | `7e0d822ac974` | `DARK-90d-GroupSpace-Board-Maths-Shahad-202305767__1692-236.json` | canonical | unchanged | — |

All 10 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 10.2 What changed against the previous design

No new or changed references: all 10 frames (two board states and the members variant included) are byte-identical.

### 10.3 Task continuation (no new task ids)

This handover records its tasks as table rows without stable ids. They are **unchanged**: this sync adds no task,
subtask or part, and renumbers nothing. Where §10.5 adds a state, extend the existing row that owns the
screen named in the group label.

### 10.4 Implementation guidance (SwiftUI)

- `1692:135` and `1692:236` are states of I10, not separate screens; the manifest labels them so.
- **Preserve:** Group list, join, board, chat, quiz lobby, live quiz and leaderboard.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 10.5 States, navigation and validation

No state, navigation, validation or business rule changed for this feature: the sections above stand as
written. The verified references exist so an agent can measure copy and spacing from the specification
rather than from a screenshot.

### 10.6 Acceptance scenarios for the newly published frames

No new frame requires a new scenario. Re-run the pass/fail scenarios already listed above for this feature.

### 10.7 Unresolved and flagged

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
4. **Existing implementation and history.** **14 files indexed** · **2** self-declared markers (`LiveQuizSession.swift:16`, `StudyGroup.swift:34`) · **12 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. The other 12 files are **not** thereby complete. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 13 references are live-verified for this
   feature (0 production, 2 sample, 1 test-only, 10 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `I08` | `85:1468` | canonical / unclassified | PENDING_REVIEW | `I08-group-list-dark-85-1468.png` | `DARK-88-GroupSpace-List-Shahad-202305767__85-1468.json` |
| `I09` | `85:1515` | canonical / unclassified | PENDING_REVIEW | `I09-join-by-code-dark-85-1515.png` | `DARK-89-GroupSpace-JoinByCode-Shahad-202305767__85-1515.json` |
| `I10` | `85:1545` | canonical / unclassified | PENDING_REVIEW | `I10-group-board-dark-85-1545.png` | `DARK-90-GroupSpace-Detail-Board-Shahad-202305767__85-1545.json` |
| `I10` | `1692:135` | canonical / unclassified | PENDING_REVIEW | `I10-group-space-board-empty-dark-1692-135.png` | `DARK-90c-GroupSpace-Board-ChemLab-Shahad-202305767__1692-135.json` |
| `I10` | `1692:236` | canonical / unclassified | PENDING_REVIEW | `I10-group-space-board-maths-dark-1692-236.png` | `DARK-90d-GroupSpace-Board-Maths-Shahad-202305767__1692-236.json` |
| `I10b` | `1666:207` | variant / unclassified | PENDING_REVIEW | `I10b-group-members-dark-1666-207.png` | `DARK-90b-GroupSpace-Members-Shahad-202305767__1666-207.json` |
| `I11` | `85:1589` | canonical / unclassified | PENDING_REVIEW | `I11-group-chat-dark-85-1589.png` | `DARK-91-GroupSpace-Chat-Shahad-202305767__85-1589.json` |
| `I12` | `85:1633` | canonical / unclassified | PENDING_REVIEW | `I12-quiz-lobby-dark-85-1633.png` | `DARK-92-GroupSpace-SharedQuiz-Lobby-Shahad-202305767__85-1633.json` |
| `I13` | `85:1663` | canonical / unclassified | PENDING_REVIEW | `I13-live-quiz-dark-85-1663.png` | `DARK-93-GroupSpace-SharedQuiz-Live-Shahad-202305767__85-1663.json` |
| `I14` | `85:1694` | canonical / unclassified | PENDING_REVIEW | `I14-leaderboard-dark-85-1694.png` | `DARK-94-GroupSpace-Quiz-Results-Leaderboard-Shahad-202305767__85-1694.json` |
| `SAMPLE_F09_group-invite` | `2462:475` | variant / sample | PENDING_REVIEW | `SAMPLE_F09_group-invite-dark-2462-475.png` | `DARK-F09-GroupInvite-SAMPLE__2462-475.json` |
| `SAMPLE_F09_host-required` | `2462:484` | variant / sample | PENDING_REVIEW | `SAMPLE_F09_host-required-dark-2462-484.png` | `DARK-F09-HostRequired-SAMPLE__2462-484.json` |
| `TEST_f09_host-harness` | `2462:491` | design-only / test-only | PENDING_REVIEW | `TEST_f09_host-harness-dark-2462-491.png` | `TEST-ONLY-F09-Host-Harness__2462-491.json` |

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

    Unfinished today: `LiveQuizSession.swift`, `GroupModeration.swift`, `StudyGroup.swift`, `GroupChatView.swift`, `GroupChatViewModel.swift`, `GroupListView.swift`, `GroupListViewModel.swift`.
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

### 15.1 Missing specifications — group creation (recorded 2026-11-29)

Four group-creation references have **no *published* `sf.designspec/4`** — no tracked specification exists, so
they cannot be verified against a repository reference. Audit note (2026-11-29): four structurally valid,
**untracked** drafts dated 2026-11-28 do exist under `docs/design/_fresh/specifications/` (`DARK-180`, `DARK-180b`,
`DARK-180c`, `DARK-180d`, authored M4). An untracked draft is not evidence: publishing them is a separate decision,
and nothing below is verified against them. The published-state claim stands:

| Node | Frame | Step |
|---|---|---|
| `950:137` | `DARK_180_Group_Create` | creation entry |
| `2057:470` | `DARK_180b_Group_Create_Group` | name/description |
| `2057:575` | `DARK_180c_Group_Create_WhoCanJoin` | access |
| `2084:440` | `DARK_180d_Group_Create_Course` | course attachment |

**Scope:** the *creation flow* only. The rest of F09 (list `I08`, invitations `I09`, host rules `I10`) has extracted
references and is **not blocked**. No specification is invented; no task id is created.

## §19 Package 4 readiness (2026-11-29)

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F09**: **13** reference entries (**9** canonical, **1** design-only), **13** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **14** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **2** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **Two** self-declared markers exist (`LiveQuizSession.swift:16` reconnect/resync, `StudyGroup.swift:34` presence seam), and the absence of a marker would still not have meant completeness. Owner and pending decisions are in the readiness document §1 and §4.


## 14. Implementation register — requirement-level audit (2026-11-30)

**Identifier status.** F09 has **no authoritative task identifier**; `docs/23`'s `T-F09-01…04` are **not activated**.
Designed surface: **9 canonical screens** (`I08`, `I09`, `I10` ×3, `I11`, `I12`, `I13`, `I14`) + 3 variants
(`I10b` members, `SAMPLE_F09_group-invite`, `SAMPLE_F09_host-required`) + 1 `design-only` host harness.
**Runtime `NOT RUN` everywhere.**

### Correction — the four group-creation frames **exist**, unpublished

Earlier text (here and in the member handovers) said *"the four F09 group-creation frames have **no specification**"*, and
this register's first draft over-corrected it to *"no group-creation frame exists at all"*. **Both statements were partly
wrong.** Reconciled against `DESIGN-MANIFEST.json → deferred`, `docs/design/DEFERRED-REFERENCES-RESOLUTION.md` and
`docs/design/PUBLICATION-RECONCILIATION.md` on 2026-11-30:

| Node | Frame | Feature | Classification | Published reference | Published specification | Approval | Swift |
|---|---|---|---|---|---|---|---|
| `950:137` | `DARK_180_Group_Create_Shahad_202305767` | F09 | **`design-only`**, **deferred** | **none** | **none** | not applicable (deferred) | `create(ownerName:)` exists |
| `2057:470` | `DARK_180b_Group_Create_Group_Shahad_202305767` | F09 | design-only, deferred | none | none | — | same entry point |
| `2057:575` | `DARK_180c_Group_Create_WhoCanJoin_Shahad_202305767` | F09 | design-only, deferred | none | none | — | **no** access-control field |
| `2084:440` | `DARK_180d_Group_Create_Course_Shahad_202305767` | F09 | design-only, deferred | none | none | — | **no** course link |

**Six things kept apart, as they must be:** the **Figma frames exist** (named, node-id known, authored by
**M4 Shahad**, which is consistent with her owning F09); they are **not published** (no PNG, no JSON, excluded from every
commit — `docs/design/PUBLICATION-RECONCILIATION.md:52`); they are **deferred**, not rejected; they are **`design-only`**,
so they are **not screens** in the reference count; they carry **no approval** of any kind; and **nothing is implemented**
against them beyond `create(ownerName:)`.

**A recorded attribution conflict, not resolved here:** `docs/17-FIGMA-FEATURE-MAP.md:227` files `2057:470`, `2057:575`
and `2084:440` under **F16**, while `DEFERRED-REFERENCES-RESOLUTION.md` and the manifest frame names put them under **F09**.
Both records are preserved; the discrepancy is reported for the owner rather than silently merged.

**Live-existence limitation, stated:** these four were classified from the extraction evidence already in the repository.
**No live Figma read was performed in this pass** (no credentials), so "exists in the file today" is **not** independently
verified — only "exists in the recorded extraction" is. Consequently the creation flow remains **design-unevidenced for
implementation**: the code path exists, the screens are unpublished, and no acceptance may be written against a frame
nobody can open.

### `I08` group list · **IMPLEMENTED-UNVERIFIED**
`GroupListView` (5 funcs), `GroupListViewModel` (9 funcs: `memberCount`, `onlineCount`, `isLive`,
`create(ownerName:)` `:105`, `join(as me:)` `:130`).

### Group creation · **IMPLEMENTED-UNVERIFIED · DESIGN PUBLISHED = NO**
`GroupListViewModel.create(ownerName:)` writes a group through `GroupStore.add(_:)`; `L10n.groupCreate` exists. The
**four creation frames exist but are unpublished** — `950:137`, `2057:470`, `2057:575`, `2084:440`, all `design-only` and
`deferred` (see the reconciliation above). So the code path is ahead of the published design: **describe what the code
writes** (name, owner, membership), mark the visuals *pending design publication*, and **do not invent** the
"who can join" or "course attachment" states — frames `2057:575`/`2084:440` are recorded evidence that those fields were
drawn, but they have no specification, no approval and **no model fields** (`StudyGroup` has neither).

### `I09` join by code · **IMPLEMENTED-UNVERIFIED**
`GroupStore.group(withInviteCode:)` (`:37`) is the lookup seam; `GroupListViewModel.join(as me:)` (`:130`) is the write;
`joinError` is an **inline** error beside the field rather than a banner (`:31–32`). **Rule:** joining is idempotent —
verify the "already a member" guard. **Pass:** a duplicate join adds no second membership. **Fail:** two memberships.

### `I10` group board (+ `I10b` members, empty, maths variants) · **IMPLEMENTED-UNVERIFIED**
`GroupDetailView` (5 funcs), `GroupDetailViewModel` (8). Board items reuse `GroupResource`/`Core/Folders`; the two board
variants (`1692:135` empty, `1692:236` populated) are **production states of one screen**, not two screens.

### `I11` group chat · **IMPLEMENTED-UNVERIFIED**
`GroupChatViewModel` — `messages` sorted by `sentAt` (`:44`), `isEmpty` (`:47`), send enablement from the draft (`:50`),
and the stated design: *"a message is appended to the group and the group rewritten"* (local-first).
**Boundary:** **F16 owns moderation** — the tombstone is M5's; do not render a hidden message here.

### `I12`/`I13`/`I14` live quiz, lobby and leaderboard · **PARTIAL — this is the "sample vs realtime" line**
- `LiveQuizSession.swift` states it plainly: your own answering is **real**, **other players are simulated
  deterministically** (`:11–13`, `simulated accuracy` `:59`), and **sessions are not persisted**.
- **`TODO(M4 · F09)` at `:16–18`** is therefore accurate: `resync()` is missing, with the code's own *Done when*
  ("a `resync()` re-reads the answers and leaderboard, and a test drives a [reconnect]").
- **`U9`** (host disconnect, late join, early termination) is **open** — the leaderboard numbers must not be described as
  real-time results.
- **Pass:** one accepted answer per participant per question (idempotency). **Fail:** a resubmission double-counts.

### `M13` group dashboard · **MISSING (no frame, no code)** · `BLOCKED-DEPENDENCY` on F07's dashboard shell.

### Presence seam · **MISSING — the second self-declared marker**
`TODO(M4 · F09)` at `StudyGroup.swift:34`: a `PresenceProvider` protocol so member presence comes from a seam rather than
from the simulated `onlineCount`. The code's *Done when* names the protocol and a test. **Do not** wire real presence
without a backend (`U9`); the protocol is the seam that makes it possible later.

**Preserve:** `GroupStore.group(withInviteCode:)` as the single code lookup (a server index replaces it later);
`GroupMessage`'s shape (F16 extends it with `hiddenAt`/`hiddenBy`/`hiddenReason`/`pinnedBy` — **C-11**, M5's);
`Core/Folders` sharing with F08. **Never** write a second quiz scorer (F05 owns scoring) and **never** edit
`Core/Groups/Moderation` (F16).

**Not inspected:** `LiveQuizView`/`LiveQuizViewModel` bodies beyond their surfaces, `GroupDetailView` body,
`FileGroupStore`/`InMemoryGroupStore` bodies.