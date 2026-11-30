# StudyForge — F01–F17 implementation readiness and Figma update report

Generated 2026-11-28T18:44:03.951Z from the **applied** repository files on `feat/ios-native-polish` @ `1bb9a86d`.
Evidence: the 17 feature handovers, 5 member handovers, 5 agent entry points, `docs/design/DESIGN-MANIFEST.json`,
233 specifications, 59 newly published PNGs, `COMMIT-PLAN.json` and the actual `git diff` — not earlier summaries.

> ## Amendment — narrowed and corrected when published into `docs/`
>
> **The body below is the report as prepared on 2026-11-28 and is preserved as written.** This block records
> only what changed **after** it was generated, and what a reader must not infer from it.
>
> **1. Nothing is approved, committed, pushed or merged.** This report was applied to the working tree only.
> The 325-commit plan is a **plan**; not one commit exists. Push and pull request are separate approvals, and
> merging remains Saleh's alone.
>
> **2. Three defects in the earlier delivery were found and fixed in this same change** — they are *not* fixed
> in the text below, which still describes the state before the fix:
>
> | Defect | Where | Fix applied |
> |---|---|---|
> | The `## Design references (M06)` block was appended **twice** to all four agent entry points | `docs/TODO-M2…M5-*.md` | second copy removed; one heading per file (verified `grep -c` = 1) |
> | The applied F01 handover still carried a banner saying *"Proposed replacement … **Not applied**"* | `docs/handover/F01-AUTHENTICATION.md` | banner replaced with a correct provenance line; body untouched (1,170 lines preserved) |
> | The handover index was never updated by Batches 01–03 | `docs/handover/README.md` | F01 reference count corrected (`30 exports` → 52 references); proposal pointer added; the M4 surname discrepancy surfaced rather than "fixed" |
>
> **3. Four companion documents now exist that this report predates** — it does not mention them, and they do
> not contradict it: [doc 20 · Decision Register](20-DECISION-REGISTER.md) (status and approval evidence for
> every `D`/`Q`/`R` and every feature-local id), [doc 21 · Cross-feature contracts](21-CROSS-FEATURE-CONTRACTS.md),
> [doc 22 · Ownership change proposal](22-OWNERSHIP-CHANGE-PROPOSAL.md) (**not in force**), and
> [doc 23 · Task identifier register](23-TASK-ID-REGISTER.md) (**pending approval**, 151 proposed ids), plus
> [`docs/design/TRACEABILITY-INDEX.md`](design/TRACEABILITY-INDEX.md) (233 references, every PNG and
> specification path existence-checked).
>
> **4. The "87 task identifiers" figure below is one population and the 151 in doc 23 is another.** The 87 are
> identifiers **already found** in the 17 handovers; the 151 are **new ids proposed** for the nine features
> that had none. They must never be added together (doc 23 §1).
>
> **5. Ownership is unchanged.** The member sections below list the development split **as doc 02 records it
> today**. The redistribution in doc 22 (F02→M1, F11→M2, F12→M4) is preliminarily approved only and is **not**
> reflected anywhere in this file or in the handovers.
>
> **6. No runtime evidence exists.** Every "implemented" statement in this report is a **source read**. Nothing
> here was executed; SwiftUI behaviour, Dynamic Type/VoiceOver, Dark/Light rendering and Arabic RTL all
> require **macOS + Xcode** verification and are claimed nowhere.
>
> **7. §9 of this report is still accurate** — the files it lists as *local only* remain local only, and this
> amendment adds these to that list: `docs/20`, `docs/21`, `docs/22`, `docs/23`, `docs/24`,
> `docs/design/TRACEABILITY-INDEX.md` and `docs/TEAM-READINESS-REPORT.md` itself.
>
> **8. F08's gaps were resolved **after** this report, in the handover — read `F08-FOLDERS.md` §10–§12.** The
> labels **"INSUFFICIENT DOCUMENTATION"** in §2 and §5 below, and the note at §7 that F08 *"has no stable task
> ids"*, describe the state on **2026-11-28** and are **superseded**:
>
> | F08 aspect | Now recorded in the handover |
> |---|---|
> | I05 — *"missing"* | **Design published** (`85:1262` dark · `1:2335` light · PNG + specification); **SwiftUI absent**; §10.7 replaces the shorthand |
> | I06 — *"local-only"* | **UI + local persistence present; per-user authorization absent**, with the uid/name root cause named; §11 |
> | `F08-DC1` | **Option C (Phased Invitation Architecture) preliminarily approved**; Options A/B preserved; §10 |
> | Authorization | **Option C preliminarily approved** + `F08-PR01…PR10`; §11 — **no authoritative identifier exists** |
> | Continuation | §9 (existing) + §11.4 (18 proposed acceptance scenarios) + §11.5 (six separate readiness lines) |
> | Runtime | **still none** — no F08 screen has been executed |
>
> A **cross-feature contract `C-13`** was added to `docs/21` for F08, which previously had none.
>
> **9. Two deferred frames were resolved on 2026-11-29 and the F03/F08 design counts changed.** `946:88` and
> `946:66` were read from the existing extraction chunks, verified as **F03** states, and published as
> **supplementary** references `D05b` (rename sheet, state of `D05`) and `D03b` (delete confirmation, state of
> `D03`) — see `F03-SUMMARIES.md` §24. **References 233 → 235 · deferred 14 → 12 · rejected 5 · the 252 extracted
> frames unchanged.** F08 gained **no** design: its I03 rename/colour/delete states are now explicitly recorded as
> **DESIGN MISSING** (`F08-FOLDERS.md` §13), correcting any impression that F08's design coverage was complete.
>
> **10. Reporting corrections — 2026-11-29.** Six statements in earlier reports were imprecise. Corrected here so no
> reader inherits them:
>
> | # | Was stated | **Correct statement** |
> |---|---|---|
> | 1 | *"294 design assets"* | **Both 294 and 298 are right at their own date.** `294` was the **M03 publication package** (233 specs + 59 new PNGs + 2 indexes). `298` is the **current actual count** = **235 specs + 61 PNGs + 2 indexes**, because `D03b`/`D05b` added 2 + 2. Always quote the date with the number. |
> | 2 | *"342/343 paths = N commits"* | **Path count ≠ commit count.** A **replacement** of an already-published file keeps the same path but **still needs its own commit** — one file per commit (`D18`). Paths and commits are equal only when no replacement occurs. |
> | 3 | *"blocked on Figma access"* | **Access was never the blocker after 2026-11-29.** The blocker is **throughput**: the M02 pipeline returns **one frame per MCP call** (~35 KB against a 48 KB cap), so 27 specifications cost ~27 sequential calls. Access works — inventing assets because of *throughput* would be dishonest in a different way. |
> | 4 | *"documentation is available to members"* | **Locally prepared ≠ published.** Every document in this set is a **working-tree change**; `HEAD` is still `1bb9a86d` and **nothing has been pushed**. Until a commit + push + merge is approved, members **cannot** read these files on GitHub. |
> | 5 | *"397 paths"* | **An estimate, not a measurement.** Tier B = 343 + 54 = 397 **only if** all 27 frames are published with specifications. It must be **recomputed from the manifest** once the specs exist. |
> | 6 | *"F16/F17 engines complete"* | **Source presence only.** A file existing at a path with an approximate line count is **not** evidence it compiles, passes tests, or is wired. No engine, policy or rule set in this repository is claimed complete, tested or working. |
>
> **11. Live Figma verification on 2026-11-29 changed the design picture — read `docs/design/README.md` §"Fresh
> Figma verification".** Access was obtained through the repository's own `tools/figma-cli.js` (Figma MCP,
> read-only). Measured against the live file: **273 `DARK_*` frames, was 252 → +21 new, 0 removed**, and
> **21 design/sample frames + 6 screen-shaped harnesses = the reported 27 supplementary frames, reconciled
> exactly**. 17 of the 21 carry an explicit `_SAMPLE` suffix, so the file itself marks them as simulation; two
> further `TEST_ONLY` nodes are 334 px inspector tooling and **are not screens**.
> **This repository's 235 specifications and 61 PNGs remain the 2026-11-28 snapshot** and therefore predate both
> the 21 new frames and the correction round — including the published `D05b`/`D03b`. Fresh exports are **not yet
> published** (naming/classification of the 27 is pending approval), so **no design count in this report should be
> read as current.** A live design-file/repo drift was also found: the Figma annotation `1070:4` cites
> `docs/19-PROTOTYPE-FINAL-SPRINT-PLAN.md` and two `tools/figma-*-audit.js` files that **do not exist here**.

## The answer, stated first

**Can every member use their own Cline agent to continue their assigned features from the updated designs and existing code?**

**Not universally — and the gaps are specific.**

| Answer | Features | Why |
|---|---|---|
| **Yes for the unblocked tasks** (37 tasks) | F01, F04, F06, F07, F12, F16, F17 | Numbered tasks with status, files and acceptance; their blocked tasks are named individually in §5 and §7 |
| **Design-ready, task sequencing not quotable** | F02, F03, F05, F08, F09, F10, F11, F14, F15 | Design register and SwiftUI guidance complete, but the handovers document work **without stable task ids** |
| **No — blocked by decision** | F13 | C04/R25, C08 (rejected D29/D30 still drawn) and J-10; 7 of its 9 tasks are otherwise documented |

Across 17 features: **87 task identifiers** — **44 ready**, **43 blocked by decision**, **0 insufficient**. Plus **14 decision identifiers** (not tasks).

## 1. Method and claim discipline

| Claim | Rule |
|---|---|
| **Documented fact** | Quoted from an applied file with its path; a task status is the handover's own status column |
| **Derived fact** | Computed (counts, diffs) and reproducible from the same files |
| **Proposed guidance** | Labelled as guidance, never as an approved requirement |
| **Runtime evidence** | **None exists for any feature** — no device, simulator or screenshot evidence is recorded |
| **Design approval** | Extraction is not approval: every reference is `PENDING_REVIEW` unless a handover links it |

## 2. Project-wide readiness matrix

| Feature | Owner | Tester | Refs | New | Tasks | Ready | Blocked | Verdict |
|---|---|---|---|---|---|---|---|---|
| **F01** Authentication & Role-Based Onboarding | M1 | M3 | 37 | 22 | 12 | 7 | 5 | **PARTIALLY READY** |
| **F02** Material Upload & Course Library | M4 | M2 | 11 | 0 | 0 (no ids) | 0 | 0 | **INSUFFICIENT DOCUMENTATION** |
| **F03** AI Summary & Notes Generation | M2 | M1 | 7 | 0 | 0 (no ids) | 0 | 0 | **INSUFFICIENT DOCUMENTATION** |
| **F04** Flashcards & Spaced Repetition | M5 | M4 | 10 | 1 | 12 | 6 | 6 | **PARTIALLY READY** |
| **F05** Quiz Generation & Analytics | M2 | M1 | 10 | 0 | 0 (no ids) | 0 | 0 | **INSUFFICIENT DOCUMENTATION** |
| **F06** Study Plan & Adaptive Re-planning | M3 | M5 | 34 | 20 | 6 | 4 | 2 | **PARTIALLY READY** |
| **F07** Progress Tracking | M3 | M5 | 7 | 1 | 7 | 2 | 5 | **PARTIALLY READY** |
| **F08** Shared Study Folders | M4 | M1 | 8 | 0 | 0 (no ids) | 0 | 0 | **INSUFFICIENT DOCUMENTATION** |
| **F09** Group Revision Spaces | M4 | M1 | 10 | 0 | 0 (no ids) | 0 | 0 | **INSUFFICIENT DOCUMENTATION** |
| **F10** Resource Bookmarking | M4 | M2 | 9 | 0 | 0 (no ids) | 0 | 0 | **INSUFFICIENT DOCUMENTATION** |
| **F11** Tutor Content Studio | M1 | M3 | 11 | 0 | 0 (no ids) | 0 | 0 | **INSUFFICIENT DOCUMENTATION** |
| **F12** Admin Content Management | M5 | M2 | 17 | 8 | 14 | 7 | 7 | **PARTIALLY READY** |
| **F13** Subscription & Payments (Tap) | M3 | M5 | 29 | 7 | 9 | 7 | 2 | **BLOCKED BY DECISION** |
| **F14** Notifications & Reminders | M1 | M3 | 9 | 0 | 0 (no ids) | 0 | 0 | **INSUFFICIENT DOCUMENTATION** |
| **F15** AI Study Companion | M2+M3 | M4 | 8 | 0 | 0 (no ids) | 0 | 0 | **INSUFFICIENT DOCUMENTATION** |
| **F16** Admin-Moderated Group Chat | M5 | M2 | 9 | 0 | 13 | 6 | 7 | **PARTIALLY READY** |
| **F17** Active Recall Space | M5 | M4 | 7 | 0 | 14 | 5 | 9 | **PARTIALLY READY** |

`New` = references absent from the repository before this sync. Of the 59, **three are previously unexported screens** (B05, B06, B07) and **56 are state/variant/supplementary frames** of screens that already existed — **no new canonical screen was designed**.

## 3. Totals reconciled

| Reported | Actual | Source |
|---|---|---|
| 252 extracted frames | **252 accounted** = 233 published + 5 rejected + 14 deferred | `DESIGN-MANIFEST.json` |
| 233 selected references | **233** across 17 features | manifest `features[].screens` |
| 59 new PNG exports | **59** — 3 screens + 56 state frames; 0 new canonical screens | `COMMIT-PLAN.json` design-png |
| 233 specifications | **233**, one per published reference | `docs/design/specifications/` |
| 294 new files | **294** = 292 assets + manifest + index | `git status -uall` |
| 31 modified files | **31** = 3 (Batch 02) + 28 (Batch 03) | `git status --porcelain` |
| 325 changed files | **325** = 294 + 31 | `COMMIT-PLAN.json` |

### Commit and push status — actual

| State | Value |
|---|---|
| Commits created for this delivery | **0** — none of the 325 planned commits exists |
| Staged | **0** |
| Pushed | **nothing** — origin has no delivery commit or branch from this work |
| Branch / HEAD | `feat/ios-native-polish` @ `1bb9a86d` |
| develop / main | untouched; `origin/develop` is 377 commits behind this branch |

**The files exist locally in the working tree only.** Nothing of this delivery is on GitHub yet — the largest remaining risk, closed only by Gate B (commit) and Gate C (push).

## 4. Member sections

## M1 — Saleh Abdulla

| Feature | Refs | New | Tasks | Ready | Blocked | Verdict | Handover |
|---|---|---|---|---|---|---|---|
| F01 | 37 | 22 | 12 | 7 | 5 | **PARTIALLY READY** | `docs/handover/F01-AUTHENTICATION.md` |
| F11 | 11 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F11-TUTOR.md` |
| F14 | 9 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F14-NOTIFICATIONS-SETTINGS.md` |

| Measure | Value |
|---|---|
| Features | F01 · F11 · F14 |
| Task ids | 12 |
| Ready / blocked | 7 / 5 |
| Design references | 57 |
| Newly published PNGs | 22 |
| Specifications | 57 |
| Member handover | `docs/handover/members/M1-SALEH.md` |
| Coding entry point | `docs/handover/members/M1/StudyForge-M1-Saleh-Master-Cline-Prompt.md` |

**Recommended starting point:** `F01 T-F01-01` — the first task in your feature order whose handover status is implementable.
**What to tell your Cline agent first:** *"Read `docs/design/DESIGN-MANIFEST.json`, `docs/design/README.md` and the §M06 section of `docs/handover/F01-AUTHENTICATION.md`, `docs/handover/F11-TUTOR.md`, `docs/handover/F14-NOTIFICATIONS-SETTINGS.md`. For `F01 T-F01-01`, list the screen id, node id, whether the reference is new/changed/unchanged, the Swift file you will change and what you will not change — then stop for my approval."*

## M2 — Mohammed Almadhoon

| Feature | Refs | New | Tasks | Ready | Blocked | Verdict | Handover |
|---|---|---|---|---|---|---|---|
| F03 | 7 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F03-SUMMARIES.md` |
| F05 | 10 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F05-QUIZZES.md` |
| F15 | 8 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F15-AI-COMPANION.md` |

| Measure | Value |
|---|---|
| Features | F03 · F05 · F15 |
| Task ids | 0 |
| Ready / blocked | 0 / 0 |
| Design references | 25 |
| Newly published PNGs | 0 |
| Specifications | 25 |
| Member handover | `docs/handover/members/M2-MOHAMMED.md` |
| Coding entry point | `docs/TODO-M2-mohammed.md` |

**Recommended starting point:** **none unblocked** — start with the decision that releases one (see §8).
**What to tell your Cline agent first:** *"Read `docs/design/DESIGN-MANIFEST.json`, `docs/design/README.md` and the §M06 section of `docs/handover/F03-SUMMARIES.md`, `docs/handover/F05-QUIZZES.md`, `docs/handover/F15-AI-COMPANION.md`. For the unblocked screens, list the screen id, node id, whether the reference is new/changed/unchanged, the Swift file you will change and what you will not change — then stop for my approval."*

## M3 — Tasbeeh Saeed

| Feature | Refs | New | Tasks | Ready | Blocked | Verdict | Handover |
|---|---|---|---|---|---|---|---|
| F06 | 34 | 20 | 6 | 4 | 2 | **PARTIALLY READY** | `docs/handover/F06-STUDY-PLANNER.md` |
| F07 | 7 | 1 | 7 | 2 | 5 | **PARTIALLY READY** | `docs/handover/F07-PROGRESS.md` |
| F13 | 29 | 7 | 9 | 7 | 2 | **BLOCKED BY DECISION** | `docs/handover/F13-PAYMENTS.md` |
| F15 | 8 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F15-AI-COMPANION.md` |

