# 17, Figma → feature map (verified frame IDs)

> **What this is, and what it is not.** It is the **navigation map** between a feature, its screen
> specifications, its Figma frames and its design references. `docs/03` carries the *screen
> specifications* (154 rows), `docs/02` carries *ownership and requirements*, and each feature
> handover carries the *implementation* detail. This file indexes them and records **IDs that were
> actually read**, or that are carried by the verified design-reference filenames exported from those
> frames. No ID here was inferred from a screen number.
>
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · **Dark page:** `83:2` *"6 · Screens (dark, default)"* ·
> **Light page:** `1:4` *"3 · Light screens (archived, out of scope)"* ·
> **Wireframes:** page `5 · Low-Fi Wireframes`.
> **Last reconciled:** 26 Nov 2026 against the **published** M1 and M5 packages
> (`feat/ios-native-polish` @ `eb94ad2b`). **No new Figma read was performed for this pass.**

## 1. Reading rules

1. **Dark is the current reference.** The Light page is titled *archived, out of scope* by the team
   and is supplementary only — never assumed approved, and never described as parity (`SHARED-D1`).
2. A frame is listed with an ID **only if its ID was read from the file** or is carried by a verified
   design-reference filename exported from it (§6). Anything else is **unverified** — do not quote it.
3. Frame suffixes (`_Saleh_`, `_Mohammed_`, `_Shahad_`, `_Tasbeeh_`, `_Fatema_`) record **who drew
   the frame**, not who owns the feature — see [doc 02 §2](02-FEATURE-LIST-OWNERSHIP.md).
4. **Four classes stay apart** (§5): canonical screens · supplementary screens · variants & shared
   frames · unverified candidates. **Only the first counts as a screen specification.**
5. Repository-wide edit access (M1, M3) is a **permission**, not feature ownership, and not evidence
   of authorship of any frame, screen or feature.

## 2. Where everything lives (GitHub is the shared reference)

| I need… | Document |
|---|---|
| Screen specifications — **154 rows, the inventory of record** | [docs/03-SCREEN-INVENTORY.md](03-SCREEN-INVENTORY.md) |
| Requirements, ownership, testers | [docs/02-FEATURE-LIST-OWNERSHIP.md](02-FEATURE-LIST-OWNERSHIP.md) |
| Feature handover index | [docs/handover/README.md](handover/README.md) |
| MVVM / architecture standard | [docs/19-FEATURE-MVVM-HANDOVER.md](19-FEATURE-MVVM-HANDOVER.md) |
| Feature handovers | [F01](handover/F01-AUTHENTICATION.md) · [F02](handover/F02-LIBRARY.md) · [F03](handover/F03-SUMMARIES.md) · [F04](handover/F04-FLASHCARDS.md) · [F05](handover/F05-QUIZZES.md) · [F08](handover/F08-FOLDERS.md) · [F09](handover/F09-GROUPS.md) · [F10](handover/F10-BOOKMARKS.md) · [F11](handover/F11-TUTOR.md) · [F12](handover/F12-ADMIN.md) · [F14](handover/F14-NOTIFICATIONS-SETTINGS.md) · [F15](handover/F15-AI-COMPANION.md) · [F16](handover/F16-MODERATION.md) · [F17](handover/F17-RECALL.md) |
| Member handovers | [M1](handover/members/M1-SALEH.md) · [M2](handover/members/M2-MOHAMMED.md) · [**M3**](handover/members/M3-TASBEEH.md) · [M4](handover/members/M4-SHAHAD.md) · [M5](handover/members/M5-FATEMA.md) |
| Consolidated reports | [M1 report](handover/members/M1/StudyForge-M1-Saleh-Complete-Implementation-Report.md) · [**M3 report**](handover/members/M3/StudyForge-M3-Tasbeeh-Complete-Implementation-Report.md) · [M5 report](handover/members/M5/StudyForge-M5-Fatema-Complete-Implementation-Report.md) |
| Design references | `docs/design/f01/` … `docs/design/f17/` — per-feature counts in §5 |

## 3. Ownership and tester matrix (source: doc 02 §2.3 and §7)

