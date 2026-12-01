# TODO — Saleh Abdulla · M1 · `202300540`

> **Your entry point for the 1 December 2026 allocation.** Hub: [TEAM-ALLOCATION-2026-12-01](TEAM-ALLOCATION-2026-12-01.md)
> · Member handover: [M1-SALEH](handover/members/M1-SALEH.md) · Consolidated package: [`handover/members/M1/`](handover/members/M1/)
> · Rules: [doc 24](24-PROJECT-RULES.md) · Git: [doc 12](12-GIT-WORKFLOW.md) · Contributing: [CONTRIBUTING](../CONTRIBUTING.md)
>
> **Requirements are not duplicated here.** Each feature's acceptance criteria, states, tests and pass/fail
> scenarios live in its handover (§9), which is the single authority.

---

## 1. Assigned features

| F | Official name | Handover (canonical) |
|---|---|---|
| **F01** | Authentication & Role-Based Onboarding | [F01-AUTHENTICATION](handover/F01-AUTHENTICATION.md) |
| **F02** | Material Upload & Course Library | [F02-LIBRARY](handover/F02-LIBRARY.md) |
| **F14** | Notifications & Reminders | [F14-NOTIFICATIONS-SETTINGS](handover/F14-NOTIFICATIONS-SETTINGS.md) |

## 2. Assigned development group

**M-A** = F01 + F02 + F14. ⚠️ **You hold one development group**, whereas the earlier convention was two per
member. This is **disclosed, not hidden**: your three features still meet the rubric's *"at least two features"*
clause. The convention conflict is recorded in [doc 02 §2.3.1](02-FEATURE-LIST-OWNERSHIP.md) and
[doc 25 §8](25-OWNERSHIP-TRANSITION-2026-12-01.md) and **needs a tutor/team-leader decision** — not an exemption.

## 3. Assigned testing groups

**M-F** = F08, F09 · **M-H** = F05, F17 — **four features, none of them yours.**

> **⚠️ Authorship-independence caveat — read before claiming these as independent tests.** You authored **10 of
> 10** F08 commits (sole author), **22** F09, **17** F05 and **2** F17. You satisfy the *ownership* test (you own
> none of the four) but **not an authorship test**. F05/F08/F09 were already conflicted before 1 Dec; **F17 is
> new**. Disclosed in [doc 02 §7.1](02-FEATURE-LIST-OWNERSHIP.md). Existing logs
> `research/testing/F03-saleh.md`, `F07-saleh.md`, `F09-saleh.md`, `F15-saleh.md` are **historical evidence, not
> retitled**; **F05 and F08 logs do not yet exist**. Whether a substitute reviewer is required is for the tutor
> and team leader — **no reviewer was appointed**.

## 4. Existing code and tests to reuse

| F | Write nothing that already exists |
|---|---|
| F01 | `Features/Auth`, `Onboarding`, `ProfileSetup` (56 commits, yours). **`SFPageDots` already implements the A02–A04 indicators** — verify, do not rebuild. The A03 diagram is `SFPipelineDiagram`; **do not build a second one** |
| **F02** | `Features/Library` + `Core/Materials` — **your own 21 commits** (3 by M2). `ImportMaterialViewModel`, `TextExtractor`, `FileMaterialStore`, `MaterialLibraryView` all exist. `T-F02-01` (import) and `T-F02-02` (list) are **merged** |
| F14 | `Features/Notifications` (16 commits). `SettingsView`, `NotificationInboxView`, `NotificationPermissionView` exist |

## 5. Existing branches and PRs

| Branch / PR | State |
|---|---|
| `feat/ios-native-polish` | **PR #167 open** → `develop` (901 commits ahead; carries this allocation documentation) |
| `feat/F05-Quiz-Generation` **#170** | open, base `main`, **Mohammed's** — F05 is now M5's to continue; **do not retarget** |
| `feat/F04-Tech-Architecture-Cost` **#169** | open, base `main`, Mohammed's |
| `feat/F15-Study-Companion` **#168**, `feat/F15-companion` **#171** | open, base `main`, Mohammed's |
| `feat/F09-group-revision-spaces` **#166** | open, Shahad's |
| `docs/M3-sprint-1-2-contribution-evidence` **#164** | open |
| `chore/lane-1dec-allocation` **#173** | open → `develop`, **yours to review and merge** |

**You are the sole merger.** `develop` requires one approving review. **Never** retarget or close another
member's PR as part of this allocation.

## 6. Remaining actionable tasks