| Measure | Value |
|---|---|
| Features | F06 · F07 · F13 · F15 |
| Task ids | 22 |
| Ready / blocked | 13 / 9 |
| Design references | 78 |
| Newly published PNGs | 28 |
| Specifications | 78 |
| Member handover | `docs/handover/members/M3-TASBEEH.md` |
| Coding entry point | `docs/handover/members/M3/StudyForge-M3-Tasbeeh-Master-Cline-Prompt.md` · `docs/TODO-M3-tasbeeh.md` |

**Recommended starting point:** `F06 F06-N1` — the first task in your feature order whose handover status is implementable.
**What to tell your Cline agent first:** *"Read `docs/design/DESIGN-MANIFEST.json`, `docs/design/README.md` and the §M06 section of `docs/handover/F06-STUDY-PLANNER.md`, `docs/handover/F07-PROGRESS.md`, `docs/handover/F13-PAYMENTS.md`, `docs/handover/F15-AI-COMPANION.md`. For `F06 F06-N1`, list the screen id, node id, whether the reference is new/changed/unchanged, the Swift file you will change and what you will not change — then stop for my approval."*

## M4 — Shahad Ashoor

| Feature | Refs | New | Tasks | Ready | Blocked | Verdict | Handover |
|---|---|---|---|---|---|---|---|
| F02 | 11 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F02-LIBRARY.md` |
| F08 | 8 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F08-FOLDERS.md` |
| F09 | 10 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F09-GROUPS.md` |
| F10 | 9 | 0 | — | 0 | 0 | **INSUFFICIENT DOCUMENTATION** | `docs/handover/F10-BOOKMARKS.md` |

| Measure | Value |
|---|---|
| Features | F02 · F08 · F09 · F10 |
| Task ids | 0 |
| Ready / blocked | 0 / 0 |
| Design references | 38 |
| Newly published PNGs | 0 |
| Specifications | 38 |
| Member handover | `docs/handover/members/M4-SHAHAD.md` |
| Coding entry point | `docs/TODO-M4-shahad.md` |

**Recommended starting point:** **none unblocked** — start with the decision that releases one (see §8).
**What to tell your Cline agent first:** *"Read `docs/design/DESIGN-MANIFEST.json`, `docs/design/README.md` and the §M06 section of `docs/handover/F02-LIBRARY.md`, `docs/handover/F08-FOLDERS.md`, `docs/handover/F09-GROUPS.md`, `docs/handover/F10-BOOKMARKS.md`. For the unblocked screens, list the screen id, node id, whether the reference is new/changed/unchanged, the Swift file you will change and what you will not change — then stop for my approval."*

## M5 — Fatema Ghareeb

| Feature | Refs | New | Tasks | Ready | Blocked | Verdict | Handover |
|---|---|---|---|---|---|---|---|
| F04 | 10 | 1 | 12 | 6 | 6 | **PARTIALLY READY** | `docs/handover/F04-FLASHCARDS.md` |
| F12 | 17 | 8 | 14 | 7 | 7 | **PARTIALLY READY** | `docs/handover/F12-ADMIN.md` |
| F16 | 9 | 0 | 13 | 6 | 7 | **PARTIALLY READY** | `docs/handover/F16-MODERATION.md` |
| F17 | 7 | 0 | 14 | 5 | 9 | **PARTIALLY READY** | `docs/handover/F17-RECALL.md` |

| Measure | Value |
|---|---|
| Features | F04 · F12 · F16 · F17 |
| Task ids | 53 |
| Ready / blocked | 24 / 29 |
| Design references | 43 |
| Newly published PNGs | 9 |
| Specifications | 43 |
| Member handover | `docs/handover/members/M5-FATEMA.md` |
| Coding entry point | `docs/handover/members/M5/StudyForge-M5-Fatema-Master-Cline-Prompt.md` · `docs/TODO-M5-fatema.md` |

**Recommended starting point:** `F04 T-F04-01` — the first task in your feature order whose handover status is implementable.
**What to tell your Cline agent first:** *"Read `docs/design/DESIGN-MANIFEST.json`, `docs/design/README.md` and the §M06 section of `docs/handover/F04-FLASHCARDS.md`, `docs/handover/F12-ADMIN.md`, `docs/handover/F16-MODERATION.md`, `docs/handover/F17-RECALL.md`. For `F04 T-F04-01`, list the screen id, node id, whether the reference is new/changed/unchanged, the Swift file you will change and what you will not change — then stop for my approval."*

## 5. Feature sections (A–G, all 17)

### F01 · Authentication & Role-Based Onboarding

**A. Overview.** Owner **M1** · tester **M3** · group **A · Auth & onboarding** · design authorship per the frame suffixes.
*Purpose:* Take a verified human from launch to the signed-in home and through the profile wizard, without ever letting a client choose its own privileges.
*Documented contribution evidence:* no PR/commit references recorded in the handover.
*Handover:* `docs/handover/F01-AUTHENTICATION.md` (1171 lines) · refs **37** · specifications **37**.

**B. Existing work (documented, not re-audited).** 179 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (37).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| `10b` | `DARK_10b_RoleSelect_Tutor` | `1499:309` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1499-309) | not published | **added** | NEW | variant | `10b-role-select-tutor-dark-1499-309.png` | `DARK-10b-RoleSelect-Tutor__1499-309.json` | PENDING_REVIEW |
| `10c` | `DARK_10c_RoleSelect_Admin` | `1499:368` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1499-368) | not published | **added** | NEW | variant | `10c-role-select-admin-dark-1499-368.png` | `DARK-10c-RoleSelect-Admin__1499-368.json` | PENDING_REVIEW |
| `10d` | `DARK_10d_RoleSelect_CodeCleared` | `1499:250` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1499-250) | not published | **added** | NEW | variant | `10d-role-select-code-cleared-dark-1499-250.png` | `DARK-10d-RoleSelect-CodeCleared__1499-250.json` | PENDING_REVIEW |
| `10e` | `DARK_10e_Tutor_Setup_Saleh_202300540` | `1505:46` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1505-46) | not published | **added** | NEW | variant | `10e-tutor-setup-dark-1505-46.png` | `DARK-10e-Tutor-Setup-Saleh-202300540__1505-46.json` | PENDING_REVIEW |
| `10f` | `DARK_10f_Admin_Setup_Saleh_202300540` | `1505:88` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1505-88) | not published | **added** | NEW | variant | `10f-admin-setup-dark-1505-88.png` | `DARK-10f-Admin-Setup-Saleh-202300540__1505-88.json` | PENDING_REVIEW |
| `11c` | `DARK_11c_ProfileSetup_Academic_Year2_Saleh_202300540` | `1578:313` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1578-313) | not published | **added** | NEW | variant | `11c-profile-setup-academic-year2-dark-1578-313.png` | `DARK-11c-ProfileSetup-Academic-Year2-Saleh-202300540__1578-313.json` | PENDING_REVIEW |
| `11d` | `DARK_11d_ProfileSetup_Academic_Year3_Saleh_202300540` | `1578:372` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1578-372) | not published | **added** | NEW | variant | `11d-profile-setup-academic-year3-dark-1578-372.png` | `DARK-11d-ProfileSetup-Academic-Year3-Saleh-202300540__1578-372.json` | PENDING_REVIEW |
| `11e` | `DARK_11e_ProfileSetup_Academic_Year4_Saleh_202300540` | `1578:431` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1578-431) | not published | **added** | NEW | variant | `11e-profile-setup-academic-year4-dark-1578-431.png` | `DARK-11e-ProfileSetup-Academic-Year4-Saleh-202300540__1578-431.json` | PENDING_REVIEW |
| `11j` | `DARK_11j_AddCourse_Year1_Focused_Saleh_202300540` | `1663:397` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1663-397) | not published | **added** | NEW | variant | `11j-add-course-year1-focused-dark-1663-397.png` | `DARK-11j-AddCourse-Year1-Focused-Saleh-202300540__1663-397.json` | PENDING_REVIEW |
| `11k` | `DARK_11k_AddCourse_Year2_Focused_Saleh_202300540` | `1663:417` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1663-417) | not published | **added** | NEW | variant | `11k-add-course-year2-focused-dark-1663-417.png` | `DARK-11k-AddCourse-Year2-Focused-Saleh-202300540__1663-417.json` | PENDING_REVIEW |
| `11l` | `DARK_11l_AddCourse_Year3_Focused_Saleh_202300540` | `1663:437` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1663-437) | not published | **added** | NEW | variant | `11l-add-course-year3-focused-dark-1663-437.png` | `DARK-11l-AddCourse-Year3-Focused-Saleh-202300540__1663-437.json` | PENDING_REVIEW |
| `11m` | `DARK_11m_AddCourse_Year4_Focused_Saleh_202300540` | `1663:457` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1663-457) | not published | **added** | NEW | variant | `11m-add-course-year4-focused-dark-1663-457.png` | `DARK-11m-AddCourse-Year4-Focused-Saleh-202300540__1663-457.json` | PENDING_REVIEW |
| `11n` | `DARK_11n_AddCourse_Year1_Empty_Saleh_202300540` | `1673:207` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1673-207) | not published | **added** | NEW | variant | `11n-add-course-year1-empty-dark-1673-207.png` | `DARK-11n-AddCourse-Year1-Empty-Saleh-202300540__1673-207.json` | PENDING_REVIEW |
| `11o` | `DARK_11o_AddCourse_Year2_Empty_Saleh_202300540` | `1673:222` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1673-222) | not published | **added** | NEW | variant | `11o-add-course-year2-empty-dark-1673-222.png` | `DARK-11o-AddCourse-Year2-Empty-Saleh-202300540__1673-222.json` | PENDING_REVIEW |
| `11p` | `DARK_11p_AddCourse_Year3_Empty_Saleh_202300540` | `1673:237` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1673-237) | not published | **added** | NEW | variant | `11p-add-course-year3-empty-dark-1673-237.png` | `DARK-11p-AddCourse-Year3-Empty-Saleh-202300540__1673-237.json` | PENDING_REVIEW |
| `11q` | `DARK_11q_AddCourse_Year4_Empty_Saleh_202300540` | `1673:252` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1673-252) | not published | **added** | NEW | variant | `11q-add-course-year4-empty-dark-1673-252.png` | `DARK-11q-AddCourse-Year4-Empty-Saleh-202300540__1673-252.json` | PENDING_REVIEW |
| `13b` | `DARK_13b_StudyGoals_State8h_Saleh_202300540` | `1732:128` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1732-128) | not published | **added** | NEW | variant | `13b-study-goals-state8h-dark-1732-128.png` | `DARK-13b-StudyGoals-State8h-Saleh-202300540__1732-128.json` | PENDING_REVIEW |
| `13c` | `DARK_13c_StudyGoals_State20h_Saleh_202300540` | `1732:216` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1732-216) | not published | **added** | NEW | variant | `13c-study-goals-state20h-dark-1732-216.png` | `DARK-13c-StudyGoals-State20h-Saleh-202300540__1732-216.json` | PENDING_REVIEW |
| `14b` | `DARK_14b_ProfileSetup_Complete_375x667_Saleh_202300540` | `1753:198` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1753-198) | not published | **added** | NEW | variant | `14b-profile-setup-complete-375x667-dark-1753-198.png` | `DARK-14b-ProfileSetup-Complete-375x667-Saleh-202300540__1753-198.json` | PENDING_REVIEW |
| `14c` | `DARK_14c_ProfileSetup_Complete_RTL_Saleh_202300540` | `1753:254` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1753-254) | not published | **added** | NEW | variant | `14c-profile-setup-complete-rtl-dark-1753-254.png` | `DARK-14c-ProfileSetup-Complete-RTL-Saleh-202300540__1753-254.json` | PENDING_REVIEW |
| A01 | `DARK_01_Splash_Logo_Saleh_202300540` | `84:13` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=84-13) | published | unchanged | IDENTICAL | canonical | `A01-splash-dark-84-13.png` | `DARK-01-Splash-Logo-Saleh-202300540__84-13.json` | PENDING_REVIEW |
| A02 | `DARK_02_Onboarding_ValueProp_Saleh_202300540` | `84:24` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=84-24) | published | unchanged | IDENTICAL | canonical | `A02-onboarding-value-prop-dark-84-24.png` | `DARK-02-Onboarding-ValueProp-Saleh-202300540__84-24.json` | PENDING_REVIEW |
| A03 | `DARK_03_Onboarding_HowItWorks_Saleh_202300540` | `84:42` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=84-42) | published | unchanged | IDENTICAL | canonical | `A03-onboarding-how-it-works-dark-84-42.png` | `DARK-03-Onboarding-HowItWorks-Saleh-202300540__84-42.json` | PENDING_REVIEW |
| A04 | `DARK_04_Onboarding_AIPrivacy_Saleh_202300540` | `84:69` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=84-69) | published | unchanged | IDENTICAL | canonical | `A04-onboarding-ai-privacy-dark-84-69.png` | `DARK-04-Onboarding-AIPrivacy-Saleh-202300540__84-69.json` | PENDING_REVIEW |
| A05 | `DARK_05_SignUp_Email_Saleh_202300540` | `85:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2) | published | unchanged | IDENTICAL | canonical | `A05-signup-email-dark-85-2.png` | `DARK-05-SignUp-Email-Saleh-202300540__85-2.json` | PENDING_REVIEW |
| A06 | `DARK_06_SignUp_OTP_Verify_Saleh_202300540` | `85:27` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-27) | published | unchanged | IDENTICAL | canonical | `A06-verify-email-dark-85-27.png` | `DARK-06-SignUp-OTP-Verify-Saleh-202300540__85-27.json` | PENDING_REVIEW |
| A07 | `DARK_07_Login_Saleh_202300540` | `85:44` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-44) | published | unchanged | IDENTICAL | canonical | `A07-login-dark-85-44.png` | `DARK-07-Login-Saleh-202300540__85-44.json` | PENDING_REVIEW |
| A08 | `DARK_08_ForgotPassword_Request_Saleh_202300540` | `85:67` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-67) | published | unchanged | IDENTICAL | canonical | `A08-forgot-password-request-dark-85-67.png` | `DARK-08-ForgotPassword-Request-Saleh-202300540__85-67.json` | PENDING_REVIEW |
| A09 | `DARK_09_ForgotPassword_Confirm_Saleh_202300540` | `85:85` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-85) | published | unchanged | IDENTICAL | canonical | `A09-forgot-password-confirm-dark-85-85.png` | `DARK-09-ForgotPassword-Confirm-Saleh-202300540__85-85.json` | PENDING_REVIEW |
| A10 | `DARK_10_RoleSelect_Saleh_202300540` | `85:99` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-99) | published | unchanged | IDENTICAL | canonical | `A10-role-select-dark-85-99.png` | `DARK-10-RoleSelect-Saleh-202300540__85-99.json` | PENDING_REVIEW |
| B01 | `DARK_11_ProfileSetup_Academic_Saleh_202300540` | `85:123` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-123) | published | unchanged | IDENTICAL | canonical | `B01-profile-setup-academic-dark-85-123.png` | `DARK-11-ProfileSetup-Academic-Saleh-202300540__85-123.json` | PENDING_REVIEW |
| B02 | `DARK_12_ProfileSetup_LearningStyle_Saleh_202300540` | `85:157` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-157) | published | unchanged | IDENTICAL | canonical | `B02-profile-setup-learning-style-dark-85-157.png` | `DARK-12-ProfileSetup-LearningStyle-Saleh-202300540__85-157.json` | PENDING_REVIEW |
| B03 | `DARK_13_ProfileSetup_StudyGoals_Saleh_202300540` | `85:185` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-185) | published | unchanged | IDENTICAL | canonical | `B03-profile-setup-study-goals-dark-85-185.png` | `DARK-13-ProfileSetup-StudyGoals-Saleh-202300540__85-185.json` | PENDING_REVIEW |
| B04 | `DARK_14_ProfileSetup_Complete_Saleh_202300540` | `85:214` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-214) | published | unchanged | IDENTICAL | canonical | `B04-profile-setup-complete-dark-85-214.png` | `DARK-14-ProfileSetup-Complete-Saleh-202300540__85-214.json` | PENDING_REVIEW |
| B06 | `DARK_16_Profile_View_Saleh_202300540` | `85:285` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-285) | not published | **added** | NEW | canonical | `B06-profile-view-dark-85-285.png` | `DARK-16-Profile-View-Saleh-202300540__85-285.json` | PENDING_REVIEW |
| B07 | `DARK_17_Profile_Edit_Saleh_202300540` | `85:339` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-339) | not published | **added** | NEW | canonical | `B07-profile-edit-dark-85-339.png` | `DARK-17-Profile-Edit-Saleh-202300540__85-339.json` | PENDING_REVIEW |
| M14 | `DARK_141_Logout_Confirm_Saleh_202300540` | `85:2527` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2527) | published | unchanged | IDENTICAL | canonical | `M14-logout-confirm-dark-85-2527.png` | `DARK-141-Logout-Confirm-Saleh-202300540__85-2527.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F01-AUTHENTICATION.md`: +1081/−487. F01 carries the equivalent verified reference manifest in its revision. **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (12).**

