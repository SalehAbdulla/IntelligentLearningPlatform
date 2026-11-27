# F07 — Progress Tracking & Analytics

> **Owners:** **M3 Tasbeeh** (implementation) · **M5 Fatema** (primary tester) · **M2 Mohammed** (secondary tester) — [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3, §7
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (G10–G13, B05) · **Figma map:** [doc 17](../17-FIGMA-FEATURE-MAP.md)
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only. **6 dark references are prepared locally** in [`docs/design/f07/`](../design/f07/) at 2× (780 × 1688) — **exported 2026, uncommitted at the time of writing**; the index is §2.1. **No archived-light reference exists for F07** — Light Mode is a **required later workstream**, not an exclusion.
> **Status:** 🟡 **Handover Prepared.** One screen implemented; three drawn but unbuilt; two blocked on product rules.
>
> **Provenance warning.** **F07 has no historical formal task IDs** — none exist in the repository, the issues or any PR title. Every ID below (`F07-N1`…`F07-N7`) is a **newly proposed identifier for a newly identified requirement**, not a recovered historical one.
>
> **GitHub Projects reconciliation: PENDING** — the `read:project` scope was not obtained, so no Project task has been read. Written from the repository register per the approved fallback.

## 1. Ownership, testers, evidence basis

| Item | Value |
|---|---|
| Developer | **M3 Tasbeeh Saeed** (`202305409`, `Tasbeeh37`) |
| Primary tester | **M5 Fatema** · Secondary | M2 Mohammed |
| Lane | `Core/Progress/`, `Features/Progress/`, `Features/Home/SignedInHomeView.swift`, `Core/Tutor/CohortSnapshot.swift` |
| Evidence used | read-only Figma layer + reaction inspection; source reads; merged PR bodies |
| **Not evidenced** | **no runtime pass, no VoiceOver walk, no RTL screenshot, no device pass, no Light audit** |

## 2. Allocated screens

| ID | Screen | Exact frame name | Frame ID | Link |
|---|---|---|---|---|
| **B05** | Student home | `DARK_15_Home_Dashboard_Student_Saleh_202300540` | `85:236` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-236) |
| G10 | Progress Dashboard | `DARK_69_Progress_Dashboard_Tasbeeh_202305409` | `85:2237` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2237) |
| **G10a** | Subject Details | `DARK_69a_Progress_SubjectDetails_Tasbeeh_202305409` | `1142:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=1142-2) |
| G11 | Weakness Radar | `DARK_70_Progress_WeaknessRadar_Tasbeeh_202305409` | `85:2291` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2291) |
| G12 | Achievements | `DARK_71_Progress_Achievements_Tasbeeh_202305409` | `1152:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=1152-2) |
| G13 | Export Report | `DARK_72_Progress_ExportReport_Tasbeeh_202305409` | `1159:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=1159-2) |
| G13s | Export — prototype-only *(supplementary)* | `DARK_72a_Progress_ExportReport_PrototypeOnly_Tasbeeh_202305409` | `1159:96` | [open](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=1159-96) |

> **`G10a` and `G13s` are not in [doc 03](../03-SCREEN-INVENTORY.md)'s canonical G10–G13 set.** `69a` is a real drawn screen (`1142:2`); `72a` is an explicitly *prototype-only* state. Both are recorded as they exist. **No `docs/03` row is added or edited** — that needs separate approval.

### 2.1 Exported design references — 6 dark PNGs in [`docs/design/f07/`](../design/f07/)

**2× PNG, 780 × 1688**, exported at scale 2. Naming `<CODE>-<slug>-<mode>-<nodeId>.png`. **Design authorship is M3's** (`Tasbeeh_202305409`); **the export date is not the design date**.

| Code | Frame (exact) | Node ID | PNG |
|---|---|---|---|
| G10 | `DARK_69_Progress_Dashboard_Tasbeeh_202305409` | `85:2237` | [`G10-progress-dashboard-dark-85-2237.png`](../design/f07/G10-progress-dashboard-dark-85-2237.png) |
| G10a | `DARK_69a_Progress_SubjectDetails_Tasbeeh_202305409` | `1142:2` | [`G10a-subject-details-dark-1142-2.png`](../design/f07/G10a-subject-details-dark-1142-2.png) |
| G11 | `DARK_70_Progress_WeaknessRadar_Tasbeeh_202305409` | `85:2291` | [`G11-weakness-radar-dark-85-2291.png`](../design/f07/G11-weakness-radar-dark-85-2291.png) |
| G12 | `DARK_71_Progress_Achievements_Tasbeeh_202305409` | `1152:2` | [`G12-achievements-dark-1152-2.png`](../design/f07/G12-achievements-dark-1152-2.png) |
| G13 | `DARK_72_Progress_ExportReport_Tasbeeh_202305409` | `1159:2` | [`G13-export-report-dark-1159-2.png`](../design/f07/G13-export-report-dark-1159-2.png) |
| G13s | `DARK_72a_Progress_ExportReport_PrototypeOnly_Tasbeeh_202305409` *(supplementary)* | `1159:96` | [`G13s-export-report-prototype-only-dark-1159-96.png`](../design/f07/G13s-export-report-prototype-only-dark-1159-96.png) |

**Reading G10a from the PNG is important:** it shows `— / Not tracked` for an untracked subject, which is the **approved empty value** (§6) — not `0 %`. The reference is the evidence for that rule.

## 3. Prototype evidence — four classes, never merged

| Evidence class | `85:2237` | `1142:2` | `85:2291` | `1152:2` | `1159:2` |
|---|---|---|---|---|---|
| **Directly observed reactions (current, all pages)** | 3 → Radar only | **0** | **8** (Quiz ×2 → `DARK_52`, `+Plan` ×2 → `DARK_60`) | **0** | **0** |
| **Inherited (masters / instances)** | none | none | none | none | none |
| **Historical Present Mode** | not reported | ✅ **PASS — user-confirmed, preserved, not invalidated** | **no PASS recorded anywhere — not claimed** | not reported | not reported |
| **Current Present Mode** | NOT RUN | NOT RUN | NOT RUN | NOT RUN | NOT RUN |
| **Flow reachability** | nothing navigates to it | none | reached only from the dashboard | none | none |

A frame with no inbound reaction is **not unopenable** — every frame opens directly in the editor or via its `?node-id=` link. The `Floating Bottom Nav` component carries **no reactions at all**, so it provides no hidden path.

> **A wired reaction is navigation evidence, not an approved requirement.** `85:2291` is the best-wired M3 frame — `Quiz` reaches `DARK_52` and `+Plan` reaches `DARK_60` — and **neither action's behaviour is approved**: which subject pre-scopes, and whether `+Plan` opens the wizard plainly, are **J-6**, still open. Conversely, `1142:2` has **zero** reactions and still carries an approved rule (`— / Not tracked`, never `0 %`). **Reaction counts are cited here only as prototype evidence.**

**Subject Details back affordance, stated precisely:** the frame **draws** `back hit target` `1142:89` (120 × 44), `back chevron` `1142:91`, `back label` `1142:93`. The **historical PASS is preserved**; the current file shows **no reaction on those nodes**, and current behaviour is **unverified**. Both statements are true; neither overrides the other.

## 4. Structure now → target

```
Core/Progress/      2 files   ProgressCalculator.swift · ProgressSnapshot.swift
Features/Progress/  3 files   ProgressDashboardView.swift · ProgressDashboardViewModel.swift · StudentHomeViewModel.swift
Features/Home/      1 file    SignedInHomeView.swift   (B05)
```

**Implemented: 1 of 6 screens.** No `SubjectDetailView`, no radar, no achievements, no export.

## 5. Existing source and reusable code — the maths is already done

| Concern | Path | Available |
|---|---|---|
| Snapshot | `ProgressCalculator.snapshot(_:)` | mastery %, streak, minutes, week totals |
| Activity | `.activityDays(_:)` | reads `input.plan?.sessions` where `.completed` |
| Streak | `.streak(days:calendar:now:)` | yesterday-tolerant by design |
| Quiz stats | `.quizStatistics(_:)`, **`.topicMastery(_:)`** | **weakest-first — exactly the radar's input** |
| Cards | `.cardStatistics(_:)` | deck health |
| Headline | `.masteryPercent(...)` | guarded against small samples |
| Per subject | **`.subjectProgress(plan:)`** | completed/total per subject — **the Subject Details input** |
| Dashboard | `ProgressDashboardView/ViewModel` (116 L) | the pattern to copy |
| Home | `Features/Home/SignedInHomeView.swift` | B05, merged #133 |
| Tutor view | `Core/Tutor/CohortSnapshot.swift` | cohort metrics |
| Tests | `ProgressCalculatorTests`, `ProgressDashboardViewModelTests`, `ProgressSnapshotTests`, `StudentHomeViewModelTests` (7), `CohortSnapshotTests`, `WeekHoursReadoutTests` | reuse, never duplicate |

## 6. Business rules

**Approved:** nothing is fabricated — `ProgressSnapshot` is derived; `streak` tolerates "yesterday but not yet today"; `masteryPercent` guards small samples; `1142:2` itself draws `— / Not tracked` for an untracked subject, which is the **approved empty value**.

**Not approved — blocked:** the subject source for G10a (J-5), whether `+Plan` pre-scopes a subject (J-6), **what "earned" means for a badge — no rule exists anywhere** (J-7), the export format (J-8), streak authority (J-9).

## 7. States

| Screen | Loading | Empty | Error | Success | Offline |
|---|---|---|---|---|---|
| B05 | store read | no plan ⇒ no "today" card | read failure ⇒ hide the value, **never show 0** | greeting + plan + streak | cached |
| G10 | `LoadState.loading` | no activity ⇒ empty state + CTA | `AppError` banner + retry | ring row + chart + subjects | cached snapshot |
| G10a | load | **untracked subject ⇒ `— / Not tracked`** | banner | 3 stat tiles + bars | cached |
| G11 | load | **no quiz attempts ⇒ empty, not a zeroed radar** | banner | radar + weakest cards | cached |
| G12 | load | nothing earned ⇒ all dimmed with unlock hints | banner | earned + locked + heatmap | cached |
| G13 | n/a | no data in range ⇒ disabled primary | export failure inline | PDF share sheet | n/a |

## 8. English / Arabic, RTL, Dark / Light

All copy through `L10n` (`progress.radarTitle`, `progress.radarEmpty` already exist). Radar axis labels mirror; numerals stay Western. **Dark is the reference; Light is a required later workstream and is not excluded** — the archived page title is not approval to drop it, and `SHARED-D1` stays open.

## 9. Accessibility

The radar must expose its values textually, not by geometry alone. Stat tiles announce label + value + unit. Badges announce earned/locked + the unlock condition. The heatmap must not rely on colour alone. ≥ 44 pt on every action.

## 10. Tests

Reuse the six suites in §5. Add: subject-details projection, radar ordering (weakest-first end to end), achievements evaluation (**only after J-7**), export document generation (**only after J-8**).

## 11. Cross-feature dependencies

**F06** supplies completed sessions (`activityDays`, `subjectProgress`) · **F05** supplies `topicMastery` for the radar · **F04/F17** supply card statistics · **F15** may consume companion activity · **M5's interface I-3** asks whether F07 is the single streak authority.

## 12. Work register — 7 items, full descriptions

### F07-N1 — B05 student home
- **Provenance:** **NEWLY IDENTIFIED** — merged #133, never held a task ID. · **Status:** **IMPLEMENTED — VERIFICATION REQUIRED**
- **Owner:** M3. **Objective:** the designed student home replaces the placeholder.
- **Approved requirements:** PR #133; `docs/03` B05 (greeting, streak, today's plan, due-cards badge, quick actions, tab bar).
- **Existing implementation:** `Features/Home/SignedInHomeView.swift`; `StudentHomeViewModel`.
- **Remaining work:** none. Verification only.
- **Figma:** `DARK_15_Home_Dashboard_Student_Saleh_202300540` `85:236`.
- **Source / tests:** the two files + `StudyForgeTests/StudentHomeViewModelTests.swift` (7 cases).
- **Dependencies:** none. **Acceptance:** no fabricated value; `dueCards` stays `nil` when the read throws.
- **Pass:** stores populated → greeting, streak, plan, badge. **Fail:** a `0` shown where a read failed.
- **Verification:** CI green on merge; **runtime NOT RUN**. **PRs:** #133, merged `afd293f`. **Unresolved:** none.
- **DoD:** a runtime pass recorded before calling it verified.

### F07-N2 — Progress dashboard (G10)
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **IMPLEMENTED — VERIFICATION REQUIRED**
- **Owner:** M3. **Objective:** mastery ring, streak, hours, weekly chart, subjects in progress, goal bar.
- **Approved requirements:** `docs/03` G10 (P0).
- **Existing implementation:** `ProgressDashboardView.swift`, `ProgressDashboardViewModel.swift` (116 L), `ProgressCalculator.snapshot`.
- **Remaining work:** none in code — **but the three screens it should link to do not exist.**
- **Figma:** `DARK_69_Progress_Dashboard_Tasbeeh_202305409` `85:2237` — 3 reactions, all to the radar.
- **Source / tests:** the two files + `ProgressDashboardViewModelTests`.
- **Dependencies:** none. **Acceptance:** every figure traces to `ProgressSnapshot`.
- **Pass:** 2 completed sessions → matching minutes and streak. **Fail:** a fabricated or stale figure.
- **Verification:** CI green; **runtime NOT RUN**. **PRs:** none specific. **Unresolved:** J-9.
- **DoD:** runtime pass.

### F07-N3 — Subject Details (G10a)
- **Provenance:** **NEWLY IDENTIFIED** — the frame exists, no task ever held it. · **Status:** **PARTIAL — UI READY / FUNCTION BLOCKED**
- **Owner:** M3. **Objective:** per-subject mastery, topic count and topic-mastery bars.
- **Approved requirements:** the frame's own content — three stat tiles (`72 % Mastery`, `5 Topics`, `— Not tracked`), `Topic mastery` with per-topic bars (`50 %`, `67 %`, `—`), and a **`Weakness radar card`** entry point (`1142:84`).
- **Existing implementation:** `subjectProgress(plan:)` and `topicMastery(_:)` supply everything the layout needs.
- **Remaining work:** **a. layout — independently actionable. b. behaviour — blocked on J-5** (which subject set) and **J-6** (does the radar card pre-scope?).
- **Figma:** `DARK_69a_Progress_SubjectDetails_Tasbeeh_202305409` `1142:2`. Back drawn (`1142:89/91/93`), **0 reactions**; `Radar chevron` `1142:87` is **`hidden="true"`**.
- **Source / tests:** new `Features/Progress/SubjectDetailView.swift`; new `SubjectDetailViewModelTests.swift`.
- **Dependencies:** **J-5**, **J-6**.
- **Acceptance:** `— / Not tracked` for an untracked subject (**never `0 %`**); back ≥ 44 pt with a label.
- **Pass:** 2 completed of 4 sessions → 50 %. **Fail:** an untracked subject shows 0 %; the radar card does nothing.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** none. **Unresolved:** J-5, J-6.
- **DoD:** the shell may merge; **the screen is not done until J-5/J-6 are answered.**

### F07-N4 — Weakness Radar / Topic Mastery (G11)
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **PARTIAL — UI READY / FUNCTION BLOCKED**
- **Owner:** M3. **Objective:** a radial topic-mastery chart plus weakest-topic cards with **Make quiz** and **Add to plan**.
- **Approved requirements:** `docs/03` G11 (P0): *"Radar chart of topic mastery, weakest-topics cards with Make quiz / Add to plan actions."*
- **Existing implementation:** `ProgressCalculator.topicMastery(_:)` returns **weakest-first** — the exact input. `ProgressSnapshot.TopicScore`.
- **Remaining work:** **a. layout + ordering — independently actionable. b. the two actions — blocked on J-6.**
- **Figma:** `DARK_70_Progress_WeaknessRadar_Tasbeeh_202305409` `85:2291` — the best-wired M3 frame: `Quiz` → `DARK_52_Quiz_Generate_Config` (`85:1787`, M2's) ×2, `+Plan` → `DARK_60` (`85:1984`, F06) ×2, with explicit `Hit area` overlays `1170:20/22/24`. `Back` `922:168` + `Back hit area` `922:167` **carry no reaction**; `Radar chevron` `1142:87` **hidden**.
- **Source / tests:** new `Features/Progress/WeaknessRadarView.swift`; `WeaknessRadarViewModelTests.swift`.
- **Dependencies:** **J-6** for the two actions; F05 and F06 for the destinations.
- **Acceptance:** no quiz attempts ⇒ **empty state, not a zeroed radar**; ordering weakest-first; both actions reachable and ≥ 44 pt.
- **Pass:** 3 topics at 20/50/67 % → ordered 20, 50, 67; Quiz opens F05 config. **Fail:** a zeroed radar with no data; a `+Plan` that opens a blank wizard where J-6 requires pre-scoping.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** none. **Unresolved:** J-6.
- **DoD:** shell may merge; **the actions wait on J-6.**

### F07-N5 — Achievements (G12)
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **PARTIAL — UI READY / FUNCTION BLOCKED**
- **Owner:** M3. **Objective:** badge grid (earned colour, locked dimmed with unlock hint), streak heatmap, next-milestone card.
- **Approved requirements:** `docs/03` G12 (P1) — **and no achievement rule exists in any document, code path or test.**
- **Existing implementation:** `streak` and `activityDays`; `StudyNotification` already has an `.achievement` kind. The frame shows `12 Streak`, `3 Shown`, `— History`, `Daily streak` (Earned), `Plan starter` (Locked), `100 cards reviewed` (Sample).
- **Remaining work:** **a. layout — independently actionable. b. "earned" evaluation — blocked on J-7: there is no rule to implement.**
- **Figma:** `DARK_71_Progress_Achievements_Tasbeeh_202305409` `1152:2` — **0 reactions**; contains an unexplained artefact `F1 · Progress Label Hit Area · L1 Test` (`1381:2`, 66 × 44).
- **Source / tests:** new `Features/Progress/AchievementsView.swift`; `AchievementsViewModelTests.swift`.
- **Dependencies:** **J-7.**
- **Acceptance:** a locked badge states its unlock condition; **no badge is shown as earned without a rule behind it**.
- **Pass:** with no activity, all badges locked with reasons. **Fail:** a badge shown earned with no matching rule.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** none. **Unresolved:** **J-7 is the whole item.**
- **DoD:** the shell may merge; **earned/locked semantics wait on J-7.**

### F07-N6 — Export Report (G13)
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **BLOCKED — DECISION**
- **Owner:** M3. **Objective:** date range, include toggles, **Share as PDF**, success toast.
- **Approved requirements:** `docs/03` G13 (P1) — but **no export technology is approved**.
- **Existing implementation:** none. `72a` labels its own third range *"Prototype only"*.
- **Remaining work:** the whole feature, once J-8 names the renderer.
- **Figma:** `DARK_72_Progress_ExportReport_Tasbeeh_202305409` `1159:2` (**0 reactions**; ranges `This week / This month / Custom`) and `DARK_72a_…_PrototypeOnly` `1159:96`. **Layout defect recorded:** the `B2 / Floating Bottom Nav` instance at `y=742, h=82` **overlaps `action Cancel`** (`1159:94`, `y=706, h=54`).
- **Source / tests:** new `Features/Progress/ExportReportView.swift`; `ExportReportTests.swift`.
- **Dependencies:** **J-8.**
- **Acceptance:** the export contains only real data; the chosen range is honoured; Cancel is not covered by the tab bar.
- **Pass:** week range → a document with that week's figures. **Fail:** fabricated or out-of-range data; an unreachable Cancel.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** none. **Unresolved:** **J-8** (PDFKit / ImageRenderer / text).
- **DoD:** J-8 recorded first; then the feature and its test.

### F07-N7 — Aggregation and streak authority
- **Provenance:** **NEWLY IDENTIFIED.** · **Status:** **BLOCKED — DECISION**
- **Owner:** M3 (candidate); M1/M5 may object. **Objective:** settle whether F07 is the single authoritative streak and whether a server roll-up is required.
- **Approved requirements:** `docs/02` F07 steps 1–2 describe a **nightly aggregation job**; **no such job exists** and `ProgressCalculator` derives everything on device.
- **Existing implementation:** on-device derivation only.
- **Remaining work:** the decision, then either a documented on-device-only position or a server job.
- **Figma:** none. **Source / tests:** `Core/Progress/*`; `ProgressCalculatorTests`.
- **Dependencies:** **J-9**; M5's interface **I-3**.
- **Acceptance:** one documented authority; no second streak computed anywhere.
- **Pass / Fail:** pass = a recorded decision naming the authority. Fail = F17 and F07 compute different streaks.
- **Implementation:** NOT STARTED. **Verification:** NOT RUN. **PRs:** none. **Unresolved:** **J-9.**
- **DoD:** the decision is recorded before either consumer is built.

---

**F07 register total: 7 items** — **0 historical IDs**; all seven are newly identified requirements. **Five decision gates:** J-5, J-6, J-7, J-8, J-9.

## 13. Pending owner decisions

| # | Question | Owner |
|---|---|---|
| **J-5** | G10a subject source: plan subjects or the course catalogue? | Saleh |
| **J-6** | Do `+Plan` / the radar card pre-scope the destination, or open it plainly? | Saleh |
| **J-7** | **What is an achievement? No rule exists anywhere.** | Saleh |
| **J-8** | Export renderer and format | Saleh |
| **J-9** | Is F07 the single streak authority (M5's I-3)? Is a server roll-up required? | Saleh + M5 |

**None may be resolved by an agent.** **B05 delivered ≠ F07 complete:** one of six screens is implemented.