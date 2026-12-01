# F14 — Notifications & Settings

> **Owner:** M1 Saleh · **Tester:** M3 Tasbeeh (`docs/02` §2.3, group **M-A** — unchanged on 1 Dec 2026; note that **M-A now also contains F02**, so the label alone no longer identifies this feature's group membership)
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) Groups B and M · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · dark page **"6 · Screens (dark, default)"** · light **"3 · Light screens (archived, out of scope)"** · exports [`docs/design/f14/`](../design/f14/)
> **Status:** 🟡 Handover Prepared — 9 dark + 4 light frames verified; **9 dark frames layer-inspected** (B08-B13, M01, M02, M06); 13 exported — complete (9 dark + 4 light); **runtime NOT RUN**.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §10.
## 1. Ownership and boundaries

| Item | Value |
|---|---|
| F14 owner / tester | **M1 Saleh** / **M3 Tasbeeh** |
| Settings host | `Features/Notifications/SettingsView.swift` — a **host**, not an auth implementation |
| **M14 seam** | `141_Logout_Confirm` is tagged **F01** in `docs/03` line 333. **F01 owns session and sign-out semantics; F14 owns the Settings host and the confirmation *presentation*.** The two PNGs live in [`docs/design/f01/`](../design/f01/) and are linked here — **not duplicated** |

## 2. Screen inventory (390×844 → 2× 780×1688)

| ID | Verified frame | Dark | Light (archived) | Feature tag in doc 03 | Export |
|---|---|---|---|---|---|
| B08 | `DARK_18_Settings_Main_Saleh_202300540` | **85:365** | **1:449** | F14 | [dark](../design/f14/B08_settings-main_dark_85-365.png) · [light](../design/f14/B08_settings-main_light-archived_1-449.png) |
| B09 | `DARK_19_Settings_Notifications_Saleh_202300540` | **936:1158** | **not located in the inspected scope** | F14 | [dark](../design/f14/B09_settings-notifications_dark_936-1158.png) |
| B10 | `DARK_20_Settings_Accessibility_Saleh_202300540` | **936:1210** | not located | **− (unassigned)** | [B10](../design/f14/B10_settings-accessibility_dark_936-1210.png) |
| B11 | `DARK_21_Settings_Language_Saleh_202300540` | **936:1258** | not located | **"−"** | [B11](../design/f14/B11_settings-language_dark_936-1258.png) |
| B12 | `DARK_22_Settings_AIDataPrivacy_Saleh_202300540` | **936:1307** | not located | **"−"** | [B12](../design/f14/B12_settings-ai-data_dark_936-1307.png) |
| B13 | `DARK_23_Settings_Account_Saleh_202300540` | **936:1357** | not located | **"−"** | [B13](../design/f14/B13_settings-account_dark_936-1357.png) |
| M01 | `DARK_128_Notifications_Inbox_Saleh_202300540` | **85:2392** | [light](../design/f14/M01_notifications-inbox_light-archived_1-762.png) | F14 | [dark](../design/f14/M01_notifications-inbox_dark_85-2392.png) |
| M02 | `DARK_129_Notification_Permission_Request_Saleh_202300540` | **85:2430** | [light](../design/f14/M02_notification-permission_light-archived_1-797.png) | F14 | [dark](../design/f14/M02_notification-permission_dark_85-2430.png) |
| M06 | `DARK_133_Error_NoInternet_OfflineBanner_Saleh_202300540` | **85:2484** | [light](../design/f14/M06_offline-banner_light-archived_1-845.png) | F14 | [dark](../design/f14/M06_offline-banner_dark_85-2484.png) |
| **M14** | `DARK_141_Logout_Confirm_Saleh_202300540` | **85:2527** | **1:882** | **F01** | [F01 dark](../design/f01/M14-logout-confirm-dark-85-2527.png) · [F01 light](../design/f01/M14-logout-confirm-light-archived-1-882.png) |
| M03/M04 | `130_Push_StudyReminder` / `131_Push_QuizDue` | **not located in the inspected scope** | — | F14 | unlocated — **not** asserted absent |

