# Actionable implementation breakdown — F01–F17 (2026-11-29)

Every line is a count from a repository file or a pointer to the handover section that holds the requirement.
**No identifier is invented**: a `T-Fxx-nn` is named **and labelled provisional** (`docs/23` is `PENDING APPROVAL`);
where none exists the work is described without an ID. Acceptance criteria, rules and pass/fail states stay in the
feature handover (§7 states, §8 tests, §9 rules) so each statement has one authority.

**Reading rules.** `refs`/approval counts are design axes, not code. The ten source `TODO`s are **not** the backlog.
A feature with none may still be incomplete. "Recorded work items" quotes the handover's *Required changes* list
**only where that section exists**; its absence is not evidence of completeness and **Package 5 must expand it**.

## 0. Section map — use this instead of the generic pointer in each block

> **Correction, 2026-11-30.** The per-feature blocks below end with the line
> *"Acceptance criteria / pass-fail: handover §7 (states incl. empty/error), §8 (tests), §9 (rules)."*
> That line is **wrong for every feature**: §7 means *Required changes* in F03/F05/F06/F15, *States* in F07,
> *Code inventory* in F01, *Offline/RTL/a11y* in F16 and *MVVM mapping* in F04/F11/F14/F17, and five handovers
> have no §7 at all. **Use this table; ignore the generic line.** Every feature also gained an
> **Implementation register** on 2026-11-30 that carries the requirement-level status, the acceptance and the
> pass/fail for each task — that is the first section to open, not the last.

| F | Required changes / specs | Rules | States | Tests | Acceptance | Pass / fail | **Implementation register** |
|---|---|---|---|---|---|---|---|
| F01 | §4 · §9 · §10 · §20 | §5 | §12 | §16 | §15 | §16 | **§24** |
| F02 | §3a · §3c · §3e | §3d | (in §3a per screen) | §5 (suites) | §3a | §3a | **§24** |
| F03 | §3 · §7 | §8 | §11 | §15 | §16 | §17 | **§25** |
| F04 | §3 | §6 | §6 | §11 | §12 | §10 · §12 | **§14** |
| F05 | §3 · §7 | §8 | §11 | §15 | §16 | §17 | **§14** |
| F06 | §9 · §23 | §9.5 | §12 | §16 | §17 | §18 | **§23** + **§25** (verification) |
| F07 | §6 | §6.1 | §7 | §10 | §6.3 | §6.3 | **§12** + **§15** |
| F08 | §4 · §5 · §6 | §5A | (in §4 per screen) | §6 | §4 | §4 | **§14** |
| F09 | §6 | §5 | §6 | §11 (suites) | §6 | §10 | **§14** |
| F10 | §4 | §5 | (in §4 per screen) | §5 (suites) | §4 | §4 | **§14** |
| F11 | §3 · §8 | §5 | §6 | §8 | §8 | §8 | **§14** |
| F12 | §3 | §6 · §7 | §6 | §11 | §11 | §11 | **§14** |
| F13 | §2 · §4 | §4 · §5 | §6 | §10 | §12 | §12 | **§12** + **§15** |
| F14 | §2 · §3 · §8 | §6 | §6 | §9 | §6 · §9 | §9 | **§13** |
| F15 | §3 · §7 | §9 · §26 | §12 | §16 | §17 | §18 | **§7** + **§27** |
| F16 | §3 | §5 | §6 | §11 | §9 | §10 | **§14** |
| F17 | §2 · §3 | §6 | §6 | §11 | §9 | §10 | **§9** + **§16** |

**How to cite a section now.** Always *feature id + section title* — e.g. "`F06` §9.5 Decision Package 01", never a bare
"§9". A bare number resolves to a different subject in each file, and the twelve-section format in `docs/19` §14 is the
**intended** standard, not the current one.

**The workflow to follow once you have found your section** is `docs/19-FEATURE-MVVM-HANDOVER.md` **§17** — eleven ordered
steps from "read the requirements and decisions" to "update the status and the evidence", plus the gates for security,
blocked decisions, grep-evidence and historical evidence. It applies to every task in this file, for every member.



- **Design references:** 37 · 17 canonical · 0 design-only · approval 37 pending / 0 approved / 0 not approved
- **Indexed source files:** 47 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F01-01 (provisional)
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F02 — Material upload & course library · owner M1 *(from 1 Dec 2026; was M4)*

- **Design references:** 11 · 11 canonical · 0 design-only · approval 11 pending / 0 approved / 0 not approved
- **Indexed source files:** 12 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F02-01…04 (provisional)
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F03 — AI summary & notes generation · owner M2

- **Design references:** 11 · 7 canonical · 2 design-only · approval 11 pending / 0 approved / 0 not approved
- **Indexed source files:** 22 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F03-01…03 (provisional)
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items (handover § Required changes):** 1. Verify D03/D04 render the **numeric confidence** (`0.92`) and the **word** (`high`) exactly as the frame shows; the grounding model must supply both. 2. Verify the **`p.12 cite` chip** is present on the result header and on every key point that has a page,
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F04 — Flashcards & spaced repetition · owner M2 *(from 1 Dec 2026; was M5)*