| ID | Objective / title | Prior status | Design impact | Acceptance | Blocker | Readiness |
|---|---|---|---|---|---|---|
| `T-F01-01` |  **T-F01-01** Ship the M14 sign-out confirmation (the one confirmed F01 defect). M14 4 Features/Notifications/SettingsView.swift<br>Resource | — | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F01-02` |  **T-F01-02** Rule on D1 (A01 splash dots) and record it. A01 3 docs/handover/F01-AUTHENTICATION.md Ruling recorded in writing.  | — | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F01-03` |  **T-F01-03** Verify the onboarding dots against 84:24 — verify, do not rebuild. A02 · A03 · A04 4 evidence only All four hold, screenshot r | — | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F01-04` |  **T-F01-04** Record the A03 arrangement finding (dark horizontal vs light vertical). A03 3 docs/handover/F01-AUTHENTICATION.md Note added;  | — | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F01-05` |  **T-F01-05** Verify the A06 link flow on device (real inbox round-trip). A06 4 evidence only Pass/fail recorded with screenshots.  | — | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F01-06` |  **T-F01-06** Add a guard test proving sign-up sends no role and no plan. A05 · A07 · A10 3 ios/StudyForge/StudyForgeTests/AuthViewModelTest | — | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F01-07` |  **T-F01-07** Verify session restoration end to end. A01 · A07 3 evidence only No log-in flash; one destination.  | — | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F01-B1` |  **T-F01-B1** Publish and wire the legal links on A05. D3 A05 4 Two working links; Arabic wraps correctly.  | — | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F01-B2` |  **T-F01-B2** Resolve the A04 privacy copy so one policy is stated and it matches the router. D2 A04 4 Two visible claims can no longer cont | — | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F01-B3` |  **T-F01-B3** Ship or defer the M14 offline-copies control. D4 M14 3 No control that pretends to work.  | — | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F01-B4` |  **T-F01-B4** Re-point B04's destination at F07's dashboard when B05 lands. F07 B05 B01 · B02 · B03 · B04 4 Button lands on the real dashboa | — | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F01-B5` |  **T-F01-B5** Approve light-mode sign-off for F01, per screen. D5 A01 · A02 · A03 · A04 · A05 · A06 · A07 · A08 · A09 · A10 · B01 · B02 · B0 | — | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Features/Notifications/SettingsView.swift`, `Features/Home/SignedInHomeView.swift`, `View.swift`, `Features/Onboarding/OnboardingView.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — PARTIALLY READY.**

- Documentation: handover 1171 lines; M06 n/a; 12 task ids.
- Design: 37 refs, 22 new, 37 specs; approval `PENDING_REVIEW` (37 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F02 · Material Upload & Course Library

**A. Overview.** Owner **M4** · tester **M2** · group **C · Library** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* no PR/commit references recorded in the handover.
*Handover:* `docs/handover/F02-LIBRARY.md` (371 lines) · refs **11** · specifications **11**.

**B. Existing work (documented, not re-audited).** 52 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (11).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| C01 | `DARK_24_Courses_List_Saleh_202300540` | `85:394` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-394) | published | unchanged | IDENTICAL | canonical | `C01-courses-list-dark-85-394.png` | `DARK-24-Courses-List-Saleh-202300540__85-394.json` | PENDING_REVIEW |
| C02 | `DARK_25_Course_Detail_Saleh_202300540` | `85:439` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-439) | published | unchanged | IDENTICAL | canonical | `C02-course-detail-dark-85-439.png` | `DARK-25-Course-Detail-Saleh-202300540__85-439.json` | PENDING_REVIEW |
| C03 | `DARK_26_MaterialUpload_SourcePicker_Saleh_202300540` | `85:471` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-471) | published | unchanged | IDENTICAL | canonical | `C03-material-upload-source-picker-dark-85-471.png` | `DARK-26-MaterialUpload-SourcePicker-Saleh-202300540__85-471.json` | PENDING_REVIEW |
| C04 | `DARK_27_MaterialUpload_Compress_Progress_Saleh_202300540` | `85:490` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-490) | published | unchanged | IDENTICAL | canonical | `C04-compress-progress-dark-85-490.png` | `DARK-27-MaterialUpload-Compress-Progress-Saleh-202300540__85-490.json` | PENDING_REVIEW |
| C05 | `DARK_28_MaterialUpload_Processing_OCR_Saleh_202300540` | `85:509` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-509) | published | unchanged | IDENTICAL | canonical | `C05-processing-ocr-dark-85-509.png` | `DARK-28-MaterialUpload-Processing-OCR-Saleh-202300540__85-509.json` | PENDING_REVIEW |
| C06 | `DARK_29_MaterialUpload_Success_Saleh_202300540` | `85:529` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-529) | published | unchanged | IDENTICAL | canonical | `C06-upload-success-dark-85-529.png` | `DARK-29-MaterialUpload-Success-Saleh-202300540__85-529.json` | PENDING_REVIEW |
| C07 | `DARK_30_MaterialUpload_Error_UnsupportedFormat_Saleh_202300540` | `85:549` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-549) | published | unchanged | IDENTICAL | canonical | `C07-unsupported-format-dark-85-549.png` | `DARK-30-MaterialUpload-Error-UnsupportedFormat-Saleh-202300540__85-549.json` | PENDING_REVIEW |
| C08 | `DARK_31_Library_Materials_List_Saleh_202300540` | `85:565` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-565) | published | unchanged | IDENTICAL | canonical | `C08-library-materials-dark-85-565.png` | `DARK-31-Library-Materials-List-Saleh-202300540__85-565.json` | PENDING_REVIEW |
| C09 | `DARK_32_Library_Search_Filter_Saleh_202300540` | `936:1404` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1404) | published | unchanged | IDENTICAL | canonical | `C09-search-filter-dark-936-1404.png` | `DARK-32-Library-Search-Filter-Saleh-202300540__936-1404.json` | PENDING_REVIEW |
| C10 | `DARK_33_Material_Detail_Viewer_Saleh_202300540` | `85:614` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-614) | published | unchanged | IDENTICAL | canonical | `C10-material-detail-viewer-dark-85-614.png` | `DARK-33-Material-Detail-Viewer-Saleh-202300540__85-614.json` | PENDING_REVIEW |
| C11 | `DARK_34_Material_GenerateActionSheet_Saleh_202300540` | `85:637` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-637) | published | unchanged | IDENTICAL | canonical | `C11-generate-action-sheet-dark-85-637.png` | `DARK-34-Material-GenerateActionSheet-Saleh-202300540__85-637.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F02-LIBRARY.md`: +57/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (no stable ids).**

This handover documents work as prose and screen sections **without stable task ids**; none is invented here.
A fresh agent can read the objectives but cannot quote "the next task" — see §6.

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `View.swift`, `Features/Tutor/CourseDetailView.swift`, `ImportMaterialView.swift`, `ImportMaterialViewModel.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — INSUFFICIENT DOCUMENTATION.**

- Documentation: handover 371 lines; M06 present; **no task ids**.
- Design: 11 refs, 0 new, 11 specs; approval `PENDING_REVIEW` (11 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F03 · AI Summary & Notes Generation

**A. Overview.** Owner **M2** · tester **M1** · group **D · Summaries** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* #170, PR #170.
*Handover:* `docs/handover/F03-SUMMARIES.md` (265 lines) · refs **7** · specifications **7**.

**B. Existing work (documented, not re-audited).** 25 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (7).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| D01 | `DARK_35_Summary_Configure_Mohammed_202401702` | `85:658` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-658) | published | unchanged | IDENTICAL | canonical | `D01_summary-configure_dark_85-658.png` | `DARK-35-Summary-Configure-Mohammed-202401702__85-658.json` | PENDING_REVIEW |
| D02 | `DARK_36_Summary_Generating_Mohammed_202401702` | `85:690` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-690) | published | unchanged | IDENTICAL | canonical | `D02_summary-generating_dark_85-690.png` | `DARK-36-Summary-Generating-Mohammed-202401702__85-690.json` | PENDING_REVIEW |
| D03 | `DARK_37_Summary_Result_Mohammed_202401702` | `85:721` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-721) | published | unchanged | IDENTICAL | canonical | `D03_summary-result_dark_85-721.png` | `DARK-37-Summary-Result-Mohammed-202401702__85-721.json` | PENDING_REVIEW |
| D04 | `DARK_38_Summary_Provenance_Citation_Mohammed_202401702` | `85:761` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-761) | published | unchanged | IDENTICAL | canonical | `D04_summary-provenance-citation_dark_85-761.png` | `DARK-38-Summary-Provenance-Citation-Mohammed-202401702__85-761.json` | PENDING_REVIEW |
| D05 | `DARK_39_Summary_Edit_Rename_Mohammed_202401702` | `812:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=812-2) | published | unchanged | IDENTICAL | canonical | `D05_summary-edit-rename_dark_812-2.png` | `DARK-39-Summary-Edit-Rename-Mohammed-202401702__812-2.json` | PENDING_REVIEW |
| D06 | `DARK_40_Summary_SaveToFolder_Mohammed_202401702` | `812:47` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=812-47) | published | unchanged | IDENTICAL | canonical | `D06_summary-save-to-folder_dark_812-47.png` | `DARK-40-Summary-SaveToFolder-Mohammed-202401702__812-47.json` | PENDING_REVIEW |
| D07 | `DARK_41_Summary_Error_QuotaExceeded_Mohammed_202401702` | `85:780` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-780) | published | unchanged | IDENTICAL | canonical | `D07_summary-quota-error_dark_85-780.png` | `DARK-41-Summary-Error-QuotaExceeded-Mohammed-202401702__85-780.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F03-SUMMARIES.md`: +61/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (no stable ids).**

This handover documents work as prose and screen sections **without stable task ids**; none is invented here.
A fresh agent can read the objectives but cannot quote "the next task" — see §6.

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Features/Summaries/SummaryFlowViewModel.swift`, `SummaryConfigureView.swift`, `SummaryGeneratingView.swift`, `SummaryResultView.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — INSUFFICIENT DOCUMENTATION.**

- Documentation: handover 265 lines; M06 present; **no task ids**.
- Design: 7 refs, 0 new, 7 specs; approval `PENDING_REVIEW` (7 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F04 · Flashcards & Spaced Repetition

**A. Overview.** Owner **M5** · tester **M4** · group **E · Flashcards** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* PR #169, #169.
*Handover:* `docs/handover/F04-FLASHCARDS.md` (300 lines) · refs **10** · specifications **10**.

**B. Existing work (documented, not re-audited).** 22 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (10).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| `44b` | `DARK_44b_Flashcards_Review_Generated_Mohammed_202401702` | `812:98` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=812-98) | not published | **added** | NEW | variant | `44b-flashcards-review-generated-dark-812-98.png` | `DARK-44b-Flashcards-Review-Generated-Mohammed-202401702__812-98.json` | PENDING_REVIEW |
| E01 | `DARK_42_Decks_List_Mohammed_202401702` | `85:800` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-800) | published | unchanged | IDENTICAL | canonical | `E01-decks-list-dark-85-800.png` | `DARK-42-Decks-List-Mohammed-202401702__85-800.json` | PENDING_REVIEW |
| E02 | `DARK_43_Flashcards_Generate_Config_Mohammed_202401702` | `85:850` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-850) | published | unchanged | IDENTICAL | canonical | `E02-flashcards-generate-config-dark-85-850.png` | `DARK-43-Flashcards-Generate-Config-Mohammed-202401702__85-850.json` | PENDING_REVIEW |
| E03 | `DARK_44_Flashcards_Generating_Mohammed_202401702` | `85:885` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-885) | published | unchanged | IDENTICAL | canonical | `E03-flashcards-generating-dark-85-885.png` | `DARK-44-Flashcards-Generating-Mohammed-202401702__85-885.json` | PENDING_REVIEW |
| E04 | `DARK_45_Deck_Detail_Mohammed_202401702` | `85:904` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-904) | published | unchanged | IDENTICAL | canonical | `E04-deck-detail-dark-85-904.png` | `DARK-45-Deck-Detail-Mohammed-202401702__85-904.json` | PENDING_REVIEW |
| E05 | `DARK_46_Flashcard_Review_Front_Mohammed_202401702` | `85:946` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-946) | published | unchanged | IDENTICAL | canonical | `E05-flashcard-review-front-dark-85-946.png` | `DARK-46-Flashcard-Review-Front-Mohammed-202401702__85-946.json` | PENDING_REVIEW |
| E06 | `DARK_47_Flashcard_Review_Back_Rate_Mohammed_202401702` | `85:962` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-962) | published | unchanged | IDENTICAL | canonical | `E06-flashcard-review-back-rate-dark-85-962.png` | `DARK-47-Flashcard-Review-Back-Rate-Mohammed-202401702__85-962.json` | PENDING_REVIEW |
| E07 | `DARK_48_Flashcard_Session_Summary_Mohammed_202401702` | `85:988` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-988) | published | unchanged | IDENTICAL | canonical | `E07-flashcard-session-summary-dark-85-988.png` | `DARK-48-Flashcard-Session-Summary-Mohammed-202401702__85-988.json` | PENDING_REVIEW |
| E08 | `DARK_49_Flashcard_Manual_Create_Edit_Mohammed_202401702` | `812:158` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=812-158) | published | unchanged | IDENTICAL | canonical | `E08-flashcard-manual-create-edit-dark-812-158.png` | `DARK-49-Flashcard-Manual-Create-Edit-Mohammed-202401702__812-158.json` | PENDING_REVIEW |
| E09 | `DARK_50_Flashcards_Offline_EmptyState_Mohammed_202401702` | `812:206` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=812-206) | published | unchanged | IDENTICAL | canonical | `E09-flashcards-offline-empty-state-dark-812-206.png` | `DARK-50-Flashcards-Offline-EmptyState-Mohammed-202401702__812-206.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F04-FLASHCARDS.md`: +69/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (12).**

| ID | Objective / title | Prior status | Design impact | Acceptance | Blocker | Readiness |
|---|---|---|---|---|---|---|
| `T-F04-01` |  T-F04-01 impl E01–E07 ready diff this tree against PR #169 and classify each file as reuse / adapt / replace —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F04-02` |  T-F04-02 impl E08 **blocked** port `FlashcardEditorSheet` + `FlashcardEdit`, including the `Back`-label ambiguity in §3.4 F04-D1  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F04-03` |  T-F04-03 impl E02/E03 **blocked** generation config + streaming state; move the overflowing config echo F04-D3  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F04-04` |  T-F04-04 impl E05/E06 ready reveal gate before rating; ≥ 44 pt targets on the four ratings —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F04-05` |  T-F04-05 impl E06 **blocked** next-interval labels read from the shared scheduler **F17-D1**  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F04-06` |  T-F04-06 impl E04 ready due/new/learning/mastered counters from card state —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F04-07` |  T-F04-07 impl E07 ready session summary from the review log —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F04-08` |  T-F04-08 impl E09 ready offline + empty copy (no sync claim) —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F04-09` |  T-F04-09 impl E08 **blocked** image attach (`FlashcardImagePreparer`) F04-D1  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F04-10` |  T-F04-10 impl E07 **blocked** review persistence (`FlashcardReviewLog`) F04-D1  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F04-11` |  T-F04-11 impl all **blocked** Arabic copy into `L10n` — **not** a second catalogue F04-D1  | **blocked** | — | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F04-12` |  T-F04-12 **verify** E01–E09 ready reachability trace from the signed-in home, then the §12 pass/fail matrix on device —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Features/Flashcards`, `Core/Flashcards`, `Core/Scheduling`, `Features/Flashcards/Services/`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — PARTIALLY READY.**

- Documentation: handover 300 lines; M06 present; 12 task ids.
- Design: 10 refs, 1 new, 10 specs; approval `PENDING_REVIEW` (10 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F05 · Quiz Generation & Analytics

**A. Overview.** Owner **M2** · tester **M1** · group **F · Quizzes** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* #168, #169, #170, PR #168.
*Handover:* `docs/handover/F05-QUIZZES.md` (272 lines) · refs **10** · specifications **10**.

**B. Existing work (documented, not re-audited).** 36 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (10).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| E01 | `DARK_51_Quizzes_List_Mohammed_202401702` | `85:1744` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1744) | published | unchanged | IDENTICAL | canonical | `E01_quizzes-list_dark_85-1744.png` | `DARK-51-Quizzes-List-Mohammed-202401702__85-1744.json` | PENDING_REVIEW |
| E02 | `DARK_52_Quiz_Generate_Config_Mohammed_202401702` | `85:1787` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1787) | published | unchanged | IDENTICAL | canonical | `E02_quiz-generate-config_dark_85-1787.png` | `DARK-52-Quiz-Generate-Config-Mohammed-202401702__85-1787.json` | PENDING_REVIEW |
| E03 | `DARK_53_Quiz_Generating_Mohammed_202401702` | `85:1822` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1822) | published | unchanged | IDENTICAL | canonical | `E03_quiz-generating_dark_85-1822.png` | `DARK-53-Quiz-Generating-Mohammed-202401702__85-1822.json` | PENDING_REVIEW |
| E04 | `DARK_54_Quiz_Take_MCQ_Mohammed_202401702` | `85:1848` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1848) | published | unchanged | IDENTICAL | canonical | `E04_quiz-take-mcq_dark_85-1848.png` | `DARK-54-Quiz-Take-MCQ-Mohammed-202401702__85-1848.json` | PENDING_REVIEW |
| E05 | `DARK_55_Quiz_Feedback_Correct_Mohammed_202401702` | `85:1406` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1406) | published | unchanged | IDENTICAL | canonical | `E05_quiz-feedback-correct_dark_85-1406.png` | `DARK-55-Quiz-Feedback-Correct-Mohammed-202401702__85-1406.json` | PENDING_REVIEW |
| E06 | `DARK_56_Quiz_Feedback_Incorrect_Mohammed_202401702` | `85:1435` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1435) | published | unchanged | IDENTICAL | canonical | `E06_quiz-feedback-incorrect_dark_85-1435.png` | `DARK-56-Quiz-Feedback-Incorrect-Mohammed-202401702__85-1435.json` | PENDING_REVIEW |
| E07 | `DARK_57_Quiz_Submit_Confirm_Mohammed_202401702` | `85:1730` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1730) | published | unchanged | IDENTICAL | canonical | `E07_quiz-submit-confirm_dark_85-1730.png` | `DARK-57-Quiz-Submit-Confirm-Mohammed-202401702__85-1730.json` | PENDING_REVIEW |
| E08 | `DARK_58_Quiz_Results_Scorecard_Mohammed_202401702` | `85:1879` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1879) | published | unchanged | IDENTICAL | canonical | `E08_quiz-scorecard_dark_85-1879.png` | `DARK-58-Quiz-Results-Scorecard-Mohammed-202401702__85-1879.json` | PENDING_REVIEW |
| E08b | `DARK_58b_Quiz_All_Attempts_Mohammed_202401702` | `815:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=815-2) | published | unchanged | IDENTICAL | variant | `E08b_quiz-all-attempts_dark_815-2.png` | `DARK-58b-Quiz-All-Attempts-Mohammed-202401702__815-2.json` | PENDING_REVIEW |
| E09 | `DARK_59_Quiz_Review_Answers_Explanations_Mohammed_202401702` | `85:1915` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1915) | published | unchanged | IDENTICAL | canonical | `E09_quiz-review-answers_dark_85-1915.png` | `DARK-59-Quiz-Review-Answers-Explanations-Mohammed-202401702__85-1915.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F05-QUIZZES.md`: +61/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (no stable ids).**

