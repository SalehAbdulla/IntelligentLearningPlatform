# F07 — Progress Tracking & Analytics

> **Owners:** **M3 Tasbeeh** (implementation) · **M5 Fatema** (primary tester) · **M2 Mohammed** (secondary tester) — [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3, §7
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) (G10–G13, B05) · **Figma map:** [doc 17](../17-FIGMA-FEATURE-MAP.md)
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Design source:** Figma `uzTHnydXGeZSmImS5k2cLv`, page **6 · Screens (dark, default)** — read-only. **6 dark references are prepared locally** in [`docs/design/f07/`](../design/f07/) at 2× (780 × 1688) — **exported 2026, uncommitted at the time of writing**; the index is §2.1. **No archived-light reference exists for F07** — Light Mode is a **required later workstream**, not an exclusion.
> **Status:** 🟡 **Handover Prepared.** One screen implemented; three drawn but unbuilt; two blocked on product rules.
>
> **Provenance warning.** **F07 has no historical formal task IDs** — none exist in the repository, the issues or any PR title. Every ID below (`F07-N1`…`F07-N7`) is a **newly proposed identifier for a newly identified requirement**, not a recovered historical one.
>
> **GitHub Projects reconciliation: PENDING** — the `read:project` scope was not obtained, so no Project task has been read. Written from the repository register per the approved fallback.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §14.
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

### 2.1 Exported design references — 7 dark PNGs in [`docs/design/f07/`](../design/f07/)

**7 dark PNGs**, of which **6 are F07-authored** (`Tasbeeh_202305409`) and one is `B05`, the **M1-authored** student
home shared with F01 (`85:236`, indexed under F07 by the manifest). There is **no archived-light reference for F07**.
The manifest indexes **7 references** = 5 canonical + 1 variant + 1 supplementary.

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

**Implemented: 1 of 6 screens — but read that sentence carefully, it understates the dashboard.** `G10` is
**built and includes the radar** (`ProgressDashboardView` §"Topics (the radar)"), the weakness cards, the goal bar,
the weekly bars and the subject list; `G10a`, `G12` and `G13` have **no view**. *(Corrected 2026-11-30: this line
previously said "no radar"; the radar is a section of `G10`, not a separate screen — see §15.)*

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

### 6.1 Decision Package 02 — the single shared student progress contract

> **Approval status.** **PRELIMINARILY APPROVED by Tasbeeh.** Not team-approved, **not implemented**, **not
> tested**. It **adds** to §6 above and changes no existing rule. Mastery formulas and thresholds are
> **not** redefined here — §5 records the maths that already exists, and **that maths must be verified
> before anything is changed**.
>
> **Status column.** `DIRECTION` = preliminary planning direction · `PENDING VALUE` = direction agreed,
> number is not, so **no threshold may be invented**.

