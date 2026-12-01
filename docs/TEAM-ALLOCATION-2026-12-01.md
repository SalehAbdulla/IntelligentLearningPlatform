# Team allocation — 1 December 2026 · **CANONICAL CURRENT REFERENCE**

> ## Status and authority
>
> | Field | Value |
> |---|---|
> | **Effective working allocation** | **1 December 2026** |
> | **Confirmed by** | **M3 Tasbeeh Saeed** for documentation and implementation planning |
> | **Mohammed's agreement** | **Reported by M3** |
> | **Not claimed** | unanimous team approval · tutor approval · academic assessment verification · any approval timestamp. **None exists and none is invented here** |
> | **Ownership authority** | [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md) — **if this file and doc 02 ever disagree, doc 02 wins** |
> | **Requirement authority** | the individual `docs/handover/Fxx-*.md` files |
> | **Task-ID authority** | [doc 23](23-TASK-ID-REGISTER.md) (provisional) + the handovers' formal `T-Fxx-nn` ids |
>
> **What this file is.** A single, current, start-here hub: the ten groups, all seventeen features, the five
> members' responsibilities, and **working links** to the canonical documents for each. It **does not restate**
> feature requirements — those live in the feature handovers and are linked, never duplicated.
>
> **Why it exists.** Before this file, answering *"what are my features and what do I do next?"* meant reading
> doc 02 §2.3, doc 13, the handover index, a member handover, a TODO file and the readiness registers. This hub is
> the front door to all of them.
>
> **Superseded allocations are preserved as history, not deleted:** the 23 Nov 2026 grouping and every
> previous→current label mapping are in [doc 25 §2–§3](25-OWNERSHIP-TRANSITION-2026-12-01.md).

---

## 1. The ten groups — current working allocation

| Group | Features | Developer | Tester |
|---|---|---|---|
| **M-A** | F01, F02, F14 | **M1** Saleh | **M3** Tasbeeh |
| **M-B** | F03, F04 | **M2** Mohammed | **M4** Shahad |
| **M-C** | F11 | **M2** Mohammed | **M3** Tasbeeh |
| **M-D** | F06, F07 | **M3** Tasbeeh | **M5** Fatema |
| **M-E** | F13 | **M3** Tasbeeh | **M5** Fatema |
| **M-F** | F08, F09 | **M4** Shahad | **M1** Saleh |
| **M-G** | F10 | **M4** Shahad | **M2** Mohammed |
| **M-H** | F05, F17 | **M5** Fatema | **M1** Saleh |
| **M-I** | F12, F16 | **M5** Fatema | **M2** Mohammed |
| **M-J** | F15 | **M2 + M3** *(shared)* | **M4** Shahad |

**Machine-checked invariants:** exactly **10 groups** · exactly **17 unique features, each in exactly one group** · **F15 shared once, not duplicated** · **exactly two testing groups per member** · **no member tests a group they develop**.

**⚠️ One known departure, disclosed not concealed.** The earlier convention was *"ten groups, two per member as developer"*. Under this allocation **M1 holds one development group (M-A)** while M2–M5 hold two each (M2 and M3 additionally sharing M-J). M1's three features still meet the rubric's separate *"each student must develop at least two features"* clause. **This is a conflict to raise with the tutor — not a satisfied requirement, and no exemption is invented.** Full record: [doc 25 §8](25-OWNERSHIP-TRANSITION-2026-12-01.md), [doc 02 §2.3.1](02-FEATURE-LIST-OWNERSHIP.md).

### 1.1 The F15 shared split — preserved exactly

F15 is the only shared feature. The split is **by file and screen**, and it is unchanged by the 1 Dec allocation
([doc 17 §10](17-FIGMA-FEATURE-MAP.md)):

| Owner | Scope | Files | Screens |
|---|---|---|---|
| **M2 Mohammed** | what the model may see and say — retrieval + generation | `Core/Coach/{RetrievalService, LocalRetrievalService, Embedding, TextChunk, Citation}` · `Features/Coach/{CoachHome, CoachChat, CitationSheet}*` · `Core/AI/{AIRouter, AITier, AIProvider, OnDeviceProvider, PromptTemplates}` | **H01–H04, H07, H08** |
| **M3 Tasbeeh** | what the student should do next — adaptation + planning | planner + router integration · `"Add all to plan"` writing into F06's `StudyPlanStore` | **H05, H06** |

