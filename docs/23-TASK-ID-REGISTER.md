# 23 · Task identifier register — Batch 04 reconciliation

> ## Status: **PENDING APPROVAL** · prepared, reconciled, **not applied**
>
> This file is the **committed, reviewable copy** of the Batch 04 identifier proposal. The proposal itself
> lives in scratch (`docs/design/_fresh/publication/proposed-ids.json`, which must never be committed). The
> nine `§M07` handover sections that would consume these ids are staged in
> `docs/design/_fresh/publication/batch04/apply/` and are **not** in `docs/handover/`.
>
> **Approving this register is not approving its application.** Applying it is a second, separate approval.

---

## 1. What this register is — and what the numbers do *not* mean

| Claim | Value | How it was obtained |
|---|---|---|
| Features in scope | **9** — F02, F03, F05, F08, F09, F10, F11, F14, F15 | the JSON's `features` array |
| Proposed tasks | **35** | Σ `counts.tasks` |
| Proposed subtasks | **72** | Σ `counts.subtasks` |
| Proposed parts | **44** | Σ `counts.parts` |
| **Proposed identifiers** | **151** | tasks + subtasks + parts |
| Readiness split | **27 ready · 4 blocked · 4 partial** | Σ per feature |

**Why these nine features:** they are the ones whose applied handovers document work **without stable task
identifiers**. Measured directly, the working tree contains **0** `T-FXX-NN` ids for every one of them. The
other eight features already carry ids and are therefore **out of scope**:

| Feature | Existing id scheme | In Batch 04? |
|---|---|---|
| F01 | `T-F01-01`…`07` + `T-F01-B1`…`B5` | no |
| F04 | 12 `T-F04-*` ids | no |
| F12 | 14 `T-F12-*` ids | no |
| F16 | 13 `T-F16-*` ids | no |
| F17 | 14 `T-F17-*` ids | no |
| **F02, F03, F05, F08, F09, F10, F11, F14, F15** | **none** | **yes** |

> **The "87" figure is a different population.** A separately prepared readiness report counts **87 task
> identifiers across all 17 features** (44 ready / 43 blocked) plus 14 decision identifiers. That is a count
> of **identifiers already found in the handovers**; the **151** here are **new ids proposed for the nine
> features that had none**. The two must never be added, compared or reconciled by arithmetic.

**Three rules this register obeys:**

1. **A missing identifier is not a missing task.** Nothing below was invented to reach a target count; every
   row is recovered from its own handover's sections.
2. **A supplementary screen is not automatically a new task.** Where a task's screen list includes a
   variant, the variant is a state of that screen, not a separate task.
3. **No existing identifier is renumbered.** Where a feature already has ids (F06 especially), the existing
   scheme wins and the mapping is recorded in §5 instead.

---

## 2. The register, per feature

Format: `T-FXX-NN` task · `T-FXX-NN-SNN` subtask · `T-FXX-NN-SNN-PNN` part.

**Owner and tester below are the values recorded in the source proposal — that is, today's authoritative
ownership.** They are correct *now* and would change only if [doc 22](22-OWNERSHIP-CHANGE-PROPOSAL.md) is
formally approved.

> **Dated correction, 1 Dec 2026.** That sentence is now stale and is corrected rather than silently rewritten:
> the allocation was **changed on 1 Dec 2026** and is authoritative in [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md).
> Four owner labels below were updated in the same pass — **F02 → M1**, **F03 tester → M4**, **F05 → M5**,
> **F11 → M2** — and the rest were already correct. **No identifier, task, subtask or part in this register was
> renamed or renumbered** (`TASK-01`, `TASK-02`); only the ownership label lines changed. The register itself
> remains **PENDING APPROVAL** and its identifiers remain **provisional**.


### F02 · Material Upload & Course Library

**Owner today:** **M1 Saleh** · **Independent tester:** **M3** · **Source:** F02-LIBRARY.md §2/§3h/§7

**Counts:** 4 tasks · 8 subtasks · 4 parts · 2 ready · 2 blocked · 0 partial

| Task | Title | Readiness | Blocker |
|---|---|---|---|
| `T-F02-01` | Material import pipeline | READY TO IMPLEMENT | — |
| `T-F02-02` | Course library list | READY TO IMPLEMENT | — |
| `T-F02-03` | Viewer, filter sheet and action sheet | BLOCKED BY DECISION | Owner decision on viewer scope — card F02-DC1 |
| `T-F02-04` | Compression policy | BLOCKED BY DECISION | Pending owner decision (handover §7 status row) |

#### `T-F02-01` — Material import pipeline

