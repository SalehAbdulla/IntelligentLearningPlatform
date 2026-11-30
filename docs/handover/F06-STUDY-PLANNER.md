# F06 — Study Plan & Adaptive Re-planning

> **Owners:** **M3 Tasbeeh** (implementation) · **M5 Fatema** (primary tester) · **M1 Saleh** (secondary tester) — [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3, §7
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (G01–G09) · **Figma map:** [doc 17](../17-FIGMA-FEATURE-MAP.md)
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only. **20 dark references are prepared locally** in [`docs/design/f06/`](../design/f06/) at 2× (780 × 1688) — **exported 2026, uncommitted at the time of writing**; the index is §2.2. **No archived-light reference exists for F06** — Light Mode is a **required later workstream**, not an exclusion (see §13).
> **Status:** 🟡 **Handover Prepared — implementation in progress.** Three historical work items are delivered; the availability model is the open spine.
>
> **Provenance warning — read this first.** Only **`F06 Task 01`**, **`F06 Task 02`** and **`F06 Task 03`** are **historical formal task IDs**, evidenced by test-file headers and PR bodies. `F06-A`…`F06-F` are **proposed** subdivisions and candidates; `F06-N1`…`F06-N6` are **newly identified requirements**. They are labelled that way throughout and must never be cited as pre-existing task IDs.
>
> **GitHub Projects reconciliation: PENDING.** The `read:project` scope could not be obtained, so no Project task has been read. This file is written from the **repository register** per the approved fallback. If a Project item later contradicts anything here, this file is corrected before any related description is edited.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §24.
## 1. Ownership, testers, evidence basis

| Item | Value |
|---|---|
| Developer | **M3 Tasbeeh Saeed** (`202305409`, `Tasbeeh37`) |
| Primary tester | **M5 Fatema** — tests F06, never edits it |
| Secondary tester | M1 Saleh |
| Lane | `Core/Planning/`, `Features/StudyPlan/` (+ `PROJECT_WIDE=1`, `tools/check-lane.sh:248–254`) |
| Evidence used | read-only Figma layer + reaction inspection; source-tree reads; PR bodies; merged commits; test-file headers |
| **Not evidenced** | **no runtime pass, no simulator run, no VoiceOver walk, no RTL screenshot, no device pass, no Light-mode audit** |

## 2. Allocated screens — the 9 canonical specifications

Frame names are exact as they appear in the file. `?node-id=` uses Figma's dash form.

| ID | Screen | Exact frame name | Frame ID | Link |
|---|---|---|---|---|
| G01 | Wizard 1/4 — Subjects | `DARK_60_StudyPlan_Wizard_Subjects_Tasbeeh_202305409` | `85:1984` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-1984) |
| G02 | Wizard 2/4 — Availability | `DARK_61_StudyPlan_Wizard_Availability_Tasbeeh_202305409` | `85:2015` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2015) |
| G03 | Wizard 3/4 — Deadlines | `DARK_62_StudyPlan_Wizard_Deadlines_Tasbeeh_202305409` | `85:2091` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2091) |
| G04 | Wizard 4/4 — Intensity | `DARK_63_StudyPlan_Wizard_Intensity_Tasbeeh_202305409` | `85:2124` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2124) |
| G05 | Generating | `DARK_64_StudyPlan_Generating_Tasbeeh_202305409` | `85:2153` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2153) |
| G06 | Calendar — Week | `DARK_65_StudyPlan_Calendar_Week_Tasbeeh_202305409` | `85:2175` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2175) |
| G07 | Calendar — Month | `DARK_65d_StudyPlan_Calendar_Month_Tasbeeh_202305409` | `841:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=841-2) |
| G08 | Session Detail | `DARK_68_StudyPlan_Session_Detail_Tasbeeh_202305409` | `85:2217` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2217) |
| G09 | Missed Session / Re-plan | `DARK_68b_StudyPlan_MissedSession_Reschedule_Tasbeeh_202305409` | `703:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=703-2) |

> **Screen-number drift, recorded not fixed.** [doc 03](../03-SCREEN-INVENTORY.md) G07/G08/G09 name frames `66`/`67`/`68`; Figma's `66` is `…FocusSession` (`731:2`) and `67` is `…FocusSummary` (`733:2`). The correct names are above. **The `docs/03` correction is held for separate approval** and is not applied.

### 2.1 Supplementary variants (27 exist; 5 proposed for export)

| Variant | Frame | ID | Why it matters |
|---|---|---|---|
| Focus loop | `DARK_66_StudyPlan_FocusSession` | `731:2` | the session actually happens |
| Focus summary | `DARK_67_StudyPlan_FocusSummary` | `733:2` | completion outcome |
| Calendar accepted | `DARK_65b_StudyPlan_Calendar_Accepted` | `712:2` | the accepted-plan state |
| Session added | `DARK_65c_StudyPlan_Calendar_SessionAdded` | `772:2` | manual add result |
| Add session | `DARK_70_StudyPlan_AddSession` | `748:2` | the only manual-creation surface |

### 2.2 Exported design references — 20 dark PNGs in [`docs/design/f06/`](../design/f06/)

All are **2× PNG, 780 × 1688**, exported from the live file at scale 2. Naming follows the repository convention `<CODE>-<slug>-<mode>-<nodeId>.png`. **Design authorship is M3's** (`Tasbeeh_202305409`); the **export date is not the design date** and is not claimed as creation evidence.

| Code | Frame (exact) | Node ID | PNG |
|---|---|---|---|
| G01 | `DARK_60_StudyPlan_Wizard_Subjects_Tasbeeh_202305409` | `85:1984` | [`G01-subjects-wizard-dark-85-1984.png`](../design/f06/G01-subjects-wizard-dark-85-1984.png) |
| G02 | `DARK_61_StudyPlan_Wizard_Availability_Tasbeeh_202305409` | `85:2015` | [`G02-availability-wizard-dark-85-2015.png`](../design/f06/G02-availability-wizard-dark-85-2015.png) |
| G03 | `DARK_62_StudyPlan_Wizard_Deadlines_Tasbeeh_202305409` | `85:2091` | [`G03-deadlines-wizard-dark-85-2091.png`](../design/f06/G03-deadlines-wizard-dark-85-2091.png) |
| G04 | `DARK_63_StudyPlan_Wizard_Intensity_Tasbeeh_202305409` | `85:2124` | [`G04-intensity-wizard-dark-85-2124.png`](../design/f06/G04-intensity-wizard-dark-85-2124.png) |
| G05 | `DARK_64_StudyPlan_Generating_Tasbeeh_202305409` | `85:2153` | [`G05-generating-dark-85-2153.png`](../design/f06/G05-generating-dark-85-2153.png) |
| G06 | `DARK_65_StudyPlan_Calendar_Week_Tasbeeh_202305409` | `85:2175` | [`G06-calendar-week-dark-85-2175.png`](../design/f06/G06-calendar-week-dark-85-2175.png) |
| G07 | `DARK_65d_StudyPlan_Calendar_Month_Tasbeeh_202305409` | `841:2` | [`G07-calendar-month-dark-841-2.png`](../design/f06/G07-calendar-month-dark-841-2.png) |
| G08 | `DARK_68_StudyPlan_Session_Detail_Tasbeeh_202305409` | `85:2217` | [`G08-session-detail-dark-85-2217.png`](../design/f06/G08-session-detail-dark-85-2217.png) |
| G09 | `DARK_68b_StudyPlan_MissedSession_Reschedule_Tasbeeh_202305409` | `703:2` | [`G09-missed-session-reschedule-dark-703-2.png`](../design/f06/G09-missed-session-reschedule-dark-703-2.png) |
| S01 | `DARK_66_StudyPlan_FocusSession_Tasbeeh_202305409` | `731:2` | [`S01-focus-session-dark-731-2.png`](../design/f06/S01-focus-session-dark-731-2.png) |
| S02 | `DARK_67_StudyPlan_FocusSummary_Tasbeeh_202305409` | `733:2` | [`S02-focus-summary-dark-733-2.png`](../design/f06/S02-focus-summary-dark-733-2.png) |
| S03 | `DARK_65b_StudyPlan_Calendar_Accepted_Tasbeeh_202305409` | `712:2` | [`S03-calendar-accepted-dark-712-2.png`](../design/f06/S03-calendar-accepted-dark-712-2.png) |
| S04 | `DARK_65c_StudyPlan_Calendar_SessionAdded_Tasbeeh_202305409` | `772:2` | [`S04-calendar-session-added-dark-772-2.png`](../design/f06/S04-calendar-session-added-dark-772-2.png) |
| S05 | `DARK_70_StudyPlan_AddSession_Tasbeeh_202305409` | `748:2` | [`S05-add-session-dark-748-2.png`](../design/f06/S05-add-session-dark-748-2.png) |
| X01 | `F06-S1-OUT-BREAK` *(exploratory)* | `940:59` | [`X01-break-too-short-dark-940-59.png`](../design/f06/X01-break-too-short-dark-940-59.png) |
| X02 | `F06-S1-OUT-AVAILABILITY` *(exploratory)* | `940:80` | [`X02-outside-availability-dark-940-80.png`](../design/f06/X02-outside-availability-dark-940-80.png) |
| X03 | `F06-S1-OVERNIGHT-2230-0100` *(exploratory)* | `940:154` | [`X03-overnight-session-dark-940-154.png`](../design/f06/X03-overnight-session-dark-940-154.png) |
| X04 | `F06-S3-PARTIAL-CONFIRM` *(exploratory)* | `964:137` | [`X04-partial-plan-confirmed-dark-964-137.png`](../design/f06/X04-partial-plan-confirmed-dark-964-137.png) |
| X05 | `F06-S2-NO-SLOT` *(exploratory)* | `949:141` | [`X05-no-slot-dark-949-141.png`](../design/f06/X05-no-slot-dark-949-141.png) |
| X06 | `F06-S4-RECUR-CONFIG` *(exploratory)* | `975:2` | [`X06-repeat-config-dark-975-2.png`](../design/f06/X06-repeat-config-dark-975-2.png) |

**The `X` prefix is deliberate:** these six are **exploratory state references**, exported because they prove behaviour recorded nowhere else (§3), and they are **not canonical screen specifications**. **148 of the 154 `F06-S1…S6` frames remain unexported** — a bulk export was refused, correctly.

## 3. Exploratory F06-S1…S6 series — requirements preserved, frames not canonical

**154 exploratory frames** exist with **no `DARK_` prefix and no author suffix**. They are **not** screen specifications and are **not** in the export set. Their **requirements are not discarded**: every distinct behaviour found is recorded here with its exact frame ID, separated into **approved** and **exploratory proposal**.

