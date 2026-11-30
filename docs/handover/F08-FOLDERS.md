# F08 · Shared Study Folders — SwiftUI developer handover

> **Developer:** M4 Shahad Abdulla (`202305767`) · **Primary tester:** **M1 Saleh** (`docs/02` §7)
> **Handover status: Handover Prepared — Visual Verification Pending.** All 7 dark frames, 6 archived light frames and the `87b` join-by-code state are verified and exported (§3–§4); **no runtime evidence exists**.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) §I · **Index:** [README](README.md)
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §8.
## 1. Feature card

| | |
|---|---|
| Feature | **F08** Shared Study Folders |
| Purpose | Share resources with a study group, with real per-member permissions |
| Screens | **I01–I07** (7) |
| Code | `Features/Folders` (4 files) · `Core/Folders` (4: `SharedFolder`, `FolderStore`, File/InMemory) |
| Collections | `folders`, `folders/{id}/items`, `folders/{id}/members` |
| Tests | `FolderStoreTests`, `FolderViewModelTests`, `SummaryFolderPickerViewModelTests` (indirect) |

## 2. Structure now → target

| Layer | Now (flat) | Target |
|---|---|---|
| Views | `Features/Folders/{FolderList,FolderDetail}View.swift` | `Features/Folders/Views/` |
| ViewModels | `FolderListViewModel`, `FolderDetailViewModel` | `…/ViewModels/` |
| Services / Models | `Core/Folders/{FolderStore,FileFolderStore,InMemoryFolderStore,SharedFolder}.swift` | **stay** (shared with F09) |
| `Features/Folders/Services` | — | **not created** unless a folder-only service appears |

## 3. Verified source findings (replaces the earlier filename-based claims)

| Claim before | **Verified now** |
|---|---|
| "I03–I07 missing" | **Wrong for I03, I04, I06.** `Features/Folders/FolderListView.swift:5` states *"I01 + I03 … with a create sheet"*; `:55` `.sheet(isCreating)`, `:122` `createSheet`, `:158` `create()`. `FolderDetailView.swift:5` states *"I02 + I04 + I06 … per-member permissions and an invite sheet"*; `:56` add-member sheet, `:30–31` name + permission state, `:137–141` `membersSection`. |
| — | **I05 not implemented:** no invite code, share link or QR anywhere in the code; `Core/Folders/FolderStore.swift:18–31` exposes only `all / folder(id:) / add / delete` — **no member or invite operation at all**. (The **design reference exists** — this is an implementation gap, not a design gap; see §10.) |
| — | **I07 unverified:** only a `#Preview("I01 Shared folders — empty")` exists (`FolderListView.swift:166`); an empty-state view inside the list is not confirmed. |

**Model surface** (`Core/Folders/SharedFolder.swift`): `FolderPermission` (`:26`) with `canAddItems` only for `.edit` (`:37`) · `FolderMember` id/name/permission/isOwner (`:41–48`) · `FolderItem` kind/referenceId/title/addedAt (`:85–95`) · `SharedFolder` name/members/items/createdAt/updatedAt, `owner` (`:138`), `contains(referenceId:kind:)` (`:144`).

## 4. Per-screen specifications

### I01 · Folder list — ✅ implemented
- **Requirement:** shared-folder cards · member avatar stack · item count · **role pill** · create entry.
- **Reference:** dark `DARK_81_Folder_Shared_List_Shahad_202305767` `85:1112` → `I01-folder-list-dark-85-1112.png`; light `81_Folder_Shared_List_Shahad_202305767` `1:2197` *(archived light page)*.
- **Existing:** `FolderListView.swift:14` struct; rows `:73–81` show name + "members · items" + role; `:62` NavigationLink; accessibility note `:12`.
- **Required change:** verify the **avatar stack** and role pill styling against the frame; nothing structural.
- **States:** empty (preview exists) · populated · error. **Nav:** row → I02; create → I03 sheet.
- **Pass:** counts match the store; role pill reflects `owner`/permission. **Fail:** counts hard-coded.

### I02 · Folder detail — ✅ implemented
- **Reference:** dark `85:1159` → `I02-folder-detail-dark-85-1159.png`; light `1:2241`.
- **Existing:** `FolderDetailView.swift:15` struct; `:19–24` Items/Members tab enum; `:66–68` `Picker`; `:55` add-item sheet; `:56` add-member sheet.
- **Required change:** the frame's **Activity** tab is absent (code has Items + Members only) — confirm whether Activity is in scope.
- **States:** empty tab · populated · unauthorized-add (only `.edit` may add, `SharedFolder.swift:37`). **Pass:** both tabs render; adding an item requires `.edit`.

### I03 · Create / edit folder — ✅ implemented as a **create sheet** only
- **Reference:** dark `85:1203` → `I03-folder-create-edit-dark-85-1203.png`; light `1:2282`.
- **Existing:** create sheet `FolderListView.swift:122–139` (name field + create button), `:158–159` `create(ownerName:)`.
- **Missing vs frame:** colour/icon picker, linked-course selector, initial-members step, and any **edit** path (rename/recolour). **Rename/delete of a folder is not confirmed** — `FolderStore` has `delete(id:)` but no rename.
- **Pass:** create adds a folder owned by the student with `.edit`. **Fail:** a created folder has no owner member.

### I04 · Invite members — ⚠️ partial (typed name, not a picker)
- **Reference:** dark `85:1232` → `I04-folder-invite-members-dark-85-1232.png`; light `1:2308`.
- **Existing:** add-member sheet `FolderDetailView.swift:56`, state `:30–31`, permission default `.view`.
- **Missing vs frame:** classmate **search/contact list with multi-select checkboxes**; invites are typed one at a time and there is **no store operation** to persist a member (`FolderStore` has none).
- **Decision needed:** how a member is persisted (direct write vs invitation record) — **not invented here**.
- **Pass:** a typed member appears with the chosen permission after reload. **Fail:** a member is added with no permission set.

### I05 · Invite code / share — ❌ **not implemented** (design published — see §10)
- **Status correction:** *"missing"* described the **implementation**, not the design. The verified reference, the preliminarily approved Phased Invitation Architecture and the corrected four-line status are in **§10**. Do not quote *"I05 missing"* as a design finding.
- **Reference:** dark `DARK_85_Folder_InviteCode_Share_Shahad_202305767` `85:1262` → `I05-folder-invite-code-dark-85-1262.png`; light `85_Folder_InviteCode_Share` `1:2335`.
- **Existing:** **nothing.** No code generator, no share sheet, no QR, and **no store field** to hold a code (`SharedFolder` has no `inviteCode`).
- **Prerequisite:** the model needs an invite-code field (or a server-issued code) — an owner/backend decision, **not** something to invent locally.
- **Pass:** a 6-character code is shown, copyable, and joining with it adds the student as a member. **Fail:** a code that no join path accepts.