| ID | Rule | Status |
|---|---|---|
| **P02-B1** | **One shared student progress contract.** Every surface reads the same contract; no feature computes its own mastery or its own streak. | DIRECTION |
| **P02-B2** | **Preserve** `ProgressCalculator`, `ProgressSnapshot`, `CohortSnapshot`, the exporter and their tests. Extend them; replace none. **Verify the existing formulas and thresholds first** — a change is proposed only after that verification is written down. | DIRECTION |
| **P02-B3** | **"No assessment" is not "zero mastery".** An empty state is its own value, rendered *not yet measured*, never 0 %. | DIRECTION |
| **P02-B4** | **Never infer weakness from absent evidence.** A missing attempt is not a weak topic; only recorded evidence may lower mastery. | DIRECTION |
| **P02-B5** | **Student-linked subjects** list with **independent filters** for *planning*, *tracking* and *assessment* state — the three are not one status. | DIRECTION |
| **P02-B6** | **F05 evaluates** (quiz scoring); **F06 plans** (scheduling). Progress **aggregates and presents** — it never re-scores an answer or re-plans a session. | DIRECTION |
| **P02-B7** | **Achievements are evidence-based**: an award requires the recorded evidence named in its definition. | DIRECTION |
| **P02-B8** | **Historical achievements are preserved** and a **duplicate award is impossible** — awarding is idempotent per user per achievement. | DIRECTION |
| **P02-B9** | Proposed achievement **thresholds are unverified** and must not ship as requirement values. | PENDING VALUE |
| **P02-B10** | **One shared global streak contract**, distinct from **F17's recall streak**. Two counters, two meanings, never merged. | DIRECTION |
| **P02-B11** | **Not study activity:** login, opening the app, a **skipped** session, duplicate events, and **AI generation alone**. None may create study minutes or advance a streak. | DIRECTION |
| **P02-B12** | **Local-first student metrics**; any aggregation beyond the device is **authorized derived aggregation** only, with its scope stated. | DIRECTION |
| **P02-B13** | **Report export** = customizable **PDF preview** + **native sharing**, with a stated privacy position and a **temporary-file lifecycle** (created, shared, removed — never left in a shareable temp path). | DIRECTION |
| **P02-B14** | **Preserve** historical progress, session history, assessment evidence and contribution records. A correction appends; it never rewrites the past. | DIRECTION |

#### 6.2 Edge cases

| Case | Required behaviour |
|---|---|
| No attempts at all | dashboard shows *not yet measured*; no 0 % mastery, no weakest-topic callout |
| Evidence exists for one subject only | other subjects show their own empty state; no ranking against them |
| A session is **skipped** | adds no minutes, neither breaks nor extends the streak, not counted as a missed period |
| Duplicate activity event delivered twice | counted once (idempotent event identity) |
| Achievement already earned, evidence reappears | no second award, no duplicate badge, no duplicate history row |
| Streak crosses a timezone boundary / DST | **policy pending** — must be decided, not guessed (§6.4) |
| Report exported over an empty range | preview states the emptiness; no empty PDF is presented as a report |
| User deletes an account or subject | **policy pending** — archive/delete semantics unresolved (§6.4) |

#### 6.3 Acceptance criteria — pass / fail

| # | **Pass** | **Fail** |
|---|---|---|
| B1 | A brand-new student sees *not yet measured* everywhere | A new student is shown 0 % mastery or a "weakest subject" |
| B2 | Two features display the same mastery number for the same topic | They disagree because each computed its own |
| B3 | A correct attempt raises mastery through the **existing** calculator | A new formula appears without verification |
| B4 | A quiz score change never re-plans a study session | Progress edited a plan |
| B5 | Completing a session adds minutes; skipping adds none | Skipping adds minutes or advances the streak |
| B6 | Re-running achievement evaluation awards nothing twice | The same achievement appears twice |
| B7 | Study streak and recall streak can differ, and both are explained | One number is presented for both |
| B8 | PDF preview is customizable, sharing is native, temp file is gone afterwards | The report is left in a public temp path |
| B9 | A correction appends and the prior value stays auditable | History is overwritten |

#### 6.4 Still pending — no value or policy may be assumed

| Pending | Affects |
|---|---|
| **Timezone / day boundary** for streaks and daily totals | P02-B10, P02-B11 |
| **Archive** semantics (subject / plan / achievement) | P02-B14 |
| **Deletion** semantics (what may be deleted, and what survives) | P02-B14 |
| **Correction** semantics (re-score, retro-edit, invalidate) | P02-B2, P02-B14 |
| **Synchronization** policy (local-first → derived aggregation) | P02-B12 |
| **Aggregation** policy (what is computed where, on what schedule) | P02-B12 |
| Achievement **thresholds** | P02-B9 |

**Existing implementation to reuse:** §5 records that the maths already exists
(`ProgressCalculator`, `ProgressSnapshot`, `CohortSnapshot`, exporter, tests). **Read it before writing a
line** — the task here is to expose and verify that maths, not to write a second one.