**B10–B13 are Settings-associated design surfaces whose *feature* tag is unassigned in `docs/03`. This file does not assign them to F14**; it records that they exist, are intended to be reached from B08 by design; actual wiring is unverified, and an owner decision is needed (§7.1).

## 3. Visual specification (inspected layers)

**Scale:** 28 title / 22 value / 17 row / 15 value / 13 banner / 12 helper / 11 section label.

- **B08** — `Settings` (28); seven 15 pt rows: `Account · Notifications · Accessibility · Language · AI & Data · Subscription · Sign out` (destructive last).
- **B09** — `Notifications` (28); `REMINDERS` (11) with `Study session reminders`, `Quiz due dates`, `Streak nudge` (17); `UPDATES` (11) with `Tutor announcements`, `Group activity`, `Moderation outcomes`, `Product news` (17); footer `Delivered locally on this device` (12); row `Open notification inbox` (17).
- **B10** — `Accessibility` (28); `Larger text` (+ `Follows the system setting, up t…`), `Reduce motion`, `Dyslexia-friendly spacing`, `High contrast`, `Haptics` (17); `PREVIEW` (11) with `Large text example` + `Every screen scales to AX5 witho…`.
- **B11** — `Language & region` (28); `LANGUAGE` → `App language`, `English` + helper `The app ships in English. Region…`; `REGION` → `Region / Bahrain`, `Currency / BHD`, `Week starts on / Monday`; `PREVIEW` → `English layout`.
- **B12** — `AI & data` (28); `Daily AI limit` + `15 of 40 generations` (22); `ENGINE` → `On-device first`, `Cloud when needed`; `DATA` → `Where AI runs / On-device`, `Delete AI history`, `Export my data`; footer `AI can make mistakes. Answers ar…`; `View AI usage policy`.
- **B13** — `Account` (28); `SIGN IN` → `Email / saleh@polytechnic.bh`, `Password / Change`, `Two-factor / Off`; `PLAN` → `Current plan / Plus · active`; `DANGER ZONE` → `Delete account` (+ `Permanently removes your materia…`), `Sign out`.
- **M01** — `Notifications` (28); `Today` section: emoji + `Streak extended to 12 days` / `2h ago`, `18 flashcards are due` / `5h ago`, `Chemistry session at 18:30` / `8h ago`; `Earlier`: `Mohammed shared a folder` / `Yesterday`, `Trees quiz graded - 80%` / `2 days ago`.
- **M02** — bell (26), `Stay on track` (26), `Turn on reminders so your revisi…` (15), `Enable notifications` (17), `Not now` (16).
- **M06** — banner `⚠ Offline - 3 changes will sync` (13); `Library` (22) + `cached` chip; rows `Lecture 4 - Trees.pdf / Available offline`, `Chem notes / Available offline`, `Linear slides / Not downloaded — tap to save`; footer `Changes queue locally and sync w…` (12).

## 4. Verified code and gaps

`36e6a2e` (identical to `origin/develop` `4a7ab1b`): `Features/Notifications` **7 files**, `Core/Notifications` **8**.

