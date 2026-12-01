# F11 — Tutor Content Studio

> **Implementation owner (from 1 Dec 2026):** **M2 Mohammed** — **returned** to the member who wrote it · **Tester:** M3 Tasbeeh (`docs/02` §2.3, group **M-C**)
> **Design & code authorship:** **M2 Mohammed** — every J-frame is named `…_Mohammed_202401702`; **the historical F11 code is also M2's** (124 of its 162 commits, with 38 by M1). Moving F11 to M2 in Dec 2026 **returned it to its author**; **no frame was renamed and no commit reattributed.** M1's 38 commits remain M1's. The 23 Nov 2026 assignment to M1 is preserved as history.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) Group J · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · dark **"6 · Screens (dark, default)"** · light **"3 · Light screens (archived, out of scope)"** · exports [`docs/design/f11/`](../design/f11/)
> **Status:** 🟡 Handover Prepared — 11 frames verified, **11/11 layer-inspected**, 22 exported — complete (11 dark + 11 light), **runtime NOT RUN**.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §11.
## 1. Ownership and access

| Item | Value |
|---|---|
| Current owner / tester | **M2 Mohammed** / **M3 Tasbeeh** ([doc 02 §2.3](../02-FEATURE-LIST-OWNERSHIP.md), group **M-C** — realigned 1 Dec 2026; was M1 / M3 in group M-G) |
| Reassigned from | **M2 Mohammed**, 23 Nov 2026 (`docs/02` lines 60, 110 — "13 files + 8 test files — **M2**") |
| Repo access | M1 **and** M3 may edit any file (line 68); M1 has `OWNER_MODE=1` |
| UI role gate | `SignedInHomeView.swift:104` `session?.isTutor == true`; comment `:101-102` cites `firestore.rules` `isTutor()` (tutor **or** admin) |
| Server authorization | **Unproven** — UI gating is not enforcement; verify `firestore.rules` separately |

## 2. Screen inventory — 10 screens + 1 variant (390×844 → 2× 780×1688)

| ID | Verified dark frame name | node-id | Light (archived) | Export |
|---|---|---|---|---|
| J01 | `DARK_99_Home_Dashboard_Tutor_Mohammed_202401702` | **85:1948** | `99_…` **1:1400** | [dark](../design/f11/J01_tutor-dashboard_dark_85-1948.png) · [light](../design/f11/J01_tutor-dashboard_light-archived_1-1400.png) |
| J02 | `DARK_100_Tutor_Course_List_Mohammed_202401702` | **950:294** | [light](../design/f11/J02_tutor-course-list_light-archived_1131-2.png) | [J02](../design/f11/J02_tutor-course-list_dark_950-294.png) |
| J03 | `DARK_101_Tutor_Course_Create_Edit_Mohammed_202401702` | **85:2541** | [light](../design/f11/J03_tutor-course-create-edit_light-archived_1-1433.png) | [J03](../design/f11/J03_tutor-course-create-edit_dark_85-2541.png) |
| J04 | `DARK_102_Tutor_Course_Roster_Mohammed_202401702` | **85:2574** | [light](../design/f11/J04_tutor-course-roster_light-archived_1-1463.png) | [J04](../design/f11/J04_tutor-course-roster_dark_85-2574.png) |
| J05 | `DARK_103_Tutor_Material_Publish_Mohammed_202401702` | **85:2615** | [light](../design/f11/J05_tutor-material-publish_light-archived_1-1501.png) | [J05](../design/f11/J05_tutor-material-publish_dark_85-2615.png) |
| J06 | `DARK_104_Tutor_AI_Content_ReviewQueue_Mohammed_202401702` | **85:2644** | [light](../design/f11/J06_tutor-review-queue_light-archived_1-1527.png) | [dark](../design/f11/J06_tutor-review-queue_dark_85-2644.png) |
| J07 | `DARK_105_Tutor_AI_Content_EditApprove_Mohammed_202401702` | **85:2686** | [light](../design/f11/J07_tutor-edit-approve_light-archived_1-1566.png) | [dark](../design/f11/J07_tutor-edit-approve_dark_85-2686.png) |
| J07b | `DARK_105b_Tutor_Reject_Reason_Mohammed_202401702` | **1739:215** | [light](../design/f11/J07b_tutor-reject-reason_light-archived_1742-59.png) | [dark](../design/f11/J07b_tutor-reject-reason_dark_1739-215.png) — layer-inspected (see section 9) |
| J08 | `DARK_106_Tutor_StudentProgress_Detail_Mohammed_202401702` | **815:153** | [light](../design/f11/J08_tutor-student-progress_light-archived_818-217.png) | [J08](../design/f11/J08_tutor-student-progress_dark_815-153.png) |
| J09 | `DARK_107_Tutor_Announcement_Compose_Mohammed_202401702` | **815:214** | [light](../design/f11/J09_tutor-announcement-compose_light-archived_818-263.png) | [J09](../design/f11/J09_tutor-announcement-compose_dark_815-214.png) |
| J10 | `DARK_108_Tutor_Gradebook_Export_Mohammed_202401702` | **950:329** | [light](../design/f11/J10_tutor-gradebook-export_light-archived_1131-38.png) | [J10](../design/f11/J10_tutor-gradebook-export_dark_950-329.png) |

