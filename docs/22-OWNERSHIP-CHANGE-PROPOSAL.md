# 22 · Ownership change proposal — **NOT IN FORCE**

> ## 📌 Dated note, 1 December 2026 — **partially superseded; kept verbatim below**
>
> The proposal in this file was **partly adopted** by the allocation confirmed on **1 Dec 2026** and now
> recorded in [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md). **What was taken, and what was not:**
>
> | Proposal here | Outcome on 1 Dec 2026 |
> |---|---|
> | F02 M4 → **M1** | ✅ **adopted** |
> | F11 M1 → **M2** | ✅ **adopted** |
> | F12 M5 → **M4** | ❌ **not adopted** — **F12 stays with M5** |
> | F09 unchanged with M4 | ✅ adopted (F09 stays M4) |
> | *(no F04/F05 change proposed)* | ⚠️ **added beyond this proposal** — **F04 ⇄ F05 swapped** between M2 and M5 |
>
> **This file is therefore a historical record of what was proposed, not a statement of what is in force.**
> Everything below is preserved **exactly as written**, including its "NOT IN FORCE" status, because rewriting a
> proposal to look like its own outcome would destroy the record of what was actually decided and when.
> **For the authoritative position read [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md); for the full transition,
> the superseded 23 Nov allocation and every previous→current group mapping, read
> [doc 25 · Ownership transition record](25-OWNERSHIP-TRANSITION-2026-12-01.md).**
>
> **Its two blockers are now moot, not satisfied:** §4's warning required Saleh's written confirmation that a
> **two-developer M-B and M-H** was assessment-compatible. Under the 1 Dec 2026 allocation **M-B (F03+F04) and
> M-H (F05+F17) each have one developer**, so the question no longer arises. **No such confirmation is claimed**
> anywhere — and the *new* structure has its own unresolved question (M1 holding a single development group),
> recorded in [doc 25 §8](25-OWNERSHIP-TRANSITION-2026-12-01.md) and [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md).
>
> **§8's evidence table remains accurate as history** — E-1…E-5 were all "NO" when written. **They were not
> satisfied later**; the 1 Dec 2026 confirmation is a separate act by M3 and is described honestly in
> [doc 25 §11](25-OWNERSHIP-TRANSITION-2026-12-01.md).

> ## Status: PRELIMINARILY APPROVED (Tasbeeh) · **PENDING formal team approval**
>
> **Nothing in this file changes any authoritative record.** [doc 02](02-FEATURE-LIST-OWNERSHIP.md) remains
> the authoritative ownership document, [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md) remains the authoritative
> assessment grouping, [doc 02 §7](02-FEATURE-LIST-OWNERSHIP.md) remains the authoritative testing rotation,
> and `tools/check-lane.sh` still grants exactly the lanes it granted before this file existed.
>
> This document exists so the proposal is **written down in one place, with its consequences**, instead of
> living in a chat message. It is applied only after the evidence in §8 exists.

---

## 1. The proposal

| Feature | Current developer | **Proposed developer** | Change |
|---|---|---|---|
| F01 Authentication & Role-Based Onboarding | M1 | **M1** Saleh | — |
| **F02** Material Upload & Course Library | M4 | **M1** Saleh | **moves M4 → M1** |
| F03 AI Summary & Notes Generation | M2 | **M2** Mohammed | — |
| F04 Flashcards & Spaced Repetition | M5 | **M5** Fatema | — |
| F05 Quiz Generation & Analytics | M2 | **M2** Mohammed | — |
| F06 Study Plan & Adaptive Re-planning | M3 | **M3** Tasbeeh | — |
| F07 Progress Tracking | M3 | **M3** Tasbeeh | — |
| F08 Shared Study Folders | M4 | **M4** Shahad | — |
| **F09** Group Revision Spaces | M4 | **M4** Shahad | **unchanged — explicitly retained with M4** |
| F10 Resource Bookmarking | M4 | **M4** Shahad | — |
| **F11** Tutor Content Studio | M1 | **M2** Mohammed | **moves M1 → M2** |
| **F12** Admin Content Management | M5 | **M4** Shahad | **moves M5 → M4** |
| F13 Subscription & Payments | M3 | **M3** Tasbeeh | — |
| F14 Notifications & Reminders | M1 | **M1** Saleh | — |
| F15 AI Study Companion *(advanced)* | M2 + M3 | **M2 + M3** | — (co-owned, unchanged) |
| F16 Admin-Moderated Group Chat | M5 | **M5** Fatema | — |
| F17 Active Recall Space | M5 | **M5** Fatema | — |

