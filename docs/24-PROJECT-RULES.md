# 24 · Project Rules — Consolidated Revision 1.0

> ## Status: **PRELIMINARILY APPROVED by Tasbeeh** · formal team approval remains separate
>
> **Agents and members must not read "approved" here as *team-approved*, *implemented* or *tested*.** Each of
> those is a separate status with its own evidence, tracked in [doc 20](20-DECISION-REGISTER.md) §2.
>
> **Provenance.** This revision **consolidates previously discussed and preliminarily approved project
> decisions**. It is **not** represented as a verbatim recovery of unavailable historical rule wording — the
> original numbered texts were never available inside this repository, and this file is the first
> repository-resident statement of them.
>
> **Scope:** F01–F17 · M-A–M-J · all five members · existing and future tasks, subtasks and parts · design
> references · implementation handovers · testing · contribution evidence.

---

## 1. Authority, and how to use this file

**This is the single destination for the project's numbered rules.** The rule statements live here **once**.
Every other document that needs them points here; none of them restates them, which is what keeps the
project from developing two subtly different rulebooks.

| Concern | Authority |
|---|---|
| Rule statements (`OWN`, `TASK`, `TRACE`, `FC`) | **this file** |
| Ownership and tester assignments | [doc 02](02-FEATURE-LIST-OWNERSHIP.md) |
| Decision wording and rationale | [doc 09](09-RISKS-OPEN-QUESTIONS.md) |
| Decision and approval **status** | [doc 20](20-DECISION-REGISTER.md) |
| Cross-feature contracts | [doc 21](21-CROSS-FEATURE-CONTRACTS.md) |
| Proposed ownership change (**not in force**) | [doc 22](22-OWNERSHIP-CHANGE-PROPOSAL.md) |
| Task identifiers, existing and provisional | [doc 23](23-TASK-ID-REGISTER.md) |
| Design evidence | [`design/TRACEABILITY-INDEX.md`](design/TRACEABILITY-INDEX.md) |
| Handover standard and required fields | [doc 19](19-FEATURE-MVVM-HANDOVER.md) |
| Git workflow and attribution | [doc 12](12-GIT-WORKFLOW.md) |

**House rules for using this file**

1. A rule **constrains**; it does not authorize. Nothing here grants permission to edit, commit, push or
   merge — those remain separate approvals (§E, `FC-20`).
2. Where a rule and an approved requirement disagree, **the requirement wins and the conflict is recorded**,
   not silently resolved (`§E`).
3. This file never restates a decision. It cites [doc 20](20-DECISION-REGISTER.md).
4. Overlapping historical prose elsewhere is **kept** — see §5. A rule that duplicates existing reasoning
   points at it; it does not delete it.

---

## 2. The rule register — 68 statements

### A. Ownership and Historical Contribution Integrity (`OWN-01` … `OWN-20`)

**`OWN-01` — Preserve Feature Identity.** Preserve the original F01–F17 feature identifiers. Ownership
reassignment must not create, remove, or renumber features.

**`OWN-02` — Preserve Consolidated Groups.** Preserve M-A–M-J and their existing feature membership. Any
structural change requires formal approval and verification against university assessment requirements.

> **Dated amendment, 1 Dec 2026 — this rule is ENGAGED and NOT YET SATISFIED.** A structural change to group
> membership *was* made: eight of the ten labels changed contents ([doc 25 §3](25-OWNERSHIP-TRANSITION-2026-12-01.md)).
> The rule's two conditions divide cleanly:
> - **"formal approval"** — **PARTIAL.** M3 Tasbeeh Saeed confirmed the allocation on 1 Dec 2026 as the intended
>   baseline, and that confirmation is recorded ([doc 25](25-OWNERSHIP-TRANSITION-2026-12-01.md) header). It is
>   **not** unanimous team approval and must not be read as one.
> - **"verification against university assessment requirements"** — **OUTSTANDING.** No such verification exists.
> **The rule is therefore amended in force only to the extent of recording what happened; its requirement stands.**
> Closing it needs the team leader's written confirmation ([doc 25 §11](25-OWNERSHIP-TRANSITION-2026-12-01.md)
> items 1–2). **Not closed by this amendment.**

