# Contribution Log, `Tasbeeh Saeed` · Sprint `3`

> **This file is my individual sprint evidence.** A row goes in **within 24 hours** of each session.
> Never back-fill a whole sprint at once — it reads as fabricated and defeats the purpose.
>
> Rules (from [doc 10 §6](../../../docs/10-SPRINT-PLAN.md)):
> - one row per work session
> - every row links to evidence a marker can open
> - **never** back-fill a whole sprint at once, it reads as fabricated
>
> **Disclosure, stated up front:** this is a **retrospective, evidence-based reconstruction**, not a
> contemporaneous session log. The rows were compiled from the commit record, the PR history and the CI
> results after the Sprint. The recorded Git author dates give an ordering and a Sprint classification; they
> do **not** establish exact session times, session boundaries or hours. Hours are therefore left as `—`
> rather than estimated, and every SHA, PR state, merge commit and CI conclusion below was read from the
> repository and the GitHub API at the time of writing.

| Field | Value |
|---|---|
| **Name** | Tasbeeh Saeed |
| **Student ID** | `202305409` |
| **Sprint** | S3 |
| **Dates** | Mon 2 Nov to Sun 15 Nov 2026 |
| **My assigned tasks** | S3-M3: **F13** Tap payments — SDK, order build, Cloud Function `createCharge`, webhook verification, entitlements ([doc 10 §4](../../../docs/10-SPRINT-PLAN.md); ownership in [doc 02 §2.3](../../../docs/02-FEATURE-LIST-OWNERSHIP.md)) |

---

## What this Sprint actually contains

My Sprint 3 commits are **79**, all dated **5–8 November**, all classified `Sprint 3` by the published
[contribution ledger](../../contributions/README.md) (recorded author timestamp → UTC+03:00 against the
[doc 10 §3](../../../docs/10-SPRINT-PLAN.md) windows):

| Day | 5 Nov | 6 Nov | 7 Nov | 8 Nov | 9–15 Nov |
|---|---|---|---|---|---|
| Commits | 9 | 5 | 46 | 19 | **0** |

By type: **56 tests**, **15 code**, 4 documentation, 2 tooling, 2 mixed — 79 total. By scope:
**F06 69**, project 6, shared 2, F14 1, F09 1.

Three boundary statements, because the difference matters for assessment:

1. **No F13 implementation delivery was verified for this Sprint.** The S3-M3 scope above produced **no commit
   attributable to F13 inside the window** — the ledger contains **zero F13 rows in Sprint 3**. The only F13
   evidence in the repository for the period is the 28 Oct R25 budget-reset regression test, recorded in the
   [Sprint 2 log](../sprint-2/tasbeeh-contribution.md). No sandbox payment recording, `createCharge` function
   or function log was located. Any F13 work that falls outside the commit record is **not verified here** and
   is not claimed.
2. **No commits classified F07 or F15 were identified within the Sprint 3 window.** F07 shipped in Sprint 2.
   The F15 frames named with my student ID carry **export** dates of 25–26 November — outside every published
   Sprint window — and an export date does **not** establish when the underlying design work was created, so
   those frames are attributed to no Sprint here.
3. **The 303 commits classified `outside_verified_period` are not Sprint 3 evidence** and are not counted or
   reassigned here, including the 25–26 November exports and governance work.

Range check: the earliest Sprint 3 commit is `d359640f7` (5 Nov 13:17 +03:00) and the latest is `8421658ae`
(8 Nov), so nothing in this log is dated before 2 Nov or after 15 Nov.

---

## Work log