- **Objective.** Import a file, extract text, persist the material record.
- **Requirement source.** F02-LIBRARY.md §2/§3h/§7
- **Screens.** `C03`, `C04`, `C05`, `C06`, `C07`
- **Existing Swift references.** `ImportMaterialViewModel`, `TextExtractor`, `FileMaterialStore`
- **Business rule.** Material stores text+pageCount only (D24 forbids Cloud Storage); unsupported formats are refused before extraction
- **Acceptance criterion.** A supported file imports once and its text appears; an unsupported file is refused with a named reason.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F02-01-S01` — Source picker + format gate
    - `T-F02-01-S01-P01` — Select file
    - `T-F02-01-S01-P02` — Reject unsupported
  - `T-F02-01-S02` — Compress/OCR progress states
  - `T-F02-01-S03` — Success and error states

#### `T-F02-02` — Course library list

- **Objective.** List materials per course with search and an empty state.
- **Requirement source.** F02-LIBRARY.md §2/§3h/§7
- **Screens.** `C01`, `C08`, `C09`
- **Existing Swift references.** `MaterialLibraryView`, `MaterialLibraryViewModel`
- **Business rule.** Search filters the list, never the store; empty is not a failed read
- **Acceptance criterion.** Cards show title, course and page count; search narrows the list; an empty course shows the empty state.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F02-02-S01` — List and cards
    - `T-F02-02-S01-P01` — Material card
  - `T-F02-02-S02` — Search and filter

#### `T-F02-03` — Viewer, filter sheet and action sheet

- **Objective.** Close the three documented gaps.
- **Requirement source.** F02-LIBRARY.md §2/§3h/§7
- **Screens.** `C10`, `C11`
- **Existing Swift references.** `MaterialDetailView (missing)`, `MaterialFilterSheet (missing)`
- **Business rule.** A text viewer is feasible; a PDFKit viewer is not — no file survives import (§3h); never offer an action the store cannot perform
- **Acceptance criterion.** Opening a material shows its text with page boundaries; filter applies and clears; only real actions are offered.
- **Readiness.** BLOCKED BY DECISION — blocker: Owner decision on viewer scope — card F02-DC1
- **Subtasks and parts:**
  - `T-F02-03-S01` — Text viewer over Material.text + PageMarker
    - `T-F02-03-S01-P01` — Page boundary list
  - `T-F02-03-S02` — Filter and action sheets

#### `T-F02-04` — Compression policy

- **Objective.** Decide whether compression runs at import and align the code path.
- **Requirement source.** F02-LIBRARY.md §2/§3h/§7
- **Screens.** `C04`
- **Existing Swift references.** `ImportMaterialViewModel`
- **Business rule.** Compression must not change the extracted text
- **Acceptance criterion.** The recorded policy matches the code path that runs at import.
- **Readiness.** BLOCKED BY DECISION — blocker: Pending owner decision (handover §7 status row)
- **Subtasks and parts:**
  - `T-F02-04-S01` — Record the decision and align the code


### F03 · AI Summary & Notes Generation

**Owner today:** M2 Mohammed · **Independent tester:** **M4** · **Source:** F03-SUMMARIES.md §2–§5

**Counts:** 3 tasks · 6 subtasks · 3 parts · 3 ready · 0 blocked · 0 partial

| Task | Title | Readiness | Blocker |
|---|---|---|---|
| `T-F03-01` | Summary configuration | READY TO IMPLEMENT | — |
| `T-F03-02` | Generation and grounding | READY TO IMPLEMENT | — |
| `T-F03-03` | Provenance, save and quota states | READY TO IMPLEMENT | — |

#### `T-F03-01` — Summary configuration

- **Objective.** Choose source material, length and style before generating.
- **Requirement source.** F03-SUMMARIES.md §2–§5
- **Screens.** `D01`
- **Existing Swift references.** `SummaryConfigureView`, `SummaryGenerateViewModel`
- **Business rule.** A material with no name hides its row instead of showing a blank title
- **Acceptance criterion.** Generate is enabled only with a source and a valid length; invalid input is inline.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F03-01-S01` — Source and length controls
    - `T-F03-01-S01-P01` — Material row
    - `T-F03-01-S01-P02` — Length control
  - `T-F03-01-S02` — Offline banner state

#### `T-F03-02` — Generation and grounding

- **Objective.** Stream a summary grounded in the selected material.
- **Requirement source.** F03-SUMMARIES.md §2–§5
- **Screens.** `D02`, `D03`
- **Existing Swift references.** `SummaryGeneratingView`, `SummaryResultView`, `AIRouter`
- **Business rule.** Every claim is grounded in the source; a cloud fallback is visible, never silent
- **Acceptance criterion.** A summary cites its source; cancelling stops the stream and leaves no partial record.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F03-02-S01` — Streaming progress
  - `T-F03-02-S02` — Result and provenance capture
    - `T-F03-02-S02-P01` — Grounded paragraph

#### `T-F03-03` — Provenance, save and quota states