### I06 · Member permissions — ✅ implemented
- **Reference:** dark `DARK_86_Folder_MemberPermissions_Shahad_202305767` `85:1285` → `I06-folder-permissions-dark-85-1285.png`; light `1:2355`.
- **Existing:** `FolderDetailView.swift:137–141` `membersSection`; per-member permission menu (accessibility note `:11–12`); the **owner row is locked**; `FolderPermission` (`SharedFolder.swift:26`) with `canAddItems` only for `.edit` (`:37`).
- **Required change:** **Resolved by verification — no model change is needed.** The frame's three-way control (View / Comment / Edit) matches the existing enum exactly: `FolderPermission` (`SharedFolder.swift:26`) already declares `.view`, `.comment`, `.edit`. The earlier conditional wording — *"if the enum lacks `.comment`, that is a model change to agree"* — is **withdrawn**: the case exists and must not be re-added. See §11 for what is genuinely missing (authorization, not the enum).
- **Pass:** changing a member's permission persists; the owner's row cannot be changed. **Fail:** the owner's permission is editable, or a viewer can add items.

#### I06 · persistence and enforcement (evidence)

Read: `FolderDetailViewModel.swift` (167 lines) in full.

| Layer | **Verified behaviour** | Evidence |
|---|---|---|
| Controls shown | Per-member permission control + owner row locked; `permissionTitle` maps `.view/.comment/.edit` | `:69–75`, `:137–141` view; `:11–12` accessibility note |
| Local state change | `setPermission` mutates the in-memory copy and updates `state` | `:137–144`, `:163` |
| **Durable persistence** | **Yes, locally** — `mutate` writes through `folders.add(folder)` and stamps `updatedAt`; `FileFolderStore` persists JSON on device | `:157–167` (`:162`), `FileFolderStore.swift` (98 lines) |
| Owner protection | **Enforced in the view model**: `setPermission` and `removeMember` return early for `isOwner` | `:139`, `:147` |
| **Authorization enforcement** | **None in these paths.** `canAddItems` (`:54`) is a *display* convenience (checks "is owner OR some member has edit" — which is not even the current user's permission); `mutate` performs no permission check. |
| Backend / rules | `FolderStore`'s header names **docs/05 §2.4** as the server-side authority for who may write `folders/{id}`; this build's store is a local JSON file, so **no server rule is exercised by these code paths**. |

**Corrected classification: I06 = "implemented as a UI + local-persistence feature; server-side authorisation is documented but not exercised."** It must **not** be described as fully implemented, and the demo must not claim per-user enforcement.

**Membership vs invitation — different things:**

- **Membership** persists: `addMember` appends a `FolderMember` and writes the folder (`:126–135`). It is a local record — a **name and a permission**, not an identity.
- **Invitation delivery** does not exist: no email, push, deep link, acceptance step or expiry. Nothing in `FolderStore` (`all / folder(id:) / add / delete`) can carry one. So I04's "invite" **adds a row**, it does not invite a person — and I05's code has no backing at all.

### `87b` — a join-by-code state (not I07)

Located in the F08 sweep. **Name-verified only (not visually inspected)**: it is a **folder join-by-code** frame — the counterpart of I05's code, i.e. the state a student sees when *entering* a code. **It is not an I07 empty-state variant** and must not be counted as one. **Exported in the prepared local publication scope** as `I07b-folder-join-by-code-dark-1106-2.png` (node `1106:2`, sha256 `9b3a5773cbb5`, class **variant** — see §8.1), with its specification `DARK-87b-Folder-JoinByCode-Shahad-202305767__1106-2.json`. **Not yet published to GitHub** — it exists in the working tree only.

### I07 · Empty state — frame verified, source unverified
- **Reference:** dark `DARK_87_Folder_EmptyState_Shahad_202305767` `936:1456` → `I07-folder-empty-state-dark-936-1456.png`; **no light counterpart exists** (enumeration returned none). Variant found: `DARK_87b_Folder_JoinByCode_Shahad_202305767` `1106:2` (**join-by-code state, not exported**).
- **Existing:** only the list's `#Preview("… — empty")` (`FolderListView.swift:166`); an in-view empty state is **not confirmed**.
- **Required change:** render `SFEmptyStateView` with "No folders yet" + Create + Join-by-code **iff** the list has no folders — and the join-by-code action depends on I05, which does not exist yet.
- **Pass:** zero folders shows the empty state; creating one replaces it. **Fail:** an empty screen with no way forward.

## 5. Coverage summary

| Metric | Value |
|---|---|
| Allocated screens | **7** |
| Verified **dark** references | **7 / 7** (plus `87b`) |
| Verified **light** references | **6 / 7** (I07 has none) |
| Exported PNGs | **14** in `docs/design/f08/` (7 dark + 6 archived light + `87b`) |
| Implemented | I01, I02, I06 |
| Partial | I03 (create only), I04 (typed name) |
| Missing (**implementation**) | **I05** — its design reference is **published**; see §10 |
| Unverified | I07 |
| Runtime verification | **none** |

## 6. Cline Implementation Instructions (self-contained)

**Never work on `develop` or `main`.**

1. **Read:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) §1–§5, §13 · this file (§3 findings, §4 specs) · [doc 03](../03-SCREEN-INVENTORY.md) §I rows I01–I07 · `docs/design/f08/*.png` (7 dark) · light IDs in §4 (archived page — reference only).
2. **Verify ground:** feature branch, `git status`, HEAD; confirm `Features/Folders/{FolderListView,FolderDetailView}` and `Core/Folders/{SharedFolder,FolderStore}` exist. Report branch + HEAD.
3. **Compare Dark and Light** per screen; light frames come from the page Figma titles *archived, out of scope* — reference, not approval.
4. **File-level plan first:** for I05 add `Features/Folders/Views/InviteCodeSheet.swift` + a code field on `SharedFolder` **only if the owner approves the model change**; for I04 confirm the persistence path. Table → approval → code.
5. **Reuse with proof:** `SFCard`, `SFEmptyStateView`, `SFErrorBanner`, `SFMonogram` (avatars), `SFSegmentedField`/`Picker` (permissions), `SFPrimaryButton`, `SFTextField`. The list/detail views and both sheets **already exist** — extend, do not rewrite.
6. **Feature-MVVM + DI:** views in `Features/Folders/Views`, state in `ViewModels`, `SharedFolder`/`FolderStore` stay in `Core/Folders`; inject through `AppContainer`; **no file moves**.
7. **Decision boundaries:** do **not** invent an invite-code format, expiry, QR behaviour or a member-persistence mechanism; do not add `.comment` to `FolderPermission` without agreement; do not claim I07 is implemented until it is read.
8. **Verify:** empty · populated · unauthorized-add · error · offline (`SFOfflineBanner`). Dark + Light. Arabic RTL (avatar stacks mirror). **VoiceOver** pass and, separately, **Dynamic Type at AX5**.
9. **Run:** `FolderStoreTests`, `FolderViewModelTests` — paste output; state "not run" for anything not executed.
10. **Report and stop:** diffs, screenshots, one-file-per-commit plan with scope `F08`; approval before commit.

**May change / must not:** may verify I01/I02/I06, extend I03's sheet, build I05 **after** the model decision, add I07's empty state; must not touch `Core/Groups/Moderation` (F16), rewrite the existing list/detail views, or move files.

**Starter prompt:**