**Rule:** neither edits the other's files. A change to the `Citation` or `StudyPath` contract is raised **before**
code, because it crosses the boundary. H05/H06 remain **M3's design authorship**.

---

## 2. All seventeen features — official names, owners, testers, handovers

Feature IDs are **stable and never renumbered**. **Priority** is `P0` must ship · `P1` should ship · `P2` stretch.

| F | Official feature name | Pri | Group | Developer | Tester | Handover (canonical requirements) | Design refs |
|---|---|---|---|---|---|---|---|
| **F01** | Authentication & Role-Based Onboarding | P0 | M-A | **M1** | M3 | [F01-AUTHENTICATION](handover/F01-AUTHENTICATION.md) | `docs/design/f01/` |
| **F02** | Material Upload & Course Library | P0 | M-A | **M1** | M3 | [F02-LIBRARY](handover/F02-LIBRARY.md) | `docs/design/f02/` |
| **F03** | AI Summary & Notes Generation | P0 | M-B | **M2** | M4 | [F03-SUMMARIES](handover/F03-SUMMARIES.md) | `docs/design/f03/` |
| **F04** | Flashcard Generation & Spaced Repetition | P0 | M-B | **M2** | M4 | [F04-FLASHCARDS](handover/F04-FLASHCARDS.md) | `docs/design/f04/` |
| **F05** | Quiz Generation & Attempt Analytics | P0 | M-H | **M5** | M1 | [F05-QUIZZES](handover/F05-QUIZZES.md) | `docs/design/f05/` |
| **F06** | Study Plan Scheduling & Adaptive Re-planning | P0 | M-D | **M3** | M5 | [F06-STUDY-PLANNER](handover/F06-STUDY-PLANNER.md) | `docs/design/f06/` |
| **F07** | Progress Tracking & Analytics | P0 | M-D | **M3** | M5 | [F07-PROGRESS](handover/F07-PROGRESS.md) | `docs/design/f07/` |
| **F08** | Shared Study Folders | P1 | M-F | **M4** | M1 | [F08-FOLDERS](handover/F08-FOLDERS.md) | `docs/design/f08/` |
| **F09** | Group Revision Spaces | P1 | M-F | **M4** | M1 | [F09-GROUPS](handover/F09-GROUPS.md) | `docs/design/f09/` |
| **F10** | Resource Bookmarking & Collections | P1 | M-G | **M4** | M2 | [F10-BOOKMARKS](handover/F10-BOOKMARKS.md) | `docs/design/f10/` |
| **F11** | Tutor Content Studio | P0 | M-C | **M2** | M3 | [F11-TUTOR](handover/F11-TUTOR.md) | `docs/design/f11/` |
| **F12** | Admin Content Management & Moderation | P0 | M-I | **M5** | M2 | [F12-ADMIN](handover/F12-ADMIN.md) | `docs/design/f12/` |
| **F13** | Subscription & Payments (Tap) | P1 | M-E | **M3** | M5 | [F13-PAYMENTS](handover/F13-PAYMENTS.md) | `docs/design/f13/` |
| **F14** | Notifications & Reminders | P1 | M-A | **M1** | M3 | [F14-NOTIFICATIONS-SETTINGS](handover/F14-NOTIFICATIONS-SETTINGS.md) | `docs/design/f14/` |
| **F15** | **ADVANCED** · AI Study Companion (RAG + Adaptive Coach) | P0 | M-J | **M2 + M3** | M4 | [F15-AI-COMPANION](handover/F15-AI-COMPANION.md) | `docs/design/f15/` |
| **F16** | Admin-Moderated Group Chat | P1 | M-I | **M5** | M2 | [F16-MODERATION](handover/F16-MODERATION.md) | `Figma 142–147` |
| **F17** | Active Recall Space (Anki-style spaced repetition) | P1 | M-H | **M5** | M1 | [F17-RECALL](handover/F17-RECALL.md) | `Figma 148–154` |

