# F06 / F07 — assessment evidence (M3)

**Author:** Tasbeeh Saeed · `202305409` · GitHub `Tasbeeh37`
**Prepared:** 3 December 2026 · **Submission:** 5 December · **Individual explanation:** 6 December
**Branch of record:** `feat/F07-progress-completion` (F07) · `feat/F06-availability-grid` and siblings (F06)

---

## 0. Read this first — what each claim rests on

Evidence in this delivery is of five different strengths, and they are never mixed.

| Class | Meaning | Where it applies |
|---|---|---|
| **A. Published and on GitHub** | a commit exists on a remote branch; the link opens | F07 x17 + 5 follow-ups; F06 wizard-clock merged via PR #172 |
| **B. Committed locally, not pushed** | a real commit exists, no remote yet | `9a21c426` (PDF layout tests) |
| **C. Implemented, uncommitted** | code written and checked; no commit | the PDF report improvements; the F07 targeted-planning request |
| **D. Executed verification** | a command ran and its output is quoted | Windows harnesses (47 + 434 + 35 assertions), `swiftc -typecheck`, `swiftc -parse` |
| **E. NOT executed** | never run, never claimed | iOS build, simulator, screenshots, the Swift-Testing suites on macOS, actual PDF rendering |

**Every GitHub link in §2.1 and §3.1 was re-fetched from the GitHub API on 4 December 2026 and each
one resolves to the commit or pull request named beside it.** `9a21c426` is confirmed **absent** from
the remote, which is what class B says. No screenshot in this document is fabricated, and no iOS
execution is claimed anywhere.

---

## 1. What I contributed

| Feature | Screens | My role |
|---|---|---|
| **F06** Study Plan | G06 week view, G07 month calendar, G08 session detail, G09 re-plan preview, S05 add-session | sole developer (all F06 work on this delivery) |
| **F07** Progress Tracking | G10 dashboard, G10a subject details, G11 weakness radar, G12 achievements, G13 export report | sole developer |
| **F13** Payments | subscription screens | documentation + design specifications only this sprint |
| **F15** Study Companion | study-path screen (co-owned) | shared ownership |

I did not author commits by Saleh, Mohammed, Fatema or Shahad, and `.mailmap` was never altered.

---

## 2. F07 — Progress tracking

### 2.1 Published state

