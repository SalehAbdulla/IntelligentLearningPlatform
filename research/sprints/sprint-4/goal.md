# Sprint 4 — Goal & Plan (Saleh Abdulla · 202300540 · M1)

| Field | Value |
|---|---|
| **Sprint** | S4 — the final sprint (submission due date TBC; **Sprint 3 was submitted Sat 19 Dec 2026, 23:59**) |
| **Dates** | starts **Mon 5 Jan 2027** (after the academic break, 20 Dec – 4 Jan); submission due date TBC |
| **Sprint lead** | M1, Saleh Abdulla |
| **Theme** | **Hardening + demo + the last two features on my plate: F14 notifications end-to-end and F02 library end-to-end** |
| **My features** | F01 authentication · F02 material library · F14 notifications · shared UI / shells |
| **Branch** | `feat/F02-firestore-data-layer` |
| **Previous sprint** | [`research/submissions/sprint-3-2026-12-19/`](../../submissions/sprint-3-2026-12-19/) — 72 commits, 90 created / 53 modified, 1227 tests / 177 suites, 11 screenshots |
| **In-person assessment** | **Yes — the first session after the break.** The Sprint 3 work may be asked about here too. |

> **Why this file.** Sprint 4 is the last sprint. This plan is the *input*: the goals, the owners and an
> acceptance test per task. The report (a new `research/submissions/sprint-4-…/`) will be the *evidence*,
> built the same way as Sprint 3 — commits, files, tests, screenshots per screen, and a commit link under
> every work item.

---

## 0. Where we start (measured 19 Dec 2026, at `1cba77ee`)

| Fact | Value |
|---|---|
| HEAD | `1cba77ee` — *feat(profile): plan chip and Subscription row are student-only (D36); staff demo sessions* |
| Tests (last recorded run) | **1227 tests in 177 suites**, 0 failures — re-run `bash tools/test-ios.sh` first thing after the break |
| Sprint 3 commits | **72** (`5a63e493..1cba77ee`), 90 files created / 53 modified (`evidence/commits.txt`, `files-changed.txt`) |
| Sprint 3 submission | `research/submissions/sprint-3-2026-12-19/…pdf` — 24 pages, 26 figures, **uploadable** |
| Known open defect | **Deployed Firestore rules DRIFT** at line 105 — `node tools/check-deployed-rules.js` → DRIFT; fix is `cd backend && npm test && firebase deploy --only firestore:rules` |
| Working tree | **Uncommitted** at the break: the D37 `showsPlanRow` + `SettingsVisibilityTests`, the compact enrolment badge, the top-right "+" removed, `SFHScroll` 4 pt fix, Title Case headers, the Sprint 3 submission folder itself — commit these first. |
| Open questions still open | D36(d) whose AI quota; `SummaryQuotaView` Upgrade → PaywallView reachable by a tutor; Q15 design-spec JSON to `develop` |

---

## 1. Sprint goal, one sentence

> **A student can sign up, import a material, get it read and answered by the AI with a notification that
> lands on the right screen, use the library every day (search, filter, sort, bookmark, import a photo or a
> link), and the whole core loop runs twice from an erased simulator — while the tutor's review queue
> arrives as a real notification, the app is accessible to AX3 and taps everything at 44 pt, and the demo
> is ready for the in-person assessment.**

---

## 2. The two features to finish ("all what's on us")

### 2.1 F14 — Notifications end-to-end (finish + harden)