**M1's three development features are F01, F02, F14.** **F15's advanced-feature approval** (tutor, in writing,
15 Oct 2026) is filed at [`research/interviews/f15-advanced-feature-approval.md`](../research/interviews/f15-advanced-feature-approval.md)
and recorded in [doc 02 §5](02-FEATURE-LIST-OWNERSHIP.md) — it names M2 and M3, which this allocation preserves.

---

## 3. The five members — responsibilities and entry points

**Editing permission is not implementation responsibility, and neither is historical authorship.** All three are
tracked separately in [doc 02 §2.1 and §7.1](02-FEATURE-LIST-OWNERSHIP.md).

| Member | Official name | Develops | Groups | Tests | Entry point | TODO |
|---|---|---|---|---|---|---|
| **M1** | Saleh Abdulla | F01, F02, F14 | M-A | M-F (F08, F09) · M-H (F05, F17) | [M1-SALEH](handover/members/M1-SALEH.md) | [TODO-M1](TODO-M1-saleh.md) |
| **M2** | Mohammed Almadhoon | F03, F04, F11, **F15 (shared)** | M-B, M-C, M-J | M-G (F10) · M-I (F12, F16) | [M2-MOHAMMED](handover/members/M2-MOHAMMED.md) | [TODO-M2](TODO-M2-mohammed.md) |
| **M3** | Tasbeeh Saeed | F06, F07, F13, **F15 (shared)** | M-D, M-E, M-J | M-A (F01, F02, F14) · M-C (F11) | [M3-TASBEEH](handover/members/M3-TASBEEH.md) | [TODO-M3](TODO-M3-tasbeeh.md) |
| **M4** | **Shahad Ashoor** | F08, F09, F10 | M-F, M-G | M-B (F03, F04) · M-J (F15) | [M4-SHAHAD](handover/members/M4-SHAHAD.md) | [TODO-M4](TODO-M4-shahad.md) |
| **M5** | Fatema Ghareeb | F05, F12, F16, F17 | M-H, M-I | M-D (F06, F07) · M-E (F13) | [M5-FATEMA](handover/members/M5-FATEMA.md) | [TODO-M5](TODO-M5-fatema.md) |

**Editing access, stated once so it is not confused with responsibility** ([doc 02 §2.1](02-FEATURE-LIST-OWNERSHIP.md)):

| Member | Editing access |
|---|---|
| **M1 Saleh** | **Repository-wide** — every feature F01–F17, tests, docs, deliverables, tools, research, backend (`OWNER_MODE=1`) |
| **M3 Tasbeeh** | **Project-wide** — every feature F01–F17, tests, docs, deliverables, tools, backend (`PROJECT_WIDE=1`) |
| M2, M4, M5 | feature lanes only, per `tools/check-lane.sh` |
| everyone | `main`/`develop` **closed**; `.xcodeproj`/`.xcworkspace` **refused to all**; merging is **Saleh's alone** |

---

## 4. What already exists — reuse it, do not rebuild it

Verified 1 Dec 2026 from `git log --all` and the live GitHub API. **A new owner inherits the code and the
responsibility to review, extend, test and own it — not the authorship.**