| Behaviour | Evidence | Status |
|---|---|---|
| Settings navigation | `SignedInHomeView.swift:504` → `SettingsView` (120 L, rows only) | **host implemented** |
| Preferences + persistence | `NotificationPreferencesView/VM`, `NotificationPreferences`, `FileNotificationStore`, `NotificationStore` | **implemented** |
| Primer → system prompt | `NotificationPreferencesView:70` presents `NotificationPermissionView`; `NotificationAuthorizer` | **implemented**, grant **runtime-unverified** |
| Permission denied | `InMemoryNotificationAuthorizer` (tests only); no denial UI evidenced | **partial** |
| Scheduling / delivery | `NotificationScheduler`, `NotificationReminderPlanner`, `StudyNotification` | **seam only** — no proof a notification is posted |
| Inbox | `NotificationsInboxView/VM` at `:472` | **implemented**; grouping/swipe unverified |
| Appearance | `DesignSystem/Appearance.swift` + `RootView` `.preferredColorScheme` | **implemented** |
| Language / RTL | `L10n` + `Core/Localisation`; **no in-app switch found** | **missing** vs B11 |
| Account (B13) | Dedicated screen not evidenced in the inspected branch; existing authentication and subscription capabilities must be assessed separately | **not evidenced in scope** |
| AI & data (B12) | Dedicated screen not evidenced in the inspected branch; existing shared F13/F15 capabilities must be assessed separately | **not evidenced in scope** |
| Offline banner | Banner host and sync-queue behaviour were not evidenced in the inspected scope - do not infer repository-wide absence | **not evidenced in scope** |
| Subscription row | B08 row | **navigation only** (F13 owns the flow) |
| Sign-out confirmation | `SettingsView.swift` calls `signOut()` **immediately** (`docs/13:48`) | **missing** (§5) |

**Tests:** notification tests were identified (`NotificationStoreTests`, `NotificationViewModelTests`); dedicated settings, appearance, language and permission-denial tests were not identified in the inspected scope.

## 5. The F01 / M14 boundary

F01 owns authentication and sign-out semantics; **F14 owns the Settings host and the confirmation presentation**. Design references: `DARK_141_Logout_Confirm_Saleh_202300540` (**85:2527**, dark) and `141_Logout_Confirm_Saleh_202300540` (**1:882**, archived light). Both are exported to [`docs/design/f01/`](../design/f01/) and referenced from [F01](F01-AUTHENTICATION.md), with no duplicate copies under f14. Observed controls: Sign out?, Keep offline copies, Sign out and Cancel. **Keep offline copies is a design requirement, not a verified capability.** Offline-copy retention semantics remain unverified; do not implement or imply retention without confirmed storage behaviour and scope approval.

## 6. Rules, states, acceptance

**Rules:** preferences are local-first per device (frame copy `Delivered locally on this device`); copy must not promise push delivery, sync counts or guarantees the code cannot prove; sign-out is destructive and needs confirmation; any language switch scope and approach remain an owner decision.

**States:** permission — primer → system prompt → **denied (offer a Settings deep link, never a dead end)** → `Not now` allows a later re-ask; inbox — loading / `No notifications yet` / grouped / read-unread / error; settings — always available offline (local store); banner — only when the network is actually unreachable, and **no fabricated queue count**.

**Acceptance (pass):** B08 from SignedInHomeView → B09 toggles persist across relaunch → permission resolved before any local notification → M01 groups by day with relative times → M06 appears only when offline.
**(fail):** deny permission → clear explanation + iOS Settings link, toggles do not pretend to work; tap `Sign out` → **confirmation appears** (today it does not); offline with no queue → no invented sync count.

## 7. MVVM mapping, decisions, protocol, prompt

`Features/Notifications/{Views,ViewModels}` ← the 7 files, **no moves**; `Core/Notifications/*` stays shared via `AppContainer`. **No wrapper service**: authorizer/scheduler/store already serve that role.

**Decisions:** 1. Do **B10–B13** belong to F14 (tagged "−" in `docs/03`)? 2. Screens or sections of B08? 3. M14 dialog only, or + offline-copies control (needs storage semantics)? 4. Are **130/131** screens or documentation artefacts — and does delivery exist independently of a preview? 5. Is an in-app language switch in scope?

**Protocol:** 1 verify repo/branch → 2 read this file + doc 19 + exports → 3 audit both folders, list what exists → 4 resolve decisions → 5 map to target folders without moves → 6 implement approved screens/states only → 7 verify permission/denial/delivery paths → 8 verify AX5, EN/AR RTL, dark/light → 9 build + tests, quote output, mark NOT RUN → 10 exact diff, then **wait** for commit approval, again for push/PR. Never push to `develop`/`main`.