**State today (built):** `NotificationsInboxView` (grouped by day, type icons, unread dots,
swipe-to-mark-read), `NotificationPreferencesView` (per-type toggles, quiet hours, the "send a test
reminder" row), `NotificationPermissionView` (primer → `requestAuthorization()`),
`ScheduledRemindersView` (a reminder and when it rings), `NotificationTargetView` + `NotificationRoute`
(a tapped notification lands on the screen it names), `AppBadge` (one badge source),
`ForegroundNotificationPresenter`; tests `NotificationRouteTests`, `AppBadgeTests`,
`ScheduledRemindersTests`.

**Still to do this sprint (candidate tasks, each with an acceptance test):**

| # | Task | Acceptance test |
|---|---|---|
| F14-a | **A notification for every real event** — quiz due, streak at risk, new AI draft ready, tutor review decision, group activity — each with the right `NotificationTarget` and deep link | a test per event: the schedule call produces one request with the right identifier/target; tapping the target routes to the right screen (`NotificationRouteTests` extended) |
| F14-b | **Inbox reachable from every shell** — the Home bell opens the inbox, the badge shows the unread count, and the tutor's bar badge matches | a view-model test + a screenshot of the inbox and the badge |
| F14-c | **Quiet hours + permission honoured** — no reminder scheduled inside quiet hours; the primer is offered before the first request | unit tests on the scheduler's quiet-hours check; a device screenshot of the primer |
| F14-d | **Preference round-trip** — toggling a type off stops its notifications, persisted | `NotificationPreferencesViewModel` test: toggle → store → relaunch still off |
| F14-e | **Mark-all-read + unread count** — the badge drops to 0 and stays | view-model test + screenshot |
| F14-f | **The "test reminder" hatches the demo** — one tap shows a real banner and it lands on its screen | `docs/26` walkthrough step; screenshot |

### 2.2 F02 — Material library end-to-end (finish + harden)

**State today (built):** `MaterialLibraryView` (material cards, one title, one search, one menu),
`MaterialDetailView` (the reader, page markers, bookmark), `MaterialActionsSheet` (the generator entry
points), `MaterialFilterSheet` + `MaterialLibraryViewModel` (C09 filter, sort), `ImportMaterialView`
(PDF, **photo with on-device OCR**, pasted link, covers), cloud copy badge (D29), `materials` in Firestore
(D34), `FileMaterialStore` one shelf per account.

**Still to do this sprint (candidate tasks):**

| # | Task | Acceptance test |
|---|---|---|
| F02-a | **Open a material from the cloud when there is no local copy** — the row's badge says "In the cloud" but opening a remote copy is not wired (cut from S2) | `MediaStorageService.fetch` test with the 401 refusal exists; add the row action + `MaterialLibraryViewModel` test |
| F02-b | **"Generate now" → generators → real result** — summary/deck/quiz from an imported material, saved | end-to-end test on the view model + a screenshot of the generated summary |
| F02-c | **Library continues the last-read position** — the reader reopens at the page the student left | `MaterialLibraryViewModel` test (a stored page per material) + screenshot |
| F02-d | **Import success/failure states are honest** — a failed OCR, a failed upload, a bad link each say what happened | tests per failure + screenshots |
| F02-e | **Search + filter + sort survive relaunch** and are VoiceOver-labelled | reasoning test on the view model; `accessibilityLabel` pinned |
| F02-f | **Delete / archive a material** with a confirmation, and the cloud copy handled | view-model test; screenshot of the confirmation |

---

## 3. The rest of what is on me (hardening + demo + the in-person assessment)

| # | Task | Acceptance test / evidence |
|---|---|---|
| H-1 | **Commit the uncommitted work from Sprint 3** — D37, the compact enrolment badge, the "+" removal, the `SFHScroll` 4 pt fix, Title Case, the submission folder | `git status` clean; `python3 tools/build-sprint-evidence.py --sprint 4` regenerates cleanly |
| H-2 | **Deploy the Firestore rules** — the drift at line 105 is closed (`deployed == repo`) | `node tools/check-deployed-rules.js` → *match*; `evidence/deployed-rules.txt` |
| H-3 | **Erased-simulator cold start** — the core loop twice from an erased simulator: sign in → import → generate → review → sign out | a written walkthrough in the report with the erase command; screenshots |
| H-4 | **Airplane mode** — the core loop says what is unavailable and does not crash | screenshots + a note per screen |
| H-5 | **Accessibility pass** — AX3 on every root (no clipping), 44 pt taps, VoiceOver labels, Reduce Motion on the segment/streak animations | the AX3/SE previews at the roots; report §2 per screen |
| H-6 | **The core loop twice, then once as the demo** (docs/26's Sprint 4 human test, ~120 min) | the walkthrough written + the demo script in the report |
| H-7 | **Sprint 4 submission** — a new `research/submissions/sprint-4-…/report.html` with a **screenshot per screen** and a **commit link under every work item**, built by `tools/build-sprint-pdf.sh sprint-4` and passing `check-sprint-pack.sh 4` | the pack check prints *uploadable* |
| H-8 | **In-person assessment prep** — the two features to defend (F14 notifications, F02 library), with the commits and the tests ready to open | a 1-page crib in the report |

### Explicitly NOT doing this sprint

- **Tutor per-student screens** (J08/J10/J09/assignments) — still out, as recorded in D35.
- **`progress` / `topicMastery` / `aiUsage` as a Firestore store** — still derived client-side.
- **A big-bang layer restructure (D30)** — not at the finish line.
- **Reversing D36 / D37** — the plan/plan-chip decision stands; the open questions (AI quota, `SummaryQuotaView`
  → PaywallView) stay as recorded decisions, not work.

---

## 4. Per-member tasks (draft — confirm with the team on day 1)

| Member | Task ID | What they own this sprint | Evidence |
|---|---|---|---|
| **M1** Saleh | S4-M1 | F14 notifications end-to-end (§2.1) · F02 library end-to-end (§2.2) · rules deploy (H-2) · erased-simulator loop (H-3) · a11y pass (H-5) · the submission (H-7) | commits, tests, per-screen screenshots, the Sprint 4 report |
| **M2** Mohammed | S4-M2 | F03/F04/F05/F11 hardening; AI-quality notes | commits, test logs |
| **M3** Tasbeeh | S4-M3 | F06/F08/F10/F15 hardening | commits, test logs |
| **M4** Shahad | S4-M4 | F08/F09/F10/F12 hardening | commits, test logs |
| **M5** Fatema | S4-M5 | F16/F17 hardening | commits, test logs |

---

## 5. Risks this sprint

| Risk | Likelihood | Response |
|---|---|---|
| The uncommitted Sprint 3 work gets lost or the evidence disagrees with the tree | Medium | Commit it first (H-1), before any Sprint 4 work; re-run `tools/build-sprint-evidence.py --sprint 4` after the first commit |
| Rules are deployed from a different machine/account, or a late change re-drifts them | Medium | Re-run `node tools/check-deployed-rules.js` at the end of the sprint, after the last rules edit — the check is fail-closed |
| The two features to finish grow sinew (F14's event list, F02's generators) | High | Each task (`F14-a…f`, `F02-a…f`) is small and has an acceptance test before it starts; what is not done is priced in the report's "what I cut" section, as in Sprint 3 |
| The in-person assessment asks about Sprint 3 work | Medium | The Sprint 3 report is in the repo; the crib (§H-8) names the commits for F14 and F02 |
| Erased-simulator loop takes longer than the human budget | Medium | Run it on day 2, not the last day — the walkthrough is written once and re-run as the demo |
| Date of the Sprint 4 submission is not yet known | Certain | Do the work in the order above (finish features → harden → demo) so a short window cuts the tail, not the features |

---

## 6. Definition of done

- [ ] All the §2 tasks are either **done with their acceptance test passing** or **priced in "what I cut"**
- [ ] The two features (F14 notifications, F02 library) demo live from the real app
- [ ] `bash tools/test-ios.sh` green, and the count written to the Sprint 4 evidence
- [ ] `node tools/check-deployed-rules.js` → **match** (the drift closed)
- [ ] Erased-simulator loop run twice, then once as the demo
- [ ] Accessibility pass: AX3 on every root, 44 pt taps, VoiceOver labels, Reduce Motion
- [ ] `git status` clean and the branch pushed
- [ ] The Sprint 4 report: a **screenshot per screen**, a **commit link under every work item**, rebuilt by
      `tools/build-sprint-pdf.sh sprint-4`, and `tools/check-sprint-pack.sh 4` → **uploadable**
- [ ] The in-person assessment crib written; I can explain every defect fixed this sprint and why a test would not have caught it

---

## 7. Sprint artefacts

- [ ] `goal.md` (this file)
- [ ] `research/submissions/sprint-4-<date>/report.html` + built PDF
- [ ] `assets/` — a fresh screenshot per screen worked on (captured from the final build), the capture commands in `evidence/ui-pass/README.md`
- [ ] `evidence/` — `commits.txt`, `files-changed.txt`, `tests.txt`, `firestore-read.txt`, `deployed-rules.txt` (regenerated with `python3 tools/build-sprint-evidence.py --sprint 4`)
- [ ] `saleh-contribution.md` rows, in the template format

---

## 8. Reading list for day 1 (in order)

1. [`docs/26-SPRINT-EXECUTION-AND-HUMAN-TEST.md`](../../../docs/26-SPRINT-EXECUTION-AND-HUMAN-TEST.md) §6 — the
   Sprint 4 human test (the whole core loop twice from an erased simulator, then once as the demo).
2. [`docs/25-MASTER-TODOLIST.md`](../../../docs/25-MASTER-TODOLIST.md) — the Sprint 3 row and §1.2 (F01/F02/F14).
3. `research/submissions/sprint-3-2026-12-19/README.md` — the Sprint 3 state and what was cut.
4. `docs/09-RISKS-OPEN-QUESTIONS.md` D36/D37 + the open questions still open.
5. `research/sprints/TEMPLATE-goal.md` · `TEMPLATE-contribution.md` — the formats to keep.