| F | Existing code on `develop` | Branch / PR carrying more | Historical author | Reuse rule |
|---|---|---|---|---|
| F01 | `Features/Auth`, `Onboarding`, `ProfileSetup`, `Notifications` host | — | **M1** (56) | reuse; only `T-F01-01` etc. remain |
| **F02** | `Features/Library`, `Core/Materials` | — | **M1** (21), M2 (3) | **M1's own code returned to him** — reuse all of it |
| F03 | `Features/Summaries` (20 files) | **#135 MERGED 28 Oct** | **M2** (129), M1 (5) | merged — verify at runtime, do not rewrite |
| **F04** | `Features/Flashcards`, `Core/Flashcards`, `Core/Scheduling` | **#169 OPEN** (base `main`) — holds **E08** | **M2** (119), M1 (15) | **M2's own code returned to him**; take E08 from #169 with Saleh's approval |
| **F05** | `Features/Quizzes` (6 files), `Core/Quizzes` | **#170 OPEN** (base `main`); stack #169⊂#170⊂#168 | **M2** (91), M1 (17) | 🔴 **Fatema continues Mohammed's implementation — she authored 0 commits. Do NOT rebuild** |
| F06 | `Features/StudyPlan` 6 of 9 screens | **#165, #172 OPEN** | **M3** (24), M1 (18) | continue; A–E are tasks, not code |
| F07 | `Features/Progress` 1 of 6 screens | merged #130/#133 | **M1** (4), M3 (1) | build the missing screens |
| F08 | `Features/Folders`, `Core/Folders` | — | **M1** (10) | reuse; **I05 missing** |
| F09 | `Features/Groups`, `Core/Groups` (top level) | **#166 OPEN** | **M1** (22), **M4** (12), M5 (8) | reuse; realtime is simulated |
| F10 | `Features/Bookmarks`, `Core/Bookmarks` | — | **M1** (17), **M4** (7) | reuse; store is empty |
| **F11** | `Features/Tutor` 13 files | **#168 OPEN** (base `main`, 41 files) | **M2** (124), M1 (38) | **preserve both authors' work**; M2 now owns it — wire it, do not recreate |
| F12 | `Features/Admin` (14), `Core/Admin` (21) | — | **M1** (56) — **Saleh's code**; frames by **M4** | preserve both; rules not executed |
| F13 | `Features/Subscription`, `Core/Payments` (17) | **no PR of its own** | **M1** (31) | preserve; sandbox unverified |
| F14 | `Features/Notifications`, `Core/Notifications` | — | **M1** (16), M3 (1) | reuse |
| F15 | `Features/Coach` 7 files, `Core/Coach`, `Core/AI` | **#168, #171 OPEN** (mixed) | **M1** (25), M2 (5) | **both M2's and M3's contributions preserved**; see §1.1 split |
| F16 | `Core/Groups/Moderation` (model + policy, 262 lines) | — | **M5** (3), M1 (2) | **no UI exists** — build it |
| F17 | `Core/Recall` engine (318 lines) | `feat/F17-recall-space` — **branch only, no PR** | **M5** (1), M1 (2); frames by **M3** | **`Features/Recall` does not exist** — build it |

**PRs are never modified or retargeted by this documentation.** #169/#170/#171/#168 target `main`; that is
recorded, not silently "corrected" — only Saleh decides.

---

## 5. Where everything else lives

| Need | Document |
|---|---|
| **Ownership authority** (if anything disagrees) | [doc 02 · Feature List & Ownership](02-FEATURE-LIST-OWNERSHIP.md) §2.3, §7 |
| Superseded 23 Nov allocation + full label mapping | [doc 25 · Ownership transition](25-OWNERSHIP-TRANSITION-2026-12-01.md) §2–§3 |
| Per-member task lists | [doc 13 · Per-member tasks](13-PER-MEMBER-TASKS.md) |
| **Formal + provisional task IDs** | [doc 23 · Task-ID register](23-TASK-ID-REGISTER.md) · [doc 02 §6](02-FEATURE-LIST-OWNERSHIP.md) |
| Actionable breakdown | [IMPLEMENTATION-TASKS-2026-11-29](IMPLEMENTATION-TASKS-2026-11-29.md) |
| Readiness matrix (262 design references) | [IMPLEMENTATION-READINESS-2026-11-29](IMPLEMENTATION-READINESS-2026-11-29.md) |
| Figma feature map + per-feature exports | [doc 17 · Figma feature map](17-FIGMA-FEATURE-MAP.md) |
| Screen truth (154 screens, frame naming) | [doc 03 · Screen inventory](03-SCREEN-INVENTORY.md) |
| MVVM handover standard | [doc 19 · Feature MVVM handover](19-FEATURE-MVVM-HANDOVER.md) |
| Cross-feature contracts / dependencies | [doc 21 · Cross-feature contracts](21-CROSS-FEATURE-CONTRACTS.md) |
| Decision status | [doc 20 · Decision register](20-DECISION-REGISTER.md) |
| Project rules (`OWN`, `TASK`, `TRACE`, `FC`) | [doc 24 · Project rules](24-PROJECT-RULES.md) |
| Git workflow, branch + commit rules | [doc 12 · Git workflow](12-GIT-WORKFLOW.md) · [CONTRIBUTING](../CONTRIBUTING.md) |
| Feature handover index | [handover/README](handover/README.md) |

