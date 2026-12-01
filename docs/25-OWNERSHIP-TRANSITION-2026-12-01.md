# 25 · Ownership transition record — **1 December 2026**

> ## Status: prospective responsibility change · **CONFIRMED by M3, formally unverified**
>
> | Field | Value |
> |---|---|
> | **Effective date** | **1 December 2026** |
> | **Nature** | **Prospective** development and testing responsibility reassignment |
> | **Not** | a historical authorship reassignment, a credit transfer, or a history rewrite |
> | **Confirmed by** | **M3 Tasbeeh Saeed** (`202305409`) on 1 Dec 2026, as the intended new baseline |
> | **Formal team approval** | **OUTSTANDING** — no unanimous team record exists |
> | **Team-leader confirmation** (`OWN-02`) | **OUTSTANDING** |
> | **Tutor / assessment verification** | **OUTSTANDING** — not claimed, not requested by this task |
> | **Authoritative destination** | [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md) — this record supplements it and does not replace it |
>
> **Read this first.** This file exists so the change is written down **once**, with its evidence, instead of
> living in a chat message. It does **not** change any commit, author, frame name, branch, pull request, sprint
> log or academic artefact. Where this record and [doc 02](02-FEATURE-LIST-OWNERSHIP.md) disagree, **doc 02 wins**.

---

## 1. What kind of change this is

Six things moved. Nothing else did.

| Category | Count | Detail |
|---|---|---|
| Features whose **developer** changed | **4** | F02, F04, F05, F11 |
| Features whose **designated tester** changed | **3** | F02, F03, F17 |
| Groups whose **label kept its meaning** | **2 of 10** | M-F (F08+F09), M-J (F15) |
| Groups whose **label changed meaning** | **8 of 10** | see §3 |
| Features added or removed | **0** | F01–F17 preserved, unrenumbered |
| Task identifiers renamed | **0** | every existing `T-Fxx-nn` preserved |
| Commits, authors or frames altered | **0** | none |

**Reassignment rationale, as supplied by M3 on 1 Dec 2026** — recorded as given; **no justification is inferred
or invented** here, because a marker who asks *"why did F05 move?"* must be answered by the team, not by a
document no member authored:

- F02 returns to **M1**, who has substantial existing implementation experience on it.
- F04 returns to **M2**, preserving his previous implementation.
- F11 goes to **M2**, preserving all existing Mohammed and Saleh contributions.
- F05 transfers to **M5** to rebalance prospective development responsibilities.
- F12 **stays with M5**; F15 remains a **standalone shared** feature between M2 and M3.
- Ten final groups covering seventeen original features; two independent testing groups per member.
- Functionally related features grouped where practical; duplicate implementation avoided; all historical
  contributions and academic evidence preserved.

---

## 2. Previous allocation — **preserved verbatim** (effective 23 Nov 2026, superseded)

This table is reproduced **exactly as it stood** in `docs/02-FEATURE-LIST-OWNERSHIP.md` §2.3 at commit
`40fd59d3`, so the previous position remains auditable after the update. It is **history, not instruction**.