**Resulting development load:** M1 **3** (F01, F02, F14) · M2 **3 + shared** (F03, F05, F11, F15) ·
M3 **3 + shared** (F06, F07, F13, F15) · M4 **4** (F08, F09, F10, F12) · M5 **3** (F04, F16, F17).
Every member stays at or above the rubric's "at least two features", and F15 remains the single approved
advanced feature held by exactly two developers.

**Testing rotation is unchanged.** The five independent testing assignments already recorded in doc 02 §7
are correct for the proposed distribution as well (§3), so **no tester needs to move**:

| Member | Tests (unchanged) |
|---|---|
| M1 | F03, F05, F08, F09 |
| M2 | F02, F10, F12, F16 |
| M3 | F01, F11, F14 |
| M4 | F04, F15, F17 |
| M5 | F06, F07, F13 |

**Rationale is not recorded here.** No written justification for the four changes exists in this
repository. It must be supplied by the proposing member as part of the approval evidence (§8) — an agent
must not invent one after the fact, because a marker who asks "why did F02 move?" would then be answered
by a document nobody authored.

---

## 2. What the proposal does **not** touch

| Concern | Position |
|---|---|
| **Historical authorship and credit** | **Untouched.** A responsibility change transfers no credit. Every commit keeps its author; every frame keeps the suffix of the person who drew it |
| **Frames** | **Never renamed.** doc 03 §1: the suffix marks *who drew the frame*, not who owns the feature. F02's 21 published frames stay `Shahad_202305767`; F11's stay `Mohammed_202401702` |
| **Historical PRs and merged work** | **Untouched** — F06 #151/#152/#153/#165, F11 #168, F04 #169, F13 #154 and every other reference remain attributed as recorded |
| **Saleh's repository ownership** | **Unchanged** — owner access, and merge responsibility stays exclusively his |
| **Tasbeeh's project-wide editing access** (F01–F17) | **Unchanged** — editing access is not ownership (doc 02 §2.1) |
| **Protected branches and approval gates** | **Not weakened.** `main`/`develop` remain closed except to the owner with `--allow-protected`; the `.xcodeproj` refusal stays for everyone |
| **F15 co-ownership** | **Unchanged** — both engines preserved, no engine chosen, removed, merged or rewritten |
| **M-A, M-C, M-D, M-E, M-F, M-G, M-I, M-J** | **Unchanged** — single developer, single tester |

---

## 3. Independent-testing integrity check (computed, not assumed)

| Member | Owns (proposed) | Tests | Self-testing? |
|---|---|---|---|
| M1 | F01, F02, F14 | F03, F05, F08, F09 | **none** ✅ |
| M2 | F03, F05, F11, F15 | F02, F10, F12, F16 | **none** ✅ |
| M3 | F06, F07, F13, F15 | F01, F11, F14 | **none** ✅ |
| M4 | F08, F09, F10, F12 | F04, F15, F17 | **none** ✅ |
| M5 | F04, F16, F17 | F06, F07, F13 | **none** ✅ |

All 17 features are covered by exactly one primary tester, and **no assigned tester is the implementation
owner of the same feature** — including the two features that change hands (F02's owner becomes M1 while
M2 tests it; F11's owner becomes M2 while M3 tests it; F12's owner becomes M4 while M2 tests it).

---

## 4. Assessment-group consequence — the one thing that needs Saleh

doc 02 §2.3 states the grouping is *"the authoritative grouping for assessment: ten groups, two per member
as developer, two as tester."* Recomputing the groups against the proposed owners:

| Group | Features | Developer now | Developer proposed | Tester |
|---|---|---|---|---|
| M-A | F01 + F14 | M1 | **M1** ✅ | M3 |
| **M-B** | F02 + F10 | M4 | **M1 + M4** ⚠️ | M2 |
| M-C | F03 + F05 | M2 | **M2** ✅ | M1 |
| M-D | F04 + F17 | M5 | **M5** ✅ | M4 |
| M-E | F06 + F07 | M3 | **M3** ✅ | M5 |
| M-F | F08 + F09 | M4 | **M4** ✅ | M1 |
| M-G | F11 | M1 | **M2** ✅ | M3 |
| **M-H** | F12 + F16 | M5 | **M4 + M5** ⚠️ | M2 |
| M-I | F13 | M3 | **M3** ✅ | M5 |
| M-J | F15 | M2 + M3 | **M2 + M3** ✅ | M4 |