**`OWN-03` — Current Development Responsibility.** Maintain an explicit record of the member currently
responsible for continuing each feature. Distinguish approved assignments from proposed assignments.

**`OWN-04` — Proposed Ownership Redistribution.** Record the proposed redistribution as follows:

- M1 Saleh: F01, F02, F14.
- M2 Mohammed: F03, F05, F11, shared F15.
- M3 Tasbeeh: F06, F07, F13, shared F15.
- M4 Shahad: F08, F09, F10, F12.
- M5 Fatema: F04, F16, F17.

The proposal is not in force until formally approved.

> **Dated amendment, 1 Dec 2026 — this rule's list is SUPERSEDED as a "proposal" and now differs from what was
> adopted.** The rule text above is preserved verbatim, but read it against the outcome:
> **M2 no longer takes F05** (he takes **F04** instead), **M4 no longer takes F12** (it stays with M5), and
> **M5 therefore holds F05, F12, F16, F17**. Adopted position:
> **M1** F01, F02, F14 · **M2** F03, F04, F11, shared F15 · **M3** F06, F07, F13, shared F15 ·
> **M4** F08, F09, F10 · **M5** F05, F12, F16, F17. Authority: [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md);
> mapping: [doc 25 §3](25-OWNERSHIP-TRANSITION-2026-12-01.md). **The clause "not in force until formally approved"
> remains only partly satisfied — see the `OWN-02` amendment above.** This rule was **not** rewritten to match
> the outcome; the divergence is recorded deliberately.

**`OWN-05` — Independent Testing.** Preserve existing independent testing assignments unless formally
changed. A member must not be represented as the independent tester of a feature for which that member is an
implementation owner.

**`OWN-06` — Group-Level Responsibility.** Record the proposed multi-developer arrangements for M-B and M-H.
Obtain Saleh's confirmation of their compatibility with university requirements before authoritative
reassignment.

> **Dated amendment, 1 Dec 2026 — this rule is MOOT, not satisfied.** Under the adopted allocation **M-B is
> F03 + F04 (M2 only)** and **M-H is F05 + F17 (M5 only)** — **neither has two developers**, so the
> multi-developer question this rule asks to have confirmed no longer applies to them. **M-J (F15) remains the
> only shared group** and is governed by `OWN-07`. **Saleh's confirmation was never obtained and is not claimed.**
> A *different* structural question replaces it — M1 holding a single development group — which is recorded in
> [doc 25 §8](25-OWNERSHIP-TRANSITION-2026-12-01.md) and needs the confirmation described in `OWN-02` above.

**`OWN-07` — Shared Feature Ownership.** F15 remains a shared feature between Mohammed and Tasbeeh. Preserve
each member's actual implementation scope and document shared contracts and coordination responsibilities.

**`OWN-08` — Original Design Authorship.** Preserve original Figma design authorship, frame attribution, and
historical design evidence independently of current implementation ownership.

**`OWN-09` — Original Implementation Authorship.** Preserve the actual authorship of existing code, models,
views, services, tests, and other implementation contributions.

**`OWN-10` — Git History Protection.** Never rewrite, delete, reattribute, revert, or recreate historical
commits merely because ownership or future responsibility changes.

**`OWN-11` — Historical Contribution Records.** Preserve previous pull requests, sprint evidence,
contribution logs, implementation reports, and other legitimate historical records.

**`OWN-12` — Ownership Is Not Edit Access.** Implementation responsibility, independent testing, design
authorship, commit authorship, and repository editing access are separate concepts.

**`OWN-13` — Repository Owner Access.** Preserve Saleh's repository-wide owner access across F01–F17. Do not
introduce feature-lane restrictions that prevent legitimate repository-owner responsibilities.

**`OWN-14` — Project-Wide Editing Access.** Preserve Tasbeeh's existing project-wide editing access across
F01–F17. Editing access does not grant permission to bypass scope, approval, or protected-branch safeguards.

**`OWN-15` — Actual Documentation Authorship.** Attribute documentation additions, corrections, design
documentation, handover preparation, and other contributions to the member who actually performed them,
regardless of the feature's implementation owner.