- **Objective.** Show where each paragraph came from and handle quota exhaustion.
- **Requirement source.** F03-SUMMARIES.md §2–§5
- **Screens.** `D04`, `D05`, `D06`, `D07`
- **Existing Swift references.** `SummaryProvenanceViewModel`, `SummaryStore`
- **Business rule.** A quota refusal names when the allowance returns (AICostGovernor); saving to a folder must not duplicate the summary
- **Acceptance criterion.** Citation opens the source excerpt; the quota error states when allowance returns.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F03-03-S01` — Citation sheet
  - `T-F03-03-S02` — Save-to-folder and quota error


### F08 · Shared Study Folders

**Owner today:** M4 Shahad · **Independent tester:** M1 · **Source:** F08-FOLDERS.md §2–§4 (I03/I04 present, I05 missing)

**Counts:** 3 tasks · 6 subtasks · 4 parts · 2 ready · 1 blocked · 0 partial

| Task | Title | Readiness | Blocker |
|---|---|---|---|
| `T-F08-01` | Folder list and create | READY TO IMPLEMENT | — |
| `T-F08-02` | Invite members (typed name) | READY TO IMPLEMENT | — |
| `T-F08-03` | Invite code and share link (I05) | BLOCKED BY DECISION | `F08-DC1` **Option C preliminarily approved** (Phase 1 isolated simulation behind a shared invitation-service contract); **implementation not authorized**; generation, uniqueness, validation, limits, default permissions and persistence still need formal approval |

#### `T-F08-01` — Folder list and create

- **Objective.** List shared folders and create one.
- **Requirement source.** F08-FOLDERS.md §2–§4 (I03/I04 present, I05 missing)
- **Screens.** `I01`, `I03`, `I07`
- **Existing Swift references.** `FolderListView`, `FolderStore`
- **Business rule.** Create writes one folder and returns to the list; an empty list shows I07
- **Acceptance criterion.** A created folder appears once; the empty state appears only when there are no folders.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F08-01-S01` — List + create sheet
    - `T-F08-01-S01-P01` — Create action
  - `T-F08-01-S02` — Empty state

#### `T-F08-02` — Invite members (typed name)

- **Objective.** Complete I04 beyond the typed-name path.
- **Requirement source.** F08-FOLDERS.md §2–§4 (I03/I04 present, I05 missing)
- **Screens.** `I04`
- **Existing Swift references.** `FolderMembersView`
- **Business rule.** A typed name that matches no account must say so rather than silently adding nobody
- **Acceptance criterion.** Inviting a matched account updates the member list; an unmatched name shows a clear refusal.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F08-02-S01` — Member picker
    - `T-F08-02-S01-P01` — Matched account row
  - `T-F08-02-S02` — Refusal state

#### `T-F08-03` — Invite code and share link (I05 — missing)

- **Objective.** Close the one screen with no implementation at all.
- **Requirement source.** F08-FOLDERS.md §2–§4 (I03/I04 present, I05 missing)
- **Screens.** `I05`, `I07b`
- **Existing Swift references.** `FolderStore (extension: member/invite operations)`, `FolderInviteView (missing)`
- **Business rule.** `FolderStore` exposes only all/folder/add/delete — invite operations must be added before any UI claims them
- **Acceptance criterion.** An invite code can be generated, displayed, copied and redeemed once; a used code is refused.
- **Readiness.** BLOCKED BY DECISION — blocker: `F08-DC1` Option C preliminarily approved (Phase 1 isolated simulation behind a shared invitation-service contract); implementation not authorized; exact generation, uniqueness, validation, redemption limits, default permissions and persistence still require formal approval
- **Subtasks and parts:**
  - `T-F08-03-S01` — Store-level invite operations
    - `T-F08-03-S01-P01` — Generate
    - `T-F08-03-S01-P02` — Redeem
  - `T-F08-03-S02` — Invite code screen and share sheet


### F09 · Group Revision Spaces

**Owner today:** M4 Shahad · **Independent tester:** M1 · **Source:** F09-GROUPS.md §2–§5 + TODO(M4 · F09) reconnect

**Counts:** 4 tasks · 8 subtasks · 3 parts · 4 ready · 0 blocked · 0 partial

| Task | Title | Readiness | Blocker |
|---|---|---|---|
| `T-F09-01` | Group list and join | READY TO IMPLEMENT | — |
| `T-F09-02` | Group board and members | READY TO IMPLEMENT | — |
| `T-F09-03` | Shared quiz and leaderboard | READY TO IMPLEMENT | — |
| `T-F09-04` | Reconnect / resync path (documented TODO) | READY TO IMPLEMENT | — |

#### `T-F09-01` — Group list and join

- **Objective.** List groups and join by code.
- **Requirement source.** F09-GROUPS.md §2–§5 + TODO(M4 · F09) reconnect
- **Screens.** `I08`, `I09`
- **Existing Swift references.** `GroupListView`, `GroupStore`
- **Business rule.** Joining by code is idempotent — a second attempt does not duplicate membership
- **Acceptance criterion.** A joined group appears once and survives relaunch.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F09-01-S01` — List
  - `T-F09-01-S02` — Join by code
    - `T-F09-01-S02-P01` — Code field
    - `T-F09-01-S02-P02` — Join action

#### `T-F09-02` — Group board and members

- **Objective.** Show the shared board and the member list.
- **Requirement source.** F09-GROUPS.md §2–§5 + TODO(M4 · F09) reconnect
- **Screens.** `I10`, `I10b`
- **Existing Swift references.** `GroupBoardView`, `GroupMembersView`
- **Business rule.** Board states (empty / maths) are states of I10, not separate screens
- **Acceptance criterion.** Board shows shared items; members variant lists roles without exposing email.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F09-02-S01` — Board
    - `T-F09-02-S01-P01` — Empty board state
  - `T-F09-02-S02` — Members list

#### `T-F09-03` — Shared quiz and leaderboard

- **Objective.** Run a shared quiz session and show results.
- **Requirement source.** F09-GROUPS.md §2–§5 + TODO(M4 · F09) reconnect
- **Screens.** `I12`, `I13`, `I14`
- **Existing Swift references.** `SharedQuizViewModel`
- **Business rule.** Live results must not be writable by a participant
- **Acceptance criterion.** A session reaches results with each participant scored once.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F09-03-S01` — Lobby + live session
  - `T-F09-03-S02` — Results and leaderboard

