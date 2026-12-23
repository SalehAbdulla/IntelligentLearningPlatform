# 25, Master TODOLIST: the road to a finished app

> **Owner:** Saleh Abdulla · `202300540` · M1 (data, auth, admin + project level) ·
> **Last verified:** 1 Dec 2026 · **Branch:** `feat/F02-firestore-data-layer` · `git status: 0`
>
> This is the single list of what is finished, what is left, and what is blocking it.
> It is written so that either of us can read it cold. Everything ticked below was **measured**,
> and the command that measured it is named beside it.
> Companions: [doc 21 plan](21-FINAL-SPRINT-PLAN.md) · [doc 23 data layer](23-FIRESTORE-AND-REALTIME.md) · [doc 24 integration](24-TEAM-INTEGRATION-STATUS.md).

---

## 0. The graded submissions (this is the hard deadline)

The course assesses **four sprints**. Each sprint is graded **twice**: a **Moodle document** (each student
submits their own) and an **in-person explanation in the first session of the following implementation
week**. Per the tutor's 2 Dec email, **missing either part costs at least 50% of that sprint's grade**, and
the work explained must match the work submitted. The required document contents are mapped item by item in
[`26-SPRINT-EXECUTION-AND-HUMAN-TEST.md`](26-SPRINT-EXECUTION-AND-HUMAN-TEST.md) §8. Two dates are known:
**Sprint 1 due Sat 5 Dec 2026 23:59**, **Sprint 2 due Sat 12 Dec 2026 23:59**.

| | **Sprint 1** | **Sprint 2** | **Sprint 3** | Sprint 4 |
|---|---|---|---|---|
| Due | **Sat 5 Dec 2026, 23:59** | **Sat 12 Dec 2026, 23:59** | **Sat 19 Dec 2026, 23:59 — Moodle only** (no in-person; break 20–26 Dec) | TBC |
| Directory | `research/submissions/sprint-1-2026-12-05/` | `research/submissions/sprint-2-2026-12-12/` | `research/submissions/sprint-3-2026-12-19/` | — |
| PDF | ✅ **built, 12 pages** — `bash tools/build-sprint-pdf.sh sprint-1` | ✅ built, 10 pages | ✅ **built, 24 pages, 26 figures** — `bash tools/build-sprint-pdf.sh sprint-3`; pack check **uploadable** | ⬜ |
| Evidence | ✅ commits, tests, Firestore read, deployed rules | ✅ commits, files, tests, Firestore read, deployed rules | ✅ **72 commits / 90 created / 53 modified** (`--sprint 3`), tests (last recorded 1227/177), Firestore read, deployed rules (**DRIFT** noted) | ⬜ |
| Screenshots | ✅ 4 captured (`assets/`) | ✅ 6 (`assets/`) | ✅ **11 captured 19 Dec 2026** (`assets/` — 5 student roots, tutor Studio/Courses/Review/Profile, Course editor, Admin; per-screen commits listed under each in §2; `evidence/ui-pass/`) | ⬜ |
| In-person assessment | ⬜ rehearse the two features you will defend | ✅ done | n/a — **no in-person for Sprint 3**; may be asked in Sprint 4 | ⬜ |
| Moodle upload | ⬜ | ✅ uploaded | ⬜ **pending** — must be uploaded before Sat 19 Dec 23:59 | ⬜ |

**Sprint 1 content (what I personally did, 29 Nov – 5 Dec):** cloud media (D29), the Firestore data
layer and `materials` (D34), four production defects found and fixed, the deployed-rules guard, and
the documentation set that makes the state auditable. Everything in §1 is fair game for the
assessment because it is mine and I can explain it.

---

## 1. DONE — measured, with the evidence beside it

### 1.1 The app and its features

- [x] **17 of 17 features implemented**, each with its own tests — `docs/02` master table, verified by
      `tools/verify-docs.py` → *"master-table rows: 17, F01..F17 present: True"*
- [x] **1057 tests in 152 suites pass** — `xcodebuild test`, suite log in
      `research/submissions/sprint-1-2026-12-05/evidence/tests.txt`
- [x] **A clean checkout builds** — detached worktree of the committed tree → `BUILD SUCCEEDED`
- [x] **Dark-only theme** landed (D33-era pivot), design-system components `SFTabBar`, `SFBadge`,
      `SFProgressBar`, `AuthFormChrome` now tracked instead of untracked
- [x] **Arabic descoped** (D31): one language, lenient decoder, no dangling keys
- [x] **M3's F06 clock-consistency fix verified and merged** — 951 green in isolation, 973 after merge

### 1.2 My own features (F01, F02, F14)

- [x] **F01 auth, roles, onboarding** — sign-in, verification, role routing, profile gate
- [x] **F01 profile wizard can go backwards** — `ProfileSetupStep.previous`, `goBack()`, Back control
      + accessibility hint, 3 tests (found missing on a device, 29 Nov)
- [x] **F01 only students are gated by the student wizard** — admins/tutors no longer asked
      "How you learn best"
- [x] **F02 library + import** — PDF/paste → on-device extraction → library
- [x] **F02 cloud media (D29)** — `MediaStorageService` port, Cloudinary adapter over `URLSession`,
      in-memory double, runtime config (no secret on the device), best-effort upload on import,
      17 tests across the two suites
- [x] **F02 `materials` in Firestore (D34)** — pure mapper (8 tests), `FirestoreMaterialStore` behind
      the existing protocol, wired in `AppContainer.live()`
- [x] **F02 proven against the live project** — material document read back with `ownerUid`,
      `textHash`, 71 chars inlined, `visibility: private` (`evidence/firestore-read.txt`)
- [x] **F14 notifications** — local notifications, preferences, reminder scheduling

### 1.2a Front-end fidelity — role layouts and the five student roots (15 Dec 2026)

- [x] **Role-accurate shells** — `RoleShellView` routes student → five-tab spine, tutor → `DARK_99`
      card dashboard, admin → `DARK_109` card dashboard, per docs/03 §5's measured statement that
      neither role home has a tab bar. Profile (and sign-out) in every shell's toolbar; a
      "Your study tools" card keeps Library · Study · Progress one tap away. `RoleShellTests`.
- [x] **Tutor tab bar (D35, 19 Dec 2026)** — the tutor now has the student's floating `SFTabBar` (generalised over `SFTabItem`, student bar pixel-identical): **Studio · Courses · [raised Create] · Review · Profile**. The centre **Create** button presents `CourseEditorView(course: nil)` as a sheet; on close the courses reload and the Courses tab is selected. **Review** carries a pending-count badge (hidden at 0, `99+` above 99) fed by a shell-owned `TutorReviewLoader` (one concurrent `reviewItems(courseId:)` per course; pure `TutorReviewAggregation` for grouping / filter / count). Notification targets route per tutor tab (`NotificationTarget.tutorTab`); `RoleShell.tutorCards` → `.tutorTabs`; the **admin stays card-based** and the student spine is untouched. Not tabbed: J08, J10, J09, assignments (not built). `TutorTabTests`, `RoleShellTests`. Studio slimmed: hero · tiles · "Recent courses" carousel (max 5, "See all" → Courses tab) · study tools · DEBUG Development; the full course list (search, Active/Archived, archive swipe) is the Courses tab.
  **D36 (19 Dec 2026):** the plan chip and Subscription row on Profile are student-only — the tutor is an approved provider, not a customer; `ProfileVisibility` + `ProfileVisibilityTests`.