Link form: `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-1948`. Light frames are **reference-only**.

## 3. Visual specification (inspected layers; pt)

**Scale:** 28 title · 22 KPI/sheet · 17 row/CTA · 15 section/button · 14 queue item · 13 chip · 12 meta · 11 `p.N`/confidence.

- **J01** — `Tutor` (28) + `+ Create course` (13); KPI grid `124 Students · 86 Active · 68% Avg mastery · 7 At risk` (22/12); alert `12 items await AI review` (15); `Your courses` (15) with `CS201 · Data Structures / 124 enrolled`, `CS202 · Algorithms / 98 enrolled`.
- **J06** — `AI review queue` (22); chips `12 Pending / Low conf. / All`; rows `Summary — Graphs | p.1-6 | conf 0.81`, `Quiz — Trees | p.12 | 0.64`, `Cards — Sorting | p.3 | 0.72`, `Summary — Complexity | p.9 | 0.58`; bulk `Bulk approve 3 items` (15).
- **J07** — `Review` (22) + `confidence 0.81` (11); `AI draft (editable)` (12) + body (13); `Source · p.1-6` (12) + quote (12); `Approve` / `Edit & approve` / `Reject with reason` (15).
- **J02-J05, J08-J10** - layer-inspected at frame level; see **section 9** for the observed labels, controls and implementation requirements. The earlier docs/03-only summary is superseded.

## 4. Existing code and navigation (branch-qualified)

| Ref | `Features/Tutor` | `Core/Tutor` | Note |
|---|---|---|---|
| `feat/ios-native-polish` @ **`36e6a2e`** | **13** | **9** | `origin/develop` @ **`4a7ab1b`** identical |
| PR **#168** @ **`c68c941`** | **41** | **9** | +28 files, **PR-only** |

**Reachable:** `SignedInHomeView.swift:555` → `TutorDashboardView(container:)`, gated by `isTutor` (`:104`). It is the only wired F11 root on this branch.

**PR-only, and unwired even there:** `TutorStudioHomeView`, `TutorCourseHubView`, `TutorPublishView`, `TutorReviewQueueView`, `TutorGradebookView`, `TutorStudentDetailView`, `StudentCoursesView`, `StudentCourseView` — `git grep` at `c68c941` has **no application entry point**, but the surfaces are **internally connected** at that head: `TutorStudioHomeView.swift:178` -> `TutorCourseHubView`, which mounts `TutorPublishView` (:58), `TutorGradebookView` (:91), `TutorReviewQueueView` (:160) and `TutorStudentDetailView` (:251); `StudentCoursesView.swift:116` -> `StudentCourseView`. Previews only: `TutorStudioHomeView:237`, `TutorCourseHubView:394`, `StudentCoursesView:133`. **Classification:** the studio graph is **internally connected but application-unreachable** because its root has no non-preview call site; `TutorDashboardView` remains the only application-reachable F11 root.. Reachability ≠ definition; none is declared redundant, and the studio architecture is **not** declared canonical (owner decision §7).

**Services:** `Core/Tutor/{Course, CourseStore, FileCourseStore, InMemoryCourseStore, Enrollment, ReviewItem, Announcement, GradebookExporter, CohortSnapshot}`. **Tests:** `TutorDashboardViewModelTests`, `CourseStoreTests`, `CourseEditorViewModelTests`, `CourseDetailViewModelTests`, `CourseCatalogueStoreTests`, `GradebookExporterTests`, `AnnouncementComposeViewModelTests`.

## 5. Business rules and permissions

| Rule | Value |
|---|---|
| Access | Tutor **or** Admin only (`isTutor`); students must never reach J01–J10 — verify the server rule, not just the link |
| Course scope | A tutor sees only courses they own/teach; cross-course access is denied server-side (unverified here) |
| J05 publish | Staged draft → publish; `notify students` is opt-in per publish |
| J06/J07 review | AI items are **not** visible to students before approval; confidence is shown to the tutor, never hidden |
| J07 reject | A reason is **required** (J07b) and recorded; rejection never deletes the source material |
| J08 privacy | Aggregate-first: mastery shown for a student **the tutor teaches**; no cross-cohort comparison |
| J10 export | Exports only the tutor's own courses; CSV (other formats need confirmation) generation is client-side (`GradebookExporter`) |
| J09 audience | Course / group / individual — an individual target must be enrolled |