```text
You are implementing F08 (Shared Study Folders) in StudyForge. Owner M4 Shahad; tester M1.
Read docs/19 §1–§5,§13; docs/handover/F08-FOLDERS.md in full; docs/03 §I (I01–I07).
I01, I02, I06 are already implemented; I03 is a working create sheet; I04 is a typed-name sheet;
I05 (invite code) does not exist; I07 is unverified. Do not report implemented screens as missing.
Feature branch only; never develop or main. Produce screen | exists | required | files; then wait.
Do not invent an invite-code format, expiry, QR behaviour or member-persistence path — ask first.
Never touch Core/Groups/Moderation (F16). Never move files. Verify Dark and Light, Arabic RTL,
VoiceOver, and Dynamic Type at AX5 separately. Run FolderStoreTests and FolderViewModelTests.
Deliver diffs, screenshots and a one-file-per-commit plan with scope F08. Then stop for approval.
```




## 5A. Dependencies & boundaries
*(disambiguated heading — this document carried two `§5` and two `§6` sections; the letter suffix removes the ambiguity without renumbering, so every existing reference to `§5`/`§6`/`§7` still resolves)*

`Core/Folders` (primary) · **`Core/Materials`** (folder items are materials — F02 owns the shape) · `Core/Profile` (member identity/avatars) · `DesignSystem` (`SFCard`, `SFEmptyStateView`, `SFMonogram` for avatars, `SFSegmentedField` for permissions, `SFErrorBanner`, `SFChipFlow`). **F09 reuses folder boards for pinned resources** — agree the item model with F09. **F16's `Core/Groups/Moderation` is out of bounds.**




## 6A. Outstanding decisions
*(disambiguated heading — see the note under §5A)*

Invite-by-QR scope (I05) · whether Activity feed is in this feature or F09 · frame location · no runtime evidence.

## 7. Acceptance criteria (per allocated screen)

| Screen | Acceptance |
|---|---|
| I01 | counts and role pill equal the store; row opens I02; Dark+Light+Arabic+AX5 clean |
| I02 | Items and Members tabs render; adding an item requires `.edit`; no tutor-only control |
| I03 | a created folder has the student as owner with `.edit`; name persists after relaunch |
| I04 | an added member persists with the chosen permission; duplicate name rejected with the inline error |
| I05 | **not acceptable to implement** until an invite-code model is approved; a code must be joinable by the stated path |
| I06 | a permission change persists; the owner row cannot be changed; the demo never claims server enforcement |
| I07 | zero folders shows the empty state; creating one replaces it; join action depends on I05 |

## 8. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F08`. Specifications: `docs/design/specifications/f08/`.

### 8.1 Verified references (8)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| I01 | `85:1112` | `DARK_81_Folder_Shared_List_Shahad_202305767` | `I01-folder-list-dark-85-1112.png` | `a04842fce538` | `DARK-81-Folder-Shared-List-Shahad-202305767__85-1112.json` | canonical | unchanged | — |
| I02 | `85:1159` | `DARK_82_Folder_Detail_Shahad_202305767` | `I02-folder-detail-dark-85-1159.png` | `bbf0213b5e56` | `DARK-82-Folder-Detail-Shahad-202305767__85-1159.json` | canonical | unchanged | — |
| I03 | `85:1203` | `DARK_83_Folder_Create_Edit_Shahad_202305767` | `I03-folder-create-edit-dark-85-1203.png` | `82175f5aba85` | `DARK-83-Folder-Create-Edit-Shahad-202305767__85-1203.json` | canonical | unchanged | — |
| I04 | `85:1232` | `DARK_84_Folder_Invite_Members_Shahad_202305767` | `I04-folder-invite-members-dark-85-1232.png` | `0024ce697397` | `DARK-84-Folder-Invite-Members-Shahad-202305767__85-1232.json` | canonical | unchanged | — |
| I05 | `85:1262` | `DARK_85_Folder_InviteCode_Share_Shahad_202305767` | `I05-folder-invite-code-dark-85-1262.png` | `a82294ebba6f` | `DARK-85-Folder-InviteCode-Share-Shahad-202305767__85-1262.json` | canonical | unchanged | — |
| I06 | `85:1285` | `DARK_86_Folder_MemberPermissions_Shahad_202305767` | `I06-folder-permissions-dark-85-1285.png` | `48ce760afd5a` | `DARK-86-Folder-MemberPermissions-Shahad-202305767__85-1285.json` | canonical | unchanged | — |
| I07 | `936:1456` | `DARK_87_Folder_EmptyState_Shahad_202305767` | `I07-folder-empty-state-dark-936-1456.png` | `bda2f87da5d6` | `DARK-87-Folder-EmptyState-Shahad-202305767__936-1456.json` | canonical | unchanged | — |
| I07b | `1106:2` | `DARK_87b_Folder_JoinByCode_Shahad_202305767` | `I07b-folder-join-by-code-dark-1106-2.png` | `9b3a5773cbb5` | `DARK-87b-Folder-JoinByCode-Shahad-202305767__1106-2.json` | variant | unchanged | — |

All 8 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 8.2 What changed against the previous design

No new or changed references: all 8 frames are byte-identical.

### 8.3 Task continuation (no new task ids)

This handover records its tasks as table rows without stable ids. They are **unchanged**: this sync adds no task,
subtask or part, and renumbers nothing. Where §8.5 adds a state, extend the existing row that owns the
screen named in the group label.

### 8.4 Implementation guidance (SwiftUI)

- Specifications now exist per frame; use them for the invite-code and permission rows instead of re-deriving the copy.
- **Preserve:** Folder list, detail, create/edit, invite, invite code, permissions and join-by-code.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 8.5 States, navigation and validation

No state, navigation, validation or business rule changed for this feature: the sections above stand as
written. The verified references exist so an agent can measure copy and spacing from the specification
rather than from a screenshot.

### 8.6 Acceptance scenarios for the newly published frames

No new frame requires a new scenario. Re-run the pass/fail scenarios already listed above for this feature.

### 8.7 Unresolved and flagged

- None specific to this feature.
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

---

## 9. Continuation instructions — what to do next, in order

| # | Step | Stop if |
|---|---|---|
| 1 | Read **§3** (verified source findings — this replaced the earlier filename-based claims), **§4** (per-screen specs), **§6** (implementation instructions) and **§7** (acceptance) first | you are working from a filename rather than a verified finding |
| 2 | Reuse `FolderListView` and `FolderMembersView`; extend `FolderStore` — which currently exposes **only `all` / `folder` / `add` / `delete`** | a UI action needs a store operation that does not exist |
| 3 | **I05 has no implementation at all.** `FolderInviteView` must be created before any invite code or share link is offered — and **only after** `F08-DC1` rules whether the code is local or server-side | you must choose the invite model |
| 4 | **I06 is local persistence only — no authorization enforcement.** Never describe folder permissions as enforced; the finding in §3 stands until rules exist | copy or a claim implies permissions are enforced |
| 5 | Do not let a UI affordance outrun the store: an action that the store cannot perform must not be shown (§3) | a disabled-but-visible control is the only honest option and you are hiding the gap instead |
| 6 | Verify: create a folder, invite a **matched** account (member list updates) and an **unmatched** one (clear refusal, nobody silently added), then the empty state (I07) | an unmatched invite silently adds nobody |
| 7 | Keep I07b join-by-code as a state of the join flow, not a separate feature | a new screen is added for a variant |

