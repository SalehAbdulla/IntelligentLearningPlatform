# F11 — Tutor Content Studio

> **Implementation owner:** M1 Saleh · **Tester:** M3 Tasbeeh (`docs/02` §4, M-G)
> **Design authorship:** **M2 Mohammed** — every J-frame is named `…_Mohammed_202401702`; **the historical F11 code is also M2's** (written before the 23 Nov reassignment) and is preserved, never reattributed.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) Group J · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · dark **"6 · Screens (dark, default)"** · light **"3 · Light screens (archived, out of scope)"** · exports [`docs/design/f11/`](../design/f11/)
> **Status:** 🟡 Handover Prepared — 11 frames verified, **11/11 layer-inspected**, 22 exported — complete (11 dark + 11 light), **runtime NOT RUN**.

## 1. Ownership and access

| Item | Value |
|---|---|
| Current owner / tester | **M1 Saleh** / **M3 Tasbeeh** (`docs/02` line 42; §4 M-G) |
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