**Cross-feature contracts touched:** `docs/21` **C-05** (F05 → F07 mastery), **C-06** (F06 → F07 minutes and
the global streak), **C-04** (the F17 recall streak is deliberately a *different* counter).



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

## 14. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F07`. Specifications: `docs/design/specifications/f07/`.

### 14.1 Verified references (7)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| G10 | `85:2237` | `DARK_69_Progress_Dashboard_Tasbeeh_202305409` | `G10-progress-dashboard-dark-85-2237.png` | `589143b63b0b` | `DARK-69-Progress-Dashboard-Tasbeeh-202305409__85-2237.json` | canonical | unchanged | — |
| G11 | `85:2291` | `DARK_70_Progress_WeaknessRadar_Tasbeeh_202305409` | `G11-weakness-radar-dark-85-2291.png` | `5224f6814dbb` | `DARK-70-Progress-WeaknessRadar-Tasbeeh-202305409__85-2291.json` | canonical | unchanged | — |
| B05 | `85:236` | `DARK_15_Home_Dashboard_Student_Saleh_202300540` | `B05-home-dashboard-student-dark-85-236.png` | `7d282558820b` | `DARK-15-Home-Dashboard-Student-Saleh-202300540__85-236.json` | canonical | **new** | — |
| G10a | `1142:2` | `DARK_69a_Progress_SubjectDetails_Tasbeeh_202305409` | `G10a-subject-details-dark-1142-2.png` | `7928ed60c99c` | `DARK-69a-Progress-SubjectDetails-Tasbeeh-202305409__1142-2.json` | variant | unchanged | — |
| G12 | `1152:2` | `DARK_71_Progress_Achievements_Tasbeeh_202305409` | `G12-achievements-dark-1152-2.png` | `4445b0823dbd` | `DARK-71-Progress-Achievements-Tasbeeh-202305409__1152-2.json` | canonical | unchanged | — |
| G13 | `1159:2` | `DARK_72_Progress_ExportReport_Tasbeeh_202305409` | `G13-export-report-dark-1159-2.png` | `339e4e2db7fc` | `DARK-72-Progress-ExportReport-Tasbeeh-202305409__1159-2.json` | canonical | unchanged | — |
| G13s | `1159:96` | `DARK_72a_Progress_ExportReport_PrototypeOnly_Tasbeeh_202305409` | `G13s-export-report-prototype-only-dark-1159-96.png` | `d2d76286e452` | `DARK-72a-Progress-ExportReport-PrototypeOnly-Tasbeeh-202305409__1159-96.json` | supplementary | unchanged | — |

All 7 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 14.2 What changed against the previous design

One reference is new: `B05` (`DARK_15_Home_Dashboard_Student`) — the student home F01's B04 has been waiting for. The other 6 progress frames are unchanged.

Newly published here: `B05` (85:236).

### 14.3 Task continuation (no new task ids)

The task ids already used in this handover are **unchanged** — 7 found: `F07-N1`, `F07-N2`, `F07-N3`, `F07-N4`, `F07-N5`, `F07-N6`, `F07-N7`. This sync adds **no** new id, subtask or part.

Where §14.5 adds a state, extend **the task that already owns that screen** rather than opening a new
one: the screen listed in the group label is the anchor, and the existing task for that screen keeps its id, its
acceptance line and its commit scope.

### 14.4 Implementation guidance (SwiftUI)

- B05 is F07's screen: build it in `Features/Home/SignedInHomeView.swift`; F01's `T-F01-B4` then unblocks. Keep the "no plan ⇒ no card" rule — never render 0 for a failed read.
- **Preserve:** The progress dashboard, radar, achievements and export screens (G10–G13).
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 14.5 States, navigation and validation

- **B05 · student home** — Greeting header, streak flame + count, "today's plan" card, due-cards badge, quick-action tiles and the 5-tab bar.

### 14.6 Acceptance scenarios for the newly published frames