| Item | Link |
|---|---|
| Pull request | **[#178](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/178)** |
| First 17 commits (tip) | [`7aa6cf4b`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/7aa6cf4be47581d61f32587641300f849060b42e) |
| Foreground re-read | [`0cec484f`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/0cec484faa8c584ef7a912c86ed1774637095854) |
| Publication record | [`e4793db9`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/e4793db9252ab7b0a985c9bf8e9a3e74965ac9e9) |
| PDF layout (A4 + pagination) | [`c21cae0b`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/c21cae0b9203e0c2f54e16a55e7e3b6c29649882) |
| PDF drawing | [`82e07e1b`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/82e07e1beceb2114bd39b9dab2491a9b421bf4c6) |
| PDF share | [`56ff76c5`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/56ff76c5082e2505ebb4a33ad689848c912d6eb6) |
| Implementation log | [F07-tasbeeh.md](https://github.com/SalehAbdulla/IntelligentLearningPlatform/blob/feat/F07-progress-completion/research/testing/F07-tasbeeh.md) |

F07 was **not** greenfield: PR #133 had already merged the snapshot, calculator, view model and
dashboard. My work added six model files, four screens, three test suites and fixed three defects.

### 2.2 Three defects, before and after

| # | Before | After | Proof |
|---|---|---|---|
| 1 | `load()` ran once; completing an F06 session left the numbers stale until relaunch | `.task` + `.refreshable` + foreground re-read + store notification, all through one gate | harness P1 |
| 2 | `plans.first` — whichever plan the store returned first | `ProgressCalculator.activePlan`: latest `updatedAt`, then latest session, then smallest id | harness P7, P8 |
| 3 | the radar's "≥3 axes" rule lived in the View, untestable off-device | `ProgressSnapshot.canDrawRadar` | harness P6 |

### 2.3 What exists, and what it is worth

| Requirement | Figma | State |
|---|---|---|
| **G10** dashboard | `69_Progress_Dashboard_{M3}`, node `85:2237` | twelve-week heatmap + refresh; view parse-checked |
| **G10a** subject details | node **`1142:2`** | `ProgressSubjectDetailView`; model **executed** (P9, P10) |
| **G11** radar | `70_Progress_WeaknessRadar_{M3}`, `85:2291` | radar + weak-topic list; **the two actions are deliberately not built** |
| **G12** achievements | node **`1152:2`** | model + evaluator **executed** (P17–P19); grid built, **not mounted**, thresholds not approved |
| **G13** export | node **`1159:2`** | deterministic document **executed** (P12–P16); A4 PDF renderer written; **not iOS-run** |

**The achievements grid is not a completed feature.** It draws correctly and has no approved rule to
draw, so it ships empty by decision, not by accident.


---

## 3. F06 — Study plan

### 3.1 Published state

| Item | Link |
|---|---|
| Clock consistency (**merged**) | [PR #172](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/172) → in `develop` at `1bab7f41` |
| Calendar month view | [PR #175](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/175) |
| Availability grid | [PR #176](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/176) |
| Reminder reconciliation | [PR #177](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/177) |
| Availability time blocks | [PR #165](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/165) |
| Granular reminder history (38 commits) | [`0743dfab`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/tree/feat/F06-session-reminders-granular) |
| Redacted review packet | [`1af1e556`](https://github.com/SalehAbdulla/IntelligentLearningPlatform/commit/1af1e556f53e3ca9c73072cfbded304efdb21127) |

### 3.2 A real defect I found and fixed — double-booking

The planner gave every subject the same start minute for the same occurrence, so a two-subject plan
overlapped on **every** day. The suite that covered it asserted the per-subject formula
`(occurrence / span) * 30` and therefore could not notice: two subjects each produced "17:00", and
both were called correct. Separately, `date(bySettingHour:minute:)` was called with a minute above 59,
failed, and fell back to `?? now`, piling sessions onto one instant.

**Before:** day 0 → Maths 17:00, Physics **17:00** — an overlap nothing in the suite could express.
**After:** day 0 → Maths 17:00, Physics 17:30, Maths 18:00, Physics 18:30 — and `SessionCollisions`
reports zero overlapping pairs.

This is the strongest technical story in my delivery: a *passing* test that depended on an arithmetic
which silently collides once a second subject shares the day, found only by building a placement
engine able to state the invariant the old expectation could not. **Corrected on 4 December:** an
earlier draft of this sentence said the test "had been asserting that overlap as correct for a year".
Git history does not support either half — the file was added on 2026-11-05, 28 days before this
document, and it never asserted an overlap.

### 3.3 Uncommitted, and honest about why

The placement fix, availability/partial-plan policy, `ReplanProposal`, `ReplanRequest` (targeted
planning), the store-change contract, the add-session sheet, the week grid and nine test suites
(~1,900 lines) are **implemented and green but not committed**, because two of their regression files
sit outside my lane on `origin/develop`. Merging PR #173 — a one-file lane correction I authored —
puts them back inside it. **This is a process blocker, not unfinished code.**

| Check | Result |
|---|---|
| `tools/tests/f06/run.sh` | **PASS — 434 assertions, 109 cases, 0 failures** |
| `tools/tests/f06/typecheck.sh` | **PASS — Core/Planning (18 files)** |
| `swiftc -parse` on the four new screens + two new suites | **6/6 OK** |

---

## 4. Verification — every number, and what it proves

| Command | Result | Class |
|---|---|---|
| `bash tools/tests/f07/run.sh` | **PASS — 47 assertions, 0 failures** | D |
| `bash tools/tests/f06/run.sh` | **PASS — 434 assertions, 109 cases, 0 failures** | D |
| `bash tools/tests/f06/typecheck.sh` | **PASS — 18 planning files** | D |
| PDF layout harness (Windows, real sources) | **PASS — 35 assertions, 0 failures** | D |
| `swiftc -typecheck` Core/Progress incl. the PDF layout | **PASS** | D |
| `swiftc -parse`, 8 progress files | **8/8 OK** | D |
| 17 Swift-Testing cases in `ProgressExportLayoutTests` | **written, NOT run** — no macOS runner | E |
| 18 Swift-Testing cases in `StudyPlanStoreChangeTests` + `StudyPlanTargetedReplanTests` | **written, NOT run** — no macOS runner | E |
| iOS build, simulator, screenshots, real PDF | **not run, not claimed** | E |

**What the 434 assertions prove, precisely.** They compile and execute the Foundation-only
`Core/Planning` sources — including the real stores — and observe real `NotificationCenter` delivery.
They do **not** link SwiftUI, so they prove the scheduling, the notification contract and the
targeted-planning arithmetic, and nothing about layout, navigation or a running screen.

**Why the macOS suites cannot run:** `develop` requires the checks `Repo checks` and `iOS build and
test`, and every workflow run since 3 December fails with **0 steps executed and no logs** — before any
code runs. That is an account-level Actions block, not a defect in this work.

---

## 5. Integration contracts

**F07 → F06 (targeted planning).** F07 builds a `ReplanRequest` — `.subjects([...])` for the weak
topics it has measured, `.days([...])` for the days on screen, or `.sessions([...])` for explicit ids —
and calls `StudyPlanViewModel.beginReplan(_:)`. F06 proposes, previews, revalidates against the stored
document and writes **once**. F07 never writes a plan and never holds one.

**F07 ↩ F06 (refresh).** `StudyPlanStore` announces `studyPlanStoreDidChange` after a durable write,
carrying the store as `object:`. The screen compares through
`StudyPlanChangeScope.identity(of:)`, **not** against the object the screen holds: `AppContainer`
installs `ReminderSyncingStudyPlanStore(inner: FileStudyPlanStore())`, and the announcement is raised
by the *inner* store, so the naive comparison is false for every production write. The decorator
forwards its identity (`changeSource`), so a reader holding the decorator matches an event raised by
the store it wraps. A failed write announces nothing.

**F07 → F05 (make quiz).** Not implemented by design: F05 is another member's lane and no seam exists.
The proposed contract is `QuizDrafting.draftQuiz(_:) async throws -> Quiz`, with F05 keeping its writer.


---

## 6. PASS / FAIL demonstrations for 6 December

Each is a thirty-second action with a stated expected result. **None of these has been recorded as
video or screenshot yet** — they are the script, not evidence that they were performed. Two of them
(`P1`, `P3`) require the F06 batch to be committed first, which is why they are marked.

| # | Action | Expected | Proves | Ready? |
|---|---|---|---|---|
| **P1** | Complete a session in F06, return to Progress | hours and streak include it, no relaunch | the stale-dashboard defect is gone | needs F06 batch |
| **P2** | Skip a session | minutes unchanged | skipped never counts as study | yes |
| **P3** | Re-plan, open Progress twice | identical numbers both times | deterministic `activePlan` | needs F06 batch |
| **P4** | Tap a subject row | G10a: percent, completed/total, minutes, next date | G10a | yes (model) |
| **P5** | Study four days in a row | streak 4; four shaded squares | streak + heatmap | yes |
| **P6** | Export 30 days → open the PDF | A4 page, period in the header, rows in two labelled groups, `1 / 1` in the footer | G13 report | **after the 2 caption keys land** |
| **P7** | Export with a long subject name | the name wraps onto a second line; the value stays right-aligned | the truncation defect is fixed | **iOS only** |
| **F1** | Answer one quiz question only | mastery is that accuracy, not halved | blending rule | yes |
| **F2** | No data at all | empty state, no radar, no badges | designed empty case | yes |
| **F3** | Ask for a year-long export | period starts at the oldest day held | clamping, no invented history | yes |
| **F4** | Move a pending session onto an occupied slot | refused, with the clash named | collision prevention | needs F06 batch |
| **F5** | Drag a session that is in progress | refused with `notPending` | the refusal is explicit, not silent | needs F06 batch |

**What I will say if asked for a screenshot I do not have:** that the check is class D (executed on
Windows against the real sources) and class E (not run on iOS), and quote the harness output. I will not
produce a mock-up.

---

## 7. Remaining blockers — with owners

| # | Blocker | Owner | Blocks |
|---|---|---|---|
| 1 | Actions billing (checks fail at 0 steps) | Saleh | every merge, and all macOS evidence |
| 2 | Required review on #173, #176, #178 | Saleh | the three PRs |
| 3 | **PR #173** — the lane correction | Saleh (merge) | the entire 17-file F06 batch and both harnesses |
| 4 | `L10n.swift` is owner-only | Saleh | 9 F07 keys, therefore G12/G13 mounting and the two PDF captions |
| 5 | Achievement thresholds + "do earned badges persist?" | team | any badge at all |
| 6 | F05 write seam | Fatema | G11 *make quiz* |
| 7 | #176 conflict (one file, semantic) | me, after #173 | #176 merging |

---

## 8. Moodle submission (English)

> **F06 — Study Plan, and F07 — Progress Tracking.**
> I built F07's progress layer on top of the merged dashboard: I fixed the screen that never refreshed,
> replaced a non-deterministic plan lookup with a rule I could state in one sentence, and moved the
> radar's three-axis guard out of the view so it could be tested without a device. I added a twelve-week
> activity heatmap, a per-subject detail screen, a badge evaluator whose thresholds are *supplied* rather
> than invented, a deterministic export document, and an A4 PDF report with pagination, wrapping and a
> retryable failure path.
> For F06 I found and fixed a real defect: the planner scheduled two subjects into the same minute, and
> the test that covered it asserted a per-subject formula that could not detect the collision. I
> replaced the slot maths, added collision detection, and wrote the test that states the invariant the
> old expectation could not. I also fixed a notification defect that made the store-change contract
> useless in the app: the event was posted by the storage layer while every screen held the decorator
> around it, so the identity check was false for every write, and I added targeted re-planning so
> another feature can ask for one subject or one day to be re-placed without disturbing the rest of
> the week.
> Verification: three Windows harnesses — **434**, **47** and **35** assertions, all passing — plus
> `swiftc -typecheck` and parse checks. I have **not** run the iOS app or the macOS test suites: the
> repository's required CI checks are failing at the account level before any step executes, so I
> report what ran and label what did not. Thirty-five Swift-Testing cases are written and unexecuted.
> Two things are deliberately incomplete: the achievements grid has no approved threshold, so it ships
> empty; and the two weak-topic actions need another member's feature, so they are not built. Both are
> recorded with what would unblock them rather than faked.

---

## 9. Arabic — lecturer Q&A

> **س١: ما الذي جُرِّب فعليًا وما الذي لم يُجرَّب؟**
> نُفِّذت ثلاثة اختبارات على Windows على المصادر الحقيقية: ٤٣٤ تأكيدًا لـF06، و٤٧ لـF07، و٣٥ لتخطيط تقرير
> PDF — كلها ناجحة. ولم يُشغَّل التطبيق على iOS ولا على المحاكي، لأن فحوص CI الإلزامية في المستودع تفشل قبل
> تنفيذ أي خطوة بسبب مشكلة فواتير على مستوى الحساب. لذلك الخمسة والثلاثون اختبارًا المكتوبة بـSwift Testing
> **مكتوبة ولم تُنفَّذ**، وأقول ذلك صراحةً ولا أقدّم صورًا وهمية.

> **س٢: لماذا شارات الإنجازات فارغة؟**
> لأن العتبات (٧ أيام، ٧٥٪…) قرار منتج لم يعتمده الفريق بعد. الكود يستقبلها كوسائط، فتصبح الشاشة قابلة
> للتشغيل بأي أرقام معتمدة دون تعديل المنطق. عرض رقم من عندي كان سيضع قاعدة غير معتمدة أمام الطالب.

> **س٣: ما أهم عيب وجدته؟**
> عيبان. الأول أن المُخطِّط كان يضع مادتين في الدقيقة نفسها، والاختبار الذي كان يغطّيه يتحقق من معادلة
> **لكل مادة على حِدة** فلا يمكنه كشف التصادم. والثاني أن إشعار تغيّر الخطة كان يُرسَل من طبقة التخزين
> بينما الشاشات تحمل الغلاف حولها، فكانت مقارنة الهوية **خاطئة في كل كتابة داخل التطبيق** مع نجاحها في
> الاختبارات. أصلحت الاثنين، وأضفت «إعادة تخطيط موجّهة» تسمح لـF07 بطلب مادة واحدة أو يوم واحد دون تحريك
> بقية الأسبوع.

> **س٤: هل تكتب F07 في بيانات F06؟**
> لا. F07 قارئ فقط. التعديل يمر عبر `StudyPlanStore` الوحيد، ولا يوجد كاتب ثانٍ ولا مخزن ثانٍ في العمل كله.

> **س٥: لماذا بعض الكود غير مرفوع؟**
> لأن ملفَّي اختبار يقعان خارج نطاق صلاحياتي حسب سياسة المسارات على `develop`، وهما مرتبطان تصحيحيًا
> بتعديل المُخطِّط. رفع PR #173 (ملف واحد) يعيدهما إلى نطاقي وتُنشر الدفعة كاملة. العائق إجرائي لا تقني.

---

**Drafting and file editing by Cline, directed and reviewed by M3 Tasbeeh Saeed.**

**Honoured throughout:** F07 is a *reader* of F06's store. No second writer, no second store.