This handover documents work as prose and screen sections **without stable task ids**; none is invented here.
A fresh agent can read the objectives but cannot quote "the next task" — see §6.

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `QuizGenerateView.swift`, `QuizBuilderScreen.swift`, `QuizGenerateViewModel.swift`, `QuizSessionView.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — INSUFFICIENT DOCUMENTATION.**

- Documentation: handover 272 lines; M06 present; **no task ids**.
- Design: 10 refs, 0 new, 10 specs; approval `PENDING_REVIEW` (10 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F06 · Study Plan & Adaptive Re-planning

**A. Overview.** Owner **M3** · tester **M5** · group **G · Study plan** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* PR #154, PR #153, #130, #151, #152, #153.
*Handover:* `docs/handover/F06-STUDY-PLANNER.md` (677 lines) · refs **34** · specifications **34**.

**B. Existing work (documented, not re-audited).** 63 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (34).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| `65e` | `DARK_65e_StudyPlan_Day_Thu_Tasbeeh_202305409` | `843:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=843-2) | not published | **added** | NEW | variant | `65e-study-plan-day-thu-dark-843-2.png` | `DARK-65e-StudyPlan-Day-Thu-Tasbeeh-202305409__843-2.json` | PENDING_REVIEW |
| `65e` | `DARK_65e_StudyPlan_Day_Fri_Tasbeeh_202305409` | `843:24` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=843-24) | not published | **added** | NEW | variant | `65e-study-plan-day-fri-dark-843-24.png` | `DARK-65e-StudyPlan-Day-Fri-Tasbeeh-202305409__843-24.json` | PENDING_REVIEW |
| `65e` | `DARK_65e_StudyPlan_Day_Sat_Tasbeeh_202305409` | `843:42` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=843-42) | not published | **added** | NEW | variant | `65e-study-plan-day-sat-dark-843-42.png` | `DARK-65e-StudyPlan-Day-Sat-Tasbeeh-202305409__843-42.json` | PENDING_REVIEW |
| `65e` | `DARK_65e_StudyPlan_Day_Sun_Tasbeeh_202305409` | `843:60` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=843-60) | not published | **added** | NEW | variant | `65e-study-plan-day-sun-dark-843-60.png` | `DARK-65e-StudyPlan-Day-Sun-Tasbeeh-202305409__843-60.json` | PENDING_REVIEW |
| `65f` | `DARK_65f_StudyPlan_Calendar_AddedP1_18-00_Tasbeeh_202305409` | `889:263` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-263) | not published | **added** | NEW | variant | `65f-study-plan-calendar-added-p1-18-00-dark-889-263.png` | `DARK-65f-StudyPlan-Calendar-AddedP1-18-00-Tasbeeh-202305409__889-263.json` | PENDING_REVIEW |
| `65g` | `DARK_65g_StudyPlan_Calendar_AddedP1_20-00_Tasbeeh_202305409` | `889:312` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-312) | not published | **added** | NEW | variant | `65g-study-plan-calendar-added-p1-20-00-dark-889-312.png` | `DARK-65g-StudyPlan-Calendar-AddedP1-20-00-Tasbeeh-202305409__889-312.json` | PENDING_REVIEW |
| `68c` | `DARK_68c_StudyPlan_Session_Detail_Accepted_Tasbeeh_202305409` | `728:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=728-2) | not published | **added** | NEW | variant | `68c-study-plan-session-detail-accepted-dark-728-2.png` | `DARK-68c-StudyPlan-Session-Detail-Accepted-Tasbeeh-202305409__728-2.json` | PENDING_REVIEW |
| `68d` | `DARK_68d_StudyPlan_Session_Detail_Saved_Tasbeeh_202305409` | `778:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=778-2) | not published | **added** | NEW | variant | `68d-study-plan-session-detail-saved-dark-778-2.png` | `DARK-68d-StudyPlan-Session-Detail-Saved-Tasbeeh-202305409__778-2.json` | PENDING_REVIEW |
| `68e` | `DARK_68e_StudyPlan_Session_Detail_AddedP1_18-00_Tasbeeh_202305409` | `889:361` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-361) | not published | **added** | NEW | variant | `68e-study-plan-session-detail-added-p1-18-00-dark-889-361.png` | `DARK-68e-StudyPlan-Session-Detail-AddedP1-18-00-Tasbeeh-202305409__889-361.json` | PENDING_REVIEW |
| `68f` | `DARK_68f_StudyPlan_Session_Detail_AddedP1_20-00_Tasbeeh_202305409` | `889:381` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-381) | not published | **added** | NEW | variant | `68f-study-plan-session-detail-added-p1-20-00-dark-889-381.png` | `DARK-68f-StudyPlan-Session-Detail-AddedP1-20-00-Tasbeeh-202305409__889-381.json` | PENDING_REVIEW |
| `70b` | `DARK_70b_StudyPlan_AddSession_Suggestion_Tasbeeh_202305409` | `792:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=792-2) | not published | **added** | NEW | variant | `70b-study-plan-add-session-suggestion-dark-792-2.png` | `DARK-70b-StudyPlan-AddSession-Suggestion-Tasbeeh-202305409__792-2.json` | PENDING_REVIEW |
| `70s` | `DARK_70s_StudyPlan_AddSessionP1_19-00_Tasbeeh_202305409` | `889:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-2) | not published | **added** | NEW | variant | `70s-study-plan-add-session-p1-19-00-dark-889-2.png` | `DARK-70s-StudyPlan-AddSessionP1-19-00-Tasbeeh-202305409__889-2.json` | PENDING_REVIEW |
| `70t` | `DARK_70t_StudyPlan_AddSessionP1_18-00_Tasbeeh_202305409` | `889:41` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-41) | not published | **added** | NEW | variant | `70t-study-plan-add-session-p1-18-00-dark-889-41.png` | `DARK-70t-StudyPlan-AddSessionP1-18-00-Tasbeeh-202305409__889-41.json` | PENDING_REVIEW |
| `70u` | `DARK_70u_StudyPlan_AddSessionP1_18-30_Tasbeeh_202305409` | `889:80` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-80) | not published | **added** | NEW | variant | `70u-study-plan-add-session-p1-18-30-dark-889-80.png` | `DARK-70u-StudyPlan-AddSessionP1-18-30-Tasbeeh-202305409__889-80.json` | PENDING_REVIEW |
| `70v` | `DARK_70v_StudyPlan_AddSessionP1_20-00_Tasbeeh_202305409` | `889:119` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-119) | not published | **added** | NEW | variant | `70v-study-plan-add-session-p1-20-00-dark-889-119.png` | `DARK-70v-StudyPlan-AddSessionP1-20-00-Tasbeeh-202305409__889-119.json` | PENDING_REVIEW |
| `70w` | `DARK_70w_StudyPlan_PickStartTimeP1_Tasbeeh_202305409` | `889:158` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-158) | not published | **added** | NEW | variant | `70w-study-plan-pick-start-time-p1-dark-889-158.png` | `DARK-70w-StudyPlan-PickStartTimeP1-Tasbeeh-202305409__889-158.json` | PENDING_REVIEW |
| `70x` | `DARK_70x_StudyPlan_AvailableP1_18-00_Tasbeeh_202305409` | `889:179` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-179) | not published | **added** | NEW | variant | `70x-study-plan-available-p1-18-00-dark-889-179.png` | `DARK-70x-StudyPlan-AvailableP1-18-00-Tasbeeh-202305409__889-179.json` | PENDING_REVIEW |
| `70y` | `DARK_70y_StudyPlan_AvailableP1_20-00_Tasbeeh_202305409` | `889:200` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-200) | not published | **added** | NEW | variant | `70y-study-plan-available-p1-20-00-dark-889-200.png` | `DARK-70y-StudyPlan-AvailableP1-20-00-Tasbeeh-202305409__889-200.json` | PENDING_REVIEW |
| `70z` | `DARK_70z_StudyPlan_ConflictP1_Tasbeeh_202305409` | `889:221` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-221) | not published | **added** | NEW | variant | `70z-study-plan-conflict-p1-dark-889-221.png` | `DARK-70z-StudyPlan-ConflictP1-Tasbeeh-202305409__889-221.json` | PENDING_REVIEW |
| `71a` | `DARK_71a_StudyPlan_SuggestedP1_Tasbeeh_202305409` | `889:242` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=889-242) | not published | **added** | NEW | variant | `71a-study-plan-suggested-p1-dark-889-242.png` | `DARK-71a-StudyPlan-SuggestedP1-Tasbeeh-202305409__889-242.json` | PENDING_REVIEW |
| G01 | `DARK_60_StudyPlan_Wizard_Subjects_Tasbeeh_202305409` | `85:1984` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1984) | published | unchanged | IDENTICAL | canonical | `G01-subjects-wizard-dark-85-1984.png` | `DARK-60-StudyPlan-Wizard-Subjects-Tasbeeh-202305409__85-1984.json` | APPROVED_REFERENCE |
| G02 | `DARK_61_StudyPlan_Wizard_Availability_Tasbeeh_202305409` | `85:2015` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2015) | published | unchanged | IDENTICAL | canonical | `G02-availability-wizard-dark-85-2015.png` | `DARK-61-StudyPlan-Wizard-Availability-Tasbeeh-202305409__85-2015.json` | APPROVED_REFERENCE |
| G03 | `DARK_62_StudyPlan_Wizard_Deadlines_Tasbeeh_202305409` | `85:2091` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2091) | published | unchanged | IDENTICAL | canonical | `G03-deadlines-wizard-dark-85-2091.png` | `DARK-62-StudyPlan-Wizard-Deadlines-Tasbeeh-202305409__85-2091.json` | APPROVED_REFERENCE |
| G04 | `DARK_63_StudyPlan_Wizard_Intensity_Tasbeeh_202305409` | `85:2124` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2124) | published | unchanged | IDENTICAL | canonical | `G04-intensity-wizard-dark-85-2124.png` | `DARK-63-StudyPlan-Wizard-Intensity-Tasbeeh-202305409__85-2124.json` | APPROVED_REFERENCE |
| G05 | `DARK_64_StudyPlan_Generating_Tasbeeh_202305409` | `85:2153` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2153) | published | unchanged | IDENTICAL | canonical | `G05-generating-dark-85-2153.png` | `DARK-64-StudyPlan-Generating-Tasbeeh-202305409__85-2153.json` | APPROVED_REFERENCE |
| G06 | `DARK_65_StudyPlan_Calendar_Week_Tasbeeh_202305409` | `85:2175` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2175) | published | unchanged | IDENTICAL | canonical | `G06-calendar-week-dark-85-2175.png` | `DARK-65-StudyPlan-Calendar-Week-Tasbeeh-202305409__85-2175.json` | APPROVED_REFERENCE |
| G07 | `DARK_65d_StudyPlan_Calendar_Month_Tasbeeh_202305409` | `841:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=841-2) | published | unchanged | IDENTICAL | canonical | `G07-calendar-month-dark-841-2.png` | `DARK-65d-StudyPlan-Calendar-Month-Tasbeeh-202305409__841-2.json` | APPROVED_REFERENCE |
| G08 | `DARK_68_StudyPlan_Session_Detail_Tasbeeh_202305409` | `85:2217` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2217) | published | unchanged | IDENTICAL | canonical | `G08-session-detail-dark-85-2217.png` | `DARK-68-StudyPlan-Session-Detail-Tasbeeh-202305409__85-2217.json` | APPROVED_REFERENCE |
| G09 | `DARK_68b_StudyPlan_MissedSession_Reschedule_Tasbeeh_202305409` | `703:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=703-2) | published | unchanged | IDENTICAL | canonical | `G09-missed-session-reschedule-dark-703-2.png` | `DARK-68b-StudyPlan-MissedSession-Reschedule-Tasbeeh-202305409__703-2.json` | APPROVED_REFERENCE |
| S01 | `DARK_66_StudyPlan_FocusSession_Tasbeeh_202305409` | `731:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=731-2) | published | unchanged | IDENTICAL | canonical | `S01-focus-session-dark-731-2.png` | `DARK-66-StudyPlan-FocusSession-Tasbeeh-202305409__731-2.json` | APPROVED_REFERENCE |
| S02 | `DARK_67_StudyPlan_FocusSummary_Tasbeeh_202305409` | `733:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=733-2) | published | unchanged | IDENTICAL | canonical | `S02-focus-summary-dark-733-2.png` | `DARK-67-StudyPlan-FocusSummary-Tasbeeh-202305409__733-2.json` | APPROVED_REFERENCE |
| S03 | `DARK_65b_StudyPlan_Calendar_Accepted_Tasbeeh_202305409` | `712:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=712-2) | published | unchanged | IDENTICAL | canonical | `S03-calendar-accepted-dark-712-2.png` | `DARK-65b-StudyPlan-Calendar-Accepted-Tasbeeh-202305409__712-2.json` | APPROVED_REFERENCE |
| S04 | `DARK_65c_StudyPlan_Calendar_SessionAdded_Tasbeeh_202305409` | `772:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=772-2) | published | unchanged | IDENTICAL | canonical | `S04-calendar-session-added-dark-772-2.png` | `DARK-65c-StudyPlan-Calendar-SessionAdded-Tasbeeh-202305409__772-2.json` | APPROVED_REFERENCE |
| S05 | `DARK_70_StudyPlan_AddSession_Tasbeeh_202305409` | `748:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=748-2) | published | unchanged | IDENTICAL | canonical | `S05-add-session-dark-748-2.png` | `DARK-70-StudyPlan-AddSession-Tasbeeh-202305409__748-2.json` | APPROVED_REFERENCE |

**D. Documentation changes.** `docs/handover/F06-STUDY-PLANNER.md`: +96/−1. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (6).**

| ID | Objective / title | Prior status | Design impact | Acceptance | Blocker | Readiness |
|---|---|---|---|---|---|---|
| `F06-N1` | Re-planning preserves session history | **IMPLEMENTED — VERIFICATION REQUIRED** | — | yes | — | **READY TO IMPLEMENT** |
| `F06-N2` | Study-session reminders | **IMPLEMENTED — VERIFICATION REQUIRED** | — | yes | — | **READY TO IMPLEMENT** |
| `F06-N3` | Reminder-sync hardening | **PUBLISHED — NOT INTEGRATED  | — | yes | — | **READY TO IMPLEMENT** |
| `F06-N4` | Reconcile reminders on permission, preference and scene-phase change | **BLOCKED — DEPENDENCY (M1)** | — | yes | **BLOCKED — DEPENDENCY (M1)** | **BLOCKED BY DECISION** |
| `F06-N5` | Study-plan month view (G07) | **READY — UI ONLY** | 0 new · 0 changed | yes | **READY — UI ONLY** | **BLOCKED BY DECISION** |
| `F06-N6` | F06 → F07 session and progress feed | **IMPLEMENTED — VERIFICATION REQUIRED** | — | yes | — | **READY TO IMPLEMENT** |

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `StudyPlan.swift`, `StudyPlanner.swift`, `StudyPlanStore.swift`, `FileStudyPlanStore.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — PARTIALLY READY.**