> **Starter prompt:** Implement **F14 Notifications & Settings** in `IntelligentLearningPlatform` (SwiftUI, MVVM). Read `docs/handover/F14-NOTIFICATIONS-SETTINGS.md`, doc 19 §1–§5, `docs/design/f14/`, and the M14 frames in `docs/design/f01/`. Code exists in `Features/Notifications` (7) + `Core/Notifications` (8) — audit first. Implement only approved gaps for B08, B09, M01, M02, M06 and the **F01-owned M14 confirmation** (immediate `signOut()` today). B10-B13 and any language switch remain excluded until explicitly approved, and never claim push delivery, sync counts or offline retention the code cannot prove. Run build + notification tests, report diff/per-screen status and AX5/EN-AR evidence (NOT RUN if unavailable), and never commit or push without separate approvals or to a protected branch.


## 8. B10-B13 implementation requirements (evidence complete)

The four Settings child surfaces were layer-inspected; their observed content is recorded in section 3. Implementation requirements below are **derived from the observed labels**, and are marked as proposed where the design shows no behaviour:

| Screen | Observed controls | Implementation requirement | Status |
|---|---|---|---|
| B10 Accessibility | Larger text, Reduce motion, Dyslexia-friendly spacing, High contrast, Haptics; PREVIEW with an AX5 statement | App-controlled preferences affect the app only. iOS system accessibility settings remain user-controlled. The AX5 preview must be a live sample, not a screenshot. | Proposed; conditional on ownership and scope approval |
| B11 Language & region | App language (English), helper stating the app ships in English; Region Bahrain, Currency BHD, Week starts on Monday; English layout preview | Region/currency/date-format must be read from locale, not hard-coded; an in-app language switch is **not** implemented and must not be faked — the row stays read-only until it is | Proposed; conditional on ownership and scope approval |
| B12 AI & data | Daily AI limit 15 of 40 generations; ENGINE On-device first / Cloud when needed; DATA Where AI runs (On-device), Delete AI history, Export my data; disclaimer; AI usage policy link | The counters must read the real F13/F15 entitlement and usage; Delete AI history and Export my data require real storage implementations before the rows are enabled | Proposed; conditional on ownership and scope approval |
| B13 Account | SIGN IN (email, Password/Change, Two-factor/Off); PLAN (Current plan, Plus active); DANGER ZONE (Delete account with permanence warning, Sign out) | Sign out routes through the F01-owned M14 confirmation. Delete account requires a destructive confirmation flow, verified server deletion and re-authentication; these capabilities remain unverified in the inspected scope. The plan row links to F13. | Proposed; conditional on ownership and scope approval |

**Ownership:** Dedicated B10-B13 screens are not evidenced in the inspected branch. Existing shared capabilities must be assessed separately. All four proposed surfaces remain conditional on ownership and scope approval.

## 9. Acceptance matrix - 9 F14 screens and M14 boundary

| Screen | Implementation evidence | Navigation | Pass scenario | Failure scenario | Tests |
|---|---|---|---|---|---|
| B08 | SettingsView (host) | SignedInHomeView:504 | seven rows incl destructive sign out | sign out without confirmation | required |
| B09 | NotificationPreferencesView + FileStore | from B08 | toggles persist | toggle resets | NotificationStoreTests |
| B10 | proposed - system accessibility settings remain user-controlled | from B08, intended design | approved app preferences affect the app only | app claims to modify system-wide settings | required |
| B11 | proposed - no in-app language switch | from B08 | locale formats respected | hard-coded BHD | required |
| B12 | proposed - F13/F15 own usage | from B08 | real counters | fabricated 15 of 40 | required |
| B13 | proposed - F01/F13 capabilities | from B08 | sign out via M14 | deletion without server flow | required |
| M01 | NotificationsInboxView/VM | SignedInHomeView:472 | grouped by day | unread lost | NotificationViewModelTests |
| M02 | NotificationPermissionView + Authorizer | sheet from B09 | primer then system prompt | denial dead end | required |
| M06 | unverified - retention semantics not verified | global | banner only when offline | sync count invented | required |
| M14 | SettingsView signs out immediately | from B08/B13 | confirmation, Cancel keeps session | one-tap sign out | required |