| Feature | Name | Implementation owner | Assigned tester | Group | Handover |
|---|---|---|---|---|---|
| **F01** | Authentication & Role-Based Onboarding | **M1** Saleh | **M3** | M-A | [F01](handover/F01-AUTHENTICATION.md) |
| **F02** | Material Upload & Course Library | **M1** Saleh | **M3** | M-A | [F02](handover/F02-LIBRARY.md) |
| F03 | AI Summary & Notes Generation | M2 Mohammed | **M4** | M-B | [F03](handover/F03-SUMMARIES.md) |
| **F04** | Flashcards & Spaced Repetition | **M2** Mohammed | M4 | M-B | [F04](handover/F04-FLASHCARDS.md) |
| **F05** | Quiz Generation & Analytics | **M5** Fatema | M1 | M-H | [F05](handover/F05-QUIZZES.md) |
| F06 | Study Plan & Adaptive Re-planning | M3 Tasbeeh | M5 | M-D | [F06](handover/F06-STUDY-PLANNER.md) |
| F07 | Progress Tracking | M3 Tasbeeh | M5 | M-D | [F07](handover/F07-PROGRESS.md) |
| F08 | Shared Study Folders | M4 Shahad | M1 | M-F | [F08](handover/F08-FOLDERS.md) |
| F09 | Group Revision Spaces | M4 Shahad | M1 | M-F | [F09](handover/F09-GROUPS.md) |
| F10 | Resource Bookmarking | M4 Shahad | M2 | M-G | [F10](handover/F10-BOOKMARKS.md) |
| **F11** | Tutor Content Studio | **M2** Mohammed | **M3** | M-C | [F11](handover/F11-TUTOR.md) |
| **F12** | Admin Content Management | **M5** Fatema | M2 | M-I | [F12](handover/F12-ADMIN.md) |
| F13 | Subscription & Payments (Tap) | M3 Tasbeeh | M5 | M-E | [F13](handover/F13-PAYMENTS.md) |
| F14 | Notifications & Reminders | **M1** Saleh | **M3** | M-A | [F14](handover/F14-NOTIFICATIONS-SETTINGS.md) |
| F15 | AI Study Companion *(advanced)* | **M2 + M3** | M4 | M-J | [F15](handover/F15-AI-COMPANION.md) |
| **F16** | Admin-Moderated Group Chat | **M5** Fatema | M2 | M-I | [F16](handover/F16-MODERATION.md) |
| **F17** | Active Recall Space | **M5** Fatema | **M1** | M-H | [F17](handover/F17-RECALL.md) |

> **Realigned 1 Dec 2026 to [doc 02 §2.3 and §7](../02-FEATURE-LIST-OWNERSHIP.md).** Four owner cells changed
> (**F02 → M1, F04 → M2, F05 → M5, F11 → M2**) and three tester cells (**F02 → M3, F03 → M4, F17 → M1**).
> A **Group** column was added because eight of the ten group labels were reused with different membership.
>
> **Two corrections made in the same pass, both pre-existing defects:** (1) F06, F07 and F13 were marked
> *"⬜ no handover"* although `handover/F06-STUDY-PLANNER.md`, `F07-PROGRESS.md` and `F13-PAYMENTS.md` all exist —
> they are now linked; (2) the previous note claiming *"no conflict found"* was inaccurate on that point and has
> been removed rather than repeated.

**Three distinctions this table does not merge:** *implementation owner* (above) · *frame author* (the filename
suffix — a historical fact, never reassigned) · *historical Git contributor* (see
[doc 25](../25-OWNERSHIP-TRANSITION-2026-12-01.md) §4).

## 4. Per-feature map

**Reference counts are the files that actually exist in `docs/design/<f>/` (measured, not estimated).**
They can exceed the screen count because variants and shared frames are exported as separate files —
see §5. Screen-ID ranges are the ones the handovers use; the **authoritative inventory remains doc
03's 154 rows** and is not re-summed here.