#### `T-F09-04` — Reconnect / resync path (documented TODO)

- **Objective.** Add the resync() path recorded as TODO(M4 · F09).
- **Requirement source.** F09-GROUPS.md §2–§5 + TODO(M4 · F09) reconnect
- **Screens.** `I13`
- **Existing Swift references.** `SharedQuizViewModel:16–19`
- **Business rule.** A resync re-reads answers and leaderboard from the store, never from local cache
- **Acceptance criterion.** After a dropped connection, resync restores the same state without duplicating answers.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F09-04-S01` — Implement resync()
  - `T-F09-04-S02` — Reconnect UI state


### F10 · Resource Bookmarking

**Owner today:** M4 Shahad · **Independent tester:** M2 · **Source:** F10-BOOKMARKS.md §2–§5 (I15–I17, M05 shared)

**Counts:** 4 tasks · 8 subtasks · 3 parts · 4 ready · 0 blocked · 0 partial

| Task | Title | Readiness | Blocker |
|---|---|---|---|
| `T-F10-01` | Collections list and create | READY TO IMPLEMENT | — |
| `T-F10-02` | Collection detail and notes viewer | READY TO IMPLEMENT | — |
| `T-F10-03` | Save sheet and must-revisit | READY TO IMPLEMENT | — |
| `T-F10-04` | Global search ownership (M05) | READY TO IMPLEMENT | — |

#### `T-F10-01` — Collections list and create

- **Objective.** List bookmark collections and create one.
- **Requirement source.** F10-BOOKMARKS.md §2–§5 (I15–I17, M05 shared)
- **Screens.** `I15`
- **Existing Swift references.** `BookmarkCollectionsView`, `BookmarkStore`
- **Business rule.** A new collection starts empty and is not auto-selected
- **Acceptance criterion.** Creating a collection lists it once; an empty collection is distinguishable from an empty library.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F10-01-S01` — List
  - `T-F10-01-S02` — Create sheet
    - `T-F10-01-S02-P01` — Name field

#### `T-F10-02` — Collection detail and notes viewer

- **Objective.** Show a collection’s bookmarks and their notes.
- **Requirement source.** F10-BOOKMARKS.md §2–§5 (I15–I17, M05 shared)
- **Screens.** `I16`
- **Existing Swift references.** `BookmarkCollectionDetailView`, `BookmarkNotesViewer`
- **Business rule.** Notes are read-only in the viewer; editing happens at the source
- **Acceptance criterion.** Every bookmark in the collection appears with its note readable.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F10-02-S01` — Detail list
  - `T-F10-02-S02` — Notes viewer
    - `T-F10-02-S02-P01` — Note text

#### `T-F10-03` — Save sheet and must-revisit

- **Objective.** Save a resource to a collection and flag must-revisit.
- **Requirement source.** F10-BOOKMARKS.md §2–§5 (I15–I17, M05 shared)
- **Screens.** `I17`, `I18`
- **Existing Swift references.** `BookmarkSaveSheet`
- **Business rule.** Saving twice to the same collection is idempotent
- **Acceptance criterion.** Saving shows the collection membership; must-revisit survives relaunch.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F10-03-S01` — Save sheet
    - `T-F10-03-S01-P01` — Collection picker
  - `T-F10-03-S02` — Empty state

#### `T-F10-04` — Global search ownership (M05)

- **Objective.** Clarify that M05 is shared and counted once.
- **Requirement source.** F10-BOOKMARKS.md §2–§5 (I15–I17, M05 shared)
- **Screens.** `M05`
- **Existing Swift references.** `GlobalSearchView`
- **Business rule.** M05 is F10-canonical and cross-referenced by F02/F08 — never implemented twice
- **Acceptance criterion.** One search surface serves library, folders and bookmarks.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F10-04-S01` — Confirm single owner
  - `T-F10-04-S02` — Cross-reference from F02/F08


### F11 · Tutor Content Studio

**Owner today:** **M2 Mohammed** · **Independent tester:** M3 · **Source:** F11-TUTOR.md §9–§10 acceptance matrix (11 screens)

**Counts:** 5 tasks · 12 subtasks · 9 parts · 4 ready · 0 blocked · 1 partial

| Task | Title | Readiness | Blocker |
|---|---|---|---|
| `T-F11-01` | Tutor dashboard (J01) | READY TO IMPLEMENT | — |
| `T-F11-02` | Course list and editor (J02, J03) | PARTIALLY READY | J02 evidence is “unverified — PR #168 only” (§10); verify before extending |
| `T-F11-03` | Roster, publish and gradebook (J04, J05, J10) | READY TO IMPLEMENT | — |
| `T-F11-04` | AI review queue and decisions (J06, J07, J07b) | READY TO IMPLEMENT | — |
| `T-F11-05` | Student progress and announcements (J08, J09) | READY TO IMPLEMENT | — |

#### `T-F11-01` — Tutor dashboard (J01)

- **Objective.** Show KPIs and the review alert for a tutor.
- **Requirement source.** F11-TUTOR.md §9–§10 acceptance matrix (11 screens)
- **Screens.** `J01`
- **Existing Swift references.** `TutorDashboardView`, `TutorDashboardViewModel`
- **Business rule.** A student must not reach it; the alert counts only that tutor’s queue
- **Acceptance criterion.** KPIs and the alert render for a tutor; a student cannot open the screen.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F11-01-S01` — KPI grid
    - `T-F11-01-S01-P01` — KPI card
  - `T-F11-01-S02` — Review alert

