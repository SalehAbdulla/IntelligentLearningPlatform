# F09 · Group Revision Spaces — SwiftUI developer handover

> **Developer:** M4 Shahad Abdulla (`202305767`) · **Primary tester:** **M1 Saleh** (`docs/02` §7)
> **Handover status: Handover Prepared — Visual Verification Pending.** All 7 dark frames and 7 archived light frames are verified and exported (§3–§4); **no runtime evidence exists**. Nothing here is a `Verified Pass`.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) §I · **Index:** [README](README.md)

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