| F | Task | Detail |
|---|---|---|
| F01 | `T-F01-01` · **M14 sign-out confirmation** | `SettingsView.swift` calls `signOut()` directly. Add a destructive `confirmationDialog`; **Cancel performs no call**; keep `isSigningOut`. *Pass:* tap → dialog, Cancel keeps the session |
| F01 | `T-F01-06` · guard test | Extend `AuthViewModelTests` so a role/plan field cannot be reintroduced silently |
| F01 | `T-F01-02` / `T-F01-04` · **docs-only records** | A01 splash dots: record remove-or-keep. A03 diagram: record the light arrangement as the approved adaptation. **No Swift changes either way** |
| **F02** | text viewer · filter/action sheets · compression policy | **A PDFKit viewer is not feasible** — no file survives import (C10). A **text** viewer over `Material.text` + `PageMarker` is |
| F14 | `T-F14-03` · B10–B13 settings | **partially ready** — the B10–B13 feature-tag assignment is unresolved ([doc 17 §6](17-FIGMA-FEATURE-MAP.md)) |
| F14 | `T-F14-04` · account / subscription row | **partially ready** — cross-feature with F13 (`R25`/`C04` paywall limits) |
| — | **Review and merge #173** | Restores the corrected lane guard for everyone — see [TEAM-ALLOCATION §6](TEAM-ALLOCATION-2026-12-01.md) |

## 7. Blocked tasks and required decisions

| # | Blocked item | Needs |
|---|---|---|
| B1 | `T-F01-B1` legal links | Terms/Privacy documents must exist. Until then the copy says they are unavailable |
| B2 | `T-F01-B2` privacy wording | A ruling on the policy — `Core/AI/AIRouter` falls through to cloud tiers, so "never uploaded" is unsupported |
| B3 | `T-F01-B3` offline-copies control | Ships only with a real capability, or is omitted |
| B4 | `T-F01-B4` B02–B04 integration | **Blocked on F07 `B05`** (M3's screen) |
| B5 | `T-F01-B5` light-mode sign-off | Every screen needs a stated light position |
| F02-1 | `T-F02-03` viewer scope | **`F02-DC1`** owner decision |
| F02-2 | `T-F02-04` compression policy | Decision, then align the code path |

**Do not start a blocked task.** Record the decision and move on.

## 8. Figma screen references

| F | Frames | Exports |
|---|---|---|
| F01 | A01–A10, B01–B04, M14 — **52 design references** | `docs/design/f01/` |
| F02 | C01–C11 — 11 dark + 10 archived light | `docs/design/f02/` — **all 21 drawn by M4**, named `Shahad_202305767` |
| F14 | B08, B09, M01, M02, M06, B10–B13 — 13 exports | `docs/design/f14/` |

Figma file `uzTHnydXGeZSmImS5k2cLv`. **Frame suffix = who drew it, never who owns it** ([doc 03 §1](03-SCREEN-INVENTORY.md)). **Do not rename any frame.**

## 9. Acceptance criteria

**In the handovers, not here.** [F01 §15–§16](handover/F01-AUTHENTICATION.md) · [F02 §3a](handover/F02-LIBRARY.md) ·
[F14 §6, §9](handover/F14-NOTIFICATIONS-SETTINGS.md). Each states a pass **and** a fail state per screen.

## 10. Required verification

1. Pass scenario **and** fail scenario, per screen.
2. Screenshot both appearances (dark + light) where the frame exists.
3. `bash tools/check-lane.sh owner` → must end **VERDICT: lane OK**.
4. `python tools/verify-docs.py` — **note:** it currently reports broken links **only inside the untracked
   `docs/design/_fresh/` scratch tree**; keep that tree untracked.
5. Test log in `research/testing/` for **each feature you test** (F08, F09, F05, F17).

## 11. Recommended implementation order

1. **Review and merge #173** — it unblocks M5 on F05/F12/F16 and is the whole team's guard.
2. `T-F01-01` sign-out dialog (small, self-contained, real user-facing defect).
3. `T-F01-06` guard test (protects a shipped invariant).
4. F02 text viewer — the largest remaining gap in your own features.
5. F14 `T-F14-03`/`04` as decisions land.
6. **Then testing:** F08 → F09 → F05 → F17, writing each log as you go.

## 12. Branch workflow

```bash
git config --local user.name  "Saleh Abdulla"
git config --local user.email "202300540@student.polytechnic.bh"

git switch develop && git pull
bash tools/new-branch.sh feat/F02-text-viewer     # feat/Fxx-short-slug
bash tools/check-lane.sh owner                    # before writing
bash tools/commit.sh <one-file> "feat(F02): add the text viewer over Material.text"
gh pr create --base develop --fill                # same day
```

- **One file per commit.** Never `git add .` — 33 untracked entries exist, including 30 stray root files and the
  `docs/design/_fresh/` scratch tree.
- **Never** commit to `main`/`develop` outside the owner-hotfix path, and **never** force-push.
- `--allow-protected` exists for owner hotfixes only — **not** for routine work.