- **Design references:** 10 · 9 canonical · 0 design-only · approval 10 pending / 0 approved / 0 not approved
- **Indexed source files:** 13 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** none
- **Self-declared gap:** item 10 — `FlashcardReviewViewModel.swift:119`, note by M2, feature owned by M5
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F05 — Quiz generation & analytics · owner M5 *(from 1 Dec 2026; was M2 — inherited, code is M2's)*

- **Design references:** 10 · 9 canonical · 0 design-only · approval 10 pending / 0 approved / 0 not approved
- **Indexed source files:** 10 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F05-01…04 (provisional)
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items (handover § Required changes):** **Develop (`feat/ios-native-polish` @ `8672002`; `origin/develop` @ `4a7ab1b` lists the same 6 files):** `QuizListView.swift:58` -> `QuizGenerateView(...)`, `:66` -> `QuizTakeView(quiz:store:)`; previews at `QuizGenerateView.swift:251/260`, `QuizTakeView.swift
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F06 — Study plan & adaptive re-planning · owner M3

- **Design references:** 34 · 14 canonical · 0 design-only · approval 20 pending / 14 approved / 0 not approved
- **Indexed source files:** 12 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** none — handover uses Task 01/02/03 (§8)
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items (handover § Required changes):** 1. `F06-A` availability grid — no `timeBlocks` reference exists in the base tree (`grep` returns nothing). 2. `F06-B/C` capacity, warning and partial plan — the four warning keys are unused. 3. `F06-D` planner placement — `StudyPlanner` knows nothing about blo
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F07 — Progress tracking · owner M3

- **Design references:** 7 · 5 canonical · 0 design-only · approval 1 pending / 6 approved / 0 not approved
- **Indexed source files:** 3 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** none
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F08 — Shared study folders · owner M4

- **Design references:** 20 · 7 canonical · 3 design-only · approval 20 pending / 0 approved / 0 not approved
- **Indexed source files:** 8 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F08-01…03 (provisional)
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F09 — Group revision spaces · owner M4

- **Design references:** 13 · 9 canonical · 1 design-only · approval 13 pending / 0 approved / 0 not approved
- **Indexed source files:** 14 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F09-01…04 (provisional)
- **Self-declared gap:** items 3,7 — `LiveQuizSession.swift:16`, `StudyGroup.swift:34`
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F10 — Resource bookmarking · owner M4

- **Design references:** 9 · 9 canonical · 0 design-only · approval 9 pending / 0 approved / 0 not approved
- **Indexed source files:** 12 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F10-01…04 (provisional)
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F11 — Tutor content studio · owner M2 *(from 1 Dec 2026; was M1)*

- **Design references:** 21 · 10 canonical · 0 design-only · approval 21 pending / 0 approved / 0 not approved
- **Indexed source files:** 32 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F11-01…05 (provisional)
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F12 — Admin content management · owner M5

- **Design references:** 17 · 9 canonical · 0 design-only · approval 9 pending / 0 approved / 8 not approved
- **Indexed source files:** 14 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** none
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F13 — Subscription & payments (Tap) · owner M3

- **Design references:** 29 · 9 canonical · 0 design-only · approval 7 pending / 22 approved / 0 not approved
- **Indexed source files:** 26 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** none
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F14 — Notifications & reminders · owner M1

- **Design references:** 9 · 9 canonical · 0 design-only · approval 9 pending / 0 approved / 0 not approved
- **Indexed source files:** 17 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F14-01…04 (provisional)
- **Self-declared gap:** none in the indexed files — this is *not* a completeness claim
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F15 — AI study companion · owner M2 + M3 (shared)

- **Design references:** 8 · 8 canonical · 0 design-only · approval 8 pending / 0 approved / 0 not approved
- **Indexed source files:** 19 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** T-F15-01…04 (provisional; T-F15-03 = M3)
- **Self-declared gap:** items 1,2 — `AITier.swift:114`, `PromptTemplates.swift:22` (M2)
- **Recorded work items (handover § Required changes):** 1. **Trace entry points** for `Features/Coach` vs `Core/AI/Companion` and report the reachable graph — required before any canon decision (§20.6). 2. **Fix or formally accept the offline grounding failure** (§8) — do not mark the feature green while it fails.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F16 — Admin-moderated group chat · owner M5

- **Design references:** 9 · 6 canonical · 0 design-only · approval 9 pending / 0 approved / 0 not approved
- **Indexed source files:** 21 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** none
- **Self-declared gap:** items 4–6 — `GroupModeration.swift:68/129/256`
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## F17 — Active recall space · owner M5

- **Design references:** 7 · 7 canonical · 0 design-only · approval 7 pending / 0 approved / 0 not approved
- **Indexed source files:** 2 rows in `docs/SWIFT-FILE-MAPPING.md` (index size, not completeness)
- **Task identifiers:** none
- **Self-declared gap:** items 8,9 — `RecallQueue.swift:141`, `RecallSettings.swift:51`
- **Recorded work items:** no itemised *Required changes* section in this handover; requirements live in
  §7/§8/§9. **Package 5 must expand this block** rather than infer work from silence.
- **Acceptance criteria / pass-fail:** handover §7 (states incl. empty/error), §8 (tests), §9 (rules).

## Coordination notes

- **F04** — SM-2 "Hard" note is tagged M2; the feature is **M5**'s. Land it together.
- **F15** — shared. M3 holds `T-F15-03` (H05/H06) while the existing Coach planning code is **M1**'s. Boundary open.
- **F06 ↔ F14** — quiet-hours conflict J-19 crosses both; agree one rule.
- **F13 ↔ F05/F11** — entitlement/quota contracts; one side changed is a cross-feature decision.
- **F16 ↔ F09** — moderation sits on group state; `C-05` records the 950:184/950:220 authorship wrinkle.