**Cross-feature boundary:** folders hold materials and AI artefacts produced by **F02/F03/F04/F05** — this
feature **references** them and never reimplements their generation. The Batch 04 proposals for F08
(`docs/23` §T-F08-*) remain **provisional and unapplied**.

---

## 10. Invitation architecture — `F08-DC1`

> **Status: PRELIMINARILY APPROVED — Option C (Phased Invitation Architecture).** Approved by Tasbeeh as a
> **preliminary product decision**. **Formal team approval and implementation authorization remain separate.**
> Options A and B are preserved below as **historical alternatives**; neither is withdrawn from the record.
>
> This section supersedes the earlier *"I05 missing"* shorthand. That phrasing described the **implementation**,
> not the design — the design reference has existed in the prepared publication scope since Batch 01.

### 10.1 The decision and its alternatives

| Option | Content | Status |
|---|---|---|
| **A** | Local code behind a store operation, replaced when the rules land | **historical alternative** |
| **B** | Server-side invite collection now | **historical alternative** |
| **C — selected** | **Phased Invitation Architecture**: Phase 1 isolated local simulation behind a shared invitation-service contract; Phase 2 real server-based invitations through an authorized mechanism | **PRELIMINARILY APPROVED** · formal approval pending |

**Why C, stated without over-claiming.** A and B are not merely slower or faster versions of one another —
they differ in *what the feature is allowed to claim*. A alone risks shipping a share link that looks live; B
alone blocks the screen on backend work. C separates the two: it permits the designed experience immediately,
**provided the simulation never claims cross-device or cross-account function**, and it names the contract the
server implementation must satisfy later.

### 10.2 Verified I05 design evidence (nothing here is proposed)

| Field | Value |
|---|---|
| Screen | **I05 — Folder Invite Code / Share** |
| Dark frame | `DARK_85_Folder_InviteCode_Share_Shahad_202305767` |
| Dark node | **`85:1262`** |
| Light node | **`1:2335`** (archived light page) |
| PNG | `docs/design/f08/I05-folder-invite-code-dark-85-1262.png` · light `I05-folder-invite-code-light-1-2335.png` |
| Specification | `docs/design/specifications/f08/DARK-85-Folder-InviteCode-Share-Shahad-202305767__85-1262.json` |
| Class / approval | **canonical** · `PENDING_REVIEW` (a reference is **not** an approval) |
| Join counterpart | **I07b** — `DARK_87b_Folder_JoinByCode_Shahad_202305767`, node **`1106:2`**, class *variant*, PNG + specification present (§4, §8.1) |
| Published to GitHub? | **No** — present in the prepared local publication scope only |

**Designed content, read from the specification** (evidence, not invention): invitation code **`CS20-FG`** ·
*"Tap to copy"* · **QR affordance** (*"Scan to join"*) · **share-link affordance** · expiry choices
**24 h / 7 days / Never** · invitation link `https://studyforge.app/join/CS20-FG` · copy-code and copy-link
states (`Copy link`, `✓ Link copied`) · **honesty markers**: *"Sample link — not a live invitation."* and
*"Prototype feedback — nothing was written to your clipboard."*

### 10.3 What `CS20-FG` proves, and what it does not

- **Proves:** the intended *display shape* — a short, human-shareable code shown in a hyphenated form
  (`XXNN-XX`), with copy, expiry and QR affordances around it.
- **Does not prove:** a mandatory validation pattern. One designed example is **not** a rule.
- **Therefore:** no strict code-generation format is asserted anywhere in this repository. The example must not
  be turned into a regex, a length constraint or a character-class rule without a formal decision.

### 10.4 Phase 1 — isolated local simulation

