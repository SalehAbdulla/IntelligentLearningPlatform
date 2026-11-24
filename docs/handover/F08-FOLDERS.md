# F08 · Shared Study Folders — SwiftUI developer handover

> **Developer:** M4 Shahad Abdulla (`202305767`) · **Primary tester:** **M1 Saleh** (`docs/02` §7)
> **Handover status: Handover Prepared — Visual Verification Pending.** All 7 dark frames, 6 archived light frames and the `87b` join-by-code state are verified and exported (§3–§4); **no runtime evidence exists**.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) §I · **Index:** [README](README.md)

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
| — | **I05 genuinely missing:** no invite code, share link or QR anywhere; `Core/Folders/FolderStore.swift:18–31` exposes only `all / folder(id:) / add / delete` — **no member or invite operation at all**. |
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

### I05 · Invite code / share — ❌ genuinely missing
- **Reference:** dark `DARK_85_Folder_InviteCode_Share_Shahad_202305767` `85:1262` → `I05-folder-invite-code-dark-85-1262.png`; light `85_Folder_InviteCode_Share` `1:2335`.
- **Existing:** **nothing.** No code generator, no share sheet, no QR, and **no store field** to hold a code (`SharedFolder` has no `inviteCode`).
- **Prerequisite:** the model needs an invite-code field (or a server-issued code) — an owner/backend decision, **not** something to invent locally.
- **Pass:** a 6-character code is shown, copyable, and joining with it adds the student as a member. **Fail:** a code that no join path accepts.

### I06 · Member permissions — ✅ implemented
- **Reference:** dark `DARK_86_Folder_MemberPermissions_Shahad_202305767` `85:1285` → `I06-folder-permissions-dark-85-1285.png`; light `1:2355`.
- **Existing:** `FolderDetailView.swift:137–141` `membersSection`; per-member permission menu (accessibility note `:11–12`); the **owner row is locked**; `FolderPermission` (`SharedFolder.swift:26`) with `canAddItems` only for `.edit` (`:37`).
- **Required change:** confirm the frame's three-way control (View / Comment / Edit) against the enum — **if the enum lacks `.comment`, that is a model change to agree, not to add silently.**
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

Located in the F08 sweep. **Name-verified only (not visually inspected)**: it is a **folder join-by-code** frame — the counterpart of I05's code, i.e. the state a student sees when *entering* a code. **It is not an I07 empty-state variant** and must not be counted as one. It is **not exported**; the ID is recorded so the next pass can capture it.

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
| Missing | **I05** |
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




## 5. Dependencies & boundaries

`Core/Folders` (primary) · **`Core/Materials`** (folder items are materials — F02 owns the shape) · `Core/Profile` (member identity/avatars) · `DesignSystem` (`SFCard`, `SFEmptyStateView`, `SFMonogram` for avatars, `SFSegmentedField` for permissions, `SFErrorBanner`, `SFChipFlow`). **F09 reuses folder boards for pinned resources** — agree the item model with F09. **F16's `Core/Groups/Moderation` is out of bounds.**




## 6. Outstanding decisions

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
