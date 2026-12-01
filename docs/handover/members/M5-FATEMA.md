# M5 · Fatema Ghareeb (`202304804`) — member handover

> **You own four features (F05, F12, F16, F17) and test two groups (M-D, M-E — three features).** Everything below is copied from [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2.3 and §7 and must not diverge from it: if the two disagree, **doc 02 wins**.
>
> **Changed 1 Dec 2026.** **F04 moved to M2 Mohammed** and **F05 was transferred to you.** You authored **0 F04
> commits**, so nothing of yours is displaced. See the [transition record](../../25-OWNERSHIP-TRANSITION-2026-12-01.md) §3–§4 — and read **§1.2 below before touching F05**.
> **Your consolidated package:** [`members/M5/`](M5/) — [Complete Implementation Report](M5/StudyForge-M5-Fatema-Complete-Implementation-Report.md) · [Master Cline Prompt](M5/StudyForge-M5-Fatema-Master-Cline-Prompt.md). The package **indexes** the feature handovers; it is not a second source of requirements.
> **Snapshot these files describe:** branch `feat/ios-native-polish` · HEAD `bff775900637e96865f81acb5a1467b263131aaf`.
> **Status of all four features:** 🟡 **Handover Prepared — runtime NOT RUN.**
> **Registers:** decision status in [doc 20](../../20-DECISION-REGISTER.md) · feature seams in [doc 21](../../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.

**Identity — verify this before committing anything**

| Field | Value |
|---|---|
| Member | **M5 — Fatema Ghareeb** |
| Student ID | **`202304804`** |
| GitHub | **`FatemaGhareeb`** |
| University email / commit address | **`202304804@student.polytechnic.bh`** |
| `git config user.name` / `user.email` | must be `Fatema Ghareeb` / `202304804@student.polytechnic.bh` |

**Do not use `Tasbeeh37`.** That account is **Tasbeeh Saeed (M3)** and authored PR #167 and these documentation files. **This M5 package is Tasbeeh's documentation contribution**, prepared for commit as `Tasbeeh Saeed <202305409@student.polytechnic.bh>` — it is currently **local and uncommitted**; Fatema's own commits stay under her own identity.

## 1. Ownership and testers (verified, doc 02 §2.3 and §7, 1 Dec 2026)

| Feature | Name | Developer | Primary tester | Code you own | Your handover |
|---|---|---|---|---|---|
| **F05** | Quiz Generation & Analytics | **M5** | **M1 Saleh** | `Features/Quizzes` (6 on develop; the rest is PR-only) · `Core/Quizzes` — **M2's historical code**, PR #170 | [F05](../F05-QUIZZES.md) |
| **F12** | Admin Content Management | **M5** | M2 Mohammed | `Features/Admin` (14) · `Core/Admin` (21) — **M1's historical code**; frames by **M4** | [F12](../F12-ADMIN.md) |
| **F16** | Admin-Moderated Group Chat | **M5** | M2 Mohammed | `Core/Groups/Moderation` (1) + a `Features/Groups` extension | [F16](../F16-MODERATION.md) |
| **F17** | Active Recall Space | **M5** | **M1 Saleh** | `Core/Recall` (2) + `Features/Recall` (**to build**) | [F17](../F17-RECALL.md) |

### 1.2 F05 — the inherited feature (read this first; **do not restart it**)

**You own 0 of this code.** It is **M2 Mohammed's**: **91 commits** in `Features/Quizzes` + `Core/Quizzes`, plus
**M1's 17**. It is also **partially unmerged**, which is the single most important fact about it.

| Item | Verified state |
|---|---|
| On `develop` | `Features/Quizzes` — **6 files**: `QuizListView`, `QuizListViewModel`, `QuizGenerateView`, `QuizGenerateViewModel`, `QuizTakeView`, `QuizTakeViewModel`. `Core/Quizzes` — 5 commits |
| On `develop` — tests | `QuizGenerateViewModelTests`, `QuizStoreTests`, `QuizTakeViewModelTests` |
| **PR-only, not on `develop`** | `QuizSessionView`, `QuizBuilderScreen`, `QuizSessionViewModel`, `QuizQuestionShaper`, the scorecard, insights, attempt log, review view, `Quizzes.strings`, and the suites `QuizSessionViewModelTests`, `QuizSessionTimingTests`, `QuizQuestionShaperTests`, `QuizzesHomeViewModelTests` |
| Where that lives | the **stacked PRs #169 ⊂ #170 ⊂ #168**, all authored by `mohdalmadhon`, all targeting **`main`** |
| Your PR | **#170** — Mohammed's. **Do not close, retarget, rebase, re-author or transfer it.** Reviewing and merging it is **Saleh's** decision (`D26`) |
| Screens | **10** — E01–E09 + E08b |
| Registered tasks | `T-F05-01`…`03` **ready**; `T-F05-04` **blocked** on documentation decision **C01** (two competing screen-code schemes, `F01–F09` vs `E01–E09` — preserve both, renumber neither) |
| Known conflict | two overlapping view pairs flagged; the canonical surface is a **pending owner decision** |

**What "owning" it legitimately means for you** (this is [doc 13 §0](../../13-PER-MEMBER-TASKS.md)'s route, and it
is real work, not a fiction): review the existing code, **find and fix a real defect**, run and extend its tests,
document it, and demo it. **That is how you earn the contribution — not by rebuilding it.** Rebuilding would
duplicate 91 commits of working code and breach `OWN-19`.


**Your testing duties — three features, none of them yours:**

| Tested feature | Developer | What "tested" means for you |
|---|---|---|
| **F06** Study Plan & Adaptive Re-planning | M3 Tasbeeh | run the wizard → plan → missed-session re-plan; record pass **and** fail |
| **F07** Progress Tracking | M3 Tasbeeh | mastery, activity, streak; confirm the numbers agree with F04's due counts and F17's stats |
| **F13** Subscription & Payments (Tap) | M3 Tasbeeh | paywall, upgrade, restore, quota-exhausted path; **never** handle real card data in a test log |

### 1.3 Workload and deadline risk — disclosed, not hidden

| Item | Position on 1 Dec 2026 |
|---|---|
| Features as developer | **4** — the largest register of the five members |
| Groups | **2** (M-H, M-I) |
| Net-new features still to build | **F16** (no UI in the baseline), **F17** (`Features/Recall` absent, not wired in `AppContainer`) |
| Inherited features | **F05** (91 Mohammed commits, partially unmerged), **F12** (9 screens, runtime NOT RUN) |
| Submission deadline | **5 Dec 2026** — four days after this allocation took effect |
| **Assessment** | This is a genuinely heavy load and it is **not** described as balanced. Your tests (F06, F07, F13) are clean — you have **zero commits** in all three ([doc 02 §7.1](../../02-FEATURE-LIST-OWNERSHIP.md)) — so the risk is **delivery volume, not integrity** |

**Suggested order, if you need one:** F05 first (it is the one that exists and can be reviewed and defect-fixed
fast), then F17's screens (the engine is already complete), then F16's moderation UI, then F12's rules
execution. **Escalate the volume to Saleh early** rather than discovering it on 4 Dec.

**What you must not do:** edit F06/F07/F13 code to make your own features work; merge `main` or `develop` into a feature branch; push without approval; rename or re-author someone else's frames or files.

## 2. Feature handovers and design references

| Feature | Handover | Design exports | Count |
|---|---|---|---|
| F04 | [F04-FLASHCARDS.md](../F04-FLASHCARDS.md) | [`docs/design/f04/`](../../design/f04/) | **19** (9 dark + 9 archived light + 1 `44b` variant) |
| F12 | [F12-ADMIN.md](../F12-ADMIN.md) | [`docs/design/f12/`](../../design/f12/) | **22** (9 dark + 5 archived light + 8 additional dark states `111b–d`, `113b–d`, `114b`, `117b`; K05/K06/K08/K09 light **not located**) |
| F16 | [F16-MODERATION.md](../F16-MODERATION.md) | [`docs/design/f16/`](../../design/f16/) | **15** (6 canonical dark + 6 archived light + 3 supplementary dark — the dark N01 banner and the N01b sheet are now included) |
| F17 | [F17-RECALL.md](../F17-RECALL.md) | [`docs/design/f17/`](../../design/f17/) | **14** (7 dark + 7 archived light) |

Total: **61 PNGs** — 58 canonical (31 dark + 27 archived light) + 3 supplementary — all exported at 2× (780 × 1688) from Figma file `uzTHnydXGeZSmImS5k2cLv`. They live outside the compiled app target and are references, never authorities.

## 3. Implementation status (source-verified at `bff7759`)

| Feature | What exists | What does not |
|---|---|---|
| **F04** | 8 UI files + 5 domain files + the SM-2 engine; 3 test files | **E08** (manual card editor) is absent from this tree (it lives in PR #169); E03/E07 unverified; reachability not traced |
| **F12** | 14 UI files + 21 domain/store files; local-first stores wired in `AppContainer`; the admin link is role-gated in `SignedInHomeView` | server enforcement **not proven**; K05's mandatory reason, K06's merge/usage, K08's filters/redaction not evidenced; the quota label contradicts the model |
| **F16** | the complete moderation **model and policy** (262 lines) **in the baseline**; and on her **published branch** `ModeratorPresenceBanner` (103), `ModerationSheet` (301), `HiddenMessageTombstone` (113), `ModerationCopy` (84), `ChatModerationStore` + File (115) + InMemory (56), plus chat integration in M4's `GroupChatView`/`GroupChatViewModel` and 2 moderation test suites | **not integrated** (0 commits in develop); **no moderation-log view**; no slow mode, mute or escalate type anywhere |
| **F17** | the complete **queue + learning-step engine** (318 lines) **in the baseline**; and on her branch `RecallSpaceView` (353), `RecallSpaceViewModel` (212), `RecallSessionView` (424), `RecallSessionViewModel` (492), `RecallSettingsStore` + File (82) + InMemory (47) and 2 recall test suites | **not integrated**; no statistics (retention/maturity/heatmap/streak); single-deck filter only; the learning-step map is not persisted; `AppContainer` not wired |

**One sentence each.** F04 needs a diff-and-port decision. F12 needs authorization moved server-side before anything else. F16 needs its screens. F17 needs its screens *and* persistence.

## 4. Remaining implementation tasks

The canonical registers live in the feature files — do not fork them:

| Register | IDs | Status split (A/B/C/D/I) | Readiness split |
|---|---|---|---|
| F04 | `T-F04-01…T-F04-12` | A 2 · B 0 · C 6 · D 3 · I 1 | impl 2 · verify 3 · partial 4 · approval 3 |
| F12 | `T-F12-01…T-F12-14` | A 1 · B 0 · C 4 · D 8 · I 1 | impl 8 · verify 1 · partial 3 · decision 2 |
| F16 | `T-F16-01…T-F16-13` | A 0 · B 5 · C 2 · D 4 · I 2 | integration 5 · impl 2 · partial 3 · decision 2 · closed 1 |
| F17 | `T-F17-01…T-F17-14` | A 0 · B 8 · C 4 · D 1 · I 1 | integration 9 · impl 3 · interface 1 · partial 1 |
| **Total** | **53** | **A 3 · B 13 · C 16 · D 16 · I 5** | **impl 15 · verify 4 · partial 11 · integration 17 · decision 4 · interface 1 · closed 1 · other-member 0** |

**Read the two columns separately.** `B` means *implemented but not integrated* — 13 tasks that exist and are **not** actionable until integration is approved; they are not "ready" merely because the code exists. **30 tasks are actionable fully or partially; 22 remain gated; 1 (`T-F16-01`) is closed** — the dark N01 reference was recovered, not missing. The full per-task table lives in report §14.1 and in each feature file's "Status and readiness" table — including the two that are preparation-only (**T-F16-06**, the log view, and **T-F17-11**, the wiring) and **T-F16-13**, the N01b sheet.

## 5. Security, persistence and synchronisation limitations (read before demoing)

1. **Client denial is not server enforcement.** `firestore.rules` is **written and unexecuted**. Never say "the server prevents that" in a viva; say "the rule is written, the emulator suite has not been run".
2. **Admin and moderation data are local-first.** `FileAdminDirectoryStore` and `ChatModerationState` keep data on the device. A second device, or a second admin, sees a different truth.
3. **No sync queue exists anywhere.** Offline creation in F04, offline moderation in F16 and offline settings in F17 must either be refused with honest copy or marked "will sync" — never claimed as synced.
4. **Learning-step progress is not persisted.** O02's "your progress is saved" is currently untrue for learning cards.
5. **The AI quota is one platform-wide override** while K07's label says per-user.

### 5.1 Her published branch — the single most important fact in this file

| Item | Value |
|---|---|
| Branch | **`origin/feat/F17-recall-space`** · tip **`0fe41b9`** |
| Commits / files / lines | **25 commits · 23 files · +4,458 / −25** (vs merge-base `afd293f` with `develop`) |
| Sprint split | **22 commits in S2** (16 files, +2,866 at `29c1ce3`) · **3 commits in S3** (7 files, +1,592) |
| Integrated? | **No** — 0 commits in `develop`, 0 in `main` |
| PR? | **None authored by her.** PR #86 shares the branch name but is **Saleh's** scaffolding, merged 15 Oct |
| What it contains | F17: 4 view/view-model files, settings store (3), 2 test suites. F16: banner, sheet, tombstone, copy, moderation store (3), chat integration, 2 test suites |

**Do not rewrite it.** The views, view models, stores and ≥ 48 tests already exist; the work is integration, adaptation (multi-deck filter, durable learning-step map, statistics, wiring) and verification.

### 5.2 Formal testing and sprint evidence — what is missing

| Item | State |
|---|---|
| Assigned tester features (`docs/02` §2.3, §7) | **F06, F07, F13** |
| Her own records (`research/cheatsheets/fatema.md` line 13, `research/sprints/sprint-2/fatema-contribution.md` line 18) | say **F01, F05, F13** — **conflict, needs Saleh's confirmation** (doc 02 wins until he rules) |
| Test logs in `research/testing/` | **none for her**, under either assignment |
| `research/sprints/sprint-1/` | **no Fatema file** (joined mid-sprint) |
| `research/sprints/sprint-2/fatema-contribution.md` | **present, 54 lines** — a real file, not a bare template *(corrected 2026-11-30: previously described as an "empty template")* |
| `research/sprints/sprint-3/` | **exists** — it holds `tasbeeh-contribution.md` (156 lines). Her 3 S3 commits (14 Nov) fall inside 2–15 Nov, so the file she owes is `research/sprints/sprint-3/fatema-contribution.md`; the directory does **not** need creating *(corrected 2026-11-30: this row previously said the directory "does not exist")* |
| Cheat sheet | present (95 lines), only S1 ticked |

**Do not back-date.** The commits above are real and dated; the logs should be written *from* them, after the fact and labelled as reconstructed.


## 6. Cross-feature dependencies

| Depends on | Why | Owner |
|---|---|---|
| `Core/Scheduling/SpacedRepetition` | the only interval engine; **F04 and F17 share it** | M2's historical code — **do not edit** |
| `Core/Flashcards` (`Deck`, `Flashcard.sr`) | F17's queue reads it | M2's historical code |
| `Features/Groups` (`GroupChatView`) | F16 extends it | M4 — extend, do not rewrite |
| `Features/Home/SignedInHomeView` | the admin entry point's role gate | M1 |
| `AppRole` / `CustomClaims` | admin and moderator identity | M1 |
| F07 progress | mastery ring (E01), streak (E07/O05/O07) | M3 |
| F13 quota/plan | K07's ceiling and the AI quota | M3 |

## 7. Recommended order

1. **Read** doc 19 §1–§5, then doc 02 §2.3, then your four handover files in the order **F17 → F16 → F12 → F04** (engine-first, then UI, then the inherited code).
2. **Decide** F17-D1 first — it unblocks both F04 and F17 and is the only decision that touches M2's scheduler.
3. **Build** F17's screens on the existing engine (no new maths), then F16's screens on the existing model.
4. **Then** F12's authorization question (F12-D1) — it changes where writes go, so it must precede feature polish.
5. **Last**, F04's port decision (F04-D1), because it is the only one that involves another member's PR.
6. **Test** F06, F07 and F13 in parallel — they are M3's code and your marks.

## 8. Definition of Done (per feature)

Builds on Simulator and device · every screen's pass **and** fail scenario demonstrated · `python tools/check-strings.py`, `bash tools/check-tokens.sh` and `python tools/verify-docs.py` pass · Arabic RTL screenshotted · AX5 + VoiceOver walked · dark **and** approved light · screenshots filed in the feature's design folder · the handover updated where behaviour differs · **no second `.strings` catalogue** · historical authorship intact.

## 9. Approval gates

**No commit** without the repository's own convention (`bash tools/commit.sh`), **no push**, **no PR**, **no merge/rebase** until your lead approves. Figma is **read-only**. `main` and `develop` are never targets of your feature branches.

## 10. Master prompt for your Cline agent

Copy **[StudyForge-M5-Fatema-Master-Cline-Prompt.md](M5/StudyForge-M5-Fatema-Master-Cline-Prompt.md)** into Cline on your own machine. It is standalone: it names the snapshot, the four features, the 61 references, the 13 open decisions, the task registers and the gates, and it tells the agent what it must never do.

## Sprint plan — 29 November → 5 December 2026 (final submission 5 Dec)

> **Start today.** Nothing here asks you to rebuild working code (`OWN-19`, `TASK-15`). Two of your features have a
> **finished engine and no UI** — that is the best possible starting position in this sprint.

**Your features: F04 · F12 · F16 · F17.** Testing: F06, F07, F13.

| # | Work | Existing id / reference | Reuse (do not recreate) | Decision state |
|---|---|---|---|---|
| 1 | **F17 `Features/Recall` does not exist and the engine is not in `AppContainer`** — build the screen and wire it | F17 §{recall}; a recall engine is **present in `Core/Recall`** (recorded at ~318 lines — a **file-presence fact, not a verified-complete claim**) | that engine — **verify it compiles and its tests pass before relying on it**; do not rewrite it | `F17-D1/D2` pending |
| 2 | F17 due-today queue across **every** deck; counts by card state | F17 §4 O01 | `recallSettings`, engine's due query | daily limits **pending** |
| 3 | F17 rating (Again/Hard/Good/Easy) with the next interval shown | F17 §4 O03/O04 | engine's scheduler | `F17-D1` shared with F04 |
| 4 | **F16 has a model + policy and no UI** — build the moderation surface | `F16-D2…D5` pending; C-11 | `Core/Groups/Moderation` (**262 lines exist**), `GroupChat*` | first: read C-11's tombstone requirement |
| 5 | F16: a hidden message becomes a tombstone for everyone; owner cannot demote the moderator | C-11 + F16 §policy | moderation policy already encodes this | `F16-D2–D5` pending |
| 6 | F04: review + rating flow; ⚠️ **E08 lives on PR #169 (M2's)** — verify it exists before extending | `F04-*` / F04 §E08 | `FlashcardStore`, SM-2 engine | `F04-D1–D3` pending |
| 7 | F12: user list → user detail (role/suspend with a reason) | `F12-*` / `T-F12` | `AdminUserListView`, audit log | `F12-D1–D4` pending |
| 8 | F12: audit-log entry for every moderation action | F12 §audit | append-only log | **rules are static/unexecuted** — do not claim enforcement |

**Truthfulness rules for your features:** the F17 engine is **present as source only** — *present* is not *working*: verify it builds and its tests pass, then wire it. F16's moderation model/policy is **source only** too ("written twice, executed zero times" is the recorded finding) — your work is what makes it executed. **F12's Firebase rules are written but never run** — do not describe admin actions as server-enforced. **No engine or policy above is claimed complete, tested or working.**

**Daily objectives:** **29 Nov** item 1 skeleton + item 6 verification committed · **30 Nov** items 2 and 3 · **1 Dec** items 4 and 5 · **2 Dec** item 7 · **3 Dec** item 8 + regressions · **4 Dec** screenshots, RTL, AX5, demo · **5 Dec** submit.

**Dependencies:** F17 shares the scheduler with **F04** (`F17-D1`) — one decision, two features. F16's chat surface is **F09 (M4)** — you render the tombstone, M4 owns the chat. F04/F17 progress must reach **F07 (M3)** without duplicate counting (`FC-09`).

**Pass/fail to demonstrate:** nothing due → next due time, not an empty screen · a rating shows the next interval and persists · a hidden message shows a tombstone to every member · the group owner cannot demote the moderator (refused **with the reason shown**) · a suspended user's action appears in the audit log.

**Evidence:** one commit per file, contribution-log rows with hashes, pasted test output incl. the recalled engine tests. **Figma simulation is not app evidence** (`TRACE-10`).

**Outside this sprint:** F16 announcement pinning, F17 heatmap/streak polish, F12 taxonomy management, F04 cross-device sync.

---

## Design synchronization (M06) — start here

> Appended by the design-sync pass; nothing above changed. This block tells you where the **verified** design
> references for your features live, so a fresh Cline session can start from the repository alone.

| Feature | Verified refs | New frames | Specifications | Handover |
|---|---|---|---|---|
| F04 | 10 | 1 | `docs/design/specifications/f04/` | [F04-FLASHCARDS](../F04-FLASHCARDS.md) |
| F12 | 17 | 8 | `docs/design/specifications/f12/` | [F12-ADMIN](../F12-ADMIN.md) |
| F16 | 9 | 0 | `docs/design/specifications/f16/` | [F16-MODERATION](../F16-MODERATION.md) |
| F17 | 7 | 0 | `docs/design/specifications/f17/` | [F17-RECALL](../F17-RECALL.md) |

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

Authority: [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../../IMPLEMENTATION-READINESS-2026-11-29.md) §3. **Assigned features (M5):** F04, F12, F16, F17 — per the authoritative ownership table (doc 02). **Queue items you own:** 6 of the ten. **Implementation order:** F16 N01–N06 (3 items) → F17 O01 (2 items) → F12 → F04 with M2.

Readiness counts (refs / indexed files / pending approvals): F04 10/13/10 · F12 17/14/9 · F16 9/21/9 · F17 7/2/7.

**Do not read** a missing `TODO`, an existing screen, or a green build as completion. The proposed F02/F11/F12 reassignments remain **inactive**; D29 Exam Boost and D30 Study-to-Unlock remain **rejected**; task identifiers in `docs/23` remain **provisional**. For M3 the order above is mandatory: F06 → F07 → F13 → shared F15.

**Actionable breakdown:** the per-feature Tasks/Subtasks/Parts view is [`docs/IMPLEMENTATION-TASKS-2026-11-29.md`](../../IMPLEMENTATION-TASKS-2026-11-29.md) — it names provisional
`docs/23` identifiers where they exist, describes the rest without inventing IDs, and points at the handover

## Requirement-level registers (2026-11-30) — open these first

| Feature | Register | In one line |
|---|---|---|
| **F04** | `F04-FLASHCARDS.md` **§14** | `T-F04-06` counters and `T-F04-03` generation are built; **`T-F04-02/09/10` have zero symbols in the tree** (`FlashcardEditorSheet`, `FlashcardImagePreparer`, `FlashcardReviewLog` → 0 hits); the **SM-2 "Hard"** marker is at `FlashcardReviewViewModel.swift:119` with its own *Done when*; interval labels are **computed** today — `F17-D1` forbids changing them to a second ladder |
| **F12** | `F12-ADMIN.md` **§14** — two §11 rows corrected | `T-F12-04` **suspend now exists** (`toggleSuspension` + confirmation copy) and `T-F12-07` **the mandatory reason is enforced in `ModerationQueueViewModel`** (`reasonError`, refusal before write) — both were recorded as "D / not built". `T-F12-05` (self-suspension, last-admin) is genuinely missing. The audit seam is typed `any AIConfigurationStore` — verify it is append-only |
| **F16** | `F16-MODERATION.md` **§14** | the model is real: **permanent moderator non-optional**, closed reason list, **one `visibleBody(of:)` visibility decision**; **no UI in baseline**, no store, no log view; slow mode/mute/escalate **do not exist in the model** and are decision-gated |
| **F17** | `F17-RECALL.md` **§16** | the engine is real and readable (queue ordering, caps, `deferredByLimit`, learning never capped, `RecallLearning.outcome`); **`Features/Recall` is absent** and **`AppContainer` wires nothing**; **`learningSteps` is never persisted**, so O02's "progress is saved" is currently untrue for learning cards; **`deckFilter` takes one deck** while O06 wants multi-select |

**Three sentences that must not be said in a demo or a viva:** that F12 admin actions are *server-enforced* (the rules are
written, unexecuted, and the build writes locally); that F16 hides a message *server-side*; that F17 is *integrated*
(it is source-only, and the source has not been executed here). **Your evidence duties (F06, F07, F13) are unchanged** —
`research/testing/` currently holds **no log for you**.


section holding each acceptance criterion.