| Feature | Canonical screen IDs | Screens | Dark refs | Light refs | Design dir |
|---|---|---|---|---|---|
| **F01** | `A01`–`A10`, `B01`–`B04`, **`M14`** | **15** | **15** | 15 | [`design/f01/`](design/f01/) |
| F02 | `C01`–`C11` | 11 | 11 | 10 | [`design/f02/`](design/f02/) |
| F03 | `D01`–`D07` | 7 | 7 | 5 | [`design/f03/`](design/f03/) |
| **F04** | `E01`–`E09` | **9** | **9** | 9 | [`design/f04/`](design/f04/) |
| F05 | `E01`–`E09` + `E08b` | 10 | 10 | 8 | [`design/f05/`](design/f05/) |
| F06 | `G01`–`G09` | **9** | **20** | 0 | [`design/f06/`](design/f06/) |
| F07 | `G10`–`G13` + `G10a`, `B05` | **6** | **6** | 0 | [`design/f07/`](design/f07/) |
| F08 | `I01`–`I07` + `I07b` | 7 | 8 | 6 | [`design/f08/`](design/f08/) |
| F09 | `I08`–`I14` + `I10b` | 8 | 10 | 7 | [`design/f09/`](design/f09/) |
| F10 | `I15`–`I18` + `M05` | 5 | 9 | 4 | [`design/f10/`](design/f10/) |
| F11 | `J01`–`J10` + `J07b` | **11** | **11** | 11 | [`design/f11/`](design/f11/) |
| **F12** | `K01`–`K09` | **9** | **9** | 5 | [`design/f12/`](design/f12/) |
| F13 | `L01`–`L10` | **9 built · `L10` frameless** | **22** | 0 | [`design/f13/`](design/f13/) |
| F14 | `B08`–`B13` + `M01`, `M02`, `M06` located; `M03`, `M04` **required, frames unlocated** | **9** located · **7** doc-03-tagged | **9** | 4 | [`design/f14/`](design/f14/) |
| F15 | `H01`–`H08` | 8 | 8 | 4 | [`design/f15/`](design/f15/) |
| **F16** | `N01`–`N06` | **6** | **9** (6 + 3 supp) | 6 | [`design/f16/`](design/f16/) |
| **F17** | `O01`–`O07` | **7** | **7** | 7 | [`design/f17/`](design/f17/) |

**Design-reference totals:** **281 files across 17 directories** — **180 dark** (including the 3 F16
supplementary and the 6 exploratory F06 states) and **101 archived light**. **F06, F07 and F13 are now
exported** — 20, 6 and 22 dark PNGs respectively, indexed in §6a and in each feature handover. **None
of the three has an archived-light reference**, which is what keeps their `Light refs` column at `0`.

> **What these columns measure.** `Dark refs` and `Light refs` are **file counts in
> `docs/design/<feature>/`**, exactly as the preamble above states. They say nothing about whether a
> frame exists in the Figma file — §6a records the frames themselves, and a frame can exist without
> being exported. **Before the 2026 export pass, F06/F07/F13 correctly read `0 / 0`** because no file
> existed; that was accurate for exports and handovers, and was **not** a claim about the canvas.

## 5. Classification — canonical · supplementary · variant/shared · candidate

| Class | Members | Counted as screens? |
|---|---|---|
| **Canonical** | the 14 features' screen sets in §4 | **Yes** — doc 03 is the inventory of record |
| **Supplementary** | **F16:** `N01b` `2306:11` (moderator info) · `N181` `950:184` (report) · `N182` `950:220` (message actions) | **No** — approved design/evidence, never additional N-screens |
| **Variants** | `J07b` (F11) · `E08b` (F05) · `I07b` (F08) · `I10b` + members variant + 2 board states (F09) | **No** — states of a canonical screen |
| **Shared frames** | `M14` logout confirm `85:2527` / light `1:882` · `M05` global search `85:2446` · `M01` `85:2392` · `M02` `85:2430` · `M06` `85:2484` | **Once each**, under its canonical owner |
| **Required, frame not located** | **F14** `M03` `130_Push_StudyReminder` · `M04` `131_Push_QuizDue` | **Yes** — doc 03 requires them (P1); their frames were **not located in the inspected scope**, which is not evidence that they do not exist |
| **Candidates** | §7 — real IDs from older section walks, **not** canonical | **No** |

**The M14 rule.** Logout confirmation is a **shared state screen**, counted **exactly once — under
F01**, its canonical owner per doc 03's M14 row. F14's settings section and any other feature that
reaches sign-out **cross-reference M14 without re-counting it**. The same rule governs `M05` (counted
under F10) and `M01`/`M02`/`M06` (counted under F14). M14 appears in F01's design directory as
`M14-logout-confirm_dark_85-2527.png`, which is why F01's 15 references include it.

