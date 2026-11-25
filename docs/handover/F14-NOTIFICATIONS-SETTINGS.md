# F14 — Notifications & Settings

> **Owner:** M1 Saleh · **Tester:** M3 Tasbeeh (`docs/02` §4, M-A)
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) Groups B and M · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · dark page **"6 · Screens (dark, default)"** · light **"3 · Light screens (archived, out of scope)"** · exports [`docs/design/f14/`](../design/f14/)
> **Status:** 🟡 Handover Prepared — 9 dark + 4 light frames verified; **9 dark frames layer-inspected** (B08-B13, M01, M02, M06); 13 exported — complete (9 dark + 4 light); **runtime NOT RUN**.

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