---

## 6. Lane policy — current status

| Field | Value |
|---|---|
| PR | **[#173](https://github.com/SalehAbdulla/IntelligentLearningPlatform/pull/173)** — **OPEN, not merged** (verified 1 Dec 2026) |
| Commit | `aa8beddd21aa96f3507aee2691a616e42484fb64` — 1 file, `tools/check-lane.sh`, +100/−15 |
| Verification | **153/153** local fixture assertions · push CI **46625437624 success** · PR CI **46627796987 success** · **5/5** PR checks passed |
| What it does | Aligns the **develop** guard with this allocation: restores M1's F01–F17 access, M3's project-wide access, M2's nine F11 test suites, **M5's F05 and F12**, and fixes the F16 self-carve defect |

> 🔴 **The policy is NOT deployed.** #173 is **not merged**, so `develop` still enforces the previous rules and **no
> member branch has received the corrected guard**. Once Saleh merges it, each member must merge `develop` into
> their feature branch to inherit it — **by merge, never by rebase-and-force-push**.
>
> **Who is affected until then:** **M5 cannot edit `Features/Quizzes`, `Core/Quizzes`, `Features/Admin`,
> `Core/Admin`, nor her own `Features/Groups/Moderation/`** — i.e. she is blocked on F05, F12 *and* F16. **M1 and
> M3 are unaffected** (repository-wide and project-wide respectively). M2 and M4 are unaffected because
> `develop`'s guard already grants their new features.
>
> Separately, **`feat/ios-native-polish` still carries a different lane policy** (a third allocation plus a
> duplicate `TOUCH=` bug). **Not reconciled — a separate task, not a blocker for this allocation.**

---

## 7. Historical contribution preservation — the binding rules

These come from [doc 24 · Project rules](24-PROJECT-RULES.md) `OWN-01`–`OWN-20`; they are **not restated** here.

| Guarantee | How it is honoured |
|---|---|
| Commits and SHAs never rewritten | No rebase, amend, reset or cherry-pick for ownership reasons |
| Actual commit authorship preserved | `.mailmap` untouched; `git shortlog` still credits every author |
| Figma frame authors preserved | **No frame renamed.** A suffix records *who drew it*, never who owns the feature ([doc 03 §1](03-SCREEN-INVENTORY.md)) |
| Existing implementation and tests preserved | No test disabled or deleted; inherited code is **extended, not replaced** (`OWN-19`) |
| Sprint evidence preserved | `research/sprints/sprint-0…3/` untouched; earlier allocations **not** retro-rewritten |
| Historical PRs preserved | #164–#173 keep their authors, branches, commits and reviews |
| A responsibility change transfers **no** credit | Stated in every file this allocation touches |
| Ownership ≠ edit access ≠ authorship | §3 |

**The controlling sentence:** *a new developer inherits the responsibility to review, extend, test and own the
existing code — not the authorship of it.*

---

## 8. Starting implementation with Cline

1. **Read your entry point** (§3), then **your feature handover** (§2). Do not read all seventeen.
2. **Set your git identity repo-locally** and confirm `.mailmap` credits you — [doc 12 §12](12-GIT-WORKFLOW.md).
3. **Branch from fresh `develop`**, one branch per feature: `bash tools/new-branch.sh feat/Fxx-short-slug`.
4. **Check your lane before writing:** `bash tools/check-lane.sh M2` (or `M3`, `M4`, `M5`, `owner`). A refusal is
   a **stop-and-ask**, never a bypass — and see §6 for the known M5 gap until #173 merges.
5. **Reuse before building.** §4 states what already exists and who wrote it. Read it before generating anything.
6. **One file per commit**, through the helper: `bash tools/commit.sh <path> "feat(Fxx): …"`.
7. **Prove pass *and* fail**, screenshot both appearances, then write your `research/testing/` log.
8. **Open a PR the same day:** `gh pr create --base develop --fill`. `develop` needs one review; **Saleh merges.**
9. **Never** commit to `main`/`develop`, never force-push, never `git add .`.

**Per-member Cline prompt:** in each member package under `docs/handover/members/` (§3).