**`OWN-16` — Actual Testing Authorship.** Attribute test creation, test execution, defect investigation, and
verification evidence to the member who actually performed the work. Never fabricate independent testing
evidence.

**`OWN-17` — Contribution Evidence Completeness.** Maintain accurate, traceable contribution records covering
implementation, documentation, design, testing, and other legitimate project work.

**`OWN-18` — Historical Versus Current References.** Correct stale current-responsibility references without
erasing accurate historical records. Preserve discrepancies explicitly until the appropriate authority
resolves them.

**`OWN-19` — Avoid Duplicate Implementation.** Before continuing reassigned or shared work, inspect the
existing implementation and contribution evidence. Reuse valid existing work rather than duplicating or
replacing it unnecessarily.

**`OWN-20` — Evidence and Approval Integrity.** Never fabricate ownership approval, authorship, implementation
status, contribution counts, test results, or completion evidence. Record preliminary and formal approvals
separately.

### B. Tasks, Subtasks and Parts (`TASK-01` … `TASK-18`)

**`TASK-01` — Preserve Existing Identifiers.** Preserve every valid existing task, subtask, and part
identifier.

**`TASK-02` — No Renumbering on Reassignment.** Changing the responsible developer must not cause existing
task identifiers to be renamed or renumbered.

**`TASK-03` — New Identifiers Only When Necessary.** Propose new identifiers only where existing work
genuinely lacks a stable identifier. Do not create duplicate identifiers for existing tasks.

**`TASK-04` — Missing Identifier Is Not Missing Work.** A requirement or task documented in prose may already
exist without a formal identifier. Reconcile it before proposing new work.

**`TASK-05` — Separate Work and Design Entities.** Distinguish features, tasks, subtasks, parts, screens,
supplementary screens, variants, and interaction states. A new screen or state does not automatically create a
new implementation task.

**`TASK-06` — Requirement Traceability.** Every task must reference its supporting requirement, approved
objective, or existing documented work.

**`TASK-07` — Decision Traceability.** Link affected tasks and parts to relevant product decisions, business
rules, conflicts, and approval status.

**`TASK-08` — Design Traceability.** Link applicable tasks to exact Figma frame names, node IDs, design
references, states, and interactions.

**`TASK-09` — Implementation Traceability.** Identify relevant existing Swift and SwiftUI implementation,
reusable services, models, components, and tests where verified.

**`TASK-10` — Development Responsibility.** Record the current implementation owner and distinguish proposed
ownership from formally approved ownership.

**`TASK-11` — Independent Testing Responsibility.** Record the applicable independent tester and expected
verification responsibilities.

**`TASK-12` — Dependency Documentation.** Identify cross-feature dependencies, shared services, required data
contracts, and affected responsibilities.

**`TASK-13` — Pass and Fail Acceptance Criteria.** Provide meaningful pass and fail acceptance criteria for
each applicable task or part, including boundary and regression scenarios where relevant.

**`TASK-14` — Preserve Completed Work.** Protect previously completed tasks, valid implementation, historical
identifiers, and contribution evidence. Do not reset completed work merely to fit a new task structure.

**`TASK-15` — Avoid Duplicate Work.** Inspect existing requirements and implementation references before
defining continuation work. Prefer completing or extending an existing task over creating an overlapping
task.

**`TASK-16` — Partial Blocking Only.** A pending decision blocks only the affected task, subtask, or part.
Independent work may continue within its approved scope.

**`TASK-17` — Evidence-Based Readiness.** Do not claim that a task is implemented, tested, or completed
without appropriate evidence. Distinguish design readiness, documentation readiness, implementation, testing,
and final completion.

**`TASK-18` — Task Register Reconciliation.** Reconcile existing identifiers, Batch 04 proposals, historical
task names, and ownership changes before authoritative application.

Preserve the F06 Task 01, Task 02, Task 03, Part 1 and Part 2 references and reconcile them with existing
F06-A–F, F06-N and F06-S identifiers.