| Group | Features | Developer | Tester | Historical contributors (as recorded then) |
|---|---|---|---|---|
| **M-A** | F01 + F14 | **M1** Saleh | **M3** Tasbeeh | F01 `App/`, `Features/Auth/` (12 files), `Onboarding/`, `ProfileSetup/` — **M1**; F14 `Features/Notifications/` — **M1** |
| **M-B** | F02 + F10 | **M4** Shahad | **M2** Mohammed | F02 `Core/Materials/`, `Features/Library/` — **M1** (code written before reassignment); F10 `Core/Bookmarks/`, `Features/Bookmarks/` — **M4** |
| **M-C** | F03 + F05 | **M2** Mohammed | **M1** Saleh | F03 `Features/Summaries/` (20 files), F05 `Features/Quizzes/` — **M2** |
| **M-D** | F04 + F17 | **M5** Fatema | **M4** Shahad | F04 `Core/Flashcards/`, `Features/Flashcards/` (8) — **M2**; F17 `Core/Recall/` — **M5** (25 commits, `FatemaGhareeb`) |
| **M-E** | F06 + F07 | **M3** Tasbeeh | **M5** Fatema | F06 `Core/Planning/`, `Features/StudyPlan/`; F07 `Core/Progress/` — **M3** |
| **M-F** | F08 + F09 | **M4** Shahad | **M1** Saleh | F08 `Core/Folders/`; F09 `Core/Groups/`, `Features/Groups/` — **M4** |
| **M-G** | F11 | **M1** Saleh | **M3** Tasbeeh | F11 `Core/Tutor/`, `Features/Tutor/` (13 files) + 8 test files — **M2** (code written before reassignment) |
| **M-H** | F12 + F16 | **M5** Fatema | **M2** Mohammed | F12 `Core/Admin/`, `Features/Admin/` (14) — **M4**; F16 `Core/Groups/Moderation/`, `GroupChat*` — **M5** |
| **M-I** | F13 | **M3** Tasbeeh | **M5** Fatema | F13 `Core/Payments/` (17 files), `Features/Subscription/` — **M3** |
| **M-J** | F15 | **M2 + M3** (shared) | **M4** Shahad | Coach home / chat / citation / retrieval — **M2**; study-path view + view model — **M3** |

**Previous per-member position (doc 13, doc 02 §7, `docs/handover/README.md`):**

| Member | Developed | Tested |
|---|---|---|
| M1 Saleh | F01, F11, F14 | F03, F05, F08, F09 |
| M2 Mohammed | F03, F05, F15 (co) | F02, F10, F12, F16 |
| M3 Tasbeeh | F06, F07, F13, F15 (co) | F01, F11, F14 |
| M4 Shahad | F02, F08, F09, F10 | F04, F15, F17 |
| M5 Fatema | F04, F12, F16, F17 | F06, F07, F13 |

---

## 3. Previous → current group mapping (the label hazard)

Every label below is **reused**. Only two kept their contents; eight changed meaning. This mapping is the
authoritative decoder for any older sentence in the repository that cites a group label.

| Label | 23 Nov 2026 contents | 1 Dec 2026 contents | Developer change | Tester change |
|---|---|---|---|---|
| **M-A** | F01 + F14 | **F01 + F02 + F14** | +F02 | — |
| **M-B** | F02 + F10 | **F03 + F04** | M4 → **M2** | M2 → **M4** |
| **M-C** | F03 + F05 | **F11** | M2 → **M2** (same member, new feature set) | M1 → **M3** |
| **M-D** | F04 + F17 | **F06 + F07** | M5 → **M3** | M4 → **M5** |
| **M-E** | F06 + F07 | **F13** | M3 → **M3** (same member, new feature set) | M5 → **M5** |
| **M-F** | F08 + F09 | **F08 + F09** | — ✅ unchanged | — ✅ unchanged |
| **M-G** | F11 | **F10** | M1 → **M4** | M3 → **M2** |
| **M-H** | F12 + F16 | **F05 + F17** | M5 → **M5** (same member, new feature set) | M2 → **M1** |
| **M-I** | F13 | **F12 + F16** | M3 → **M5** | M5 → **M2** |
| **M-J** | F15 | **F15** | M2+M3 → **M3+M2** (author order only) | — ✅ unchanged |

**Per-feature view** (the only form that is safe to act on):

| Feature | Developer 23 Nov → 1 Dec | Tester 23 Nov → 1 Dec |
|---|---|---|
| F01 | M1 → M1 | M3 → M3 |
| **F02** | **M4 → M1** | **M2 → M3** |
| F03 | M2 → M2 | **M1 → M4** |
| **F04** | **M5 → M2** | M4 → M4 |
| **F05** | **M2 → M5** | M1 → M1 |
| F06 | M3 → M3 | M5 → M5 |
| F07 | M3 → M3 | M5 → M5 |
| F08 | M4 → M4 | M1 → M1 |
| F09 | M4 → M4 | M1 → M1 |
| F10 | M4 → M4 | M2 → M2 |
| **F11** | **M1 → M2** | M3 → M3 |
| F12 | M5 → M5 | M2 → M2 |
| F13 | M3 → M3 | M5 → M5 |
| F14 | M1 → M1 | M3 → M3 |
| F15 | M2+M3 → M3+M2 | M4 → M4 |
| F16 | M5 → M5 | M2 → M2 |
| **F17** | M5 → M5 | **M4 → M1** |