| # | Pass | Fail |
|---|---|---|
| 1 | A signed-in student lands on B05; the plan card shows today's sessions or an empty state, and the due-cards badge matches the queue. | The card shows 0 when the read failed, or a tab leads to a blank screen. |


### 14.7 Unresolved and flagged

- F01 depends on this screen (task `T-F01-B4`).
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
4. **Existing implementation and history.** **3 files indexed** · **0** self-declared `TODO`/`FIXME` markers · **3 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`: a file is never classified from the absence of a marker, and `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. Three indexed rows is a **narrow index**, not a small feature: `Features/Progress` holds 3 files, `Core/Progress` 2, and six related suites exist. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 7 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 7 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `B05` | `85:236` | canonical / unclassified | PENDING_REVIEW | `B05-home-dashboard-student-dark-85-236.png` | `DARK-15-Home-Dashboard-Student-Saleh-202300540__85-236.json` |
| `G10` | `85:2237` | canonical / unclassified | APPROVED_REFERENCE | `G10-progress-dashboard-dark-85-2237.png` | `DARK-69-Progress-Dashboard-Tasbeeh-202305409__85-2237.json` |
| `G10a` | `1142:2` | variant / unclassified | APPROVED_REFERENCE | `G10a-subject-details-dark-1142-2.png` | `DARK-69a-Progress-SubjectDetails-Tasbeeh-202305409__1142-2.json` |
| `G11` | `85:2291` | canonical / unclassified | APPROVED_REFERENCE | `G11-weakness-radar-dark-85-2291.png` | `DARK-70-Progress-WeaknessRadar-Tasbeeh-202305409__85-2291.json` |
| `G12` | `1152:2` | canonical / unclassified | APPROVED_REFERENCE | `G12-achievements-dark-1152-2.png` | `DARK-71-Progress-Achievements-Tasbeeh-202305409__1152-2.json` |
| `G13` | `1159:2` | canonical / unclassified | APPROVED_REFERENCE | `G13-export-report-dark-1159-2.png` | `DARK-72-Progress-ExportReport-Tasbeeh-202305409__1159-2.json` |
| `G13s` | `1159:96` | supplementary / unclassified | APPROVED_REFERENCE | `G13s-export-report-prototype-only-dark-1159-96.png` | `DARK-72a-Progress-ExportReport-PrototypeOnly-Tasbeeh-202305409__1159-96.json` |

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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F07**: **7** reference entries (**5** canonical, **0** design-only), **1** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **3** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

## 15. Implementation register — requirement-level audit (2026-11-30)

**Unit = one `F07-N*` item from §12.** Note on provenance: F07 has **no historical task ids** — every `F07-N*` is a
**proposed identifier for a newly identified requirement**, not a recovered one (§12 warning, preserved).
**Runtime `NOT RUN` everywhere.**