| Series | State | Frame ID | Requirement as written on the frame | Classification |
|---|---|---|---|---|
| S1 | `F06-S1-DURATION` | `939:2` | duration picker: 15/30/45/60/90/120 min + Custom | **exploratory** — `docs/02` F06 lists no duration values |
| S1 | `F06-S1-BREAK`, `-BREAK-15/30/60/120` | `939:238`, `943:38`, `943:106`, `943:174`, `943:242` | a break follows every session, scaled to its length | **decision-gated (J-20)** |
| S1 | `F06-S1-OUT-VALID` | `940:38` | *"No conflicts. The session and its breaks fit your availability."* | success state |
| S1 | `F06-S1-OUT-BREAK` | `940:59` | *"A **15-minute break** is required after 19:45"* → **minimum break 15 min** | **decision-gated (J-20)** |
| S1 | `F06-S1-OUT-AVAILABILITY` | `940:80` | *"Your availability on Tue 29 Sep ends at 22:00. This session would run to 22:30."* | **decision-gated (J-13)** |
| S1 | `F06-S1-DAY-GRID-MULTI` | `940:101` | *"Heights are proportional to duration · **15-minute gaps kept between sessions**"*; blocked `12:00–13:00` | decision-gated |
| S1 | `F06-S1-OVERNIGHT-2230-0100` | `940:154` | *"One logical session · 2 h 30 m · **counted once in study totals** · Shown on both dates, **never double-counted**"* | **decision-gated (J-13)** |
| S1 | `F06-S1-AVAILABILITY-WEEK`, `-EXCEPTIONS` | `940:184`, `940:220` | weekly pattern plus per-date exceptions | **new requirement** |
| S1 | `F06-S1-AVAIL-ADD-WINDOW`, `-REMOVE-WINDOW` | `943:356`, `943:383` | windows are added and removed, not merely toggled | informs `F06-A` |
| S1 | `F06-S1-AVAIL-ALTERNATIVE` | `944:96` | an alternative window is offered when one fails | informs `F06-C` |
| S2 | `F06-S2-PROJECT-SPLIT`, `-V2`, `-V3` | `947:61`, `949:2`, `960:2` | one subject split across parts | **new requirement** |
| S2 | `F06-S2-PROJECT-CONFLICT`, `-CONFLICT-BLOCKED` | `947:88`, `949:83` | conflicting placement, with a blocked state | informs `F06-E` |
| S2 | `F06-S2-NO-SLOT` | `949:141` | *"No safe time · Other days: Wed–Sun fully booked · Splitting: needs 3 parts · not possible · **Nothing has been moved.**"* | **invariant: a failed placement has no side effects** |
| S2 | `F06-S2-OVERNIGHT-ACCOUNTING` | `949:195` | how an overnight session counts toward the period | feeds J-13 |
| S2 | `F06-S2-CONFIRM-BREAK-RESET` | `949:56` | changing a session resets its break | informs `F06-E` |
| S3 | `F06-S3-DEADLINE-PAST` | `2157:524` | *"Fri 16 Oct 2026 has already passed. Choose a future date."* | ✅ **approved and shipped — `F06 Task 01`** |
| S3 | `F06-S3-PARTIAL-CONFIRM` | `964:137` | *"Partial plan saved · Scheduled 7 h 00 m · Unscheduled 3 h 00 m · accepted as partial"*; *"3 h 00 m could not be placed · no slots fit."* | **decision-gated (J-4)** |
| S3 | `F06-S3-PRIORITIES`, `-V2` | `964:56`, `967:2` | subject priority ordering | ✅ `docs/03` G01 specifies a priority slider |
| S3 | `F06-S3-WHY`, `-V2` | `964:110`, `967:56` | an explanation of *why* the plan looks like this | **new requirement** |
| S3 | `F06-S3-PERIOD-EXTENDED` | `967:110` | the horizon is extended when it cannot fit | feeds J-4 |
| S4 | `F06-S4-RECUR-CONFIG` | `975:2` | *"Repeat Mon + Wed weekly · Ends **After 6 occurrences** · **A series always has an end — never indefinite**"* | **`F06-F` — decision-gated** |
| S4 | `F06-S4-EDIT-SCOPE`, `-CANCEL-SCOPE` | `975:137`, `975:164` | this occurrence / this and future / all | **`F06-F` — decision-gated** |
| S4 | `F06-S4-OCCURRENCE-PARTIAL`, `-MISSED` | `975:191`, `978:376` | one occurrence can fail or be missed independently | **`F06-F` — decision-gated** |
| S5 | `F06-S5-TIMER-READY/RUNNING/PAUSED/BREAK` | `983:2`, `983:29`, `983:56`, `983:83` | focus timer with pause and break | **new requirement** |
| S5 | `F06-S5-MANUAL-REVIEW`, `-MANUAL-CONFIRMED` | `986:2`, `991:31` | a session can be completed manually | **new requirement** |
| S5 | `F06-S5-NOTIF-SUPPRESSED` | `991:172` | *"Quiet hours 22:00–07:00 active · Delivered: **No** · **held until 07:00**"* | ⚠️ **conflicts with PR #154 — see §9.4** |
| S5 | `F06-S5-PREFS-4OF5-{SESSION,FOCUS,BREAK,DEADLINE,CONFLICT}` | `1018:2`, `1018:48`, `1018:94`, `1018:140`, `1018:186` | **five** reminder-preference keys | **decision-gated (J-21)** |
| S6 | `F06-S6-RESCHEDULE-CONFIRM`, `-SKIP-CONFIRM` | `1090:111`, `1097:82` | destructive re-plan actions require confirmation | consistent with PR #153 |
| S6 | `F06-S6-WEEK-DONE-THU-1900/1800/2000/2000-ADDED` | `1081:2`, `1081:113`, `1081:182`, `1081:56` | completed-week variants | state coverage |

**Proposal, not approved:** export **6** of these 154 frames — `940:59`, `940:80`, `940:154`, `964:137`, `949:141`, `975:2` — because each proves behaviour that exists **nowhere else**. **Nothing has been exported.**

## 4. Structure now → target

```
Core/Planning/            7 files   exists
├── StudyPlan.swift               model + StudyPlanInput + exam dates + blockedDays
├── StudyPlanner.swift            deterministic scheduler (202 lines)
├── StudyPlanStore.swift          protocol
├── FileStudyPlanStore.swift      durable
├── InMemoryStudyPlanStore.swift  tests
├── ReminderSyncingStudyPlanStore.swift   decorator (PR #154)
└── StudyReminderScheduler.swift  dated seam, injectable clock

Features/StudyPlan/       5 files   exists
├── StudyPlanView / ViewModel           day + week calendar
├── StudyPlanWizardView / ViewModel     4-step sheet (weekday chips)
└── StudySessionDetailView              session actions
```

**Target** is the same tree with **no physical restructure**: one view model per screen, everything through `AppContainer`, `LoadState` + `AppError`, design-system components only.

## 5. Existing source and reusable code — do not rebuild

| Concern | Path |
|---|---|
| Model / input / decoding | `Core/Planning/StudyPlan.swift` (198 L) |
| Scheduler | `Core/Planning/StudyPlanner.swift` — cycles subjects by **global index**; **no collision avoidance** |
| Stores | `StudyPlanStore.swift`, `FileStudyPlanStore.swift`, `InMemoryStudyPlanStore.swift`, `ReminderSyncingStudyPlanStore.swift` |
| Reminders | `Core/Planning/StudyReminderScheduler.swift` |
| Wizard UI | `Features/StudyPlan/StudyPlanWizardView.swift` — `availabilityStep:112`, `weekdayChip:138` (the pattern `F06-A` mirrors) |
| Wizard logic | `StudyPlanWizardViewModel.swift` (233 L) — `blockedDays`, `toggleBlockedDay` |
| Calendar | `StudyPlanView.swift`, `StudyPlanViewModel.swift` — **day/week only, no month** |
| Detail | `StudySessionDetailView.swift` |
| Localisation | `L10n.swift:538–545` — **8 keys exist and are currently unused** |
| Tests | `StudyPlanWizardValidationTests`, `StudyPlanAvailabilityTests`, `StudyPlanReplanHistoryTests`, `StudySessionReminderSyncTests` (28 cases), `StudyPlannerTests`, `ExamDateTests`, `StudyPlanStoreTests`, `StudyPlanViewModelTests`, `StudyPlanWizardViewModelTests` |

## 6. Merged vs unmerged — kept apart