**Only group testers remain single-person in every group.** The developer column splits in exactly two
groups:

- **M-B** — F02 (M1) + F10 (M4)
- **M-H** — F12 (M4) + F16 (M5)

> **⛔ REQUIRED BEFORE APPLYING: Saleh must confirm in writing that a two-developer group is compatible with
> the university assessment requirements.** If it is not, the proposal cannot be applied as stated and the
> alternative is a different distribution — not a silently re-labelled M-B/M-H row.

**Two secondary consequences to record honestly:**

1. **doc 02 §2.1's frame argument goes stale for F02.** It asserts that reassigned features *"are owned and
   framed and their Figma frames carry their current owners' student IDs"*. Under the proposal F02's owner
   would be M1 while all 21 published F02 frames are `Shahad_202305767`. The **rule** in doc 03 §1 already
   answers this (suffix = author, not owner), so the fix is an annotation, **not a rename**.
2. **D10's "2–4 per developer" still holds** (3 / 3+shared / 3+shared / 4 / 3), so no decision needs
   reopening for workload — only the group table in §4.

---

## 5. Exact edits this proposal would require, if and only if approved

Listed so approval is given against a **known** diff, not an intention. **None of these has been applied.**

| # | Path | Edit |
|---|---|---|
| P1 | `docs/02-FEATURE-LIST-OWNERSHIP.md` | §2 roster "Features owned" cells; §2.3 M-B and M-H developer cells (+ a note that two groups have two developers); §4 `Dev` column for F02/F11/F12; §3 rationale annotation for the stale F02 frame argument. **§7 tester table: no change** |
| P2 | `docs/13-PER-MEMBER-TASKS.md` | the five member sections' feature lists and lane statements |
| P3 | `docs/14-COLLEAGUE-AI-AGENT-PROMPTS.md` | the per-member feature scopes |
| P4 | `docs/TODO-M2-mohammed.md`, `docs/TODO-M4-shahad.md`, `docs/TODO-M5-fatema.md` | the "your features" lines and any feature-specific headings |
| P5 | `docs/handover/members/M1-SALEH.md`, `M2-MOHAMMED.md`, `M4-SHAHAD.md`, `M5-FATEMA.md` | development/ownership rows |
| P6 | `docs/handover/README.md` | the member table and the F02/F11/F12 developer cells |
| P7 | `docs/handover/F02-LIBRARY.md`, `F11-TUTOR.md`, `F12-ADMIN.md` | owner/tester card only — **no design, task or evidence content touched** |
| P8 | `docs/23-TASK-ID-REGISTER.md` | `implementationOwner` re-label for F02 → M1 and F11 → M2 |
| P9 | `tools/check-lane.sh` | the minimal lane diff in §6 |
| P10 | `docs/design/_fresh/publication/proposed-ids.json` | **not committed** (scratch). The committed register in doc 23 is the record |

---

## 6. Proposed access-configuration reconciliation (deferred, minimal)

If — and only if — P1…P8 are approved, the lane script needs the **smallest** change that keeps lanes and
ownership consistent. Today (`grep -n 'FEATURES=' tools/check-lane.sh`):

| Lane | Now | Proposed | Lines touched |
|---|---|---|---|
| M1 | `F01 F11 F14` | `F01 F02 F14` | 1 |
| M2 | `F03 F05 F15` | `F03 F05 F11 F15` | 1 |
| M4 | `F02 F08 F09 F10` | `F08 F09 F10 F12` | 1 |
| M5 | `F04 F12 F16 F17` | `F04 F16 F17` | 1 |
| M3 | `F06 F07 F13 F15` | unchanged | 0 |

**What must not change in that file:** `OWNER_MODE`, `PROJECT_WIDE`, `OWNED_DIRS`, the `.xcodeproj` /
`.xcworkspace` refusal, the `main`/`develop` closure, the `research/sprints/` own-log rule, and the
`--allow-protected` gate. A lane edit that relaxes any of those is **not** part of this proposal and must be
refused.