## 10. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F14`. Specifications: `docs/design/specifications/f14/`.

### 10.1 Verified references (9)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| B08 | `85:365` | `DARK_18_Settings_Main_Saleh_202300540` | `B08_settings-main_dark_85-365.png` | `29e08d94dd07` | `DARK-18-Settings-Main-Saleh-202300540__85-365.json` | canonical | unchanged | — |
| M01 | `85:2392` | `DARK_128_Notifications_Inbox_Saleh_202300540` | `M01_notifications-inbox_dark_85-2392.png` | `1d6709d84caf` | `DARK-128-Notifications-Inbox-Saleh-202300540__85-2392.json` | canonical | unchanged | — |
| M02 | `85:2430` | `DARK_129_Notification_Permission_Request_Saleh_202300540` | `M02_notification-permission_dark_85-2430.png` | `c71d1e3fb8dc` | `DARK-129-Notification-Permission-Request-Saleh-202300540__85-2430.json` | canonical | unchanged | — |
| M06 | `85:2484` | `DARK_133_Error_NoInternet_OfflineBanner_Saleh_202300540` | `M06_offline-banner_dark_85-2484.png` | `1e0cb50d909c` | `DARK-133-Error-NoInternet-OfflineBanner-Saleh-202300540__85-2484.json` | canonical | unchanged | — |
| B09 | `936:1158` | `DARK_19_Settings_Notifications_Saleh_202300540` | `B09_settings-notifications_dark_936-1158.png` | `efd08f655b1c` | `DARK-19-Settings-Notifications-Saleh-202300540__936-1158.json` | canonical | unchanged | — |
| B10 | `936:1210` | `DARK_20_Settings_Accessibility_Saleh_202300540` | `B10_settings-accessibility_dark_936-1210.png` | `c9c0496b7bc2` | `DARK-20-Settings-Accessibility-Saleh-202300540__936-1210.json` | canonical | unchanged | — |
| B11 | `936:1258` | `DARK_21_Settings_Language_Saleh_202300540` | `B11_settings-language_dark_936-1258.png` | `dde452322110` | `DARK-21-Settings-Language-Saleh-202300540__936-1258.json` | canonical | unchanged | — |
| B12 | `936:1307` | `DARK_22_Settings_AIDataPrivacy_Saleh_202300540` | `B12_settings-ai-data_dark_936-1307.png` | `c53ec8517c1f` | `DARK-22-Settings-AIDataPrivacy-Saleh-202300540__936-1307.json` | canonical | unchanged | — |
| B13 | `936:1357` | `DARK_23_Settings_Account_Saleh_202300540` | `B13_settings-account_dark_936-1357.png` | `4b6a1d0bc20d` | `DARK-23-Settings-Account-Saleh-202300540__936-1357.json` | canonical | unchanged | — |

All 9 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 10.2 What changed against the previous design

No new or changed references: all 9 frames (B08–B13, M01, M02, M06) are byte-identical. The M14 seam belongs to F01 and is not counted here.

### 10.3 Task continuation (no new task ids)

This handover records its tasks as table rows without stable ids. They are **unchanged**: this sync adds no task,
subtask or part, and renumbers nothing. Where §10.5 adds a state, extend the existing row that owns the
screen named in the group label.

### 10.4 Implementation guidance (SwiftUI)

- M14's confirmation dialog is F01's task `T-F01-01` but lives in this feature's Settings view — coordinate rather than duplicating.
- **Preserve:** Settings main, notifications, accessibility, language, AI-data, account, the inbox, the permission prompt and the offline banner.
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

- M03/M04 (push frames) remain unlocated; "not located" is not evidence of absence.
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

---