## 6. Verified frame IDs

### F01 — Authentication & onboarding (owner M1 · tester M3)

Dark, in file order: `84:13` Splash · `84:24` Value prop · `84:42` How it works · `84:69` AI privacy ·
`85:2` Sign up · `85:27` Verify email · `85:44` Log in · `85:67` Forgot password · `85:85` Reset
confirm · `85:99` Role select *(prototype-only; the app omits it — Q13)* · `85:123` Academic ·
`85:157` Learning style · `85:185` Study goals · `85:214` Complete · **`85:2527` M14 logout confirm**.

Also verified in the same Figma section but **owned by F14**: `85:365`, `936:1158`, `936:1210`,
`936:1258`, `936:1307`, `936:1357`. Present but **not F01 canonical**: `85:236` (home dashboard —
F07/shared), `85:285` profile view, `85:339` profile edit.

**Light (archived):** `1:64` · `1:72` · `1:87` · `1:111` · `1:125` · `1:147` · `1:161` · `1:181` ·
`1:196` · `1:207` · `1:228` · `1:259` · `1:284` · `1:310` · `1:329` · `1:375` · `1:426` · `1:449` ·
M14 `1:882`.

**Components that matter to F01:** `ONB / Step` `1440:68` · `ONB / Top Bar` `1440:73` · `ONB /
Template` `1440:77` · effect style `Glass/blob` `5:14` · variable collection `1:10` (Light/Dark modes).

### F02 · F03 · F05 — Library, Summaries, Quizzes

| Feature | Verified dark IDs |
|---|---|
| **F02** (M4 · tester M2) | `85:394` C01 courses · `85:439` C02 detail · `85:471` C03 source picker · `85:490` C04 compress · `85:509` C05 OCR · `85:529` C06 success · `85:549` C07 unsupported · `85:565` C08 library · `936:1404` C09 search/filter · `85:614` C10 viewer · `85:637` C11 generate sheet |
| **F03** (M2 · tester M1) | `85:658` D01 configure · `85:690` D02 generating · `85:721` D03 result · `85:761` D04 provenance · `812:2` D05 edit/rename · `812:47` D06 save-to-folder · `85:780` D07 quota error |
| **F05** (M2 · tester M1) | `85:1744` E01 list · `85:1787` E02 config · `85:1822` E03 generating · `85:1848` E04 take · `85:1406` E05 correct · `85:1435` E06 incorrect · `85:1730` E07 submit · `85:1879` E08 scorecard · `815:2` E08b all-attempts *(variant)* · `85:1915` E09 review |

### F08 · F09 · F10 — Folders, Groups, Bookmarks

| Feature | Verified dark IDs |
|---|---|
| **F08** (M4 · tester M1) | `85:1112` I01 list · `85:1159` I02 detail · `85:1203` I03 create/edit · `85:1232` I04 invite · `85:1262` I05 invite code · `85:1285` I06 permissions · `936:1456` I07 empty · `1106:2` I07b join-by-code *(variant)* |
| **F09** (M4 · tester M1) | `85:1468` I08 list · `85:1515` I09 join-by-code · `85:1545` I10 board · `1692:135` board empty · `1692:236` board maths · `1666:207` I10b members *(variant)* · **`85:1589` I11 group chat** · `85:1633` I12 quiz lobby · `85:1663` I13 live quiz · `85:1694` I14 leaderboard |
| **F10** (M4 · tester M2) | `85:1321` I15 collections · `1863:458` I15 create · `85:1350` I16 collection detail · `1863:391` I16 bookmark · `1874:385` must-revisit · `1863:526` notes viewer · `85:1382` I17 save sheet · `936:1483` I18 empty · `85:2446` **M05 global search** *(shared, counted here)* |

**`85:1589` is F09's group chat and the back-destination of F16's N01.** It is F09-canonical; F16
references it without counting it (§5).

### F11 · F12 · F14 — Tutor, Admin, Notifications