- Documentation: handover 677 lines; M06 present; 6 task ids.
- Design: 34 refs, 20 new, 34 specs; approval `PENDING_REVIEW` (20 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F07 · Progress Tracking

**A. Overview.** Owner **M3** · tester **M5** · group **G · Progress** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* #133, PR #133.
*Handover:* `docs/handover/F07-PROGRESS.md` (304 lines) · refs **7** · specifications **7**.

**B. Existing work (documented, not re-audited).** 34 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (7).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| B05 | `DARK_15_Home_Dashboard_Student_Saleh_202300540` | `85:236` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-236) | not published | **added** | NEW | canonical | `B05-home-dashboard-student-dark-85-236.png` | `DARK-15-Home-Dashboard-Student-Saleh-202300540__85-236.json` | PENDING_REVIEW |
| G10 | `DARK_69_Progress_Dashboard_Tasbeeh_202305409` | `85:2237` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2237) | published | unchanged | IDENTICAL | canonical | `G10-progress-dashboard-dark-85-2237.png` | `DARK-69-Progress-Dashboard-Tasbeeh-202305409__85-2237.json` | APPROVED_REFERENCE |
| G10a | `DARK_69a_Progress_SubjectDetails_Tasbeeh_202305409` | `1142:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1142-2) | published | unchanged | IDENTICAL | variant | `G10a-subject-details-dark-1142-2.png` | `DARK-69a-Progress-SubjectDetails-Tasbeeh-202305409__1142-2.json` | APPROVED_REFERENCE |
| G11 | `DARK_70_Progress_WeaknessRadar_Tasbeeh_202305409` | `85:2291` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2291) | published | unchanged | IDENTICAL | canonical | `G11-weakness-radar-dark-85-2291.png` | `DARK-70-Progress-WeaknessRadar-Tasbeeh-202305409__85-2291.json` | APPROVED_REFERENCE |
| G12 | `DARK_71_Progress_Achievements_Tasbeeh_202305409` | `1152:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1152-2) | published | unchanged | IDENTICAL | canonical | `G12-achievements-dark-1152-2.png` | `DARK-71-Progress-Achievements-Tasbeeh-202305409__1152-2.json` | APPROVED_REFERENCE |
| G13 | `DARK_72_Progress_ExportReport_Tasbeeh_202305409` | `1159:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1159-2) | published | unchanged | IDENTICAL | canonical | `G13-export-report-dark-1159-2.png` | `DARK-72-Progress-ExportReport-Tasbeeh-202305409__1159-2.json` | APPROVED_REFERENCE |
| G13s | `DARK_72a_Progress_ExportReport_PrototypeOnly_Tasbeeh_202305409` | `1159:96` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1159-96) | published | unchanged | IDENTICAL | supplementary | `G13s-export-report-prototype-only-dark-1159-96.png` | `DARK-72a-Progress-ExportReport-PrototypeOnly-Tasbeeh-202305409__1159-96.json` | APPROVED_REFERENCE |

**D. Documentation changes.** `docs/handover/F07-PROGRESS.md`: +67/−1. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (7).**

| ID | Objective / title | Prior status | Design impact | Acceptance | Blocker | Readiness |
|---|---|---|---|---|---|---|
| `F07-N1` | B05 student home | **IMPLEMENTED — VERIFICATION REQUIRED** | 1 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `F07-N2` | Progress dashboard (G10) | **IMPLEMENTED — VERIFICATION REQUIRED** | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `F07-N3` | Subject Details (G10a) | **PARTIAL — UI READY / FUNCTION BLOCKED** | 0 new · 0 changed | yes | **PARTIAL — UI READY / FUNCTION BLOCKED** | **BLOCKED BY DECISION** |
| `F07-N4` | Weakness Radar / Topic Mastery (G11) | **PARTIAL — UI READY / FUNCTION BLOCKED** | 0 new · 0 changed | yes | **PARTIAL — UI READY / FUNCTION BLOCKED** | **BLOCKED BY DECISION** |
| `F07-N5` | Achievements (G12) | **PARTIAL — UI READY / FUNCTION BLOCKED** | 0 new · 0 changed | yes | **PARTIAL — UI READY / FUNCTION BLOCKED** | **BLOCKED BY DECISION** |
| `F07-N6` | Export Report (G13) | **BLOCKED — DECISION** | 0 new · 0 changed | yes | **BLOCKED — DECISION** | **BLOCKED BY DECISION** |
| `F07-N7` | Aggregation and streak authority | **BLOCKED — DECISION** | — | yes | **BLOCKED — DECISION** | **BLOCKED BY DECISION** |

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Features/Home/SignedInHomeView.swift`, `Core/Tutor/CohortSnapshot.swift`, `ProgressCalculator.swift`, `ProgressSnapshot.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — PARTIALLY READY.**

- Documentation: handover 304 lines; M06 present; 7 task ids.
- Design: 7 refs, 1 new, 7 specs; approval `PENDING_REVIEW` (1 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F08 · Shared Study Folders

**A. Overview.** Owner **M4** · tester **M1** · group **I · Folders** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* no PR/commit references recorded in the handover.
*Handover:* `docs/handover/F08-FOLDERS.md` (240 lines) · refs **8** · specifications **8**.

**B. Existing work (documented, not re-audited).** 32 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (8).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| I01 | `DARK_81_Folder_Shared_List_Shahad_202305767` | `85:1112` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1112) | published | unchanged | IDENTICAL | canonical | `I01-folder-list-dark-85-1112.png` | `DARK-81-Folder-Shared-List-Shahad-202305767__85-1112.json` | PENDING_REVIEW |
| I02 | `DARK_82_Folder_Detail_Shahad_202305767` | `85:1159` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1159) | published | unchanged | IDENTICAL | canonical | `I02-folder-detail-dark-85-1159.png` | `DARK-82-Folder-Detail-Shahad-202305767__85-1159.json` | PENDING_REVIEW |
| I03 | `DARK_83_Folder_Create_Edit_Shahad_202305767` | `85:1203` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1203) | published | unchanged | IDENTICAL | canonical | `I03-folder-create-edit-dark-85-1203.png` | `DARK-83-Folder-Create-Edit-Shahad-202305767__85-1203.json` | PENDING_REVIEW |
| I04 | `DARK_84_Folder_Invite_Members_Shahad_202305767` | `85:1232` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1232) | published | unchanged | IDENTICAL | canonical | `I04-folder-invite-members-dark-85-1232.png` | `DARK-84-Folder-Invite-Members-Shahad-202305767__85-1232.json` | PENDING_REVIEW |
| I05 | `DARK_85_Folder_InviteCode_Share_Shahad_202305767` | `85:1262` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1262) | published | unchanged | IDENTICAL | canonical | `I05-folder-invite-code-dark-85-1262.png` | `DARK-85-Folder-InviteCode-Share-Shahad-202305767__85-1262.json` | PENDING_REVIEW |
| I06 | `DARK_86_Folder_MemberPermissions_Shahad_202305767` | `85:1285` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1285) | published | unchanged | IDENTICAL | canonical | `I06-folder-permissions-dark-85-1285.png` | `DARK-86-Folder-MemberPermissions-Shahad-202305767__85-1285.json` | PENDING_REVIEW |
| I07 | `DARK_87_Folder_EmptyState_Shahad_202305767` | `936:1456` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1456) | published | unchanged | IDENTICAL | canonical | `I07-folder-empty-state-dark-936-1456.png` | `DARK-87-Folder-EmptyState-Shahad-202305767__936-1456.json` | PENDING_REVIEW |
| I07b | `DARK_87b_Folder_JoinByCode_Shahad_202305767` | `1106:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1106-2) | published | unchanged | IDENTICAL | variant | `I07b-folder-join-by-code-dark-1106-2.png` | `DARK-87b-Folder-JoinByCode-Shahad-202305767__1106-2.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F08-FOLDERS.md`: +62/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (no stable ids).**

This handover documents work as prose and screen sections **without stable task ids**; none is invented here.
A fresh agent can read the objectives but cannot quote "the next task" — see §6.

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `View.swift`, `Features/Folders/FolderListView.swift`, `FolderDetailView.swift`, `Core/Folders/FolderStore.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — INSUFFICIENT DOCUMENTATION.**

- Documentation: handover 240 lines; M06 present; **no task ids**.
- Design: 8 refs, 0 new, 8 specs; approval `PENDING_REVIEW` (8 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F09 · Group Revision Spaces

**A. Overview.** Owner **M4** · tester **M1** · group **I · Groups** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* no PR/commit references recorded in the handover.
*Handover:* `docs/handover/F09-GROUPS.md` (264 lines) · refs **10** · specifications **10**.

**B. Existing work (documented, not re-audited).** 29 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (10).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| I08 | `DARK_88_GroupSpace_List_Shahad_202305767` | `85:1468` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1468) | published | unchanged | IDENTICAL | canonical | `I08-group-list-dark-85-1468.png` | `DARK-88-GroupSpace-List-Shahad-202305767__85-1468.json` | PENDING_REVIEW |
| I09 | `DARK_89_GroupSpace_JoinByCode_Shahad_202305767` | `85:1515` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1515) | published | unchanged | IDENTICAL | canonical | `I09-join-by-code-dark-85-1515.png` | `DARK-89-GroupSpace-JoinByCode-Shahad-202305767__85-1515.json` | PENDING_REVIEW |
| I10 | `DARK_90_GroupSpace_Detail_Board_Shahad_202305767` | `85:1545` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1545) | published | unchanged | IDENTICAL | canonical | `I10-group-board-dark-85-1545.png` | `DARK-90-GroupSpace-Detail-Board-Shahad-202305767__85-1545.json` | PENDING_REVIEW |
| I10 | `DARK_90c_GroupSpace_Board_ChemLab_Shahad_202305767` | `1692:135` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1692-135) | published | unchanged | IDENTICAL | canonical | `I10-group-space-board-empty-dark-1692-135.png` | `DARK-90c-GroupSpace-Board-ChemLab-Shahad-202305767__1692-135.json` | PENDING_REVIEW |
| I10 | `DARK_90d_GroupSpace_Board_Maths_Shahad_202305767` | `1692:236` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1692-236) | published | unchanged | IDENTICAL | canonical | `I10-group-space-board-maths-dark-1692-236.png` | `DARK-90d-GroupSpace-Board-Maths-Shahad-202305767__1692-236.json` | PENDING_REVIEW |
| I10b | `DARK_90b_GroupSpace_Members_Shahad_202305767` | `1666:207` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1666-207) | published | unchanged | IDENTICAL | variant | `I10b-group-members-dark-1666-207.png` | `DARK-90b-GroupSpace-Members-Shahad-202305767__1666-207.json` | PENDING_REVIEW |
| I11 | `DARK_91_GroupSpace_Chat_Shahad_202305767` | `85:1589` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1589) | published | unchanged | IDENTICAL | canonical | `I11-group-chat-dark-85-1589.png` | `DARK-91-GroupSpace-Chat-Shahad-202305767__85-1589.json` | PENDING_REVIEW |
| I12 | `DARK_92_GroupSpace_SharedQuiz_Lobby_Shahad_202305767` | `85:1633` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1633) | published | unchanged | IDENTICAL | canonical | `I12-quiz-lobby-dark-85-1633.png` | `DARK-92-GroupSpace-SharedQuiz-Lobby-Shahad-202305767__85-1633.json` | PENDING_REVIEW |
| I13 | `DARK_93_GroupSpace_SharedQuiz_Live_Shahad_202305767` | `85:1663` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1663) | published | unchanged | IDENTICAL | canonical | `I13-live-quiz-dark-85-1663.png` | `DARK-93-GroupSpace-SharedQuiz-Live-Shahad-202305767__85-1663.json` | PENDING_REVIEW |
| I14 | `DARK_94_GroupSpace_Quiz_Results_Leaderboard_Shahad_202305767` | `85:1694` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1694) | published | unchanged | IDENTICAL | canonical | `I14-leaderboard-dark-85-1694.png` | `DARK-94-GroupSpace-Quiz-Results-Leaderboard-Shahad-202305767__85-1694.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F09-GROUPS.md`: +64/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (no stable ids).**

This handover documents work as prose and screen sections **without stable task ids**; none is invented here.
A fresh agent can read the objectives but cannot quote "the next task" — see §6.

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `View.swift`, `GroupListView.swift`, `LiveQuizView.swift`, `GroupDetailView.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — INSUFFICIENT DOCUMENTATION.**

- Documentation: handover 264 lines; M06 present; **no task ids**.
- Design: 10 refs, 0 new, 10 specs; approval `PENDING_REVIEW` (10 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F10 · Resource Bookmarking

**A. Overview.** Owner **M4** · tester **M2** · group **I · Bookmarks** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* no PR/commit references recorded in the handover.
*Handover:* `docs/handover/F10-BOOKMARKS.md` (205 lines) · refs **9** · specifications **9**.

**B. Existing work (documented, not re-audited).** 21 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (9).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| I15 | `DARK_95_Bookmarks_Collections_Shahad_202305767` | `85:1321` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1321) | published | unchanged | IDENTICAL | canonical | `I15-bookmarks-collections-dark-85-1321.png` | `DARK-95-Bookmarks-Collections-Shahad-202305767__85-1321.json` | PENDING_REVIEW |
| I15 | `DARK_95c_Bookmark_CreateCollection_Shahad_202305767` | `1863:458` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1863-458) | published | unchanged | IDENTICAL | canonical | `I15-bookmark-create-collection-dark-1863-458.png` | `DARK-95c-Bookmark-CreateCollection-Shahad-202305767__1863-458.json` | PENDING_REVIEW |
| I16 | `DARK_96_Bookmark_Collection_Detail_Shahad_202305767` | `85:1350` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1350) | published | unchanged | IDENTICAL | canonical | `I16-collection-detail-dark-85-1350.png` | `DARK-96-Bookmark-Collection-Detail-Shahad-202305767__85-1350.json` | PENDING_REVIEW |
| I16 | `DARK_95b_Bookmark_Collection_Formulas_Shahad_202305767` | `1863:391` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1863-391) | published | unchanged | IDENTICAL | canonical | `I16-bookmark-collection-dark-1863-391.png` | `DARK-95b-Bookmark-Collection-Formulas-Shahad-202305767__1863-391.json` | PENDING_REVIEW |
| I16 | `DARK_96b_Bookmark_NotesViewer_Shahad_202305767` | `1863:526` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1863-526) | published | unchanged | IDENTICAL | canonical | `I16-bookmark-notes-viewer-dark-1863-526.png` | `DARK-96b-Bookmark-NotesViewer-Shahad-202305767__1863-526.json` | PENDING_REVIEW |
| I16 | `DARK_95d_Bookmark_Collection_MustRevisit_Shahad_202305767` | `1874:385` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1874-385) | published | unchanged | IDENTICAL | canonical | `I16-bookmark-must-revisit-dark-1874-385.png` | `DARK-95d-Bookmark-Collection-MustRevisit-Shahad-202305767__1874-385.json` | PENDING_REVIEW |
| I17 | `DARK_97_Bookmark_Save_Sheet_Shahad_202305767` | `85:1382` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1382) | published | unchanged | IDENTICAL | canonical | `I17-bookmark-save-sheet-dark-85-1382.png` | `DARK-97-Bookmark-Save-Sheet-Shahad-202305767__85-1382.json` | PENDING_REVIEW |
| I18 | `DARK_98_Bookmarks_EmptyState_Shahad_202305767` | `936:1483` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1483) | published | unchanged | IDENTICAL | canonical | `I18-bookmarks-empty-state-dark-936-1483.png` | `DARK-98-Bookmarks-EmptyState-Shahad-202305767__936-1483.json` | PENDING_REVIEW |
| M05 | `DARK_132_Global_Search_Saleh_202300540` | `85:2446` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2446) | published | unchanged | IDENTICAL | canonical | `M05-global-search-dark-85-2446.png` | `DARK-132-Global-Search-Saleh-202300540__85-2446.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F10-BOOKMARKS.md`: +63/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (no stable ids).**

This handover documents work as prose and screen sections **without stable task ids**; none is invented here.
A fresh agent can read the objectives but cannot quote "the next task" — see §6.

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `MaterialLibraryView.swift`, `Features/Bookmarks`, `Core/Bookmarks`, `Features/Search`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — INSUFFICIENT DOCUMENTATION.**

- Documentation: handover 205 lines; M06 present; **no task ids**.
- Design: 9 refs, 0 new, 9 specs; approval `PENDING_REVIEW` (9 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F11 · Tutor Content Studio

**A. Overview.** Owner **M1** · tester **M3** · group **J · Tutor studio** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* #168, PR #168.
*Handover:* `docs/handover/F11-TUTOR.md` (220 lines) · refs **11** · specifications **11**.

**B. Existing work (documented, not re-audited).** 23 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (11).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| J01 | `DARK_99_Home_Dashboard_Tutor_Mohammed_202401702` | `85:1948` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1948) | published | unchanged | IDENTICAL | canonical | `J01_tutor-dashboard_dark_85-1948.png` | `DARK-99-Home-Dashboard-Tutor-Mohammed-202401702__85-1948.json` | PENDING_REVIEW |
| J02 | `DARK_100_Tutor_Course_List_Mohammed_202401702` | `950:294` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=950-294) | published | unchanged | IDENTICAL | canonical | `J02_tutor-course-list_dark_950-294.png` | `DARK-100-Tutor-Course-List-Mohammed-202401702__950-294.json` | PENDING_REVIEW |
| J03 | `DARK_101_Tutor_Course_Create_Edit_Mohammed_202401702` | `85:2541` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2541) | published | unchanged | IDENTICAL | canonical | `J03_tutor-course-create-edit_dark_85-2541.png` | `DARK-101-Tutor-Course-Create-Edit-Mohammed-202401702__85-2541.json` | PENDING_REVIEW |
| J04 | `DARK_102_Tutor_Course_Roster_Mohammed_202401702` | `85:2574` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2574) | published | unchanged | IDENTICAL | canonical | `J04_tutor-course-roster_dark_85-2574.png` | `DARK-102-Tutor-Course-Roster-Mohammed-202401702__85-2574.json` | PENDING_REVIEW |
| J05 | `DARK_103_Tutor_Material_Publish_Mohammed_202401702` | `85:2615` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2615) | published | unchanged | IDENTICAL | canonical | `J05_tutor-material-publish_dark_85-2615.png` | `DARK-103-Tutor-Material-Publish-Mohammed-202401702__85-2615.json` | PENDING_REVIEW |
| J06 | `DARK_104_Tutor_AI_Content_ReviewQueue_Mohammed_202401702` | `85:2644` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2644) | published | unchanged | IDENTICAL | canonical | `J06_tutor-review-queue_dark_85-2644.png` | `DARK-104-Tutor-AI-Content-ReviewQueue-Mohammed-202401702__85-2644.json` | PENDING_REVIEW |
| J07 | `DARK_105_Tutor_AI_Content_EditApprove_Mohammed_202401702` | `85:2686` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2686) | published | unchanged | IDENTICAL | canonical | `J07_tutor-edit-approve_dark_85-2686.png` | `DARK-105-Tutor-AI-Content-EditApprove-Mohammed-202401702__85-2686.json` | PENDING_REVIEW |
| J07b | `DARK_105b_Tutor_Reject_Reason_Mohammed_202401702` | `1739:215` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1739-215) | published | unchanged | IDENTICAL | variant | `J07b_tutor-reject-reason_dark_1739-215.png` | `DARK-105b-Tutor-Reject-Reason-Mohammed-202401702__1739-215.json` | PENDING_REVIEW |
| J08 | `DARK_106_Tutor_StudentProgress_Detail_Mohammed_202401702` | `815:153` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=815-153) | published | unchanged | IDENTICAL | canonical | `J08_tutor-student-progress_dark_815-153.png` | `DARK-106-Tutor-StudentProgress-Detail-Mohammed-202401702__815-153.json` | PENDING_REVIEW |
| J09 | `DARK_107_Tutor_Announcement_Compose_Mohammed_202401702` | `815:214` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=815-214) | published | unchanged | IDENTICAL | canonical | `J09_tutor-announcement-compose_dark_815-214.png` | `DARK-107-Tutor-Announcement-Compose-Mohammed-202401702__815-214.json` | PENDING_REVIEW |
| J10 | `DARK_108_Tutor_Gradebook_Export_Mohammed_202401702` | `950:329` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=950-329) | published | unchanged | IDENTICAL | canonical | `J10_tutor-gradebook-export_dark_950-329.png` | `DARK-108-Tutor-Gradebook-Export-Mohammed-202401702__950-329.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F11-TUTOR.md`: +65/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (no stable ids).**