## 11. The shared AI privacy contract (owned jointly with F15)

> **Approval status.** **PRELIMINARILY APPROVED by Tasbeeh.** Not team-approved, **not implemented**, **not
> tested**. This is the **settings-side** half of `docs/21` **C-12**; the enforcement half is
> `F15-AI-COMPANION.md` §26.5.

**Measured starting point, stated honestly:** before this section the repository contained **no** record of
the privacy modes on this feature — a grep for `On-device Only`, `Ask Before Using Cloud` and `privacy mode`
returned **0** hits in this handover. That gap is what this section closes; it does not claim the surface
exists.

| ID | Rule | Status |
|---|---|---|
| **PRIV-1** | Three modes, and only three: **`On-device Only`** · **`Ask Before Using Cloud`** · **`Allow Cloud Fallback`**. No fourth option, no hidden default. | DIRECTION |
| **PRIV-2** | **The default is not confirmed.** It must not be assumed, hard-coded, or described in copy until decided. `OPEN` in doc 20 §7. | **OPEN** |
| **PRIV-3** | **F14 stores and renders** the choice; **F15 obeys** it and reports which tier answered. Neither may implement the other's half. | DIRECTION |
| **PRIV-4** | A mode change **takes effect without a relaunch** and applies to the next request, not to already-completed ones. | DIRECTION |
| **PRIV-5** | **`On-device Only` never reaches a network path**, and when it cannot answer it says so — it does not fall back silently. | DIRECTION |
| **PRIV-6** | **No automatic upload of raw materials or raw audio** under any mode; the UI states what leaves the device. | DIRECTION |
| **PRIV-7** | **Cloud processing ≠ cloud synchronization.** D24 keeps raw material on the device; derived data may sync. Copy must not conflate them. | DIRECTION |
| **PRIV-8** | **"Delete AI Data"** obeys F15 §26.8: explicit scope, no unrelated learning records, no allowance reset, no resurrection by a late response. Requests for deletion are **surfaced here** and executed under those rules. | DIRECTION |
| **PRIV-9** | The **feature tag for B10–B13 is unresolved** (doc 03 records "−"; doc 17 §6 records the ambiguity). Until it is ruled, this contract is hosted in F14 because the surface is, **not** because ownership has been decided. | **CONFLICTING** |
| **PRIV-10** | Privacy copy must be **truthful about routing**. The F01 §4 finding — an onboarding claim that files are "never uploaded to be processed" while `AIRouter` can reach a cloud tier — must not be repeated here. | DIRECTION |

**Acceptance (pass / fail).** *Pass:* changing the mode takes effect on the next request; `On-device Only`
cannot reach the network and says so; no raw material or audio is uploaded; deletion removes only its stated
scope. *Fail:* a silent tier switch; a mode that needs a relaunch; a "delete" that clears progress or resets
the allowance.

---

## 12. Continuation instructions — what to do next, in order

| # | Step | Stop if |
|---|---|---|
| 1 | Read §4 (*verified code and gaps*), §6 (*rules, states, acceptance*) and §8 (B10–B13 requirements) before touching a file | you cannot quote which requirement you are implementing |
| 2 | Reuse `SettingsView` for the hub, `NotificationInboxView` for M01, `NotificationPermissionView` for M02 and `Appearance` for theming. **Do not add a second settings surface** | a new shared component or an `AuthService` change is needed |
| 3 | Implement only rows whose requirement already exists in §8; a row with no requirement is not built | a row's copy or behaviour is not in §8 and not in a recorded decision |
| 4 | Measure the **privacy-mode** rows against §11 — they are `DIRECTION`, so they may be **described** but not implemented as if approved | you find yourself choosing a default mode (PRIV-2 is `OPEN`) |
| 5 | Leave **M14 sign-out confirmation** to F01 `T-F01-01`; F14 owns the **host**, F01 owns the semantics | you are about to implement the dialog here |
| 6 | State the **B10–B13 tag** conflict as a blocker, never resolve it by silently assigning the screens | the tag must be decided (`PRIV-9`) |
| 7 | Record pass/fail evidence per §9's acceptance matrix; screenshots are evidence, a prototype is not | a claim would rest on a Figma prototype alone |