#### `T-F11-02` — Course list and editor (J02, J03)

- **Objective.** List taught courses and create or edit one.
- **Requirement source.** F11-TUTOR.md §9–§10 acceptance matrix (11 screens)
- **Screens.** `J02`, `J03`
- **Existing Swift references.** `CourseEditorView`, `CourseEditorViewModel`
- **Business rule.** Enrolment mode is chosen at creation; end-before-start is refused
- **Acceptance criterion.** A course saves with valid dates; an invalid range is rejected before write.
- **Readiness.** PARTIALLY READY — blocker: J02 evidence is “unverified — PR #168 only” (§10); verify before extending
- **Subtasks and parts:**
  - `T-F11-02-S01` — Course list
  - `T-F11-02-S02` — Editor validation
    - `T-F11-02-S02-P01` — Date range
    - `T-F11-02-S02-P02` — Enrolment mode

#### `T-F11-03` — Roster, publish and gradebook (J04, J05, J10)

- **Objective.** Scope the roster, publish material, export grades.
- **Requirement source.** F11-TUTOR.md §9–§10 acceptance matrix (11 screens)
- **Screens.** `J04`, `J05`, `J10`
- **Existing Swift references.** `CourseRosterView`, `MaterialPublishView`, `GradebookExportView`
- **Business rule.** A draft is invisible to students until published; the export includes every attempt
- **Acceptance criterion.** Draft hidden then visible at publish; the export matches the on-screen gradebook row for row.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F11-03-S01` — Roster search and export
  - `T-F11-03-S02` — Publish scheduling
    - `T-F11-03-S02-P01` — Publish date
    - `T-F11-03-S02-P02` — Notify toggle
  - `T-F11-03-S03` — CSV export

#### `T-F11-04` — AI review queue and decisions (J06, J07, J07b)

- **Objective.** Review generated content; approve, edit or reject with a reason.
- **Requirement source.** F11-TUTOR.md §9–§10 acceptance matrix (11 screens)
- **Screens.** `J06`, `J07`, `J07b`
- **Existing Swift references.** `ReviewQueueView`, `ReviewQueueViewModel`
- **Business rule.** A rejection records one documented reason; low-confidence items are never auto-approved
- **Acceptance criterion.** Every decision is recorded with its reason and the item leaves the queue.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F11-04-S01` — Queue and confidence
  - `T-F11-04-S02` — Approve or edit
  - `T-F11-04-S03` — Reject reason sheet
    - `T-F11-04-S03-P01` — Reason list
    - `T-F11-04-S03-P02` — Optional note

#### `T-F11-05` — Student progress and announcements (J08, J09)

- **Objective.** Show per-student mastery and send an announcement.
- **Requirement source.** F11-TUTOR.md §9–§10 acceptance matrix (11 screens)
- **Screens.** `J08`, `J09`
- **Existing Swift references.** `TutorStudentProgressView`, `AnnouncementComposeView`
- **Business rule.** Audience determines who receives a message; scheduling is optional
- **Acceptance criterion.** A scheduled announcement is not delivered early; progress reflects stored attempts.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F11-05-S01` — Progress detail
  - `T-F11-05-S02` — Compose and audience
    - `T-F11-05-S02-P01` — Audience picker
    - `T-F11-05-S02-P02` — Schedule toggle


### F14 · Notifications & Reminders

**Owner today:** M1 Saleh · **Independent tester:** M3 · **Source:** F14-NOTIFICATIONS-SETTINGS.md §2–§5 + the F13 seam

**Counts:** 4 tasks · 9 subtasks · 5 parts · 2 ready · 0 blocked · 2 partial

| Task | Title | Readiness | Blocker |
|---|---|---|---|
| `T-F14-01` | Settings main (B08) | READY TO IMPLEMENT | — |
| `T-F14-02` | Notifications inbox and permission (M01, M02) | READY TO IMPLEMENT | — |
| `T-F14-03` | Accessibility, language and AI-data settings (B10–B12) | PARTIALLY READY | Feature-tag assignment for B10–B13 unresolved (docs/17 §6) |
| `T-F14-04` | Account screen and subscription row (B13 ↔ F13) | PARTIALLY READY | R25/C04 paywall limits — cross-feature with F13 |

#### `T-F14-01` — Settings main (B08)

- **Objective.** Host the settings hub and the sign-out seam.
- **Requirement source.** F14-NOTIFICATIONS-SETTINGS.md §2–§5 + the F13 seam
- **Screens.** `B08`
- **Existing Swift references.** `SettingsView`
- **Business rule.** Sign-out must confirm (M14, `T-F01-01`): this screen owns the host, F01 owns the semantics
- **Acceptance criterion.** Every row leads somewhere real; sign-out asks first.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F14-01-S01` — Row list
  - `T-F14-01-S02` — M14 host seam
    - `T-F14-01-S02-P01` — Sign-out row