The proposed 35 tasks, 72 subtasks and 44 parts remain provisional until individually verified and approved.

### C. Design-to-SwiftUI Traceability (`TRACE-01` … `TRACE-10`)

**`TRACE-01` — Exact Figma Reference.** Record the exact Figma frame name, node ID, and direct link for every
applicable design reference.

**`TRACE-02` — Design Assets and Specifications.** Reference the corresponding verified PNG and
machine-readable design specification where available. Do not invent missing assets or paths.

**`TRACE-03` — Previous Versus Updated Design.** Document relevant differences between previous and updated
designs. Distinguish newly exported existing frames from newly created designs.

**`TRACE-04` — Existing SwiftUI Reuse.** Identify relevant existing Swift views, view models, models,
services, and shared components before proposing continuation work.

**`TRACE-05` — Navigation and Interaction States.** Document applicable navigation, destinations, interaction
behavior, and loading, empty, error, success, disabled, and supplementary states.

**`TRACE-06` — Explicit Continuation Instructions.** Provide actionable instructions explaining what exists,
what must be preserved, what needs completion, and which decisions remain pending.

**`TRACE-07` — Canonical and Supplementary Identity.** Preserve canonical screen identifiers, supplementary
frame references, historical aliases, and existing task relationships. Do not silently rename or merge them.

**`TRACE-08` — Rejected Design Scope.** Exclude D29 Exam Boost and D30 Study-to-Unlock from implementation
scope. Preserve historical design evidence without treating rejected frames as approved requirements.

**`TRACE-09` — Dark and Light Preservation.** Prioritize Dark Mode for the current design synchronization and
submission scope while preserving Light Mode designs and final application requirements.

**`TRACE-10` — No Unsupported Implementation Claims.** A verified Figma frame, exported PNG, design
specification, or prototype interaction does not prove that equivalent SwiftUI behavior is implemented or
tested.

### D. Final Project-Wide Consistency Rules (`FC-01` … `FC-20`)

**`FC-01` — Historical Contribution Protection.** Preserve all previous contributions and Git history.

**`FC-02` — Responsibility and Access Separation.** Separate development responsibility from permission to
edit project files.

**`FC-03` — Identifier Preservation.** Preserve all existing valid identifiers.

**`FC-04` — Existing Implementation Reuse.** Reuse existing implementation instead of duplicating it.

**`FC-05` — F06 Planning Authority.** F06 is the primary reference for study planning and session lifecycle
contracts.

**`FC-06` — F07 Progress Authority.** F07 is the primary reference for student progress metrics.

**`FC-07` — F13 Commercial Authority.** F13 is the primary reference for subscriptions, entitlements, and AI
allowance rules.

**`FC-08` — F15 Shared-Service Reuse.** F15 reuses applicable F05, F06, F07, and F13 services and contracts.

**`FC-09` — Deduplication.** Do not count learning activity or AI usage more than once for the same eligible
logical event.

**`FC-10` — No Unapproved Subscription Restrictions.** Do not introduce subscription restrictions or paywall
claims that lack approval and supporting implementation evidence.

**`FC-11` — Historical Data Protection.** Protect historical data during modification, cancellation,
rescheduling, and replanning.

**`FC-12` — Local-First Architecture and Privacy.** Preserve local-first architecture and approved privacy
boundaries.

**`FC-13` — Rejected Features.** D29 Exam Boost and D30 Study-to-Unlock are rejected and remain outside
implementation scope.

**`FC-14` — Unified Design System.** Maintain a consistent StudyForge iOS design system across all 17
features.

**`FC-15` — Appearance Scope.** Prioritize Dark Mode while preserving Light Mode for the final application.

**`FC-16` — Language and Layout Direction.** Support Arabic RTL and English LTR consistently.

**`FC-17` — Acceptance Scenarios.** Provide applicable pass and fail acceptance scenarios for each task.

**`FC-18` — Independent Work Continuation.** A pending decision blocks only its affected part, not unrelated
independent work.

**`FC-19` — Central GitHub Reference.** GitHub is the central shared reference for approved project
documentation, design references, handovers, implementation instructions, and contribution evidence.