## 6. States

| Screen | Loading | Empty | Error | Success |
|---|---|---|---|---|
| J01 | KPI skeletons | no courses → `Create course` CTA | retry banner | KPI + alert + rows |
| J02 | row skeletons | `No courses yet` | retry | cards |
| J03 | n/a | validation inline (name/code/term) | save failure inline | dismiss + list refresh |
| J04 | table load | `No students enrolled` + invite | retry | rows |
| J05 | upload progress | no material staged → CTA disabled | publish failure keeps the draft | published toast + list row |
| J06 | list load | `Queue is clear` | retry | rows + bulk bar |
| J07 | item load | n/a | approve/reject failure inline | returns to J06 with the row removed |
| J07b | n/a | reason empty -> confirm disabled | rejection failure preserves the item and displays an error | sheet dismisses, item rejected |
| J08 | chart load | no sessions → `No activity yet` | retry | topic mastery bars + history |
| J09 | n/a | empty body blocked | send failure preserves the draft | sent confirmation |
| J10 | table load | no attempts → empty state | export failure inline | share sheet |

## 7. MVVM mapping (docs/19), owner decisions

Existing files are mapped to the target layers. **No file is moved or renamed**, no folder is created, no `project.pbxproj` change is made, and no wrapper service is invented: everything below already exists on the branch or in PR #168.

| Existing file or type | Current location | Target MVVM layer | Responsibility |
|---|---|---|---|
| TutorDashboardView | Features/Tutor | Views | tutor home; the only application-reachable F11 root |
| TutorDashboardViewModel | Features/Tutor | ViewModels | KPI row and review-alert state |
| CourseEditorView / CourseEditorViewModel | Features/Tutor | Views / ViewModels | J03 create and edit |
| CourseDetailView / CourseDetailViewModel | Features/Tutor | Views / ViewModels | course detail |
| ReviewQueueView / ReviewQueueViewModel | Features/Tutor | Views / ViewModels | J06 review queue |
| ReviewDetailView / ReviewDetailViewModel | Features/Tutor | Views / ViewModels | J07 approve or reject |
| AnnouncementComposeView / AnnouncementComposeViewModel | Features/Tutor | Views / ViewModels | J09 announcement compose |
| CourseColour | Features/Tutor | Models | cover-colour value |
| Course, Enrollment, ReviewItem, Announcement | Core/Tutor | Core domain models | shared domain models |
| CourseStore, FileCourseStore, InMemoryCourseStore | Core/Tutor | Core services | persistence seam |
| GradebookExporter | Core/Tutor | Core services | CSV export for J10 |
| CohortSnapshot | Core/Tutor | Core services | M3 owns the implementation; M1 and M3 both hold repository-wide edit access (not an access exclusion) |
| AppContainer | App | shared | dependency injection and dependency composition |
| TutorStudioHomeView, TutorCourseHubView, TutorPublishView, TutorReviewQueueView, TutorGradebookView, TutorStudentDetailView, StudentCoursesView, StudentCourseView | PR #168 only | unverified until integrated | studio era; internally connected but application-unreachable at c68c941 |

A `Features/Tutor/Services/` layer is justified only if AI review drafting moves into F11 - it does not exist today.

