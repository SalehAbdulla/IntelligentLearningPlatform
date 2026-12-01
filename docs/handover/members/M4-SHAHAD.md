# M4 · Shahad Abdulla (`202305767`) — member handover

> **Single entry point for all of M4's work.** Read [doc 19](../../19-FEATURE-MVVM-HANDOVER.md) once, then this file, then the feature file you are working on.
> **Status: handover prepared — no runtime verification has been performed.** Nothing in this batch is "delivered"; every screen is *prepared*, not *verified*.
> **How this reaches you:** through the approved team workflow — Saleh commits and pushes the feature branch, then the PR into `develop`. A handover that exists only on a local disk or an unmerged branch is **not yet available** to members.
> **Ownership is not access:** owning **F08/F09/F10** as developer does not grant merge rights or protected-branch access; **Saleh alone merges into `develop`/`main`.**
> **Registers:** decision status in [doc 20](../../20-DECISION-REGISTER.md) · feature seams in [doc 21](../../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.

## 1. Ownership and testers (verified, `docs/02` §2.3 and §7, 1 Dec 2026)

| Feature | Developer | Group | Designated tester | Screens |
|---|---|---|---|---|
| **F08** Shared Study Folders | **M4** | **M-F** | **M1 Saleh** | I01–I07 (7) |
| **F09** Group Revision Spaces | **M4** | **M-F** | **M1 Saleh** | I08–I14 + M13 (8) |
| **F10** Resource Bookmarking | **M4** | **M-G** | **M2 Mohammed** | I15–I18 + M05 (5) |

> **F02 left your scope on 1 Dec 2026** and returned to **M1 Saleh**, who wrote 21 of its 24 commits.
> **You authored 0 F02 commits**, so you lose no authorship — and **your 21 F02 frames are still yours, still
> named `Shahad_202305767`, and are not renamed.** See the [transition record](../../25-OWNERSHIP-TRANSITION-2026-12-01.md) §3–§4.
> Your development load is now **three features, two groups**.

**Your testing duties (other members' features — `docs/02` §7):**

| Feature | Group | Owner | What you must evidence |
|---|---|---|---|
| **F03** AI Summary & Notes | M-B | M2 Mohammed | grounded generation, provenance chips, quota-exhausted path |
| **F04** Flashcards & Spaced Repetition | M-B | **M2 Mohammed** *(returned to him 1 Dec)* | scheduler correctness, due counts, session summary |
| **F15** AI Study Companion *(shared)* | M-J | M2 + M3 | retrieval grounding, citation accuracy, fallbacks |

**F17 is no longer yours to test** — it moved to M1's **M-H** group on 1 Dec 2026. Three features, none of
them yours, and **you have zero commits in all three**, so these tests **are** authorship-independent
([doc 02 §7.1](../../02-FEATURE-LIST-OWNERSHIP.md)). No substitute reviewer was needed or appointed.

Three features, none of them yours. Write each as a **test log in `research/testing/`** with the pass **and** fail scenario, command output and screenshots. You test none of your own features; M1 and M2 test those.

## 2. Feature handovers and design references

| Feature | Handover | Design references |
|---|---|---|
| F02 | [F02-LIBRARY.md](../F02-LIBRARY.md) — 11 specs, ten steps, C10 storage finding | [`f02/`](../../design/f02/) — **21** PNGs (11 dark + 10 archived light) |
| F08 | [F08-FOLDERS.md](../F08-FOLDERS.md) — 7 canonical specs + 4 supplementary states, ten steps, I06 enforcement finding | [`f08/`](../../design/f08/) — **26** PNGs (7 canonical dark + 6 archived light + 1 join-by-code variant + 4 supplementary states + 5 sample + 3 test harness) |
| F09 | [F09-GROUPS.md](../F09-GROUPS.md) — 9 canonical specs, eight steps, live-quiz truth | [`f09/`](../../design/f09/) — **20** PNGs (9 canonical dark + 7 archived light + 1 members variant + 2 sample + 1 test harness) |
| F10 | [F10-BOOKMARKS.md](../F10-BOOKMARKS.md) — 5 specs, ten steps | [`f10/`](../../design/f10/) — **13** PNGs (5 dark + 4 archived light + 4 variants) |

**65 design references in total.** Light files come from the page Figma titles *"3 · Light screens (archived, out of scope)"* — **reference only, never an approval**.

## 3. Implementation status (source-verified, 2026-11-24)

| Feature | Implemented | Partial | Missing / unlocated |
|---|---|---|---|
| **F02** | C03 source picker (2 sources), C05 extraction (PDFKit, **not OCR**), C06 success (implicit), C07 error, C08 list, C09 text search | C01 courses list, C02 student course detail (both unproven) | **C04** compression (required, unimplemented), **C09** filter sheet, **C10** viewer, **C11** action sheet |
| **F08** | I01 list, I02 detail, I06 permissions (UI + **local** persistence) | I03 create-only sheet, I04 typed-name add, I07 empty state unverified | **I05** invite code (no model field, no store operation) |
| **F09** | I08 list, I09 join (6-char code), I10 board + 3 variants, I11 chat, I12–I14 three states of one sheet | — | **M13** dashboard (no frame, no implementation) |
| **F10** | I15 collections, I16 detail, I17 save sheet, M05 shared search | — | **I18** empty state unverified |

## 4. Remaining implementation tasks

- **F02:** C04 compression **only after an owner decision**; C09's filter sheet; C10 viewer **only after the storage decision** (see §5); C11 unified action sheet routing to existing sheets; confirm C01/C02 by reading `Features/Tutor`.
- **F08:** I05 invite code (blocked on the model decision); I04 classmate picker (blocked on member persistence); I07 empty state; I03 colour/icon/course-link and an edit path; I02 Activity tab decision.
- **F09:** reconnect/resync (`TODO(M4 · F09)` in `LiveQuizSession.swift:16–19`); non-host start test; M13 pending the F07 boundary.
- **F10:** read `CollectionListView` and confirm I18; define the offline badge against what F02 actually keeps.

## 5. Security, persistence and synchronisation limitations (read before demoing)

1. **Materials keep text only.** No PDF bytes, no file path, no re-open after restart (`Material.swift:14–19`, `FileMaterialStore`). A document viewer has nothing to render — **C10's direction is undecided**.
2. **Folders persist locally only.** `FileFolderStore` writes JSON on device; **no server rule is exercised**, and `canAddItems` is a display test, not authorisation. Do not claim per-user enforcement.
3. **Folders have no invite code**; groups do (`StudyGroup.inviteCode`). Do not copy one model onto the other.
4. **Live quiz is not multiplayer.** Your own answering/scoring is real; **other players are simulated deterministically**; sessions are not persisted; resync is a TODO.
5. **No runtime evidence exists** for any M4 screen. Every "implemented" above is source inspection, not a test run.

## 6. Cross-feature dependencies

`Material` is shared with F08/F09/F10 — **changing its shape requires their owners' agreement**. `SharedFolder` is shared with F09. `LiveQuizSession` touches F05 (quiz questions) and F16 (moderation — **out of bounds**). M05 search is **shared**, not exclusively yours. M13 depends on F07's dashboard shell. **Never edit** `Core/Groups/Moderation`.

## 7. Recommended order

**F02 → F08 → F09 → F10.** F02 establishes materials/courses everything else composes; F08 has the largest gap and must land early; F09 reuses F08's board patterns; F10 is smallest and most complete. Adjust only for a verified dependency, and record why.

## 8. Definition of Done (per feature)

Every screen: ① verified frame **or** a recorded "pending design reference" note · ② states covered: loading, empty, success, error, validation, offline · ③ Dark **and** Light · ④ Arabic RTL (mirroring, no clipping) · ⑤ **VoiceOver** pass **and separately** **Dynamic Type at AX5** pass · ⑥ documented **pass** and **fail** scenario demonstrated · ⑦ tests run with quoted output · ⑧ one-file-per-commit plan approved before committing.

**Pass/fail evidence:** screenshots (Dark/Light/Arabic), VoiceOver transcript, AX5 screenshots, test output, and a one-line status per screen: *implemented / partial / deferred / pending design reference*.

## 9. Approval gates

0. **Implementation report first:** exact diff per file, real test output, screenshots, and a per-screen status table — reviewed before anything is staged.
1. **Implementation plan** approved before any code (a table of screen → exists → required change → files).
2. **Diff review** approved before staging.
3. **Commit** only after explicit approval, one file per commit, scope `F02`/`F08`/`F09`/`F10`.
4. **Commit approval and push/PR approval are separate decisions**, each explicit. **Saleh owns merges.**
5. Never commit to `develop` or `main`; never force-push; never rewrite history.

## 10. Master prompt for your Cline agent

```text
You are assisting M4 Shahad on StudyForge: developer of F02, F08, F09, F10; tester of F04, F15, F17.
Work one feature at a time, in this order: F02 → F08 → F09 → F10, unless a verified dependency forces a
change — if so, say why before proceeding.

Read first: docs/19-FEATURE-MVVM-HANDOVER.md §1–§5,§13; docs/handover/members/M4-SHAHAD.md; then the
feature handover in hand; then docs/03 rows for its screens; then its design references under
docs/design/f0x/ (light files are archived — reference only).

Ground rules:
- Feature branch only. Never implement on develop or main. Report branch + HEAD first.
- Never invent a frame, measurement or screen. Where a reference is missing, implement structure and
  logic and mark visuals "pending design reference".
- Reuse Core/Materials, Core/Folders, Core/Groups, Core/Bookmarks and DesignSystem components. To add
  a component, quote file+line proving none covers the case.
- Never touch Core/Groups/Moderation (F16). Never write a second quiz scorer (F05 owns scoring). Never
  restructure Features/Search (shared). Never move or rename Swift files. Never duplicate a service.
- Do not resolve an owner decision. The open ones are: F02 source reduction, F02 compression, F02
  viewer storage, F08 invite-code model, F08 member persistence, F08 I02 Activity tab, F08 server-side authorisation
  scope, F09 resync, F09/F07 M13 boundary,
  F10 offline-badge semantics, F10 M05 wording.
- Feature-Based MVVM: Views/ViewModels/Services/Models per feature; shared services stay in Core;
  tokens and components in DesignSystem; DI through AppContainer.

Per feature: produce screen | exists | required change | deferred | files and WAIT for approval. After
coding, deliver a DETAILED IMPLEMENTATION AND VERIFICATION REPORT: the exact `git diff` for every changed
file, the real test output, screenshots for Dark/Light/Arabic, a VoiceOver transcript, AX5 screenshots,
and a per-screen status table. Verify Dark and Light, Arabic RTL, VoiceOver and Dynamic Type at AX5 as
SEPARATE passes; demonstrate the pass AND the fail scenario; run the feature's tests and paste the real
output; then give a one-file-per-commit plan.

Approval gates — all four, in order, each explicit:
1. implementation plan approved before any code;
2. implementation + verification report and exact diff approved before staging;
3. LOCAL COMMIT approved separately — never commit without it;
4. PUSH and PR approved separately again — never push or open a PR without it.
Never push to `develop` or `main`, never force-push, never rewrite history. Saleh alone merges into
`develop`/`main`; your branches are yours to prepare, not to merge. If you cannot run something, write
"not run" — never imply a pass.

For F04/F15/F17 testing: write research/testing/ logs with pass and fail evidence. Never claim a pass
you did not run. Never claim live multiplayer for F09 — other players are simulated.
```

## Sprint plan — 29 November → 5 December 2026 (final submission 5 Dec)

> **Start today.** Nothing here asks you to rebuild working code (`OWN-19`, `TASK-15`). You own the largest surface;
> finish small and correct rather than broad and broken.

**Your features: F02 · F08 · F09 · F10.** Testing: F04, F15, F17.

| # | Work | Existing id / reference | Reuse (do not recreate) | Decision state |
|---|---|---|---|---|
| 1 | **F02 import pipeline**: supported file imports once, unsupported is refused with a named reason | `T-F02-01` | `ImportMaterialViewModel`, `TextExtractor`, `FileMaterialStore` | none — **start now** |
| 2 | F02 library list + search; empty is not a failed read | `T-F02-02` | `MaterialLibraryView(Model)` | none |
| 3 | **F08 I03b edit folder** — fresh design exists (`2442:57`) | F08 §13 (`I03b`) | `FolderListView` create sheet, `FolderStore.add` | colour/icon + course fields **need a model decision** |
| 4 | **F08 I03c delete-folder confirmation** — fresh design exists (`2446:49`) | F08 §13 (`I03c`) | `FolderStore.delete(id:)` | survival policy **U10 pending** |
| 5 | F08 member permissions persist; owner row locked | `T-F08-02` + §11 `A4` | `FolderDetailView`, `setPermission` | owner-only default `A8` *preliminary* |
| 6 | F08 **I05 invite code**: design is published (`85:1262`), implementation absent | `T-F08-03` — **BLOCKED** | nothing yet | `F08-DC1` Option C **preliminary**; numeric rules **need approval** |
| 7 | F08 access-denied + remove-member states (fresh: `2448:49`, `2449:52`) | §13 + `PR06` | `SFErrorView` / `SFEmptyStateView` | revocation copy **U10** |
| 8 | F09 group join by code, idempotent | `T-F09-01` | `GroupStore`, `GroupListView` | none — **start now** |
| 9 | F09 shared quiz: one accepted answer per participant per question | `T-F09-03` | `SharedQuizViewModel` | host lifecycle **U9** |
| 10 | F10 collections, save sheet, must-revisit persistence | `T-F10-01…03` | `BookmarkStore`, `BookmarkSaveSheet` | none |

**Hard boundaries:** **`Core/Groups/Moderation` is F16 (M5)** — read, never rewrite. **`M05 GlobalSearchView` is F10-canonical** and shared with F02/F08: build it once. **Folder membership does not authorise sharing raw materials** (`PR09`, D24). Never describe folder permissions as *enforced* — per-user authorization is **absent** (`A1–A13` are the contract, not the code).

**Daily objectives:** **29 Nov** items 1 and 8 committed · **30 Nov** items 2 and 9 · **1 Dec** items 3 and 4 · **2 Dec** items 5, 7, 10 · **3 Dec** item 6 **only if** `F08-DC1` rules are approved, else spend the day on regressions · **4 Dec** screenshots, RTL, AX5, demo · **5 Dec** submit.

**Dependencies:** F02 owns the `Material` shape that F03/F04/F05/F15 consume. F08 shares `Core/Folders` with **F09** — agree the item model before changing it. F10's search is consumed by F02/F08. F16 moderation is M5's.

**Pass/fail to demonstrate:** unsupported file → named refusal, no partial record · empty library → empty state, not an error · editing a folder persists after relaunch · deleting asks first and states what survives · a duplicate join adds no second membership · a skipped quiz question still appears in review · must-revisit survives relaunch.

**Evidence:** one commit per file, contribution-log rows with hashes, pasted test output (`FolderStoreTests`, `FolderViewModelTests`). **A working prototype is not a working app** (`TRACE-10`).

**Outside this sprint:** F08 Phase-2 server invitations, F08 per-user authorization enforcement, F09 live realtime backend, F02 PDFKit viewer (impossible under D24), F10 I18 verification.

---

## Design synchronization (M06) — start here

> Appended by the design-sync pass; nothing above changed. This block tells you where the **verified** design
> references for your features live, so a fresh Cline session can start from the repository alone.

| Feature | Verified refs | New frames | Specifications | Handover |
|---|---|---|---|---|
| F02 | 11 | 0 | `docs/design/specifications/f02/` | [F02-LIBRARY](../F02-LIBRARY.md) |
| F08 | 8 | 0 | `docs/design/specifications/f08/` | [F08-FOLDERS](../F08-FOLDERS.md) |
| F09 | 10 | 0 | `docs/design/specifications/f09/` | [F09-GROUPS](../F09-GROUPS.md) |
| F10 | 9 | 0 | `docs/design/specifications/f10/` | [F10-BOOKMARKS](../F10-BOOKMARKS.md) |

**Read these two first, then the handover section named "Verified design synchronization (M06)":**

- [`docs/design/DESIGN-MANIFEST.json`](../../design/DESIGN-MANIFEST.json) — feature → screen → node id → deep link
  → PNG → specification → approval status → conflicts.
- [`docs/design/README.md`](../../design/README.md) — naming conventions, approval semantics, what is **not** published.

**Unchanged and still binding:** your feature lane, your tester assignment and your documented tasks. Design
extraction is **not** approval; D29/D30 stay rejected; a frame that contradicts an approved requirement is listed
as *Figma Update Required* and the requirement wins.

---

## Design gap you must respect — no folder edit/rename/delete design exists (2026-11-29)

The F08 design coverage was re-verified operation by operation. The result is recorded in
[`F08-FOLDERS.md`](../F08-FOLDERS.md) **§13** and it constrains what you may build:

| Operation | Design status |
|---|---|
| Create folder · name field | **VERIFIED DESIGN** — `85:1203` |
| Colour/icon picker · course selector · visibility control | **PARTIALLY DESIGNED** — named in `docs/03`, not implemented |
| **Rename folder · change colour · save changes** | **DESIGN MISSING** |
| **Delete folder · delete confirmation** | **DESIGN MISSING for folders** — the recovered confirmation frame is for **summaries** (F03), not folders |
| Edit existing folder (general) | **UNRESOLVED** — the frame is *named* `Create_Edit`, but neither the doc-03 row nor the code implements an edit path |

**Do not build an edit/delete folder flow from imagination.** Three missing states are specified for review in
§13.4 (`I03b` edit sheet, `I03c` delete confirmation) and they are **not approved**. Before any of them can be
implemented: a scope decision, an approved frame, a model decision (colour/icon + course link), and a survival
policy for members/items on deletion.

**Also unchanged and still binding:** I05's design **is** published (`85:1262`) even though its implementation is
absent, `F08-DC1` Option C is **preliminarily** approved only, and I06's per-user authorization is still absent.
See `F08-FOLDERS.md` §10–§11.

<!-- MEMBER-REFRESH-2026-11-29 -->
## Reconciliation available (2026-11-29)

Feature reconciliation **§15** is now present in all 17 handovers. `docs/SWIFT-FILE-MAPPING.md` indexes **284**
Swift files (49 further files are shared and unassigned; 284 + 49 = 333 = the whole app target) and classes each
row as **`NEXT-STEP`** (the file itself records unfinished work, cited by file:line — **10** files) or
**`NOT ANALYSED`** (the requirement-by-requirement comparison has **not** been made — **274** files).
**`NOT ANALYSED` is not approval and not completeness.** An earlier revision of the same file used
`REUSE`/`COMPLETE`; those classes were **retracted** and must not be used. Read both before writing code.

Unchanged and not negotiable: ownership (`docs/02` + handover §3 only; `docs/22` is not in force), existing
task ids, tester assignments, repository-wide access, and the 68 project rules. Nothing here authorizes
recreating existing working code. `docs/design/ANNOTATION-1070-4-CORRECTION.md` lists the only dangling
repository references. Figma simulation is not implementation evidence.

<!-- FINAL-GATE-MEMBERS -->
## Final guidance (2026-11-29)

**The 10 TODO items in `docs/SWIFT-FILE-MAPPING.md` are evidence-backed tasks, not the remaining backlog.**
A feature with no TODO marker is **not** complete: requirements without a type, screens without a view, and
behaviours that deviate from a rule all produce no marker. Existing requirements, tasks, subtasks and parts
stay in force in full.

**F04:** the TODO at `FlashcardReviewViewModel.swift:119` keeps its historical M2 attribution; current
implementation belongs to **M5**, with M2 consulted on the SM-2 write path. Authorship is never transferred.

**Design status:** `H06 85:1094` is unverified and must be re-exported before use; the four F09 group-creation
frames have **no specification**; `946:30` is unresolved — implement nothing against it. Figma simulation is
not implementation evidence.

## Package 4 roadmap (2026-11-29)

Authority: [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../../IMPLEMENTATION-READINESS-2026-11-29.md) §3. **Assigned features (M4):** F02, F08, F09, F10 — per the authoritative ownership table (doc 02). **Queue items you own:** 2 of the ten. **Implementation order:** F09 presence seam → F09 reconnect/resync → F08 permissions → F02/F10 verification.

Readiness counts (refs / indexed files / pending approvals): F02 11/12/11 · F08 20/8/20 · F09 13/14/13 · F10 9/12/9.

**Do not read** a missing `TODO`, an existing screen, or a green build as completion. The proposed F02/F11/F12 reassignments remain **inactive**; D29 Exam Boost and D30 Study-to-Unlock remain **rejected**; task identifiers in `docs/23` remain **provisional**. For M3 the order above is mandatory: F06 → F07 → F13 → shared F15.

**Actionable breakdown:** the per-feature Tasks/Subtasks/Parts view is [`docs/IMPLEMENTATION-TASKS-2026-11-29.md`](../../IMPLEMENTATION-TASKS-2026-11-29.md) — it names provisional
`docs/23` identifiers where they exist, describes the rest without inventing IDs, and points at the handover

## Requirement-level registers (2026-11-30) — open these first

| Feature | Register | In one line |
|---|---|---|
| **F02** | `F02-LIBRARY.md` **§24** | import is **PDF + pasted text only** (`allowedContentTypes: [.pdf]`); **no image/scan import, no OCR, no compression**; **duplicate resolution is implemented** (text-hash + Replace/Keep both); **`C10` viewer and `C09` filter sheet are absent**; library list/search/empty are built |
| **F08** | `F08-FOLDERS.md` **§14** — **the §13 "DESIGN MISSING" rows are superseded** | **the edit/delete/access-denied/remove-member designs ARE published** (`I03b 2442:57`, `I03c 2446:49`, `I02b 2448:49`, `I06b 2449:52`), classified **`supplementary` states, `usageClass` production**, `PENDING_REVIEW`, **implemented nowhere**. `addMember`/`setPermission`/`removeMember` all exist; **`I05` invite code has no field and no operation**. **Read `canAddItems` (`FolderDetailViewModel:54`): it tests whether *any* member has edit, not whether *you* do** |
| **F09** | `F09-GROUPS.md` **§14** | the 13 published references all have specifications, **and** the four group-creation frames exist as **deferred, unpublished, `design-only`** entries (`950:137`, `2057:470`, `2057:575`, `2084:440`) — no PNG, no spec, no approval; `create(ownerName:)` **does** exist in code, while "who can join"/"course" have no model fields. Join-by-code seam exists (`group(withInviteCode:)`); live quiz is **your answers real, others simulated** with `resync()` missing |
| **F10** | `F10-BOOKMARKS.md` **§14** | collections/detail/save-sheet/M05 search exist; `alreadySaved` prevents duplicates; **`mustRevisit` has no model field** though its frame exists — a requirement gap to record, not to invent |

**Boundaries unchanged:** `Core/Groups/Moderation` is **F16 (M5)** — read, never rewrite. `M05 GlobalSearchView` is built
**once**. Never describe folder permissions as *enforced*. `Material`'s shape is shared with F03/F04/F05/F15 — changing it
needs their owners' agreement.


section holding each acceptance criterion.