| Feature | Verified dark IDs |
|---|---|
| **F11** (M1 · tester M3) — **11 specs** | `85:1948` J01 dashboard · `950:294` J02 course list · `85:2541` J03 create/edit · `85:2574` J04 roster · `85:2615` J05 publish · `85:2644` J06 review queue · `85:2686` J07 edit/approve · `1739:215` J07b reject reason *(variant)* · `815:153` J08 progress · `815:214` J09 announcement · `950:329` J10 gradebook export |
| **F12** (M5 · tester M2) | `85:2881` K01 admin home · `85:2927` K02 users · `85:2970` K03 user detail · `85:3004` K04 moderation queue · `936:1507` K05 flagged reports · `936:1550` K06 taxonomy · `85:3040` K07 AI config · `936:1604` K08 audit log · `936:1646` K09 broadcast |
| **F14** (M1 · tester M3) — **9 located** refs | `85:365` B08 settings main · `936:1158` B09 notifications · `936:1210` B10 accessibility · `936:1258` B11 language · `936:1307` B12 AI data · `936:1357` B13 account · `85:2392` M01 inbox · `85:2430` M02 permission · `85:2484` M06 offline banner |

F12's `K04 85:3004` is the same screen F16's **Flag** path would target (`DARK_112_Admin_Moderation_Queue_
Shahad_202305767`) — it is **F12-canonical and Shahad's design**, cross-referenced from F16, not counted twice.

**F14's numbers, stated precisely — they are not 11 formally-assigned screens:**

| Measure | Count | Members |
|---|---|---|
| **Located Dark design references** | **9** | B08 · B09 · B10 · B11 · B12 · B13 · M01 · M02 · M06 |
| **Formally F14-tagged canonical requirements** (doc 03) | **7** | B08 · B09 · M01 · M02 · **M03** · **M04** · M06 |
| Associated screens whose **formal feature tag is unresolved** | **4** | B10 · B11 · B12 · B13 — drawn and referenced, tagged "− / unassigned" in doc 03; assignment is an **open item**, not resolved here |
| Required screens whose **frames were not located** | **2** | `M03` `130_Push_StudyReminder` · `M04` `131_Push_QuizDue` — doc 03 requirements (P1); “not located” is **not** evidence of absence |
| Shared screen, **counted under F01** | **1** | `M14` `85:2527` / light `1:882` — cross-referenced here, never re-counted |

So 9 located + 2 frame-unlocated = **11 associated specifications**, of which only **7 carry an F14 tag**
and **4 remain unassigned**. This document does **not** assert that all 11 are F14's, and does not resolve
the B10–B13 tags (that needs separate approval).

### F15 · F16 · F17 — Companion, Moderation, Recall

| Feature | Verified dark IDs |
|---|---|
| **F15** (M2 + M3 · tester M4) | `85:2336` H01 home · `85:2365` H02 chat · `85:1015` H03 explain level · `85:1037` H04 citation sheet · `85:1053` H05 study path *(M3's design)* · `85:1094` H06 quiz-me voice *(M3's design)* · `815:67` H07 rate response · `815:111` H08 on-device unavailable |
| **F16** (M5 · tester M2) | `163:2` N01 banner · `163:43` N02 menu · `163:75` N03 tombstone · `163:105` N04 reason · `163:141` N05 slow-mode/muted · `163:175` N06 audit entry — **canonical**; light `156:2`, `156:34`, `156:66`, `157:11`, `157:47`, `157:81`; **supplementary** `2306:11` N01b, `950:184` N181, `950:220` N182 |
| **F17** (M5 · tester M4) | `164:2` O01 home · `163:270` O02 front · `163:293` O03 back/rate · `163:326` O04 daily limits · `163:361` O05 stats · `163:434` O06 filter · `163:469` O07 empty |

**F16 prototype evidence, scoped.** The six canonical N-screens passed a **user-run Present Mode
checklist 6/6** on 26 Nov 2026 (plus a separate 9/9 on the N01/N01b banner and sheet). That is
**prototype interaction evidence only**. It does **not** demonstrate moderation enforcement, reason
validation, Pin/Flag behaviour, slow-mode or mute enforcement, moderator-removal refusal, audit
immutability or any runtime/server behaviour — all still open, with the F16 handover's decisions
(F16-D2…D5) and negative-state gaps (S1/S2) unchanged. Do not restate them as closed here.

### 6a. F06 · F07 · F13 — verified frame IDs and their exports