| Date | Feature / task ID | What I personally did | Evidence (commit / PR / file) | Hours | Blocker |
|---|---|---|---|---|---|
| 5 Nov | F06 | Rejected past study-plan deadlines in the wizard and restricted the date picker to valid dates — 2 code commits plus the validation test suite. | `d359640f7` `254ec86b6` `f5f342f52` · PR [#151](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/151) (merged 7 Nov, merge `b8242889a`, 5/5 checks green) | — | — |
| 5 Nov | F06 | Blocked study days end to end: plan-input model, planner skipping blocked weekdays, wizard validation, weekday chips on the availability step, and availability tests — 6 commits. | `634187308` `f675a012f` `f7bb0e06e` `9c2d123c5` `9d10010e5` `e42652667` · PR [#152](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/152) (merged 7 Nov, merge `b734055dd`, 5/5 green) | — | — |
| 6 Nov | F06 | Re-planning preserves session history with an exact-count refusal, plus history-preservation and progress-metric tests; one CI type-check timeout fixed by precomputing the fresh-count target. | `dccc88f75` `7738c3604` `45935f9d7` `0fa96c0d1` `ebb9232e2` · PR [#153](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/153) (merged 7 Nov, merge `462aea8fd`, 5/5 green) | — | — |
| 7 Nov | F06 | Session-reminder scheduler: a dated scheduler seam, reconciliation from the persisted plan store, production container wiring, and a pinned-clock test suite. | `c99ed1e52` `dbfd0c921` `b45d7b44d` `dd5414189` · PR [#154](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/154) (merged 7 Nov, merge `3133376ae`, 5/5 green) | — | — |
| 7 Nov | F06 | Reminder-sync test hardening on the branch: **7** cases making `pendingIdentifiers` throws explicit, **30** `try-await` correctness fixes across the reminder sync suite, and **1** final fix so the `pendingIDs` helper propagates scheduler errors. | 38 `tests` commits on `feat/F06-session-reminders-granular` · **no PR association was returned by the API** for these SHAs; **0** are reachable from `develop` · **all 38 SHAs are listed in the [appendix](#appendix-the-38-branch-only-commits)** | — | The work sat on a branch with no PR, so **no PR-level CI result exists for it** |
| 7 Nov | docs / sprint evidence | Wrote my own Sprint 1 and Sprint 2 contribution logs: the S1 exam-date session, the sprint-boundary note, the S1 summary and evidence index, and the S2 log. | `8869c4c82` `c79d32c29` `f092ab561` `85f7e0e66` · PR [#164](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/164) (**open**, 5/5 green) | — | Not merged — the S1/S2 evidence sits on a branch, not on `develop` |
| 8 Nov | F06 | Weekly availability time-blocks: grid configuration, the `TimeSlot` cell type with derived duration, canonical time blocks on `StudyPlanInput` with legacy-safe decoding, and 10 tests covering slot bounds, deduplication, round-trip encoding and untouched planner output. | `ed2624075` `c2be08883` `fdcdc0c96` `c36c5edd8` `503dc09b2` `a443379c9` `b15cb2896` `a6ecceda9` `8ea32b447` `79cc039ef` `d284ca048` `7c7f08942` `1c2b4d703` · PR [#165](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/165) (**open**, 5/5 green) | — | Not merged |
| 8 Nov | design system, CI, l10n | Shared design-system and build work on the polish branch: true-black dark surfaces with dark-by-default and persisted appearance, shared button/card/header/state views and the discard guard, an AA-contrast fix for text on primary and error fills, the L10n key registrations, and the macOS runner workflow that builds and tests every batch. | `de8375648` `2dd4f6b11` `52a8159d0` `8421658ae` `8a7d58bf5` `676f6ae1f` · PR [#167](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/167) (**open**; 3 checks green, 2 red — both reds the `Repo checks` hygiene step) | — | `Repo checks` red at its *commit hygiene (identity, message, lane)* step, pre-existing on this branch; `iOS build and test` green on both runs |

---

## Sprint summary

- **Tasks completed:** **18 commits merged into `develop`** through four reviewed PRs, all green on CI —
  F06 deadline validation ([#151](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/151)),
  blocked study days ([#152](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/152)),
  re-plan history preservation ([#153](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/153))
  and the session-reminder scheduler ([#154](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/154)),
  each merged 7 Nov. **61 further commits are published but not reachable from `develop`**, in two groups:
  **38 branch-only** commits on `feat/F06-session-reminders-granular` for which **no PR association was
  returned**, and **23 associated with the documented open PRs** — 13 on
  [#165](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/165) (availability time-blocks),
  4 on [#164](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/164) (sprint logs) and 6 on
  [#167](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/167) (design-system / CI / l10n).
- **Not delivered / not verified:** **no F13 implementation delivery was verified for this Sprint** — no SDK
  integration, `createCharge` function, webhook verification or sandbox recording was located, so F13 is
  recorded as unverified rather than partially claimed. **No commit attributable to me was identified between
  9 and 15 November**; that statement describes the commit record only and does **not** establish that no work
  occurred, and no M3 artefact for the 12 Nov prototype deadline was located. The four tester logs
  (**F02, F08, F10, F14**) and the emulator rules-test result were **not located** for S1, S2 or S3.
- **What I personally demoed at the sprint review:** — **pending M3 confirmation.** No dated S3 demo artefact
  was located in the repository, and this report does not infer one.
- **What I learned / what I'd do differently:** — **pending M3 confirmation.** This is a personal reflection;
  it is deliberately not reconstructed from the commit record.

## Limitations, stated rather than implied

- **Test implementation is not test execution.** I authored **56 test commits**; the *execution* evidence is
  the CI result recorded on each PR that carried them. Those are **historical results at the time of writing,
  not a live re-run**: 5/5 green on #151, #152, #153, #154, #164, #165, with #167's `iOS build and test` also
  green. **No PR-level CI result exists for the 38 branch-only commits** — they sat on a branch with no PR, so
  CI on other branches neither covers nor evidences them. This machine is Windows, so I could not run Xcode, a
  simulator, a device or an accessibility audit myself, and **no such verification is claimed** — see
  [doc 18](../../../docs/18-WINDOWS-CONTRIBUTING.md).
- **#167's two red entries, cause verified:** both are the same `Repo checks` workflow — one per run, push and
  pull-request synchronisation — failing at its *Commit hygiene (identity, message, lane)* step, i.e. the lane
  guard, which fails identically at the three earlier SHAs on this branch. `iOS build and test` passes on both
  runs (4m59s / 4m44s). The **PR range guard is a separate, also pre-existing item at PR level**; the two are
  not claimed to share a cause.
- **61 of the 79 commits are not reachable from `develop`; none are on `main`.** Reachability is integration
  evidence only, not proof of runtime correctness.
- **14 of the 79 commits carry the historical address `202300549@student.polytechnic.bh`.** They are mine. The
  [attribution audit](../../contributions/M3-Tasbeeh-attribution-audit.md) documents the discrepancy and the
  `.mailmap` mapping to my canonical identity; **the mechanism that caused the incorrect email remains
  unknown**, and no history or `.mailmap` entry was altered.
- **Hours and session times are not recorded**, and the recorded author timestamps do not establish them.

## Evidence index

| Type | Link |
|---|---|
| Merged PRs I authored | [#151](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/151) · [#152](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/152) · [#153](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/153) · [#154](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/154) — all merged 7 Nov 2026 |
| Open PRs carrying my commits | [#165](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/165) (availability time-blocks) · [#164](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/164) (S1/S2 logs) · [#167](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/167) (polish branch) |
| Branch-only work | `feat/F06-session-reminders-granular` — 38 commits, `f63f41c7b`…`0743dfab0`, no PR association returned |
| Not my delivery | [#166](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/166) is M2/M4's F09 work; 18 of my committed SHAs are simply present on its branch — I claim no F09 delivery, and its CI is not evidence for my work |
| CI evidence (historical) | 5/5 green on #151 #152 #153 #154 #164 #165; #167: 3 green / 2 red, both reds being the same `Repo checks` hygiene step, with `iOS build and test` green on both runs. **The 38 branch-only commits have no PR-level CI at all** |
| Published attribution evidence | [`research/contributions/`](../../contributions/README.md) — these 79 commits in the ledger; [attribution audit](../../contributions/M3-Tasbeeh-attribution-audit.md) |
| Hand-written commits | No `hand:`-tagged commit was located (`git log --all --author="Tasbeeh" --grep="hand:"` → empty) — **not verified** |
| Test logs (F02, F08, F10, F14) | — **not located** for S1, S2 or S3 |
| Sprint review recording / screenshots | — **not located** for S1, S2 or S3 |
| Figma frames named `Tasbeeh_202305409` | — **no frame export dated inside the Sprint 3 window was located**; the F15/F16/F17 exports carry 25–26 Nov 2026 dates, and an export date does not date the underlying design work |

## Appendix: the 38 branch-only commits

All 38 are `tests` commits dated 7 Nov 2026, published only on
`feat/F06-session-reminders-granular`, with **no PR association returned** and **0** reachable from
`develop`. Listed so that every one of the 79 Sprint 3 commits is individually traceable without
duplicating the ledger:

```
f63f41c7b a18319ea1 85456070f f0358c95c f0ea437e6 f17d71875 54a86e4a4 94bc7ed49 7ef0e747e d0336ece7
eac6a9747 937cb040a fbee376af 049fa1ce6 60a649579 daea282d9 7e3dcc273 186f50cb0 4dd9317b0 e46e4e977
01f1fe8b2 3ccca69d1 3a5030437 012dd0bcd 5e414b2cb 68b257b87 75b1b2823 84db09c0a 7460b6b96 9f77f2730
814ac3013 212f15a23 f9d690b3e 3101c75fd ac9bef8dc 5da81a0aa a2a9d50b2 0743dfab0
```

## Honesty check, answer these before submitting

- [ ] Could I explain **every line** of what I claim to have done, if asked to open the file?
- [ ] Does my evidence appear **throughout** the sprint, not clustered on the last day? — *the commit record falls on 5–8 Nov only; the personal answer is pending M3 confirmation*
- [ ] Did I actually **demo** my own work at the review, rather than describing it?
- [ ] Is there at least one piece of work I did **without** an AI tool?
