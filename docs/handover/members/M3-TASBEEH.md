# M3 — Tasbeeh Saeed · `202305409`

> **Entry point for M3.** Read this first; it links to the three feature handovers and the consolidated package.
> **Identity:** `Tasbeeh Saeed <202305409@student.polytechnic.bh>` · GitHub **`Tasbeeh37`** · frame suffix `Tasbeeh_202305409`
> **Ownership and testers are copied from [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2.3 and §7 and must not be changed here. If the two disagree, doc 02 wins.**

## 1. Features

| ID | Feature | Role | My part | Handover |
|---|---|---|---|---|
| **F06** | Study Plan & Adaptive Re-planning | Implementation owner | full feature | [F06-STUDY-PLANNER.md](../F06-STUDY-PLANNER.md) |
| **F07** | Progress Tracking & Analytics | Implementation owner | full feature | [F07-PROGRESS.md](../F07-PROGRESS.md) |
| **F13** | Subscription & Payments (Tap) | Implementation owner | full feature | [F13-PAYMENTS.md](../F13-PAYMENTS.md) |
| **F15** | AI Study Companion *(advanced, co-owned)* | **Adaptation + planning layer only** — screens **H05** (`85:1053`) and **H06** (`85:1094`) | M2 owns retrieval/generation (H01–H04, H07, H08) | [F15-AI-COMPANION.md](../F15-AI-COMPANION.md) |

**Approved submission groups** ([doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2.3): **M-E** (F06 + F07) · **M-I** (F13) · **M-J** (F15, shared with M2).

## 2. Testing duties — I test other people's features

**Primary tester: F01, F11, F14.** Secondary: F12, F05.

> ⚠️ **Unresolved discrepancy — do not silently resolve.** `docs/13-PER-MEMBER-TASKS.md` §M3 says *"test logs for **F02, F08, F10, F14**"*, while [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §7 says **F01, F11, F14**. **Doc 02 is the authority** and is followed here. **The contradiction is recorded as an open decision and has not been overwritten.**

## 3. My lane

`Core/Planning/` · `Core/Progress/` · `Core/Payments/` · `Features/StudyPlan/` · `Features/Progress/` · `Features/Subscription/` · `Features/Coach/StudyPath*` · `Features/Home/SignedInHomeView.swift` · `Core/Tutor/CohortSnapshot.swift` · new files in `StudyForgeTests/` · my own contribution log and cheat sheet.

**Plus `PROJECT_WIDE=1`** (`tools/check-lane.sh:248–254`, granted 23 Nov 2026): every feature, test and doc — **permissions only, not feature ownership**. `.xcodeproj`/`.xcworkspace` remain refused. `main`/`develop` remain closed. **Merging is Saleh's alone.**

> **Note:** `docs/TODO-M3-tasbeeh.md` §8 still says *"Do not edit `docs/`"*. That line is **superseded** by `PROJECT_WIDE=1` and by [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2.1. Recorded, not yet corrected — the correction is one of the approved updates.

## 4. Where I am

| Feature | Screens canonical | Implemented | Register items | Blocks |
|---|---|---|---|---|
| F06 | 9 | 6 of 9 (no month, no grid) | **16** | the availability decision package |
| F07 | 5 (+1 supp.) | **1** | **7** | J-5…J-9 |
| F13 | 9 (+L10 frameless) | 9 (partial behaviour) | **10** | J-10, J-11, J-18, J-23 |
| F15 | 2 mine | H05 yes, H06 no | **6** | J-15…J-17, M2's stack |

**38 work items total** in my previous count, **39 now** — `F06-F` (recurring sessions) added as a **proposed, decision-gated candidate, not an approved requirement**.

## 5. Recommended order

**F06 → F07 → F13 → F15.** That priority is approved and is not to be reordered. Within F06 the availability package comes first, because capacity → placement → collision are serially dependent. **`F06-N5` (month view) and `R25` are the only two items touching no F06-availability code** — they may run in parallel *if* Saleh re-confirms R25, and are offered as **optional alternatives, never as a changed priority**.

## 6. Shared components I must reuse, not rebuild

`SFPrimaryButton`, `SFSecondaryButton`, `SFCard`, `SFHeader`, `SFErrorBanner`, `SFErrorView`, `SFEmptyStateView`, `SFLoadingView`, `SFPageDots`, `ColorTokens`, `TypeScale`, `Spacing`, `Radius`, `Layout`, `LoadState`, `AppError`, `L10n`, `AppContainer`.

**Never** a literal colour, size or padding; **never** a feature-local `.strings` catalogue; **never** a singleton.

## 7. Outstanding decisions (detail in the package report §6)

**F06:** J-1, J-2, J-3, J-4, J-12, J-13, J-20, J-21, J-22 · **F07:** J-5, J-6, J-7, J-8, J-9 · **F13:** J-10, J-11, J-18, J-23 · **F15:** J-15, J-16, J-17 · **Cross:** J-14, J-19, tester rotation.

**None may be resolved by me or by an agent.**

## 8. Consolidated package

- [**Complete Implementation Report**](M3/StudyForge-M3-Tasbeeh-Complete-Implementation-Report.md) — baseline, 39-item register, readiness, decision register, export manifest.
- [**Master Cline Prompt**](M3/StudyForge-M3-Tasbeeh-Master-Cline-Prompt.md) — the standalone agent brief.

A consolidated package **indexes** the feature handovers; it is **not** a second source of requirements. Authority order: [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) → [doc 03](../../03-SCREEN-INVENTORY.md) → [doc 19](../../19-FEATURE-MVVM-HANDOVER.md) → the feature handover → the consolidated report.

## 9. Evidence rules

Label every claim **Verified fact** · **Observed (frame)** · **Doc 03 description** · **Testing pending** · **Missing** · **Pending owner decision**. **Merged code and a green CI check do not establish runtime or end-to-end verification.** On Windows, CI is the build signal and every device, VoiceOver and RTL item is **NOT RUN**.

## 10. What "done" means for me

At least two of F06/F07/F13/F15 carry a real, tested, committed change under `202305409` · one file per commit with a Conventional subject · `check-lane.sh M3` exit 0 · nothing on `main`/`develop` · everything pushed to a `feat/Fxx-*` branch · `gh pr checks` green **quoted** · the planner still deterministic · satisfied TODO markers deleted in their own commit · my contribution log current · **and I can explain every line in the VIVA.**