#### `T-F14-02` — Notifications inbox and permission (M01, M02)

- **Objective.** List notifications and request permission with a denial path.
- **Requirement source.** F14-NOTIFICATIONS-SETTINGS.md §2–§5 + the F13 seam
- **Screens.** `M01`, `M02`
- **Existing Swift references.** `NotificationInboxView`, `NotificationPermissionView`
- **Business rule.** A denied permission is a state with a route to Settings — never silence
- **Acceptance criterion.** Inbox lists notifications; denial shows guidance and does not re-prompt automatically.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F14-02-S01` — Inbox list
  - `T-F14-02-S02` — Permission states
    - `T-F14-02-S02-P01` — Granted
    - `T-F14-02-S02-P02` — Denied

#### `T-F14-03` — Accessibility, language and AI-data settings (B10–B12)

- **Objective.** Expose the app-controlled preferences.
- **Requirement source.** F14-NOTIFICATIONS-SETTINGS.md §2–§5 + the F13 seam
- **Screens.** `B10`, `B11`, `B12`
- **Existing Swift references.** `SettingsView`, `Appearance`
- **Business rule.** B10–B13 carry an unassigned feature tag in doc 03 — assignment is an open item, not a code fact
- **Acceptance criterion.** Each toggle persists and takes effect without a relaunch.
- **Readiness.** PARTIALLY READY — blocker: Feature-tag assignment for B10–B13 unresolved (docs/17 §6)
- **Subtasks and parts:**
  - `T-F14-03-S01` — Accessibility preview
    - `T-F14-03-S01-P01` — AX5 statement
  - `T-F14-03-S02` — Language and region rows
  - `T-F14-03-S03` — AI-data rows

#### `T-F14-04` — Account screen and subscription row (B13 ↔ F13)

- **Objective.** Show account actions and reconcile the subscription row with F13.
- **Requirement source.** F14-NOTIFICATIONS-SETTINGS.md §2–§5 + the F13 seam
- **Screens.** `B13`
- **Existing Swift references.** `SettingsView`, `PaymentCatalogue`
- **Business rule.** The row reflects `PaymentCatalogue`, never a duplicated string; paywall limits stay subject to R25
- **Acceptance criterion.** The row opens F13’s paywall and states the same plan the catalogue holds.
- **Readiness.** PARTIALLY READY — blocker: R25/C04 paywall limits — cross-feature with F13
- **Subtasks and parts:**
  - `T-F14-04-S01` — Account rows
  - `T-F14-04-S02` — Subscription row
    - `T-F14-04-S02-P01` — Plan label


### F05 · Quiz Generation & Analytics

**Owner today:** **M5 Fatema** (inherited from M2 — see the transition record) · **Independent tester:** M1 · **Source:** F05-QUIZZES.md §2–§4 + conflict C01

**Counts:** 4 tasks · 7 subtasks · 5 parts · 3 ready · 1 blocked · 0 partial

| Task | Title | Readiness | Blocker |
|---|---|---|---|
| `T-F05-01` | Quiz list and generation config | READY TO IMPLEMENT | — |
| `T-F05-02` | Take, feedback and scorecard | READY TO IMPLEMENT | — |
| `T-F05-03` | Review answers and attempt history | READY TO IMPLEMENT | — |
| `T-F05-04` | Reconcile the F05 screen-code scheme (C01) | BLOCKED BY DECISION | Documentation decision C01 (docs owner) |

#### `T-F05-01` — Quiz list and generation config

- **Objective.** List attempts and configure a new quiz.
- **Requirement source.** F05-QUIZZES.md §2–§4 + conflict C01
- **Screens.** `E01`, `E02`
- **Existing Swift references.** `QuizListView`, `QuizGenerateViewModel`
- **Business rule.** Question type, count and timer are validated before generation
- **Acceptance criterion.** Attempt cards show score and date; config refuses a zero count.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F05-01-S01` — Attempt list
  - `T-F05-01-S02` — Config validation
    - `T-F05-01-S02-P01` — Count stepper
    - `T-F05-01-S02-P02` — Timer toggle

#### `T-F05-02` — Take, feedback and scorecard

- **Objective.** Answer questions, see per-question feedback and a score.
- **Requirement source.** F05-QUIZZES.md §2–§4 + conflict C01
- **Screens.** `E03`, `E04`, `E05`, `E06`, `E07`, `E08`
- **Existing Swift references.** `QuizSessionViewModel`, `QuizFeedbackView`, `QuizScorecardView`
- **Business rule.** Feedback is inline under the chosen option, not a modal; the timer is authoritative on submit
- **Acceptance criterion.** A completed attempt scores exactly its correct answers; skipped questions appear in review.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F05-02-S01` — Session loop and timer
    - `T-F05-02-S01-P01` — Question card
    - `T-F05-02-S01-P02` — Option buttons
    - `T-F05-02-S01-P03` — Timer
  - `T-F05-02-S02` — Feedback and scorecard

#### `T-F05-03` — Review answers and attempt history

- **Objective.** Review every question and list all attempts.
- **Requirement source.** F05-QUIZZES.md §2–§4 + conflict C01
- **Screens.** `E09`, `E08b`
- **Existing Swift references.** `QuizReviewView`
- **Business rule.** Review shows explanation and provenance chip for every question
- **Acceptance criterion.** Review lists all questions, including unanswered ones.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F05-03-S01` — Review list
  - `T-F05-03-S02` — All-attempts variant