This handover documents work as prose and screen sections **without stable task ids**; none is invented here.
A fresh agent can read the objectives but cannot quote "the next task" — see §6.

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `SignedInHomeView.swift`, `TutorStudioHomeView.swift`, `StudentCoursesView.swift`, `Features/Tutor`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — INSUFFICIENT DOCUMENTATION.**

- Documentation: handover 220 lines; M06 present; **no task ids**.
- Design: 11 refs, 0 new, 11 specs; approval `PENDING_REVIEW` (11 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F12 · Admin Content Management

**A. Overview.** Owner **M5** · tester **M2** · group **K · Admin** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* no PR/commit references recorded in the handover.
*Handover:* `docs/handover/F12-ADMIN.md` (385 lines) · refs **17** · specifications **17**.

**B. Existing work (documented, not re-audited).** 22 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (17).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| `111b` | `DARK_111b_Admin_User_Detail_DrAlhaddad_Shahad_202305767` | `1915:409` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1915-409) | not published | **added** | NEW | variant | `111b-admin-user-detail-dr-alhaddad-dark-1915-409.png` | `DARK-111b-Admin-User-Detail-DrAlhaddad-Shahad-202305767__1915-409.json` | NOT_APPROVED |
| `111c` | `DARK_111c_Admin_User_Detail_SpamUser42_Shahad_202305767` | `1915:500` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1915-500) | not published | **added** | NEW | variant | `111c-admin-user-detail-spam-user42-dark-1915-500.png` | `DARK-111c-Admin-User-Detail-SpamUser42-Shahad-202305767__1915-500.json` | NOT_APPROVED |
| `111d` | `DARK_111d_Admin_User_Detail_ShahadAshoor_Shahad_202305767` | `1915:591` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1915-591) | not published | **added** | NEW | variant | `111d-admin-user-detail-shahad-ashoor-dark-1915-591.png` | `DARK-111d-Admin-User-Detail-ShahadAshoor-Shahad-202305767__1915-591.json` | NOT_APPROVED |
| `113b` | `DARK_113b_Admin_FlaggedReport_OffTopic_Shahad_202305767` | `1915:717` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1915-717) | not published | **added** | NEW | variant | `113b-admin-flagged-report-off-topic-dark-1915-717.png` | `DARK-113b-Admin-FlaggedReport-OffTopic-Shahad-202305767__1915-717.json` | NOT_APPROVED |
| `113c` | `DARK_113c_Admin_FlaggedReport_AbusiveChat_Shahad_202305767` | `1915:772` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1915-772) | not published | **added** | NEW | variant | `113c-admin-flagged-report-abusive-chat-dark-1915-772.png` | `DARK-113c-Admin-FlaggedReport-AbusiveChat-Shahad-202305767__1915-772.json` | NOT_APPROVED |
| `113d` | `DARK_113d_Admin_MessageReporter_Shahad_202305767` | `1915:862` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1915-862) | not published | **added** | NEW | variant | `113d-admin-message-reporter-dark-1915-862.png` | `DARK-113d-Admin-MessageReporter-Shahad-202305767__1915-862.json` | NOT_APPROVED |
| `114b` | `DARK_114b_Admin_Subject_Detail_Shahad_202305767` | `1937:471` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1937-471) | not published | **added** | NEW | variant | `114b-admin-subject-detail-dark-1937-471.png` | `DARK-114b-Admin-Subject-Detail-Shahad-202305767__1937-471.json` | NOT_APPROVED |
| `117b` | `DARK_117b_Admin_Broadcast_Audience_Shahad_202305767` | `1947:464` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1947-464) | not published | **added** | NEW | variant | `117b-admin-broadcast-audience-dark-1947-464.png` | `DARK-117b-Admin-Broadcast-Audience-Shahad-202305767__1947-464.json` | NOT_APPROVED |
| K01 | `DARK_109_Home_Dashboard_Admin_Shahad_202305767` | `85:2881` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2881) | published | unchanged | IDENTICAL | canonical | `K01-home-dashboard-admin-dark-85-2881.png` | `DARK-109-Home-Dashboard-Admin-Shahad-202305767__85-2881.json` | PENDING_REVIEW |
| K02 | `DARK_110_Admin_Users_List_Shahad_202305767` | `85:2927` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2927) | published | unchanged | IDENTICAL | canonical | `K02-admin-users-list-dark-85-2927.png` | `DARK-110-Admin-Users-List-Shahad-202305767__85-2927.json` | PENDING_REVIEW |
| K03 | `DARK_111_Admin_User_Detail_Shahad_202305767` | `85:2970` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2970) | published | unchanged | IDENTICAL | canonical | `K03-admin-user-detail-dark-85-2970.png` | `DARK-111-Admin-User-Detail-Shahad-202305767__85-2970.json` | PENDING_REVIEW |
| K04 | `DARK_112_Admin_Moderation_Queue_Shahad_202305767` | `85:3004` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-3004) | published | unchanged | IDENTICAL | canonical | `K04-admin-moderation-queue-dark-85-3004.png` | `DARK-112-Admin-Moderation-Queue-Shahad-202305767__85-3004.json` | PENDING_REVIEW |
| K05 | `DARK_113_Admin_FlaggedReports_Shahad_202305767` | `936:1507` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1507) | published | unchanged | IDENTICAL | canonical | `K05-admin-flagged-reports-dark-936-1507.png` | `DARK-113-Admin-FlaggedReports-Shahad-202305767__936-1507.json` | PENDING_REVIEW |
| K06 | `DARK_114_Admin_Taxonomy_Manage_Shahad_202305767` | `936:1550` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1550) | published | unchanged | IDENTICAL | canonical | `K06-admin-taxonomy-manage-dark-936-1550.png` | `DARK-114-Admin-Taxonomy-Manage-Shahad-202305767__936-1550.json` | PENDING_REVIEW |
| K07 | `DARK_115_Admin_AIConfig_Settings_Shahad_202305767` | `85:3040` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-3040) | published | unchanged | IDENTICAL | canonical | `K07-admin-aiconfig-settings-dark-85-3040.png` | `DARK-115-Admin-AIConfig-Settings-Shahad-202305767__85-3040.json` | PENDING_REVIEW |
| K08 | `DARK_116_Admin_AuditLog_Shahad_202305767` | `936:1604` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1604) | published | unchanged | IDENTICAL | canonical | `K08-admin-auditlog-dark-936-1604.png` | `DARK-116-Admin-AuditLog-Shahad-202305767__936-1604.json` | PENDING_REVIEW |
| K09 | `DARK_117_Admin_Broadcast_Shahad_202305767` | `936:1646` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1646) | published | unchanged | IDENTICAL | canonical | `K09-admin-broadcast-notification-dark-936-1646.png` | `DARK-117-Admin-Broadcast-Shahad-202305767__936-1646.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F12-ADMIN.md`: +78/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (14).**