**`FC-20` — Independent Approval Gates.** Obtain separate explicit approval before repository edits, commits,
pushes, and pull requests. Saleh alone retains merge responsibility.

---

## 3. Enforcement and exceptions

These rules are **governance and documentation requirements. They do not independently authorize
implementation changes.**

Use the existing authoritative sources and verified checks:

- [`docs/02`](02-FEATURE-LIST-OWNERSHIP.md): ownership, testing assignments, and access distinctions.
- [`docs/12`](12-GIT-WORKFLOW.md): Git workflow and contribution attribution.
- [`docs/13`](13-PER-MEMBER-TASKS.md): member tasks.
- [`docs/19`](19-FEATURE-MVVM-HANDOVER.md): handover and traceability requirements.
- [`docs/20`](20-DECISION-REGISTER.md): decision and approval status.
- [`docs/21`](21-CROSS-FEATURE-CONTRACTS.md): cross-feature contracts.
- [`docs/22`](22-OWNERSHIP-CHANGE-PROPOSAL.md): proposed ownership changes.
- [`docs/23`](23-TASK-ID-REGISTER.md): existing and proposed task identifiers.
- [`docs/design/TRACEABILITY-INDEX.md`](design/TRACEABILITY-INDEX.md): design evidence.
- Existing feature and member handovers.
- Existing repository commit and access safeguards.

**Do not claim automated enforcement where only documentation exists.**

Any exception requires explicit approval from the relevant authority and a recorded justification.

Do not use these rules to override approved project requirements, historical evidence, protected-branch
safeguards, or university assessment requirements.

Where a conflict exists, **record it and obtain the required decision** rather than silently replacing the
existing rule.

---

## 4. Validation

| Family | Required | Present in §2 | Populated | Unique |
|---|---|---|---|---|
| `OWN` | **20** | 20 | 20 | ✅ |
| `TASK` | **18** | 18 | 18 | ✅ |
| `TRACE` | **10** | 10 | 10 | ✅ |
| `FC` | **20** | 20 | 20 | ✅ |
| **Total** | **68** | **68** | **68** | ✅ |

Preserve historical sources and use references to avoid contradictory duplicate rule authorities.

**Record this consolidated revision's approval status accurately** — Status above: *PRELIMINARILY APPROVED by
Tasbeeh; formal team approval remains separate*.

**Do not mark the rules as formally team-approved, implemented, or tested without evidence.**

---

## 5. Existing material these rules overlap — kept, never replaced

Several rules restate subjects on which this repository already holds its own reasoning. **None of that prose
was deleted when this revision was applied** (`OWN-18`, `TASK-14`, `FC-01`): a rule that duplicates existing
material points at it. These are the exact sources, listed so a future editor does not create a third voice.

| # | Subject | Exact source | Family |
|---|---|---|---|
| O-1 | Editing access ≠ ownership; `OWNER_MODE`, `PROJECT_WIDE`, `.xcodeproj` refused, protected branches | [`docs/02`](02-FEATURE-LIST-OWNERSHIP.md) §2.1 | OWN-12/13/14 |
| O-2 | *"Current development responsibility does NOT transfer historical authorship or contribution credit"* | [`docs/02`](02-FEATURE-LIST-OWNERSHIP.md) §2.3, closing box | OWN-08/09/15 |
| O-3 | Attribution / ownership / access as three different things, with the 5-way separation table | [`docs/12`](12-GIT-WORKFLOW.md) §12.2 | OWN-12 |
| O-4 | What an ownership change does **not** touch — 11 rows | [`docs/22`](22-OWNERSHIP-CHANGE-PROPOSAL.md) §2 | OWN-02/10/11 |
| O-5 | `PRELIMINARILY APPROVED` never collapses into `TEAM APPROVED`; status axes are independent | [`docs/20`](20-DECISION-REGISTER.md) §2 | OWN-20 |
| O-6 | Twelve-section handover format | [`docs/19`](19-FEATURE-MVVM-HANDOVER.md) §14 | TASK-06/09 |
| O-7 | Required fields for every screen specification | [`docs/19`](19-FEATURE-MVVM-HANDOVER.md) §15 | TASK-08 · TRACE-01/02/05 |
| O-8 | *"A missing identifier is not a missing task"*; the F06 id-family mapping | [`docs/23`](23-TASK-ID-REGISTER.md) §1, §5 | TASK-03/04/18 |
| O-9 | A feature is never blocked as a whole because one part is pending | [`docs/20`](20-DECISION-REGISTER.md) §2 | TASK-16 · FC-18 |
| O-10 | The existing itemised registers that establish the house pattern | `F06` §23 (16 items) · `F07` §12 (7) · `F13` §12 (10) | TASK-01/02 |
| O-11 | Frame → node → PNG → specification, with existence checking; what the index refuses to assert | [`design/TRACEABILITY-INDEX.md`](design/TRACEABILITY-INDEX.md) §1, §5 | TRACE-01/02/10 |
| O-12 | *"A design reference is an implementation input, not an approved requirement"* | [`design/README.md`](design/README.md) header | TRACE-03/10 |
| O-13 | One file per commit; evidence per sprint; commit identity and `.mailmap` | [`docs/12`](12-GIT-WORKFLOW.md) §5.1, §9, §12 | FC-01/19/20 |

