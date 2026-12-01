# M1 — Saleh · Repository Owner & Feature Lead

> **Owns (from 1 Dec 2026):** **F01** Authentication & Onboarding · **F02** Material Upload & Course Library · **F14** Notifications & Settings — group **M-A**
> **Independent testing (from 1 Dec 2026):** **M-F** (F08, F09) and **M-H** (F05, F17)
> **Standard:** [doc 19](../../19-FEATURE-MVVM-HANDOVER.md) · **Ownership:** [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2, §4 · **Index:** [README](../README.md)
> **Registers:** decision status in [doc 20](../../20-DECISION-REGISTER.md) · feature seams in [doc 21](../../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Status:** 🟡 Handover Prepared — **runtime verification NOT RUN** for all three features.
>
> **Changed 1 Dec 2026.** **F11 moved to M2** and **F02 returned to you** — see the
> [transition record](../../25-OWNERSHIP-TRANSITION-2026-12-01.md) §3–§4. **F11's code is predominantly M2's
> (124 commits) with your 38**; handing it over means *not* continuing to edit it, not disowning those commits.
> F02's code is **yours already (21 commits)**, so nothing is new except the responsibility and the remaining work.

## 1. Feature files

| Feature | Handover | Screens | Tester |
|---|---|---|---|
| **F01** | **[F01-AUTHENTICATION.md](../F01-AUTHENTICATION.md)** — existing, **reused, not rewritten** (M14 evidence corrected) | 15 (A01–A10, B01–B04, M14) | M3 Tasbeeh |
| **F02** | **[F02-LIBRARY.md](../F02-LIBRARY.md)** — **returned to you 1 Dec 2026**; 11 technical specs, C10 storage finding | 11 (C01–C11) | M3 Tasbeeh |
| **F14** | **[F14-NOTIFICATIONS-SETTINGS.md](../F14-NOTIFICATIONS-SETTINGS.md)** — new | 9 + M14 seam (F01-owned) | M3 Tasbeeh |

> **F11 is no longer in this package.** It moved to **M2 Mohammed** on 1 Dec 2026 along with its
> [handover](../F11-TUTOR.md); its historical integration note is preserved below in §4 as a record of the
> work, not as a task list. **Your 38 F11 commits remain yours.**

**F02 — what you inherit and what is left (do not rebuild):**

| Item | State |
|---|---|
| Existing code | `Features/Library` + `Core/Materials` — **your own 21 commits** (3 by M2). `ImportMaterialViewModel`, `TextExtractor`, `FileMaterialStore`, `MaterialLibraryView` + view model all exist |
| Already working | import pipeline (`T-F02-01`) and course library list (`T-F02-02`) |
| Must not repeat | Those two tasks are **done** — verify, do not rewrite |
| Remaining | **I05-style gaps:** viewer sheet, filter/action sheets, compression policy |
| Blocked | `T-F02-03` (owner decision on viewer scope — card `F02-DC1`) and `T-F02-04` (compression policy decision) |
| Design | **C10 viewer direction was withdrawn** (no file survives import) — a PDFKit viewer is not feasible; a **text** viewer over `Material.text` + `PageMarker` is |
| Frames | `docs/design/f02/` — **21 PNGs**, all drawn by **M4** and named for her. **Do not rename them** |
| Tests | No dedicated F02 suite identified — noted as a gap, not a claim of coverage |

### 1.1 Consolidated implementation package

| Document | What it is | Use it for |
|---|---|---|
| [**Complete Implementation Report**](M1/StudyForge-M1-Saleh-Complete-Implementation-Report.md) | Sections 0–15: requirements, source-file inventories, **35 screen specifications**, **65 design references**, the F11 historical Studio evaluation, cross-feature dependency matrix, consolidated decision register, six-wave roadmap, testing matrix and the macOS/Xcode/Git guide | The full implementation handover for F01, F11 and F14 |
| [**Master Cline Prompt**](M1/StudyForge-M1-Saleh-Master-Cline-Prompt.md) | The prompt to paste into a fresh Cline task: read-only preflight, context-efficient report use, approval gates, and the first-response contract with an explicit STOP | Starting and resuming an implementation session |

**How to use them.** Open the report at **§15** — it is the map, not a briefing. Read only the section for the task in hand, then paste the master prompt into a fresh Cline task. Both files are repository-relative: clone the repository, open them in place, and nothing depends on a local temporary folder or another member's machine.

**Authority order.** The package **indexes** the feature handovers above; it does **not** replace them and is **not** a second source of requirements. When sources disagree: `docs/02` (ownership) → `docs/03` (screen behaviour) → `docs/19` (structure) → the feature handover → the report (consolidated planning only). The snapshot it measures (`234a398`) is **historical evidence**, not a guarantee of the current integration baseline — re-verify the repository before planning.

**Status.** Documentation coverage is **35 screens / 65 design references**. **Runtime verification is NOT RUN** for F01, F11 and F14, and **35 consolidated decisions remain pending**.

## 2. Verified ownership and access

Implementation owner from 1 Dec 2026: **F01, F02, F14 = M1** ([doc 02 §2.3](../../02-FEATURE-LIST-OWNERSHIP.md); [doc 13](../../13-PER-MEMBER-TASKS.md)). **Design authorship is not the same thing:** F02's 21 frames are **M4 Shahad's**; F11's J-frames **and its historical code** are **M2 Mohammed's** (124 of its 162 commits); F01/F14 frames are M1's. **M1 and M3 may edit any file** ([doc 02 §2.1](../../02-FEATURE-LIST-OWNERSHIP.md)); M1 also holds `OWNER_MODE=1` and is the **sole merger** — but `tools/commit.sh` still refuses `main`/`develop` without `--owner`, and **no merge happens in a handover task**. **Feature assignment changed nothing about your repository access** ([doc 24](../../24-PROJECT-RULES.md) `OWN-13`).

## 3. Tester duties (yours, `docs/02` §7)

**Your two testing groups are M-F and M-H** — four features, none of them yours:

| Feature you test | Group | Owner | Handover |
|---|---|---|---|
| **F08** Shared folders | M-F | M4 Shahad | [F08-FOLDERS.md](../F08-FOLDERS.md) |
| **F09** Group spaces | M-F | M4 Shahad | [F09-GROUPS.md](../F09-GROUPS.md) |
| **F05** Quizzes | M-H | **M5 Fatema** *(was yours to develop; now hers to own)* | [F05-QUIZZES.md](../F05-QUIZZES.md) |
| **F17** Active Recall Space | M-H | M5 Fatema | [F17-RECALL.md](../F17-RECALL.md) |

> **⚠️ Authorship-independence caveat — read before claiming these as independent tests.** You authored
> **10 of 10** F08 commits (sole author), **22** F09 commits, **17** F05 commits and **2** F17 commits. So you
> meet the *ownership* test (you do not own any of the four) but **not an authorship test**. F05/F08/F09 were
> already conflicted before 1 Dec; **F17 is new**. Disclosed in [doc 02 §7.1](../../02-FEATURE-LIST-OWNERSHIP.md).
> Existing logs `F03-saleh.md`, `F07-saleh.md`, `F09-saleh.md`, `F15-saleh.md` are **preserved historical
> evidence** and are not retitled — note that **F05 and F08 logs do not yet exist**.
> Whether the assessment requires a substitute reviewer here is for the tutor and team leader; **no reviewer was
> appointed and no assignment changed**.

## 4. Historical F11 integration

M2's historical F11 work is preserved in **PR #168 (`c68c941`)**: 41 `Features/Tutor` files versus 13 in the inspected baseline at `36e6a2e`. The studio graph is **internally connected but application-unreachable** because its root has no non-preview application entry point. `TutorDashboardView` remains the reachable baseline. Reuse existing work if adopted after integration; do not recreate or reattribute it. Canonical architecture and PR integration remain Saleh's decisions. Do not rebase, re-target or modify historical PRs without explicit approval.

## 5. Recommended sequence and dependencies

1 **F14 M14 confirmation** (smallest, closes a real defect) → 2 F14 permission-denied + inbox polish → 3 **F11 decision** (§F11 §7) → 4 F11 screens (reuse #168 where adopted) → 5 F01 residuals (A01 dots, A04 wording, A05 legal — F01 §13).

Dependencies: F01 session/role → F11 gating · F02 materials → J05 · F03/F05 output → J06/J07 · F13 → F14 subscription row + B12 limits · F09 → F14 "Group activity".

## 6. Pending decisions

F11: studio-vs-baseline; wiring it; J06 source; J08 delivery; Arabic copy ownership. F14: B10–B13 ownership; screens-vs-sections; M14 scope; 130/131 nature; in-app language switch. F01: existing D1–D5. Cross-cutting: PR #168–#170 base branch and de-stacking.

## 7. macOS/Xcode responsibilities

You are responsible for coordinating the required macOS/Xcode verification and evidence: `xcodebuild` build, affected suites, and **Dark / Light / Arabic RTL / VoiceOver / AX5** screenshots per handover step 9. On this Windows host those are **NOT RUN** — never report them as passing. File evidence in `research/testing/`.

## 8. Master Cline prompt (self-contained)

> You are working on StudyForge (IntelligentLearningPlatform, SwiftUI, Feature-Based MVVM) as M1 Saleh, repository owner and feature lead. Your features are F01 (docs/handover/F01-AUTHENTICATION.md), F11 (docs/handover/F11-TUTOR.md) and F14 (docs/handover/F14-NOTIFICATIONS-SETTINGS.md); design references live in docs/design/f01, f11 and f14; the shared standard is docs/19-FEATURE-MVVM-HANDOVER.md.
>
> 1. Verify the repository before anything else: confirm the repository root, the origin remote, the approved feature branch for this task, the HEAD SHA, the worktree state and the local versus remote status. Do not assume the branch; the handover branch and any future implementation branch are different things, and the counts and PR heads recorded in this file are dated audit snapshots, not permanent facts.
> 2. Read the one feature handover in scope, docs/19 sections 1 to 5, and the exported frames for that feature.
> 3. Audit the current implementation and any relevant unmerged work: list what already satisfies each acceptance criterion before proposing anything. For F11, the Tutor Studio graph is internally connected but application-unreachable at c68c941 because its root has no non-preview entry point; TutorDashboardView is the reachable baseline. Preserve Mohammed historical authorship.
> 4. Identify the owner decisions that block this work and obtain explicit implementation-scope approval before editing anything.
> 5. Map the existing files to Features/<Feature>/Views, ViewModels, Services and Models, or to Core, without unauthorized physical moves and without touching project.pbxproj. Do not create wrapper services that have no responsibility.
> 6. Implement only the approved gaps, reusing existing services and AppContainer.
> 7. Verify navigation, business rules, permissions and the applicable loading, empty, error and success states. UI role gating is not server authorization.
> 8. Verify VoiceOver, Dynamic Type to AX5, Dark and Light, localisation and Arabic RTL where the environment allows.
> 9. Run the available build, the affected tests and the static checks; report the actual results verbatim and mark unavailable checks NOT RUN. Do not claim runtime evidence you did not produce.
> 10. Produce a detailed changes report with the exact diff, then stop for explicit commit approval. Push and PR each require separate explicit approval, and protected branches are never pushed directly.
>
> Standing rules: one file per commit; M1 and M3 hold repository-wide edit access; Saleh alone merges; historical contributions are preserved; D29 Exam Boost and D30 Study-to-Unlock remain excluded; the recommended order in section 5 is advisory, not authorization.

---

## Sprint plan — 29 November → 5 December 2026 (final submission 5 Dec)

> **You start implementing today.** The deadline is the submission date, not the start date. Everything below is
> grounded in existing documents and existing code; **nothing here asks you to rebuild working code**
> (`OWN-19`, `TASK-15`).

**Your features (doc 02 §2, authoritative): F01 · F11 · F14.** Testing: F03, F05, F08, F09.

| # | Work | Existing id / reference | Reuse (do not recreate) | Decision state |
|---|---|---|---|---|
| 1 | **M14 sign-out confirmation** — highest value, smallest change | `T-F01-01` (F01 §14) | `SettingsView` already calls `signOut()`; add a `confirmationDialog`, keep `isSigningOut` | none — **start now** |
| 2 | Sign-up guard test: a role or plan field cannot be reintroduced | `T-F01-06` | `AuthViewModelTests` | none — **start now** |
| 3 | Session restoration evidence: cold start, background→foreground, sign-out clears session **and** `profileStatus` | `T-F01-07` | `AuthService`, `ProfileStatus` | none |
| 4 | F14 inbox + permission states | F14 §2/§8/§9 | `NotificationInboxView`, `NotificationPermissionView` | none |
| 5 | F14 settings rows that lead somewhere real | F14 §8 | `SettingsView`, `Appearance` | `B10–B13` tag **CONFLICTING** (`PRIV-9`) |
| 6 | **Privacy-mode rows** — describe, do not choose a default | F14 §11 `PRIV-1…PRIV-10` | `SettingsView` | **U4 default is OPEN** — do not hard-code |
| 7 | F11: verify **J02** before extending it | F11 §10 ("unverified — PR #168 only") | `TutorDashboardView`, `ReviewQueueView` | verify first |
| 8 | F11 review queue: approve / edit / reject **with a recorded reason** | F11 §5/§10 | `ReviewQueueViewModel` | bulk approval eligibility **U7 pending**; single decisions unblocked |
| 9 | F11 course editor validation (end-before-start refused) | F11 §5 | `CourseEditorView(Model)` | enrolment change **U6 pending** |

**Daily objectives**

| Date | Deliverable |
|---|---|
| **29 Nov** | items 1 and 2 committed, one file per commit; contribution-log row |
| **30 Nov** | items 3 and 4; `bash tools/check-lane.sh M1` clean |
| **1 Dec** | item 5 + item 6 rows described (not implemented against a default) |
| **2 Dec** | items 7 and 8 — J02 verified **in writing** before any extension |
| **3 Dec** | item 9 + fix whatever items 1–8 broke; test output pasted |
| **4 Dec** | screenshots, Arabic RTL pass, AX5 pass, demo rehearsal |
| **5 Dec** | submit |

**Dependencies you must coordinate:** F01's `B02/B03/B04` answers feed **F03 (M2)** and **F06 (M3)** — confirm the stored shapes with them before changing a field. F11 shows mastery from **F05/F07 (M2/M3)**; do not compute it. F14 hosts the **M14 seam** whose semantics are F01's.

**Pass/fail you must be able to demonstrate:** tap sign-out → dialog appears, Cancel keeps the session · cold start restores a session with no login flash · permission-denied shows guidance and does **not** re-prompt · a rejection records exactly one reason · an invalid date range is refused **before** the write.

**Genuine evidence only:** one commit per file with a Conventional message, a contribution-log row per session with hashes, and pasted `xcodebuild`/test output. **A Figma prototype is not evidence of app behaviour** (`TRACE-10`).

**Outside this sprint:** F11 cohort progress detail, gradebook export polish, F01 `A05` legal links (**blocked** until the documents exist), `A04` privacy wording (**blocked** on the routing decision).

---

## Design synchronization (M06) — start here

> Appended by the design-sync pass; nothing above changed. This block tells you where the **verified** design
> references for your features live, so a fresh Cline session can start from the repository alone.

| Feature | Verified refs | New frames | Specifications | Handover |
|---|---|---|---|---|
| F01 | 37 | 22 | `docs/design/specifications/f01/` | [F01-AUTHENTICATION](../F01-AUTHENTICATION.md) |
| F11 | 11 | 0 | `docs/design/specifications/f11/` | [F11-TUTOR](../F11-TUTOR.md) |
| F14 | 9 | 0 | `docs/design/specifications/f14/` | [F14-NOTIFICATIONS-SETTINGS](../F14-NOTIFICATIONS-SETTINGS.md) |

**Read these two first, then the handover section named "Verified design synchronization (M06)":**

- [`docs/design/DESIGN-MANIFEST.json`](../../design/DESIGN-MANIFEST.json) — feature → screen → node id → deep link
  → PNG → specification → approval status → conflicts.
- [`docs/design/README.md`](../../design/README.md) — naming conventions, approval semantics, what is **not** published.

**Unchanged and still binding:** your feature lane, your tester assignment and your documented tasks. Design
extraction is **not** approval; D29/D30 stay rejected; a frame that contradicts an approved requirement is listed
as *Figma Update Required* and the requirement wins.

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

Authority: [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../../IMPLEMENTATION-READINESS-2026-11-29.md) §3. **Assigned features (M1):** F01, F11, F14 — per the authoritative ownership table (doc 02). **Queue items you own:** 0 of the ten. **Implementation order:** F01 → F11 → F14 → team-wide decisions.

Readiness counts (refs / indexed files / pending approvals): F01 37/47/37 · F11 21/32/21 · F14 9/17/9.

**Do not read** a missing `TODO`, an existing screen, or a green build as completion. The proposed F02/F11/F12 reassignments remain **inactive**; D29 Exam Boost and D30 Study-to-Unlock remain **rejected**; task identifiers in `docs/23` remain **provisional**. For M3 the order above is mandatory: F06 → F07 → F13 → shared F15.

**Actionable breakdown:** the per-feature Tasks/Subtasks/Parts view is [`docs/IMPLEMENTATION-TASKS-2026-11-29.md`](../../IMPLEMENTATION-TASKS-2026-11-29.md) — it names provisional
`docs/23` identifiers where they exist, describes the rest without inventing IDs, and points at the handover

## Requirement-level registers (2026-11-30) — open these first

Each of your features now carries an **Implementation register** that states what exists, what is missing, what must be
preserved and what the pass/fail is — read it **before** the sprint table below, because it is the section that answers
"what do I actually have to build?".

| Feature | Register | In one line |
|---|---|---|
| **F01** | `F01-AUTHENTICATION.md` **§24** | `T-F01-01` is **PARTIAL** — the sign-out control exists, the **confirmation dialog does not**, and `try? await signOut()` swallows the failure; `T-F01-06`'s production rule holds but the **guard test is unverified**; `T-F01-07`'s `AuthState.unknown` mechanism exists — check `RootView` before adding anything |
| **F11** | `F11-TUTOR.md` **§14** | the review queue's **bulk approve is already implemented with a confirmation summary** (`U7` still governs eligibility); `J07`'s mandatory reject reason is implemented; `J03`'s **end-before-start validation must be confirmed in `draftCourse()`**; **10 of 21 references are `sample`** — one screen each, not one view each |
| **F14** | `F14-NOTIFICATIONS-SETTINGS.md` **§13** | appearance is **implemented at the root**: `AppAppearance.default = .dark`, persisted at `studyforge.appearance`, `RootView:172` applies it, `system → nil`. Quiet hours exist as **mechanism**; the **policy** is `J-19`, open. `U4` forbids choosing a privacy default |

**Rules unchanged and not negotiable:** ownership (`docs/02` §2.3), the 68 rules (`docs/24`), existing identifiers,
your tester rotation, `D29`/`D30` rejected, `PROJECT_EDITS` — M1 and M3 keep repository-wide editing access; **you alone
merge**. Nothing in these registers authorises recreating working code (`OWN-19`, `TASK-15`).
section holding each acceptance criterion.
