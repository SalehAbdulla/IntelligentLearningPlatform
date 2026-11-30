# F16 · Admin-Moderated Group Chat — SwiftUI developer handover

> **Implementation owner:** **M5 Fatema** · **Primary tester:** **M2 Mohammed** (doc 02 §2.3)
> **Historical authorship:** the `N` frames (`142`–`147`, `…_Saleh_202300540`) are **M1 Saleh's**; the two supplementary frames (`181`, `182`, `…_Fatema_202304804`) are **M5's own**; the third supplementary frame (`142b`, `…_Tasbeeh_202305409`) is **M3 Tasbeeh's**, derived from Saleh's `142` and named by the person who drew it. Code in `Core/Groups/Moderation` is M5's; `Core/Groups/StudyGroup.swift` and `Features/Groups/*` are **M4 Shahad's** (F09) and are **read, never rewritten** here.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) Group N · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · dark `83:2` · light (archived) `1:4` · exports [`docs/design/f16/`](../design/f16/)
> **Status:** 🟡 **Handover Prepared — runtime NOT RUN.** **15** design references exported at 2× (780 × 1688): **6 canonical dark (N01–N06) + 6 archived light (N01–N06) + 3 supplementary dark (142b, 181, 182)**. The former "no dark N01" evidence gap is **closed** (§2, T-F16-01): the dark banner frame `163:2` was recovered, repaired and re-parented into `Section 1`, and is now the canonical N01 reference. **Prototype connectors were read on 2026-11-26 and the six screens passed a user-run Present Mode checklist 6/6** (§3.0) — that is *interaction* evidence, not runtime, server or enforcement evidence. No build, no device pass.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §13.
## 1. Feature card