**Existing identities preserved:** F14's screens (B08, B09, M01, M02, M06, B10–B13), the M14 seam and the
nine-screen acceptance matrix in §9 are unchanged by this section. **No task id is created, renamed or
consumed** — the Batch 04 proposals remain provisional (`docs/23`).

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
4. **Existing implementation and history.** **17 files indexed** · **0** self-declared `TODO`/`FIXME` markers · **17 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 9 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 9 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `B08` | `85:365` | canonical / unclassified | PENDING_REVIEW | `B08_settings-main_dark_85-365.png` | `DARK-18-Settings-Main-Saleh-202300540__85-365.json` |
| `B09` | `936:1158` | canonical / unclassified | PENDING_REVIEW | `B09_settings-notifications_dark_936-1158.png` | `DARK-19-Settings-Notifications-Saleh-202300540__936-1158.json` |
| `B10` | `936:1210` | canonical / unclassified | PENDING_REVIEW | `B10_settings-accessibility_dark_936-1210.png` | `DARK-20-Settings-Accessibility-Saleh-202300540__936-1210.json` |
| `B11` | `936:1258` | canonical / unclassified | PENDING_REVIEW | `B11_settings-language_dark_936-1258.png` | `DARK-21-Settings-Language-Saleh-202300540__936-1258.json` |
| `B12` | `936:1307` | canonical / unclassified | PENDING_REVIEW | `B12_settings-ai-data_dark_936-1307.png` | `DARK-22-Settings-AIDataPrivacy-Saleh-202300540__936-1307.json` |
| `B13` | `936:1357` | canonical / unclassified | PENDING_REVIEW | `B13_settings-account_dark_936-1357.png` | `DARK-23-Settings-Account-Saleh-202300540__936-1357.json` |
| `M01` | `85:2392` | canonical / unclassified | PENDING_REVIEW | `M01_notifications-inbox_dark_85-2392.png` | `DARK-128-Notifications-Inbox-Saleh-202300540__85-2392.json` |
| `M02` | `85:2430` | canonical / unclassified | PENDING_REVIEW | `M02_notification-permission_dark_85-2430.png` | `DARK-129-Notification-Permission-Request-Saleh-202300540__85-2430.json` |
| `M06` | `85:2484` | canonical / unclassified | PENDING_REVIEW | `M06_offline-banner_dark_85-2484.png` | `DARK-133-Error-NoInternet-OfflineBanner-Saleh-202300540__85-2484.json` |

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

    Unfinished today: `ProfileEditView.swift`, `ProfileEditViewModel.swift`.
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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F14**: **9** reference entries (**9** canonical, **0** design-only), **9** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **17** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F14's indexed files, and that is **not** evidence of completeness — the `B10–B13` tag conflict is the open item. Owner and pending decisions are in the readiness document §1 and §4.


## 13. Implementation register — requirement-level audit (2026-11-30)

**Identifier status.** F14 has **no authoritative task identifier**; `docs/23`'s `T-F14-01…04` are **not activated**.
Nine canonical references, all `PENDING_REVIEW`. **Runtime `NOT RUN`.**

### Appearance: Dark / Light / System Default — **IMPLEMENTED-UNVERIFIED, and the default is `.dark`**
- **The approved default, from evidence:** `DesignSystem/Appearance.swift` — *"Rule A — dark mode is the base and the
  default"*, `static let default: AppAppearance = .dark`. This is the only place a default is declared, deliberately:
  *"`@AppStorage` returns the value declared at the property when the key has never been written"*.
- **The three cases:** `enum AppAppearance { dark, light, system }` with `colorScheme` mapping `system → nil` (SwiftUI's
  "no opinion, follow the system"), and display names from `L10n`.