---

## 6. What this file must never become

| Forbidden | Why |
|---|---|
| A second decision log | Decisions live in [doc 20](20-DECISION-REGISTER.md); this file cites, never restates |
| A replacement for `docs/02` §2.1 or `docs/12` §12.2 | Those carry their own reasoning and their own audit value |
| A tool-configuration source | `tools/check-lane.sh` is the executable authority for access; a rule that disagrees with it is a **conflict to record**, not a script to edit |
| An implementation claim | No rule is *implemented* or *tested* by being written down (`TASK-17`, `TRACE-10`, `OWN-20`) |
| A substitute for approval | `FC-20`: edits, commits, pushes and PRs each need their own approval; Saleh alone merges |

---

## 7. Change history

| Revision | Date | Change | Status |
|---|---|---|---|
| **1.0** | 2026-11-29 | The 68 consolidated rule statements supplied and populated, replacing the `AWAITING SUPPLIED TEXT` placeholders created when this file was first established. The reserved identifiers are unchanged; no rule was renamed, merged or removed | **PRELIMINARILY APPROVED by Tasbeeh** · formal team approval pending · **not implemented, not tested** |

**Provenance note for future readers.** Revision 1.0 is a **consolidation of previously discussed,
preliminarily approved decisions**, written down here for the first time. It is **not** a verbatim recovery of
an earlier document, and no claim of verbatim fidelity is made or should be inferred (`OWN-20`).




## Clarification — commit hygiene and `design` commits (2026-11-30)

*Applies to the existing commit-hygiene and pre-commit rules above. **No new rule id is created; the 68 rules keep
their ids.***

- `design` is an accepted type **for `docs/design/**` artefacts only** (`.png`, `.json`, `.md`, `.svg`), enforced in
  both the helper and the checker; renamed and copied paths must be inside that scope on **both** sides; symlinks,
  submodules and empty commits are refused.
- `ci` is an accepted type for **pipeline and workflow changes** (`.github/workflows/**` and the scripts CI runs), added
  2026-11-29 (D-1129-12). An accepted type is not a relaxed type: identity, lane, secret and batch rules apply unchanged,
  and the vocabulary stays closed — an unlisted type is still a message failure.
- Commit ranges are judged in **bounded batches of 200**, with exact-coverage proof (two enumerations, uniqueness,
  `judged exactly once`). Any failed batch fails the run.
- CI loads its rules from the **base branch**. A policy change takes effect only after it is merged to `develop`.
- **Run the official checker before pushing.** A custom script passing is not the rule passing.

**Enforcement status is not uniform.** Design scope, empty-commit refusal, and rejection of symlinks (`120000`) and
gitlinks (`160000`) are **implemented in both** the helper and the checker. Verification differs: the checker is
verified end-to-end for both modes; the helper is verified end-to-end for `120000` only, because on Windows staging
refuses a gitlink fixture before the mode gate. That is **NOT REACHED**, not a pass.