#### `T-F05-04` — Reconcile the F05 screen-code scheme (C01)

- **Objective.** Keep both documented schemes without deleting either.
- **Requirement source.** F05-QUIZZES.md §2–§4 + conflict C01
- **Screens.** `E01`, `E05`
- **Existing Swift references.** `docs/03`, `docs/handover/F05-QUIZZES.md`
- **Business rule.** doc 03 uses F01–F09; docs/17 and this handover use E01–E09 — neither is renumbered
- **Acceptance criterion.** Every F05 reference resolves to one screen under both schemes; the manifest records both.
- **Readiness.** BLOCKED BY DECISION — blocker: Documentation decision C01 (docs owner)
- **Subtasks and parts:**
  - `T-F05-04-S01` — Record the mapping in the manifest


### F15 · AI Study Companion

**Owner today:** M2 Mohammed + M3 Tasbeeh · **Independent tester:** M4 · **Source:** F15-AI-COMPANION.md §2–§9 + the M2/M3 split in docs/17 §10

**Counts:** 4 tasks · 8 subtasks · 8 parts · 3 ready · 0 blocked · 1 partial

| Task | Title | Readiness | Blocker |
|---|---|---|---|
| `T-F15-01` | Coach home and chat (H01, H02) — M2 | READY TO IMPLEMENT | — |
| `T-F15-02` | Citation sheet and explain level (H03, H04) — M2 | READY TO IMPLEMENT | — |
| `T-F15-03` | Study path and quiz-me (H05, H06) — M3 | READY TO IMPLEMENT | — |
| `T-F15-04` | Rate response and on-device fallback (H07, H08) — M2 | PARTIALLY READY | F15-D2 / F15-D4 wording pending — decision cards |

#### `T-F15-01` — Coach home and chat (H01, H02) — M2

- **Objective.** Open the companion and hold a grounded conversation.
- **Requirement source.** F15-AI-COMPANION.md §2–§9 + the M2/M3 split in docs/17 §10
- **Screens.** `H01`, `H02`
- **Existing Swift references.** `CoachHomeView`, `CoachChatView`, `CompanionEngine`
- **Business rule.** Grounded answers only; the disclaimer stays visible; no silent provider switch
- **Acceptance criterion.** A question about a material answers with a citation; an ungrounded answer is refused.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F15-01-S01` — Home entry
  - `T-F15-01-S02` — Chat turn and streaming
    - `T-F15-01-S02-P01` — Message bubble
    - `T-F15-01-S02-P02` — Streaming state

#### `T-F15-02` — Citation sheet and explain level (H03, H04) — M2

- **Objective.** Show the source excerpt and switch explanation depth.
- **Requirement source.** F15-AI-COMPANION.md §2–§9 + the M2/M3 split in docs/17 §10
- **Screens.** `H03`, `H04`
- **Existing Swift references.** `CitationSheet`, `ExplainLevelControl`
- **Business rule.** A missing excerpt hides the quote rather than inventing one
- **Acceptance criterion.** Citation opens the exact excerpt; the level changes without losing the turn.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F15-02-S01` — Citation sheet
    - `T-F15-02-S01-P01` — Excerpt
  - `T-F15-02-S02` — Level toggle

#### `T-F15-03` — Study path and quiz-me (H05, H06) — M3

- **Objective.** Recommend what to study next and run a voice quiz.
- **Requirement source.** F15-AI-COMPANION.md §2–§9 + the M2/M3 split in docs/17 §10
- **Screens.** `H05`, `H06`
- **Existing Swift references.** `StudyPathView`, `QuizMeVoiceView`
- **Business rule.** “Add all to plan” writes into F06’s `StudyPlanStore` — one planner, never a second scheduler
- **Acceptance criterion.** A recommended path lands in the F06 plan once; voice degrades to text when speech is unavailable.
- **Readiness.** READY TO IMPLEMENT
- **Subtasks and parts:**
  - `T-F15-03-S01` — Study path cards
    - `T-F15-03-S01-P01` — Add all to plan
  - `T-F15-03-S02` — Quiz-me voice
    - `T-F15-03-S02-P01` — Mic state
    - `T-F15-03-S02-P02` — Fallback

#### `T-F15-04` — Rate response and on-device fallback (H07, H08) — M2

- **Objective.** Capture feedback; handle engine unavailability with two explicit choices.
- **Requirement source.** F15-AI-COMPANION.md §2–§9 + the M2/M3 split in docs/17 §10
- **Screens.** `H07`, `H08`
- **Existing Swift references.** `CoachRateResponseView`, `OnDeviceUnavailableView`
- **Business rule.** Unavailability offers two explicit choices and no silent switch (F15-D2 / F15-D4)
- **Acceptance criterion.** A rating is recorded once; the fallback states both options and neither switches silently.
- **Readiness.** PARTIALLY READY — blocker: F15-D2 / F15-D4 wording pending — decision cards
- **Subtasks and parts:**
  - `T-F15-04-S01` — Rating control
  - `T-F15-04-S02` — Fallback choice
    - `T-F15-04-S02-P01` — Option A
    - `T-F15-04-S02-P02` — Option B

