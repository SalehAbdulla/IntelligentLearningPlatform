# M1 — Saleh · Repository Owner & Feature Lead

> **Owns:** **F01** Authentication & Onboarding · **F11** Tutor Content Studio · **F14** Notifications & Settings
> **Standard:** [doc 19](../../19-FEATURE-MVVM-HANDOVER.md) · **Ownership:** [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2, §4 · **Index:** [README](../README.md)
> **Status:** 🟡 Handover Prepared — F01 published earlier; F11 and F14 written now; **runtime verification NOT RUN** for all three.

## 1. Feature files

| Feature | Handover | Screens | Tester |
|---|---|---|---|
| **F01** | **[F01-AUTHENTICATION.md](../F01-AUTHENTICATION.md)** — existing, **reused, not rewritten** (M14 evidence corrected) | 15 (A01–A10, B01–B04, M14) | M3 |
| **F11** | **[F11-TUTOR.md](../F11-TUTOR.md)** — new | 10 + J07b variant | M3 |
| **F14** | **[F14-NOTIFICATIONS-SETTINGS.md](../F14-NOTIFICATIONS-SETTINGS.md)** — new | 9 + M14 seam (F01-owned) | M3 |

### 1.1 Consolidated implementation package

| Document | What it is | Use it for |
|---|---|---|
| [**Complete Implementation Report**](M1/StudyForge-M1-Saleh-Complete-Implementation-Report.md) | Sections 0–15: requirements, source-file inventories, **35 screen specifications**, **65 design references**, the F11 historical Studio evaluation, cross-feature dependency matrix, consolidated decision register, six-wave roadmap, testing matrix and the macOS/Xcode/Git guide | The full implementation handover for F01, F11 and F14 |
| [**Master Cline Prompt**](M1/StudyForge-M1-Saleh-Master-Cline-Prompt.md) | The prompt to paste into a fresh Cline task: read-only preflight, context-efficient report use, approval gates, and the first-response contract with an explicit STOP | Starting and resuming an implementation session |

**How to use them.** Open the report at **§15** — it is the map, not a briefing. Read only the section for the task in hand, then paste the master prompt into a fresh Cline task. Both files are repository-relative: clone the repository, open them in place, and nothing depends on a local temporary folder or another member's machine.

**Authority order.** The package **indexes** the feature handovers above; it does **not** replace them and is **not** a second source of requirements. When sources disagree: `docs/02` (ownership) → `docs/03` (screen behaviour) → `docs/19` (structure) → the feature handover → the report (consolidated planning only). The snapshot it measures (`234a398`) is **historical evidence**, not a guarantee of the current integration baseline — re-verify the repository before planning.

**Status.** Documentation coverage is **35 screens / 65 design references**. **Runtime verification is NOT RUN** for F01, F11 and F14, and **35 consolidated decisions remain pending**.

## 2. Verified ownership and access

Implementation owner of F01/F11/F14 = **M1** (`docs/02` line 42; `docs/13` line 39). **Design authorship is not the same thing:** F11's J-frames **and its historical code** are **M2 Mohammed's** (pre-reassignment); F01/F14 frames are M1's. **M1 and M3 may edit any file** (`docs/02` line 68); M1 also holds `OWNER_MODE=1` and is the **sole merger** — but `tools/commit.sh` still refuses `main`/`develop` without `--owner`, and **no merge happens in a handover task**.

## 3. Tester duties (yours, `docs/02` §4)

| Feature you test | Owner | Handover |
|---|---|---|
| **F03** Summary | M2 | [F03-SUMMARIES.md](../F03-SUMMARIES.md) |
| **F05** Quizzes | M2 | [F05-QUIZZES.md](../F05-QUIZZES.md) |
| **F08** Shared folders | M4 | [F08-FOLDERS.md](../F08-FOLDERS.md) |
| **F09** Group spaces | M4 | [F09-GROUPS.md](../F09-GROUPS.md) |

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