| ID | Objective / title | Prior status | Design impact | Acceptance | Blocker | Readiness |
|---|---|---|---|---|---|---|
| `T-F12-01` |  T-F12-01 impl all **blocked** put authorization on the server path: every write goes through a claim-checked callable or the rules; remove  | **blocked** | — | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F12-02` |  T-F12-02 impl K01 ready KPI derivation from the stores, not literals; banner copy corrected —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F12-03` |  T-F12-03 impl K02 ready search + role filter with an empty-result state —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F12-04` |  T-F12-04 impl K03 ready activity log + suspend/reactivate with a captured reason —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F12-05` |  T-F12-05 impl K03 **blocked** refuse self-suspension and last-admin demotion F12-D2  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F12-06` |  T-F12-06 impl K04 ready `removed` / `dismissed` handled chips + queue note (the states the frame draws) —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F12-07` |  T-F12-07 impl K05 **blocked** mandatory decision reason; escalate affordance **only** if the decision says so F12-D2  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F12-08` |  T-F12-08 impl K06 **blocked** merge duplicates + usage count + reorder F12-D3  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F12-09` |  T-F12-09 impl K07 **blocked** per-user vs platform-wide quota — pick one and make the label match the model F12-D1  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F12-10` |  T-F12-10 impl K07 ready cost readout from the AI governor (not `≈ BHD 0.000` as a literal) —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F12-11` |  T-F12-11 impl K08 **blocked** filters, export redaction, redacted-fields indicator F12-D4  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F12-12` |  T-F12-12 impl K09 ready real send path or an explicit "not available in this build" state; never a simulated success —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F12-13` |  T-F12-13 impl all ready one audit entry per privileged action (SEC-F12-03) —  | ready | — | yes | — | **READY TO IMPLEMENT** |
| `T-F12-14` |  T-F12-14 **verify** K01–K09 **blocked** run `backend/rules-tests/firestore.rules.test.mjs` and record the result, then the §12 device matri | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Features/Home/SignedInHomeView.swift`, `Core/Admin`, `Features/Admin`, `Core/Admin/`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — PARTIALLY READY.**

- Documentation: handover 385 lines; M06 present; 14 task ids.
- Design: 17 refs, 8 new, 17 specs; approval `NOT_APPROVED` (9 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F13 · Subscription & Payments (Tap)

**A. Overview.** Owner **M3** · tester **M5** · group **L · Payments** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* #30, #38, #39, #40, PR #38, #127.
*Handover:* `docs/handover/F13-PAYMENTS.md` (416 lines) · refs **29** · specifications **29**.

**B. Existing work (documented, not re-audited).** 55 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (29).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| `123c` | `DARK_123c_Payment_BenefitPay_Pending_Tasbeeh_202305409` | `1888:464` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1888-464) | not published | **added** | NEW | supplementary | `123c-payment-benefit-pay-pending-dark-1888-464.png` | `DARK-123c-Payment-BenefitPay-Pending-Tasbeeh-202305409__1888-464.json` | PENDING_REVIEW |
| `163` | `DARK_163_ApplePay_FaceID_Simulation_Tasbeeh_202305409` | `1950:458` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1950-458) | not published | **added** | NEW | supplementary | `163-apple-pay-face-id-simulation-dark-1950-458.png` | `DARK-163-ApplePay-FaceID-Simulation-Tasbeeh-202305409__1950-458.json` | PENDING_REVIEW |
| `164` | `DARK_164_ApplePay_Verifying_Payment_Tasbeeh_202305409` | `1950:477` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1950-477) | not published | **added** | NEW | supplementary | `164-apple-pay-verifying-payment-dark-1950-477.png` | `DARK-164-ApplePay-Verifying-Payment-Tasbeeh-202305409__1950-477.json` | PENDING_REVIEW |
| `165` | `DARK_165_ApplePay_Payment_Success_Tasbeeh_202305409` | `1950:502` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1950-502) | not published | **added** | NEW | supplementary | `165-apple-pay-payment-success-dark-1950-502.png` | `DARK-165-ApplePay-Payment-Success-Tasbeeh-202305409__1950-502.json` | PENDING_REVIEW |
| `166` | `DARK_166_ApplePay_Payment_Failed_Tasbeeh_202305409` | `1950:525` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1950-525) | not published | **added** | NEW | supplementary | `166-apple-pay-payment-failed-dark-1950-525.png` | `DARK-166-ApplePay-Payment-Failed-Tasbeeh-202305409__1950-525.json` | PENDING_REVIEW |
| `167` | `DARK_167_ApplePay_Payment_Cancelled_Tasbeeh_202305409` | `1950:548` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1950-548) | not published | **added** | NEW | supplementary | `167-apple-pay-payment-cancelled-dark-1950-548.png` | `DARK-167-ApplePay-Payment-Cancelled-Tasbeeh-202305409__1950-548.json` | PENDING_REVIEW |
| `168` | `DARK_168_ApplePay_Payment_Pending_Tasbeeh_202305409` | `1950:571` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1950-571) | not published | **added** | NEW | supplementary | `168-apple-pay-payment-pending-dark-1950-571.png` | `DARK-168-ApplePay-Payment-Pending-Tasbeeh-202305409__1950-571.json` | PENDING_REVIEW |
| A01 | `DARK_162_ApplePay_Payment_Sheet_Tasbeeh_202305409` | `1950:430` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1950-430) | published | unchanged | IDENTICAL | supplementary | `A01-applepay-payment-sheet-dark-1950-430.png` | `DARK-162-ApplePay-Payment-Sheet-Tasbeeh-202305409__1950-430.json` | APPROVED_REFERENCE |
| B01 | `DARK_123a_Payment_BenefitPay_Success_Tasbeeh_202305409` | `1888:416` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1888-416) | published | unchanged | IDENTICAL | supplementary | `B01-benefitpay-success-dark-1888-416.png` | `DARK-123a-Payment-BenefitPay-Success-Tasbeeh-202305409__1888-416.json` | APPROVED_REFERENCE |
| B02 | `DARK_123b_Payment_BenefitPay_Cancelled_Tasbeeh_202305409` | `1888:441` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1888-441) | published | unchanged | IDENTICAL | supplementary | `B02-benefitpay-cancelled-dark-1888-441.png` | `DARK-123b-Payment-BenefitPay-Cancelled-Tasbeeh-202305409__1888-441.json` | APPROVED_REFERENCE |
| L01 | `DARK_118_Paywall_Plans_Tasbeeh_202305409` | `85:2709` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2709) | published | unchanged | IDENTICAL | canonical | `L01-paywall-plans-dark-85-2709.png` | `DARK-118-Paywall-Plans-Tasbeeh-202305409__85-2709.json` | APPROVED_REFERENCE |
| L02 | `DARK_119_Paywall_FeatureCompare_Tasbeeh_202305409` | `936:1682` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1682) | published | unchanged | IDENTICAL | canonical | `L02-paywall-feature-compare-dark-936-1682.png` | `DARK-119-Paywall-FeatureCompare-Tasbeeh-202305409__936-1682.json` | APPROVED_REFERENCE |
| L03 | `DARK_120_Checkout_OrderSummary_BHD_Tasbeeh_202305409` | `85:2737` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2737) | published | unchanged | IDENTICAL | canonical | `L03-checkout-order-summary-bhd-dark-85-2737.png` | `DARK-120-Checkout-OrderSummary-BHD-Tasbeeh-202305409__85-2737.json` | APPROVED_REFERENCE |
| L04 | `DARK_121_Payment_Method_Select_Tasbeeh_202305409` | `85:2764` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2764) | published | unchanged | IDENTICAL | canonical | `L04-payment-method-select-dark-85-2764.png` | `DARK-121-Payment-Method-Select-Tasbeeh-202305409__85-2764.json` | APPROVED_REFERENCE |
| L05 | `DARK_122_Payment_Card_Entry_Tasbeeh_202305409` | `85:2794` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2794) | published | unchanged | IDENTICAL | canonical | `L05-payment-card-entry-dark-85-2794.png` | `DARK-122-Payment-Card-Entry-Tasbeeh-202305409__85-2794.json` | APPROVED_REFERENCE |
| L06 | `DARK_123_Payment_BenefitPay_Redirect_Tasbeeh_202305409` | `1888:385` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1888-385) | published | unchanged | IDENTICAL | canonical | `L06-benefitpay-redirect-dark-1888-385.png` | `DARK-123-Payment-BenefitPay-Redirect-Tasbeeh-202305409__1888-385.json` | APPROVED_REFERENCE |
| L07 | `DARK_124_Payment_Processing_Tasbeeh_202305409` | `85:2822` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2822) | published | unchanged | IDENTICAL | canonical | `L07-payment-processing-dark-85-2822.png` | `DARK-124-Payment-Processing-Tasbeeh-202305409__85-2822.json` | APPROVED_REFERENCE |
| L08 | `DARK_125_Payment_Success_Receipt_Tasbeeh_202305409` | `85:2834` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2834) | published | unchanged | IDENTICAL | canonical | `L08-payment-success-receipt-dark-85-2834.png` | `DARK-125-Payment-Success-Receipt-Tasbeeh-202305409__85-2834.json` | APPROVED_REFERENCE |
| L09 | `DARK_126_Payment_Failed_Retry_Tasbeeh_202305409` | `85:2862` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2862) | published | unchanged | IDENTICAL | canonical | `L09-payment-failed-retry-dark-85-2862.png` | `DARK-126-Payment-Failed-Retry-Tasbeeh-202305409__85-2862.json` | APPROVED_REFERENCE |
| L15 | `DARK_173_Payment_Processing_Failed_Tasbeeh_202305409` | `359:211` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=359-211) | published | unchanged | IDENTICAL | supplementary | `L15-payment-processing-failed-dark-359-211.png` | `DARK-173-Payment-Processing-Failed-Tasbeeh-202305409__359-211.json` | APPROVED_REFERENCE |
| L16 | `DARK_174_Subscription_Manage_Monthly_Tasbeeh_202305409` | `359:246` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=359-246) | published | unchanged | IDENTICAL | supplementary | `L16-subscription-manage-monthly-dark-359-246.png` | `DARK-174-Subscription-Manage-Monthly-Tasbeeh-202305409__359-246.json` | APPROVED_REFERENCE |
| L18 | `DARK_176_Subscription_Manage_Trial_Tasbeeh_202305409` | `359:344` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=359-344) | published | unchanged | IDENTICAL | supplementary | `L18-subscription-manage-trial-dark-359-344.png` | `DARK-176-Subscription-Manage-Trial-Tasbeeh-202305409__359-344.json` | APPROVED_REFERENCE |
| L19 | `DARK_177_Subscription_Cancel_Confirm_Tasbeeh_202305409` | `359:393` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=359-393) | published | unchanged | IDENTICAL | supplementary | `L19-subscription-cancel-confirm-dark-359-393.png` | `DARK-177-Subscription-Cancel-Confirm-Tasbeeh-202305409__359-393.json` | APPROVED_REFERENCE |
| L20 | `DARK_178_Subscription_Cancelled_Tasbeeh_202305409` | `359:451` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=359-451) | published | unchanged | IDENTICAL | supplementary | `L20-subscription-cancelled-dark-359-451.png` | `DARK-178-Subscription-Cancelled-Tasbeeh-202305409__359-451.json` | APPROVED_REFERENCE |
| L21 | `DARK_179_Checkout_Pro_Tasbeeh_202305409` | `359:491` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=359-491) | published | unchanged | IDENTICAL | supplementary | `L21-checkout-pro-dark-359-491.png` | `DARK-179-Checkout-Pro-Tasbeeh-202305409__359-491.json` | APPROVED_REFERENCE |
| R01 | `DARK_158_Restore_Loading_Tasbeeh_202305409` | `1781:134` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1781-134) | published | unchanged | IDENTICAL | supplementary | `R01-restore-loading-dark-1781-134.png` | `DARK-158-Restore-Loading-Tasbeeh-202305409__1781-134.json` | APPROVED_REFERENCE |
| R02 | `DARK_159_Restore_Success_Tasbeeh_202305409` | `1781:162` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1781-162) | published | unchanged | IDENTICAL | supplementary | `R02-restore-success-dark-1781-162.png` | `DARK-159-Restore-Success-Tasbeeh-202305409__1781-162.json` | APPROVED_REFERENCE |
| R03 | `DARK_160_Restore_NoPurchases_Tasbeeh_202305409` | `1781:185` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1781-185) | published | unchanged | IDENTICAL | supplementary | `R03-restore-no-purchases-dark-1781-185.png` | `DARK-160-Restore-NoPurchases-Tasbeeh-202305409__1781-185.json` | APPROVED_REFERENCE |
| R04 | `DARK_161_Restore_Error_Tasbeeh_202305409` | `1781:206` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=1781-206) | published | unchanged | IDENTICAL | supplementary | `R04-restore-error-dark-1781-206.png` | `DARK-161-Restore-Error-Tasbeeh-202305409__1781-206.json` | APPROVED_REFERENCE |

**D. Documentation changes.** `docs/handover/F13-PAYMENTS.md`: +91/−1. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (9).**

| ID | Objective / title | Prior status | Design impact | Acceptance | Blocker | Readiness |
|---|---|---|---|---|---|---|
| `F13-N1` | Tap sandbox integration | **IMPLEMENTED — SANDBOX UNVERIFIED** | — | yes | — | **READY TO IMPLEMENT** |
| `F13-N2` | AI daily budget reset regression | **COMPLETE — test + CI** | — | yes | — | **READY TO IMPLEMENT** |
| `F13-N3` | B13 settings subscription row | **IMPLEMENTED — VERIFICATION REQUIRED** | — | yes | — | **READY TO IMPLEMENT** |
| `F13-N4` | Simulated payment environment | **DELIVERED — DEMO ONLY** | — | yes | — | **READY TO IMPLEMENT** |
| `F13-N5` | BenefitPay redirect (L06) | **PARTIAL** | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `F13-N6` | Restore purchases | **PARTIAL** | — | yes | — | **READY TO IMPLEMENT** |
| `F13-N7` | Manage, cancel and trial states | **PARTIAL** | — | yes | — | **READY TO IMPLEMENT** |
| `F13-N8` | Apple Pay simulated sheet | **BLOCKED — DECISION** | — | yes | **BLOCKED — DECISION** | **BLOCKED BY DECISION** |
| `F13-N9` | Demo labelling, cancellation-to-period-end, promo parity | **BLOCKED — DECISION** | — | yes | **BLOCKED — DECISION** | **BLOCKED BY DECISION** |

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Core/Payments/SimulatedTapGateway.swift`, `TapPaymentsGateway.swift`, `PaymentCatalogue.swift`, `PaymentGateway.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — BLOCKED BY DECISION.**

- Documentation: handover 416 lines; M06 present; 9 task ids.
- Design: 29 refs, 7 new, 29 specs; approval `PENDING_REVIEW` (7 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F14 · Notifications & Reminders

**A. Overview.** Owner **M1** · tester **M3** · group **M · Settings & notifications** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* no PR/commit references recorded in the handover.
*Handover:* `docs/handover/F14-NOTIFICATIONS-SETTINGS.md` (184 lines) · refs **9** · specifications **9**.

**B. Existing work (documented, not re-audited).** 18 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (9).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| B08 | `DARK_18_Settings_Main_Saleh_202300540` | `85:365` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-365) | published | unchanged | IDENTICAL | canonical | `B08_settings-main_dark_85-365.png` | `DARK-18-Settings-Main-Saleh-202300540__85-365.json` | PENDING_REVIEW |
| B09 | `DARK_19_Settings_Notifications_Saleh_202300540` | `936:1158` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1158) | published | unchanged | IDENTICAL | canonical | `B09_settings-notifications_dark_936-1158.png` | `DARK-19-Settings-Notifications-Saleh-202300540__936-1158.json` | PENDING_REVIEW |
| B10 | `DARK_20_Settings_Accessibility_Saleh_202300540` | `936:1210` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1210) | published | unchanged | IDENTICAL | canonical | `B10_settings-accessibility_dark_936-1210.png` | `DARK-20-Settings-Accessibility-Saleh-202300540__936-1210.json` | PENDING_REVIEW |
| B11 | `DARK_21_Settings_Language_Saleh_202300540` | `936:1258` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1258) | published | unchanged | IDENTICAL | canonical | `B11_settings-language_dark_936-1258.png` | `DARK-21-Settings-Language-Saleh-202300540__936-1258.json` | PENDING_REVIEW |
| B12 | `DARK_22_Settings_AIDataPrivacy_Saleh_202300540` | `936:1307` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1307) | published | unchanged | IDENTICAL | canonical | `B12_settings-ai-data_dark_936-1307.png` | `DARK-22-Settings-AIDataPrivacy-Saleh-202300540__936-1307.json` | PENDING_REVIEW |
| B13 | `DARK_23_Settings_Account_Saleh_202300540` | `936:1357` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=936-1357) | published | unchanged | IDENTICAL | canonical | `B13_settings-account_dark_936-1357.png` | `DARK-23-Settings-Account-Saleh-202300540__936-1357.json` | PENDING_REVIEW |
| M01 | `DARK_128_Notifications_Inbox_Saleh_202300540` | `85:2392` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2392) | published | unchanged | IDENTICAL | canonical | `M01_notifications-inbox_dark_85-2392.png` | `DARK-128-Notifications-Inbox-Saleh-202300540__85-2392.json` | PENDING_REVIEW |
| M02 | `DARK_129_Notification_Permission_Request_Saleh_202300540` | `85:2430` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2430) | published | unchanged | IDENTICAL | canonical | `M02_notification-permission_dark_85-2430.png` | `DARK-129-Notification-Permission-Request-Saleh-202300540__85-2430.json` | PENDING_REVIEW |
| M06 | `DARK_133_Error_NoInternet_OfflineBanner_Saleh_202300540` | `85:2484` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2484) | published | unchanged | IDENTICAL | canonical | `M06_offline-banner_dark_85-2484.png` | `DARK-133-Error-NoInternet-OfflineBanner-Saleh-202300540__85-2484.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F14-NOTIFICATIONS-SETTINGS.md`: +63/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (no stable ids).**

This handover documents work as prose and screen sections **without stable task ids**; none is invented here.
A fresh agent can read the objectives but cannot quote "the next task" — see §6.

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Features/Notifications/SettingsView.swift`, `SignedInHomeView.swift`, `DesignSystem/Appearance.swift`, `SettingsView.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — INSUFFICIENT DOCUMENTATION.**

- Documentation: handover 184 lines; M06 present; **no task ids**.
- Design: 9 refs, 0 new, 9 specs; approval `PENDING_REVIEW` (9 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F15 · AI Study Companion

**A. Overview.** Owner **M2+M3** · tester **M4** · group **H · AI companion** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* #169, #170, #168, PR #168.
*Handover:* `docs/handover/F15-AI-COMPANION.md` (310 lines) · refs **8** · specifications **8**.

**B. Existing work (documented, not re-audited).** 40 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (8).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| H01 | `DARK_73_Coach_Home_Mohammed_202401702` | `85:2336` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2336) | published | unchanged | IDENTICAL | canonical | `H01_coach-home_dark_85-2336.png` | `DARK-73-Coach-Home-Mohammed-202401702__85-2336.json` | PENDING_REVIEW |
| H02 | `DARK_74_Coach_Chat_Conversation_Mohammed_202401702` | `85:2365` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-2365) | published | unchanged | IDENTICAL | canonical | `H02_coach-chat_dark_85-2365.png` | `DARK-74-Coach-Chat-Conversation-Mohammed-202401702__85-2365.json` | PENDING_REVIEW |
| H03 | `DARK_75_Coach_ExplainLevel_Toggle_Mohammed_202401702` | `85:1015` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1015) | published | unchanged | IDENTICAL | canonical | `H03_coach-explain-level_dark_85-1015.png` | `DARK-75-Coach-ExplainLevel-Toggle-Mohammed-202401702__85-1015.json` | PENDING_REVIEW |
| H04 | `DARK_76_Coach_Citation_SourceSheet_Mohammed_202401702` | `85:1037` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1037) | published | unchanged | IDENTICAL | canonical | `H04_coach-citation-source-sheet_dark_85-1037.png` | `DARK-76-Coach-Citation-SourceSheet-Mohammed-202401702__85-1037.json` | PENDING_REVIEW |
| H05 | `DARK_77_Coach_StudyPath_Recommended_Tasbeeh_202305409` | `85:1053` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1053) | published | unchanged | IDENTICAL | canonical | `H05_coach-study-path_dark_85-1053.png` | `DARK-77-Coach-StudyPath-Recommended-Tasbeeh-202305409__85-1053.json` | PENDING_REVIEW |
| H06 | `DARK_78_Coach_QuizMe_Voice_Tasbeeh_202305409` | `85:1094` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=85-1094) | published | **changed** | CHANGED | canonical | `H06_coach-quizme-voice_dark_85-1094.png` | `DARK-78-Coach-QuizMe-Voice-Tasbeeh-202305409__85-1094.json` | PENDING_REVIEW |
| H07 | `DARK_79_Coach_RateResponse_Mohammed_202401702` | `815:67` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=815-67) | published | unchanged | IDENTICAL | canonical | `H07_coach-rate-response_dark_815-67.png` | `DARK-79-Coach-RateResponse-Mohammed-202401702__815-67.json` | PENDING_REVIEW |
| H08 | `DARK_80_Coach_OnDeviceUnavailable_Fallback_Mohammed_202401702` | `815:111` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=815-111) | published | unchanged | IDENTICAL | canonical | `H08_coach-ondevice-unavailable_dark_815-111.png` | `DARK-80-Coach-OnDeviceUnavailable-Fallback-Mohammed-202401702__815-111.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F15-AI-COMPANION.md`: +61/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (no stable ids).**

This handover documents work as prose and screen sections **without stable task ids**; none is invented here.
A fresh agent can read the objectives but cannot quote "the next task" — see §6.

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Core/AI/Companion/CompanionEngine.swift`, `CompanionGrounding.swift`, `CompanionIndex.swift`, `CompanionChatView.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — INSUFFICIENT DOCUMENTATION.**

- Documentation: handover 310 lines; M06 present; **no task ids**.
- Design: 8 refs, 0 new, 8 specs; approval `PENDING_REVIEW` (8 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F16 · Admin-Moderated Group Chat

**A. Overview.** Owner **M5** · tester **M2** · group **N · Moderation** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* no PR/commit references recorded in the handover.
*Handover:* `docs/handover/F16-MODERATION.md` (364 lines) · refs **9** · specifications **9**.

**B. Existing work (documented, not re-audited).** 39 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (9).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| N01 | `DARK_142_GroupChat_Moderator_Presence_Banner_Saleh_202300540` | `163:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-2) | published | unchanged | IDENTICAL | canonical | `N01-moderator-presence-banner-dark-163-2.png` | `DARK-142-GroupChat-Moderator-Presence-Banner-Saleh-202300540__163-2.json` | PENDING_REVIEW |
| N01b | `DARK_142b_Moderator_Info_Tasbeeh_202305409` | `2306:11` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=2306-11) | published | unchanged | IDENTICAL | supplementary | `N01b-moderator-info-sheet-dark-2306-11.png` | `DARK-142b-Moderator-Info-Tasbeeh-202305409__2306-11.json` | PENDING_REVIEW |
| N02 | `DARK_143_GroupChat_Message_Moderation_Menu_Saleh_202300540` | `163:43` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-43) | published | unchanged | IDENTICAL | canonical | `N02-message-moderation-menu-dark-163-43.png` | `DARK-143-GroupChat-Message-Moderation-Menu-Saleh-202300540__163-43.json` | PENDING_REVIEW |
| N03 | `DARK_144_GroupChat_Hidden_Message_Placeholder_Saleh_202300540` | `163:75` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-75) | published | unchanged | IDENTICAL | canonical | `N03-hidden-message-placeholder-dark-163-75.png` | `DARK-144-GroupChat-Hidden-Message-Placeholder-Saleh-202300540__163-75.json` | PENDING_REVIEW |
| N04 | `DARK_145_GroupChat_Moderation_Reason_Sheet_Saleh_202300540` | `163:105` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-105) | published | unchanged | IDENTICAL | canonical | `N04-moderation-reason-sheet-dark-163-105.png` | `DARK-145-GroupChat-Moderation-Reason-Sheet-Saleh-202300540__163-105.json` | PENDING_REVIEW |
| N05 | `DARK_146_GroupChat_SlowMode_Muted_Notice_Saleh_202300540` | `163:141` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-141) | published | unchanged | IDENTICAL | canonical | `N05-slow-mode-muted-notice-dark-163-141.png` | `DARK-146-GroupChat-SlowMode-Muted-Notice-Saleh-202300540__163-141.json` | PENDING_REVIEW |
| N06 | `DARK_147_GroupChat_Moderation_Audit_Entry_Saleh_202300540` | `163:175` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-175) | published | unchanged | IDENTICAL | canonical | `N06-moderation-audit-entry-dark-163-175.png` | `DARK-147-GroupChat-Moderation-Audit-Entry-Saleh-202300540__163-175.json` | PENDING_REVIEW |
| N181 | `DARK_181_GroupChat_ReportMessage_Fatema_202304804` | `950:184` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=950-184) | published | unchanged | IDENTICAL | supplementary | `N181-report-message-dark-950-184.png` | `DARK-181-GroupChat-ReportMessage-Fatema-202304804__950-184.json` | PENDING_REVIEW |
| N182 | `DARK_182_GroupChat_MessageActions_Fatema_202304804` | `950:220` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=950-220) | published | unchanged | IDENTICAL | supplementary | `N182-message-actions-dark-950-220.png` | `DARK-182-GroupChat-MessageActions-Fatema-202304804__950-220.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F16-MODERATION.md`: +65/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (13).**