> **Added 2026 from a read-only pass of the live file, then exported.** These IDs were **read from the file**, so under §1 rule 2 they are quotable. **48 of these frames are now exported** to `docs/design/f06|f07|f13/` (20 / 6 / 22) and the §4 counts reflect that; **the Light column stays `0` for all three**, and that is a gap, not a decision. **No frame was renamed and no numbering collision was resolved.**

| Feature | Verified canonical IDs (dark) | Count | Notes |
|---|---|---|---|
| **F06** (M3 · tester M5) | `85:1984` `DARK_60…Wizard_Subjects` · `85:2015` `DARK_61…Wizard_Availability` · `85:2091` `DARK_62…Wizard_Deadlines` · `85:2124` `DARK_63…Wizard_Intensity` · `85:2153` `DARK_64…Generating` · `85:2175` `DARK_65…Calendar_Week` · `841:2` `DARK_65d…Calendar_Month` · `85:2217` `DARK_68…Session_Detail` · `703:2` `DARK_68b…MissedSession_Reschedule` | **9** | also **27 variants** (`65b`,`65c`,`65e`×4,`65f`,`65g`,`66`,`67`,`68c`–`68f`,`70`,`70b`,`70s`–`70z`,`71a`) and **154 exploratory `F06-S1…S6` frames** — exploratory states, **not** specifications |
| **F07** (M3 · tester M5) | `85:2237` `DARK_69…Dashboard` · `1142:2` `DARK_69a…SubjectDetails` · `85:2291` `DARK_70…WeaknessRadar` · `1152:2` `DARK_71…Achievements` · `1159:2` `DARK_72…ExportReport` · `1159:96` `DARK_72a…ExportReport_PrototypeOnly` *(supplementary)* | **6** | `69a` and `72a` are **not** in doc 03's G10–G13 set; both are recorded as they exist, and **doc 03 is not edited here** |
| **F13** (M3 · tester M5) | `85:2709` `DARK_118…Paywall_Plans` · `936:1682` `DARK_119…Paywall_FeatureCompare` · `85:2737` `DARK_120…Checkout_OrderSummary_BHD` · `85:2764` `DARK_121…Payment_Method_Select` · `85:2794` `DARK_122…Payment_Card_Entry` · `1888:385` `DARK_123…BenefitPay_Redirect` · `85:2822` `DARK_124…Payment_Processing` · `85:2834` `DARK_125…Payment_Success_Receipt` · `85:2862` `DARK_126…Payment_Failed_Retry` | **9** | **`L10` (`127_Subscription_Manage_Cancel`) has no frame** — superseded by `174` `359:246`, `177` `359:393`, `178` `359:451`. A further **25 supplementary** frames exist (`359:*`, `1781:*`, `1888:*`, `1950:*`) |

**Two numbering collisions, recorded and NOT fixed:** `DARK_70` is used by **both** `DARK_70_Progress_WeaknessRadar` (`85:2291`) and `DARK_70_StudyPlan_AddSession` (`748:2`); and `DARK_71…Achievements` (`1152:2`) coexists with `DARK_71a…StudyPlan_SuggestedP1` (`889:242`). **Renaming requires approval and has not been done.**

**Screen-name drift against doc 03, held for separate approval:** doc 03's G07/G08/G09 name frames `66`/`67`/`68`, but Figma's `66` is `…FocusSession` (`731:2`) and `67` is `…FocusSummary` (`733:2`); the correct names are `65d`/`68`/`68b`. **`docs/03` is not edited by this change.**

## 7. Unverified candidates — real IDs, **not** canonical screens

These were returned by older section walks. They are **not** screen specifications for the inventory
and must not be substituted for the canonical sets in §6.

| Feature | Candidate IDs | Why not canonical |
|---|---|---|
| F06 | `939:2` · `960:2` · `961:2` · `964:2` · `967:2` + **148 more `F06-S1…S6`** | exploratory state series — **154 frames**, superseded for specification purposes by §6a; their **requirements are preserved** in [F06-STUDY-PLANNER.md](handover/F06-STUDY-PLANNER.md) §3 |
| F07 | — | no candidates remain; §6a records all 6 frames |
| F13 | `1781:134` · `1781:162` · `1781:185` · `1781:206` · `1888:385` · `1950:430` | **now enumerated** in §6a and [F13-PAYMENTS.md](handover/F13-PAYMENTS.md) — no longer "not enumerated further" |
| **F12** | `1915:409` · `1915:500` · `1915:591` · `1937:471` · `1947:464` | **do not replace K01–K09** — unverified variants seen during a walk |
| **F16** | `2057:470` · `2057:575` · `2084:440` | **group creation** (details / who can join / course) — a different flow, **not** the N01–N06 moderation screens |