| Rule | Detail |
|---|---|
| Support the intended experience | The invite-code and join flows are buildable using **isolated demonstration data** |
| Shared contract | The local implementation sits behind a **shared invitation-service contract** suitable for the later server implementation — one seam, not two implementations of the screen |
| No false claims | **Do not claim** that a locally generated invitation works across independent devices or real accounts |
| Visible distinction | Simulated invitations must be **visibly distinguishable** from live invitations (the design's own *"Sample link — not a live invitation"* marker is the model) |
| No endpoint | **Do not introduce a real public invitation endpoint** during the simulation phase |

### 10.5 Phase 2 — real server-based invitations

Generate, persist, validate and redeem real invitations through an **authorized server-side mechanism**; associate each invitation with the correct folder and authorised membership; validate expiry and applicable permissions; **reject** invalid, expired, revoked or unauthorised invitations; **prevent duplicate membership**; **preserve existing valid membership when a redemption attempt fails**; do not expose unnecessary personal data; keep the local simulation and real invitation environments **isolated**.

### 10.6 Not decided — must be verified and formally approved before implementation

Exact **generation algorithms** · **code uniqueness** guarantees · **validation patterns** · **redemption limits** · **default permissions** · **revocation behaviour** · **persistence contracts**.

**None of these is specified in this repository, and none may be invented by an implementer.**

### 10.7 Corrected status wording for I05 (use these four lines, not "missing")

| Aspect | Status |
|---|---|
| **Design reference** | **Available** in the prepared local publication scope (`85:1262` dark · `1:2335` light · PNG + specification) — *not yet pushed to GitHub* |
| **SwiftUI implementation** | **Absent** — per the targeted investigation, there is no code field, no store operation and no view |
| **Invitation architecture** | **Preliminarily selected** (Option C); formal team approval pending |
| **Runtime verification** | **Not established** by any investigation; nothing was executed |

### 10.8 Clipboard honesty — a rule, not a detail

The Figma prototype's *"Prototype feedback — nothing was written to your clipboard"* describes **simulated**
clipboard behaviour.

- A **real, successful** `UIPasteboard` write **may** display a truthful confirmation (`✓ Link copied`).
- A **simulated** operation **must not** claim the clipboard changed.
- If the write fails, the confirmation must not appear.

The prototype's marker must therefore never be copied verbatim into the app once the clipboard call is real —
and the confirmation must never appear when it is not.

### 10.9 Cross-references

`docs/20` §6 (decision status) · `docs/23` — the provisional invite-code task and its blocker · `docs/21` **C-13**
(folder artefacts and shared search) · `docs/05` §2.4 and `backend/firestore.rules` (the UID-based server model
that Phase 2 must satisfy).

---

## 11. Authorization and privacy — the F08 authorization decision

> **Status: PRELIMINARILY APPROVED — Option C (Privacy-Preserving Account-Based Authorization).** A
> **preliminary product decision**; formal team approval and implementation authorization remain separate.
>
> **Identifier note.** The invitation decision has an existing identifier, **`F08-DC1`**. This authorization
> decision has none in the repository, so it is referred to as *"the F08 authorization decision"* throughout.
> The working label `F08-DC2` is **proposed, not authoritative**, and must not be cited as an assigned id.

### 11.1 Verified implementation findings (preserved as evidence)

| # | Finding | Evidence |
|---|---|---|
| 1 | `FolderPermission` supports `.view`, `.comment`, `.edit` | `SharedFolder.swift:26` |
| 2 | **No new `.comment` case is required** | same |
| 3 | The **owner protection guard exists** | `setPermission` / `removeMember` return early on `isOwner` |
| 4 | `canAddItems` uses a **folder-level** predicate, not the current account's permission | `:54` |
| 5 | The mutation path has **no per-user authorization** | `mutate` writes the whole folder unchecked |
| 6 | `FolderMember` carries **no account UID**, while the documented server model is UID-keyed | member struct vs `docs/05` §2.4 `folders/{id}/members/{uid}` |
| 7 | Firestore rules use **UID-based membership** | `backend/firestore.rules` → `match /folders/{folderId}`, `isMember()` |
| 8 | The local store does **not** demonstrate server-side enforcement | `FileFolderStore` (JSON on device) |

> **Do not upgrade finding 7 into a claim of coverage.** The existence of rules does **not** prove complete
> authorization: no rule in this feature has been executed against a real project, and finding 8 means the app
> path bypasses them entirely. **These implementation files are not modified by this documentation phase.**

### 11.2 The proposed authorization contract

| Rule | Requirement |
|---|---|
| **A1** | Associate membership with a **stable authenticated account identifier** |
| **A2** | Resolve the **current authenticated user's** membership |
| **A3** | Evaluate the **current user's** permission — never another member's |
| **A4** | **Preserve owner protection** — the owner's row is not editable; ownership cannot be taken by a member |
| **A5** | **View** — read access only |
| **A6** | **Comment** — read and comment, **without content editing** |
| **A7** | **Edit** — content editing **within the approved permission scope** |
| **A8** | **Membership management is owner-only as the preliminary default**, pending formal confirmation |
| **A9** | **Prevent unauthorised permission escalation** |
| **A10** | Enforce protected operations at the appropriate **data / service layer** |
| **A11** | Real server-backed operations are enforced by **server-side authorization** |
| **A12** | **UI visibility reflects authorization but is not the security boundary** |
| **A13** | **Local demonstration behaviour stays isolated** from production authorization |

**Two boundaries that must not be blurred:** **Remove is a membership-management action, not a fourth
permission role** (the control shows four options, but there are three permissions — Remove revokes
membership) · **Edit does not include membership administration**, which is why `A8` keeps the owner row locked.

### 11.3 Privacy and security safeguards

| ID | Safeguard | Status |
|---|---|---|
| **`F08-PR01`** | **Existing account identity** — use the existing identity where appropriate; do **not** create an unnecessary additional student identity | PRELIMINARILY APPROVED |
| **`F08-PR02`** | **Personal data minimisation** — do not disclose student email addresses or university identifiers to other folder members unless separately justified and authorised | PRELIMINARILY APPROVED |
| **`F08-PR03`** | **Member display information** — only necessary display data (display name, optional profile image); do **not** expose internal account identifiers unnecessarily | PRELIMINARILY APPROVED |
| **`F08-PR04`** | **Authorized membership** — require a valid authorised invitation or another formally approved mechanism | PRELIMINARILY APPROVED |
| **`F08-PR05`** | **Per-operation authorization** — verify the current user's authorization for each protected operation | PRELIMINARILY APPROVED |
| **`F08-PR06`** | **Membership revocation** — removing a member revokes authorization to protected shared resources. **Document separately** any limitation involving previously downloaded or cached data; **do not promise** automatic remote deletion of independent copies | PRELIMINARILY APPROVED |
| **`F08-PR07`** | **Permission escalation prevention** — members cannot grant themselves unauthorized permissions | PRELIMINARILY APPROVED |
| **`F08-PR08`** | **Simulation isolation** — synthetic accounts and demonstration data for local simulations and tests | PRELIMINARILY APPROVED |
| **`F08-PR09`** | **Local-first and D24 compliance** — preserve local-first architecture and D24 raw-material boundaries. **Folder membership does not automatically authorize uploading or distributing raw student materials**; any cross-account material-sharing contract must be separately verified and approved | PRELIMINARILY APPROVED |
| **`F08-PR10`** | **Repository privacy** — do not publish actual student personal data, credentials, authentication tokens, live invitation secrets or sensitive account information in GitHub documentation or test fixtures | PRELIMINARILY APPROVED |

**What "shared contract" means here.** A *shared contract* is **reusable technical rules and interfaces**. It is
**not** permission to share student identities, credentials, university identifiers or private account data
between students.

**Compliance caveat — stated, not implied.** These are proposed **technical privacy requirements**. They are
**not a certification of legal compliance**. Actual compliance requires review of the implementation, the
processing purposes, the privacy policy, retention, and applicable data-transfer arrangements.

### 11.4 Acceptance scenarios — proposed, never executed

**Separate criteria for the two phases.** These are **proposed acceptance criteria**, not test results: nothing
in this table has been run, and no runtime evidence exists for F08.

| # | Scenario | Phase 1 (simulation) | Phase 2 (real server) |
|---|---|---|---|
| 1 | **Valid invitation accepted** | A simulated code joins the demonstration folder | A real, unexpired, authorised code creates membership |
| 2 | **Invalid invitation rejected** | An unknown code is refused with a named reason | A malformed or non-existent code is refused |
| 3 | **Expired invitation rejected** | Expiry state is represented and refused | Server rejects past its expiry |
| 4 | **Revoked invitation rejected** | Revoked state is represented and refused | Server rejects a revoked code |
| 5 | **Duplicate redemption** | Re-joining adds no second member row | Idempotent: no duplicate membership document |
| 6 | **No false cross-device claim** | The UI states the invitation is simulated and **cannot** be used on another device | The link is live and the copy says so truthfully |
| 7 | **Copy feedback truthfulness** | No confirmation, or an explicit statement that nothing was copied | Confirmation **only** after a successful clipboard write |
| 8 | **Viewer cannot add or edit** | Add/edit affordances absent for a viewer | Server refuses the write anyway |
| 9 | **Commenter cannot edit** | Edit affordances absent; comment available | Server refuses an edit from a commenter |
| 10 | **Editor can perform authorised operations** | Editor sees and can use the add/edit path | Server accepts the write |
| 11 | **Another member's Edit does not authorise the current viewer** | The folder-level predicate is **not** used as the check | The server evaluates the caller's own membership |
| 12 | **Owner protection intact** | The owner row cannot be modified or demoted | Server refuses ownership transfer by a member |
| 13 | **Escalation rejected** | A member cannot raise their own permission | Server refuses the escalation write |
| 14 | **Removed member loses access** | The removed member's rights disappear on reload | Server refuses subsequent reads/writes |
| 15 | **Unauthorised material access rejected** | Non-members cannot enumerate folder items | Server refuses reads by non-members |
| 16 | **Simulation data isolated** | Only synthetic accounts/data are used | Simulation data cannot reach production |
| 17 | **Private account data not disclosed** | No email/student id shown to other members | Same, verified on the wire |
| 18 | **D24 boundaries intact** | Membership does not upload raw material | Same; any cross-account material contract separately approved |

### 11.5 Documentation readiness, stated in six separate lines

| Dimension | F08 status |
|---|---|
| **Design-reference readiness** | **Complete** — 7 canonical + 1 variant, PNG + specification each, 6 archived light, `I05` and `I07b` included |
| **Documented continuation readiness** | **Complete** — §9 continuation, §10.7 corrected I05 status, §11 contract, §11.4 scenarios |
| **Preliminary decisions** | `F08-DC1` → Option C; authorization → Option C; `F08-PR01…PR10` — all **PRELIMINARILY APPROVED** |
| **Formal approval requirements** | Team approval of both decisions and the ten safeguards; Saleh's confirmation for any change to the shared `Core/Folders` seam with F09; `A8`'s owner-only default |
| **Implementation gaps** | **I05** absent (design ready) · **I06** authorization absent (UI and persistence present) · **I07** empty state unverified · **I03** edit/rename/delete path absent and **partially designed** — see §13 for the operation-by-operation matrix |
| **Runtime verification** | **None.** No F08 screen has been run, screenshotted or accessibility-checked. Requires **macOS + Xcode** |

**F08 must not be described as implemented, tested or complete.** Its honest label is:
**design-ready · documentation-ready · two preliminary decisions recorded · implementation partially present · runtime unverified.**

---

## 12. G7 outcome — the two deferred frames are **not** F08

> **Read-only investigation. Nothing was reclassified, no manifest entry changed, nothing exported.**
>
> **This corrects a hypothesis in the previous report.** That report proposed that the deferred frames `946:88`
> and `946:66` might be F08's I03 rename/delete path. **The evidence refutes it.** Both concern a **summary**, not
> a folder.

| Frame | Node | Extracted text (evidence) | Entity | Recommended classification (proposal only) |
|---|---|---|---|---|
| `DARK_187_Rename_Sheet_Saleh_202300540` | **`946:88`** | *"Rename"* · **"Trees - Summary"** · *"16 / 60"* · *"Save name"* · *"Cancel"* | A **summary** being renamed, with a 60-character limit | **Supplementary state of F03 `D05`** (`DARK_39_Summary_Edit_Rename`, `812:2`) — a lightweight rename sheet, not a folder control |
| `DARK_186_Delete_Confirm_Saleh_202300540` | **`946:66`** | *"Delete this summary?"* · *"The summary is removed from your library. Materials, decks and quizzes made from the same source stay where they are."* · *"Delete"* · *"Cancel"* | A **summary** being deleted, with an explicit statement that source materials and derived decks/quizzes survive | **Supplementary state of F03** (delete confirmation). **No canonical `D0x` row covers summary deletion** — a state needing an explicit screen-id decision, not a new feature |

**Supporting measurements:** both are `FRAME`, 390 × 844, depth 1 (`frames2.tsv`); the interaction probe records
`NONE` with `0/0/0/0` reactions (`probe.tsv`) — **no prototype entry or exit destination is evidenced**; no
specification exists for either (outside the 252-frame published inventory); their PNGs exist only in scratch
(`docs/design/_fresh/`), which is why they have no permanent path.

**Why they were classified as "no documented feature assignment":** that deferred reason is accurate but
incomplete — the text evidence now supplies the **feature** (F03) and a **screen family** (D05 edit/rename), but
**not** a canonical screen id. The original deferral was therefore not wrong.

**Consequence for F08:** I03's edit/rename/delete path is **not** covered by any of the **12** deferred frames (it was
14 before the F03 amendment of 2026-11-29 moved `946:88`/`946:66` into F03). *(Corrected 2026-11-30: the designs for that
path now exist as `I03b`/`I03c` — see §14 — so the gap is approval and implementation, not design.)* Its gap
is genuine and **design-uncertain** — the canonical frame is named `83_Folder_Create_Edit` (§4 I03), yet the doc-03
row lists only create affordances. Whether an edit state exists in Figma is **unknown** and must not be assumed
in either direction.