**Implementation ownership is not repository access.** M1 keeps owner access and M3 keeps project-wide
editing across F01–F17 regardless of this proposal; conversely, no proposed developer gains a push, a
review or a merge — merging into `develop`/`main` remains Saleh's alone.

---

## 7. Preservation guarantees this proposal is bound by

These are the principles the governing ownership/contribution rule sets impose. **The numbered rule texts
(`OWN-01…20`, `TASK-01…18`, `TRACE-01…10`, `FC-01…20`) are maintained in
[doc 24 · Project Rules](24-PROJECT-RULES.md), the single authoritative destination, and are deliberately
not reproduced here** — paraphrasing 68 numbered rules into a second document would create a second, subtly
different rule source, which is exactly what doc 20 §1 forbids. **Doc 24's status header is the authority for
which rows are filled, and its §4 lists the existing material each rule may overlap**; this section states
only what the repository will guarantee. No historical prose in this repository is deleted because a rule
later overlaps it.

| Guarantee | How it is honoured |
|---|---|
| Existing commits and SHAs are never rewritten | No rebase, amend, reset or history edit is part of any plan here |
| Actual commit authorship is preserved | `.mailmap` aliases (e.g. M3's `202300549` address) stay; nothing is reattributed |
| Historical feature ownership is preserved | doc 02 keeps its historical records; only the forward-looking cells would change |
| Original Figma frame authors are preserved | No frame is renamed; suffixes record authorship (doc 03 §1) |
| Existing implementation and test contributions are preserved | No test is disabled, weakened or deleted to make a distribution fit |
| Sprint contribution evidence is preserved | `research/sprints/` entries are never edited for another member |
| Historical pull requests are preserved | #151/#152/#153/#165 (F06), #154, #168, #169 and others stay as referenced |
| Previously completed documentation work is preserved | Batches 01–03 and their reports remain; corrections are additive and cited |
| A responsibility change transfers no credit | Stated in every touched file, not just here |
| Implementation ownership ≠ repository access | §6 |
| Discrepancies with submitted university documents are surfaced, not resolved | §8 |

---

## 8. Evidence required before this proposal may be applied

A single written confirmation containing all five points. **Until all five exist, this file stays a
proposal and no P1–P9 edit is made.**

| # | Evidence | Who supplies it | Present? |
|---|---|---|---|
| E-1 | Team approval of the four changes (F02→M1, F11→M2, F12→M4, F09 stays M4) | Saleh, on behalf of the team | **NO** |
| E-2 | **Saleh's written confirmation** that M-B and M-H having two developers is compatible with the university assessment requirements | Saleh | **NO** |
| E-3 | The rationale for each of the four changes | the proposing member | **NO** |
| E-4 | Confirmation that the submitted university documents are consistent with the new distribution — or an explicit record that they are inconsistent and how that is stated to the tutor | Saleh | **NO** |
| E-5 | Confirmation that no member objects, and that historical credit stays as recorded | all five | **NO** |

**One further discrepancy is unresolved and must not be settled by an agent:** the roster spells M4's
surname two ways — **Shahad Ashoor** (doc 02 §2) and **Shahad Abdulla** (`docs/handover/README.md`). The
authoritative submitted document decides it; neither spelling has been verified here.

> **Dated note, 1 Dec 2026 — RESOLVED by the team, not by an agent.** The confirmed name is **Shahad Ashoor**
> (`202305767`), supplied by M3. The *"Shahad Abdulla"* occurrences in active documentation have been corrected;
> this paragraph is kept as written because it is the record of a real unresolved state at the time. **Git
> authorship, the GitHub username and the `.mailmap` alias were not changed** — they are historical evidence.

---

## 9. What a reader should conclude from this file

1. **Nothing has changed yet.** Ownership, testers, groups, lanes and history are exactly as doc 02 records.
2. **The proposal is complete and its consequences are known** — including the two group splits and the
   stale F02 frame argument.
3. **The change is cheap to apply and cheap to refuse**: nine documentation edits plus four one-line lane
   changes, with no commit rewritten and no frame renamed.
4. **The only true blockers are human**: E-1 and E-2.