**Decisions for Saleh:** 1. Is the 41-file studio (PR #168) the target, or the 13-file baseline extended? 2. If studio is adopted, wire an entry point (currently none) or keep the dashboard root. 3. J06 source: live F03/F05 output or a static queue? 4. J08 encouragement: a real delivery channel, or logging only - currently unverified either way. 5. Arabic copy: TutorStudio.strings (PR) or L10n (baseline)?

## 8. Acceptance, protocol, starter prompt

**Pass:** tutor signs in → J01 shows 4 KPIs + review alert → J06 → J07 approve → row leaves the queue → J01 alert count drops → J03 creates a course → J05 publishes with notify on → J10 exports CSV containing that course's attempts.
**Fail:** student account → F11 link absent **and** a direct deep link is refused; low-confidence item → still listed under `Low conf.`; reject without a reason → blocked; empty roster → invite CTA, no crash.

**Ten-step protocol:** 1 verify repo/branch/tree → 2 read this file, doc 19 §1–§5, the exports → 3 audit `Features/Tutor` **and** PR #168, listing what already exists → 4 resolve §7 decisions **before** code → 5 map files to the target folders without moving them → 6 implement only approved screens/states → 7 verify role gating and business rules (UI **and** rules) → 8 verify AX5, EN/AR RTL, dark/light → 9 run build + the Tutor suites and quote output (mark NOT RUN where unavailable) → 10 produce the exact diff and **wait** for approval before commit, and again before push/PR. Never push to `develop`/`main`.

> **Starter prompt:** Implement **F11 Tutor Content Studio** in `IntelligentLearningPlatform` (SwiftUI, MVVM). Read `docs/handover/F11-TUTOR.md`, doc 19 §1–§5, and `docs/design/f11/`. F11 code exists on `feat/ios-native-polish` (13 files) and a 41-file studio exists **only** in PR #168 (unwired, M2's work — preserve it, do not reattribute). Audit both, list what is reachable vs defined-but-unwired, resolve the §7 owner decisions, then implement only approved gaps for J01–J10 + J07b with tutor/admin gating, confidence-visible review, required rejection reasons, and `GradebookExporter` for exports. Run build + Tutor tests, report diff/per-screen status/AX5 + EN/AR evidence (mark NOT RUN if unavailable), and never commit or push without separate approvals or to a protected branch.


## 9. Screen detail - J02-J05, J07b, J08-J10 (layer-inspected, dark)

Observed Figma evidence below; implementation requirements are proposed and must not be read as existing behaviour.

| ID | Observed design | Proposed implementation |
|---|---|---|
| J02 | Your courses list in the observed frame: rows CS201 - Data Structures (38 students - 4 published), CS310 - Algorithms (24 - 2), CS101 - Programming I (52 - 6); primary + New course; footer Only courses you teach. | Course rows must show enrolment and published counts from the store; the footer is a permission statement - filter to courses the signed-in tutor teaches. |
| J03 | Create course: Course name (Data Structures), Course code (CS201), Term dates 12 Sep - 20 Dec, Cover colour swatches, Enrolment segmented Open / Code / Approval, Save course. | Validate required fields and term dates; require the end date to follow the start date. Course-code uniqueness and enrolment-mode policies require owner confirmation. Persist approved fields and prevent invalid submissions. |
| J04 | Search students field, Export action, columns Name / Mastery / Active; rows with per-student % and recency (2h ago, 1d ago, 30m ago, 3d ago, 5h ago). | Roster is scoped to the course; mastery and last-active come from progress records; Export CSV is client-side; row tap opens J08. |
| J05 | Publish material: file name Lecture 5 - Graphs.pdf, status Draft - not visible to students, Publish date Mon 12 Oct 09:00, Target cohort All / Group A / Group B, Notify students toggle, Publish. | Draft stays hidden from students until Publish; cohort is required; notify is opt-in per publish; failure keeps the draft. |
| J07b | Reject item sheet: prompt to choose a reason; reasons Inaccurate or wrong, Not supported by the source, Off-topic for this course, Other; Note (optional) with placeholder; Reject item / Cancel. | A reason is mandatory, the note is optional, rejection is recorded and never deletes the source material. |
| J08 | Student header Mohammed A. with At risk chip, course line CS201 - Last active 1d ago, Topic mastery bars (Tree basics 70%, Traversal 60%, Balancing 30%, Complexity 55%), Recent activity (Quiz - Trees 5/10, Flashcards 20 cards 85% recall), privacy line Aggregate-first, Send encouragement, Back to roster. | Only students the tutor teaches; aggregate-first copy must be honoured in data access; encouragement logging and delivery remain unverified. |
| J09 | Announcement: Audience Course / Group / Student, Message with seeded text, Template: Quiz reminder, Schedule send Mon 12 Oct 08:00 with Off toggle, Send now / Cancel. | Audience selection is required; an individual target must be enrolled; scheduling must not claim delivery the app cannot perform. |
| J10 | Export gradebook: FORMAT File type CSV, Include Scores and attempts, SCOPE Course CS201 - Data Structures, Students All 38, From 1 Sep 2026, note that the export contains every attempt, Export CSV, and a footer stating Design-only in this prototype. | The frame itself labels this surface design-only - implement CSV via GradebookExporter only after the owner confirms scope; PDF is not shown in this frame. |

**Observed vs proposed:** Every label quoted above is Figma evidence. Loading, empty and error states are proposed implementation requirements. J10 design-only footer describes the prototype surface, not the absence of export functionality. GradebookExporter already exists; J10 presentation and integration scope require owner confirmation.

## 10. Acceptance matrix - 11 F11 screens and variants

| Screen | Implementation evidence | Navigation | Pass scenario | Failure scenario | Tests |
|---|---|---|---|---|---|
| J01 | TutorDashboardView + ViewModel (reachable SignedInHomeView:555) | root | KPIs and review alert render | student cannot open it | TutorDashboardViewModelTests |
| J02 | unverified - PR #168 only | from J01 | enrolment and published counts shown | tutor sees a course not taught | required |
| J03 | CourseEditorView + ViewModel | from J01 | saves with valid dates | end before start rejected | CourseEditorViewModelTests |
| J04 | unverified | from J01/J02 | search filters roster | out-of-course data requested | required |
| J05 | unverified - scheduling unverified | from J02 | draft hidden until publish | draft visible to students | required |
| J06 | ReviewQueueView + ViewModel | from J01 | items with page and confidence | low-confidence item hidden | required |
| J07 | ReviewDetailView + ViewModel | from J06 | approve removes row | approve fails and row lost | required |
| J07b | unverified - reject sheet absent | sheet from J07 | reason required, item preserved | failed reject drops item without error | required |
| J08 | unverified - bars not radar; encouragement logging unproven | from J04 | topic mastery bars for a taught student | student outside tutor courses shown | required |
| J09 | AnnouncementComposeView + ViewModel | from J01 | send now posts once | un-enrolled individual accepted | AnnouncementComposeViewModelTests |
| J10 | GradebookExporter (CSV verified); frame footer is a prototype note, not proof export is absent | from J01 | CSV scoped to the course | export includes other courses | GradebookExporterTests |

## 11. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F11`. Specifications: `docs/design/specifications/f11/`.

### 11.1 Verified references (11)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| J01 | `85:1948` | `DARK_99_Home_Dashboard_Tutor_Mohammed_202401702` | `J01_tutor-dashboard_dark_85-1948.png` | `5dfe975e1d5b` | `DARK-99-Home-Dashboard-Tutor-Mohammed-202401702__85-1948.json` | canonical | unchanged | — |
| J03 | `85:2541` | `DARK_101_Tutor_Course_Create_Edit_Mohammed_202401702` | `J03_tutor-course-create-edit_dark_85-2541.png` | `0d870156f584` | `DARK-101-Tutor-Course-Create-Edit-Mohammed-202401702__85-2541.json` | canonical | unchanged | — |
| J04 | `85:2574` | `DARK_102_Tutor_Course_Roster_Mohammed_202401702` | `J04_tutor-course-roster_dark_85-2574.png` | `82e0b1e3707c` | `DARK-102-Tutor-Course-Roster-Mohammed-202401702__85-2574.json` | canonical | unchanged | — |
| J05 | `85:2615` | `DARK_103_Tutor_Material_Publish_Mohammed_202401702` | `J05_tutor-material-publish_dark_85-2615.png` | `c864e08eb096` | `DARK-103-Tutor-Material-Publish-Mohammed-202401702__85-2615.json` | canonical | unchanged | — |
| J06 | `85:2644` | `DARK_104_Tutor_AI_Content_ReviewQueue_Mohammed_202401702` | `J06_tutor-review-queue_dark_85-2644.png` | `ed2e4d26e166` | `DARK-104-Tutor-AI-Content-ReviewQueue-Mohammed-202401702__85-2644.json` | canonical | unchanged | — |
| J07 | `85:2686` | `DARK_105_Tutor_AI_Content_EditApprove_Mohammed_202401702` | `J07_tutor-edit-approve_dark_85-2686.png` | `c541e694863d` | `DARK-105-Tutor-AI-Content-EditApprove-Mohammed-202401702__85-2686.json` | canonical | unchanged | — |
| J08 | `815:153` | `DARK_106_Tutor_StudentProgress_Detail_Mohammed_202401702` | `J08_tutor-student-progress_dark_815-153.png` | `fdf3902eb452` | `DARK-106-Tutor-StudentProgress-Detail-Mohammed-202401702__815-153.json` | canonical | unchanged | — |
| J09 | `815:214` | `DARK_107_Tutor_Announcement_Compose_Mohammed_202401702` | `J09_tutor-announcement-compose_dark_815-214.png` | `1205e03df6a8` | `DARK-107-Tutor-Announcement-Compose-Mohammed-202401702__815-214.json` | canonical | unchanged | — |
| J02 | `950:294` | `DARK_100_Tutor_Course_List_Mohammed_202401702` | `J02_tutor-course-list_dark_950-294.png` | `23d3c21675e1` | `DARK-100-Tutor-Course-List-Mohammed-202401702__950-294.json` | canonical | unchanged | — |
| J10 | `950:329` | `DARK_108_Tutor_Gradebook_Export_Mohammed_202401702` | `J10_tutor-gradebook-export_dark_950-329.png` | `5b09ba5fa8e2` | `DARK-108-Tutor-Gradebook-Export-Mohammed-202401702__950-329.json` | canonical | unchanged | — |
| J07b | `1739:215` | `DARK_105b_Tutor_Reject_Reason_Mohammed_202401702` | `J07b_tutor-reject-reason_dark_1739-215.png` | `f2c7ffa799eb` | `DARK-105b-Tutor-Reject-Reason-Mohammed-202401702__1739-215.json` | variant | unchanged | — |

All 11 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 11.2 What changed against the previous design

No new or changed references: all 11 frames are byte-identical.

### 11.3 Task continuation (no new task ids)

This handover records its tasks as table rows without stable ids. They are **unchanged**: this sync adds no task,
subtask or part, and renumbers nothing. Where §11.5 adds a state, extend the existing row that owns the
screen named in the group label.

### 11.4 Implementation guidance (SwiftUI)

- Specifications exist for the review queue and approve screens — use them for the diff view rather than approximating the layout.
- **Preserve:** Tutor dashboard, course list/create/roster, material publish, review queue, edit/approve, reject reason, student progress, announcement and gradebook export.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 11.5 States, navigation and validation

No state, navigation, validation or business rule changed for this feature: the sections above stand as
written. The verified references exist so an agent can measure copy and spacing from the specification
rather than from a screenshot.

### 11.6 Acceptance scenarios for the newly published frames

No new frame requires a new scenario. Re-run the pass/fail scenarios already listed above for this feature.

### 11.7 Unresolved and flagged

- None specific to this feature.
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

---

## 12. Continuation instructions — what to do next, in order

| # | Step | Stop if |
|---|---|---|
| 1 | Read **§4** (existing code and navigation, branch-qualified), **§5** (business rules and permissions), **§7** (MVVM mapping and owner decisions) and **§10** (acceptance matrix) first | you cannot name which branch the file you are reading lives on |
| 2 | Understand what is actually on the branch: **13 files** here, **41 files in PR #168 — M2's historical work**, internally connected but **application-unreachable**. §4 is branch-qualified for exactly this reason; do not assume the PR's code is live | you are extending code that only exists in the PR |
| 3 | **Verify J02 before extending it**: its evidence is recorded as *"unverified — PR #168 only"* (§10). Verification first, extension second | you are building on an unverified screen |
| 4 | **Provenance is fixed and stays fixed:** the J-frames and the historical F11 code are **M2's**; ownership moved to M1 on 23 Nov 2026 and **no attribution is rewritten**. Design authorship is M2's — do not redesign a frame | a redesign feels easier than implementing the frame |
| 5 | Reuse `TutorDashboardView`, `CourseEditorView`, `CourseRosterView`, `MaterialPublishView`, `GradebookExportView`, `ReviewQueueView`, `TutorStudentProgressView`, `AnnouncementComposeView` | a second tutor surface is being created |
| 6 | Enforce §5's permissions: a **student must not reach** any tutor screen, and a draft is **invisible until published** | a gate is only visual and not enforced |
| 7 | Verify per §10: dashboard KPIs, one approve/edit/reject cycle with a recorded reason, a scheduled announcement not delivered early, and a CSV export matching the on-screen gradebook row for row | the export and the screen disagree |

**Cross-feature boundary:** grades and mastery shown here come from **F05/F07** (C-05); courses are shared with
**F02** (C-02). F11 presents them and reimplements neither. The Batch 04 proposals for F11 (`docs/23`
§T-F11-*) remain **provisional and unapplied** — and their `implementationOwner` field still names **M1**, the
owner of record; it would change only if `docs/22` is formally approved.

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
4. **Existing implementation and history.** **32 files indexed** · **2 rows are `NEXT-STEP`**, but both are tagged `TODO(M2 · F15)` (`AITier.swift:114`, `PromptTemplates.swift:22`) and are counted as **F15** work — **F11 itself declares 0 markers** · **30 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`; the 13 files it called "COMPLETE" contained no marker at all. `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 21 references are live-verified for this
   feature (0 production, 10 sample, 0 test-only, 11 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `J01` | `85:1948` | canonical / unclassified | PENDING_REVIEW | `J01_tutor-dashboard_dark_85-1948.png` | `DARK-99-Home-Dashboard-Tutor-Mohammed-202401702__85-1948.json` |
| `J02` | `950:294` | canonical / unclassified | PENDING_REVIEW | `J02_tutor-course-list_dark_950-294.png` | `DARK-100-Tutor-Course-List-Mohammed-202401702__950-294.json` |
| `J03` | `85:2541` | canonical / unclassified | PENDING_REVIEW | `J03_tutor-course-create-edit_dark_85-2541.png` | `DARK-101-Tutor-Course-Create-Edit-Mohammed-202401702__85-2541.json` |
| `J04` | `85:2574` | canonical / unclassified | PENDING_REVIEW | `J04_tutor-course-roster_dark_85-2574.png` | `DARK-102-Tutor-Course-Roster-Mohammed-202401702__85-2574.json` |
| `J05` | `85:2615` | canonical / unclassified | PENDING_REVIEW | `J05_tutor-material-publish_dark_85-2615.png` | `DARK-103-Tutor-Material-Publish-Mohammed-202401702__85-2615.json` |
| `J06` | `85:2644` | canonical / unclassified | PENDING_REVIEW | `J06_tutor-review-queue_dark_85-2644.png` | `DARK-104-Tutor-AI-Content-ReviewQueue-Mohammed-202401702__85-2644.json` |
| `J07` | `85:2686` | canonical / unclassified | PENDING_REVIEW | `J07_tutor-edit-approve_dark_85-2686.png` | `DARK-105-Tutor-AI-Content-EditApprove-Mohammed-202401702__85-2686.json` |
| `J07b` | `1739:215` | variant / unclassified | PENDING_REVIEW | `J07b_tutor-reject-reason_dark_1739-215.png` | `DARK-105b-Tutor-Reject-Reason-Mohammed-202401702__1739-215.json` |
| `J08` | `815:153` | canonical / unclassified | PENDING_REVIEW | `J08_tutor-student-progress_dark_815-153.png` | `DARK-106-Tutor-StudentProgress-Detail-Mohammed-202401702__815-153.json` |
| `J09` | `815:214` | canonical / unclassified | PENDING_REVIEW | `J09_tutor-announcement-compose_dark_815-214.png` | `DARK-107-Tutor-Announcement-Compose-Mohammed-202401702__815-214.json` |
| `J10` | `950:329` | canonical / unclassified | PENDING_REVIEW | `J10_tutor-gradebook-export_dark_950-329.png` | `DARK-108-Tutor-Gradebook-Export-Mohammed-202401702__950-329.json` |
| `SAMPLE_F11_ai-review-complexity` | `2460:501` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_ai-review-complexity-dark-2460-501.png` | `DARK-F11-AIReview-Complexity-SAMPLE__2460-501.json` |
| `SAMPLE_F11_ai-review-sorting` | `2460:487` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_ai-review-sorting-dark-2460-487.png` | `DARK-F11-AIReview-Sorting-SAMPLE__2460-487.json` |
| `SAMPLE_F11_ai-review-trees` | `2460:467` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_ai-review-trees-dark-2460-467.png` | `DARK-F11-AIReview-Trees-SAMPLE__2460-467.json` |
| `SAMPLE_F11_bulk-approval-pending` | `2462:467` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_bulk-approval-pending-dark-2462-467.png` | `DARK-F11-BulkApproval-Pending-SAMPLE__2462-467.json` |
| `SAMPLE_F11_course-roster-cs101` | `2458:476` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_course-roster-cs101-dark-2458-476.png` | `DARK-F11-CourseRoster-CS101-SAMPLE__2458-476.json` |
| `SAMPLE_F11_course-roster-cs310` | `2458:467` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_course-roster-cs310-dark-2458-467.png` | `DARK-F11-CourseRoster-CS310-SAMPLE__2458-467.json` |
| `SAMPLE_F11_student-progress-casey` | `2457:650` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_student-progress-casey-dark-2457-650.png` | `DARK-F11-StudentProgress-Casey-SAMPLE__2457-650.json` |
| `SAMPLE_F11_student-progress-jamie` | `2457:528` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_student-progress-jamie-dark-2457-528.png` | `DARK-F11-StudentProgress-Jamie-SAMPLE__2457-528.json` |
| `SAMPLE_F11_student-progress-morgan` | `2457:467` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_student-progress-morgan-dark-2457-467.png` | `DARK-F11-StudentProgress-Morgan-SAMPLE__2457-467.json` |
| `SAMPLE_F11_student-progress-riley` | `2457:589` | variant / sample | PENDING_REVIEW | `SAMPLE_F11_student-progress-riley-dark-2457-589.png` | `DARK-F11-StudentProgress-Riley-SAMPLE__2457-589.json` |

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

    Unfinished today: `AIProvider.swift`, `AIRouter.swift`, `AITier.swift`, `GeminiCloudProvider.swift`, `PromptTemplates.swift`, `AnnouncementComposeView.swift`, `AnnouncementComposeViewModel.swift`, `CourseDetailView.swift` ….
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

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F11**: **21** reference entries (**10** canonical, **0** design-only), **21** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **32** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **F11 declares no marker of its own**; two of its indexed files carry `TODO(M2 · F15)` markers that count under F15, and the remaining 30 files are `NOT ANALYSED`. Owner and pending decisions are in the readiness document §1 and §4.


## 14. Implementation register — requirement-level audit (2026-11-30)

**Identifier status.** F11 has **no authoritative task identifier**; `docs/23`'s `T-F11-01…05` are **not activated**.
Units are keyed on screen code. **Design caution:** **10 of F11's 21 references are `sample` usage**
(`SAMPLE_F11_student-progress-*`, `SAMPLE_F11_course-roster-*`, `SAMPLE_F11_ai-review-*`,
`SAMPLE_F11_bulk-approval-pending`) — they show *populated examples*, not new screens; do not build a screen per sample.
**Runtime `NOT RUN`.**

### `J01` tutor dashboard · **IMPLEMENTED-UNVERIFIED**
`TutorDashboardView` (4 funcs) + `TutorDashboardViewModel` (7) + `TutorDashboardViewModelTests`. This is the
**reachable** F11 surface (M2's historical `Tutor Studio` graph in PR #168 is *internally connected but
application-unreachable* — its root has no non-preview entry point; preserved, never reattributed).

### `J02` course list · **PARTIAL — evidence unverified**
`Core/Tutor/Course.swift`, `CourseStore` (10 funcs), `FileCourseStore`/`InMemoryCourseStore` (12 each). The handover's
`J02` evidence is recorded as **unverified**; the list itself is wired from the dashboard. **Read `CourseDetailView`
before extending `C01`/`C02`** (F02's course screens are served from here).

### `J03`/`J05` course editor and material publish · **IMPLEMENTED-UNVERIFIED**
`CourseEditorViewModel.swift` — `save() async -> Bool` (`:105`), `draftCourse()` (`:122`) assembling the `Course` in one
step, mode labelling (`:94`), and the stated rule that a save with no explanation *"is the single most common dead end in
a form"*. **Required validation:** **end-before-start must be refused before the write** (M1's sprint item 9) — confirm
it is in `draftCourse()`/`save()`, and if it is missing add it **there**, not in the view.
**Blocked by `U6`** (who may change enrolment mode) for the *enrolment* row only.

### `J04` course roster · **IMPLEMENTED-UNVERIFIED** (`Enrollment`, `EnrollmentStatus`, `CourseStore`)
Entry mode is chosen at creation (design); `U6` leaves roster-sync semantics open.

### `J06` review queue · **PARTIAL**
`ReviewQueueViewModel.swift` — bulk approve **is implemented with a confirmation summary**
(`bulkConfirmTitle()` `:86`, `bulkConfirmBody` `:90`, `approveAll()` `:107`) rather than a silent background action, which
is exactly the hazard `docs/02` §6 names. **`U7` (bulk-approval eligibility) is open** — the *path* exists; the
*eligibility rule* does not.

### `J07` approve / edit / reject · **IMPLEMENTED-UNVERIFIED**
`ReviewDetailViewModel.swift` — `rejectReason` (`:29`) **required only on a rejection**, `ruleViolation` for fixable
errors (`:34`), `approve()`/`editAndApprove()`/`reject()` (`:99–101`), and the file states the difference between an
in-app rule violation and the same rule refused by `firestore.rules`.
**Pass:** a rejection records exactly one reason; an empty reason is refused **before** the write. **Fail:** a rejection
with no reason reaches the store.

### `J07b` reject-reason sheet · **IMPLEMENTED-UNVERIFIED** (`1739:215`)

### `J08` cohort progress · **MISSING** (frame `815:153`; 4 `sample` variants). **Rule:** mastery comes from
**F05/F07 (C-05)** — the tutor view must **read**, never recompute. `Core/Tutor/CohortSnapshot.swift` exists as the
aggregation seam.

### `J09` announcement compose · **IMPLEMENTED-UNVERIFIED**
`AnnouncementComposeViewModel` (5) + `Announcement`/`AnnouncementAudience`/`AnnouncementTemplate`. **`U8`** (scheduling
window, delivery contract) is open: compose may be built, **delivery must not be claimed**.

### `J10` gradebook export · **IMPLEMENTED-UNVERIFIED**
`Core/Tutor/GradebookExporter.swift` (`GradebookColumn`, 3 funcs) + `GradebookExporterTests`. **Rule:** export with no
data is a refused/empty state, not an empty file presented as a report.

**Preserve:** `ReviewItem`/`ReviewDecision` semantics, M2's historical authorship of the Tutor code, and the **single**
AI pipeline (`Core/AI`). **Never** edit `Core/AI/AITier.swift` or `PromptTemplates.swift` for F11 — those two markers are
**F15** work (`TODO(M2 · F15)`) even though the files sit in this index.

**Not inspected:** the eight `Features/Tutor` view bodies, `CohortSnapshot` internals, `GradebookExporter` internals.