**Deliberately not done in this section:** no F08 reclassification, no `docs/03` change, no export, no new screen id.
*(Later note, 2026-11-29: the two frames were subsequently **resolved under F03** as supplementary references
`D03b`/`D05b` — see `F03-SUMMARIES.md` §24. That changes F03, not F08: nothing in F08 was reclassified, and the
conclusion of this section stands.)*

---

## 13. I03 — operation-by-operation design coverage (`85:1203` and related F08 surfaces)

> **Added 2026-11-29.** This answers the question §12 left open — *"whether an edit state exists in Figma"* — for
> every I03 operation, and it **corrects the earlier claim of complete F08 design coverage**. No Figma frame was
> created or edited. **`docs/03` is unchanged.**

### 13.1 The I03 reference, verified

| Field | Verified value |
|---|---|
| Frame name | **`DARK_83_Folder_Create_Edit_Shahad_202305767`** — the name promises *create **and** edit* |
| Node | **`85:1203`** |
| PNG | `docs/design/f08/I03-folder-create-edit-dark-85-1203.png` — 2× (780 × 1688) |
| Specification | `docs/design/specifications/f08/DARK-83-Folder-Create-Edit-Shahad-202305767__85-1203.json` |
| Light counterpart | `I03-folder-create-edit-light-1-2282.png` (archived page) |
| Class / approval | canonical · `PENDING_REVIEW` |
| Designed content (doc 03 §I I03) | *"Folder-name field, colour/icon picker, linked-course selector, initial visibility segmented control, Create."* — **no edit affordance listed** |
| Existing implementation | create **sheet only**; `FolderStore.delete(id:)` exists, **no rename**; no colour field, no course link |

**The name/row contradiction is the finding:** the frame is *called* Create_Edit, while both the documented screen
row and the shipped sheet implement **create only**. That cannot be resolved from the extracted evidence, and must
not be resolved by assuming an edit state exists.

### 13.2 Coverage matrix — every operation classified

| Operation | Classification | Basis |
|---|---|---|
| **Create folder** | **VERIFIED DESIGN** | `85:1203` + create sheet `FolderListView.swift:122–139`, `:158` |
| Name field | **VERIFIED DESIGN** | same frame; present in the sheet |
| Colour / icon picker | **PARTIALLY DESIGNED** | named in the doc-03 row, **not implemented**; not re-verified layer-by-layer in this pass |
| Linked-course selector | **PARTIALLY DESIGNED** | same |
| Initial visibility control | **PARTIALLY DESIGNED** | same |
| **Rename folder** | **DESIGN MISSING** | no frame, no field, no store operation; no deferred frame covers it (§12) |
| **Change folder colour** | **DESIGN MISSING** | no frame; no colour property on `SharedFolder` |
| **Edit existing folder (general)** | **UNRESOLVED** | the frame name implies it; no evidence locates it |
| **Save changes** | **DESIGN MISSING** | no edit surface to save from |
| **Cancel changes** | **PARTIALLY DESIGNED** | the create sheet dismisses; an *edit* cancel is undefined |
| **Delete folder** | **PARTIALLY DESIGNED** | `FolderStore.delete(id:)` exists; **no frame and no UI affordance** evidenced |
| **Delete confirmation** | **DESIGN MISSING — for folders** | the two recovered confirmation frames belong to **F03 summaries** (§12; `F03-SUMMARIES.md` §24) |
| Validation (empty / duplicate name) | **PARTIALLY DESIGNED** | duplicate **member** name has an inline error; folder-name validation is not evidenced as a designed state |
| Activity tab on I02 | **UNRESOLVED** | drawn, absent in code — see §6A |

**Nothing above is "not required":** each operation is named either in the doc-03 row, in the frame name, or in the
store's own API surface — none is an invention.

### 13.3 The genuine gap, stated precisely