| | |
|---|---|
| **Feature** | F16 — Admin-Moderated Group Chat |
| **Role** | Student (member) · Admin (moderator) |
| **Main task** | Keep a group chat continuously moderated: an admin is **always** in the space, and every moderation action is visible, reasoned and logged |
| **Documented flow (doc 02 §6)** | 1 Open a group's chat · 2 presence banner + shield badge render · 3 Post and read messages · 4 Moderator pins an announcement · 5 Long-press → Hide / Delete / Pin / Flag · 6 Reason captured · 7 Message replaced by a tombstone · 8 Action written to the append-only audit log |
| **Documented edge cases (doc 02 §4)** | Owner tries to remove or demote the moderator (refused, reason shown) · moderator hides a message while a member is typing · member muted or slow-mode on · moderation taken offline (queues, resolves on reconnect) · reporting an already-hidden message |
| **Screens** | **6 canonical** (N01–N06) + **3 supplementary** (142b moderator-info overlay, 181 report, 182 message actions) |
| **Code folders** | `Core/Groups/Moderation` **1 file, 262 lines** · `Features/Groups` **8 files (F09's; two are extended)** |
| **Tests** | `GroupModerationTests`-style coverage referenced by the model's own TODOs; **none executed** |
| **Data** | `groups/{id}/messages/{msgId}` (+`hiddenAt`, `hiddenBy`, `hiddenReason`, `pinnedBy`), `groups/{id}/moderation/{actionId}`, `groups/{id}/members/{uid}`, `auditLog/{id}` |

## 2. Screen inventory — verified frames and exports

All IDs and names were read from Figma by node traversal on 2026-11-25.

| Code | Exact frame name | Node ID | Mode | Export file | Tier |
|---|---|---|---|---|---|
| **N01** | `DARK_142_GroupChat_Moderator_Presence_Banner_Saleh_202300540` | **`163:2`** | dark | `N01-moderator-presence-banner-dark-163-2.png` | P0 |
| **N01** | `142_GroupChat_Moderator_Presence_Banner_Saleh_202300540` | `156:2` | archived light | `N01-moderator-presence-banner-light-archived-156-2.png` | P0 |
| **N01b** *(supplementary)* | `DARK_142b_Moderator_Info_Tasbeeh_202305409` | **`2306:11`** | dark | `N01b-moderator-info-sheet-dark-2306-11.png` | P1 |
| **N02** | `DARK_143_GroupChat_Message_Moderation_Menu_Saleh_202300540` | **`163:43`** | dark | `N02-message-moderation-menu-dark-163-43.png` | P0 |
| **N02** | — | `156:34` | archived light | `N02-message-moderation-menu-light-archived-156-34.png` | — |
| **N03** | `DARK_144_GroupChat_Hidden_Message_Placeholder_Saleh_202300540` | **`163:75`** | dark | `N03-hidden-message-placeholder-dark-163-75.png` | P0 |
| **N03** | — | `156:66` | archived light | `N03-hidden-message-placeholder-light-archived-156-66.png` | — |
| **N04** | `DARK_145_GroupChat_Moderation_Reason_Sheet_Saleh_202300540` | **`163:105`** | dark | `N04-moderation-reason-sheet-dark-163-105.png` | P1 |
| **N04** | — | `157:11` | archived light | `N04-moderation-reason-sheet-light-archived-157-11.png` | — |
| **N05** | `DARK_146_GroupChat_SlowMode_Muted_Notice_Saleh_202300540` | **`163:141`** | dark | `N05-slow-mode-muted-notice-dark-163-141.png` | P1 |
| **N05** | — | `157:47` | archived light | `N05-slow-mode-muted-notice-light-archived-157-47.png` | — |
| **N06** | `DARK_147_GroupChat_Moderation_Audit_Entry_Saleh_202300540` | **`163:175`** | dark | `N06-moderation-audit-entry-dark-163-175.png` | P1 |
| **N06** | — | `157:81` | archived light | `N06-moderation-audit-entry-light-archived-157-81.png` | — |
| **181** *(supplementary)* | `DARK_181_GroupChat_ReportMessage_Fatema_202304804` | **`950:184`** | dark | `N181-report-message-dark-950-184.png` | — |
| **182** *(supplementary)* | `DARK_182_GroupChat_MessageActions_Fatema_202304804` | **`950:220`** | dark | `N182-message-actions-dark-950-220.png` | — |

**Design-evidence gaps (recorded, not filled):** (a) ~~**no dark N01 reference was located**~~ — **closed 2026-11-26.** The dark banner frame exists at `163:2`; it had been occluded by a `SPEC_BLOCK` on the wrong page. It was restored, repaired and re-parented into `Section 1` without visual displacement, and `N01-moderator-presence-banner-dark-163-2.png` is now its canonical export. The archived light `156:2` is retained for parity only; (b) **no dark or light wireframe for the mute/slow-mode *moderator* controls** — N05 draws the member-side notice, not the control that sets it. This gap stands.

**Scope note:** 181, 182 and **142b** are **design evidence only** for 181/182; **142b is approved design with wired interactions** (§3.0) and is the reference for `T-F16-13`. Their implementation scope for 181/182 remains **pending F16-D4**; nothing in this file authorises building them.

## 3. Observed design evidence

**Method.** Layer trees read node-by-node on 2026-11-25; **prototype connectors were read and written on 2026-11-26**, and the six canonical screens then passed a **user-run Present Mode checklist 6/6** (recorded in §3.0). Reading a connector proves a *transition is wired*; it does **not** prove application behaviour, and a prototype tap is **not** a runtime or enforcement test.

### 3.0 Prototype evidence — read, written and user-verified (2026-11-26)

**All 14 pre-existing connectors were read.** Six N02/N03/N05 return connectors were repointed to the contextual origin; the N01 banner's own back still exits to F09.

| Screen | Verified in Present Mode (user-run) | Status |
|---|---|---|
| N01 `163:2` | banner, badge, pinned card, composer; ⓘ opens N01b; Done closes it; message tap → N02; banner tap → N05; back → F09 | **PASS (user-confirmed)** |
| N02 `163:43` | sheet over a dimmed chat; four actions legible; Delete in the destructive colour; back → N01 | **PASS (user-confirmed)** |
| N03 `163:75` | tombstone with reason + who/when; back → N01 | **PASS (user-confirmed)** |
| N04 `163:105` | reason list, selected-state contrast, audit-log disclosure; back → N02 (cancel) | **PASS (user-confirmed)** |
| N05 `163:141` | slow-mode banner + muted notice legible; disabled send; back → N01 | **PASS (user-confirmed)** |
| N06 `163:175` | four audit rows with legible action chips | **PASS (user-confirmed)** |

**What this 6/6 does not cover:** reason validation, Delete's reason step, Pin, Flag, slow-mode/mute enforcement, moderator-removal refusal, audit immutability, or any server behaviour. Those remain open (§12, §15).

**Earlier N01/N01b verification:** a separate nine-point Present Mode checklist on the banner and info overlay also passed 9/9 (badge without overlap, caption visible, messages legible, composer visible, ⓘ opens the overlay, Done closes it, message tap → N02, banner tap → N05, back → F09).

### N01 — Moderator presence banner (canonical dark `163:2`; archived light `156:2`)

`Chemistry 101` inline title **17 pt, centred**, back chevron and ⋮ menu each with a **44 × 44** hit area; a **334 × 68** banner on `primaryContainer` containing a 30 pt `primary` avatar disc with a 15 pt monogram and a **12 pt shield badge** on its bottom-trailing rim (the badge's ellipse clears the monogram box by 0.40 pt and overlaps the disc by 1.90 pt); the lines **`Moderated by Haetham`** and **`Admin is always in this space`** in `onPrimaryContainer` (10.11:1); a 20 pt `info.circle` with a 44 × 44 target; six member/own bubbles on `surfaceVariant`/`primary` at radius 14; a **334 × 54 `warning` pinned card** whose caption and title are `onAccent` (10.69:1); a 286 × 44 `surfaceVariant` composer with a 13 pt placeholder and a 44 pt `primary` send disc.
**Repairs recorded (2026-11-26):** the frame had been occluded by a `SPEC_BLOCK` on the wrong page; the spec block was **hidden, not deleted**, and remains a child of `163:2`. The frame is a direct child of `Section 1` (`509:2`) at local 6880,4700 = absolute 6780,4760, a **pure re-parent with byte-identical export** (`875f518b0a90671c5d2a708328a3092c…`, 424 708 B).
**Observed but not in doc 03:** the pinned announcement is inline in the message stream, **not** in the banner — so "the moderator is always there" and "the group has one announcement" are two separate visual devices.
**Former gap, now closed:** the plain-language reason the moderator cannot be removed is carried by **N01b** (below), not by the banner. The banner states the fact; the sheet states the reason.

### N01b — Moderator information overlay (supplementary, `2306:11`)

A bottom sheet over a dimmed N01, exported standalone at 2×. **390 × 204** at y 640: grabber 48 × 5; centred **`Moderator info`** 17 pt Semi Bold on `textPrimary`; trailing **`Done`** on `onPrimaryContainer` (11.96:1) with a 44 × 44 target; a 28 pt shield above a four-line body on `textSecondary` (11.47:1) reading *"A platform administrator is always present to keep this group safe and moderated. This moderator cannot be removed from the group."*; 56 pt bottom safe area; sheet radii 24/24/0/0.
**Interactions (written and user-verified):** `2306:10` (`Hit area · Moderator info`, 44 × 44) → **Open overlay** `2306:11`, move-in from bottom, 0.3 s; `2306:16` (`Hit area · Done`, 44 × 44) → **Close overlay**.
**Known prototype limitation:** native background dimming, outside-click dismissal and overlay positioning are **getter-only** on the available host, so the frame carries no scrim and dismissal outside the sheet is unavailable in the prototype. This is an **editing-API limitation, not an approved design decision** — do not cite the dim as designed behaviour.
**Copy status:** the explanatory sentence is **approved verbatim** but still needs an `L10n` key in `en` + `ar` (`T-F16-13`).
**What it is not:** explanatory UI. It does **not** enforce moderator permanence; the guarantee remains the written rule plus `canRemoveModerator() == false`, neither executed (§5.1).

### N02 — Message moderation menu (`163:43`)

Full-screen scrim + a 390 × 416 sheet from y = 428: title `Message options`; four 334 × 62 rows, each with a **consequence sentence** — `Hide for everyone` / `Members see a tombstone with your reason`; `Delete` / `Removes it for everyone, permanently`; `Pin to board` / `Makes it the group announcement`; `Flag to admin` / `Raises it to the moderation queue`; footer `Only the moderator sees these options.` Behind the sheet: a message `Selling answers for the midterm` in a 262 × 46 bubble.
**Observed:** the sheet is drawn over **an offending message**, and the reason sheet (N04) is the next step — the two are a pair.
**Note:** the frame's scrim covers the chat, so the member-side long-press menu is *not* in this frame; that is what supplementary 182 draws.

### N03 — Hidden message tombstone (`163:75`)

Scrim-free chat: bubbles `Bubble · Sara`, `Bubble · You`, `Bubble · Ali`; a 306 × 76 tombstone containing **`Removed by a moderator`**, **`Reason: unsafe content`** and **`Haetham · 14:02`**; a typing indicator (`Typing indicator` + three dots) directly under the tombstone; composer at the bottom.
**Observed:** the tombstone keeps **who** and **when**, and the typing indicator sits adjacent — so the "moderator hides while a member is typing" edge case in doc 02 §4 is *visually anticipated* here. It is not implemented anywhere in code.

### N04 — Reason sheet (`163:105`)

Sheet from y = 300: **`Why remove this message?`**; **`The reason is shown to the group and kept in the log.`**; four 334 × 52 option rows with radio circles — `Spam or advertising`, `Off-topic`, `Unsafe or harmful` (**radio filled in the drawing**), `Other - needs a note`; a free-text field `Add a note (optional)`; primary `Hide for everyone`; footer **`Recorded in the audit log with your name and the time.`**
**Observed vs code:** the model's `ModerationReason` is exactly `{spam, offTopic, unsafe, other}` — the four rows map 1:1. The frame says the note is *optional*; the model **requires** a note for `other` (`ModerationPolicy.requiresNote`). The model is stricter: keep the model, and make the label read "Add a note (required for Other)".

### N05 — Slow mode and mute notice (`163:141`)

A 334 × 66 banner **`Slow mode is on`** / `You can post again in 30 s` with a countdown pill `0:30`; a second 334 × 96 notice **`You are muted`** / `A moderator muted you for 1 hour. You can still read the chat.` with a `Notice · meta` line; a composer replaced by a **disabled** field reading `Muted until 15:30` beside a send disc.
**Observed:** the restriction is *explained before it is enforced*, and the composer is visually disabled — not silently failing.

### N06 — Moderation audit entry (`163:175`)

`Moderation log` with a download icon; **`Every action taken in this group, newest first.`** Four 334 × 82 rows, each with a status chip (`HIDDEN`, `PINNED`, `FLAGGED`, `HIDDEN`), a target (`Message by Sara/Ali/Omar/Noor`), a reason (`Unsafe or harmful`, `Exam announcement`, `Off-topic`, `Spam or advertising`) and an actor+time (`Haetham · 14:02/13:40/11:05/09:12`); footer **`Append-only, nothing here can be rewritten`**.
**Observed:** PINNED rows carry a **reason** ("Exam announcement") — so pinning is treated as a moderated action with an explanation, which the model supports (`reason` is required on every `apply`).

### 181 — Report message (supplementary, `950:184`)

Scrim + sheet from y = 300 with a grabber; `Sheet title`; a `Message preview` card (name + body); `Section Reason`; **four** radio reason rows; `Primary CTA`. All copy except structural labels is **placeholder** — the frame fixes the *shape* of a member-side report sheet, not its words.

### 182 — Message actions + moderator card (supplementary, `950:220`)

Scrim + sheet from y = 360; `Sheet title`; four generic `Action row`s; then **`Section Moderator`** with a 334 × 100 card containing **`Mute`**, **`Slow mode`** and a note.
**Observed:** this is the only frame that draws the **moderator's mute/slow-mode controls** — the control N05's member-side notice is the result of. It is M5's own design (2026-11-25) and is **supplementary**: F16-D4 decides whether it enters scope. Until that decision, the controls it draws have **no canonical screen**.

## 4. Existing code (verified at `bff7759`)

**`Core/Groups/Moderation/GroupModeration.swift` — 262 lines, one file, fully read.** It is a *model and policy* file with no UI and no store.

| Symbol | What it is | Notes |
|---|---|---|
| `GroupModerator` | `id`, `displayName`, `isSystemAdmin` (default `true`) | Modelled separately from `GroupMember` (F09's type) so permanence is not a flag on someone else's model |
| `ModerationActionKind` | `.hide .delete .pin .flag` | Carries a TODO to add localised titles + consequence copy in the same commit as the catalogue |
| `ModerationReason` | `.spam .offTopic .unsafe .other` | 1:1 with N04's four rows |
| `ModerationAction` | `id kind messageId moderatorUid reason note? at` | The local mirror of `groups/{id}/moderation` |
| `ChatModerationError` | `.notTheModerator`, `.reasonRequiresNote` | Deliberately **not** mapped to `AppError` yet, because mapping without the keys would print hard-coded English inside an Arabic app |
| `ChatModerationState` | `moderator`, `hidden[messageId: ModerationReason]`, `pinnedMessageId?`, `actions[]`; `isHidden`, `hiddenReason(for:)`, **`visibleBody(of:)`**, `apply(…) throws -> ModerationAction` | `visibleBody(of:)` is the single gate that decides whether a body renders — the intended tombstone seam |
| `ModerationPolicy` | `canRemoveModerator() -> false`, `canDemoteModerator() -> false`, `mayModerate(uid:state:)`, `requiresNote(reason:)` | Permanence is expressed as a function that returns `false`, so the answer is reviewable |

**What is *not* in the model:** slow mode, mute (any duration), message reporting, a flag queue hand-off, and any store/persistence (`Core/Groups` has `GroupStore` for groups, not for moderation state). Each of these is drawn in a frame (N05, 181, 182) but has **no type**.

**UI — `Features/Groups` (8 files, M4's F09 code) in the baseline:** `GroupChatView`/`GroupChatViewModel`, `GroupListView`/VM, `GroupDetailView`/VM, `LiveQuizView`/VM. A keyword sweep of `Features/Groups` for `Moderation`/`moderat` returns **no matches in the baseline**, so in this tree no chat screen renders a tombstone, a menu, a reason sheet or a log.

**But the screens exist on Fatema's published branch.** `origin/feat/F17-recall-space` (tip `0fe41b9`) adds, on top of an unmodified baseline:

| File | Lines | Status |
|---|---|---|
| `Features/Groups/Moderation/ModeratorPresenceBanner.swift` | 103 | **Implemented, not integrated** (N01) |
| `Features/Groups/Moderation/ModerationSheet.swift` | 301 | **Implemented, not integrated** (N02/N04) |
| `Features/Groups/Moderation/HiddenMessageTombstone.swift` | 113 | **Implemented, not integrated** (N03) |
| `Features/Groups/Moderation/ModerationCopy.swift` | 84 | **Implemented, not integrated** (copy for the above) |
| `Core/Groups/Moderation/ChatModerationStore.swift` + `File` (115) + `InMemory` (56) | 286 | **Implemented, not integrated** (persistence seam behind N06) |
| `GroupChatView.swift` (339) / `GroupChatViewModel.swift` (327) — **M4's files, modified** | +/− | **Chat integration implemented, not integrated** |
| `Features/Groups/Moderation/…` is **absent from `Core/Groups/Moderation/GroupModeration.swift`'s own file** — the model is unchanged | — | Model already in baseline |

**Therefore:** N01–N05 have working implementations waiting to be integrated; **N06 has a store and tests but no dedicated log view**; **slow mode, mute and escalate have no type anywhere**; and **local file persistence is not server enforcement** — the authoritative record is `groups/{id}/moderation` under the rules, which remain unexecuted.


**Reachability:** `GroupChatView` is F09's screen and is reached from the group detail (not re-traced here). F16 adds *into* it; it does not own the navigation.

## 5. Rules: membership permanence, hidden messages, actions, audit

| Concern | Rule | Where | Status |
|---|---|---|---|
| **Moderator membership** | A `members/{uid}` document whose `role == 'moderator'` refuses **every** update and delete — `(isAdmin() \|\| owner) && !isModerator()` — so even an admin cannot remove or demote it | `backend/firestore.rules` §`groups/{groupId}/members` | **static rule**, not executed |
| **Hidden message** | A member may edit **their own** message only if `hiddenAt/hiddenBy/hiddenReason/pinnedBy` are untouched (`touchedModerationFields()`), so an author cannot un-hide what a moderator hid | same file, `messages/{messageId}` | **static rule**, not executed |
| **Moderation log** | create only by a signed-in **admin** writing `moderatorUid == uid()`; update and delete **false**; members may read | `moderation/{actionId}` | **static rule**, not executed |
| **Client mirror** | `ModerationPolicy.mayModerate` throws `.notTheModerator`; `requiresNote(.other)` throws `.reasonRequiresNote`; `visibleBody` returns `nil` for hidden | `GroupModeration.swift` | **in code**, not executed |
| **Tombstone not deletion** | `hide` and `delete` both record the message id in `hidden` and append an action; the body is suppressed, never removed from the record | `ChatModerationState.apply` | in code |
| **One pin** | `pinnedMessageId` is a single optional, not a set | `ChatModerationState` | in code |
| **Slow mode / mute** | member is told "you can post again in 30 s" / "muted for 1 hour" | N05 (design only) | **no rule, no type, no code** |

### 5.1 The immutability claim, stated precisely

The repository argues — in `GroupModeration.swift`'s header and in `firestore.rules` — that moderator permanence is enforced **server-side**, and that an admin bypass is deliberately omitted from the rule. Both statements are **true of the written rule**. They are **not** runtime evidence:

- nothing in this pass deployed the rules, ran the emulator suite, or attempted a write;
- `backend/rules-tests/firestore.rules.test.mjs` exists and its result is **NOT RUN**;
- the shipping app keeps moderation state in memory/on-device (`ChatModerationState` has no store), so **a client-side refusal proves nothing about what a server would allow**.

**Do not claim that client write denial proves privileged server immutability.** The defensible claim is: *"the permanence guarantee is written down twice — as a rule that refuses the write and as a function that returns `false` — and neither has been executed in this pass."*

## 6. States, MVVM mapping and dependencies

| Screen | Loading | Empty | Error | Success |
|---|---|---|---|---|
| N01 | banner skeleton | no moderator → **screen must not render** (a chat with no moderator is the state the feature prevents) | stale banner → refresh on focus | banner + pinned announcement |
| N02 | n/a | n/a | `.notTheModerator` → action hidden, not a dead row | action sheet |
| N03 | n/a | n/a | reason missing for `other` → refused | tombstone with reason + actor + time |
| N04 | n/a | n/a | refusal rendered in EN and AR | action committed once |
| N05 | n/a | countdown reaching zero → banner disappears | expired mute → composer re-enabled | composer re-enabled with the remaining time stated |
| N06 | log load | "No moderation actions yet" | retry | rows newest-first, append-only |

**MVVM mapping (target):** `Features/Groups/Moderation/Views/` ← `ModeratorPresenceBanner`, `MessageModerationMenu`, `ModerationReasonSheet`, `ModerationLogView` · `ViewModels/` ← a `GroupChatViewModel` extension (the F16 seam) + a `ModerationLogViewModel` · `Models/` ← **stay in `Core/Groups/Moderation`** (`ChatModerationState` is read by both the chat and the log) · `Services/` ← a `ModerationStore` protocol **only if** persistence is added (F16-D2); otherwise the state stays in memory.

**Injected via `AppContainer`:** `groups` (F09's `GroupStore`), `session` (`AppRole`/uid for `mayModerate`), and — if F16-D2 chooses persistence — a `ModerationStore`. Nothing is constructed inside a view.

**Cross-feature contracts:** **F09** (`GroupChatView`/VM are extended, never rewritten; `GroupMessage` is read, never changed) · **F12** (K04 receives `flag`ped messages; the same `AuditAction` vocabulary) · **F01** (`AppRole.admin` decides `isSystemAdmin`) · F14 (a mute notice is not a push).

**Input validation (proposed unless the frame draws it):** a moderation action needs a reason; `other` additionally needs a non-empty note after trimming (`ModerationPolicy.requiresNote`); the note is trimmed and stored as `nil` when empty; a rating-style double tap must not commit twice (idempotent `apply`); a member's report needs a reason but never reveals a moderator's private note.

**Navigation and integration (proposed — no prototype connector data was read):**

| Screen | Entry | Exit |
|---|---|---|
| N01 | F09's group chat (`GroupChatView`) opening for a group that has a moderator | thread stays; `⋮` → group options · back → group detail |
| N02 | long-press a message **as the moderator** (the sheet is drawn over an offending message) | `Hide` / `Delete` / `Pin` → **N04** for the reason · `Flag` → F12's K04 queue · dismiss → N01 |
| N03 | the chat after a hide/delete, and any later visit | the thread continues below the tombstone · composer stays usable |
| N04 | N02, and the `Edit` path of a pin | confirm → back to the thread with the tombstone/pin applied once · cancel → N02 |
| N05 | entering a chat while slow mode or a mute is in force (the restriction itself is set from the moderator card drawn in supplementary **182**, pending F16-D4) | countdown ends → composer re-enables in place |
| N06 | the chat's `⋮` menu → `Moderation log` | export · back → chat |

## 7. Offline, localisation, RTL, accessibility

- **Offline.** doc 02 §4 requires a moderation action taken offline to "queue and resolve on reconnect". **No queue exists** — `ChatModerationState` is in memory. Until F16-D2 rules, an offline action must be refused with copy that says so, or persisted locally with an explicit "will sync" marker. Claiming sync without a queue is the fail case.
- **Localisation.** The four action titles and four consequence sentences, four reason labels, the tombstone line, the slow-mode/mute notices and the log's status chips are **all new keys**; they must land in `en` and `ar` in the same commit (`tools/check-strings.py`, 960 × 2 today). `ChatModerationError` stays unmapped until those keys exist — the model states that reason itself, and it is correct.
- **RTL.** Bubbles, the tombstone's `who · when` line and the log's status chip must mirror; the countdown pill must not mirror its numerals.
- **Accessibility.** A tombstone reads as **one** element: "Message removed by a moderator, reason unsafe content, Haetham, 14:02". The presence banner must not be re-announced on every scroll. The disabled composer exposes "muted until 15:30" as its accessibility value, not only as grey styling.

## 8. Security requirements (separate from feature behaviour)

| ID | Requirement | Evidence today |
|---|---|---|
| **SEC-F16-01** | The moderator document cannot be updated or deleted by anyone, including an admin | rule written; **not executed** |
| **SEC-F16-02** | A hidden message's moderation fields cannot be changed by its author | rule written; **not executed** |
| **SEC-F16-03** | The moderation log is append-only and readable by members (transparency) | rule written; **not executed** |
| **SEC-F16-04** | Only the moderator may call `apply`, enforced server-side, not only by `mayModerate` | client check in code; **server check not executed** |
| **SEC-F16-05** | A reason of `other` without a note is refused before storage | client check in code; server-side equivalent **absent** |
| **SEC-F16-06** | Slow mode and mute are enforced server-side (a client timer is not enforcement) | **nothing exists** |
| **SEC-F16-07** | A member can report a message without seeing a moderator's private notes | no type, no rule (supplementary 181 only) |

## 9. Tasks — `T-F16-01…T-F16-13`

| ID | Type | Screens | Readiness | Change | Blocked by |
|---|---|---|---|---|---|
| T-F16-01 | **design evidence** | N01 | **closed 2026-11-26** (design-evidence scope only) | obtain or draw a **dark** N01 reference; until then derive the banner from dark tokens and record the derivation | — (**not** an implementation blocker) |
| T-F16-02 | impl | N01 | ready | `ModeratorPresenceBanner` bound to `state.moderator`; never render without one | — |
| T-F16-03 | impl | N02 | ready | long-press action sheet for the moderator only, with per-action consequence copy | — |
| T-F16-04 | impl | N04 | ready | reason sheet; `other` requires a note; refusal in EN + AR | — |
| T-F16-05 | impl | N03 | **blocked** | render `visibleBody(of:)`; tombstone with reason/actor/time; wire into `GroupChatView` | F16-D2 |
| T-F16-06 | impl | N06 | **blocked** | `ModerationLogView` from `state.actions`, newest-first, with export | F16-D2 |
| T-F16-07 | impl | N05 | **blocked** | slow-mode countdown + mute notice + disabled composer | F16-D3 |
| T-F16-08 | impl | — | **blocked** | slow-mode / mute **controls** (drawn only in supplementary 182) | F16-D4 |
| T-F16-09 | impl | — | **blocked** | persistence: a `ModerationStore` mirroring `groups/{id}/moderation` | F16-D2 |
| T-F16-10 | impl | all | ready | localisation keys for every new string, in both catalogues | — |
| T-F16-11 | **verify** | all | **blocked** | run the rules emulator suite (permanence, hidden-field immutability, append-only) and record the result | F16-D2 |
| T-F16-12 | impl | 181 / 182 | **blocked** | member-side report + message actions — **only if** F16-D4 admits them | F16-D4 |
| T-F16-13 | impl | **N01b** | **partial** | `ModeratorInfoSheet` as a native SwiftUI `.sheet` on N01b `2306:11`: grabber, centred `Moderator info`, trailing `Done`, the approved four-line copy, 56 pt bottom inset; `Done` and swipe-to-dismiss; `en` + `ar` keys; AX5 + VoiceOver (one announced dialog); proven **explanatory only** — never described as permanence enforcement | T-F16-02 integration (entry point) · T-F16-10 (copy keys) |

**On T-F16-01 (closed 2026-11-26):** the dark N01 reference was **not** missing — the frame existed at `163:2`, occluded by a `SPEC_BLOCK` on a different page. It is now restored, repaired, exported as `N01-moderator-presence-banner-dark-163-2.png` and re-parented into `Section 1` with zero displacement. The task is retained as a traceability row, **not** as an open gap.

**Task origins.** F16 had **no handover before the M5 review**, so all thirteen IDs are **newly authored**; twelve map to doc 02 §6 plus the gaps §3 records, and **T-F16-13** was added on 2026-11-26 when N01b became an approved, interaction-verified supplementary screen. **T-F16-01 is a documentation/design-evidence item, not an implementation task** — it is counted separately, is **now closed**, and is *not* a blocker. No F16 task is `orig`.

**Status and readiness (authoritative; supersedes the `ready`/`blocked` column above).**

| ID | Status | What exists | Readiness |
|---|---|---|---|
| T-F16-01 | **I** | dark N01 `163:2` recovered, repaired, exported, re-parented | **Closed 2026-11-26** — retained as a traceability row, not an open gap |
| T-F16-02 | **B** | `ModeratorPresenceBanner.swift` on the branch | **Awaiting integration approval** |
| T-F16-03 | **B** | `ModerationSheet.swift` (four actions with consequences) | Awaiting integration approval |
| T-F16-04 | **B** | reason rows + `ModerationCopy`; `other`-needs-note enforced by the model | Awaiting integration approval |
| T-F16-05 | **B** | `HiddenMessageTombstone.swift` + chat integration + 12 tests | Awaiting integration approval |
| T-F16-06 | **D** | store + tests on her branch, **no log view**; `ChatModerationState.actions` exists in the baseline | **Partially actionable** — the view may be *prepared* against `ChatModerationState.actions`; wiring and acceptance wait for the store's integration (`F16-D2`) |
| T-F16-07 | **D** | no slow-mode/mute type, notice or state | Ready for implementation (member-side notice) |
| T-F16-08 | **D** | only supplementary frame 182; no type, no rule | **Awaiting product decision** (F16-D4) |
| T-F16-09 | **B** | `FileChatModerationStore` + 10 store tests | Awaiting integration approval |
| T-F16-10 | **C** | `ModerationCopy` exists; catalogue parity unverified | Ready for implementation |
| T-F16-11 | **I** | rules suite present, never executed | Partially actionable (run it now) |
| T-F16-12 | **D** | — | **Awaiting product decision** (F16-D4) |
| T-F16-13 | **C** | N01b design, copy and both interactions on `2306:11`; **no SwiftUI sheet** | **Partially actionable** — design complete; blocked by T-F16-02 integration (entry point) and T-F16-10 (copy keys) |

**What each `B` does not prove.** The banner existing does not prove N01 renders without a moderator elsewhere; the tombstone file does not prove N03's reason, actor and time appear; the store does not prove the log survives while the chat is offline; and none of it proves the **server** refuses an un-hide. Those are §10 pass/fail demonstrations, not file counts.


## 10. Per-screen pass / fail scenarios

| Screen | Pass scenario | Fail scenario |
|---|---|---|
| **N01** | a member opens the chat → banner names the moderator and states the admin is always present | banner missing · banner names a non-admin · the group owner can remove the moderator from any screen |
| **N02** | moderator long-presses another member's message → four actions with consequences | a non-moderator sees the sheet · `Delete` removes the record with no tombstone |
| **N03** | hide → the body is replaced by the tombstone with reason + actor + time; a member typing still sees the tombstone appear | the message disappears with no trace · the author un-hides it · the reason is blank |
| **N04** | choose `Other` with no note → refused; with a note → committed once and logged | action commits twice on double tap · reason is not shown to the group |
| **N05** | slow mode on → countdown then composer re-enables; muted → composer disabled with the end time | composer accepts a post while the timer runs · the notice never clears |
| **N06** | every action appears newest-first with actor, target, reason, time; a pinned row carries its reason | a row can be edited or deleted · the log lives only on the moderator's device |
| **181/182** *(if in scope)* | member reports a message; moderator mutes / sets slow mode from the action sheet | report reaches no queue · mute applies only locally |
| **N01b** | tap the banner's ⓘ → the sheet states the moderator is permanent and explains why; `Done` dismisses | the sheet is absent · it claims the *removal was attempted* · it is described as the enforcement of permanence rather than its explanation |

## 11. Tests

**Required:** `canRemoveModerator()` and `canDemoteModerator()` return `false` (already expressible) · `apply` throws `.notTheModerator` for a non-moderator · `apply(.other)` with no note throws `.reasonRequiresNote` · `visibleBody(of:)` returns `nil` after hide and after delete · `pinnedMessageId` holds exactly one id after two pins · the log grows by exactly one action per call · a full **hide → read-back through the view model** test (the model's own DoD) · rules-emulator tests for SEC-F16-01/02/03 · one negative test per §10 fail row.

## 12. Pending decisions and Definition of Done

| ID | Decision | Evidence in the repository | Blocks |
|---|---|---|---|
| **F16-D1** | *Not in the current open register.* The open IDs run **D2–D4**; the gap is preserved so existing references stay valid, and its status is **unverified** in this pass — it is **not** silently re-used or re-numbered | — | — |
| **F16-D2** | **Reuse Fatema's moderation store**; distinguish **local persistence** (the file store, a demo cache) from the **authoritative server record** (`groups/{id}/moderation` + `messages` moderation fields) and from **enforcement** (the rules, unexecuted) | `docs/02` F16 data column; `docs/05` line 33 (*auditLog — CF only*); `backend/firestore.rules` §`groups`; branch files `ChatModerationStore`/`File`/`InMemory` | T-F16-05, T-F16-06, T-F16-09, T-F16-11 |
| **F16-D3** | **Retain slow mode and mute handling** — the member-side notice is an approved edge case; do not remove approved functionality | `docs/02` F16 edge case *"member is muted or slow-mode is on"*; `docs/03` **N05** | T-F16-07 |
| **F16-D4** | **Admit supplementary frames 181 and 182 as completions of existing edge cases** (report a message; mute / slow-mode control). Design evidence is preserved either way; **formal inventory inclusion remains pending Saleh's approval** | `docs/02` F16 edge cases *"reporting a message that is already hidden"* and the mute/slow-mode case; frames `950:184` / `950:220` named `…_Fatema_202304804`; not in doc 03's 154 | T-F16-08, T-F16-12 |
| **F16-D5** | **Audit vocabulary — distinguish `DELETED` from `HIDDEN`.** The two actions are distinguishable even though both suppress the body; N06's chip set is HIDDEN / PINNED / FLAGGED with **no DELETED**. Recommendation: add the fourth state. **Do not fabricate an audit event or re-label existing rows before approval** — `163:175` still carries two HIDDEN rows | `ChatModerationState.apply` records hide and delete identically in `hidden`; doc 03 N06 requires the *action* per row; frame `163:175` | T-F16-06 |

**Not a deferral.** Slow mode and mute stay in scope; what remains open is *how* the restriction is enforced (F16-D2's rules path), not *whether* the learner is told about it. A client-side countdown is presentation, not enforcement, and must never be described as the latter.

**Definition of Done:** builds on Simulator and device · `check-strings` + `check-tokens` pass · every N-screen's pass **and** fail scenario demonstrated · **rules emulator executed** (the only acceptable basis for the permanence claim) · Arabic RTL verified · AX5 + VoiceOver walked · dark **and** approved light, with the dark N01 reference **obtained and exported** on 2026-11-26 · screenshots filed · M1's frame authorship and M4's `Features/Groups` code untouched · the supplementary screens either implemented under F16-D4 (181/182) and T-F16-13 (142b) or listed as evidence only.

## 13. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F16`. Specifications: `docs/design/specifications/f16/`.

### 13.1 Verified references (9)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| N181 | `950:184` | `DARK_181_GroupChat_ReportMessage_Fatema_202304804` | `N181-report-message-dark-950-184.png` | `6c2555b7f6a1` | `DARK-181-GroupChat-ReportMessage-Fatema-202304804__950-184.json` | supplementary | unchanged | C05 |
| N182 | `950:220` | `DARK_182_GroupChat_MessageActions_Fatema_202304804` | `N182-message-actions-dark-950-220.png` | `898c82956cac` | `DARK-182-GroupChat-MessageActions-Fatema-202304804__950-220.json` | supplementary | unchanged | C05 |
| N02 | `163:43` | `DARK_143_GroupChat_Message_Moderation_Menu_Saleh_202300540` | `N02-message-moderation-menu-dark-163-43.png` | `1880630065f5` | `DARK-143-GroupChat-Message-Moderation-Menu-Saleh-202300540__163-43.json` | canonical | unchanged | — |
| N03 | `163:75` | `DARK_144_GroupChat_Hidden_Message_Placeholder_Saleh_202300540` | `N03-hidden-message-placeholder-dark-163-75.png` | `3a38561f5be7` | `DARK-144-GroupChat-Hidden-Message-Placeholder-Saleh-202300540__163-75.json` | canonical | unchanged | — |
| N04 | `163:105` | `DARK_145_GroupChat_Moderation_Reason_Sheet_Saleh_202300540` | `N04-moderation-reason-sheet-dark-163-105.png` | `120e11d405b9` | `DARK-145-GroupChat-Moderation-Reason-Sheet-Saleh-202300540__163-105.json` | canonical | unchanged | — |
| N05 | `163:141` | `DARK_146_GroupChat_SlowMode_Muted_Notice_Saleh_202300540` | `N05-slow-mode-muted-notice-dark-163-141.png` | `3e38531c0972` | `DARK-146-GroupChat-SlowMode-Muted-Notice-Saleh-202300540__163-141.json` | canonical | unchanged | — |
| N06 | `163:175` | `DARK_147_GroupChat_Moderation_Audit_Entry_Saleh_202300540` | `N06-moderation-audit-entry-dark-163-175.png` | `d0e1d13428cc` | `DARK-147-GroupChat-Moderation-Audit-Entry-Saleh-202300540__163-175.json` | canonical | unchanged | — |
| N01 | `163:2` | `DARK_142_GroupChat_Moderator_Presence_Banner_Saleh_202300540` | `N01-moderator-presence-banner-dark-163-2.png` | `875f518b0a90` | `DARK-142-GroupChat-Moderator-Presence-Banner-Saleh-202300540__163-2.json` | canonical | unchanged | — |
| N01b | `2306:11` | `DARK_142b_Moderator_Info_Tasbeeh_202305409` | `N01b-moderator-info-sheet-dark-2306-11.png` | `d6d54bd9930c` | `DARK-142b-Moderator-Info-Tasbeeh-202305409__2306-11.json` | supplementary | unchanged | — |

All 9 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 13.2 What changed against the previous design

No new or changed references: all 9 frames (6 canonical + 3 supplementary: N01b, N181, N182) are byte-identical.

### 13.3 Task continuation (no new task ids)

The task ids already used in this handover are **unchanged** — 5 found: `F16-D1`, `F16-D2`, `F16-D3`, `F16-D4`, `F16-D5`. This sync adds **no** new id, subtask or part.

Where §13.5 adds a state, extend **the task that already owns that screen** rather than opening a new
one: the screen listed in the group label is the anchor, and the existing task for that screen keeps its id, its
acceptance line and its commit scope.

### 13.4 Implementation guidance (SwiftUI)

- N01b/N181/N182 stay supplementary — they are not additional N-screens and must not be counted as such.
- **Preserve:** The six moderation screens and the three supplementary sheets; the protégé evidence recorded in this handover stands unchanged.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 13.5 States, navigation and validation

No state, navigation, validation or business rule changed for this feature: the sections above stand as
written. The verified references exist so an agent can measure copy and spacing from the specification
rather than from a screenshot.

### 13.6 Acceptance scenarios for the newly published frames

No new frame requires a new scenario. Re-run the pass/fail scenarios already listed above for this feature.

### 13.7 Unresolved and flagged

- C05 — frames `950:184` / `950:220` carry an author suffix not on the roster; authorship is preserved as drawn and nothing is renamed.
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
4. **Existing implementation and history.** **21 files indexed** · **3** self-declared markers (`GroupModeration.swift:68`, `:129`, `:256`) · **18 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. The other 18 files are **not** thereby complete. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 9 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 9 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `N01` | `163:2` | canonical / unclassified | PENDING_REVIEW | `N01-moderator-presence-banner-dark-163-2.png` | `DARK-142-GroupChat-Moderator-Presence-Banner-Saleh-202300540__163-2.json` |
| `N01b` | `2306:11` | supplementary / unclassified | PENDING_REVIEW | `N01b-moderator-info-sheet-dark-2306-11.png` | `DARK-142b-Moderator-Info-Tasbeeh-202305409__2306-11.json` |
| `N02` | `163:43` | canonical / unclassified | PENDING_REVIEW | `N02-message-moderation-menu-dark-163-43.png` | `DARK-143-GroupChat-Message-Moderation-Menu-Saleh-202300540__163-43.json` |
| `N03` | `163:75` | canonical / unclassified | PENDING_REVIEW | `N03-hidden-message-placeholder-dark-163-75.png` | `DARK-144-GroupChat-Hidden-Message-Placeholder-Saleh-202300540__163-75.json` |
| `N04` | `163:105` | canonical / unclassified | PENDING_REVIEW | `N04-moderation-reason-sheet-dark-163-105.png` | `DARK-145-GroupChat-Moderation-Reason-Sheet-Saleh-202300540__163-105.json` |
| `N05` | `163:141` | canonical / unclassified | PENDING_REVIEW | `N05-slow-mode-muted-notice-dark-163-141.png` | `DARK-146-GroupChat-SlowMode-Muted-Notice-Saleh-202300540__163-141.json` |
| `N06` | `163:175` | canonical / unclassified | PENDING_REVIEW | `N06-moderation-audit-entry-dark-163-175.png` | `DARK-147-GroupChat-Moderation-Audit-Entry-Saleh-202300540__163-175.json` |
| `N181` | `950:184` | supplementary / unclassified | PENDING_REVIEW | `N181-report-message-dark-950-184.png` | `DARK-181-GroupChat-ReportMessage-Fatema-202304804__950-184.json` |
| `N182` | `950:220` | supplementary / unclassified | PENDING_REVIEW | `N182-message-actions-dark-950-220.png` | `DARK-182-GroupChat-MessageActions-Fatema-202304804__950-220.json` |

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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F16**: **9** reference entries (**6** canonical, **0** design-only), **9** still `PENDING_REVIEW`, **2** flagged by a manifest conflict, **21** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **3** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **Three** self-declared markers exist (`GroupModeration.swift:68`, `:129`, `:256`) and the other 18 files are `NOT ANALYSED`; the absence of further markers would not have meant completeness. Owner and pending decisions are in the readiness document §1 and §4.

## 14. Requirement-level verification of `T-F16-01…13` (2026-11-30)

**Identifiers preserved; `T-F16-01` stays a closed traceability row (design evidence, not implementation).**
**Runtime `NOT RUN`.** The model is real and readable; **the surface is not in this tree**.

### What the model actually implements (read directly)
`Core/Groups/Moderation/GroupModeration.swift`:
- **Permanent moderator.** `struct` with the documented rule *"There is no initialiser that leaves this out, because a
  group [must always have one]"* (`:144–148`) — the "the admin is always present" requirement, in the type system.
- **A closed reason vocabulary** (`ModerationReason`, with `other` + note) so *"the audit log is analysable rather than a
  pile of free text"* (`:73–74`).
- **One visibility decision.** `visibleBody(of:)` (`:171–175`) is *"the single place that decides visibility, so no screen
  can accidentally render a hidden body"*; `isHidden`/`hiddenReason` drive the tombstone. This is the C-11 contract:
  **F09 renders the tombstone; F16 owns the policy.**
- **`apply(...)`** (`:185`) mutates state and records the reason (`hidden[messageId] = reason`, `:213`);
  `ModerationAction`/`AuditAction` supply the audit row (N06).
- **Not in the model:** slow mode, mute, escalate — none of the three exists (`grep` in the file: absent), which is why
  `T-F16-07`/`08` are decision-gated rather than merely unbuilt.

### Task-by-task
| ID | Status | Evidence / next |
|---|---|---|
| `T-F16-01` | **CLOSED** (design evidence) | dark `N01 163:2` recovered and exported; **not** an implementation task |
| `T-F16-02` | **MISSING in baseline** | `ModeratorPresenceBanner` exists only on M5's branch; render from `state.moderator` |
| `T-F16-03` | **MISSING** | long-press action sheet; per-action consequence copy is `TODO(M5 · F16)` at `:68` |
| `T-F16-04` | **PARTIAL** | `ModerationReason` + `other`-requires-note live in the model; the **sheet** is absent |
| `T-F16-05` | **MISSING** · `BLOCKED-DECISION` (`F16-D2`) | render `visibleBody(of:)` in `GroupChatView` (M4's) — the model side is ready |
| `T-F16-06` | **MISSING** · `F16-D2` | no moderation-log view anywhere |
| `T-F16-07`/`08` | **BLOCKED-DECISION** (`F16-D3`/`D4`) | slow mode/mute are **drawn only in a supplementary frame** (182) and have no model |
| `T-F16-09` | **MISSING** · `F16-D2` | no `ModerationStore`; state is in-memory (`ChatModerationState` on the branch) |
| `T-F16-10` | **MISSING** | localisation keys for every new string; `TODO(M5 · F16)` at `:129` names the `AppError` mapping |
| `T-F16-11` | **NOT RUN** · `F16-D2` | `backend/rules-tests` exists; **never executed** |
| `T-F16-12` | **BLOCKED-DECISION** (`F16-D4`) | member report/message actions |
| `T-F16-13` | **PARTIAL** | `ModeratorInfoSheet` on N01b `2306:11`: explanatory only — **never** described as permanence enforcement |

**Three things that must not be claimed:** that hidden messages are hidden **server-side** (the rule is written,
unexecuted); that a moderation action **syncs** (no rewrite of F09's chat may imply an offline queue); that the admin
**cannot** be removed (the *model* says so; enforcement is the unexecuted rule).

**Authorship unchanged:** M5 owns the moderation artefacts; the chat surface is **M4's** and is extended, never rewritten.

**Not inspected:** `GroupChatView`/`GroupChatViewModel` bodies (F09's) and the branch-only views.