**Bold** = changed. **Four developer changes, three tester changes, eleven of seventeen features untouched.**

---

## 4. Reassigned features — the evidence that must travel with them

Each newly responsible developer **inherits** the existing implementation. Source of every figure below:
`git log --all --format='%an' -- <feature paths>`, measured 1 Dec 2026 at `40fd59d3`. **Mailmap-resolved**
(`malmadhoo` → Mohammed, `SalehAbdulla` → Saleh, `FatemaGhareeb` → Fatema).

| Feature | → New developer | Authors already in the code | Existing PR (author, head → base) | Must NOT be restarted |
|---|---|---|---|---|
| **F02** | **M1** Saleh | M1 **21**, M2 3, M4 **0** | none open | `Features/Library` + `Core/Materials`; 11 screens; I05 missing |
| **F04** | **M2** Mohammed | M2 **119**, M1 15, M5 **0** | **#169** (Mohammed, `feat/F04-Tech-Architecture-Cost` → `main`) | E08 exists **only** in #169; 9 screens |
| **F05** | **M5** Fatema | M2 **91**, M1 17, **M5 0** | **#170** (Mohammed, `feat/F05-Quiz-Generation` → `main`) | `Features/Quizzes` (6 files on develop) + the unmerged stack #169 ⊂ #170 ⊂ #168 |
| **F11** | **M2** Mohammed | M2 **124**, M1 38 | **#168** (Mohammed, `feat/F15-Study-Companion` → `main`) | 13 files on the branch, **41 in #168**; application-unreachable |

> **Three of these four moves return a feature to its dominant historical author** (F02 → M1, F04 → M2,
> F11 → M2). **F05 is the single exception** — it moves *away* from its author, M2, to M5, who has **no commit
> in F05 at all**. That asymmetry is the largest transfer risk in this transition and is disclosed in
> [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md) and in M5's handover.

**F15 is untouched.** The approved internal split is preserved exactly — see [doc 17 §10](17-FIGMA-FEATURE-MAP.md):

| Owner | Scope | Screens |
|---|---|---|
| **M2** | retrieval + generation layer (`Core/Coach/{RetrievalService, LocalRetrievalService, Embedding, TextChunk, Citation}`, `Features/Coach/{CoachHome, CoachChat, CitationSheet}*`, `Core/AI/{AIRouter, AITier, AIProvider, OnDeviceProvider, PromptTemplates}`) | H01–H04, H07, H08 |
| **M3** | adaptation + planning layer (planner + router integration, "Add all to plan" → F06 `StudyPlanStore`) | H05, H06 |

**Neither edits the other's files**; a `Citation`/`StudyPath` contract change is raised before code.

---

## 5. Historical contribution protection — the binding rules

These are the guarantees this transition is bound by. They come from [doc 24](24-PROJECT-RULES.md) `OWN-01`–`OWN-20`
(statements live there; this record does **not** restate the numbered rules).

| Guarantee | How it is honoured here |
|---|---|
| Existing commits and SHAs are never rewritten | No rebase, amend, reset, cherry-pick or history edit is part of this change |
| Actual commit authorship is preserved | `.mailmap` is **byte-identical**; `git shortlog -sne --all` still reports 1822 / 1252 / 649 / 25 / 23 |
| Historical feature ownership is preserved | §2 reproduces the 23 Nov allocation verbatim |
| Original Figma frame authors are preserved | **No frame renamed.** F16 frames stay `Saleh_202300540`, F17's stay `Tasbeeh_202305409`, F02's stay `Shahad_202305767`, F11's stay `Mohammed_202401702` — because a suffix records **who drew it**, never who owns it ([doc 03 §1](03-SCREEN-INVENTORY.md)) |
| Existing implementation and tests are preserved | No test is disabled, weakened or deleted; **F05's 91 Mohammed commits and PR #170 are inherited, not replaced** (`OWN-19`) |
| Sprint contribution evidence is preserved | `research/sprints/sprint-0…3/` untouched — including sprint-1/2/3 allocations, which are **not** retro-rewritten |
| Historical pull requests are preserved | #164–#172 all remain open with their original authors, branches, commits and discussions |
| Historical testing evidence is preserved | `research/testing/F03-saleh.md`, `F07-saleh.md`, `F09-saleh.md`, `F15-saleh.md` untouched and still attributed to M1 (`OWN-16`) |
| A responsibility change transfers no credit | Stated in every file this change touches |
| Ownership is not repository access | §9 — no lane or permission changed |
| Discrepancies are surfaced, not resolved | §8 and §10 |