**Three missing design states**, all in the **same surface** — an edit/delete path for an existing folder:

| # | Missing state | Affected requirement | Existing task row |
|---|---|---|---|
| **M1** | **Edit-folder sheet** — pre-filled name, colour/icon picker, course link, Save / Cancel | doc 03 §I I03; F08 §4 I03 *"edit path (rename/recolour)"* | the I03 work row (no new id proposed) |
| **M2** | **Rename confirmation** — or the edit sheet's Save, if that is the chosen pattern | same | same |
| **M3** | **Delete confirmation for a folder** — destructive copy stating what survives | `FolderStore.delete(id:)`; no designed copy exists | same |

**Reusable components that already exist (do not commission new visuals):** the sheet/alert chrome **F03 `D03b`**
now demonstrates (`946:66`) for M3's *pattern* — its copy is summary-specific and must be **rewritten**, not copied;
`SFTextField`, `SFPrimaryButton`, `SFErrorBanner` and I03's own picker pattern for M1; `SFMonogram` / `SFChipFlow`
for colour/icon affordances.

### 13.4 Proposed design specification — **for review only, nothing created**

> Recorded so a designer can accept, amend or reject it. **No Figma frame was created or edited.**

**M1 · `I03b` — Edit folder** *(proposed supplementary state of I03, parent `85:1203`)*
- Same sheet geometry as I03's create sheet; title *"Edit folder"*; name field **pre-filled**; the same
  colour/icon picker, linked-course selector and visibility control as I03; primary *"Save changes"*, secondary
  *"Cancel"*.
- **States:** unchanged · edited · invalid (empty name) · error (store write failed).
- **Wiring proposed:** Save → **I02** with the new name; Cancel → **I02** without writing.
- **Blocker:** `SharedFolder` has **no colour/icon or course-link field**, so M1 cannot be fully implemented until
  that model decision is taken.

**M3 · `I03c` — Delete folder confirmation** *(proposed supplementary state)*
- Alert title *"Delete this folder?"*; the body must state what happens to **shared members and referenced items** —
  **not yet decided**, so the copy cannot be finalised.
- Destructive *"Delete"*, *"Cancel"*.
- **Blocker:** the survival policy for members/items is a **product decision**; writing copy now would invent it.

### 13.5 What is required before I03 can be called design-complete

1. **A decision** on whether folder edit/delete is in submission scope at all (I03's row lists **only create**,
   while the frame name says *Create_Edit*).
2. If yes: **either** locate an edit frame this pass could not evidence, **or** approve `I03b`/`I03c` for a designer
   to draw. **Frame creation is outside this assignment.**
3. A model decision on colour/icon and course-link fields.
4. The survival policy for members and items when a folder is deleted.

**No implementation and no runtime verification is claimed for any I03 edit or delete operation.**

### 13.6 Design-versus-implementation status, corrected

The earlier statement that F08's **design-reference readiness is complete** was true of the **eight allocated
references** and **incomplete as a statement about the feature**: I03's edit/delete operations have **no verified
design**. F08's honest design status is:

**8 verified references (7 canonical + 1 variant) · rename/colour/delete states DESIGN MISSING · I03 edit path
UNRESOLVED · I05 design published · no runtime evidence.**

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
4. **Existing implementation and history.** **8 files indexed** · **0** self-declared `TODO`/`FIXME` markers · **8 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 20 references are live-verified for this
   feature (4 production, 5 sample, 3 test-only, 8 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `I02b` | `2448:49` | supplementary / production | PENDING_REVIEW | `I02b-access-denied-dark-2448-49.png` | `DARK-F08-Access-Denied__2448-49.json` |
| `I03b` | `2442:57` | supplementary / production | PENDING_REVIEW | `I03b-folder-edit-dark-2442-57.png` | `DARK-F08-Folder-Edit-Shahad-202305767__2442-57.json` |
| `I03c` | `2446:49` | supplementary / production | PENDING_REVIEW | `I03c-delete-folder-confirm-dark-2446-49.png` | `DARK-F08-Delete-Folder-Confirmation__2446-49.json` |
| `I06b` | `2449:52` | supplementary / production | PENDING_REVIEW | `I06b-remove-member-confirm-dark-2449-52.png` | `DARK-F08-Remove-Member-Confirmation__2449-52.json` |
| `I01` | `85:1112` | canonical / unclassified | PENDING_REVIEW | `I01-folder-list-dark-85-1112.png` | `DARK-81-Folder-Shared-List-Shahad-202305767__85-1112.json` |
| `I02` | `85:1159` | canonical / unclassified | PENDING_REVIEW | `I02-folder-detail-dark-85-1159.png` | `DARK-82-Folder-Detail-Shahad-202305767__85-1159.json` |
| `I03` | `85:1203` | canonical / unclassified | PENDING_REVIEW | `I03-folder-create-edit-dark-85-1203.png` | `DARK-83-Folder-Create-Edit-Shahad-202305767__85-1203.json` |
| `I04` | `85:1232` | canonical / unclassified | PENDING_REVIEW | `I04-folder-invite-members-dark-85-1232.png` | `DARK-84-Folder-Invite-Members-Shahad-202305767__85-1232.json` |
| `I05` | `85:1262` | canonical / unclassified | PENDING_REVIEW | `I05-folder-invite-code-dark-85-1262.png` | `DARK-85-Folder-InviteCode-Share-Shahad-202305767__85-1262.json` |
| `I06` | `85:1285` | canonical / unclassified | PENDING_REVIEW | `I06-folder-permissions-dark-85-1285.png` | `DARK-86-Folder-MemberPermissions-Shahad-202305767__85-1285.json` |
| `I07` | `936:1456` | canonical / unclassified | PENDING_REVIEW | `I07-folder-empty-state-dark-936-1456.png` | `DARK-87-Folder-EmptyState-Shahad-202305767__936-1456.json` |
| `I07b` | `1106:2` | variant / unclassified | PENDING_REVIEW | `I07b-folder-join-by-code-dark-1106-2.png` | `DARK-87b-Folder-JoinByCode-Shahad-202305767__1106-2.json` |
| `SAMPLE_F08_commenter` | `2449:57` | variant / sample | PENDING_REVIEW | `SAMPLE_F08_commenter-dark-2449-57.png` | `DARK-F08-Commenter-SAMPLE__2449-57.json` |
| `SAMPLE_F08_content-action` | `2449:63` | variant / sample | PENDING_REVIEW | `SAMPLE_F08_content-action-dark-2449-63.png` | `DARK-F08-Content-Action-SAMPLE__2449-63.json` |
| `SAMPLE_F08_folder-detail-editor` | `2444:84` | variant / sample | PENDING_REVIEW | `SAMPLE_F08_folder-detail-editor-dark-2444-84.png` | `DARK-F08-Folder-Detail-Editor-SAMPLE__2444-84.json` |
| `SAMPLE_F08_folder-detail-viewer` | `2444:98` | variant / sample | PENDING_REVIEW | `SAMPLE_F08_folder-detail-viewer-dark-2444-98.png` | `DARK-F08-Folder-Detail-Viewer-SAMPLE__2444-98.json` |
| `SAMPLE_F08_joined-viewer` | `2448:53` | variant / sample | PENDING_REVIEW | `SAMPLE_F08_joined-viewer-dark-2448-53.png` | `DARK-F08-Joined-Viewer-SAMPLE__2448-53.json` |
| `TEST_f08_access-harness` | `2448:59` | design-only / test-only | PENDING_REVIEW | `TEST_f08_access-harness-dark-2448-59.png` | `TEST-ONLY-F08-Access-Harness__2448-59.json` |
| `TEST_f08_delete-harness` | `2446:50` | design-only / test-only | PENDING_REVIEW | `TEST_f08_delete-harness-dark-2446-50.png` | `TEST-ONLY-F08-Delete-Harness__2446-50.json` |
| `TEST_f08_edit-harness` | `2442:58` | design-only / test-only | PENDING_REVIEW | `TEST_f08_edit-harness-dark-2442-58.png` | `TEST-ONLY-F08-Edit-Harness__2442-58.json` |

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

    Unfinished today: `FolderDetailView.swift`, `FolderDetailViewModel.swift`, `FolderListView.swift`, `FolderListViewModel.swift`.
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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F08**: **20** reference entries (**7** canonical, **3** design-only), **20** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **8** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F08's indexed files, and that is **not** evidence of completeness — the requirement comparison is still owed, and the per-user authorization gap is a `grep`-visible fact, not a marker. Owner and pending decisions are in the readiness document §1 and §4.

## 14. Implementation register — requirement-level audit (2026-11-30)

**Identifier status.** F08 has **no authoritative task identifier**; `docs/23`'s `T-F08-01…03` are **not activated** and
`T-F08-03` is additionally blocked. Units are keyed on screen code. **Runtime `NOT RUN` everywhere.**

### Reconciliation of §13 — the fresh designs are **published**; the classification is what changed

§13's table says *rename/colour/save changes* and *delete confirmation* are **DESIGN MISSING**. That was true when
written and is **no longer** the state of the design package. Verified against `DESIGN-MANIFEST.json`, 2026-11-30:

| Operation | Design now | Class | Usage | Approval | Implementation |
|---|---|---|---|---|---|
| Edit folder (rename/colour/icon) | **`I03b` `2442:57`** `DARK_F08_Folder_Edit_Shahad_202305767` | **supplementary** (state of `I03`) | **production** | `PENDING_REVIEW` | **absent** |
| Delete folder (confirmation) | **`I03c` `2446:49`** `DARK_F08_Delete_Folder_Confirmation` | supplementary (state of `I03`) | production | `PENDING_REVIEW` | confirmation **absent**; the delete operation **exists** |
| Remove member (confirmation) | **`I06b` `2449:52`** `DARK_F08_Remove_Member_Confirmation` | supplementary (state of `I06`) | production | `PENDING_REVIEW` | confirmation **absent**; `removeMember` **exists** |
| Access denied | **`I02b` `2448:49`** `DARK_F08_Access_Denied` | supplementary (state of `I02`) | production | `PENDING_REVIEW` | **absent** |
| Harnesses | `TEST_f08_{edit,delete,access}-harness` `2442:58`, `2446:50`, `2448:59` | **design-only** | **test-only** | `PENDING_REVIEW` | never app screens |

**Four statements, kept apart:** the design **exists** (node id resolves, PNG + JSON on disk); it is **not approved**;
it is **not implemented**; its **runtime is `NOT RUN`**. It is also **not a new screen** — each is a `supplementary`
*state*, so `TASK-05` applies: they extend `I03`/`I06`/`I02` and open no new task.

**Still needing a decision** (unchanged by the design arriving): the **scope decision** to build edit/delete, the
**model decision** for colour/icon + course link (`SharedFolder` has **no such field** — verified), and the **survival
policy** on deletion (`U10`, open).

### `I01` folder list · **IMPLEMENTED-UNVERIFIED**
`FolderListViewModel` (5 funcs: `load`, `create(ownerName:)`, `delete(_:)`, `itemCount`, `memberCount`). The file states
the honest limit: *"There is no server yet, so every folder on this device was created by the signed-in student"*.

### `I02` folder detail · **IMPLEMENTED-UNVERIFIED**
`FolderDetailViewModel` — `items` (newest first), `members` (`:41`), `availableMaterials()` (`:97`), `addMaterial(_:)`
(`:111`), two tabs.

### `I02b` access denied · **MISSING** (design `2448:49`)
No refusal state. **Rule (`F08-PR06`):** a viewer who may not add sees a stated reason, not a bare disabled control.

### `I03` create folder · **PARTIAL**
Name-only create (`:77`). **Missing:** colour/icon picker, course selector, visibility control — drawn in `docs/03`,
**absent** from `SharedFolder`.

### `I03b` edit folder · **MISSING (mechanism present)** — design `2442:57`
`FolderStore` has no `update`; `add(_ folder:)` **replaces by id** (`FolderStore.swift:28`), so the write path exists
without a new store method. **Missing:** the sheet itself and the fields to edit.

### `I03c` delete confirmation · **PARTIAL** — design `2446:49`
`delete(_:)` → `store.delete(id:)` (`:98–100`); **no confirmation state** in `Features/Folders`. Copy states only what
the code guarantees — `U10` is open.

### `I04` invite by typed name · **IMPLEMENTED-UNVERIFIED**
`addMember(name:permission:)` (`:126–134`) trims and appends. **Verify** the already-a-member guard before adding one.

### `I05` invite code / share link · **MISSING · BLOCKED-DECISION (`F08-DC1`)**
`grep inviteCode` across `Core/Folders` and `Features/Folders` → **comments only**; `SharedFolder` has **no code field**
and `FolderStore` has **no join operation**. Design **is** published (`I05 85:1262`). Option C is **preliminarily**
approved only. **Do not build it.**

### `I06` per-member permissions · **PARTIAL — read this before editing**
- **Exists:** `FolderPermission { view, comment, edit }`, `canAddItems == (self == .edit)` (`SharedFolder.swift:26–37`);
  `setPermission(_:for:)` (`:137–142`); the permission UI.
- **The defect to read for yourself:** `canAddItems` is
  `folder?.owner != nil || members.contains { $0.permission.canAddItems }` (`:54`) — it tests whether **any** member has
  edit, **not whether the current student does**. That is the "display test, not authorisation" in code. **Check what
  `folder?.owner` holds first**; if it is non-`nil` for any viewer the expression is always true.
- **Absent:** server enforcement (local JSON via `FileFolderStore`) and any per-user identity check.
- **Acceptance:** a `view` member cannot add and is told why; an `edit` member can; the owner always can.
  **Fail:** one member's permission enables everyone.

### `I06b` remove member · **PARTIAL** — design `2449:52`
`removeMember(_:)` (`:146–148`) exists; **no confirmation state**.

### `I07` empty state · **IMPLEMENTED-UNVERIFIED** (`936:1456`) · `I07b` join by code · **MISSING** (`1106:2`), depends on `I05`.

**Preserve:** `FolderItem` as a **reference** (`referenceId`, `kind`), never a copy (C-13); `Core/Folders` shared with
**F09**; `M05 GlobalSearchView` built **once**. **Never** describe folder permissions as *enforced*.

**Not inspected:** the two view bodies and `FileFolderStore` beyond its protocol.