- **Persistence:** one key, `studyforge.appearance`, written by the Settings picker
  (`Features/Notifications/SettingsView.swift:35`) and **read by the root**: `App/RootView.swift:58`
  (`@AppStorage(...) = AppAppearance.default`) applied at `:172` (`.preferredColorScheme(appearance.colorScheme)`) with the
  comment *"Rule A. `AppAppearance.system` maps to `nil` here"*.
- **Therefore:** appearance switching across the app **is implemented** — Dark (default), Light, System Default — and it
  survives relaunch. It is `IMPLEMENTED-UNVERIFIED` because nothing was launched. **Do not redesign, audit or re-extract
  Light Mode** (`FC-15`, `TRACE-09`): the light frames stay archived reference.
- **Acceptance:** first launch is dark regardless of the device; switching to Light changes the root without relaunch;
  System Default follows the device; a relaunch keeps the choice; a stale stored raw value falls back to **dark** (the
  file states this is the safe direction). **Pass/Fail** accordingly.

### Quiet Hours and notification preferences — **IMPLEMENTED-UNVERIFIED (mechanism) · POLICY OPEN**
- `Core/Notifications/NotificationPreferences.swift`: `studyReminders`, `quizDue`, `groupActivity`, and
  `quietHoursEnabled` (**default `false`**), `quietStartHour = 22`, `quietEndHour = 7` (`:41–43`), with the documented
  first-run intention (*"the study-related kinds on, quiet hours off"*).
- `NotificationReminderPlanner.reminders(...)` is **pure** and the file says it exists so *"the quiet-hours wrap"* can be
  tested without a store, clock or screen. **Rebuild is forbidden; reuse it.**
- **What is unresolved is the policy, not the code:** for a reminder that falls inside quiet hours, is it **held until
  `quietEndHour`** (what the exploratory `F06-S5-NOTIF-SUPPRESSED` frame implies) or handled as PR #154 does? That is
  **`J-19`, open**, and it crosses **F06** (C-07). **Implement nothing** until one rule is recorded, and never let a
  suppressed reminder change the plan.

### Permission states, inbox and preferences screens — **PARTIAL**
- `NotificationAuthorizer` / `SystemNotificationAuthorizer` / `InMemoryNotificationAuthorizer` +
  `NotificationPermissionView(Model)` + `NotificationsInboxView(Model)` (sections) exist → the **permission-denied**
  state and the **inbox** have surfaces.
- **Rule:** a denied permission is a **visible state with guidance**, and must **not** re-prompt. Verify it rather than
  re-implement; `NotificationStoreTests`, `NotificationViewModelTests` exist.

### Settings rows that lead somewhere real — **PARTIAL · `B10–B13` CONFLICTING**
`SettingsView` renders an appearance section + footer, then labelled `NavigationLink` sections
(`:42,56,64,78,86`) and a destructive sign-out row. **`B10–B13`'s feature tag is CONFLICTING** (`docs/03` tags `−`,
`docs/17` §6 records the ambiguity) — so **which feature owns the AI-privacy row is not settled**. Present the rows;
**do not choose an owner or a default**.

### AI privacy modes — **DOCUMENTED, NOT IMPLEMENTED · `U4` OPEN**
Three modes (`On-device Only` · `Ask Before Using Cloud` · `Allow Cloud Fallback`) are specified in `§11` and `C-12`, and
**the default is explicitly unconfirmed**. Describe the modes; **do not hard-code a default**; `P04-R3` forbids assuming
one. F15 obeys whatever is stored, and neither feature may invent it.

### The M14 seam — **F01-owned**
The sign-out row on this screen is F01's `T-F01-01` (no confirmation dialog yet — see F01 §24). Do not implement M14's
confirmation here as a second copy; it is one control on this screen with an F01 task.

**Not inspected:** `NotificationsInboxViewModel` sorting/sectioning internals, `FileNotificationStore` beyond its
protocol, `ProfileEditView(Model)` (indexed under F14).