| Surface | On `9c0e1006` (base) | Elsewhere | Class |
|---|---|---|---|
| Exam dates, blocked days, deadline validation | ✅ present | — | **MERGED** (#130, #151, #152) |
| Re-plan preserving history | ✅ present | — | **MERGED** (#153) |
| Session reminders + decorator | ✅ present | — | **MERGED** (#154) |
| **Time-block model** (`WeeklyAvailabilityGrid`, `TimeSlot`, `timeBlocks`) | ❌ **absent** | `origin/feat/F06-availability-time-blocks` @ `1c2b4d70`, 13 commits, +282/−2 | **PUBLISHED, NOT MERGED — PR #165** |
| **Availability-warning keys** | ✅ present (unused) | — | **MERGED** (#155) |
| **Reminder hardening** | ❌ absent | `origin/feat/F06-session-reminders-granular` @ `0743dfab`, **38 commits**, **no PR** | **PUBLISHED, NOT MERGED, NO PR** |

## 7. Required changes and missing functionality

1. `F06-A` availability grid — no `timeBlocks` reference exists in the base tree (`grep` returns nothing).
2. `F06-B/C` capacity, warning and partial plan — the four warning keys are unused.
3. `F06-D` planner placement — `StudyPlanner` knows nothing about blocks.
4. `F06-E` collision — the merged code still allows two subjects at the same start time (PR #152 Known limitations).
5. `F06-N5` month view — absent.
6. `F06-N3` reminder hardening — needs a **PR opened** before it can be reviewed.

## 8. Recorded test evidence

| Item | Evidence |
|---|---|
| `F06 Task 01` | 7 cases, injected clock — `StudyPlanWizardValidationTests`; PR #151 merged `b8242889a`, 5/5 checks green |
| `F06 Task 02` | 10 cases — `StudyPlanAvailabilityTests`; PR #152 merged `b734055dd`, 5/5 green |
| Re-plan history | 13 cases — `StudyPlanReplanHistoryTests`; PR #153 merged `462aea8fd` |
| Reminders | 28 cases, pinned clock — `StudySessionReminderSyncTests`; PR #154 merged `3133376ae` |
| Time blocks | 10 cases — `StudyPlanTimeBlockTests.swift`; CI run `42450771081` attempt 2 **SUCCESS**, 956 tests (PR #165) |
| **`F06 Task 03 Part 1`** | **no test possible** — the keys are consumed by nothing |

## 9. Business rules and validation

### 9.1 Approved — in a merged PR or an approved document

| Rule | Source |
|---|---|
| A plan-level deadline in the past is rejected; the picker is limited to today or later | PR #151 |
| Blocked weekdays are never scheduled onto; all seven blocked prevents continuing | PR #152 |
| The planner is **deterministic** — no unseeded randomness, no machine clock in the scheduling maths; `now` is injectable | PR #130 review; `docs/TODO-M3` §3 |
| Re-planning preserves completed/skipped/in-progress sessions and **refuses** an insufficient-capacity re-plan without overwriting the stored plan | PR #153 |
| Reminders fire 30 min before an eligible session; quiet hours **suppress, never delay**; started/completed/skipped/rescheduled/deleted/replanned sessions are cancelled | PR #154 |
| Exam dates live on the plan, not the profile, and decoding is legacy-safe | PR #130 |

### 9.2 Decision-gated — **not approved; do not implement**

| Rule | Gate |
|---|---|
| Selected time blocks vs `weeklyHours` as the capacity authority | **J-1 / J-2 / J-12** |
| Partial plan = fewer scheduled minutes, retained and reported | **J-4** |
| Overnight sessions allowed, counted once | **J-13** |
| Blocked weekday may hold blocks; the blocked day wins | **J-3** |
| Minimum break 15 min; 15-min gaps between sessions; breaks scale with duration | **J-20** |
| Five reminder-preference keys (`PREFS-4OF5`) | **J-21** |
| Recurring sessions with a mandatory end | **J-22 / `F06-F`** |

### 9.3 Exploratory only

Recurrence (`975:2`), project splitting (`949:2`), the "why" panel (`964:110`), the focus timer (`983:2`), manual completion (`986:2`), per-date availability exceptions (`940:220`).

### 9.4 ⚠️ Recorded conflict — quiet hours (J-19) · implementation unchanged

| Source | Says |
|---|---|
| `F06-S5-NOTIF-SUPPRESSED` `991:172` (exploratory) | *"Delivered: No · **held until 07:00**"* — implies **delay** |
| PR #154, merged | *"Suppresses reminders whose fire time falls inside quiet hours (**suppression, never delay**)"* — **suppression** |

**Delay and suppression are different behaviours.** The merged implementation (`ReminderSyncingStudyPlanStore` + `StudyReminderScheduler`) is **not modified by this document** and is not described as wrong. The F14 quiet-hours rule is M1's, so resolution belongs to **J-19 (Saleh + M1)**.

### 9.5 Decision Package 01 — planner rules and session lifecycle

> **Approval status.** **PRELIMINARILY APPROVED by Tasbeeh.** Not team-approved, **not implemented**, **not
> tested**. Transferred here from the Final Team Approval Package so the direction is repository-resident
> instead of living in a conversation. **It does not change §9.1** (approved/shipped) **or §9.2**
> (decision-gated — still *do not implement*): where a rule below touches a §9.2 item, the J-decision still
> governs and the item stays gated.
>
> **Status column.** `DIRECTION` = preliminary planning direction, buildable only after team approval ·
> `SHIPPED` = already in a merged PR, evidence named · `PENDING VALUE` = direction agreed, number is not, so
> **no default may be invented** · `GATED` = blocked by a §9.2 / J-decision.

#### 9.5.1 Business rules

| ID | Rule | Status | Enforcement point (target) |
|---|---|---|---|
| **P01-B1** | A plan may only be **finalised** when the availability is valid. | DIRECTION | wizard validation before `StudyPlanner.plan(from:now:)` |
| **P01-B2** | An **empty draft may exist** — a draft is never a final plan, and a draft never produces one. | DIRECTION | draft vs final state in the store |
| **P01-B3** | Weekly study hours act as a **target *and* a cap** — never a floor to exceed, never a ceiling to silently exceed. | DIRECTION | capacity arithmetic (`F06-B`) |
| **P01-B4** | **Actual capacity and subject deadlines constrain** scheduling; requested hours never override them. | DIRECTION | planner input (`StudyPlanInput`) |
| **P01-B5** | A **blocked day overrides availability without destroying the retained slots** — slots survive the block and return when it is lifted. | DIRECTION | availability model (`F06-A`) |
| **P01-B6** | An **overnight period** requires **complete interval validation** and **correct day/week accounting** — one logical session, counted **once** in study totals, visible on both dates. | DIRECTION · supports J-13 | session interval arithmetic |
| **P01-B7** | **Study intensity is a scheduling preference, not permission to violate a constraint** — it may change *which* feasible plan is chosen, never whether one is valid. | DIRECTION | planner scoring, after validation |
| **P01-B8** | **Breaks are excluded from study minutes.** A break is never study time in any total. | DIRECTION | minute aggregation (`F06-B`, F07 rollup) |
| **P01-B9** | **Prefer a full feasible plan.** A partial plan is the fallback, never the preference. | DIRECTION | planner objective |
| **P01-B10** | If time is insufficient, present a **partial-plan preview** with explicit **confirmation, adjustment, or cancellation** — never a silent partial write. | DIRECTION · J-4 related | `F06-C` |
| **P01-B11** | **Never save an empty plan.** Zero scheduled sessions is a failure state, not a plan. | DIRECTION | store write guard |
| **P01-B12** | **Preserve the previous valid plan** if generation fails or is cancelled — a failed attempt never costs the working plan. | DIRECTION | store write guard + rollback |

#### 9.5.2 Session lifecycle, manual completion, recurrence, replanning

| ID | Rule | Status |
|---|---|---|
| **P01-L1** | A session moves `planned → in-progress → completed`, or `planned → missed`, or `planned → skipped`. A transition is never inferred from the clock alone. | DIRECTION |
| **P01-L2** | **Manual completion is an explicit user action** with its own confirmation; it records *completed*, never *timer-verified*, and it fabricates no elapsed focus time. | DIRECTION |
| **P01-L3** | **Recurrence produces independent occurrences**: each has its own state, one occurrence failing does not change its siblings, and a series always has a bounded end. | GATED (`F06-F`, J-22) |
| **P01-L4** | **Replanning never rewrites completed history.** Completed and missed sessions are immutable inputs to the new plan. | DIRECTION · the intent of `F06-N1` |
| **P01-L5** | Historical integrity: a replan creates a new plan version; the superseded version stays readable. | DIRECTION |

#### 9.5.3 Reminders — reuse F14, never re-implement

| ID | Rule | Status |
|---|---|---|
| **P01-R1** | **Reuse the existing F14 notification services**; do not add a second scheduling path. | DIRECTION |
| **P01-R2** | **Quiet hours are evaluated on the notification's fire time**, not when the plan was created. | DIRECTION · the *suppression policy* is **CONFLICTING** — §9.4, J-19 |
| **P01-R3** | **Do not automatically request** notification permission. | DIRECTION |
| **P01-R4** | **Do not defer a suppressed reminder** into another slot automatically · **do not delete plans on scheduling failure** · **do not affect unrelated reminders**. | DIRECTION |

#### 9.5.4 The F01 → F06 profile-default contract (cross-feature, C-01)

| Field | Value |
|---|---|
| Producer | **F01** writes `users/{uid}.weeklyStudyGoalHours` (1–40, default 12) and `targetGrade` (Q11/Q12, D25 allowlist) |
| Consumer | **F06** — a *new* plan with no explicit override seeds from the profile value |
| Binding rule | A **profile default never overwrites an explicit plan value or a saved draft** |
| Verified gap | the F01 handover records that **nothing reads these fields yet** — documented, **not present** |
| Acceptance | changing the profile goal never retro-edits a saved plan · a fresh plan uses the profile value · an absent goal falls back to the documented default, never to 0 |

#### 9.5.5 Acceptance criteria — pass / fail

| # | **Pass** | **Fail** |
|---|---|---|
| A1 | No availability → the wizard refuses to finalise; a draft is still saveable | A final plan is created with empty availability |
| A2 | 20 h requested in a 12 h-capable week produces a **feasible** plan or an explicit shortfall | The planner schedules 20 h by ignoring the cap |
| A3 | Blocking a day removes its sessions and **restores** them when unblocked | Blocking destroys the slots permanently |
| A4 | A 22:30–01:00 session counts **once** in the period total and appears on both dates | It is counted twice, or dropped from one date |
| A5 | Breaks appear on the timeline but **not** in study minutes | Break time is added to study totals |
| A6 | Insufficient time → preview with confirm / adjust / cancel; cancel writes nothing | A partial plan is saved without asking |
| A7 | A failed generation leaves the previous plan intact and readable | The previous plan is deleted or truncated |
| A8 | An empty result is refused with a stated reason | An empty plan is persisted |
| A9 | Manual completion records *completed* and invents no focus seconds | Manual completion reports timer-verified time |
| A10 | A quiet-hours reminder is evaluated on fire time and unrelated reminders are untouched | Reminders are silently rescheduled or dropped everywhere |

#### 9.5.6 Existing implementation to reuse — do not create a second path

Per §5 and §10, the working pipeline is already
`StudyPlanWizardViewModel → StudyPlanInput → StudyPlanner.plan(from:now:) → StudyPlan + [StudySession] → StudyPlanStore (decorated by ReminderSyncingStudyPlanStore) → StudyPlanViewModel → StudyPlanView / StudySessionDetailView`.
**Extend that chain; introduce no parallel planner, no second session model, no second reminder
scheduler.** `StudyPlanInput` is the single crossing point for `F06-A`. The nine existing test suites are
the regression net — **no planner test may be weakened**; P01 adds cases and replaces none.

#### 9.5.7 Cross-feature contracts touched

`docs/21` **C-01** (profile goals) · **C-06** (sessions → F07 minutes and the global streak) · **C-07**
(reminders → F14) · **C-08** (F15 study paths validated by this planner).

#### 9.5.8 Still pending — no value may be assumed

| Pending | Blocks |
|---|---|
| Exact default weekly-hours influence and any per-plan override storage | P01-B3, C-01 |
| Recurrence limits (maximum occurrences, end conditions) | P01-L3, `F06-F`, J-22 |
| Partial-replan policy: what carries over, what is re-offered, what is discarded | P01-B10, P01-L4, J-4 |
| Quiet-hours suppression policy | P01-R2, §9.4, J-19 |



## 10. Models, services and data flow

`StudyPlanWizardViewModel` collects `StudyPlanInput` → `StudyPlanner.plan(from:now:)` → `StudyPlan` (+ `[StudySession]`) → `StudyPlanStore` (decorated by `ReminderSyncingStudyPlanStore`) → `StudyPlanViewModel` → `StudyPlanView` / `StudySessionDetailView`. Reminders are derived from the persisted plan and diffed against pending system requests. **`StudyPlanInput` is the only crossing point for `F06-A`.**

## 11. Navigation and prototype interactions — observed, read-only

| From | Wired? | Observed reaction |
|---|---|---|
| `85:1984` → `85:2015` | ✅ | `Continue` + whole-row hotspot |
| `85:2015` → `85:2091` | ✅ | `Continue` + row |
| `85:2091` → `85:2124` | ✅ | `Continue` + row |
| `85:2124` → `85:2153` | ✅ | `Generate my plan` |
| `85:2153` → `85:2175` | ✅ | `AFTER_TIMEOUT`; Cancel → `85:2124` |
| `85:2175` → `85:2217` ×4, → `748:2`, → `703:2` | ✅ | 7 reactions |
| `85:2217` → `731:2` (Start now), → `85:2175` (Reschedule/Skip/Mark done) | ✅ | 8 reactions |
| **`841:2` (month) — inbound/outbound** | ❌ | **no reactions at all** |
| **Back navigation on any wizard step** | ❌ | **none drawn** — the native back/Cancel is the app's own affordance |
| **Availability grid cells** | ❌ | no cell-level wiring exists |

## 12. States

| Screen | Loading | Empty | Error | Success | Offline |
|---|---|---|---|---|---|
| G01–G04 wizard | n/a | no subjects ⇒ Continue disabled | inline validation (past deadline ✅ shipped) | step advances | n/a |
| G05 generating | progress | n/a | generation failure → retry | auto-advance | n/a |
| G06/G07 calendar | plan load | no plan ⇒ wizard CTA | store read failure → banner + retry | week/month rendered | cached plan |
| G08 detail | n/a | deleted session ⇒ dismiss | action failure → banner | confirm | n/a |
| G09 re-plan | diff computation | nothing missed ⇒ no prompt | **insufficient capacity → refuse, plan unchanged** | new plan accepted | n/a |

## 13. English / Arabic, RTL, Dark / Light

All copy through `L10n`; **every new key needs `en` and `ar` in the same commit** — `tools/check-strings.py` currently reports **960 keys × 2**. RTL: the grid, the weekday strip and the session blocks must mirror; times keep Western numerals. **Dark is the reference; Light is a required later workstream and is not excluded** — the archived page title is not approval to drop it. `SHARED-D1` remains open and no light parity is claimed.

## 14. Accessibility, VoiceOver, Dynamic Type

Every interactive target ≥ 44 pt — the frames **draw** hit areas (`1142:89`, `922:167`) and the grid's cells will need their own. Each grid cell announces its weekday and hour. Session blocks announce subject, time and status. The re-plan diff must be readable without colour. AX5: the weekday strip and grid reflow; the calendar scrolls rather than clipping.

## 15. Feature-based MVVM target

One view model per screen (`StudyPlanWizardViewModel`, `StudyPlanViewModel`, `StudySessionDetailViewModel`), injected through `AppContainer`. A view never calls `StudyPlanner` or a store directly. **No physical restructure.**

## 16. Tests

**Existing (reuse, never duplicate):** the nine suites listed in §5.

**Required additions:** the grid round-trip (`F06-A`), capacity arithmetic (`F06-B`), the partial-plan persistence and its refusal path (`F06-C`), block-constrained placement and determinism (`F06-D`), no-same-start invariant (`F06-E`), and — once approved — recurrence (`F06-F`). Every new case must **fail without the change**.

## 17. Acceptance criteria per screen

| Screen | Pass criteria |
|---|---|
| G01 | Subject chips + priority; Continue disabled with none |
| G02 | Blocked days **and** the time-block grid; all-seven-blocked prevents continuing |
| G03 | Exam/assignment dates add + remove; a past date is refused |
| G04 | Intensity + session length; Generate enabled |
| G05 | Progress visible; cancel returns to G04 |
| G06 | Week grid, today highlighted, Add session, re-plan banner |
| G07 | Month grid with density + deadline markers; tap a day → detail. **No code exists** |
| G08 | Subject, topic, duration, Start now / Reschedule / Skip / Mark done |
| G09 | Before/after diff; Accept writes a new plan; refuse leaves the plan byte-identical |

## 18. Pass / fail demonstration

**Pass:** wizard → 2 subjects, Tue blocked, 3 blocks → Generate → week grid shows sessions only in the selected windows and never on Tuesday → open a session → Start now → complete → re-plan → history preserved.
**Fail:** all seven days blocked → cannot continue · a past deadline → refused · re-plan with insufficient capacity → **plan unchanged and the refusal names the reason** · a session placed on a blocked day → defect.

## 19. Cross-feature dependencies

**F07** consumes completed sessions through `ProgressCalculator` (`input.plan?.sessions`, `subjectProgress(plan:)`) · **F14** owns notification permission, quiet hours and delivery (J-19, J-21) · **F15 H05** "Add all to plan" writes into `StudyPlanStore` · **F05** supplies `topicMastery` for priority ordering.

## 20. Pending owner decisions

**J-1, J-2, J-3, J-4, J-12, J-13, J-20, J-21, J-22** — all Saleh. **J-19** — Saleh + M1. None may be resolved by an agent.

## 21. Implementation protocol — ten steps

Verify repo/branch/HEAD → read this file + doc 19 §1–§5 → audit existing code → **present a plan and wait** → implement one work item only → run the three checks + CI → report per-screen status with quoted output → **wait for commit approval** → one file per commit → **wait for separate push approval**. Saleh merges.

## 22. Starter prompt

> You are implementing **F06 Study Plan & Adaptive Re-planning** in `IntelligentLearningPlatform` (SwiftUI, feature-based MVVM). Read `docs/handover/F06-STUDY-PLANNER.md` fully, `docs/19` §1–§5, and `docs/02` F06. **Only `F06 Task 01/02/03` are historical IDs**; `F06-A…F06-F` are proposals and `F06-N1…N6` are new requirements. **Do not implement anything in §9.2 until its J-decision is recorded** — capacity, partial plan, overnight, break minimum, recurrence and quiet-hours delay are all decision-gated. Never change a merged rule (PR #151–#154) to make new work easier. Reuse the nine existing test suites; never weaken a planner test. The planner must stay deterministic. Present a plan, get approval, implement one item, quote real CI output, then wait. **Never commit, push or open a PR without separate approvals.** Saleh alone merges.

## 23. Work register — 16 items, full descriptions

**Every item carries its own description. `Provenance` is never abbreviated.**

---

### F06 Task 01 — Reject a plan-level deadline in the past
- **Provenance:** **HISTORICAL FORMAL ID** (`StudyPlanWizardValidationTests.swift:5`) · **Status:** **COMPLETE — code + CI · runtime unverified**
- **Owner:** M3. **Objective:** the wizard must refuse a plan deadline earlier than today.
- **Approved requirements:** `docs/02` §6 lists "deadline in the past" as an F06 edge case.
- **Existing implementation:** `StudyPlanWizardViewModel` deadline validation; `StudyPlanWizardView` picker restricted to today or later.
- **Remaining work:** none. **Verification only.**
- **Figma:** `F06-S3-DEADLINE-PAST` `2157:524` (exploratory state) — *"Fri 16 Oct 2026 has already passed. Choose a future date."*
- **Source / tests:** `StudyPlanWizardView.swift`, `StudyPlanWizardViewModel.swift`, `StudyForgeTests/StudyPlanWizardValidationTests.swift` (7 cases, injected clock).
- **Dependencies:** none.
- **Acceptance:** a past date cannot be selected or submitted; the message names the reason.
- **Pass:** pick yesterday → Continue stays disabled / submit refused. **Fail:** a past date saves.
- **Verification:** CI green on PR #151 (5/5); **runtime NOT RUN**.
- **PRs:** #151, merged `b8242889a`.
- **Unresolved:** none. **DoD:** met; closed as code + CI only.

---

### F06 Task 02 — Blocked study days (`G02, part one`)
- **Provenance:** **HISTORICAL FORMAL ID** (`StudyPlanAvailabilityTests.swift:5`) · **Status:** **COMPLETE — code + CI · runtime unverified**
- **Owner:** M3. **Objective:** collect the weekdays a student cannot study and never schedule onto them.
- **Approved requirements:** PR #152; `docs/03` G02 ("blocked-days picker").
- **Existing implementation:** `StudyPlanInput.blockedDays` with legacy-safe decoding; `StudyPlanner` skips blocked weekdays; seven weekday chips in `StudyPlanWizardView`; all-seven-blocked prevents continuing.
- **Remaining work:** none. **Verification only.**
- **Figma:** `DARK_61_StudyPlan_Wizard_Availability_Tasbeeh_202305409` `85:2015`.
- **Source / tests:** `Core/Planning/StudyPlan.swift`, `StudyPlanner.swift`, `StudyPlanWizardView.swift`, `StudyPlanWizardViewModel.swift`, `StudyPlanAvailabilityTests.swift` (10 cases).
- **Dependencies:** none.
- **Acceptance:** no session on a blocked weekday; all seven blocked cannot proceed; older plans still decode.
- **Pass:** block Tuesday → generate → zero Tuesday sessions. **Fail:** a Tuesday session appears, or an old plan fails to load.
- **Verification:** CI green (5/5); **runtime NOT RUN**.
- **PRs:** #152, merged `b734055dd`.
- **Unresolved:** **J-3** (blocks ∩ blocked day). **DoD:** met; closed as code + CI only.

---

### F06 Task 03 Part 1 — The eight availability-warning localisation keys
- **Provenance:** **HISTORICAL SUBDIVISION** (PR #155 title: "…for Task 03") · **Status:** **DELIVERED — UNCONSUMED**
- **Owner:** M1 for the keys (his lane), M3 for their use. **Objective:** supply copy for the insufficient-availability and partial-plan states.
- **Approved requirements:** PR #155.
- **Existing implementation:** `L10n.swift:538–545` — `planAvailabilityInsufficientTitle/Body`, `planRequestedDuration`, `planSchedulableDuration`, `planEditAvailability`, `planAcceptPartialPlan`, `planSubjectNoSessions`, `planNoSessionsSchedulable`; `en` + `ar` present. **All eight unused.**
- **Remaining work:** none in this item — consumption is `F06-C`.
- **Figma:** none (copy).
- **Source / tests:** `L10n.swift`, `Resources/{en,ar}.lproj/Localizable.strings`.
- **Dependencies:** `F06-C` to consume them.
- **Acceptance:** keys exist in both catalogues with matching `%@` placeholders — **met**.
- **Pass / Fail:** pass = `check-strings.py` green at **960 × 2**. Fail = an unused key is deleted before `F06-C` lands (it would strand the copy).
- **Verification:** `check-strings.py` **verified in this pass** (960 × 2).
- **PRs:** #155, merged.
- **Unresolved:** **J-4** decides whether the partial-plan keys are ever used. **DoD:** met for the keys; **deliberately unconsumed**.

---

### F06 Task 03 Part 2 — Weekly availability time-block model and tests
- **Provenance:** **HISTORICAL SUBDIVISION** (PR #165 body: "F06 Task 03 Part 2") · **Status:** **PUBLISHED — NOT INTEGRATED**
- **Owner:** M3. **Objective:** a canonical weekly time-block model the planner can consume.
- **Approved requirements:** **none yet** — PR #165 is unmerged, so the model is a proposal in code form.
- **Existing implementation:** `WeeklyAvailabilityGrid` (06:00–24:00, 1 h slots), `TimeSlot` with derived duration, `StudyPlanInput.timeBlocks` with legacy-safe decoding and canonicalisation; 10 tests.
- **Remaining work:** **integration only** — Saleh merges PR #165. No code change requested.
- **Figma:** `DARK_61_…_Availability` `85:2015` (step context only; no cell wiring).
- **Source / tests:** `Core/Planning/StudyPlan.swift` (+72), `StudyForgeTests/StudyPlanTimeBlockTests.swift` (+212).
- **Dependencies:** Saleh's merge.
- **Acceptance:** the model round-trips, drops invalid/duplicate blocks, keeps deterministic order, and leaves existing plans decoding.
- **Pass:** select blocks → persist → identical set returns. **Fail:** a duplicate or an out-of-window block persists.
- **Verification:** CI run `42450771081` attempt 2 **SUCCESS**, 956 tests; **`timeBlocks` absent from base `9c0e1006`**; **runtime NOT RUN**.
- **PRs:** #165 — **OPEN**, `feat/F06-availability-time-blocks` @ `1c2b4d70`, 13 commits.
- **Unresolved:** `F06-B`/`F06-D` semantics depend on J-1/J-2. **DoD:** merge + a green re-run.

---

### F06-A — Weekly availability time-block selection grid  *(PROPOSED)*
- **Provenance:** **PROPOSED SUBDIVISION** of `F06 Task 03` — derived from PR #165's "deferred to later F06 steps" list. **Not a historical ID.** · **Status:** **BLOCKED — INTEGRATION + DECISION**
- **Owner:** M3. **Objective:** let a student paint recurring 7 × 18 weekly blocks (06:00–24:00, 1 h) on wizard step 2 and persist them through `StudyPlanInput.timeBlocks`.
- **Approved requirements:** `docs/03` G02 ("Weekly availability grid — days × time blocks, tap-to-toggle"); the 1 h / 06:00–24:00 / canonicalisation rules from PR #165 **once merged**.
- **Existing implementation:** `StudyPlanWizardView.availabilityStep:112` + `weekdayChip:138` (mirror this); `StudyPlanWizardViewModel.blockedDays` / `toggleBlockedDay`; `WeeklyAvailabilityGrid` and `TimeSlot` **only** on PR #165.
- **Remaining work:** grid view; selection state on the view model; write-through to `StudyPlanInput`; per-cell accessibility label; RTL mirroring; zero-selection handling per **J-1**.
- **Figma:** `DARK_61_StudyPlan_Wizard_Availability_Tasbeeh_202305409` `85:2015` — [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2015). **No cell-level wiring exists**, so cell behaviour comes from G02, not the prototype. Exploratory window editing: `943:356` (add), `943:383` (remove), `944:96` (alternative).
- **Source / tests:** `Features/StudyPlan/StudyPlanWizardView.swift`, `StudyPlanWizardViewModel.swift`; new `StudyForgeTests/StudyPlanTimeBlockGridTests.swift`.
- **Dependencies:** **PR #165 merged** *and* **J-1 answered**. Two gates, both required.
- **Acceptance:** cells select and clear; selection survives step navigation; the plan round-trips identically; Arabic mirrors; every cell announces weekday + hour; 44 pt targets.
- **Pass:** select Tue 18:00–20:00 → generate → persisted `timeBlocks` holds exactly those two slots. **Fail:** a 05:00 cell is offered; a duplicate persists; Continue proceeds on an empty grid where J-1 forbids it; the grid does not mirror in `ar`.
- **Implementation:** **NOT IMPLEMENTED** — `grep -rn 'timeBlocks' ios/StudyForge/StudyForge/` returns nothing on `9c0e1006`. **Verification:** **NOT RUN**.
- **PRs:** prerequisite #165. **Unresolved:** **J-1**, **J-3**.
- **DoD:** compiles on CI; the new test fails without the change; pass **and** fail demonstrated; `en`+`ar`; no literal colour/size; lane check exit 0; one file per commit.

---

### F06-B — Available capacity and requested-vs-schedulable comparison  *(PROPOSED)*
- **Provenance:** **PROPOSED SUBDIVISION** — merges PR #165's "Available-capacity calculations" and "Requested-versus-schedulable time comparison" because they share one implementation site. · **Status:** **BLOCKED — DECISION**
- **Owner:** M3. **Objective:** compute schedulable minutes from the student's real availability and compare them with the requested total.
- **Approved requirements:** **none.** `docs/02` F06 says only *"plan exceeds available hours (warn)"*.
- **Existing implementation:** `StudyPlanInput.weeklyHours`; `StudyPlanner` (202 L) computes placement from `weeklyHours` today.
- **Remaining work:** the capacity function, the comparison, and its persistence on the generated plan.
- **Figma:** `DARK_61` `85:2015`; the warning copy is the four `plan.*` keys already merged.
- **Source / tests:** `Core/Planning/StudyPlanner.swift` (additive), `StudyPlanWizardViewModel.swift`; new `StudyForgeTests/StudyPlanCapacityTests.swift`.
- **Dependencies:** **J-1 / J-2 / J-12 answered**, and PR #165 for block data.
- **Acceptance:** capacity = the approved formula; comparison is exact; the planner never plans more than capacity.
- **Pass:** 3 blocks × 2 h requested vs 5 h capacity → a 1 h shortfall is reported. **Fail:** capacity counts blocked days; a plan exceeds capacity without warning.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** none.
- **Unresolved:** **J-2 is the whole item** — slots vs `weeklyHours`, and whether a blocked weekday subtracts twice.
- **DoD:** the formula is written in a code comment **and** matches the recorded decision; the test fails without the change.

---

### F06-C — Insufficient-time warning, Edit Availability, Accept Partial Plan  *(PROPOSED)*
- **Provenance:** **PROPOSED SUBDIVISION** — merges PR #165's "Insufficient-time warning" and "Edit Availability and Accept Partial Plan flows". · **Status:** **BLOCKED — DECISION**
- **Owner:** M3. **Objective:** when availability cannot hold the request, warn, offer to edit availability, or accept a partial plan.
- **Approved requirements:** none. The **8 keys are merged** (PR #155) and currently unused.
- **Existing implementation:** the keys only. `StudyPlanViewModel` already refuses an insufficient-capacity **re-plan** (PR #153) — a **different path**, not to be conflated.
- **Remaining work:** warning surface, Edit-Availability route back to step 2, and the partial-plan accept + persist path.
- **Figma:** `F06-S3-PARTIAL-CONFIRM` `964:137` — *"Partial plan saved · Scheduled 7 h 00 m · Unscheduled 3 h 00 m · accepted as partial"*; `F06-S3-PERIOD-EXTENDED` `967:110`; `F06-S1-AVAIL-ALTERNATIVE` `944:96`. **All exploratory.**
- **Source / tests:** `Features/StudyPlan/StudyPlanWizardView.swift`, `StudyPlanWizardViewModel.swift`, `StudyPlanViewModel.swift`; new `StudyForgeTests/StudyPlanPartialPlanTests.swift`.
- **Dependencies:** **J-4 answered**; `F06-B` for the numbers.
- **Acceptance:** the warning names requested vs schedulable; Edit Availability returns to step 2 with selection intact; a partial plan is persisted **flagged as accepted**; re-planning re-opens the warning.
- **Pass:** 10 h requested / 7 h available → warn → Accept → plan saves 7 h with 3 h recorded unscheduled. **Fail:** a partial plan saves without the flag; unscheduled time is silently dropped; the warning appears when nothing is short.
- **Implementation:** NOT STARTED (keys only). **Verification:** NOT RUN. **PRs:** #155 (keys).
- **Unresolved:** **J-4** — what a partial plan *is*. `964:137` is the only evidence and it is exploratory.
- **DoD:** no merged rule is changed; the four warning keys are consumed; test fails without the change.

---

### F06-D — Planner placement inside the selected time blocks  *(PROPOSED)*
- **Provenance:** **PROPOSED SUBDIVISION** ("Planner placement inside selected time blocks"). · **Status:** **BLOCKED — INTEGRATION**
- **Owner:** M3. **Objective:** place sessions only inside selected blocks, preserving determinism.
- **Approved requirements:** **determinism** (PR #130 review; `docs/TODO-M3` §3) applies now and cannot be relaxed.
- **Existing implementation:** `StudyPlanner.plan(from:now:)` — cycles subjects by global index, honouring `blockedDays` and `weeklyHours`, with no block awareness.
- **Remaining work:** consume `timeBlocks`; keep `now` injectable; prove no regression for plans without blocks.
- **Figma:** `DARK_65` `85:2175` (the outcome screen); `F06-S1-DAY-GRID-MULTI` `940:101` (proportional heights, **15-minute gaps**).
- **Source / tests:** `Core/Planning/StudyPlanner.swift`; extend `StudyForgeTests/StudyPlannerTests.swift`.
- **Dependencies:** **PR #165 merged**; **J-2** for the capacity the placement must respect.
- **Acceptance:** every session lies inside a selected block; a block-less plan is byte-identical to today's output; the same inputs at the same pinned clock give the same plan.
- **Pass:** blocks Tue 18:00–20:00 → every Tuesday session sits inside it. **Fail:** a session outside a block; a block-less plan changes; two runs differ.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** prerequisite #165.
- **Unresolved:** **J-12** — which input is authoritative when both exist.
- **DoD:** existing planner tests unchanged and green; a new determinism test at a pinned date.

---

### F06-E — Session collision prevention  *(PROPOSED)*
- **Provenance:** **PROPOSED SUBDIVISION** ("Session collision prevention"). · **Status:** **BLOCKED — DECISION**
- **Owner:** M3. **Objective:** stop two subjects occupying the same start time — the limitation PR #152 shipped with.
- **Approved requirements:** **none.** PR #152 *records* the defect rather than resolving it: *"Existing planner behavior may place sessions from different subjects at the same start time."*
- **Existing implementation:** the same subject-cycling loop at `StudyPlanner.swift:72`.
- **Remaining work:** a collision-free placement pass, plus defined behaviour when no collision-free slot exists.
- **Figma:** `F06-S2-PROJECT-CONFLICT` `947:88`, `F06-S2-CONFLICT-BLOCKED` `949:83`; failure state `F06-S2-NO-SLOT` `949:141` — *"**Nothing has been moved.**"*
- **Source / tests:** `Core/Planning/StudyPlanner.swift`; extend `StudyPlannerTests.swift`.
- **Dependencies:** **J-13 answered**; `F06-D` for block-constrained placement.
- **Acceptance:** no two sessions share a start minute; when none is possible the operation fails **without side effects**.
- **Pass:** two subjects, one 2 h window → the second moves or the plan is refused. **Fail:** two sessions at 18:00; a failed attempt mutates the stored plan.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** #152 (records the limitation).
- **Unresolved:** **J-13** — including whether overnight sessions are allowed at all.
- **DoD:** the "nothing moved on failure" invariant is asserted by a test.

---

### F06-F — Recurring study sessions  *(PROPOSED CANDIDATE — decision-gated, NOT an approved requirement)*
- **Provenance:** **NEWLY IDENTIFIED, PROPOSED ONLY.** The only evidence is the exploratory `F06-S4` series. It is **not** in `docs/02`, `docs/03`, any PR, or any merged code. · **Status:** **BLOCKED — DECISION (J-22)**
- **Owner:** M3. **Objective:** *(if approved)* sessions repeat weekly with a **mandatory end**, and edits/cancellations scope to this occurrence, this and future, or all.
- **Approved requirements:** **NONE. This is not an approved implementation requirement** and must never be described as one.
- **Existing implementation:** none — `StudySession` has no recurrence field.
- **Remaining work:** *(if approved)* a recurrence model, series identity, scope resolution, and occurrence-level failure handling.
- **Figma:** `F06-S4-RECUR-CONFIG` `975:2` — *"Repeat Mon + Wed weekly · Ends **After 6 occurrences** · **A series always has an end — never indefinite**"*; `F06-S4-EDIT-SCOPE` `975:137`; `F06-S4-CANCEL-SCOPE` `975:164`; `F06-S4-OCCURRENCE-PARTIAL` `975:191`; `F06-S4-OCCURRENCE-MISSED` `978:376`; confirmations `978:241`/`978:268`/`978:295`/`978:322`/`978:349`. **All exploratory.**
- **Source / tests:** would touch `Core/Planning/StudyPlan.swift`, `StudyPlanner.swift`, the calendar views; new suite.
- **Dependencies:** **J-22**; and `F06-D`/`F06-E` first, because recurrence multiplies placement and collision.
- **Acceptance:** *(proposed)* an indefinite series cannot be created; scope operations affect exactly the chosen occurrences.
- **Pass / Fail:** *(proposed)* repeat Mon+Wed for 6 → exactly 6 occurrences. Fail = an indefinite series, or "this occurrence" also edits the next.
- **Implementation:** **NOT STARTED — and must not start without J-22.** **Verification:** NOT RUN. **PRs:** none.
- **Unresolved:** **J-22.**
- **DoD:** J-22 recorded as approved **before** any code exists.

---

### F06-N1 — Re-planning preserves session history  *(NEW REQUIREMENT)*
- **Provenance:** **NEWLY IDENTIFIED** — delivered by PR #153 but never held a formal task ID. · **Status:** **IMPLEMENTED — VERIFICATION REQUIRED**
- **Owner:** M3. **Objective:** a re-plan never destroys completed, skipped or in-progress work.
- **Approved requirements:** PR #153 — regenerate only unstarted pending sessions; preserve the original count when history exists; refuse an insufficient-capacity re-plan **without overwriting** the stored plan; report success only after persistence.
- **Existing implementation:** `StudyPlanViewModel.swift` — `lastReplanOutcome`, `.insufficientCapacity` → `.failed(.server(reference: "replan-insufficient-capacity"))`.
- **Remaining work:** **none.** Verification only.
- **Figma:** `DARK_68b_StudyPlan_MissedSession_Reschedule_Tasbeeh_202305409` `703:2`; confirmations `1090:111`, `1097:82`.
- **Source / tests:** `Features/StudyPlan/StudyPlanViewModel.swift`, `StudyForgeTests/StudyPlanReplanHistoryTests.swift` (13 cases).
- **Dependencies:** none. **Acceptance:** as PR #153, unchanged.
- **Pass:** complete 2 of 5 → re-plan → the 2 keep their status and timestamps. **Fail:** a completed session is regenerated, or a refused re-plan alters the store.
- **Verification:** CI green on the merge (5/5); **runtime NOT RUN**; no VoiceOver or RTL check.
- **PRs:** #153, merged `462aea8fd`. **Unresolved:** none.
- **DoD:** a runtime pass recorded before this is called verified.

---

### F06-N2 — Study-session reminders  *(NEW REQUIREMENT)*
- **Provenance:** **NEWLY IDENTIFIED** — PR #154, no formal task ID. · **Status:** **IMPLEMENTED — VERIFICATION REQUIRED**
- **Owner:** M3. **Objective:** one local reminder 30 min before each eligible session, kept in sync with the plan.
- **Approved requirements:** PR #154 — 30-minute lead; quiet hours **suppress, never delay**; cancel on started/completed/skipped/rescheduled/deleted/replanned; reconciliation serialised and re-reading plans; **reuse the F14 store read-only** (Option B).
- **Existing implementation:** `StudyReminderScheduler.swift`, `ReminderSyncingStudyPlanStore.swift`, `AppContainer` wiring (+13/−3).
- **Remaining work:** none in this item; the gap is `F06-N4`.
- **Figma:** none. Divergence recorded in §9.4 (`991:172` says "held until 07:00").
- **Source / tests:** the three files above; `StudyForgeTests/StudySessionReminderSyncTests.swift` (28 cases, pinned clock).
- **Dependencies:** F14 store + authorizer, read-only.
- **Acceptance:** exactly one pending request per eligible session; zero for ineligible; reconciliation idempotent.
- **Pass:** generate a plan → N pending requests. **Fail:** a duplicate per session; a reminder for a completed session; delivery inside quiet hours.
- **Verification:** CI green on merge; **runtime NOT RUN** — notification delivery **cannot be verified on Windows at all**.
- **PRs:** #154, merged `3133376ae`. **Unresolved:** **J-19** (suppress vs delay), **J-21** (preference keys).
- **DoD:** a macOS run showing one delivered and one suppressed reminder.

---

### F06-N3 — Reminder-sync hardening  *(NEW REQUIREMENT)*
- **Provenance:** **NEWLY IDENTIFIED** — 38 commits on a branch with **no PR** and no task ID. · **Status:** **PUBLISHED — NOT INTEGRATED · NO PR**
- **Owner:** M3. **Objective:** make the reminder-sync suite's throwing `pendingIdentifiers` explicit and correct.
- **Approved requirements:** none yet — nothing has been reviewed.
- **Existing implementation:** 7 cases making `pendingIdentifiers` throws explicit, 30 `try-await` corrections, and a `pendingIDs` helper that propagates scheduler errors.
- **Remaining work:** **open a PR** so it can be reviewed and CI-tested; otherwise it cannot be integrated.
- **Figma:** none.
- **Source / tests:** `StudyForgeTests/StudySessionReminderSyncTests.swift` and related.
- **Dependencies:** a PR; #154 already merged.
- **Acceptance:** the suite compiles and passes with scheduler errors propagated rather than swallowed.
- **Pass / Fail:** pass = CI green on a PR. Fail = the branch stays PR-less and unverifiable.
- **Verification:** **no PR-level CI result exists**; 0 commits reachable from `develop`.
- **PRs:** **NONE.** `feat/F06-session-reminders-granular` @ `0743dfab`, 38 commits ahead.
- **Risk recorded:** the same 38 commits are reachable only as `feat/F06-session-reminders` (same tip) — a rename or force-push on either name strands them.
- **Unresolved:** PR it, or fold it into a later branch. **DoD:** a merged or explicitly closed decision.

---

### F06-N4 — Reconcile reminders on permission, preference and scene-phase change  *(NEW REQUIREMENT)*
- **Provenance:** **NEWLY IDENTIFIED** — PR #154's stated known limitation. · **Status:** **BLOCKED — DEPENDENCY (M1)**
- **Owner:** M3 for the reconciliation; **M1 owns the hook points.** **Objective:** reminders stay correct when permission, quiet hours or app lifecycle change without a plan write.
- **Approved requirements:** none — the limitation is recorded, not scheduled.
- **Existing implementation:** reconciliation runs on the next plan read or write only.
- **Remaining work:** hook into permission change, preference change and scene phase — all inside **M1-owned F14 / app-lifecycle files**.
- **Figma:** none.
- **Source / tests:** would touch `Features/Notifications/` (M1) or `App/` — **crosses the lane**, so it needs M1's recorded agreement before code.
- **Dependencies:** **M1 agreement + the hook points.**
- **Acceptance:** toggling permission or quiet hours re-reconciles without a plan write.
- **Pass / Fail:** pass = disable notifications → pending reminders cleared. Fail = stale reminders persist until the next plan edit.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** #154 (records the limitation).
- **Unresolved:** who owns the change.
- **DoD:** changes made only in M1's files, with his agreement recorded.

---

### F06-N5 — Study-plan month view (G07)  *(NEW REQUIREMENT)*
- **Provenance:** **NEWLY IDENTIFIED** — `docs/03` G07 exists; no task ever held it. · **Status:** **READY — UI ONLY**
- **Owner:** M3. **Objective:** a month grid with session-density dots, deadline markers, and tap-day → day detail.
- **Approved requirements:** `docs/03` G07 (P1): *"Month view with session-density dots, deadline markers, tap day → day detail."*
- **Existing implementation:** `StudyPlanView.swift` renders **day and week only**; the model already holds the sessions and exam dates the view needs.
- **Remaining work:** a new month view + view-model projection; navigation to the existing day view.
- **Figma:** `DARK_65d_StudyPlan_Calendar_Month_Tasbeeh_202305409` `841:2` — **0 reactions**; drawn but **unwired**, so navigation is specified by G07.
- **Source / tests:** new `Features/StudyPlan/StudyPlanMonthView.swift`; `StudyPlanViewModel.swift`; new `StudyForgeTests/StudyPlanMonthTests.swift`.
- **Dependencies:** none — **independent of every J-decision.**
- **Acceptance:** dots derive from real sessions; deadlines marked; tapping opens the existing day view; an empty month shows an empty state.
- **Pass:** a month with 3 sessions shows 3 dots and 1 deadline marker. **Fail:** dots fabricated; tapping opens the wrong date.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** none. **Unresolved:** none.
- **DoD:** no literal colour/size; `en`+`ar`; test fails without the change.

---

### F06-N6 — F06 → F07 session and progress feed  *(NEW REQUIREMENT)*
- **Provenance:** **NEWLY IDENTIFIED** — exists in code, held by no task. · **Status:** **IMPLEMENTED — VERIFICATION REQUIRED**
- **Owner:** M3. **Objective:** completed sessions feed F07's streak, study minutes and subject progress.
- **Approved requirements:** `docs/02` F07 steps 1–2 (activity → aggregation → dashboard); `docs/02` F06 item 10.
- **Existing implementation:** `ProgressCalculator.activityDays` reads `input.plan?.sessions` **where `status == .completed`** (`:118`); `subjectProgress(plan:)` (`:278`) groups by subject and counts completed sessions.
- **Remaining work:** none — but **who owns the authoritative streak is unresolved (J-9 / M5 interface I-3)**.
- **Figma:** `DARK_69_Progress_Dashboard_Tasbeeh_202305409` `85:2237`.
- **Source / tests:** `Core/Progress/ProgressCalculator.swift`; `StudyForgeTests/ProgressCalculatorTests.swift`.
- **Dependencies:** none for reading; **J-9** for ownership.
- **Acceptance:** marking a session done increments minutes and streak exactly once; a skipped session contributes nothing.
- **Pass:** complete one 60-min session → +60 min, streak 1. **Fail:** double-counting; skipped sessions counted.
- **Verification:** CI green; **runtime NOT RUN**. **PRs:** #133 adjacent.
- **Unresolved:** **J-9** (single streak authority, M5's I-3).
- **DoD:** ownership confirmed in writing before F07 builds on it.

---

**F06 register total: 16 items** — 3 historical IDs · 2 historical subdivisions · 6 proposed (`F06-A`…`F06-F`) · 5 new requirements (`N1`–`N6`, with `N3`+`N4` counted separately). **Ten decision gates** apply: J-1, J-2, J-3, J-4, J-12, J-13, J-19, J-20, J-21, J-22.

## 24. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F06`. Specifications: `docs/design/specifications/f06/`.

### 24.1 Verified references (34)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| G01 | `85:1984` | `DARK_60_StudyPlan_Wizard_Subjects_Tasbeeh_202305409` | `G01-subjects-wizard-dark-85-1984.png` | `678990b7f059` | `DARK-60-StudyPlan-Wizard-Subjects-Tasbeeh-202305409__85-1984.json` | canonical | unchanged | — |
| G02 | `85:2015` | `DARK_61_StudyPlan_Wizard_Availability_Tasbeeh_202305409` | `G02-availability-wizard-dark-85-2015.png` | `722f527ce8ea` | `DARK-61-StudyPlan-Wizard-Availability-Tasbeeh-202305409__85-2015.json` | canonical | unchanged | — |
| G03 | `85:2091` | `DARK_62_StudyPlan_Wizard_Deadlines_Tasbeeh_202305409` | `G03-deadlines-wizard-dark-85-2091.png` | `09369891a03f` | `DARK-62-StudyPlan-Wizard-Deadlines-Tasbeeh-202305409__85-2091.json` | canonical | unchanged | — |
| G04 | `85:2124` | `DARK_63_StudyPlan_Wizard_Intensity_Tasbeeh_202305409` | `G04-intensity-wizard-dark-85-2124.png` | `1984220630ee` | `DARK-63-StudyPlan-Wizard-Intensity-Tasbeeh-202305409__85-2124.json` | canonical | unchanged | — |
| G05 | `85:2153` | `DARK_64_StudyPlan_Generating_Tasbeeh_202305409` | `G05-generating-dark-85-2153.png` | `ccba1be3bb56` | `DARK-64-StudyPlan-Generating-Tasbeeh-202305409__85-2153.json` | canonical | unchanged | — |
| G06 | `85:2175` | `DARK_65_StudyPlan_Calendar_Week_Tasbeeh_202305409` | `G06-calendar-week-dark-85-2175.png` | `227f91d71a0d` | `DARK-65-StudyPlan-Calendar-Week-Tasbeeh-202305409__85-2175.json` | canonical | unchanged | — |
| G08 | `85:2217` | `DARK_68_StudyPlan_Session_Detail_Tasbeeh_202305409` | `G08-session-detail-dark-85-2217.png` | `74a3ebee930d` | `DARK-68-StudyPlan-Session-Detail-Tasbeeh-202305409__85-2217.json` | canonical | unchanged | C02 |
| S03 | `712:2` | `DARK_65b_StudyPlan_Calendar_Accepted_Tasbeeh_202305409` | `S03-calendar-accepted-dark-712-2.png` | `e9cffbf46546` | `DARK-65b-StudyPlan-Calendar-Accepted-Tasbeeh-202305409__712-2.json` | canonical | unchanged | — |
| S04 | `772:2` | `DARK_65c_StudyPlan_Calendar_SessionAdded_Tasbeeh_202305409` | `S04-calendar-session-added-dark-772-2.png` | `f145e6cbaff4` | `DARK-65c-StudyPlan-Calendar-SessionAdded-Tasbeeh-202305409__772-2.json` | canonical | unchanged | — |
| S01 | `731:2` | `DARK_66_StudyPlan_FocusSession_Tasbeeh_202305409` | `S01-focus-session-dark-731-2.png` | `8c74a983a7eb` | `DARK-66-StudyPlan-FocusSession-Tasbeeh-202305409__731-2.json` | canonical | unchanged | C01 C02 |
| G07 | `841:2` | `DARK_65d_StudyPlan_Calendar_Month_Tasbeeh_202305409` | `G07-calendar-month-dark-841-2.png` | `7e7bfcfb22f5` | `DARK-65d-StudyPlan-Calendar-Month-Tasbeeh-202305409__841-2.json` | canonical | unchanged | C02 |
| `65e` (state) | `843:2` | `DARK_65e_StudyPlan_Day_Thu_Tasbeeh_202305409` | `65e-study-plan-day-thu-dark-843-2.png` | `1471c9896cac` | `DARK-65e-StudyPlan-Day-Thu-Tasbeeh-202305409__843-2.json` | variant | **new** | C02 |
| `65e` (state) | `843:24` | `DARK_65e_StudyPlan_Day_Fri_Tasbeeh_202305409` | `65e-study-plan-day-fri-dark-843-24.png` | `e72e36bb5216` | `DARK-65e-StudyPlan-Day-Fri-Tasbeeh-202305409__843-24.json` | variant | **new** | C02 |
| `65e` (state) | `843:42` | `DARK_65e_StudyPlan_Day_Sat_Tasbeeh_202305409` | `65e-study-plan-day-sat-dark-843-42.png` | `837c0fc91bea` | `DARK-65e-StudyPlan-Day-Sat-Tasbeeh-202305409__843-42.json` | variant | **new** | C02 |
| `65e` (state) | `843:60` | `DARK_65e_StudyPlan_Day_Sun_Tasbeeh_202305409` | `65e-study-plan-day-sun-dark-843-60.png` | `f2f48509bc37` | `DARK-65e-StudyPlan-Day-Sun-Tasbeeh-202305409__843-60.json` | variant | **new** | C02 |
| S02 | `733:2` | `DARK_67_StudyPlan_FocusSummary_Tasbeeh_202305409` | `S02-focus-summary-dark-733-2.png` | `2b18a43350c3` | `DARK-67-StudyPlan-FocusSummary-Tasbeeh-202305409__733-2.json` | canonical | unchanged | C01 C02 |
| G09 | `703:2` | `DARK_68b_StudyPlan_MissedSession_Reschedule_Tasbeeh_202305409` | `G09-missed-session-reschedule-dark-703-2.png` | `c802ba3bf5a0` | `DARK-68b-StudyPlan-MissedSession-Reschedule-Tasbeeh-202305409__703-2.json` | canonical | unchanged | C02 |
| `68c` (state) | `728:2` | `DARK_68c_StudyPlan_Session_Detail_Accepted_Tasbeeh_202305409` | `68c-study-plan-session-detail-accepted-dark-728-2.png` | `1d355e120f5e` | `DARK-68c-StudyPlan-Session-Detail-Accepted-Tasbeeh-202305409__728-2.json` | variant | **new** | C02 |
| `68d` (state) | `778:2` | `DARK_68d_StudyPlan_Session_Detail_Saved_Tasbeeh_202305409` | `68d-study-plan-session-detail-saved-dark-778-2.png` | `03d9815f9565` | `DARK-68d-StudyPlan-Session-Detail-Saved-Tasbeeh-202305409__778-2.json` | variant | **new** | C02 |
| S05 | `748:2` | `DARK_70_StudyPlan_AddSession_Tasbeeh_202305409` | `S05-add-session-dark-748-2.png` | `e5acbabe3164` | `DARK-70-StudyPlan-AddSession-Tasbeeh-202305409__748-2.json` | canonical | unchanged | C01 C02 |
| `70b` (state) | `792:2` | `DARK_70b_StudyPlan_AddSession_Suggestion_Tasbeeh_202305409` | `70b-study-plan-add-session-suggestion-dark-792-2.png` | `ad0fa8ef992f` | `DARK-70b-StudyPlan-AddSession-Suggestion-Tasbeeh-202305409__792-2.json` | variant | **new** | C02 |
| `70s` (state) | `889:2` | `DARK_70s_StudyPlan_AddSessionP1_19-00_Tasbeeh_202305409` | `70s-study-plan-add-session-p1-19-00-dark-889-2.png` | `3e730bee96ee` | `DARK-70s-StudyPlan-AddSessionP1-19-00-Tasbeeh-202305409__889-2.json` | variant | **new** | C02 |
| `70t` (state) | `889:41` | `DARK_70t_StudyPlan_AddSessionP1_18-00_Tasbeeh_202305409` | `70t-study-plan-add-session-p1-18-00-dark-889-41.png` | `45b13fc93088` | `DARK-70t-StudyPlan-AddSessionP1-18-00-Tasbeeh-202305409__889-41.json` | variant | **new** | C02 |
| `70u` (state) | `889:80` | `DARK_70u_StudyPlan_AddSessionP1_18-30_Tasbeeh_202305409` | `70u-study-plan-add-session-p1-18-30-dark-889-80.png` | `dacd02750787` | `DARK-70u-StudyPlan-AddSessionP1-18-30-Tasbeeh-202305409__889-80.json` | variant | **new** | C02 |
| `70v` (state) | `889:119` | `DARK_70v_StudyPlan_AddSessionP1_20-00_Tasbeeh_202305409` | `70v-study-plan-add-session-p1-20-00-dark-889-119.png` | `f8456cac38c4` | `DARK-70v-StudyPlan-AddSessionP1-20-00-Tasbeeh-202305409__889-119.json` | variant | **new** | C02 |
| `70w` (state) | `889:158` | `DARK_70w_StudyPlan_PickStartTimeP1_Tasbeeh_202305409` | `70w-study-plan-pick-start-time-p1-dark-889-158.png` | `b3347067d056` | `DARK-70w-StudyPlan-PickStartTimeP1-Tasbeeh-202305409__889-158.json` | variant | **new** | C02 |
| `70x` (state) | `889:179` | `DARK_70x_StudyPlan_AvailableP1_18-00_Tasbeeh_202305409` | `70x-study-plan-available-p1-18-00-dark-889-179.png` | `0c0040266a4d` | `DARK-70x-StudyPlan-AvailableP1-18-00-Tasbeeh-202305409__889-179.json` | variant | **new** | C02 |
| `70y` (state) | `889:200` | `DARK_70y_StudyPlan_AvailableP1_20-00_Tasbeeh_202305409` | `70y-study-plan-available-p1-20-00-dark-889-200.png` | `11bd301ff405` | `DARK-70y-StudyPlan-AvailableP1-20-00-Tasbeeh-202305409__889-200.json` | variant | **new** | C02 |
| `70z` (state) | `889:221` | `DARK_70z_StudyPlan_ConflictP1_Tasbeeh_202305409` | `70z-study-plan-conflict-p1-dark-889-221.png` | `720b48a3bfda` | `DARK-70z-StudyPlan-ConflictP1-Tasbeeh-202305409__889-221.json` | variant | **new** | C02 |
| `71a` (state) | `889:242` | `DARK_71a_StudyPlan_SuggestedP1_Tasbeeh_202305409` | `71a-study-plan-suggested-p1-dark-889-242.png` | `c58aba92d786` | `DARK-71a-StudyPlan-SuggestedP1-Tasbeeh-202305409__889-242.json` | variant | **new** | C02 |
| `65f` (state) | `889:263` | `DARK_65f_StudyPlan_Calendar_AddedP1_18-00_Tasbeeh_202305409` | `65f-study-plan-calendar-added-p1-18-00-dark-889-263.png` | `b0a1deee1373` | `DARK-65f-StudyPlan-Calendar-AddedP1-18-00-Tasbeeh-202305409__889-263.json` | variant | **new** | C02 |
| `65g` (state) | `889:312` | `DARK_65g_StudyPlan_Calendar_AddedP1_20-00_Tasbeeh_202305409` | `65g-study-plan-calendar-added-p1-20-00-dark-889-312.png` | `8327335be661` | `DARK-65g-StudyPlan-Calendar-AddedP1-20-00-Tasbeeh-202305409__889-312.json` | variant | **new** | C02 |
| `68e` (state) | `889:361` | `DARK_68e_StudyPlan_Session_Detail_AddedP1_18-00_Tasbeeh_202305409` | `68e-study-plan-session-detail-added-p1-18-00-dark-889-361.png` | `716a860f7d68` | `DARK-68e-StudyPlan-Session-Detail-AddedP1-18-00-Tasbeeh-202305409__889-361.json` | variant | **new** | C02 |
| `68f` (state) | `889:381` | `DARK_68f_StudyPlan_Session_Detail_AddedP1_20-00_Tasbeeh_202305409` | `68f-study-plan-session-detail-added-p1-20-00-dark-889-381.png` | `b91d9fc75448` | `DARK-68f-StudyPlan-Session-Detail-AddedP1-20-00-Tasbeeh-202305409__889-381.json` | variant | **new** | C02 |

All 34 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 24.2 What changed against the previous design

Twenty references are new, all **state frames** of screens that already exist: four calendar day views (`65e` ×4), session-detail states (`68c`, `68d`, `68e`, `68f`), the add-session time picker and its conflict/availability states (`70b`, `70s`–`70z`), a suggestion state (`71a`) and calendar-added states (`65f`, `65g`). The 14 canonical frames are unchanged.

Newly published here: `65e` (843:2) · `65e` (843:24) · `65e` (843:42) · `65e` (843:60) · `68c` (728:2) · `68d` (778:2) · `70b` (792:2) · `70s` (889:2) · `70t` (889:41) · `70u` (889:80) · `70v` (889:119) · `70w` (889:158) · `70x` (889:179) · `70y` (889:200) · `70z` (889:221) · `71a` (889:242) · `65f` (889:263) · `65g` (889:312) · `68e` (889:361) · `68f` (889:381).

### 24.3 Task continuation (no new task ids)

The task ids already used in this handover are **unchanged** — 12 found: `F06-N1`, `F06-N2`, `F06-N3`, `F06-N4`, `F06-N5`, `F06-N6`, `F06-S1`, `F06-S2`, `F06-S3`, `F06-S4`, `F06-S5`, `F06-S6`. This sync adds **no** new id, subtask or part.

Where §24.5 adds a state, extend **the task that already owns that screen** rather than opening a new
one: the screen listed in the group label is the anchor, and the existing task for that screen keeps its id, its
acceptance line and its commit scope.

### 24.4 Implementation guidance (SwiftUI)

- Implement the new states inside the existing planner views and view models (`Features/Planner`), not as new screens. The conflict rule must live in the planner service so a UI bypass cannot create it.
- **Preserve:** The wizard (G01–G04), the generator (G05), the week/month calendar (G06/G07) and the reschedule flow (G09) exactly as they are — the new frames are states, not replacements.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 24.5 States, navigation and validation

- **Calendar day views (65e ×4) and calendar-added states (65f, 65g)** — A single-day view (Thu/Fri/Sat/Sun) with the same session blocks as the week view, plus "session added" confirmations at 18:00 and 20:00.
- **Session-detail states (68c–68f) and add-session flow (70b, 70s–70z, 71a)** — Accepted / saved / added session detail sheets, the start-time picker (18:00, 18:30, 19:00, 20:00), availability-filtered slots, the conflict state, and the suggested-session state.

### 24.6 Acceptance scenarios for the newly published frames

| # | Pass | Fail |
|---|---|---|
| 1 | Switching to a day shows only that day's sessions; adding a session at either illustrated time updates the day and the week consistently. | A day view shows another day's sessions, or adding a session duplicates it in the week grid. |
| 2 | Each illustrated time is reachable; a conflicting slot is refused with the conflict state rather than silently moved; the suggestion opens pre-filled and still validates. | A slot outside availability is accepted, or the conflict state can be bypassed. |


### 24.7 Unresolved and flagged

- C02 — doc 03 numbers 66/67/68 differently from Figma; the manifest follows the Figma numbers.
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
4. **Existing implementation and history.** **12 files indexed** · **0** self-declared `TODO`/`FIXME` markers · **12 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. F06's own implementation status comes from §23's 16-item register and its recorded PR/CI evidence, **not** from this line. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 34 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 34 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `—` | `728:2` | variant / unclassified | PENDING_REVIEW | `68c-study-plan-session-detail-accepted-dark-728-2.png` | `DARK-68c-StudyPlan-Session-Detail-Accepted-Tasbeeh-202305409__728-2.json` |
| `—` | `778:2` | variant / unclassified | PENDING_REVIEW | `68d-study-plan-session-detail-saved-dark-778-2.png` | `DARK-68d-StudyPlan-Session-Detail-Saved-Tasbeeh-202305409__778-2.json` |
| `—` | `792:2` | variant / unclassified | PENDING_REVIEW | `70b-study-plan-add-session-suggestion-dark-792-2.png` | `DARK-70b-StudyPlan-AddSession-Suggestion-Tasbeeh-202305409__792-2.json` |
| `—` | `843:2` | variant / unclassified | PENDING_REVIEW | `65e-study-plan-day-thu-dark-843-2.png` | `DARK-65e-StudyPlan-Day-Thu-Tasbeeh-202305409__843-2.json` |
| `—` | `843:24` | variant / unclassified | PENDING_REVIEW | `65e-study-plan-day-fri-dark-843-24.png` | `DARK-65e-StudyPlan-Day-Fri-Tasbeeh-202305409__843-24.json` |
| `—` | `843:42` | variant / unclassified | PENDING_REVIEW | `65e-study-plan-day-sat-dark-843-42.png` | `DARK-65e-StudyPlan-Day-Sat-Tasbeeh-202305409__843-42.json` |
| `—` | `843:60` | variant / unclassified | PENDING_REVIEW | `65e-study-plan-day-sun-dark-843-60.png` | `DARK-65e-StudyPlan-Day-Sun-Tasbeeh-202305409__843-60.json` |
| `—` | `889:2` | variant / unclassified | PENDING_REVIEW | `70s-study-plan-add-session-p1-19-00-dark-889-2.png` | `DARK-70s-StudyPlan-AddSessionP1-19-00-Tasbeeh-202305409__889-2.json` |
| `—` | `889:41` | variant / unclassified | PENDING_REVIEW | `70t-study-plan-add-session-p1-18-00-dark-889-41.png` | `DARK-70t-StudyPlan-AddSessionP1-18-00-Tasbeeh-202305409__889-41.json` |
| `—` | `889:80` | variant / unclassified | PENDING_REVIEW | `70u-study-plan-add-session-p1-18-30-dark-889-80.png` | `DARK-70u-StudyPlan-AddSessionP1-18-30-Tasbeeh-202305409__889-80.json` |
| `—` | `889:119` | variant / unclassified | PENDING_REVIEW | `70v-study-plan-add-session-p1-20-00-dark-889-119.png` | `DARK-70v-StudyPlan-AddSessionP1-20-00-Tasbeeh-202305409__889-119.json` |
| `—` | `889:158` | variant / unclassified | PENDING_REVIEW | `70w-study-plan-pick-start-time-p1-dark-889-158.png` | `DARK-70w-StudyPlan-PickStartTimeP1-Tasbeeh-202305409__889-158.json` |
| `—` | `889:179` | variant / unclassified | PENDING_REVIEW | `70x-study-plan-available-p1-18-00-dark-889-179.png` | `DARK-70x-StudyPlan-AvailableP1-18-00-Tasbeeh-202305409__889-179.json` |
| `—` | `889:200` | variant / unclassified | PENDING_REVIEW | `70y-study-plan-available-p1-20-00-dark-889-200.png` | `DARK-70y-StudyPlan-AvailableP1-20-00-Tasbeeh-202305409__889-200.json` |
| `—` | `889:221` | variant / unclassified | PENDING_REVIEW | `70z-study-plan-conflict-p1-dark-889-221.png` | `DARK-70z-StudyPlan-ConflictP1-Tasbeeh-202305409__889-221.json` |
| `—` | `889:242` | variant / unclassified | PENDING_REVIEW | `71a-study-plan-suggested-p1-dark-889-242.png` | `DARK-71a-StudyPlan-SuggestedP1-Tasbeeh-202305409__889-242.json` |
| `—` | `889:263` | variant / unclassified | PENDING_REVIEW | `65f-study-plan-calendar-added-p1-18-00-dark-889-263.png` | `DARK-65f-StudyPlan-Calendar-AddedP1-18-00-Tasbeeh-202305409__889-263.json` |
| `—` | `889:312` | variant / unclassified | PENDING_REVIEW | `65g-study-plan-calendar-added-p1-20-00-dark-889-312.png` | `DARK-65g-StudyPlan-Calendar-AddedP1-20-00-Tasbeeh-202305409__889-312.json` |
| `—` | `889:361` | variant / unclassified | PENDING_REVIEW | `68e-study-plan-session-detail-added-p1-18-00-dark-889-361.png` | `DARK-68e-StudyPlan-Session-Detail-AddedP1-18-00-Tasbeeh-202305409__889-361.json` |
| `—` | `889:381` | variant / unclassified | PENDING_REVIEW | `68f-study-plan-session-detail-added-p1-20-00-dark-889-381.png` | `DARK-68f-StudyPlan-Session-Detail-AddedP1-20-00-Tasbeeh-202305409__889-381.json` |
| `G01` | `85:1984` | canonical / unclassified | APPROVED_REFERENCE | `G01-subjects-wizard-dark-85-1984.png` | `DARK-60-StudyPlan-Wizard-Subjects-Tasbeeh-202305409__85-1984.json` |
| `G02` | `85:2015` | canonical / unclassified | APPROVED_REFERENCE | `G02-availability-wizard-dark-85-2015.png` | `DARK-61-StudyPlan-Wizard-Availability-Tasbeeh-202305409__85-2015.json` |
| `G03` | `85:2091` | canonical / unclassified | APPROVED_REFERENCE | `G03-deadlines-wizard-dark-85-2091.png` | `DARK-62-StudyPlan-Wizard-Deadlines-Tasbeeh-202305409__85-2091.json` |
| `G04` | `85:2124` | canonical / unclassified | APPROVED_REFERENCE | `G04-intensity-wizard-dark-85-2124.png` | `DARK-63-StudyPlan-Wizard-Intensity-Tasbeeh-202305409__85-2124.json` |
| `G05` | `85:2153` | canonical / unclassified | APPROVED_REFERENCE | `G05-generating-dark-85-2153.png` | `DARK-64-StudyPlan-Generating-Tasbeeh-202305409__85-2153.json` |
| `G06` | `85:2175` | canonical / unclassified | APPROVED_REFERENCE | `G06-calendar-week-dark-85-2175.png` | `DARK-65-StudyPlan-Calendar-Week-Tasbeeh-202305409__85-2175.json` |
| `G07` | `841:2` | canonical / unclassified | APPROVED_REFERENCE | `G07-calendar-month-dark-841-2.png` | `DARK-65d-StudyPlan-Calendar-Month-Tasbeeh-202305409__841-2.json` |
| `G08` | `85:2217` | canonical / unclassified | APPROVED_REFERENCE | `G08-session-detail-dark-85-2217.png` | `DARK-68-StudyPlan-Session-Detail-Tasbeeh-202305409__85-2217.json` |
| `G09` | `703:2` | canonical / unclassified | APPROVED_REFERENCE | `G09-missed-session-reschedule-dark-703-2.png` | `DARK-68b-StudyPlan-MissedSession-Reschedule-Tasbeeh-202305409__703-2.json` |
| `S01` | `731:2` | canonical / unclassified | APPROVED_REFERENCE | `S01-focus-session-dark-731-2.png` | `DARK-66-StudyPlan-FocusSession-Tasbeeh-202305409__731-2.json` |
| `S02` | `733:2` | canonical / unclassified | APPROVED_REFERENCE | `S02-focus-summary-dark-733-2.png` | `DARK-67-StudyPlan-FocusSummary-Tasbeeh-202305409__733-2.json` |
| `S03` | `712:2` | canonical / unclassified | APPROVED_REFERENCE | `S03-calendar-accepted-dark-712-2.png` | `DARK-65b-StudyPlan-Calendar-Accepted-Tasbeeh-202305409__712-2.json` |
| `S04` | `772:2` | canonical / unclassified | APPROVED_REFERENCE | `S04-calendar-session-added-dark-772-2.png` | `DARK-65c-StudyPlan-Calendar-SessionAdded-Tasbeeh-202305409__772-2.json` |
| `S05` | `748:2` | canonical / unclassified | APPROVED_REFERENCE | `S05-add-session-dark-748-2.png` | `DARK-70-StudyPlan-AddSession-Tasbeeh-202305409__748-2.json` |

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

    Unfinished today: `StudyPlanViewModel.swift`, `StudyPlanWizardView.swift`, `StudyPlanWizardViewModel.swift`.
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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F06**: **34** reference entries (**14** canonical, **0** design-only), **20** still `PENDING_REVIEW`, **26** flagged by a manifest conflict, **12** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F06's indexed files, and that is **not** evidence of completeness — F06's status comes from the §23 register and its PR/CI evidence. Owner and pending decisions are in the readiness document §1 and §4.

## 25. Requirement-level verification of the 16-item register (2026-11-30)

**This section adds evidence to §23; it does not replace or re-number a single item.** Each row records what the code
*does* today, read directly. **Runtime `NOT RUN`** — "code read" is not "verified at runtime".

| §23 item | Code evidence (file:line) | Status now |
|---|---|---|
| **Task 01** past deadline | `StudyPlanWizardViewModel` deadline validation; `StudyPlanWizardValidationTests` (7) | **COMPLETE — code + CI** (§23); **unverified at runtime** |
| **Task 02** blocked days | `StudyPlanner.schedule`: `let blocked = Set(input.blockedDays)` (`:60`), all-seven-blocked returns `[]` (`:66`), allowed-day re-pin (`:89–106`) | **COMPLETE — code + CI** |
| **Task 03 P1** 8 warning keys | `L10n.swift:538–545`; all eight **still unused** (no consumer) | **DELIVERED — UNCONSUMED** (unchanged) |
| **Task 03 P2** time-block model | `grep WeeklyAvailabilityGrid\|TimeSlot` in `ios/` → **0 hits**; `timeBlocks` absent | **PUBLISHED, NOT MERGED** (PR #165, `1c2b4d70`) |
| **`F06-A`** availability grid | no view state, no cell model in the tree | **MISSING** · blocked by #165 + J-1 |
| **`F06-B`** capacity arithmetic | **partial**: `StudyPlanViewModel.insufficientCapacity` exists and its comment states *"NOTHING was saved: the plan on disk is byte-for-byte what it was"* (`:32`) | **PARTIAL** — a refusal exists; the *comparison arithmetic* (requested vs schedulable) and its persistence do not |
| **`F06-C`** warning + Edit availability + Accept partial | the refusal path exists at VM level; the four `plan.*` copy keys are unused; `:192` states *"a reduced plan must never be written"* | **PARTIAL** · `J-4` decides whether a partial plan may be persisted at all |
| **`F06-D`** placement inside blocks | `StudyPlanner` places by `weeklyHours` only; no block awareness | **MISSING** · blocked by #165 |
| **`F06-E`** collision prevention | a search for `overlap`/`conflict`/`collision`/`existing` **inside `StudyPlanner.swift`** finds nothing, and nothing in that file compares two sessions' intervals | **MISSING — evidence of a search scoped to the planner.** `StudyPlanViewModel` and the stores were not searched for a guard; widen before building, and do not describe a plan as collision-free today |
| **`F06-F`** recurring sessions | none; **decision-gated candidate, not a requirement** | **BLOCKED-DECISION** (`J-22`) |
| **`F06-N1`** replan preserves history | `StudyPlanViewModel.reschedule(_:)` (`:160`) + `StudyPlanReplanHistoryTests` exist | **IMPLEMENTED-UNVERIFIED** |
| **`F06-N2`** session reminders | `ReminderSyncingStudyPlanStore` fires **30 min before** `scheduledAt` (`reminderLead`), reconciled on every store write | **IMPLEMENTED-UNVERIFIED** |
| **`F06-N3`** reminder-sync hardening | prefix-scoped cancellation (*"F06 cancels only what F06 schedules"*, `:69`), deferred reconcile so a stale desired set cannot cancel a newer one (`:83`), denied permission ⇒ nothing scheduled (`:36`) | **IMPLEMENTED-UNVERIFIED** — this is the requirement, in code |
| **`F06-N4`** reconcile on permission/preference/scene change | the decorator reconciles on write; **scene-phase and permission-change triggers are not visible** in the files read | **PARTIAL** |
| **`F06-N5`** month view (G07) | no month view; `G07 841:2` published | **MISSING** |
| **`F06-N6`** F06 → F07 session/progress feed | `StudySessionStatus` exists; `ProgressCalculator.activityDays` reads `input.plan?.sessions` where `.completed` (F07 side is real) | **PARTIAL** — the consumer exists; confirm the producer writes status transitions for every path |

**The safeguard reconciliations the brief asks for, stated one by one**

- **Weekly availability vs blocked days:** two *different* mechanisms. Blocked days are implemented (`blockedDays`);
  availability windows are not (they arrive with #165). They must not be conflated in copy or in code.
- **Overnight intervals, breaks, feasibility:** **no code** — `overnightSession`/break handling appears only in §9.5's
  invariants and the pending `J-13`/`J-20`. Nothing may be implemented before those rulings.
- **Reminders and Quiet Hours (`J-19`):** the mechanism exists on both sides — F06 schedules at fire time, and F14's
  `NotificationReminderPlanner` is pure with the quiet-hours wrap and F14's preferences default to
  `quietHoursEnabled = false` (`NotificationPreferences.swift:41`). What is **unresolved** is the *policy* for a
  suppressed reminder (held until 07:00 per the exploratory frame, versus PR #154's behaviour). **Do not change either
  side** until the rule is recorded; the frame is exploratory and the merged PR is the current behaviour.
- **Replanning and history preservation:** `reschedule` + `StudyPlanReplanHistoryTests` implement the shape; `FC-11`
  (historical data protection) applies to any change: a correction **appends**.

**Preserve:** `StudyPlanner.schedule`'s determinism and its all-blocked-days guard; the reminder prefix-scoping; the
"nothing saved on refusal" behaviour; `StudyPlanInput` as the **single** crossing point for `F06-A`.

**Not inspected:** `StudyPlanView`/`StudyPlanWizardView` layout, `StudySessionDetailView`, and the store bodies
(`FileStudyPlanStore`, `InMemoryStudyPlanStore`) beyond `ReminderSyncingStudyPlanStore`.