None of these is enumerated further here. Filling a gap remains a read-only step and must not be
guessed from a name or a number.

## 8. Rejected concepts — out of implementation scope

| Item | Status |
|---|---|
| **D29 Exam Boost** | **Rejected** — no boost code exists in any branch and none may be added |
| **D30 Study-to-Unlock** | **Rejected** — same |
| Frames **155, 156, 172, 175** (Study-to-Unlock / Exam Boost drawings) | **REJECTED — to be retired**; they are **not** screen specifications and appear in no feature's canonical set |
| `SHARED-D1` | The **light-mode decision boundary** remains open: archived light is historical evidence only, and no light parity is claimed as approved or complete |

These stay excluded unless explicitly reinstated by Saleh. This document does **not** create tasks,
restore stashes or add requirements for them; the requirement-level statement lives in
[doc 02](02-FEATURE-LIST-OWNERSHIP.md) and [doc 19](19-FEATURE-MVVM-HANDOVER.md).

## 9. Approved changes that the frames do not yet show

| Feature | Change | Status |
|---|---|---|
| F01 | Dark `85:27` OTP → Firebase email-link status screen | approved, **not applied** to the canvas |
| F01 | Dark `85:2` label "Preferred name (optional)" → "Preferred name" (name is required) | **not applied** |
| F01 | Dark `85:2` third password rule "An uppercase letter" → "A symbol" (what the app enforces) | **not applied** |
| F01 | Light `1:4` is archived; a `Light (Current)` section is required for 01–09 | **not created** (`SHARED-D1`) |

## 10. The F15 collaboration boundary

F15 is the only feature with two developers. The split is by **file and screen**, not by feature:

| Developer | Owns | Files | Screens |
|---|---|---|---|
| **M2 Mohammed** | what the model may see and say | `Core/Coach/{RetrievalService, LocalRetrievalService, Embedding, TextChunk, Citation}.swift` · `Features/Coach/{CoachHome, CoachChat, CitationSheet}*` · `Core/AI/{AIRouter, AITier, AIProvider, OnDeviceProvider, PromptTemplates}` | H01–H04, H07, H08 |
| **M3 Tasbeeh** | what the student should do next | planner + router integration · `"Add all to plan"` writing into F06's `StudyPlanStore` | H05, H06 |

**Rule:** neither edits the other's files. A change to the `Citation` or `StudyPath` contract is raised
as an issue before code, because it crosses the boundary. `tools/check-lane.sh` enforces the file half
automatically. H05/H06 are **M3's design authorship** even though F15's implementation owner is M2 + M3.

## 11. Evidence basis for this reconciliation (26 Nov 2026)

- **Ownership and testers** — doc 02 §2.3 / §7, cross-checked against every published handover row.
- **Screen IDs and counts** — each handover's §2 inventory table; F11 = 11, F14 = 9, F16 = 6 canonical
  + 3 supplementary, F04/F12/F17 unchanged from their published packages.
- **Frame IDs** — the verified design-reference filenames in `docs/design/<f>/` plus the two published
  consolidated reports. M14 `85:2527` / `1:882` from doc 03's M14 row and F01's handover.
- **Counts in §4** — measured with `ls docs/design/<f>/*.png` on `eb94ad2b`; they are file counts, not
  screen counts.
- **No Figma read, no runtime run, no build and no device pass** were performed for this document.
  Nothing here asserts runtime, accessibility or server-enforcement evidence.

**Unresolved and left open:** F06/F07/F13 have no handover and no design references; F14's `M03`/`M04`
push frames are unlocated; F12's `K05`/`K06`/`K08`/`K09` have no archived light; F14 `B10`–`B13` still
carry an unassigned feature tag; and the F16 decisions/gaps listed in §6 remain open in the F16 handover.