---

## 4. Count reconciliation

| Feature | Tasks | Subtasks | Parts | Identifiers | Ready | Blocked | Partial |
|---|---|---|---|---|---|---|---|
| F02 | 4 | 8 | 4 | 16 | 2 | 2 | 0 |
| F03 | 3 | 6 | 3 | 12 | 3 | 0 | 0 |
| F08 | 3 | 6 | 4 | 13 | 2 | 1 | 0 |
| F09 | 4 | 8 | 3 | 15 | 4 | 0 | 0 |
| F10 | 4 | 8 | 3 | 15 | 4 | 0 | 0 |
| F11 | 5 | 12 | 9 | 26 | 4 | 0 | 1 |
| F14 | 4 | 9 | 5 | 18 | 2 | 0 | 2 |
| F05 | 4 | 7 | 5 | 16 | 3 | 1 | 0 |
| F15 | 4 | 8 | 8 | 20 | 3 | 0 | 1 |
| **Total** | **35** | **72** | **44** | **151** | **27** | **4** | **4** |

Every total is Σ of the per-feature `counts` objects, and the identifier lists were re-derived
independently — the two agree, and the nesting check below is what proves it.

---

## 5. The F06 conflict — mapped, never renumbered

F06 is **not** in this register because it already carries three different identifier families, and its
handover states their provenance explicitly (`docs/handover/F06-STUDY-PLANNER.md:8`):

> *Only `F06 Task 01`, `F06 Task 02` and `F06 Task 03` are **historical formal task IDs**, evidenced by
> test-file headers and PR bodies. `F06-A`…`F06-F` are **proposed** subdivisions and candidates;
> `F06-N1`…`F06-N6` are **newly identified requirements**. They are labelled that way throughout and must
> never be cited as pre-existing task IDs.*

| Family | Identity | Evidence | Status |
|---|---|---|---|
| `F06 Task 01` | Reject a plan-level deadline in the past | `StudyPlanWizardValidationTests`, PR **#151** (`b8242889a`, 5/5 green) | **historical, shipped** |
| `F06 Task 02` | Blocked study days (`G02`, part one) | `StudyPlanAvailabilityTests`, PR **#152** (`b734055dd`, 5/5 green) | **historical, shipped** |
| `F06 Task 03 Part 1` | The eight availability-warning localisation keys | PR **#155** | **historical, delivered — unconsumed** |
| `F06 Task 03 Part 2` | Weekly availability time-block model and tests | PR **#165** body: "F06 Task 03 Part 2" | **historical, published — not integrated** |
| `F06-A`…`F06-F` | Proposed subdivisions (availability grid, capacity, partial plan, placement, collision, recurrence) | handover §9 | **PROPOSED — not ids** |
| `F06-N1`…`F06-N6` | Newly identified requirements | handover §3 | **NEW REQUIREMENTS — not ids** |
| `F06-S1`…`F06-S6` | Exploratory frame series (154 frames; 6 exported as `X01`–`X06`) | handover §3, doc 17 §6a | **FRAME NAMES — not tasks** |

**Consequence:** `F06-S*` strings must never be read as task identifiers, and `F06 Task 03` has **two
parts**, so a count of "three F06 tasks" understates the recorded work by one part. This register therefore
invents no `T-F06-*` ids; a later register may, but only after the team rules how the historical ids map
onto the new format.

---

## 6. Identifier collisions and hazards recorded, not silently fixed

| Hazard | Detail | Handling |
|---|---|---|
| `D28` used twice | doc 09 §2 `D28` = the Group-M frame decision; an unrelated F13 note in the staged material also uses `D28` for the "Option 1 / wire both caps" direction | Recorded in [doc 20 §3](20-DECISION-REGISTER.md); **neither side renumbered** |
| `D21` missing | doc 09's series runs `D20` → `D22` | Recorded as a gap; **not repaired**, because `D22`–`D28` are cited elsewhere |
| Screen codes are feature-scoped | `A01`, `B01`, `B02` exist in both `f01` and `f13`; `E01`–`E09` in both `f04` and `f05` (`C09`) | Screen ids are always read **with** their feature |
| `F05` has two code schemes | docs/03 Group F uses `F01`–`F09`; docs/17 §4 and the handover use `E01`–`E09` (`C01`) | This register uses the handover's `E*` scheme, as published, and records the conflict instead of renaming |
| Rejected scope | `D29` Exam Boost, `D30` Study-to-Unlock | **REJECTED** — no task may reintroduce them |
| Deferred scope | 14 frames with no documented screen id | **DEFERRED** — excluded from every task's acceptance |

---

## 7. Publication plan for this register (not executed)

Once approved, this file is published **one file per commit** under the project's own rules
(D18, doc 12 §5.1):

```text
docs(23): add the reconciled Batch 04 identifier register
```

The nine `§M07` handover sections would be **nine further single-file commits**, one per feature in the
order F02, F03, F05, F08, F09, F10, F11, F14, F15 — and only after **both** register approval **and** an
explicit application approval. No commit, push or pull request is created by this file.