### `F07-N1` B05 student home · **IMPLEMENTED-UNVERIFIED**
`Features/Home/SignedInHomeView.swift` (merged #133) + `StudentHomeViewModel.swift` (4 funcs); `StudentHomeViewModelTests`.
**Rule:** the home shows a *plan-derived* "today" card and hides the value on a read failure — **never 0** (§7 row B05).
Verify the hide-not-zero behaviour in the view model before touching the view.

### `F07-N2` G10 progress dashboard · **IMPLEMENTED-UNVERIFIED — broader than previously recorded**
- **Code:** `ProgressDashboardView.swift` (10 funcs) renders, in this order: stat row (`stat(value:label:caption:)`),
  weekly bars, subjects list (`subjects(_:)`, `:269`), goal bar, **topic radar** (`:182–193`) and weakness cards.
  `ProgressDashboardViewModel.swift:21` holds `LoadState<ProgressSnapshot>`, `:50` `showsEmpty` from
  `state.value?.hasData == false`.
- **Therefore:** the dashboard, the radar **and** the weakness list are one built screen. "1 of 6 screens" is a
  *screen-count*, not a measure of breadth.
- **Empty state:** `showsEmpty` + `emptyTitle`/`emptyBody` exist → the "not yet measured" state has a code path.
  **Verify** it renders for a brand-new student rather than a zeroed ring (`P02-B3`).
- **Acceptance (B1):** a new student sees *not yet measured* everywhere. **Fail:** 0 % mastery or a "weakest subject".

### `F07-N3` G10a Subject Details · **MISSING (input exists)**
`ProgressCalculator.subjectProgress(_ plan:)` (`:278–283`) already returns per-subject completed/total — the screen's
entire input. **No `SubjectDetailView` exists.** **Rule:** an untracked subject renders `— / Not tracked`, **never 0 %**
(the `G10a 1142:2` PNG is the evidence for that rule). **Blocked by nothing**; `J-5` decides the subject source.

### `F07-N4` G11 Weakness Radar / Topic Mastery · **IMPLEMENTED-UNVERIFIED (inside G10)**
- `ProgressCalculator.topicMastery(_:)` (`:199–226`) → weakest-first, **skips unanswered questions** (`:211`), so an
  unassessed topic yields **no row** — the `P02-B4` anti-rule in code.
- The radar draws from that list with a documented fallback: *"a radar needs at least three axes to be a shape, so below
  that the list alone is"* (`ProgressDashboardView:191–193`). That fallback is the empty/insufficient state.
- **`J-6`** (whether the radar's `+Plan` action pre-scopes a subject) is **open** — the radar is built; the *action's*
  behaviour is not decided. Do not pre-scope on a guess.
- **Acceptance:** with no attempts, radar empty + list fallback, no ranking. **Fail:** a zeroed radar is drawn.

### `F07-N5` G12 Achievements · **MISSING · BLOCKED-DECISION (`J-7`)**
No view, no model, **no rule anywhere for what "earned" means** (§6). `P02-B7`/`B8` require evidence-based, idempotent
awarding; `P02-B9` forbids shipping a threshold that is not verified. **Nothing may be implemented** before `J-7`;
the frame `G12 1152:2` exists but approval is `PENDING_REVIEW`.

### `F07-N6` G13 Export Report · **MISSING · BLOCKED-DECISION (`J-8`)**
No exporter for progress (the F11 `GradebookExporter` is a different feature). `P02-B13` sets the shape — customisable
**PDF preview** + **native sharing** + a **temporary-file lifecycle** (created, shared, removed). **Blocked by `J-8`**
(format) and by the privacy statement the export must carry.

### `F07-N7` Aggregation and streak authority · **PARTIAL**
- **Implemented:** `ProgressCalculator.streak(days:calendar:now:)` (`:129–150`) is **yesterday-tolerant by design**;
  `currentWeek`, `minutesInCurrentWeek`, `masteryPercent` (small-sample guard, `:255`), `cardStatistics`, `quizStatistics`.
- **Tests present:** `ProgressCalculatorTests`, `ProgressSnapshotTests`, `ProgressDashboardViewModelTests`,
  `StudentHomeViewModelTests`, `CohortSnapshotTests`, `WeekHoursReadoutTests` — reuse, never duplicate.
- **Open:** the **timezone / day-boundary** policy (`P02-B10`, `J-9`) is not decided; the code takes a `Calendar` as a
  parameter, so the decision can be applied without restructuring. The **global streak ≠ F17's recall streak** rule
  (`P02-B10`, C-04/C-06) must stay visible in any new surface.

**Rules that bind all seven units:** `FC-06` (F07 is the progress authority), `FC-09` (no double counting), `TRACE-10`
(a frame is not a run), `TASK-16` (a pending decision blocks only its own part — `J-7` blocks G12 only, `J-8` G13 only).

**Not inspected:** `ProgressSnapshot.swift` body, `CohortSnapshot.swift`, `StudentHomeViewModel` body — `NOT ANALYSED`.

**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F07's indexed files, and that is **not** evidence of completeness — F07's status comes from the §12 register and the six existing suites. Owner and pending decisions are in the readiness document §1 and §4.