| ID | Objective / title | Prior status | Design impact | Acceptance | Blocker | Readiness |
|---|---|---|---|---|---|---|
| `T-F16-01` |  T-F16-01 **design evidence** N01 **closed 2026-11-26** (design-evidence scope only) obtain or draw a **dark** N01 reference; until then der | — | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F16-02` |  T-F16-02 impl N01 ready `ModeratorPresenceBanner` bound to `state.moderator`; never render without one —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F16-03` |  T-F16-03 impl N02 ready long-press action sheet for the moderator only, with per-action consequence copy —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F16-04` |  T-F16-04 impl N04 ready reason sheet; `other` requires a note; refusal in EN + AR —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F16-05` |  T-F16-05 impl N03 **blocked** render `visibleBody(of:)`; tombstone with reason/actor/time; wire into `GroupChatView` F16-D2  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F16-06` |  T-F16-06 impl N06 **blocked** `ModerationLogView` from `state.actions`, newest-first, with export F16-D2  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F16-07` |  T-F16-07 impl N05 **blocked** slow-mode countdown + mute notice + disabled composer F16-D3  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F16-08` |  T-F16-08 impl — **blocked** slow-mode / mute **controls** (drawn only in supplementary 182) F16-D4  | **blocked** | — | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F16-09` |  T-F16-09 impl — **blocked** persistence: a `ModerationStore` mirroring `groups/{id}/moderation` F16-D2  | **blocked** | — | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F16-10` |  T-F16-10 impl all ready localisation keys for every new string, in both catalogues —  | ready | — | yes | — | **READY TO IMPLEMENT** |
| `T-F16-11` |  T-F16-11 **verify** all **blocked** run the rules emulator suite (permanence, hidden-field immutability, append-only) and record the result | **blocked** | — | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F16-12` |  T-F16-12 impl 181 / 182 **blocked** member-side report + message actions — **only if** F16-D4 admits them F16-D4  | **blocked** | — | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F16-13` |  T-F16-13 impl **N01b** **partial** `ModeratorInfoSheet` as a native SwiftUI `.sheet` on N01b `2306:11`: grabber, centred `Moderator info`,  | **partial** | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Core/Groups/StudyGroup.swift`, `Core/Groups/Moderation/GroupModeration.swift`, `Features/Groups/Moderation/ModeratorPresenceBanner.swift`, `Features/Groups/Moderation/ModerationSheet.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — PARTIALLY READY.**

- Documentation: handover 364 lines; M06 present; 13 task ids.
- Design: 9 refs, 0 new, 9 specs; approval `PENDING_REVIEW` (9 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

### F17 · Active Recall Space

**A. Overview.** Owner **M5** · tester **M4** · group **O · Recall** · design authorship per the frame suffixes.
*Purpose:* stated in the handover feature card and screen sections
*Documented contribution evidence:* #86, PR #169.
*Handover:* `docs/handover/F17-RECALL.md` (314 lines) · refs **7** · specifications **7**.

**B. Existing work (documented, not re-audited).** 44 code references named in the handover — views, view models, services, models, components and tests. The inventory lives in the handover's own sections; this report re-audits nothing and claims **no runtime verification**.

**C. Latest Figma updates — screen by screen (7).**

| Screen | Figma frame | Node | Link | Previous | Now | Class | Kind | PNG | Specification | Approval |
|---|---|---|---|---|---|---|---|---|---|---|
| O01 | `DARK_148_RecallSpace_Home_DueToday_Tasbeeh_202305409` | `164:2` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=164-2) | published | unchanged | IDENTICAL | canonical | `O01-recall-space-home-due-today-dark-164-2.png` | `DARK-148-RecallSpace-Home-DueToday-Tasbeeh-202305409__164-2.json` | PENDING_REVIEW |
| O02 | `DARK_149_RecallSpace_Session_Front_Tasbeeh_202305409` | `163:270` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-270) | published | unchanged | IDENTICAL | canonical | `O02-recall-space-session-front-dark-163-270.png` | `DARK-149-RecallSpace-Session-Front-Tasbeeh-202305409__163-270.json` | PENDING_REVIEW |
| O03 | `DARK_150_RecallSpace_Session_Back_Rate_Tasbeeh_202305409` | `163:293` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-293) | published | unchanged | IDENTICAL | canonical | `O03-recall-space-session-back-rate-dark-163-293.png` | `DARK-150-RecallSpace-Session-Back-Rate-Tasbeeh-202305409__163-293.json` | PENDING_REVIEW |
| O04 | `DARK_151_RecallSpace_Daily_Limits_Tasbeeh_202305409` | `163:326` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-326) | published | unchanged | IDENTICAL | canonical | `O04-recall-space-daily-limits-dark-163-326.png` | `DARK-151-RecallSpace-Daily-Limits-Tasbeeh-202305409__163-326.json` | PENDING_REVIEW |
| O05 | `DARK_152_RecallSpace_Stats_Tasbeeh_202305409` | `163:361` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-361) | published | unchanged | IDENTICAL | canonical | `O05-recall-space-stats-dark-163-361.png` | `DARK-152-RecallSpace-Stats-Tasbeeh-202305409__163-361.json` | PENDING_REVIEW |
| O06 | `DARK_153_RecallSpace_Filter_By_Deck_Tasbeeh_202305409` | `163:434` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-434) | published | unchanged | IDENTICAL | canonical | `O06-recall-space-filter-by-deck-dark-163-434.png` | `DARK-153-RecallSpace-Filter-By-Deck-Tasbeeh-202305409__163-434.json` | PENDING_REVIEW |
| O07 | `DARK_154_RecallSpace_EmptyState_Tasbeeh_202305409` | `163:469` | [open](https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=163-469) | published | unchanged | IDENTICAL | canonical | `O07-recall-space-empty-state-dark-163-469.png` | `DARK-154-RecallSpace-EmptyState-Tasbeeh-202305409__163-469.json` | PENDING_REVIEW |

**D. Documentation changes.** `docs/handover/F17-RECALL.md`: +63/−0. Added **§M06 Verified design synchronization** (7 sub-sections). **Preserved:** every pre-existing line — the update is append-only and validated as a byte-prefix — plus all task ids and provenance.

**E. Tasks (14).**

| ID | Objective / title | Prior status | Design impact | Acceptance | Blocker | Readiness |
|---|---|---|---|---|---|---|
| `T-F17-01` |  T-F17-01 impl O01 ready `RecallSpaceView` on `RecallQueueBuilder.build`, with the frame's four counters —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F17-02` |  T-F17-02 impl O02 ready front face, progress, state chip, reveal-on-tap —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F17-03` |  T-F17-03 impl O03 **blocked** ratings with **computed** intervals from `RecallLearning` + `SpacedRepetition`; ≥ 44 pt targets on all four F | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F17-04` |  T-F17-04 impl O04 **blocked** `RecallSettingsView` + persistence (`RecallSettingsStore`) F17-D2  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F17-05` |  T-F17-05 impl O05 **blocked** retention formula, maturity split, heatmap, streak — and decide where streak truth lives (F07) F17-D2  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F17-06` |  T-F17-06 impl O06 **blocked** multi-deck filter (the model takes one `deckFilter`) F17-D2  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F17-07` |  T-F17-07 impl O07 ready empty state + next due time + streak preservation copy —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F17-08` |  T-F17-08 impl O02 **blocked** persist `learningSteps` so "progress is saved" is true F17-D2  | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F17-09` |  T-F17-09 impl O01 ready surface `deferredByLimit` ("N more tomorrow") —  | ready | 0 new · 0 changed | yes | — | **READY TO IMPLEMENT** |
| `T-F17-10` |  T-F17-10 impl all **blocked** localisation keys in both catalogues F17-D2 *(because the copy depends on the retention definition)*  | **blocked** | — | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F17-11` |  T-F17-11 impl all ready `AppContainer` wiring + reachability from the Decks list (E01) —  | ready | — | yes | — | **READY TO IMPLEMENT** |
| `T-F17-12` |  T-F17-12 impl all **blocked** mid-session card deletion and settings-changed-mid-session handling F17-D2  | **blocked** | — | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F17-13` |  T-F17-13 **verify** O01–O07 **blocked** device pass: queue from more than one deck, full step-to-graduation session, pass/fail matrix F17-D | **blocked** | 0 new · 0 changed | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |
| `T-F17-14` |  T-F17-14 impl — **blocked** port `RecallSpaceViewModel`/`RecallSessionViewModel` from `0fe41b9` instead of rewriting F17-D1  | **blocked** | — | yes | row marks a decision/blocker | **BLOCKED BY DECISION** |

**F. SwiftUI continuation guidance.** Reuse the components, view models and services this handover already names — `Core/Recall/RecallQueue.swift`, `Core/Recall/RecallSettings.swift`, `Core/Scheduling/SpacedRepetition.swift`, `RecallSpaceView.swift`, …. The M06 section states which existing files to extend, what must not change and which states are new. No new shared component is required by the sync, no file move is authorised, and frames are read for relationship and emphasis — never for coordinates or Inter sizes.

**G. Verdict — PARTIALLY READY.**

- Documentation: handover 314 lines; M06 present; 14 task ids.
- Design: 7 refs, 0 new, 7 specs; approval `PENDING_REVIEW` (7 pending).
- Implementation status: documented in the handover, **not re-audited**, not runtime-verified.
- Runtime: **NOT RUN**.

## 6. Fresh-agent implementation readiness test

### M1 · fresh-agent test

| Feature | Entry point names it | M06 present | Task ids | Next task quotable | Acceptance located | Missing field |
|---|---|---|---|---|---|---|
| F01 | yes | n/a (F01 revision) | **12** | yes | yes | — |
| F11 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |
| F14 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |

**Verdict for M1:** a fresh agent can identify the updated designs, the code to continue and the behaviour, but **cannot quote a next task id** for the features listed as having none; it must plan against screen sections instead.

### M2 · fresh-agent test

| Feature | Entry point names it | M06 present | Task ids | Next task quotable | Acceptance located | Missing field |
|---|---|---|---|---|---|---|
| F03 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |
| F05 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |
| F15 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |

**Verdict for M2:** a fresh agent can identify the updated designs, the code to continue and the behaviour, but **cannot quote a next task id** for the features listed as having none; it must plan against screen sections instead.

### M3 · fresh-agent test

| Feature | Entry point names it | M06 present | Task ids | Next task quotable | Acceptance located | Missing field |
|---|---|---|---|---|---|---|
| F06 | yes | yes | **6** | yes | yes | — |
| F07 | yes | yes | **7** | yes | yes | — |
| F13 | yes | yes | **9** | yes | yes | — |
| F15 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |

**Verdict for M3:** a fresh agent can identify the updated designs, the code to continue and the behaviour, but **cannot quote a next task id** for the features listed as having none; it must plan against screen sections instead.

### M4 · fresh-agent test

| Feature | Entry point names it | M06 present | Task ids | Next task quotable | Acceptance located | Missing field |
|---|---|---|---|---|---|---|
| F02 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |
| F08 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |
| F09 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |
| F10 | yes | yes | **none** | **no** | **no** | stable task ids (work is documented by screen, not by task) |

**Verdict for M4:** a fresh agent can identify the updated designs, the code to continue and the behaviour, but **cannot quote a next task id** for the features listed as having none; it must plan against screen sections instead.

### M5 · fresh-agent test

| Feature | Entry point names it | M06 present | Task ids | Next task quotable | Acceptance located | Missing field |
|---|---|---|---|---|---|---|
| F04 | yes | yes | **12** | yes | yes | — |
| F12 | yes | yes | **14** | yes | yes | — |
| F16 | yes | yes | **13** | yes | yes | — |
| F17 | yes | yes | **14** | yes | yes | — |

**Verdict for M5:** a fresh agent can identify the next task, the code to continue, the updated designs, the change, the behaviour and the acceptance criteria from the repository alone — with the feature's blocked tasks and open decisions respected.

## 7. Complete task readiness matrix

Every identifier found in the handovers: **87 tasks** (44 ready · 43 blocked) plus **14 decisions**. Nothing is invented; features without ids are listed as such.

| Feature | Task id | Readiness | Evidence |
|---|---|---|---|
| F01 | `T-F01-01` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F01 | `T-F01-02` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F01 | `T-F01-03` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F01 | `T-F01-04` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F01 | `T-F01-05` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F01 | `T-F01-06` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F01 | `T-F01-07` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F01 | `T-F01-B1` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F01 | `T-F01-B2` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F01 | `T-F01-B3` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F01 | `T-F01-B4` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F01 | `T-F01-B5` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F04 | `T-F04-01` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F04 | `T-F04-02` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F04 | `T-F04-03` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F04 | `T-F04-04` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F04 | `T-F04-05` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F04 | `T-F04-06` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F04 | `T-F04-07` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F04 | `T-F04-08` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F04 | `T-F04-09` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F04 | `T-F04-10` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F04 | `T-F04-11` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F04 | `T-F04-12` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F06 | `F06-N1` | **READY TO IMPLEMENT** | **IMPLEMENTED — VERIFICATION REQUIRED** |
| F06 | `F06-N2` | **READY TO IMPLEMENT** | **IMPLEMENTED — VERIFICATION REQUIRED** |
| F06 | `F06-N3` | **READY TO IMPLEMENT** | **PUBLISHED — NOT INTEGRATED  |
| F06 | `F06-N4` | **BLOCKED BY DECISION** | **BLOCKED — DEPENDENCY (M1)** |
| F06 | `F06-N5` | **BLOCKED BY DECISION** | **READY — UI ONLY** |
| F06 | `F06-N6` | **READY TO IMPLEMENT** | **IMPLEMENTED — VERIFICATION REQUIRED** |
| F07 | `F07-N1` | **READY TO IMPLEMENT** | **IMPLEMENTED — VERIFICATION REQUIRED** |
| F07 | `F07-N2` | **READY TO IMPLEMENT** | **IMPLEMENTED — VERIFICATION REQUIRED** |
| F07 | `F07-N3` | **BLOCKED BY DECISION** | **PARTIAL — UI READY / FUNCTION BLOCKED** |
| F07 | `F07-N4` | **BLOCKED BY DECISION** | **PARTIAL — UI READY / FUNCTION BLOCKED** |
| F07 | `F07-N5` | **BLOCKED BY DECISION** | **PARTIAL — UI READY / FUNCTION BLOCKED** |
| F07 | `F07-N6` | **BLOCKED BY DECISION** | **BLOCKED — DECISION** |
| F07 | `F07-N7` | **BLOCKED BY DECISION** | **BLOCKED — DECISION** |
| F12 | `T-F12-01` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F12 | `T-F12-02` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F12 | `T-F12-03` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F12 | `T-F12-04` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F12 | `T-F12-05` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F12 | `T-F12-06` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F12 | `T-F12-07` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F12 | `T-F12-08` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F12 | `T-F12-09` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F12 | `T-F12-10` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F12 | `T-F12-11` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F12 | `T-F12-12` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F12 | `T-F12-13` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F12 | `T-F12-14` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F13 | `F13-N1` | **READY TO IMPLEMENT** | **IMPLEMENTED — SANDBOX UNVERIFIED** |
| F13 | `F13-N2` | **READY TO IMPLEMENT** | **COMPLETE — test + CI** |
| F13 | `F13-N3` | **READY TO IMPLEMENT** | **IMPLEMENTED — VERIFICATION REQUIRED** |
| F13 | `F13-N4` | **READY TO IMPLEMENT** | **DELIVERED — DEMO ONLY** |
| F13 | `F13-N5` | **READY TO IMPLEMENT** | **PARTIAL** |
| F13 | `F13-N6` | **READY TO IMPLEMENT** | **PARTIAL** |
| F13 | `F13-N7` | **READY TO IMPLEMENT** | **PARTIAL** |
| F13 | `F13-N8` | **BLOCKED BY DECISION** | **BLOCKED — DECISION** |
| F13 | `F13-N9` | **BLOCKED BY DECISION** | **BLOCKED — DECISION** |
| F16 | `T-F16-01` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F16 | `T-F16-02` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F16 | `T-F16-03` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F16 | `T-F16-04` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F16 | `T-F16-05` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F16 | `T-F16-06` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F16 | `T-F16-07` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F16 | `T-F16-08` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F16 | `T-F16-09` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F16 | `T-F16-10` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F16 | `T-F16-11` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F16 | `T-F16-12` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F16 | `T-F16-13` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F17 | `T-F17-01` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F17 | `T-F17-02` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F17 | `T-F17-03` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F17 | `T-F17-04` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F17 | `T-F17-05` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F17 | `T-F17-06` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F17 | `T-F17-07` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F17 | `T-F17-08` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F17 | `T-F17-09` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F17 | `T-F17-10` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F17 | `T-F17-11` | **READY TO IMPLEMENT** | row documents objective, files and acceptance |
| F17 | `T-F17-12` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F17 | `T-F17-13` | **BLOCKED BY DECISION** | row marks a decision/blocker |
| F17 | `T-F17-14` | **BLOCKED BY DECISION** | row marks a decision/blocker |

Decisions (not tasks): F04 `F04-D1` · F04 `F04-D2` · F04 `F04-D3` · F12 `F12-D1` · F12 `F12-D2` · F12 `F12-D3` · F12 `F12-D4` · F16 `F16-D1` · F16 `F16-D2` · F16 `F16-D3` · F16 `F16-D4` · F16 `F16-D5` · F17 `F17-D1` · F17 `F17-D2`

## 8. Implementation blockers (exact)

| Blocker | Features | What it blocks | Owner |
|---|---|---|---|
| **C04 / R25** — paywall advertises materials/group-space limits the app does not enforce; Q14 answered "stop advertising" | F13 | the paywall screens and any F13 task touching entitlements | Saleh + M3 |
| **C08** — the paywall frames still advertise the rejected D29 Exam Boost and D30 Study-to-Unlock | F13 | paywall implementation and demo | Saleh |
| **J-10** — Tap/Apple Pay flow undecided | F13 | `123c`, `163`–`168` (published as references only) | M3 + Saleh |
| **C03** — B06/B07 canonical status (doc 03 vs doc 17) | F01 | counting them as F01 screens | Saleh |
| **D1–D5** — owner decisions | F01 | `T-F01-02`, `-B1`, `-B2`, `-B3`, `-B5` | Saleh |
| **No stable task ids** | F02, F03, F05, F08, F09, F10, F11, F14, F15 | quoting "the next task" for those features | feature owners |
| **C01 / C02** — F05 code scheme, F06 numbering drift | F05, F06 | cross-references only | docs owner |
| **F15 H06 refresh** — emoji-only, excluded | F15 | nothing functional | Saleh |
| **Runtime evidence absent** | all 17 | every "implemented" claim | all |

Rejected: **D29 Exam Boost**, **D30 Study-to-Unlock** (5 frames, no path). Deferred: **14 frames** with no documented screen id or feature (listed in the manifest).

## 9. GitHub file references — published vs local-only

| Document | Path | State |
|---|---|---|
| Design manifest | `docs/design/DESIGN-MANIFEST.json` | **local only** — new file, not committed |
| Design index | `docs/design/README.md` | **local only** |
| Design references + specs | `docs/design/f01…f17/`, `docs/design/specifications/f01…f17/` | **local only** — 292 files |
| F01 handover | `docs/handover/F01-AUTHENTICATION.md` | **modified locally** |
| Task list | `docs/13-PER-MEMBER-TASKS.md` | **modified locally** (M1 block) |
| M1 report | `docs/handover/members/M1/StudyForge-M1-Saleh-Complete-Implementation-Report.md` | **modified locally** |
| Feature handovers F02–F17 | `docs/handover/F02…F17-*.md` | **modified locally** (M06 appended) |
| Member handovers | `docs/handover/members/M1…M5-*.md` | **modified locally** |
| Master Cline prompts | `docs/handover/members/{M1,M3,M5}/*-Master-Cline-Prompt.md` | **modified locally** |
| Agent entry points | `docs/TODO-M{2,3,4,5}-*.md` | **modified locally** |
| Commit plan | `docs/design/_fresh/publication/COMMIT-PLAN.json` | **scratch only** — 325 commits |
| **Published on GitHub** | — | **nothing from this delivery is pushed yet** |

Existing GitHub assets referenced by this report (already published before this work): `docs/19`, `docs/03`, `docs/02`, `docs/09`, `docs/12`, `docs/17`, the 281 original design PNGs and the pre-existing handovers.