**The one sentence that governs every inherited feature:** *a new developer inherits the responsibility to
review, extend, test and own the existing code — not the authorship of it.*

---

## 6. Implementation state at the transition, and remaining work transferred

Status vocabulary is deliberate: **merged** ≠ **pushed with an open PR** ≠ **implemented but unverified** ≠
**partially implemented** ≠ **blocked**. A file existing is not completion; a commit existing is not completion.

| F | Dev after transition | State at 1 Dec 2026 | Branch / PR carrying it | Remaining work transferred |
|---|---|---|---|---|
| F01 | M1 | 15 screens; `T-F01-01` sign-out dialog **not implemented**; `T-F01-B1`–`B5` **blocked** | merged | 7 actionable, 5 blocked |
| **F02** | **M1** | 11 screens; import (`T-F02-01`) + list (`T-F02-02`) implemented and **merged**; text viewer, filter/action sheets and compression policy not built; viewer withdrawn (C10) | merged | viewer, filter/action sheets, compression policy — **2 open decisions**. *(I05 invite code/share belongs to **F08**, not F02; corrected 1 Dec 2026.)* |
| F03 | M2 | 20 files on `develop`; 7 screens; 12 exports | **#135 MERGED 2026-10-28** (verified live) | runtime verification only — the code is merged |
| **F04** | **M2** | 9 screens; 18 exports; **E08 only in #169** | **#169** | E08 integration, F04-D1–D3 |
| **F05** | **M5** | 6 files on `develop`; rest only in the stack; 10 screens | **#170** | session/scorecard/review screens, C01 |
| F06 | M3 | 9 canonical frames; **6 of 9 screens**; no month view, no time-block grid | #165, #172 + 4 local branches | requirements A–E, month view, availability grid |
| F07 | M3 | 6 frames; **1 of 6 screens**; only `85:2291` wired | merged (#130/#133) | 5 screens, Subject Details navigation |
| F08 | M4 | 7 screens; I01/I02/I06 done (I06 = local persistence, **no authorization enforcement**); **I05 missing** | merged | I05 — **blocked `F08-DC1`** |
| F09 | M4 | 9 screens; **other players simulated, no realtime backend**; M13 unlocated | **#166** | resync, realtime, M13 |
| F10 | M4 | I15–I17 + shared M05 done; **I18 unverified**; `BookmarkStore` empty | merged | Firestore store, I18 |
| **F11** | **M2** | 11 screens; 13 files on branch, **41 in #168**; internally connected but **application-unreachable** | **#168** | wiring, J02 evidence unverified |
| F12 | M5 | 9 screens; authorization = UI gate + claim + **static, unexecuted** rules | merged | rules execution, 4 open decisions |
| F13 | M3 | 34 frames; Tap sandbox **UNVERIFIED**; simulated gateway; `D29`/`D30` **rejected** | **no PR of its own** — *`#154` is **F06** session reminders, not F13* (corrected 1 Dec 2026) | sandbox verification, `R25` conflict |
| F14 | M1 | 9 screens; B10–B13 carry an **unassigned feature tag**; sign-out confirmation missing | merged | `T-F14-03`/`T-F14-04` partial |
| F15 | M2 + M3 | 8 screens; **duplicate Coach/Companion surfaces**; **one failing engine test** recorded (not fixed) | **#168**, **#171** | dedupe surfaces, fix the test, F15-D2/D4 |
| F16 | M5 | model + policy exist (262 lines); **no UI in the baseline**; moderator permanence "written twice, executed zero times" | merged | full moderation UI, 4 open decisions |
| F17 | M5 | engine complete (318 lines); **`Features/Recall` absent**, not wired in `AppContainer` | `feat/F17-recall-space` — **branch only, no PR** (verified live 1 Dec 2026) | all UI screens, wiring, 2 decisions |

**Not done deliberately:** no task was marked incomplete because M1 has not merged its PR (#168–#172 are
recorded as *pushed, awaiting review/merge*), and none was marked complete because a file or commit exists
(F12 and F13 remain **runtime NOT RUN**). **`#135` is excluded from that list: it is MERGED** (verified
2026-12-01), so F03's code is on `develop`, not awaiting a merge.

---

## 7. Independent testing after the transition

**Ownership independence — satisfied.** No member tests a group they develop. Verified 17/17.

| Member | Testing groups | Features | Groups |
|---|---|---|---|
| M1 Saleh | M-F, M-H | F08, F09, F05, F17 | **2** |
| M2 Mohammed | M-G, M-I | F10, F12, F16 | **2** |
| M3 Tasbeeh | M-A, M-C | F01, F02, F14, F11 | **2** |
| M4 Shahad | M-B, M-J | F03, F04, F15 | **2** |
| M5 Fatema | M-D, M-E | F06, F07, F13 | **2** |

All 17 features covered exactly once; exactly two groups per member; no self-testing.

**Authorship independence — NOT satisfied for every member.** Disclosed in full in
[doc 02 §7.1](02-FEATURE-LIST-OWNERSHIP.md). Summary: M1 authored **10** F08 commits (sole author), **22** F09,
**17** F05 and **2** F17 commits, so his two testing groups are **not academically independent**. F05/F08/F09
were already conflicted under the 23 Nov allocation; **F17 is new**. M3 has 1 commit each in F01 and F14
(partial). M2, M4 and M5 are clean.

**Not changed:** no tester assignment was altered and **no substitute reviewer was appointed**, because that
requires separate approval. Whether a substitute reviewer is required for M-F and M-H is an **open question for
the tutor and the team leader**.

**Preserved:** every previous test log, tester attribution and testing contribution. Note the pre-existing
mismatch — M1's logs cover F03/F07/F09/F15 while his *previous* assignment was F03/F05/F08/F09 — so **F05 and
F08 logs are missing** and F07/F15 logs relate to features he was not assigned. Recorded, not retitled.

---

## 8. The development-group count discrepancy

| Requirement as previously recorded | Position from 1 Dec 2026 | Status |
|---|---|---|
| Ten groups, M-A – M-J | **Met** — ten groups | ✅ |
| Seventeen original features, each in exactly one group | **Met** — 17/17 | ✅ |
| Two independent testing groups per member | **Met** — 2 each | ✅ |
| One shared development group | **Met** — M-J (F15), M2 + M3 | ✅ |
| One primary development group for M1 | **Met** — M-A | ✅ |
| **Two development groups per member** | **NOT met for M1** — he holds **one** (M-A). M2–M5 hold two each (M2 and M3 sharing M-J) | ❌ **conflict disclosed** |

**This is reported as a conflict, not as met and not with an invented exemption.** M1's three features as
developer still satisfy the rubric's separate *"each student must develop at least two features"* clause, which
is a different requirement from the group convention. **Resolution belongs to the tutor and the team leader.**

---

## 9. What this transition deliberately did NOT do

| Not done | Why |
|---|---|
| Change `tools/check-lane.sh` | Access control. `OWN-12`: ownership ≠ edit access. Needs **separate approval** |
| Change branch protection or merge rights | `D26` — M1 alone merges into `develop`/`main` |
| Reduce or broaden any member's repository access | `OWN-13` (M1 owner-wide) and `OWN-14` (M3 project-wide editing) **both preserved** |
| Create, close, retarget or merge a pull request | Separate approval; **#167 in particular is untouched** |
| Create GitHub issues, milestones, labels or project items | **None exist** — the audit found **0 issues, 0 milestones, 0 projects**. Creating a tracker would be new invention and a duplicate. **No GitHub metadata was changed.** |
| Rename any Figma frame | A suffix records authorship, not ownership |
| Edit `D29`/`D30`, rejected scope, or add any functional requirement | Out of scope for an administrative task |
| Rewrite `research/sprints/sprint-0…3/` | Historical sprint evidence |
| Touch any Swift, backend, CI or Figma design file | Out of scope by instruction |

---

## 10. Academic documentation discrepancy — **unresolved**

Two different allocations already exist in the graded material. This record surfaces both rather than letting
either silently win.

| Source | Allocation recorded | Relationship to 1 Dec 2026 |
|---|---|---|
| **Design Document §7** — `deliverables/submission/01-Design-Document/DESIGN-DOCUMENT.md`, the source of the **submitted 197-page PDF and DOCX** | F01 M1/**M5** · F02 M1/M3 · F03 M2/**M1** · F04 **M2**/M4 · F05 **M2**/**M5** · F06 M3/**M2** · F07 M3/**M1** · F08 M4/**M3** · F09 M4/M1 · F10 M4/**M3** · F11 **M2**/**M4** · F12 **M4**/M2 · F13 M3/M5 · F14 M1/M3 · F16 M5/**M4** · F17 M5/**M2** | **differs on 11 of 16 listed features** |
| **Bundle guide (Markdown)** — `deliverables/submission/README.md` | inspected at `40fd59d3`: this **Markdown** file holds no M-A–M-J table | doc 02's "page 2" claim referred to the **three-page PDF**, not this file — see the corrected row below |
| **Prototype Submission README (PDF)** — **`Section01 - Group03(4).pdf`** | **not present in this repository; not inspected** — M3 reports it **does** contain allocation tables | ⚠️ **LIMITATION (corrected 1 Dec 2026):** no claim is made about the PDF's contents. If it confirms the ten-group table, doc 02's original provenance was **correct** and should be restored, cited to the PDF. Full note: [doc 26 §1](26-ACADEMIC-ALLOCATION-RECONCILIATION-2026-12-01.md) |
| **doc 02 §2.3 / this record** | the 1 Dec 2026 allocation | **authoritative in-repo** |

**Consequences, stated plainly:**
1. The **submitted PDF/DOCX** now disagree with the in-repo allocation on most features. A revised submission
   requires a **rebuild and a re-submission decision that is NOT made here**.
2. The **original PDF, DOCX, ZIP, `.fig`, Prototype Submission README and historical sources are preserved
   unchanged** — nothing overwritten, rebuilt or resubmitted.
3. The **three-page Prototype Submission README is a different artefact from the 197-page Design Document** and
   the two must not be conflated when this is discussed with the tutor.
4. **No tutor approval, academic exemption or approval timestamp is claimed.**

---

## 11. Outstanding approvals this record cannot supply

| # | Item | Owner |
|---|---|---|
| 1 | Formal team approval of the four developer and three tester changes | M1 on behalf of the team |
| 2 | Written confirmation that a ten-group structure with **one** development group for M1 is assessment-compatible | M1 |
| 3 | Decision on how the Design Document discrepancy (§10) is presented to the tutor | M1 + team |
| 4 | Decision on whether M-F / M-H need a substitute independent reviewer (§7) | M1 + tutor |
| 5 | Lane / access-control reconciliation (`tools/check-lane.sh`) | separate approval |
| 6 | Any review or merge of the branch carrying this record | **M1 alone** |

---

## 12. Evidence basis of this record

Measured on 1 Dec 2026 against `feat/ios-native-polish` at `40fd59d3`:

- **Authorship:** `git log --all --format='%an' -- <feature path>` per directory under
  `ios/StudyForge/StudyForge/Features/` and `Core/`, mailmap-resolved.
- **Totals:** `git shortlog -sne --all` — 1822 M1 · 1252 M3 · 649 M2 · 25 M5 · 23 M4.
- **Branches and PRs:** `gh pr list --state open` (9 open) and `git branch -a`.
- **Issues / milestones / projects:** `gh issue list --state all` → `[]`; `gh api …/milestones` → `[]`;
  `gh project list` → empty.
- **Ancestry:** `git merge-base` shows `origin/develop` is an ancestor of HEAD; HEAD is **901 commits ahead**.
- **Task identifiers:** **69** unique `T-Fxx-nn` in `docs/handover/*.md`; **151** provisional identifiers in
  [doc 23](23-TASK-ID-REGISTER.md); **0 renumbered**.




