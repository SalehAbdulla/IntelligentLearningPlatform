# StudyForge · M1 Saleh — Complete Implementation Report

> **Phase 5 complete — the full package is delivered (report + standalone Master Cline Prompt).** Prepared for **M1 Saleh Abdulla (`202300540`)**, repository owner and feature lead, to be handed directly to his own Cline agent running on **macOS**.
> **Published snapshot:** `IntelligentLearningPlatform` · branch `feat/ios-native-polish` · HEAD `234a3986718e036be4d4e3c6fc6c7698bc63c16d` · PR **#167** (state unverified).
> **Location:** `docs/handover/members/M1/` in this repository. This document **consolidates and indexes** the feature handovers; it does **not** replace them and is not a second source of requirements - see section 4.1 for the authority order.
> **Contents:** Sections 0–6 foundation · 7 F01 · 8 F11 (with the historical Tutor Studio) · 9 F14 (with B10–B13 as documented candidates) · 10 dependency matrix · 11 consolidated decisions · 12 roadmap · 13 testing matrix · 14 macOS/Xcode/Git guide · 15 starting guide. **35 consolidated decisions (pending) · 51 unique task IDs · 35 screens documented · 65 design references · all runtime verification NOT RUN.**

## 0. Report map and build status

| # | Section | Phase | Status |
|---|---|---|---|
| 1 | Executive summary and report purpose | 1 | ✅ written |
| 2 | Repository access, published snapshot, branch instructions | 1 | ✅ written |
| 3 | Saleh's implementation ownership, testing and team-lead duties | 1 | ✅ written |
| 4 | Authoritative documentation and GitHub reference index | 1 | ✅ written |
| 5 | Feature-based MVVM architecture and implementation rules | 1 | ✅ written |
| 6 | Overall current implementation status and scope boundaries | 1 | ✅ written |
| 7 | F01 detailed implementation specification + source-file inventory | 2 | ✅ written — 8 subsections, 15 screens |
| 8 | F11 detailed specification, Tutor Studio history, file inventory | 3 | ✅ written — 10 subsections, 11 screens, 13 decisions |
| 9 | F14 detailed implementation specification + source-file inventory | 4 | ✅ written — 11 subsections, 9 screens, 18 decisions |
| 10 | Cross-feature dependency and ownership matrix | 5 | ✅ written |
| 11 | Consolidated owner decision register | 5 | ✅ written |
| 12 | Unified implementation roadmap (Waves 0–6) | 5 | ✅ written |
| 13 | Unified testing and academic demonstration matrix | 5 | ✅ written |
| 14 | macOS, Xcode and Git execution guide | 5 | ✅ written |
| 15 | Final handover and implementation starting guide | 5 | ✅ written |
| — | **Master Cline Prompt** (separate file: `StudyForge-M1-Saleh-Master-Cline-Prompt.md`) | 5 | ✅ created |

## 1. Executive summary and report purpose

### 1.1 What this report is

A single, self-contained implementation report for **M1 Saleh's three owned features** — **F01 Authentication & Role-Based Onboarding**, **F11 Tutor Content Studio** and **F14 Notifications & Settings** — assembled from the documentation that was already reviewed, corrected, committed and pushed to the repository, plus facts re-verified against the published snapshot at `234a398`.

It is written so that a macOS Cline agent can execute it **without access to the earlier conversation or to Figma**. Every instruction is either quoted from an authoritative document, measured from the repository at the stated commit, or explicitly labelled as a proposal or an open owner decision.

### 1.2 What this report deliberately is not

- **Not a new audit.** The Figma frame audit, the PNG exports, the documentation corrections and the M1 handover files are complete and published. This report does not repeat them and does not re-export anything.
- **Not an implementation.** No Swift file is created, edited or moved by this report. It specifies work for Saleh's macOS session to perform under the repository's own approval rules.
- **Not an ownership change.** Historical authorship is preserved exactly as recorded: F11's J-frames **and** its historical Swift code belong to **M2 Mohammed** (written before the 23 Nov 2026 reassignment); F02's code belongs to M1 but its ownership moved to M4. Saleh's responsibility is to *review, extend and own* that code, never to reattribute it.

### 1.3 The headline status, in one paragraph

All three owned features are **🟡 Handover Prepared — runtime verification NOT RUN**. The written specifications are complete and every allocated screen has a Figma frame ID or a recorded reason why none was located. The Swift source for a large part of all three features already exists on `feat/ios-native-polish`. What does not exist is **runtime evidence**: no build, no device pass, no VoiceOver/Dynamic Type walk, no Arabic RTL screenshot, and no dark/light comparison has been recorded for any F01, F11 or F14 screen. Two named defects are confirmed in source and remain open: the **M14 sign-out confirmation is missing** (Settings signs out on a single tap) and the **F14 permission-denied path has no evidenced UI**.

### 1.4 Evidence vocabulary — read this before acting on any statement below

The repository's handovers use a fixed vocabulary (doc 19 §15). This report keeps it, and every claim in it carries one of these five labels:

| Label | Means | How a macOS agent must treat it |
|---|---|---|
| **Verified fact** | Read from the repository at the named commit, or reproduced by the command shown | Safe to act on |
| **Testing pending** | Code exists in source, behaviour never executed | Verify before describing it as working |
| **Missing** | Absent after reading the file, not after a keyword search | Implement only if in approved scope |
| **Approved deviation** | A recorded, approved difference from the frame or the brief | Do not "fix" it back to the frame |
| **Pending owner decision** | Saleh has not ruled yet | **Stop.** Never resolve it in code |

Three consequences that recur in every later phase: a frame is not a requirement until the owner approves it; a link is not authorization (UI role gating is not server enforcement); and an archived light page being titled *"out of scope"* in Figma is **not** an exclusion decision — light coverage for F01 A01–A10, B01–B04 and M14 stays in scope until decision **D5** rules otherwise.

## 2. Repository access, published snapshot and branch instructions

### 2.1 The published snapshot

| Item | Value |
|---|---|
| Repository | `IntelligentLearningPlatform` (`StudyForge`) |
| Remote (`origin`) | `https://github.com/SalehAbdulla/IntelligentLearningPlatform.git` |
| Branch | `feat/ios-native-polish` |
| Head commit | `234a3986718e036be4d4e3c6fc6c7698bc63c16d` — *"docs(F01): update M1 handover index"* |
| Parent commit | `efb1fa4` — *"docs(F01): update M14 logout design evidence"* |
| Pull request | **#167** (reported in the task brief) |
| Commits on this branch | 2,080 reachable from HEAD |
| Repository root | any clone of `origin` - every path in this report is repository-relative |

**Verified fact (2.1):** the remote, branch and HEAD above were reproduced with `git remote -v`, `git branch --show-current` and `git rev-parse HEAD`, and matched the brief exactly; local and remote `feat/ios-native-polish` were reported level (`## feat/ios-native-polish...origin/feat/ios-native-polish`, no ahead/behind markers).

**Not verifiable without authenticated access:** the state, target branch and head SHA of **PR #167**. An unauthenticated fetch of the pull-request page returned **HTTP 404**, which is the normal response for a private repository, so the PR is recorded here **as the brief states it** and must be re-read on GitHub after authentication. Do not describe #167 as merged or as the integration target until you have looked at it.

### 2.2 Worktree state at the snapshot

At the snapshot the working tree contained **untracked, non-source artefacts only** - review screenshots from the design sessions plus one untracked documentation draft - with **zero modified or staged tracked files**. None of them is part of the snapshot, none is referenced by this report, and none belongs in a commit.

**Consequence for a fresh clone:** `git clone` will contain none of them, which is the correct state. Clone into an empty directory and never copy a working tree that carries untracked files, so they cannot leak into a commit.


### 2.3 Getting the snapshot onto macOS

```bash
# 1. Clone (read-only inspection first; no branch is created)
git clone https://github.com/SalehAbdulla/IntelligentLearningPlatform.git
cd IntelligentLearningPlatform

# 2. Land exactly on the published snapshot
git checkout feat/ios-native-polish
git fetch origin
git rev-parse HEAD          # must print 234a3986718e036be4d4e3c6fc6c7698bc63c16d
git status --short          # must be empty

# 3. Confirm the remote and the upstream link
git remote -v               # origin -> SalehAbdulla/IntelligentLearningPlatform.git
git status -sb              # shows "## feat/ios-native-polish...origin/feat/ios-native-polish"

# 4. Open the Xcode project that this report refers to
open ios/StudyForge/StudyForge.xcodeproj
```

**Never work directly on `feat/ios-native-polish`.** It is the *handover* branch: it exists so the specifications can be read, and implementation work must branch from it (or from `develop`, per doc 12 §2.2 — see 2.4). Creating a branch is free; pushing to somebody else's branch is not.

### 2.4 Branch model and the rules that bind this work

From [docs/12-GIT-WORKFLOW.md](https://github.com/SalehAbdulla/IntelligentLearningPlatform/blob/234a3986718e036be4d4e3c6fc6c7698bc63c16d/docs/12-GIT-WORKFLOW.md) §2–§3:

| Branch | Purpose | Who pushes |
|---|---|---|
| `main` | Stable, demo-ready, protected | Nobody directly — merged from `develop` via PR |
| `develop` | Sprint integration, protected | Nobody directly — merged from feature branches via PR |
| `feat/<Fxx>-<slug>` | One feature, one branch, one owner | The feature's developer |
| `fix/<slug>` · `docs/<slug>` · `chore/<slug>` | Fixes, documentation, tooling | Whoever owns the work |

**Naming (doc 12 §2.1):** lowercase, hyphenated, and a feature branch **must carry the feature ID** — `feat/F01-m14-signout-confirmation`, `feat/F11-tutor-review-queue`, `feat/F14-notification-permission-denied`. Branch from `develop` for feature work (doc 12 §2.2); if the handover branch is ahead of `develop` for the files you need, branch from `feat/ios-native-polish` **and say so in the PR description** rather than silently mixing the two.

**The eight golden rules (doc 12 §3), unchanged:** never commit directly to `main`/`develop` · **one file per commit** · every commit message meaningful (`type(scope): what changed`) · push at least once a day · never rewrite pushed history · never commit secrets or `GoogleService-Info.plist` · `main` must always build and run · delete the branch after merge.

**Protection at the snapshot:** `develop` requires a pull request, **one approval from any member**, and the two required status checks **`Repo checks`** and **`iOS build and test`**; force-push and branch deletion are blocked; `enforce_admins` is deliberately **off**, so the owner keeps a hotfix path. `main` requires a pull request but no approvals. **Saleh is the only merger** — an agent never merges, rebases or re-targets, and never pushes to `main`/`develop`.

**Tooling (doc 12 §7):** `bash tools/new-branch.sh feat/Fxx-slug` creates and switches to the branch; `bash tools/commit.sh <path> "feat(Fxx): …"` performs the per-file commit. `tools/commit.sh` **refuses `main` and `develop` without `--owner`**, and `.xcodeproj`/`.xcworkspace` changes are refused to every account, which is why the file moves in doc 19 §13 are a separate, approved, macOS-only task.

**Approval gates this report never bypasses:** commit approval, push approval and PR creation are three separate approvals. Running the build and the tests is not a substitute for them.


## 3. Saleh's ownership, testing responsibilities and team-lead duties

### 3.1 Implementation ownership (developer role)

Authoritative source: [docs/02-FEATURE-LIST-OWNERSHIP.md](https://github.com/SalehAbdulla/IntelligentLearningPlatform/blob/234a3986718e036be4d4e3c6fc6c7698bc63c16d/docs/02-FEATURE-LIST-OWNERSHIP.md) §2.3 (the submitted allocation, which governs) and §4.

> **📌 Dated note, 1 December 2026 — read this before using the table below.**
> This report is a **snapshot of M1's position at commit `234a398`** and is preserved as historical evidence. The
> allocation changed on 1 Dec 2026, so **three things in the rows below are no longer current**:
>
> | Row | As recorded here | From 1 Dec 2026 |
> |---|---|---|
> | **F11** | M1 develops it, group **M-G** | **M2 develops it, group M-C.** M1's 38 commits stay his; **M-G no longer contains F11** (it now contains F10, developer M4) |
> | **F02** | *not in this report* | **M1 now develops it — group M-A**, returned from M4. See [M1's member handover](../../M1-SALEH.md) for the inheritance brief |
> | **M-A** | F01 + F14 | **F01 + F02 + F14** — the label kept its owner but gained a feature |
>
> F01 and F14 rows are **unchanged and still correct**. Authoritative position:
> [doc 02 §2.3](../../../02-FEATURE-LIST-OWNERSHIP.md); full mapping:
> [doc 25 §3](../../../25-OWNERSHIP-TRANSITION-2026-12-01.md). **Nothing below is rewritten** — this report's F11
> analysis remains accurate as a record of the work, not as a statement of who owns it. **No frame was renamed and
> no commit was reattributed.**

| Group | Feature | Role served | Developer | Primary tester | Code folders | Screens |
|---|---|---|---|---|---|---|
| **M-A** | **F01** Authentication & Role-Based Onboarding | All roles | **M1** | **M3** Tasbeeh | `Features/Auth`, `Features/Onboarding`, `Features/ProfileSetup` (+ the M14 host in `Features/Notifications`) | 15 (A01–A10, B01–B04, M14) |
| **M-G** | **F11** Tutor Content Studio | Tutor | **M1** | **M3** Tasbeeh | `Features/Tutor` (13 files) + `Core/Tutor` (9 files) | 10 (J01–J10) + J07b |
| **M-A** | **F14** Notifications & Settings | All roles | **M1** | **M3** Tasbeeh | `Features/Notifications` (7 files) + `Core/Notifications` (8 files) | 9 (B08, B09, M01, M02, M06 + B10–B13 recorded) + the F01-owned M14 seam |

**File counts in that table are measured from the snapshot**, not quoted from a document: `find … -name '*.swift' | wc -l` gives `Features/Auth` 12, `Features/Onboarding` 4, `Features/ProfileSetup` 12, `Features/Tutor` 13, `Features/Notifications` 7, `Core/Auth` 7, `Core/Tutor` 9, `Core/Notifications` 8.

**Development responsibility is not authorship.** Two inherited-author situations are permanent facts of this project:

1. **F11 was reassigned M2 → M1 on 23 Nov 2026.** Every J-frame is named `…_Mohammed_202401702`, and the 13-file `Features/Tutor` baseline plus 7 test files were written by M2 before the reassignment. Saleh inherits the duty to review, extend, test and own them; commits stay attributed to their author and no `.mailmap` entry, commit author or history is rewritten to make the new allocation look original.
2. **F02's code is M1's but F02's ownership is M4's.** The reverse case exists in the same repository and must be handled with the same honesty — historical contributions are preserved in both directions.

**Four roles stay separate in every report, PR and VIVA — conflating them is what produces false attribution claims:**

| Role | What it means | F01 | F11 | F14 |
|---|---|---|---|---|
| **Implementation owner** | Accountable for the feature shipping correctly | Saleh | Saleh | Saleh |
| **Documentation contributor** | Authored the handover specification text | Tasbeeh (M3) | Tasbeeh (M3) | Tasbeeh (M3) |
| **Design-reference contributor** | Prepared and committed the PNG exports | Tasbeeh (M3) | Tasbeeh (M3) | Tasbeeh (M3) |
| **Figma frame author** | Named in the frame suffix (who drew it) | M1 `_Saleh_202300540` | **M2** `_Mohammed_202401702` | M1 `_Saleh_202300540` |
| **Future implementation author** | Whoever performs each approved task in Phases 2–5 | not yet assigned | not yet assigned | not yet assigned |

Read the table as a whole: **Saleh owns the implementation, Tasbeeh wrote the handovers and prepared the exports, M2 drew F11's frames, and the implementation commits do not exist yet.** Every line is a real contribution credited to the person who made it. The ownership column in doc 02 and the authorship in `git log` answer different questions and are not required to name the same person — a difference between them is normal, not a finding.

### 3.2 Editing access is wider than ownership — deliberately

From doc 02 §2.1:

- **M1 holds `OWNER_MODE=1`** plus `OWNED_DIRS` extended to `ios/StudyForge/StudyForge/` and `ios/StudyForge/StudyForgeTests/`, so he may edit any file in the repository: every feature, `Core/`, `StudyForgeTests/`, `docs/`, `deliverables/`, `tools/`, `backend/`, `research/`, `.github/` and the root project files.
- **M3 holds `PROJECT_WIDE=1`** with the same roots, which also relaxes the member `FORBIDDEN_RE` and lifts the feature carve-out — for her alone. One limit survives inside the broad grant: `research/sprints/` and `research/cheatsheets/` rules run first, so she may edit only **her own** contribution log and cheat sheet.
- **Both are refused `.xcodeproj` and `.xcworkspace`**, and `main`/`develop` stay closed to everyone but the owner with `--allow-protected`.
- **Local access is not GitHub access.** Neither flag grants a push, a review or a merge; merging into `develop`/`main` remains Saleh's alone.

### 3.3 Testing responsibilities (tester role — a different four features)

From doc 02 §7, M1 is **primary tester** for:

| Feature | Owner | Handover to read |
|---|---|---|
| **F03** AI Summary & Notes Generation | M2 | `docs/handover/F03-SUMMARIES.md` |
| **F05** Quiz Generation & Analytics | M2 | `docs/handover/F05-QUIZZES.md` |
| **F08** Shared Study Folders | M4 | `docs/handover/F08-FOLDERS.md` |
| **F09** Group Revision Spaces | M4 | `docs/handover/F09-GROUPS.md` |

**These four are the whole formal tester assignment — Saleh's confirmed tester duties are F03, F05, F08 and F09, and nothing else.** Two neighbouring things are *not* tester assignments and must never be logged as such:

- **doc 02 §7 also prints a "Secondary tester (cross-check)" column** naming M1 against F04, F06 and F15. That column is a **review cross-check, not an assigned test responsibility**: it appears in neither doc 02 §2.3's approved submission groups (which govern, "two per member as developer, two as tester") nor in the M1 member handover's tester table. Treat it as optional peer review if time allows — never as a deliverable, and never as evidence owed in `research/testing/`.
- **Team-leader review is a different duty** (§3.4): reading and approving every pull request and holding the architecture standard. Reviewing a colleague's PR is repository stewardship, not testing their feature, and it creates no tester record against that feature.

The rotation rule still holds: **nobody tests a feature they developed**, so F01, F11 and F14 are tested by M3, never by Saleh.

**Testing is an artefact, not an opinion.** Logs belong in `research/testing/`, one file per feature, with the scenario, the expected result, the observed result and the evidence path. A defect found in someone else's feature is reported — fixing it is optional and needs its owner's agreement, since F03/F05 belong to M2 and F08/F09 to M4.

### 3.4 Team-leader responsibilities (beyond his own three features)

Recorded across doc 02, doc 12 and doc 13 §M1:

1. **Architecture authority** — doc 19 is his document; every feature must follow it, and any exception is an owner decision, not a per-developer choice.
2. **Sole merger** — every PR into `develop`/`main` is merged by Saleh; he also writes the sprint review recording and each sprint's goal (`research/sprints/sprint-<N>/goal.md`).
3. **Code distribution** — hand each member their feature's key files with a short explanation so they can review, correct and own them instead of merely reading them.
4. **Security model** — keep `firestore.rules` and the emulator tests current as F12/F13 land; UI role gating is never accepted as authorization.
5. **macOS/Xcode verification owner** — coordinate the `xcodebuild` run, the affected test suites and the Dark/Light, Arabic RTL, VoiceOver and AX5 screenshots, and file the evidence. On the Windows authoring environment **none of this has been run**, and it must never be reported as passing.
6. **Protected branches and history** — no rebase, no re-target and no modification of the historical PRs (#168, #169, #170) without explicit approval.


### 3.5 What Saleh (and therefore his agent) must not do

Straight from doc 19 §16, doc 02 §2.1 and the M1 master prompt — these are prohibitions, not preferences:

- Do not create `F01`…`F17` folders; the mapping lives in the handover tables, not in folder names.
- Do not duplicate a `Core/` service into a feature, and do not invent a wrapper service with no responsibility.
- Do not add placeholder classes, empty folders or "coming soon" scaffolding.
- Do not implement another member's feature (F03/F05 = M2, F08/F09 = M4, F06/F07/F13 = M3, F04/F12/F16/F17 = M5).
- Do not change ownership, testers or permissions.
- Do not move or rename Swift files, or touch `project.pbxproj`, without a separate approved task and a macOS build after each feature.
- Do not reintroduce **Exam Boost** or **Study-to-Unlock** (rejected, doc 02).
- Do not rebase, re-target or re-open the historical PRs #168/#169/#170.
- Do not report a check as passing when it was not run.

### 3.6 Recommended working sequence (advisory, not authorization)

From [docs/handover/members/M1-SALEH.md](https://github.com/SalehAbdulla/IntelligentLearningPlatform/blob/234a3986718e036be4d4e3c6fc6c7698bc63c16d/docs/handover/members/M1-SALEH.md) §5, in this order:

1. **F14 M14 confirmation** — smallest change, closes a real defect (one tap currently ends the session).
2. **F14 permission-denied + inbox polish** — the denial path has no evidenced UI.
3. **F11 decision** — studio (PR #168, 41 files) versus the 13-file baseline. This is a *decision*, not a coding task.
4. **F11 screens** — reusing PR #168's work only where it is adopted, with M2's authorship preserved.
5. **F01 residuals** — A01 dot strip, A04 privacy wording, A05 legal documents (all three are owner decisions first).

Dependencies that shape the order: F01 session/role → F11 gating · F02 materials → J05 · F03/F05 output → J06/J07 · F13 → the F14 subscription row and B12 limits · F09 → the F14 "Group activity" preference.

## 4. Authoritative documentation and GitHub reference index

### 4.1 Authority order — resolve conflicts in this order

1. **docs/02** decides *who owns what* (feature list, developer, tester, editing access).
2. **docs/03** decides *what a screen must do* (screen inventory, groups A, B, J, M).
3. **docs/19** decides *how the code is structured* (MVVM layers, dependency direction, migration policy).
4. **The feature handover** (`docs/handover/Fxx-*.md`) decides *implementation detail* for that feature.
5. **Figma frames** are design evidence, not requirements: a frame that contradicts an approved decision loses, and the decision is recorded in the handover's design-state section.

When a member file and doc 02 disagree, **doc 02 wins** (handover README, line 7). When this report and any of the above disagree, the repository document wins and this report is corrected.


### 4.2 Core documentation index (repository-relative paths, pinned snapshot)

Column 1 is **repository-relative**. Prefix it with the base URL to get a working GitHub link at this exact snapshot — for example doc 02 is `https://github.com/SalehAbdulla/IntelligentLearningPlatform/blob/234a3986718e036be4d4e3c6fc6c7698bc63c16d/docs/02-FEATURE-LIST-OWNERSHIP.md`.

**Base URL:** `https://github.com/SalehAbdulla/IntelligentLearningPlatform/blob/234a3986718e036be4d4e3c6fc6c7698bc63c16d/`

| Document | What it decides | Use it when |
|---|---|---|
| `README.md` | Assessment model, deadlines, documentation index | Orienting; note the team table is stale (§4.5) |
| `CONTRIBUTING.md` | Setup, git rules, file lanes, conventions, evidence, VIVA readiness | First run on macOS |
| `docs/00-MASTER-PLAN.md` | Decoded brief, product identity, roles, innovation | Arguing scope |
| `docs/01-ROADMAP-PHASES-TODOLIST.md` | Sprint-structured roadmap with dated gates | Sequencing work |
| `docs/02-FEATURE-LIST-OWNERSHIP.md` | **Ownership, developers, testers, editing access, advanced feature** | Any ownership question — this wins |
| `docs/03-SCREEN-INVENTORY.md` | **154 screens, frame naming rule, per-screen behaviour, cut-line** | Any screen-behaviour question |
| `docs/04-TECH-ARCHITECTURE-COST.md` | System architecture, AI router tiers, cost model | Any service/tier question |
| `docs/05-DATA-MODEL-SECURITY.md` | Firestore model and security rules | Any authorization claim |
| `docs/06-DESIGN-SYSTEM.md` | Tokens, components, accessibility baseline (§1.1 is the token table `check-tokens.sh` reads) | Any colour, type, spacing question |
| `docs/07-CLINE-SKILLS-AND-TOOLING.md` | Cline skills and tooling conventions | Configuring the agent |
| `docs/08-RUBRIC-COVERAGE-MATRIX.md` | Requirement → evidence matrix | Preparing evidence |
| `docs/09-RISKS-OPEN-QUESTIONS.md` | Open questions (Q11, Q13, R26 …) referenced by the handovers | Before resolving any "small" ambiguity |
| `docs/10-SPRINT-PLAN.md` | Sprint cadence, the evidence that counts, comprehension contract | Sprint artefacts |
| `docs/11-APP-IMPLEMENTATION-VIVA.md` | Demo and VIVA expectations | Preparing the demonstration |
| `docs/12-GIT-WORKFLOW.md` | **Branch model, golden rules, commit format, PR rules, tooling** | Every commit |
| `docs/13-PER-MEMBER-TASKS.md` | Per-member task lists (M1's own list is §M1) | Personal checklist |
| `docs/14-COLLEAGUE-AI-AGENT-PROMPTS.md` | Peer agent prompts | Never for M1's own work |
| `docs/15-PROJECT-BRIEFING.md` | Project briefing narrative | Background |
| `docs/18-WINDOWS-CONTRIBUTING.md` | Windows-host contribution notes | Only if a non-macOS host is involved |
| `docs/19-FEATURE-MVVM-HANDOVER.md` | **Architecture standard, handover format, migration policy, prohibited list** | Every structural question |

### 4.3 Handover and member files in scope

| File | Content | Phase that expands it |
|---|---|---|
| `docs/handover/README.md` | Feature index, status vocabulary, how to use a handover | 1 (index only) |
| `docs/handover/members/M1-SALEH.md` | Saleh's features, tester duties, sequence, decisions, master prompt | 1 |
| `docs/handover/F01-AUTHENTICATION.md` | 15 screens, 20 test files, §12 design state, §13 tasks T1–T8, §16 limitations, Cline instructions | **2** |
| `docs/handover/F11-TUTOR.md` | 10 screens + J07b, 22 exports, §7 owner decisions, §9 layer detail, §10 acceptance matrix | **3** |
| `docs/handover/F14-NOTIFICATIONS-SETTINGS.md` | 9 screens + M14 seam, 13 exports, §5 F01/F14 boundary, §8 B10–B13 requirements | **4** |
| `docs/handover/F03-SUMMARIES.md`, `F05-QUIZZES.md`, `F08-FOLDERS.md`, `F09-GROUPS.md` | The four features Saleh **tests** | Referenced in Phase 5's testing matrix |


### 4.4 Design reference folders (exports, not authorities)

All exports are read-only, 2× (780 × 1688), and live outside the compiled app target — doc 19 §2 forbids design references inside the app target.

| Folder | Files at snapshot | Covers |
|---|---|---|
| `docs/design/f01/` | **30 PNG** | 15 dark + 15 archived-light for A01–A10, B01–B04 and M14 |
| `docs/design/f11/` | **22 PNG** | 11 dark (J01–J10 + J07b) + 11 light, light reference-only |
| `docs/design/f14/` | **13 PNG** | 9 dark (B08–B13, M01, M02, M06) + 4 light; M14 lives under `f01/`, not duplicated |

Frames are addressed as `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<id-with-dash>` (for example `85-2527` for M14). **The report never asks for a Figma call**: the exports are the evidence, and every frame it needs is already exported.

### 4.5 Documentation inconsistencies found at the snapshot (verified, not inherited)

These are recorded because a macOS agent that trusts the wrong file will do the wrong work. None of them was introduced by this report and **none is fixed by it** (no repository modification in Phase 1):

1. **`README.md`'s team table is stale.** It lists M1 as owning *F01, F02, F14* and M2 as owning *F03, F04, F05, F11*, which contradicts doc 02 §2.3 (F02 → M4, F04 → M5, F11 → M1, F12 → M5, superseded 23 Nov 2026). doc 02 governs; the README is behind it. **Do not quote the README's ownership column in a report, a PR or a VIVA.**
2. **`docs/17-FIGMA-FEATURE-MAP.md` is untracked** and appears in no branch's history. It is not part of the snapshot, so a macOS clone will not have it and this report does not rely on it.
3. **Not an inconsistency — the handover commits are Tasbeeh's own documentation contribution.** The six commits ending at HEAD — `afe20bb`, `ade2431`, `13230a5`, `4b3eb82`, `efb1fa4`, `234a398` — are authored as **`Tasbeeh Saeed <202305409@student.polytechnic.bh>`** because **she prepared these handover files and the design-reference exports herself**. The feature owner (Saleh) and the commit author (Tasbeeh) differ **by design, not by error**: authorship belongs to whoever did the work. Nothing is to be transferred, rewritten or removed, and her academic evidence stands. The only forward-looking rule is that **future implementation commits are authored by whoever performs that implementation**, so implementation credit sits with its author. The four roles are separated in §3.1.

### 4.6 Where the code actually is

| Path | Contents | Count at snapshot |
|---|---|---|
| `ios/StudyForge/StudyForge/App/` | `StudyForgeApp.swift`, `RootView.swift`, `AppContainer.swift` | 3 files |
| `ios/StudyForge/StudyForge/Features/` | 23 feature folders, **flat** (no `Views/ViewModels/Services/Models` nesting yet) | 149 `.swift` |
| `ios/StudyForge/StudyForge/Core/` | 23 domain modules (Auth, Tutor, Notifications, AI, Materials, Payments, …) | 153 `.swift` |
| `ios/StudyForge/StudyForge/DesignSystem/` | `ColorTokens`, `TypeScale`, `Spacing`, `Appearance`, `DiscardGuard`, `Components/` (**23** components) | — |
| `ios/StudyForge/StudyForge/Resources/` | `en.lproj`, `ar.lproj`, `Assets.xcassets`, `StudyForge.storekit` | **960 keys × 2 languages** |
| `ios/StudyForge/StudyForgeTests/` | Unit tests | 92 `.swift` |
| `tools/` | `check-strings.py`, `check-tokens.sh`, `check-lane.sh`, `check-commits.sh`, `commit.sh`, `new-branch.sh`, `check-release.sh`, `check-submission.sh`, `run-ios.sh` | — |


## 5. Feature-based MVVM architecture and implementation rules

Source: [docs/19-FEATURE-MVVM-HANDOVER.md](https://github.com/SalehAbdulla/IntelligentLearningPlatform/blob/234a3986718e036be4d4e3c6fc6c7698bc63c16d/docs/19-FEATURE-MVVM-HANDOVER.md). This section is the operating manual; read §1–§5 and §13 of doc 19 before writing a line of Swift, exactly as the handovers instruct.

### 5.1 Target structure

```
StudyForge/
├── App/                     application entry · navigation coordination · dependency container
├── Features/
│   └── <Feature>/
│       ├── Views/           SwiftUI views, one screen per file
│       ├── ViewModels/      observable state and commands
│       ├── Services/        feature-specific services (only if the feature owns one)
│       └── Models/          feature-specific types
├── Core/                    shared domain services · Networking · Storage · Analytics
├── DesignSystem/            Colors · Typography · Components · Theme
├── Shared/                  Extensions · Protocols · Utilities
└── Resources/               en.lproj · ar.lproj · Assets.xcassets
```

**The rule that matters more than the folders — dependencies point downwards only:**

```
App ──▶ Features ──▶ Core ──▶ DesignSystem ──▶ (Foundation)
```

A `View` never reaches into another feature. A `Core` type never imports a `Feature`. A `DesignSystem` component never knows about a screen.

### 5.2 What each layer owns

| Layer | Owns | Must not |
|---|---|---|
| `App/` | Launch, root view, the dependency container (`AppContainer`), which feature is shown | Contain screen layouts |
| `Features/<F>/Views` | Layout, composition, accessibility wiring, previews | Contain business rules or call Firebase directly |
| `Features/<F>/ViewModels` | Screen state, validation, commands, mapping errors → `AppError` | Import views or hold `View` types |
| `Features/<F>/Services` | Feature-only I/O or orchestration — **≥1 real type, or the folder does not exist** | Duplicate a shared `Core/` service |
| `Features/<F>/Models` | Types used only by that feature | Re-declare a shared model |
| `Core/` | Domain services shared by 2+ features, plus `Networking`/`Storage`/`Analytics` adapters | Import `Features/` |
| `DesignSystem/` | Tokens and reusable components | Know feature names or read feature state |
| `Shared/` | Extensions, protocols, utilities with no better home (**only when a member exists**) | Become a dumping ground |
| `Resources/` | `.lproj` catalogues, asset catalogue, StoreKit config | Hold design references (those live in `docs/design/`) |

**Applied to Saleh's three features, this yields three concrete conclusions** (each is a *proposed* mapping, not a performed move — doc 19 §13):

- **F01** — every service it uses is already shared (`Core/Auth`, `Core/Profile`), so **`Features/Auth/Services/` is not created**. `OnboardingStore` is feature-specific and *would* move to `Features/Onboarding/Services/` in an approved relocation; it stays where it is today.
- **F11** — a `Features/Tutor/Services/` layer is justified **only** if AI review drafting moves into F11; today it does not exist, so the folder is not created.
- **F14** — `Core/Notifications/*` stays shared and injected through `AppContainer`; **no wrapper service** is written, because the authorizer, scheduler and store already serve that role.


### 5.3 Naming

- Types carry their feature: `<Feature><Thing>View`, `<Feature><Thing>ViewModel`, `<Feature><Thing>Service`, `<Feature><Thing>`. Services are protocol-first: `AuthService` (protocol) + `FirebaseAuthService` + `MockAuthService`.
- One screen per view file; the file name **is** the type name.
- No `Manager` / `Helper` / `Utils` when a domain word exists.

### 5.4 Dependency injection

Everything a feature needs arrives through **`AppContainer`** (`ios/StudyForge/StudyForge/App/AppContainer.swift`). Protocols in, implementations injected at the root. **No singletons, no `.shared`, no service constructed inside a view.** Tests inject fakes the same way — which is why `MockAuthService`, `InMemoryCourseStore` and `InMemoryNotificationAuthorizer` exist.

**Rule for every screen this report specifies:** if a new dependency is needed, it is declared as a protocol, implemented twice (real + fake), and composed in `AppContainer`. It is never reached for globally.

### 5.5 State, loading and errors

- **`LoadState`** (`Core/State/LoadState.swift`) for idle / loading / loaded / failed.
- **`AppError`** (`Core/State/AppError.swift`) for everything user-facing; its `title`, `message` and `recoveryAction` are already localised, so a view never invents error copy.
- Views render **`SFErrorBanner` / `SFErrorView` / `SFEmptyStateView` / `SFLoadingView`** — no ad-hoc error UI, no bespoke spinner, no custom "oops" copy.

### 5.6 Localisation and RTL

- Every visible string comes from **`L10n`** (`Core/Localisation/L10n.swift`) and exists in **both** catalogues: `en.lproj/Localizable.strings` and `ar.lproj/Localizable.strings`, currently **960 keys each — verified by counting quoted keys at the snapshot**; `tools/check-strings.py` enforces parity.
- **No string literals in views.**
- Layout uses **leading/trailing**, never left/right; anything that must mirror is verified in Arabic.
- Consequence for F11 specifically: the design frames carry English copy only, and the **Arabic copy ownership decision** (TutorStudio.strings from PR #168 versus `L10n` in the baseline) is open — see Phase 3.

### 5.7 Design tokens

`ColorTokens`, `TypeScale`, `Spacing`, `Radius`, `Layout` only — **no literal colours, font sizes, paddings or corner radii**. `tools/check-tokens.sh` keeps `docs/06` §1.1 and `ColorTokens.swift` in agreement (25 colour tokens), and it fails in either direction: an undocumented token is drift just as much as a missing one.

### 5.8 Concurrency

`@MainActor` on view models · `async` services · **no `Task { }` inside a view body** · cancellation respected on disappear. Swift 6 strict concurrency is the compile-time enforcement, so a violation is a build error rather than a review comment.

### 5.9 Accessibility baseline (non-negotiable, and currently unverified for all three features)

44 pt minimum targets · labels on every icon-only control · `.isHeader` on headings · decorative images hidden · Dynamic Type to **AX5** · VoiceOver order matching visual order · **no colour-only state**. The handovers add per-screen specifics (for example F14's B10 "Large text example" preview must be a **live sample, not a screenshot**).

### 5.10 Testing expected per layer

| Layer | Expected |
|---|---|
| ViewModel | Unit tests for validation, state transitions, error mapping |
| Service | Unit tests against a fake backend, **failure paths included** |
| Model | Pure logic tests (parsing, rules, formatting) |
| View | No unit tests — verified by the screen's pass/fail scenarios plus screenshots |

This is why the handovers say "**nothing here proves the UI**": 92 test files exist, and not one of them renders `SplashView`, `M14` or the review queue.


### 5.11 Definition of done (all eight, no partial credit)

1. Builds for the Simulator **and** on device.
2. `check-strings` and `check-tokens` pass.
3. Every screen's **pass** scenario demonstrated **and** its **fail** scenario demonstrated.
4. Arabic RTL checked.
5. AX5 walked with VoiceOver.
6. Dark **and** Light checked.
7. Screenshots recorded in the sprint log.
8. The handover file updated if behaviour differs from the specification.

Items 1 and 3–7 require macOS and a device/Simulator. In the authoring environment they are **NOT RUN**, and no section of this report may be read as evidence that they passed.

### 5.12 Migration policy — read before moving any file

1. **Relocation is a separate, approved task per feature.** Never mix a move with a behaviour change.
2. **Moving a file edits `StudyForge.xcodeproj`.** Do it on macOS, build after each feature, never move two features in one commit.
3. **These paths are load-bearing for CI — do not move them:** `DesignSystem/ColorTokens.swift`, `DesignSystem/TypeScale.swift`, `DesignSystem/Spacing.swift`, `Resources/*.lproj/*.strings` (consumed by `tools/check-tokens.sh` and `tools/check-strings.py`).
4. **Do not rename types during a move.** 92 test files reference type names, not paths; a rename breaks them silently.
5. **Keep shared services in `Core/`.** If two features use it, it is not a feature service.
6. **No empty folders, no placeholder types.** A layer exists when it holds a real type.
7. **One commit per moved file** (doc 12 §5.1), message naming the feature scope.

**Therefore: F01, F11 and F14 keep their flat folders in Phases 2–4.** The report maps files to target layers; it does not move them.

### 5.13 Where the code stands against this standard (measured, not claimed)

doc 19 §12 measured compliance at `c362ce5`. Re-measured at the published snapshot `234a398` for this report:

| Layer | Present? | Evidence at `234a398` |
|---|---|---|
| `App/` | **Yes** | `AppContainer.swift`, `RootView.swift`, `StudyForgeApp.swift` — 3 files, matches the target |
| `Features/` nested layers | **No — 0 of 23 folders** | 23 feature folders, all **flat**: `FooView.swift` and `FooViewModel.swift` side by side, 149 `.swift` |
| `Core/` | **Yes, by domain** | 23 modules, 153 `.swift`; `Networking`/`Storage`/`Analytics` are **not** folders because their adapters sit inside domain modules (`Core/AI`, `Core/Summaries`, …) |
| `DesignSystem/` | **Yes** | `ColorTokens`, `TypeScale`, `Spacing`, `Appearance`, `DiscardGuard`, `Components/` (**23**) |
| `Shared/` | **No** | No extension or utility has needed a home yet |
| `Resources/` | **Yes** | `en.lproj`, `ar.lproj` (960 keys each), `Assets.xcassets`, `StudyForge.storekit` |

**Conclusion, stated exactly:** the project is **not yet fully compliant** with doc 19. The systemic gap is the `Views/ ViewModels/ Services/ Models/` nesting, and it is a **relocation** task (5.12), not a redesign. Nothing in Phases 2–4 of this report requires that relocation to happen first.


## 6. Overall current implementation status and scope boundaries

### 6.1 The status vocabulary used everywhere in this report

| Status | Meaning |
|---|---|
| **🟡 Handover Prepared** | The specification is written and every allocated screen has its frame ID or a recorded reason none was located — but **visual/runtime verification is pending** |
| **✅ Verified** | Reachable only after the runtime pass in doc 19 §11; **no F01, F11 or F14 screen is in this state** |
| **⬜ not started** | No handover file exists yet (F04, F06, F07, F12, F13, F16, F17) |
| **Testing pending** | Code exists in source; behaviour never executed |
| **Missing** | Absent after reading the file — the specific file is named |
| **Not evidenced in scope** | Not found in the inspected branch; this is **not** a repository-wide absence claim |

### 6.2 The measured baseline (verified on this snapshot)

| Fact | Value | How verified |
|---|---|---|
| Feature folders | **23** for 17 features (plus `Search`, `Profile`, `ProfileEdit`, `AISpike`, `DesignSystemGallery`) | `ls ios/StudyForge/StudyForge/Features` |
| Feature source files | **149** `.swift` | `find … -name '*.swift' \| wc -l` |
| Core modules / files | **23** modules, **153** `.swift` | `ls Core`, `find Core -name '*.swift'` |
| Design-system components | **23** | `ls DesignSystem/Components \| wc -l` |
| Test files | **92** `.swift` | `find ios/StudyForge/StudyForgeTests -name '*.swift'` |
| Localisation | **960 keys** in `en` and **960** in `ar` | quoted-key count in both `.strings` files |
| Design exports in scope | F01 **30**, F11 **22**, F14 **13** PNG | `ls docs/design/f0*` |
| Tracked design exports, all features | **172** | `git ls-files docs/design` |
| Worktree | 29 untracked, **0 modified tracked** | `git status --porcelain` |

### 6.3 Per-feature status of Saleh's three features

**F01 — Authentication & Role-Based Onboarding** (🟡 Handover Prepared, 15 screens)

| Aspect | Status |
|---|---|
| Written specification | Complete (57 KB, 576 lines): feature card, structure, views, view models, services, models, dependencies, resources, 20 test files, screen specs, design state, tasks T1–T8, limitations, Cline instructions |
| Source implementation | **12 screens implemented in source**; A01–A10 and B01–B04 covered by `Features/Auth` (12 files), `Features/Onboarding` (4), `Features/ProfileSetup` (12), hosted by `Features/Home/SignedInHomeView.swift` |
| Confirmed gap | **M14 confirmation presentation missing** — `Features/Notifications/SettingsView.swift` calls `signOut()` immediately |
| Other open items | A05 legal links are a **release blocker** (documents not published, non-tappable); A01 dot strip, A04 privacy wording, A06/A05 frame redraws (Figma only) |
| Design evidence | 15 dark + 15 light exports; M14 located (`85:2527` / `1:882`) and exported |
| Open owner decisions | **D1–D5** (splash dots, privacy wording, legal documents, M14 scope, light-mode sign-off) |
| Runtime evidence | **None.** No test covers the views; no device pass exists |

**F11 — Tutor Content Studio** (🟡 Handover Prepared, 10 screens + J07b)

| Aspect | Status |
|---|---|
| Written specification | Complete (19 KB): ownership, 11 frames with node IDs, visual spec, existing code and navigation, business rules, states, MVVM mapping, acceptance, 10-step protocol, layer detail for J02–J05/J07b/J08–J10, acceptance matrix |
| Source implementation (branch) | **13 files** in `Features/Tutor` + **9** in `Core/Tutor`. Only `TutorDashboardView` (J01) is **application-reachable**, via `SignedInHomeView.swift:555` gated by `session?.isTutor == true` |
| Historical work | **PR #168 (`c68c941`)** holds **41** `Features/Tutor` files — M2's work. The studio graph is **internally connected but application-unreachable** (no non-preview entry point). Preserve it; do not recreate or reattribute it |
| Screens with source | J01 (reachable), J03, J06, J07, J09 exist as views + view models; J02, J04, J05, J07b, J08, J10 are **unverified / PR-only / absent** — see the §10 acceptance matrix in the handover |
| Server authorization | **Unproven.** UI gating is not enforcement; `firestore.rules` must be verified separately |
| Open owner decisions | **5** — studio vs baseline, wiring, J06 source (live F03/F05 vs static), J08 delivery, Arabic copy ownership |
| Runtime evidence | **None** |


**F14 — Notifications & Settings** (🟡 Handover Prepared, 9 screens + the F01-owned M14 seam)

| Aspect | Status |
|---|---|
| Written specification | Complete (16 KB): ownership and boundaries, 9 frames + M14 + unlocated M03/M04, inspected visual spec, verified code and gaps, the F01/F14 boundary, rules/states/acceptance, MVVM mapping, B10–B13 requirements, acceptance matrix |
| Implemented in source | Settings host navigation (`SignedInHomeView.swift:504`), preferences + `FileNotificationStore` persistence, primer → system prompt (`NotificationPreferencesView:70` + `NotificationAuthorizer`), inbox (`NotificationsInboxView/VM` at `:472`), appearance (`DesignSystem/Appearance.swift` + `RootView.preferredColorScheme`) |
| Partial | **Permission denied** — only `InMemoryNotificationAuthorizer` in tests; **no denial UI evidenced** |
| Seam only | **Scheduling/delivery** — `NotificationScheduler`, `NotificationReminderPlanner`, `StudyNotification` exist with **no proof a notification is posted** |
| Missing | **Sign-out confirmation** (immediate `signOut()`) · **in-app language switch** (B11) · dedicated B13 Account and B12 AI & data screens **not evidenced in scope** |
| Unassigned design | **B10–B13 carry feature tag "−" in docs/03**; they are Settings-associated surfaces, **not** assigned to F14 by the handover. Implement only after an explicit owner decision |
| Not located | `130_Push_StudyReminder` / `131_Push_QuizDue` — **not asserted absent**, simply not found in the inspected scope |
| Tests | `NotificationStoreTests`, `NotificationViewModelTests`; **no** dedicated settings, appearance, language or permission-denial tests found |
| Runtime evidence | **None** |

### 6.4 The four things this snapshot does **not** prove

1. **No build.** No `xcodebuild` run is recorded anywhere for F01, F11 or F14 on this snapshot.
2. **No test run.** 92 test files exist; their current pass/fail state on macOS is unknown, and the F15 engine suite already carries one **recorded failing test** (not fixed, not M1's).
3. **No visual or accessibility pass.** No Dark/Light comparison, no Arabic RTL screenshot, no VoiceOver walk, no AX5 evidence for any of the **35** screens in scope (15 + 11 + 9, M14 counted once).
4. **No server-side authorization evidence.** `firestore.rules` was not exercised; F11's tutor gating and F14's per-device preferences are UI-level facts only.

### 6.5 Scope boundaries for the whole report

**In scope (Phases 2–5):** F01 (A01–A10, B01–B04, M14), F11 (J01–J10 + J07b), F14 (B08, B09, M01, M02, M06 and the M14 presentation seam, **plus B10–B13 documented as candidate surfaces**), their `Core/` dependencies, their tests, their exports, and the macOS verification protocol for all of it.

**Out of scope — excluded until an explicit owner decision says otherwise:**

| Excluded | Why |
|---|---|
| **B10–B13** — *documented, not yet authorised* | These are **Settings-associated candidate screens** and they **stay in this report**: Phase 4 specifies them from the inspected evidence. What is withheld is **authorisation to implement**, not coverage. docs/03 leaves their feature tag unassigned, so formal ownership and scope require **Saleh's confirmation** (F14 §7 decision 1). Documentation coverage is not permission to code. |
| **Implementation of B10–B13** — blocked | Until the ownership decision in §6.6 is closed, no code, no route and no placeholder is created for them |
| **In-app language switch** | Not implemented, must not be faked (F14 §7 decision 5; B11 row stays read-only) |
| **M03/M04 push frames (130/131)** | Not located; delivery capability unproven |
| **F11 studio wiring** | Depends on the studio-vs-baseline decision; PR #168 is not to be re-targeted or rebased without approval |
| **Delete account flow (B13)** | Requires destructive confirmation, server deletion and re-authentication — none verified |
| **Offline-copy retention** | M14's "Keep offline copies" control is a **design requirement, not a capability**; storage semantics unverified |
| F02, F03, F04, F05, F06, F07, F08, F09, F10, F12, F13, F15, F16, F17 implementation | Other members' features. F03/F05/F08/F09 are **tested** by Saleh, not implemented |
| File relocation, `project.pbxproj` edits, type renames | Separate approved macOS task (doc 19 §13) |
| Exam Boost (D29), Study-to-Unlock (D30) | Rejected; never reintroduced |
| Any Figma write, re-export or frame redraw | The handover audit is closed; frame redraws (T5, T6) are Saleh's Figma-only follow-ups, outside this report |


### 6.6 The open-decision backlog this report must not resolve

Every item below is a **pending owner decision**. An agent that "just picks one" invalidates the evidence chain, so they are listed here once and expanded in the phase that owns them.

| Feature | Decision | Phase that expands it |
|---|---|---|
| F01 | D1 splash dot strip · D2 privacy wording ("data" vs "material") · D3 when legal documents exist · D4 M14 scope (dialog now, copies later — or both deferred) · D5 light-mode sign-off scope | 2 |
| F11 | 1 studio (PR #168) vs 13-file baseline · 2 if studio, wire an entry point or keep the dashboard root · 3 J06 source — live F03/F05 output or a static queue · 4 J08 encouragement — real delivery channel or logging only · 5 Arabic copy — `TutorStudio.strings` (PR) or `L10n` (baseline) | 3 |
| F14 | 1 do B10–B13 belong to F14 · 2 screens or sections of B08 · 3 M14 dialog only, or plus the offline-copies control · 4 are 130/131 screens or documentation artefacts · 5 is an in-app language switch in scope | 4 |
| Cross-cutting | PR #168–#170 base branch and de-stacking; whether relocation into `Views/ViewModels/...` is approved at all, and in which order | 5 |

**One rule about decisions:** a decision is closed only by Saleh in writing (a document edit or an explicit instruction in the conversation), and the handover's design-state section records it. Silence is not approval, and a frame is not a decision.

### 6.7 Phase 1 completion statement

**Phase 1 of 5 is complete.** The six foundation sections are written and self-contained: purpose and evidence rules (§1), the published snapshot and the branch/commit rules that bind any macOS session (§2), Saleh's developer, tester and team-lead duties including the prohibitions (§3), the authority order and full documentation index with pinned GitHub links (§4), the feature-based MVVM standard with the migration policy and the measured compliance gap (§5), and the per-feature status with explicit scope boundaries and an untouched decision backlog (§6).

**What Phase 1 deliberately did not do:** no repository file was created, edited, staged, committed or pushed; no branch was changed; no PR was touched; no Figma call was made; no implementation code was written; no decision was resolved; and no check was reported as passing that was not run.

**What later phases inherit from Phase 1** — these are the invariants every subsequent section must respect:

1. Paths are **repository-relative**; links are pinned to `234a398` unless a newer snapshot is explicitly published.
2. Every statement carries an evidence label from §1.4, and "not evidenced in scope" is never upgraded to "absent".
3. Historical contributions (M2's F11 frames and code, M1's pre-reassignment F02 code) are preserved verbatim, with ownership and authorship kept distinct.
4. No screen, view model or service is described as working until a macOS run exists.
5. Decisions in §6.6 stay open until Saleh closes them.

| Phase | Adds | Entry condition |
|---|---|---|
| **2** | F01 detailed implementation specification, source-file inventory, per-screen existing/remaining, acceptance and test mapping | Phase 1 accepted |
| **3** | F11 detailed specification, historical Tutor Studio reuse analysis (PR #168 vs baseline), source-file inventory | Phase 2 accepted, or parallel if independent |
| **4** | F14 detailed specification and source-file inventory, including the F01/F14 M14 boundary | Phase 1 accepted |
| **5** | Cross-feature dependencies, decision register, implementation roadmap, testing matrix, macOS verification protocol, final quality review, standalone Master Cline Prompt | Phases 2–4 accepted |

---

*End of Phase 1. File: `StudyForge-M1-Saleh-Complete-Implementation-Report.md`. Prepared outside the repository; no repository state was altered.*


---

# Phase 2 · Section 7 — F01 Authentication & Role-Based Onboarding

> **What this section is.** The implementation handover for **F01**, written so a macOS Cline agent can execute it screen by screen. It merges three sources: the published handover (`docs/handover/F01-AUTHENTICATION.md`, measured at `c362ce5`), the repository files read at `234a398`, and this report's Phase 1 rules (§5 architecture, §6.5 scope).
> **What it is not.** It is not a design audit and not an implementation. No Swift file was created or edited, no Figma call was made, and no macOS run was performed while writing it. Every "existing" statement is **source inspection at `234a398`**; every runtime claim is marked NOT RUN.
> **Evidence labels** follow §1.4: *verified in source* · *testing pending* · *missing* · *approved deviation* · *pending owner decision*.

## 7.1 Official feature requirements

### 7.1.1 The requirement, verbatim from doc 02 §4

| Field | Value |
|---|---|
| **Feature** | F01 — Authentication & Role-Based Onboarding |
| **User roles** | **All** (student, tutor, admin) |
| **Main task** | *"Get a verified user onto the correct role-specific home screen"* |
| **Documented flow** | *"Launch → Splash → Onboarding (3) → Sign up email → Verify email → Profile wizard → Role home. **There is no role step**, and none may be added: `role` is server-owned, the security rules accept only `student` on create and pin it on update, and tutor/admin roles arrive as custom claims granted out of band. A10's role picker is therefore a recorded deviation rather than a shipped screen (docs/03 §A, A10; docs/09 Q13), and no self-selected privileged role is authorised."* |
| **Developer / tester** | **M1 Saleh** / **M3 Tasbeeh** (doc 02 §2.3 group M-A) |
| **Allocated screens** | **15** — A01–A10, B01–B04, M14 (doc 02 §3) |
| **Priority** | P0 for A01–A10 and B01–B04; M14 is the recorded confirmation requirement inside B08 |
| **Data touched** | `users/{uid}`, `users/{uid}/private`, Auth custom claims (`role`, `plan`, `groupIds`) |

### 7.1.2 Scope: what F01 owns, and what merely passes through it

| In F01 | Boundary — owned elsewhere |
|---|---|
| A01 splash, A02–A04 pager, A05 sign-up, A06 verification status, A07 log-in, A08 reset request, A09 reset confirmation (deviation row), A10 role select (deviation row) | **A09** is not built by decision: reset completes on the provider's hosted page (docs/09 R22) |
| B01 academic step, B02 learning style, B03 study goals, B04 completion summary (screens) | **B02's value is consumed by F03** (summary prompt), **B03's answers by F06** (planner), **B04's destination is F07's B05** screen. Screen development is M1's; **feature ownership and testing stay with F03/F06/F07** (F01 §11, doc 02 §7) |
| Session, role claims, verification gate, profile-complete gate (routing) | **F11** consumes the role gate (`isTutor`); **F14** owns the Settings host; **M14's sign-out semantics are F01's**, its presentation lives in F14's folder |
| The M14 confirmation requirement | **Offline-copy retention** is unverified; the "keep offline copies" control is a **design requirement, not a capability** (F01 §16, F14 §5) |

**Three prohibitions that define F01's shape** (F01 §Cline instructions, doc 19 §16): no role-selection step, no OTP entry screen, no in-app password reset. Face ID and "Continue with Apple" are **approved deferrals**, not missing features, and are never shipped as dead controls.

### 7.1.3 Feature-level acceptance criteria

F01 is demonstrably complete when, on a device: a cold launch shows A01 and resolves to exactly one destination; a new student can register, verify by email, complete the wizard and land on the signed-in home; a returning student reaches the same home without a log-in flash; an unverified student cannot reach the home; a mistyped address can be escaped by signing out; a reset request cannot reveal whether an account exists; and sign-out from Settings asks for confirmation. Each screen's own pass/fail pair is in §7.3; the feature-level fail is **any** of: unverified session reaching home, a client-side role write, a single-tap sign-out, or two contradictory privacy claims on A04.


## 7.2 Current implementation inventory

**Reading the tables.** Paths are repository-relative to the repository root (`ios/StudyForge/StudyForge/…`). Line counts are from `wc -l` at `234a398`. *Reachable* answers one question only: **is this type reached by a non-preview application call site?** — a `#Preview` is not reachability. *Action* is the required work in §7.6, or `none` when the file already satisfies the handover.

### 7.2.1 Views and view models — `Features/Auth` (12 files, 1,601 lines)

| File · symbol | Responsibility | Current implementation | Reachable | Required action | Dependencies · tests |
|---|---|---|---|---|---|
| `Features/Auth/SplashView.swift` · `SplashView` (115) | A01 loading state while auth resolves | **Implemented.** `@ScaledMetric` tile clamped at 168 pt, drawn brand mark, `L10n.splashTagline`, circular `ProgressView` + caption, one combined a11y element | **Yes** — `RootView:101`, `:138` | `none` (verify only) | `L10n`, `ColorTokens`, `Spacing`, `Layout` · no view test |
| `Features/Auth/AuthFlowView.swift` · `AuthFlowView`, `Route` (70) | Signed-out navigation stack: log-in ↔ sign-up ↔ reset | **Implemented.** Typed `[Route]` path; sign-in does **not** navigate here (auth state drives `RootView`) | **Yes** — `RootView:158` | `none` | `AppContainer`, three screens · no view test |
| `Features/Auth/LoginView.swift` · `LoginView` (164) | A07 email/password entry | **Implemented.** Header + `SFErrorBanner` + `SFTextField`/`SFPasswordField` + primary button + footer links; `SFErrorBanner` retry calls `submit()` | **Yes** — `AuthFlowView:37` | `none` | `LoginViewModel`, DS components · `AuthViewModelTests` |
| `Features/Auth/LoginViewModel.swift` · `LoginViewModel` (128) | A07 state, validation, error routing | **Implemented.** `@MainActor @Observable`; `email`, `password`, `isSubmitting`, `error: AppError?`, `fieldErrors: [Field: String]`, `hasAttemptedSubmit`; `didEdit(_:)`, `submit()`; local validation before any network call; `.wrongCredentials` deliberately stays in the banner | **Yes** | `none` | `AuthService`, `AuthInput`, `AuthError.asAppError` · `AuthViewModelTests`, `AuthInputTests`, `AuthErrorMappingTests` |
| `Features/Auth/SignUpView.swift` · `SignUpView` (196) | A05 registration | **Implemented.** Name/email/password, `SFPasswordStrengthMeter` shown only when non-empty and error-free, **non-tappable** legal sentence drawn as one `AttributedString` | **Yes** — `AuthFlowView:49` | **T-F01-06** (legal links) — *decision-blocked (D3)* | `SignUpViewModel`, `SFPasswordStrengthMeter` · `AuthViewModelTests` |
| `Features/Auth/SignUpViewModel.swift` · `SignUpViewModel` (132) | A05 state, live strength, error routing | **Implemented.** `displayName/email/password`, `passwordStrength` recomputed from the field, `passwordRules` always three with satisfied flags, `emailAlreadyInUse` routed to the email field | **Yes** | `none` | `PasswordEvaluator`, `PasswordStrength`, `AuthInput` · `AuthInputTests`, `PasswordEvaluatorTests` |

| `Features/Auth/EmailVerificationView.swift` · `EmailVerificationView` (173) | A06 verification **status** (approved deviation from the OTP frame) | **Implemented.** Envelope glyph (decorative), heading echoing the address, error banner, still-unverified notice, `didSend` confirmation, check-now primary, resend with countdown label, wrong-address sign-out | **Yes** — `RootView:146` when `!session.isEmailVerified` | `none` (dark frame redraw is Figma-only, T5) | `EmailVerificationViewModel`, `SFErrorBanner` · `EmailVerificationTests` |
| `Features/Auth/EmailVerificationViewModel.swift` · `EmailVerificationViewModel` (184) | A06 resend cooldown + explicit re-query | **Implemented.** `isSending`, `isChecking`, `didSend`, `isStillUnverified`, `resendSecondsRemaining`; `sendVerification()`, `checkVerification()` via `refreshSession()`, `signOut()`, `tickCountdown()`; cooldown `Task` held in a `Mutex` and cancelled in `deinit` | **Yes** | `none` | `AuthService` · `EmailVerificationTests` |
| `Features/Auth/ForgotPasswordView.swift` · `ForgotPasswordView` (126) | A08 request form **and** sent confirmation in one screen | **Implemented.** `didSend` swaps the form for a confirmation panel; backward gesture cannot return to a submitted form | **Yes** — `AuthFlowView:56` | `none` | `ForgotPasswordViewModel` · `AuthServiceTests` (reset send) |
| `Features/Auth/ForgotPasswordViewModel.swift` · `ForgotPasswordViewModel` (89) | A08 anti-enumeration | **Implemented.** Local **email-shape check only** (`AuthInput.isPlausibleEmail`), then `sendPasswordReset`; `didSend` set for **every** address; conditional copy "If an account exists for …" | **Yes** | `none` | `AuthService` · `AuthServiceTests` |
| `Features/Auth/DemoAccounts.swift` · `DemoAccounts` (92) | Seeded demo identities for demonstrations | **Implemented** | **Only through** the DEBUG switcher | `none` (never shipped as a student surface) | `MockAuthService` · `DeveloperAccountSwitcherTests` |
| `Features/Auth/DeveloperAccountSwitcher.swift` · `developerAccountSwitcher(_:)` (232) | DEBUG-only role/demo switch on the log-in root | **Implemented**, DEBUG-gated | **Yes, DEBUG builds only** — `AuthFlowView:45` | `none` — confirm it stays compiled out of Release before the VIVA | `AppContainer`, `MockAuthService` · `DeveloperAccountSwitcherTests` |

### 7.2.2 Views and models — `Features/Onboarding` (4 files, 499 lines)

| File · symbol | Responsibility | Current implementation | Reachable | Required action | Dependencies · tests |
|---|---|---|---|---|---|
| `Features/Onboarding/OnboardingView.swift` · `OnboardingView` (191) | A02–A04 three-page pager | **Implemented.** `TabView` with `indexDisplayMode: .never`; `SFPageDots` footer; Skip with hint; primary button; `SFPipelineDiagram` on A03; three claims on A04 in a `primaryContainer` card; hero symbol hidden from VoiceOver | **Yes** — `RootView:152` | `none` — **verification only**: dot count/active treatment, swipe-never-completes | `OnboardingViewModel`, `SFPageDots`, `SFPipelineDiagram` · `OnboardingTests` |
| `Features/Onboarding/OnboardingViewModel.swift` · `OnboardingViewModel` (98) | Pager state machine | **Implemented.** `index`, `isFinished`, `page`, `isOnLastPage`, `position`, `pageCount`, `primaryTitle`, `skipTitle`; `advance()` completes on the last page, `select(_:)`, `didSwipe(to:)` clamps and never completes, `skip()` completes | **Yes** | `none` | `OnboardingStore` · `OnboardingTests`, `OnboardingStoreTests` |
| `Features/Onboarding/OnboardingStore.swift` · `OnboardingStore` (protocol), `UserDefaultsOnboardingStore`, `InMemoryOnboardingStore` (90) | Persisted "pager completed" flag | **Implemented**, protocol-first with a test double | **Yes** — `AppContainer:314` | `none` | `UserDefaults` · `OnboardingStoreTests` |
| `Features/Onboarding/OnboardingPage.swift` · `OnboardingPage`, `PipelineStep` (120) | Three-page content model + pipeline steps | **Implemented.** `rawValue` is the page index; `symbolName`, `title`, `body`, `isLast`, `position`, `count` | **Yes** | `none` | `L10n` · `OnboardingTests` |


### 7.2.3 Views and view models — `Features/ProfileSetup` (12 files, 1,720 lines)

| File · symbol | Responsibility | Current implementation | Reachable | Required action | Dependencies · tests |
|---|---|---|---|---|---|
| `Features/ProfileSetup/ProfileSetupFlowView.swift` · `ProfileSetupFlowView` (119) | B01–B04 wizard container and step navigation | **Implemented.** Drives `ProfileSetupFlowModel`, injects profile service + catalogue, honours `startingAt`, calls `onFinish` from B04 | **Yes** — `RootView:117` | `none` | `ProfileService`, `CourseCatalogueStore`, `ProfileSetupAnswers` · `ProfileSetupFlowModelTests` |
| `Features/ProfileSetup/ProfileSetupFlowModel.swift` · `ProfileSetupFlowModel` (90) | Step state machine | **Implemented.** `step`, `answers`, `isComplete`; `record(_:)` overloads for academic/style/goals; `advance()` | **Yes** | `none` | `ProfileSetupStep`, `ProfileSetupAnswers` · `ProfileSetupFlowModelTests` |
| `Features/ProfileSetup/ProfileSetupStep.swift` · `ProfileSetupStep` (84) | Step enum, labels, resume logic | **Implemented.** `number` (1-based), `label` from `L10n.profileStep`, `next`, `hasAnswer(in:)`, `resumePoint(for:)`, `designedCount` | **Yes** | `none` | `StoredProfile`, `L10n` · `ProfileSetupStepTests` |
| `Features/ProfileSetup/ProfileSetupAnswers.swift` · `ProfileSetupAnswers` (64) | Collected answers (academic / style / goals) | **Implemented.** Optional fields + initialiser from `StoredProfile`, so a resumed wizard summarises the whole profile | **Yes** | `none` | `AcademicProfile`, `LearningStyle`, `StudyGoals` · `ProfileSetupAnswersTests` |
| `Features/ProfileSetup/ProfileSetupAcademicView.swift` · `ProfileSetupAcademicView` (279) | B01 institution, major, year, subjects | **Implemented.** Free-text institution/major, segmented year, `SFChoiceChip` subjects, `SFChipFlow`, add-a-subject field (`draftCourse`), inline error | **Yes** | `none` | `ProfileSetupAcademicViewModel`, `CourseCatalogueStore` · `ProfileSetupAcademicTests` |
| `Features/ProfileSetup/ProfileSetupAcademicViewModel.swift` · `ProfileSetupAcademicViewModel` (219) | B01 validation and catalogue matching | **Implemented.** Minimums enforced, a typed subject name is its own id, a name matching a known course selects that course | **Yes** | `none` | `AcademicCatalogue`, `ProfileService` · `ProfileSetupAcademicTests` |
| `Features/ProfileSetup/ProfileSetupLearningStyleView.swift` · `ProfileSetupLearningStyleView` (123) | B02 four style cards | **Implemented.** `SFRadioCard` with written preview lines; selection uses border **and** checkmark, not colour alone | **Yes** | `none` — verify the stored value is what F03 reads | `ProfileSetupLearningStyleViewModel`, `SFRadioCard` · `ProfileSetupLearningStyleTests` |
| `Features/ProfileSetup/ProfileSetupLearningStyleViewModel.swift` · `ProfileSetupLearningStyleViewModel` (118) | B02 single-choice state | **Implemented.** Continue disabled until a style is chosen | **Yes** | `none` | `LearningStyle` · `ProfileSetupLearningStyleTests` |

| `Features/ProfileSetup/ProfileSetupStudyGoalsView.swift` · `ProfileSetupStudyGoalsView` (119) | B03 weekly hours + target grade | **Implemented.** `SFSlider` (1–40 h, default 12), `SFSegmentedField` grades A–D, Finish | **Yes** | `none` — **no exam-date control** (approved deferral, docs/09 Q11) | `ProfileSetupStudyGoalsViewModel`, `SFSlider` · `ProfileSetupStudyGoalsTests` |
| `Features/ProfileSetup/ProfileSetupStudyGoalsViewModel.swift` · `ProfileSetupStudyGoalsViewModel` (120) | B03 validation and persistence | **Implemented.** Range 1–40, grade required; both values stored and **nothing reads them yet** (F06's planner is the reader) | **Yes** | `none` — cross-feature confirmation with M3 | `StudyGoals`, `ProfileService` · `ProfileSetupStudyGoalsTests` |
| `Features/ProfileSetup/ProfileSetupCompleteView.swift` · `ProfileSetupCompleteView` (146) | B04 summary and exit | **Implemented.** Celebration (decorative), `SFDetailRow` summary rebuilt from `ProfileSetupAnswers`, "Go to dashboard" | **Yes** — `ProfileSetupFlowView` | `none` — re-point the destination when F07's B05 exists | `ProfileSetupCompleteViewModel` · `ProfileSetupCompleteTests` |
| `Features/ProfileSetup/ProfileSetupCompleteViewModel.swift` · `ProfileSetupCompleteViewModel` (109) | B04 summary derivation | **Implemented.** Echoes the answers rather than re-deriving defaults; unknown course ids render as ids, never as guessed names | **Yes** | `none` | `ProfileSetupAnswers`, `AcademicCatalogue` · `ProfileSetupCompleteTests` |

### 7.2.4 Navigation, container, session and shared UI

| File · symbol | Responsibility | Current implementation | Reachable | Required action | Dependencies · tests |
|---|---|---|---|---|---|
| `App/RootView.swift` · `RootView`, `branch` (292) | The single routing point for every F01 branch | **Implemented.** Six branches: unresolved → `SplashView`; unverified → `EmailVerificationView`; profile incomplete/unknown → wizard or splash; signed-in + resolved → `SignedInHomeView`; signed-out → onboarding then `AuthFlowView`. Applies `AppAppearance` at the root; presents F14's `SFOfflineBanner` above every branch | **Yes** — `StudyForgeApp` | **T-F01-01** (M14 presentation is invoked from Settings, not here); otherwise `none` | `AppContainer`, `ProfileSetupFlowView`, `OnboardingView` · `ProfileGateTests`, `ProfileViewModelTests` |
| `App/AppContainer.swift` · `AppContainer`, `ProfileStatus` (677) | Composition root and auth observation | **Implemented.** `auth`, `onboarding`, `profile`, `catalogue`; `session`, `hasResolvedAuth`, `profileStatus`; `start()` observes `auth.stateChanges()`; `resolveProfile()`; `previewing(...)` factories; DEBUG launch hatches (`-onboardingPage`, `-seedProfileSetup`, `-profileSetupStep`) | **Yes** — `StudyForgeApp:1` | `none` | `AuthService`, `ProfileService`, `OnboardingStore` · `ProfileGateTests` |
| `App/StudyForgeApp.swift` · `StudyForgeApp` (37) | App entry; builds the container, calls `start()` | **Implemented** | **Yes** — `@main` | `none` | `AppContainer` |
| `Core/Auth/UserSession.swift` · `UserSession`, `AppRole`, `SubscriptionPlan` (121) | Identity, role and plan on the client | **Implemented.** `isEmailVerified` **defaults to `false`** (fail-closed); `isTutor` = tutor *or* admin; `dailyAIGenerationLimit` per plan; `preview` session is verified | **Yes** | `none` | `L10n` · `CustomClaimsTests` |
| `Features/Home/SignedInHomeView.swift` · `SignedInHomeView` (684) | Post-auth landing; hosts the Settings and tutor entry points | **Implemented** (F07's screen). F01's interest is only lines `:472` (inbox) and `:504` (Settings) | **Yes** — `RootView:132` | `none` for F01 | `AppContainer` · — |


### 7.2.5 Services and domain models — `Core/Auth` (7 files, 1,439 lines)

| File · symbol | Responsibility | Current implementation | Reachable | Required action | Dependencies · tests |
|---|---|---|---|---|---|
| `Core/Auth/AuthService.swift` · `AuthService` (protocol), `AuthState`, `AuthError`, `AuthInput` (216) | The authentication seam | **Implemented.** `stateChanges()`, `currentSession()`, `signUp`, `signIn`, `signOut`, `updateDisplayName`, `sendPasswordReset(to:)`, `sendEmailVerification()`, `refreshSession()`; ten `AuthError` cases each with a localised `asAppError`; `validate(email:password:)` and `isPlausibleEmail(_:)` | **Yes** | `none` | `AppError`, `L10n` · `AuthServiceTests`, `AuthInputTests`, `AuthErrorMappingTests` |
| `Core/Auth/FirebaseAuthService.swift` · `FirebaseAuthService` (495) | Production implementation | **Implemented.** Firebase Auth behind the protocol; maps provider errors into `AuthError`; reads claims into `UserSession` | **Yes** — `AppContainer` when a Firebase project is configured | `none` — **runtime unverified** (no device/build evidence) | `FirebaseAuth`, `UserSession` · `AuthServiceTests` (against the mock) |
| `Core/Auth/MockAuthService.swift` · `MockAuthService` (253) | Deterministic double for tests, previews, offline demos | **Implemented.** Seeded accounts, `latency`, `forceFailure(_:)`, initial state injection | **Yes** — previews and the DEBUG switcher | `none` | `AuthService` · used by 8 test files |
| `Core/Auth/AuthStateStream.swift` · `AuthStateStream` (91) | Session-state stream the splash waits on | **Implemented.** `AsyncStream<AuthState>`; `.unknown` is a real state, not `nil` | **Yes** — `AppContainer.start()` | `none` | `AuthState` · `AuthServiceTests` |
| `Core/Auth/CustomClaims.swift` · `CustomClaims` (129) | Read-only role/plan/group parsing | **Implemented.** Parses `role`, `plan`, `groupIds`; **no write path exists** — the type cannot escalate a role | **Yes** | `none` | `AppRole`, `SubscriptionPlan` · `CustomClaimsTests` |
| `Core/Auth/PasswordStrength.swift` · `PasswordStrength`, `PasswordRule`, `PasswordEvaluator` (134) | Length/character-class rules and band | **Implemented.** Three rules (length, digit, **symbol**); band used by `SFPasswordStrengthMeter`; **stays in `Core/Auth`** per the approved decision | **Yes** | `none` | — · `PasswordEvaluatorTests` |

### 7.2.6 Domain models — `Core/Profile` (12 files, ~1,000 lines)

| File · symbol | Responsibility | Current implementation | Reachable | Required action | Dependencies · tests |
|---|---|---|---|---|---|
| `Core/Profile/ProfileService.swift` · `ProfileService` (protocol) + `Core/Profile/FirebaseProfileService.swift` · `FirebaseProfileService` + `Core/Profile/MockProfileService.swift` · `MockProfileService` | Profile read/write and the completeness gate | **Implemented**, protocol-first with a seeded mock | **Yes** — `AppContainer.profile` | `none` | `StoredProfile`, `ProfileError` · `ProfileGateTests`, `StoredProfileTests` |
| `Core/Profile/StoredProfile.swift` · `StoredProfile` · `Core/Profile/ProfileField.swift` · `ProfileField` · `Core/Profile/AcademicProfile.swift` · `AcademicProfile` | The persisted profile shape | **Implemented.** `isComplete` drives the gate; `editableProfileFields()` is the allowlist the security rules also enforce | **Yes** | `none` | `docs/05` §5 · `StoredProfileTests` |
| `Core/Profile/AcademicCatalogue.swift` · `AcademicCatalogue` · `Core/Profile/CourseCatalogueStore.swift` · `CourseCatalogueStore` | Institution/major/course starter catalogue | **Implemented** — a designed starter set (docs/09 Q10), free text always allowed | **Yes** — `AppContainer.catalogue` | `none` | `AcademicProfile` · `ProfileSetupAcademicTests` |
| `Core/Profile/LearningStyle.swift` · `LearningStyle` · `Core/Profile/StudyGoals.swift` · `StudyGoals` · `Core/Profile/TargetGrade.swift` · `TargetGrade` · `Core/Profile/ProfileError.swift` · `ProfileError` | B02/B03 value types and profile error mapping | **Implemented** | **Yes** | `none` | `L10n` · `ProfileSetupLearningStyleTests`, `ProfileSetupStudyGoalsTests` |
| `Core/State/AppError.swift` · `AppError`, `.authFailed(reason:)`, `.from(_:)` (＋`Core/State/LoadState.swift`) | Every user-facing error, already localised | **Implemented.** 24 localised `error.*` keys; `recoveryAction` decides whether a banner offers retry | **Yes** | `none` | `L10n` · `AppErrorLocalizationTests` · `L10nTests` for catalogue parity |


### 7.2.7 Design system, localisation and security — the shared surfaces F01 consumes

**No new shared component is required by any F01 screen** (F01 §7). These exist at `234a398` under `ios/StudyForge/StudyForge/DesignSystem/`:

| Group | Exact paths | Used by |
|---|---|---|
| Tokens | `ColorTokens.swift`, `TypeScale.swift`, `Spacing.swift`, `Appearance.swift` (theme), `DiscardGuard.swift` | All 15 screens — **must not move** (CI-checked) |
| Fields & buttons | `Components/SFTextField.swift`, `SFPasswordField.swift`, `SFPasswordStrengthMeter.swift`, `SFPrimaryButton.swift`, `SFFieldStyle.swift`, `SFButtonStyles.swift` | A05, A07, A08, B01, B03 |
| Feedback | `Components/SFErrorBanner.swift`, `SFErrorView.swift`, `SFLoadingView.swift`, `SFEmptyStateView.swift` | A05–A08, A06 notices |
| Pager & diagram | `Components/SFPageDots.swift`, `SFPipelineDiagram.swift` | A02–A04 |
| Selection | `Components/SFChoiceChip.swift`, `SFChipFlow.swift`, `SFRadioCard.swift`, `SFSegmentedField.swift`, `SFSlider.swift` | B01, B02, B03 |
| Rows & marks | `Components/SFDetailRow.swift`, `SFMonogram.swift`, `SFCard.swift`, `SFSectionHeader.swift` | A06 address row, B04 summary |
| Offline (F14's component, presented at the root) | `Components/SFOfflineBanner.swift` | `RootView:95` |

**Localisation.** `Core/Localisation/L10n.swift` supplies every F01 string; the catalogues are `Resources/en.lproj/Localizable.strings` and `Resources/ar.lproj/Localizable.strings`, **960 keys each at `234a398`**, parity enforced by `tools/check-strings.py`. F01's groups: `auth.*` (titles, fields, errors, `auth.signUp.termsUnavailable`), `onboarding.*` (`privacy.*`, `pageIndicator`, `stepIndicator`), `profileSetup.*`, `session.*`, `error.*` (24 localised `AppError` keys). Related helpers: `Core/Localisation/LearningStyleName.swift`, `WeekHoursReadout.swift`.

**Authorization — the rules that make F01's model real** (`backend/firestore.rules`, read at `234a398`):

| Rule | Line | Effect on F01 |
|---|---|---|
| `function role() { return request.auth.token.role; }` · `isTutor()` = tutor **or** admin | 26–28 | Roles come from **custom claims only**; the client cannot set them |
| `match /users/{userId}` → `allow read: if isSelf(userId) \|\| isTutor() \|\| isAdmin();` | 109–110 | A student reads only their own profile |
| `allow create: if isSelf(userId) && request.resource.data.role == 'student' && request.resource.data.plan == 'free';` | 112–114 | **Every new account is a free student** — this is why A10 cannot ship |
| `allow update: if isAdmin() \|\| (isSelf(userId) && keeps('role') && keeps('plan') && onlyChanges(editableProfileFields()));` | 126–130 | The wizard may write profile fields and nothing else |
| `allow delete: if isAdmin();` | 132 | A student cannot delete their own account from the client |

**Consequence for §7.6:** any F01 task that appears to need a client-side role or plan write is **wrong by construction** and must be rejected, not implemented.

### 7.2.8 Tests that exist today (`ios/StudyForge/StudyForgeTests/`)

All 23 files below were confirmed present. The handover's §9 lists **20** as F01-owned; `L10nTests`, `AppErrorLocalizationTests` and `EmailVerificationTests` were counted separately there, and `DeveloperAccountSwitcherTests` is the demo harness.

`AuthServiceTests` · `AuthViewModelTests` · `AuthInputTests` · `AuthErrorMappingTests` · `AppErrorLocalizationTests` · `L10nTests` · `EmailVerificationTests` · `PasswordEvaluatorTests` · `CustomClaimsTests` · `DeveloperAccountSwitcherTests` · `OnboardingTests` · `OnboardingStoreTests` · `ProfileSetupAcademicTests` · `ProfileSetupLearningStyleTests` · `ProfileSetupStudyGoalsTests` · `ProfileSetupCompleteTests` · `ProfileSetupAnswersTests` · `ProfileSetupStepTests` · `ProfileSetupFlowModelTests` · `ProfileGateTests` · `StoredProfileTests` · `ProfileViewModelTests` · `ProfileEditTests`

**What they do not cover** (F01 §9, restated because it governs §7.7): no test renders `SplashView`, `OnboardingView`, `SFPageDots`, the wizard screens or M14. **No F01 view has runtime coverage of any kind.**

### 7.2.9 Proposed files — **none created, none required**

| Proposed artefact | Why it is *not* required | Status |
|---|---|---|
| `Features/Auth/Services/` | Every F01 service is shared (`Core/Auth`, `Core/Profile`) | **not created** (doc 19 §16) |
| A second pipeline diagram | `SFPipelineDiagram` already exists and is used | **forbidden** |
| An OTP entry screen | The approved mechanism is an emailed link | **forbidden** |
| A role-selection screen | `role` is server-owned (`firestore.rules:113`) | **forbidden** |
| `SignOutConfirmation` view file | M14 can be presented from the existing `SettingsView` with a `confirmationDialog`/`alert`; a new file is optional, not necessary | **proposed-optional**, needs no new service |
| `Core/Config/LegalLinks.swift` | Only if D3 approves publishing Terms/Privacy; today `Core/Config` holds `AICloudConfiguration.swift`, `FirebaseBootstrap.swift` | **blocked on D3** |


## 7.3 Screen-by-screen implementation specifications

**Fifteen screens, one block each, the same twenty fields in the same order** (doc 19 §15). Figma links use `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<dashed-id>`; every referenced PNG exists in `docs/design/f01/` at `234a398`. **Observed design** is quoted from the exported frame through the handover; **verified code** is what the file contains; **proposed** is what §7.6 tasks would add. Nothing in this section was executed.

### 7.3.1 A01 · Splash

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A01** · `DARK_01_Splash_Logo_Saleh_202300540` |
| 2 | Frame IDs | Dark **`84:13`** · archived light **`1:64`** (`01_Splash_Logo_Saleh_202300540`) |
| 3 | References | `docs/design/f01/A01-splash-dark-84-13.png` · `docs/design/f01/A01-splash-light-archived-1-64.png` · [figma 84-13](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=84-13) |
| 4 | Purpose · role | Cover the unresolved-session moment; **all roles**, before any identity exists |
| 5 | Entry · exit | Entry: app launch (`RootView:101`), and the temporary wait at `:138` while the profile read is in flight. Exit: resolved → onboarding, auth flow or home; **never** a user-driven exit |
| 6 | Existing source | `Features/Auth/SplashView.swift` · `SplashView` (115 lines) |
| 7 | Existing UI · components | Drawn brand tile (`ColorTokens.surfaceVariant`, `outline` border, `SF` wordmark), `L10n.appName`, `L10n.splashTagline`, `ProgressView` tinted `primary`, `L10n.splashChecking`; `@ScaledMetric` tile clamped to 168 pt |
| 8 | Required change | **None in code.** Two design questions stay open: the frame's three dots are absent (D1), and the light frame's 72 pt/r18 shadowed gradient tile is deliberately not copied |
| 9 | ViewModel state · actions | No view model by design — it renders `AppContainer.hasResolvedAuth`. Nothing to command |
| 10 | Services · domain | `AppContainer.hasResolvedAuth` ← `AuthStateStream`; `Session` presence decides the exit |
| 11 | Validation · rules | No input. Rule: the splash must not resolve to two destinations, and must not flash the wrong branch |
| 12 | States | **Loading only** — no empty, error or success state on this screen |
| 13 | Security · privacy | Shows no user data; must not read the profile before auth resolves |
| 14 | Offline | Works offline; a cached session still resolves (fail-closed on verification happens later in `RootView`) |
| 15 | Localisation · RTL | `L10n.appName` + `splashTagline` + `splashChecking` in both catalogues; lockup is one combined element, identical in Arabic |
| 16 | Accessibility | Single element announcing app name, tagline and "checking"; spinner decorative once announced; AX5 must not push the spinner off-screen (why the tile is clamped) |
| 17 | Pass scenario | Cold launch → tile + tagline + indicator → exactly one destination, no wrong-branch flash |
| 18 | Fail scenario | Never resolves; or shows dots that page nothing; or flashes log-in before home for a signed-in user |
| 19 | Tests | **Existing:** none. **Proposed:** a `RootView` routing unit test asserting `hasResolvedAuth == false → SplashView` branch identity (branch `0`), and none at all for pixels |
| 20 | DoD | Dark + light screenshots at default and AX5, EN + AR, on device; D1 ruled and recorded; no dot strip unless approved |


### 7.3.2 A02 · Onboarding — value proposition

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A02** · `DARK_02_Onboarding_ValueProp_Saleh_202300540` |
| 2 | Frame IDs | Dark **`84:24`** · archived light **`1:72`** (`02_Onboarding_ValueProp_Saleh_202300540`) |
| 3 | References | `A02-onboarding-value-prop-dark-84-24.png` · `A02-onboarding-value-prop-light-1-72.png` · [figma 84-24](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=84-24) |
| 4 | Purpose · role | Explain the product before asking for an account; **all roles** |
| 5 | Entry · exit | Entry: first signed-out launch (`RootView:152`, pager slide 0). Exit: Skip → onboarding complete → auth flow; button → A03; dots → any slide |
| 6 | Existing source | `Features/Onboarding/OnboardingView.swift` · `OnboardingView`; `OnboardingViewModel.swift` · `OnboardingViewModel` |
| 7 | Existing UI · components | Skip (trailing, 44 pt), hero SF Symbol (hidden from VoiceOver), `sfTitleL` headline, `sfBody` copy, `SFPageDots`, `SFPrimaryButton`; frame adds a back chevron the app does not render on slide 0 (harmless, not a defect) |
| 8 | Required change | **None.** Verification only: dot count, active treatment, tap-to-switch, swipe never completing |
| 9 | VM state · actions | `index`, `page`, `isOnLastPage`, `pageCount`, `primaryTitle`, `skipTitle`; `advance()`, `select(_:)`, `didSwipe(to:)`, `skip()`, `isFinished` |
| 10 | Services · domain | `OnboardingStore` (`markCompleted()`, `hasCompletedOnboarding`) |
| 11 | Validation · rules | Skip **completes** onboarding; a swipe changes page only; `advance()` on the last page completes; index clamped |
| 12 | States | Static. No loading, empty, error or success state |
| 13 | Security · privacy | None on this slide; the privacy statement is A04's job |
| 14 | Offline | Fully offline (no network) |
| 15 | Localisation · RTL | `onboarding.*` keys; Skip hint `onboardingSkipHint`; header mirrors in Arabic |
| 16 | Accessibility | Heading is one `.isHeader` element; hero decorative; dots announce position; AX5 must not clip the footer |
| 17 | Pass | Three dots, active dot tracks the page, Skip completes, button advances to A03 |
| 18 | Fail | Swiping onto the last slide completes onboarding; dots disagree with `84:24`; Skip rewinds on next launch |
| 19 | Tests | **Existing:** `OnboardingTests`, `OnboardingStoreTests` (view model + store). **Proposed:** none for pixels — screenshot evidence only |
| 20 | DoD | EN + AR screenshots, dots verified against `84:24`, pass/fail recorded in the sprint log |


### 7.3.3 A03 · Onboarding — how it works

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A03** · `DARK_03_Onboarding_HowItWorks_Saleh_202300540` |
| 2 | Frame IDs | Dark **`84:42`** · archived light **`1:87`** (`03_Onboarding_HowItWorks_Saleh_202300540`) |
| 3 | References | `A03-onboarding-how-it-works-dark-84-42.png` · `A03-onboarding-how-it-works-light-1-87.png` · [figma 84-42](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=84-42) |
| 4 | Purpose · role | Show the four-step pipeline (upload → generate → plan → practise); **all roles** |
| 5 | Entry · exit | Entry: pager slide 1. Exit: primary → A04; Skip → complete; dots/swipe as A02 |
| 6 | Existing source | Same `OnboardingView` / `OnboardingViewModel`; `DesignSystem/Components/SFPipelineDiagram.swift` (**stays**), content from `PipelineStep.all` in `Features/Onboarding/OnboardingPage.swift` |
| 7 | Existing UI · components | `SFPipelineDiagram(steps:)` — numbered rail, `outline` rail, `primary` active node, caption numerals |
| 8 | Required change | **None** — fidelity verification only. The **dark** frame arranges the four nodes **horizontally**; the **light** frame `1:87` stacks them **vertically** at 44 pt nodes, which is what the component renders. Which appearance is the reference must be recorded before sign-off |
| 9 | VM state · actions | Inherited from `OnboardingViewModel` (`advance`, `didSwipe`, `select`) |
| 10 | Services · domain | `OnboardingStore` only |
| 11 | Validation · rules | Steps are ordered and fixed; no user input on this slide |
| 12 | States | Static |
| 13 | Security · privacy | None |
| 14 | Offline | Fully offline |
| 15 | Localisation · RTL | Step titles/bodies from `onboarding.*`; the rail mirrors; Arabic line lengths must not clip a node |
| 16 | Accessibility | Each step is one element: *"Step n of 4. <title>. <body>"*; AX5 keeps all four legible |
| 17 | Pass | Four steps in order, legible at 390 pt and in Arabic; light arrangement matches `1:87` |
| 18 | Fail | Steps clipped or unreadable in Arabic; **or a duplicate diagram is created to match the dark frame** |
| 19 | Tests | **Existing:** none specific. **Proposed:** none for pixels; a side-by-side note against `84:42` in the handover is the artefact |
| 20 | DoD | Side-by-side comparison recorded, appearance reference decided, EN + AR screenshots filed |

### 7.3.4 A04 · Onboarding — AI privacy

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A04** · `DARK_04_Onboarding_AIPrivacy_Saleh_202300540` |
| 2 | Frame IDs | Dark **`84:69`** · archived light **`1:111`** (`04_Onboarding_AIPrivacy_Saleh_202300540`) |
| 3 | References | `A04-onboarding-ai-privacy-dark-84-69.png` · `A04-onboarding-ai-privacy-light-1-111.png` · [figma 84-69](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=84-69) |
| 4 | Purpose · role | State what happens to the student's material before any commitment; **all roles** |
| 5 | Entry · exit | Entry: pager slide 2. Exit: "Get started" → onboarding complete; Skip → complete |
| 6 | Existing source | `OnboardingView` (`privacyClaims`, `claim(_:symbol:)`), copy keys `onboarding.privacy.*` in both catalogues |
| 7 | Existing UI · components | Shield glyph, headline, body, three claim rows in a `primaryContainer` card with symbols `iphone`, `cloud`, `hand.raised.fill`; CTA on the last page |
| 8 | Required change | **Copy decision only (D2).** The body says files are *"never uploaded to be processed"* while claim 2 admits a cloud fallback, and the frame's headline (*"Your data stays yours"*) differs from the app's (*"Your material stays yours"*) — the light frame adds a **third** variant. **No code change is authorised before D2** |
| 9 | VM state · actions | Inherited; no commands specific to this slide |
| 10 | Services · domain | None (static copy) |
| 11 | Validation · rules | **One policy must be stated**, and it must be true of `Core/AI`'s router: `AIRouter` falls through to cloud tiers and `GeminiCloudProvider` sends prompt text built from the material (docs/13 §M1) |
| 12 | States | Static |
| 13 | Security · privacy | This is the feature's privacy statement — the highest-stakes copy in F01 |
| 14 | Offline | Copy only |
| 15 | Localisation · RTL | Three claims + headline + body in both catalogues; each claim mirrors as a unit |
| 16 | Accessibility | Each claim is one combined element; symbols hidden as decorative; AX5 readable |
| 17 | Pass | All three claims render, wrap and mirror; the screen states **one** privacy policy that matches the real routing |
| 18 | Fail | Two visible claims contradict each other; or a claim the router cannot honour |
| 19 | Tests | **Existing:** none (copy). **Proposed:** none automatable — the artefact is a written, owner-signed statement plus screenshots |
| 20 | DoD | D2 closed in writing, copy edited in **both** catalogues, screenshots EN + AR, handover design-state updated |


### 7.3.5 A05 · Sign up

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A05** · `DARK_05_SignUp_Email_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:2`** · archived light **`1:125`** (`05_SignUp_Email_Saleh_202300540`) |
| 3 | References | `A05-signup-email-dark-85-2.png` · `A05-signup-email-light-1-125.png` · [figma 85-2](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2) |
| 4 | Purpose · role | Create the account that F01 then verifies and profiles; **new users, all roles** |
| 5 | Entry · exit | Entry: `AuthFlowView:49` (`Route.signUp`) from A07's footer. Exit: success → auth state flips → `RootView` renders **A06**; "Log in" clears the path back to A07 |
| 6 | Existing source | `Features/Auth/SignUpView.swift` · `SignUpView` (196); `SignUpViewModel.swift` · `SignUpViewModel` (132); `Core/Auth/PasswordStrength.swift` |
| 7 | Existing UI · components | `SFTextField` (name, `contentType: .name`, words capitalisation), email field, `SFPasswordField` (`.newPassword`), `SFPasswordStrengthMeter` (only when non-empty and error-free), `SFPrimaryButton` with loading title, legal sentence as one `AttributedString`, `SFErrorBanner` |
| 8 | Required change | **T-F01-06 / T-F01-07** — make the legal links real (**blocked: D3**); two frame corrections are Figma-only (name is required, third rule is a **symbol**) |
| 9 | VM state · actions | `displayName`, `email`, `password`; `isSubmitting`, `error: AppError?`, `fieldErrors`; derived `passwordStrength`, `passwordRules`, `isSubmitEnabled`; `didEdit(_:)`, `submit()` |
| 10 | Services · domain | `AuthService.signUp(email:password:displayName:)`; `AuthInput.validate`; `AuthError` → `AppError` |
| 11 | Validation · rules | Name **required** (trimmed, non-empty) · email format · password length + digit + **symbol**; `emailAlreadyInUse` routes to the **email** field; account is created **free student** server-side — no role is ever sent |
| 12 | States | Idle → typing (rules tick) → submitting (button spinner) → field errors or `SFErrorBanner` → success (screen changes by auth state) |
| 13 | Security · privacy | Password never logged; `.newPassword` lets iOS offer a strong password; the legal sentence is the only place sign-up states data handling — keep it accurate |
| 14 | Offline | Submission fails with `networkUnavailable` → banner with retry; the form retains typed values |
| 15 | Localisation · RTL | `auth.signUp.*` keys; the legal sentence stays **one** attributed string so Arabic word order holds; the meter's rules announce met/not-met |
| 16 | Accessibility | 44 pt targets; field labels + hints; each rule announced; error text read with the field; AX5 keeps the button reachable |
| 17 | Pass | Rules tick as typed; invalid submit marks fields inline; valid submit reaches **A06**; both legal links open real documents (after D3) |
| 18 | Fail | Legal text that looks tappable but is not; errors only after submit with no field marking; a weak password accepted; duplicate email not explained on the email field |
| 19 | Tests | **Existing:** `AuthViewModelTests`, `AuthInputTests`, `PasswordEvaluatorTests`, `AuthErrorMappingTests`. **Proposed:** a test asserting `signUp` sends no `role`/`plan` field (guards the server contract) |
| 20 | DoD | Rules + meter verified in EN/AR and dark/light; D3 resolved or the limitation restated; screenshots filed |


### 7.3.6 A06 · Verify email

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A06** · `DARK_06_SignUp_OTP_Verify_Saleh_202300540` — **frame outdated** (draws six OTP boxes) |
| 2 | Frame IDs | Dark **`85:27`** · archived light **`1:147`** (`06_SignUp_OTP_Verify_Saleh_202300540`) — the **light frame already shows the link flow** |
| 3 | References | `A06-verify-email-dark-85-27.png` · `A06-verify-email-light-1-147.png` · [figma 85-27](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-27) |
| 4 | Purpose · role | Prove the user controls the address before letting them through; **newly registered users** |
| 5 | Entry · exit | Entry: `RootView:146` when `session != nil && !session.isEmailVerified`. Exit: re-check verified → wizard; sign-out → A07 |
| 6 | Existing source | `EmailVerificationView.swift` (173), `EmailVerificationViewModel.swift` (184) |
| 7 | Existing UI · components | Envelope glyph (decorative), heading echoing `session.email`, `SFErrorBanner` for errors **and** for still-unverified, success label, `SFPrimaryButton` (check now + loading title), secondary resend button, wrong-address sign-out |
| 8 | Required change | **None in code.** Approved deviation, recorded: Firebase email/password has **no OTP**; the screen is a status screen. Figma redraw of `85:27` is T5 and **must not** be matched with OTP code |
| 9 | VM state · actions | `email`, `isSending`, `isChecking`, `error`, `didSend`, `isStillUnverified`, `resendSecondsRemaining`; `canResend`, `resendTitle`, `isCheckingEnabled`; `sendVerification()`, `checkVerification()`, `signOut()`, `tickCountdown()` |
| 10 | Services · domain | `AuthService.sendEmailVerification()`, `.refreshSession()`, `.signOut()`; session refresh flows through `AuthStateStream` → `AppContainer` → `RootView` |
| 11 | Validation · rules | Verification is decided by the **server** (`refreshSession`); the countdown cannot be bypassed; a `nil` session is "signed out", not an error |
| 12 | States | Waiting → checking (spinner) → still-unverified (notice + retry) → resend sent (confirmation + countdown) → verified (routing takes over) → error banner |
| 13 | Security · privacy | Echoes the address so a typo is visible; does not reveal whether an address exists elsewhere; no token handling in the client |
| 14 | Offline | Re-check fails with `networkUnavailable`; the countdown still runs locally; resend is refused gracefully |
| 15 | Localisation · RTL | `verify*` keys (`verifyTitle`, `verifyBody(email)`, `verifyCheckNow`, `verifyChecking`, `verifyResend`, `verifyResendIn(n)`, `verifyResendSent`, `verifyNotYetBody`, `verifySpamHint`, `verifyWrongAddress`); countdown numbers localised; address read as one element |
| 16 | Accessibility | Countdown announced politely (not as an alert); sign-out is a labelled button, not a bare link; AX5 does not clip the resend label |
| 17 | Pass | Re-check advances **only** when the server reports verified; resend shows the countdown; a wrong address can sign out |
| 18 | Fail | The screen claims verified while the token is unverified; the countdown can be bypassed by tapping fast; OTP boxes appear |
| 19 | Tests | **Existing:** `EmailVerificationTests` (countdown via `tickCountdown()`, re-check). **Proposed:** a test that `checkVerification()` never sets verified locally without a refreshed session |
| 20 | DoD | Real inbox round-trip on device (EN + AR), countdown observed, frame-redraw note in the handover, screenshots filed |



### 7.3.7 A07 · Log in

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A07** · `DARK_07_Login_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:44`** · archived light **`1:161`** (`07_Login_Saleh_202300540`) — light carries an inline error example **and** a Face ID block (approved deferral) |
| 3 | References | `A07-login-dark-85-44.png` · `A07-login-light-1-161.png` · [figma 85-44](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-44) |
| 4 | Purpose · role | Sign a returning user in; **all roles** |
| 5 | Entry · exit | Entry: `AuthFlowView:37` (root of the signed-out stack). Exit: success → auth state flips → onboarding (first run) or `RootView`'s verified/home branch; forgot → A08; create → A05 |
| 6 | Existing source | `LoginView.swift` (164), `LoginViewModel.swift` (128) |
| 7 | Existing UI · components | Header (combined `.isHeader`), `SFErrorBanner` with retry, `SFTextField` (`.username`, next), `SFPasswordField` (`.password`, go → submit), "Forgot password?" (44 pt), footer sign-up link |
| 8 | Required change | **None.** Face ID stays an approved deferral (P1, `LocalAuthentication` + Keychain) and **must not ship as a dead control**; "Continue with Apple" is absent by decision (Guideline 4.8, no paid developer account) |
| 9 | VM state · actions | `email`, `password`; `isSubmitting`, `error`, `fieldErrors`, `hasAttemptedSubmit`; `emailError`, `passwordError`, `isSubmitEnabled`; `didEdit(_:)`, `submit()` |
| 10 | Services · domain | `AuthService.signIn(email:password:)`; `AuthInput.validate`; `AuthError.asAppError` |
| 11 | Validation · rules | Both fields required; **local validation runs before the network**; `.invalidEmail`/`.weakPassword` attach to fields; `.wrongCredentials`, rate limits and offline stay in the banner (never pinned to one field — that would leak which input was wrong) |
| 12 | States | Idle → submitting → banner error (wrong credentials, too many requests, offline) → success (routing by auth state) |
| 13 | Security · privacy | Errors never distinguish "no such account" from "wrong password" (anti-enumeration); no credentials persisted; no navigation from the view model |
| 14 | Offline | `networkUnavailable` → banner; retry offered via `AppError.recoveryAction` |
| 15 | Localisation · RTL | `login*` keys; banner text is already-localised `AppError` copy; layout uses leading/trailing; EN + AR verified |
| 16 | Accessibility | Banner announced once and dismissible; every target ≥ 44 pt; AX5 keeps both fields and the button visible while scrolling |
| 17 | Pass | Wrong password → one banner; correct credentials reach the right destination; editing a field clears its error; double submit fires one request |
| 18 | Fail | A credentials error attached to a field; two requests from a double tap; a Face ID button that does nothing |
| 19 | Tests | **Existing:** `AuthViewModelTests`, `AuthInputTests`, `AuthErrorMappingTests`, `AuthServiceTests`. **Proposed:** a test that `.wrongCredentials` never populates `fieldErrors` |
| 20 | DoD | Banner verified in EN + AR, dark + light screenshots, double-submit check, no deferral shipped as inert UI |

### 7.3.8 A08 · Forgot password — request

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A08** · `DARK_08_ForgotPassword_Request_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:67`** · archived light **`1:181`** (`08_ForgotPassword_Request_Saleh_202300540`) |
| 3 | References | `A08-forgot-password-request-dark-85-67.png` · `A08-forgot-password-request-light-1-181.png` · [figma 85-67](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-67) |
| 4 | Purpose · role | Start a password reset without revealing accounts; **all roles** |
| 5 | Entry · exit | Entry: `AuthFlowView:56` (`Route.forgotPassword`) from A07. Exit: confirmation replaces the form in place; "Back to log in" clears the path to A07 |
| 6 | Existing source | `ForgotPasswordView.swift` (126), `ForgotPasswordViewModel.swift` (89) |
| 7 | Existing UI · components | Request: header, `SFErrorBanner`, `SFTextField` email (`.username`, go), `SFPrimaryButton`. Confirmation: envelope glyph, title, conditional body with the address, "Back to log in" |
| 8 | Required change | **None.** The confirmation already states that the reset completes on the provider's page |
| 9 | VM state · actions | `email`, `isSubmitting`, `error`, `fieldErrors`, `didSend`; `emailError`, `isSubmitEnabled`, `confirmationEmail`; `didEdit(_:)`, `submit()` |
| 10 | Services · domain | `AuthService.sendPasswordReset(to:)`; `AuthInput.isPlausibleEmail` |
| 11 | Validation · rules | **Email shape only** (no password rules); **identical success for known and unknown addresses**; one send per submit |
| 12 | States | Idle → submitting → sent (confirmation, same for every address) → error banner (offline / rate-limited) |
| 13 | Security · privacy | **Anti-enumeration is the requirement**: no copy may reveal whether an account exists; the address is echoed only as typed |
| 14 | Offline | Send fails → banner; the form keeps the typed address |
| 15 | Localisation · RTL | `forgot*` keys incl. `forgotSuccessBody(email)`; the conditional sentence must read correctly in Arabic; confirmation announced as a status change |
| 16 | Accessibility | Confirmation exposed as a status change; 44 pt targets; AX5 keeps the button reachable |
| 17 | Pass | Sends once; identical confirmation for a real and an unknown address; cannot be spammed |
| 18 | Fail | Different wording for a non-existent account; second send on double tap; success claimed after a failure |
| 19 | Tests | **Existing:** `AuthServiceTests` (reset send), `AuthInputTests`. **Proposed:** a view-model test asserting `didSend == true` for an unknown address with no error surfaced |
| 20 | DoD | Verified against a real account **and** an unknown address on device, EN + AR screenshots, no enumeration copy anywhere |

### 7.3.9 A09 · Forgot password — confirmation (deviation row, nothing to build)

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A09** · `DARK_09_ForgotPassword_Reset_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:85`** · archived light **`1:196`** (`09_ForgotPassword_Confirm_Saleh_202300540`) |
| 3 | References | `A09-forgot-password-confirm-dark-85-85.png` · `A09-forgot-password-confirm-light-1-196.png` · [figma 85-85](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-85) |
| 4 | Purpose · role | Placeholder for the reset form the design drew; **superseded by the hosted page** |
| 5 | Entry · exit | None in app — the emailed link opens Firebase's hosted reset page |
| 6 | Existing source | **None, by decision.** No file exists and none is to be created |
| 7 | Existing UI · components | — |
| 8 | Required change | **Nothing.** Bringing the reset in-app needs `oobCode` deep linking, an associated domain and a paid Apple Developer account (docs/09 R22) |
| 9 | VM state · actions | — |
| 10 | Services · domain | `AuthService.sendPasswordReset(to:)` (A08) only |
| 11 | Validation · rules | The new password never passes through the app |
| 12 | States | — |
| 13 | Security · privacy | Keeping the reset off-device **reduces** client attack surface; this is the approved position |
| 14 | Offline | Not applicable |
| 15 | Localisation · RTL | Handled by the provider's hosted page, outside our catalogues |
| 16 | Accessibility | Out of our control; do not claim it |
| 17 | Pass | A08's confirmation tells the student where the reset happens, and the link works |
| 18 | Fail | An in-app reset form appears from nowhere; A08 claims the reset happens in the app |
| 19 | Tests | **Existing:** none needed. **Proposed:** none |
| 20 | DoD | The deviation stays documented; handover design-state keeps the record |


### 7.3.10 A10 · Role select (deviation row, nothing to build)

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **A10** · `DARK_10_RoleSelect_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:99`** · archived light **`1:207`** (`10_RoleSelect_Saleh_202300540`) — the light frame already reads *"Continue as student"* |
| 3 | References | `A10-role-select-dark-85-99.png` · `A10-role-select-light-1-207.png` · [figma 85-99](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-99) |
| 4 | Purpose · role | Design placeholder for a role picker; **no user may pick a privileged role** |
| 5 | Entry · exit | **No entry point exists and none may be added.** After sign-up the flow goes to A06 |
| 6 | Existing source | **None, by decision** (`docs/09` Q13). `Core/Auth/CustomClaims.swift` parses claims read-only |
| 7 | Existing UI · components | — |
| 8 | Required change | **Nothing.** Any role UI would contradict `firestore.rules:113` (`role == 'student'` on create) and `:128` (`keeps('role')`) |
| 9 | VM state · actions | — |
| 10 | Services · domain | Server-granted custom claims; demo roles come from the console or `MockAuthService` in DEBUG |
| 11 | Validation · rules | No path in the app writes `role`; `CustomClaims` has no writer; the security rules reject a client-chosen role |
| 12 | States | — |
| 13 | Security · privacy | **This row is the security boundary in document form.** Self-selected privilege is prohibited (doc 19 §16) |
| 14 | Offline | Not applicable |
| 15 | Localisation · RTL | Role names exist in `L10n` (`session.role.*`) for display only |
| 16 | Accessibility | Not applicable |
| 17 | Pass | A student, tutor and admin all land on the correct home **without** any role step; `isTutor` follows the claim |
| 18 | Fail | A role picker appears; a client writes `role` or `plan`; a demo shortcut ships in Release |
| 19 | Tests | **Existing:** `CustomClaimsTests` (parsing, no client escalation). **Proposed:** a rules test that a self-promotion write is denied |
| 20 | DoD | Absence documented (done); rules verified in the emulator; no role UI in any build |

### 7.3.11 B01 · Profile setup — academic

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B01** · `DARK_11_ProfileSetup_Academic_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:123`** · archived light **`1:228`** (`11_ProfileSetup_Academic_Saleh_202300540`) |
| 3 | References | `B01-profile-setup-academic-dark-85-123.png` · `B01-profile-setup-academic-light-1-228.png` · [figma 85-123](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-123) |
| 4 | Purpose · role | Capture institution, major, year and subjects — the inputs the rest of the app personalises with; **new verified students** |
| 5 | Entry · exit | Entry: `RootView:117` when the profile is incomplete, or the wizard's first step. Exit: Continue → B02 |
| 6 | Existing source | `ProfileSetupFlowView.swift` (119), `ProfileSetupAcademicView.swift` (279), `ProfileSetupAcademicViewModel.swift` (219), `ProfileSetupFlowModel.swift` (90) |
| 7 | Existing UI · components | Step header with progress (`ProfileSetupStep.label` → "Step 1 of 3"), `SFTextField` (institution, major), `SFSegmentedField` (year), `SFChoiceChip` + `SFChipFlow` (subjects), add-a-subject field, `SFPrimaryButton` |
| 8 | Required change | **None in the screen.** The catalogue is a starter set by design (docs/09 Q10) and free text must always be accepted |
| 9 | VM state · actions | `institution`, `major`, `year`, `subjects`, `draftCourse`, `error`, submitting flag; add/remove subject, `save()` |
| 10 | Services · domain | `ProfileService` (write), `CourseCatalogueStore` / `AcademicCatalogue` (suggestions only) |
| 11 | Validation · rules | Institution **and** major required; ≥ 1 subject; a typed subject name **is** its stored id; a name matching a known course selects that course rather than duplicating it |
| 12 | States | Idle → partial → inline validation error → submitting → advance to B02 |
| 13 | Security · privacy | Writes only `editableProfileFields()`; the rules reject any other field (`firestore.rules:126–130`) |
| 14 | Offline | Save fails with a mapped `AppError`; the form retains input; no silent success |
| 15 | Localisation · RTL | `profileSetup.*` keys; chips wrap and mirror; segmented control reads the selected option |
| 16 | Accessibility | Chips ≥ 44 pt; add-a-subject field labelled; AX5 keeps Continue reachable |
| 17 | Pass | Free-text institution and subjects save as typed; Continue enforces the minimums; values appear in B04 |
| 18 | Fail | A typed institution is rejected for not being in the catalogue; a duplicate subject is created; Continue advances with no subject |
| 19 | Tests | **Existing:** `ProfileSetupAcademicTests`, `ProfileSetupFlowModelTests`, `ProfileSetupStepTests`. **Proposed:** a round-trip test storing and re-reading a free-text institution |
| 20 | DoD | Round-trip to the store and into B04's summary verified on device, EN + AR screenshots |


### 7.3.12 B02 · Profile setup — learning style

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B02** · `12_ProfileSetup_LearningStyle_{M1}` — the frame **name was not read in full** in the inspected pass, so it is recorded in the handover's `{M1}` notation rather than guessed |
| 2 | Frame IDs | Dark **`85:157`** · archived light **`1:259`** (`12_ProfileSetup_LearningStyle_Saleh_202300540`) |
| 3 | References | `B02-profile-setup-learning-style-dark-85-157.png` · `B02-profile-setup-learning-style-light-1-259.png` · [figma 85-157](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-157) |
| 4 | Purpose · role | Choose how generated content is formatted; **new verified students**. **The stored value is consumed by F03** |
| 5 | Entry · exit | Entry: B01 Continue. Exit: Continue → B03 (Continue disabled until a choice exists) |
| 6 | Existing source | `ProfileSetupLearningStyleView.swift` (123), `ProfileSetupLearningStyleViewModel.swift` (118), `Core/Profile/LearningStyle.swift` |
| 7 | Existing UI · components | Four `SFRadioCard`s (Visual / Verbal / Read-Write / Kinesthetic), written preview line per card, `SFPrimaryButton`; selection shown by **border + checkmark**, never colour alone; `Core/Localisation/LearningStyleName.swift` provides the names |
| 8 | Required change | **None.** The design's rendered sample preview is replaced by a **written** preview — an approved substitution (a real preview would spend a generation and needs a model the Simulator cannot run). Confirm with M2 that the stored value is the one F03's prompt reads |
| 9 | VM state · actions | `selection: LearningStyle?`, `isSubmitting`; `select(_:)`, `canContinue`, `save()` |
| 10 | Services · domain | `ProfileService`, `LearningStyle`, flow model `record(_ style:)` |
| 11 | Validation · rules | **Exactly one** style; no default preselected; Continue disabled until chosen |
| 12 | States | None selected → selected → submitting → advance |
| 13 | Security · privacy | Writes one allowlisted profile field only |
| 14 | Offline | Save failure surfaces an error; choice retained locally |
| 15 | Localisation · RTL | Card titles, previews and helper text in both catalogues; cards mirror; AX5 reflows cards vertically |
| 16 | Accessibility | Each card is **one** element announcing its selected state; no colour-only selection |
| 17 | Pass | Four cards, one choice, Continue advances, the value appears in B04 and reaches F03 |
| 18 | Fail | A style is offered that F03 does not understand; two styles selectable; Continue enabled with no choice |
| 19 | Tests | **Existing:** `ProfileSetupLearningStyleTests`, `ProfileSetupAnswersTests`. **Proposed:** a contract test enumerating `LearningStyle` cases equals what F03's prompt builder accepts (co-owned with M2) |
| 20 | DoD | Choice visible in B04, F03 payload confirmed with M2, EN + AR screenshots |

### 7.3.13 B03 · Profile setup — study goals

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B03** · `13_ProfileSetup_StudyGoals_{M1}` — frame **name not read in full**; recorded in the handover's notation |
| 2 | Frame IDs | Dark **`85:185`** · archived light **`1:284`** (`13_ProfileSetup_StudyGoals_Saleh_202300540`) — the light frame contains an **Exam dates** control the approved decision defers |
| 3 | References | `B03-profile-setup-study-goals-dark-85-185.png` · `B03-profile-setup-study-goals-light-1-284.png` · [figma 85-185](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-185) |
| 4 | Purpose · role | Capture weekly study hours and a target grade; **new verified students**. **Consumed by F06's planner** |
| 5 | Entry · exit | Entry: B02 Continue. Exit: "Finish setup" → B04 |
| 6 | Existing source | `ProfileSetupStudyGoalsView.swift` (119), `ProfileSetupStudyGoalsViewModel.swift` (120), `Core/Profile/StudyGoals.swift`, `TargetGrade.swift`, `Core/Localisation/WeekHoursReadout.swift` |
| 7 | Existing UI · components | `SFSlider` (1–40 h, default 12), `SFSegmentedField` target grade A–D, `SFPrimaryButton` Finish |
| 8 | Required change | **None.** **Exam-date pickers are an approved deferral** (docs/09 Q11) — exam dates are per-course and belong to F06's plan. Do not build them |
| 9 | VM state · actions | `weeklyHours` (Int), `targetGrade: TargetGrade?`, `isSubmitting`; `hoursReadout`, `save()` |
| 10 | Services · domain | `ProfileService`, `StudyGoals`, flow model `record(_ goals:)` |
| 11 | Validation · rules | Hours clamped to **1–40**; grade required; nothing else is invented (the grade scale is a marked placeholder, docs/09 Q12) |
| 12 | States | Default (12 h) → editing → submitting → advance |
| 13 | Security · privacy | Writes allowlisted fields only |
| 14 | Offline | Save failure surfaces an error; values retained |
| 15 | Localisation · RTL | Hour readout localised with unit; slider direction **mirrors** in Arabic; grade letters stay Latin |
| 16 | Accessibility | Slider announces value and unit and is adjustable by VoiceOver; AX5 legible |
| 17 | Pass | Values persist and are readable by F06 once the planner lands |
| 18 | Fail | Values captured in a shape F06 cannot consume; hours outside 1–40 accepted; exam-date control appears |
| 19 | Tests | **Existing:** `ProfileSetupStudyGoalsTests`, `ProfileSetupFlowModelTests`. **Proposed:** a persistence round-trip test for both values |
| 20 | DoD | Stored values agreed with M3 and recorded in F06's handover; EN + AR screenshots |


### 7.3.14 B04 · Profile setup — complete

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B04** · `14_ProfileSetup_Complete_{M1}` — frame **name not read in full**; recorded in the handover's notation |
| 2 | Frame IDs | Dark **`85:214`** · archived light **`1:310`** (`14_ProfileSetup_Complete_Saleh_202300540`) |
| 3 | References | `B04-profile-setup-complete-dark-85-214.png` · `B04-profile-setup-complete-light-1-310.png` · [figma 85-214](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-214) |
| 4 | Purpose · role | Confirm what was captured and hand the student to their home; **new verified students** |
| 5 | Entry · exit | Entry: B03 Finish. Exit: "Go to dashboard" → **currently `SignedInHomeView`**, because B05 is F07's screen and does not exist. Also calls `RootView`'s completion latch + `resolveProfile()` |
| 6 | Existing source | `ProfileSetupCompleteView.swift` (146), `ProfileSetupCompleteViewModel.swift` (109), `ProfileSetupAnswers.swift` (64) |
| 7 | Existing UI · components | Success celebration (decorative), `SFDetailRow` summary rows, `SFPrimaryButton`; summary built from `ProfileSetupAnswers` |
| 8 | Required change | **None now.** Re-point the destination when F07 lands; the **label stays** "Go to dashboard" because that is where the flow goes. Unknown course ids render as ids — never guessed |
| 9 | VM state · actions | Derived summary rows from `answers`; `summary` accessor; no actions beyond the exit closure |
| 10 | Services · domain | `ProfileSetupAnswers`, `AcademicCatalogue` (id → name), `ProfileService` (already saved), `AppContainer.resolveProfile()` |
| 11 | Validation · rules | Read-only; **must echo the answers** rather than re-deriving defaults |
| 12 | States | Summary only — no loading, empty or error state by design |
| 13 | Security · privacy | Displays only the student's own profile |
| 14 | Offline | Renders from in-memory answers; works offline |
| 15 | Localisation · RTL | `profileSetup.*` + `session.*`; summary is a list, so Arabic order holds; celebration hidden from VoiceOver |
| 16 | Accessibility | Summary rows grouped as a list; AX5 wraps long course names without truncation |
| 17 | Pass | The summary matches what the student entered at **every** step, including a resumed session |
| 18 | Fail | The summary re-derives defaults; an unknown course id is shown as a guessed name; the wizard re-opens after dismissing |
| 19 | Tests | **Existing:** `ProfileSetupCompleteTests`, `ProfileSetupAnswersTests`, `ProfileGateTests`. **Proposed:** a resume test asserting a partially answered profile summarises correctly |
| 20 | DoD | All four steps' answers verified in EN + AR, dark + light screenshots, destination noted as F07-dependent |


### 7.3.15 M14 · Logout confirmation

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **M14** · `DARK_141_Logout_Confirm_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:2527`** · archived light **`1:882`** (`141_Logout_Confirm_Saleh_202300540`) |
| 3 | References | `docs/design/f01/M14-logout-confirm-dark-85-2527.png` · `docs/design/f01/M14-logout-confirm-light-archived-1-882.png` · [figma 85-2527](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2527) — the **PNGs live under `f01/`, not `f14/`**, and are linked from F14 without duplication |
| 4 | Purpose · role | Prevent an accidental session end; **all signed-in roles** |
| 5 | Entry · exit | Entry: the destructive "Sign out" row in `Features/Notifications/SettingsView.swift` (F14's host, reached from `SignedInHomeView:504`). Exit: Cancel → session kept, stay in Settings; Sign out → `AuthService.signOut()` → `RootView` re-renders signed-out |
| 6 | Existing source | `SettingsView.swift` (121). **`signOut()` is called directly at `:107–113`** — one tap ends the session. No confirmation type exists anywhere in `Features/Auth` or `Features/Notifications` |
| 7 | Existing UI · components | `Button(role: .destructive)` with `Label(L10n.sessionSignOut)` and a `ProgressView` while signing out; `List` sections for appearance, account, notifications, subscription. The dialog itself must reuse `ColorTokens` + `L10n`; no new design-system component is required |
| 8 | Required change | **T-F01-01** — add the confirmation. Observed controls in the frame: **"Sign out?"**, **"Keep offline copies"**, **"Sign out"**, **"Cancel"**. **"Keep offline copies" is a design requirement, not a verified capability** — it ships only when offline-copy retention exists (D4). Presentation belongs to **F14's host**; **sign-out semantics remain F01's** |
| 9 | VM state · actions | In `SettingsView`: `isConfirmingSignOut` (dialog), `isSigningOut` (already present), and — only if D4 approves copies — a `keepOfflineCopies` value with **no effect** until storage support exists. No view model is required; adding one is optional and must not introduce a service |
| 10 | Services · domain | `AppContainer.auth` → `AuthService.signOut()`; `AppContainer` observes the state change and clears `session`/`profileStatus` |
| 11 | Validation · rules | Cancelling **must not** sign out; the destructive label must be present and distinct; the dialog must not appear twice for one tap |
| 12 | States | Idle → dialog presented → signing out (progress) → signed out. Error path: a failed `signOut()` must not leave the UI claiming success |
| 13 | Security · privacy | Sign-out is destructive and session-ending; the confirmation is the only guard against an accidental tap. No credentials are retained |
| 14 | Offline | Sign-out must work offline (local session clear); if the provider call fails, the app must not stay half-signed-in |
| 15 | Localisation · RTL | Dialog title, destructive action, Cancel and any copies control in **both** catalogues; button order follows platform convention and mirrors correctly |
| 16 | Accessibility | Dialog announced with its title; destructive action labelled "Sign out"; Cancel reachable first in VoiceOver order; ≥ 44 pt |
| 17 | Pass | Tapping "Sign out" **presents a confirmation**; Cancel keeps the session and returns to Settings; confirming ends the session once |
| 18 | Fail | **A single tap signs out with no confirmation (today's behaviour)**; Cancel still signs out; the dialog appears in one language only |
| 19 | Tests | **Existing:** none for this behaviour. **Proposed:** a `SettingsView`-level test is not practical without UI automation; instead a view-model/`AppContainer` test asserting `signOut()` is **not** called before confirmation, plus the manual scenarios in §7.7 |
| 20 | DoD | Dialog verified in EN + AR, dark + light screenshots, Cancel path demonstrated, D4 recorded (copies control in or out), handover design-state updated |

**Honest status for M14:** design references **located and exported**, sign-out **functionality present**, confirmation presentation **missing**, offline-copy retention **unverified**, runtime **untested**. That is the whole truth of this row as it stands at `234a398`.

### 7.3.16 Screen completion checklist (Phase 2)

| Screen | Dark frame | Light frame | Exports in `docs/design/f01/` | Spec § | Implementation state | Open decision |
|---|---|---|---|---|---|---|
| A01 Splash | `84:13` | `1:64` | 2 | 7.3.1 | Implemented, unreachable issues: none | **D1** dots |
| A02 Value prop | `84:24` | `1:72` | 2 | 7.3.2 | Implemented — verify dots | — |
| A03 How it works | `84:42` | `1:87` | 2 | 7.3.3 | Implemented — verify arrangement | appearance reference |
| A04 AI privacy | `84:69` | `1:111` | 2 | 7.3.4 | Implemented — copy contradictory | **D2** wording |
| A05 Sign up | `85:2` | `1:125` | 2 | 7.3.5 | Implemented — legal links inert | **D3** documents |
| A06 Verify email | `85:27` (outdated) | `1:147` | 2 | 7.3.6 | Implemented as link flow | Figma redraw (T5) |
| A07 Log in | `85:44` | `1:161` | 2 | 7.3.7 | Implemented | — |
| A08 Forgot password | `85:67` | `1:181` | 2 | 7.3.8 | Implemented | — |
| A09 Reset confirm | `85:85` | `1:196` | 2 | 7.3.9 | **Absent by decision** | — |
| A10 Role select | `85:99` | `1:207` | 2 | 7.3.10 | **Absent by decision** | — |
| B01 Academic | `85:123` | `1:228` | 2 | 7.3.11 | Implemented | — |
| B02 Learning style | `85:157` | `1:259` | 2 | 7.3.12 | Implemented (written preview) | F03 contract |
| B03 Study goals | `85:185` | `1:284` | 2 | 7.3.13 | Implemented (exam dates deferred) | **Q11** deferral |
| B04 Complete | `85:214` | `1:310` | 2 | 7.3.14 | Implemented (destination F07) | F07 dependency |
| M14 Logout confirm | `85:2527` | `1:882` | 2 (under `f01/`) | 7.3.15 | **Confirmation missing** | **D4** copies control |

**Coverage: 15 of 15 screens specified · 30 of 30 exports mapped · 12 of 15 screens implemented in source · 2 absent by decision · 1 missing a presentation · 0 screens runtime-verified.**


## 7.4 Authentication-specific technical decisions

**Rule for this section:** each item states what the code does **today** and what remains **undecided**. Nothing here is resolved by this report; a decision closes only when Saleh records it (doc edit or explicit instruction), and the handover's design-state section is updated.

### 7.4.1 Splash branding and loading indicators

- **Verified today:** `SplashView` draws the brand mark from shapes (112 pt tile, radius 28, `SF` initials), shows `L10n.appName`, `L10n.splashTagline` and a circular `ProgressView` with `L10n.splashChecking`; the tile scales with Dynamic Type but is clamped at 168 pt so the spinner stays visible at AX5. It is shown for `!hasResolvedAuth` **and** while the profile read is in flight (`RootView:138`).
- **Observed design:** dark `84:13` shows a 112 pt tile with an **indeterminate indicator + caption**; the archived light `1:64` shows a **72 pt shadowed gradient tile** and **three dots** at y≈780 with no caption, on a page Figma titles *"archived, out of scope"*.
- **Undecided:** **D1** — do the frames lose the three dots, or does the app gain them? The light tile treatment is **not** to be copied (it contradicts `docs/06` §1.1 tokens), but the dots question blocks sign-off on both files.
- **Do not:** add a page indicator that pages nothing; export a raster logo (P0-09 records the gap and `ColorTokens` + shapes solve it).

### 7.4.2 Onboarding navigation

- **Verified today:** `OnboardingViewModel` owns `index`, `isFinished`; `advance()` completes on the last page; `select(_:)` jumps; `didSwipe(to:)` **clamps and never completes**; `skip()` completes; `store.markCompleted()` persists. `OnboardingView` binds `TabView` selection through `didSwipe` and hides the system indicator (`.never`), rendering `SFPageDots` in the footer. Onboarding sits **before** sign-in on purpose (`RootView:148–156`).
- **Observed design:** Skip is trailing in the header; the pager footer is dots + primary button; light `1:72` adds a back hit-area the app omits on slide 0.
- **Undecided / pending verification:** dot count and active treatment against `84:24`, tap-to-dot switching, and the A03 arrangement question (§7.3.3). **No code change is proposed** — the components exist and the rules are tested.
- **Do not:** rebuild `SFPageDots`; re-enable the `TabView` indicator; let a swipe complete the flow.

### 7.4.3 Registration and login validation

- **Verified today:** `AuthInput.validate(email:password:)` runs **before** any network call on both A05 and A07. Password rules are length + digit + **symbol** (`PasswordEvaluator`, three rules always listed with satisfied flags). `LoginViewModel` routes `.invalidEmail` → email field, `.weakPassword` → password field, and keeps `.wrongCredentials`/`.tooManyRequests`/`.networkUnavailable` in the banner. `SignUpViewModel` additionally requires a **trimmed non-empty name** and routes `.emailAlreadyInUse` to the email field.
- **Observed design:** dark `85:2` labels the name "(optional)" and states the third rule as an uppercase letter — **both are wrong** and are Figma-only fixes (T6). The light `1:125` has **no name field at all**.
- **Undecided:** whether the name field stays in the light reference (the app requires it) — a **frame** decision, not a code decision, and it does not block implementation.
- **Do not:** relax the name requirement to match a frame; move credential errors onto a field.

### 7.4.4 Email verification

- **Verified today:** Firebase email/password has **no OTP**; the app sends a **link** and A06 is a **status screen** with an explicit "I've verified — check now" action calling `refreshSession()`. The screen advances **only** when the refreshed session reports `isEmailVerified == true`; otherwise `isStillUnverified` shows a notice. Resend has a **60 s cooldown** (injectable for tests) whose label carries the remaining seconds; a `nil` session is treated as signed-out, not as an error. `RootView` refuses the home screen to any unverified session.
- **Observed design:** dark `85:27` still draws six OTP boxes (outdated); light `1:147` already draws the link flow.
- **Undecided:** none functional. **T5** (redraw `85:27`) is a Figma task and changes no code.
- **Do not:** build OTP entry, a code service, or phone auth; bypass the server re-query.

### 7.4.5 Password reset and anti-enumeration

- **Verified today:** A08 validates **email shape only**, calls `sendPasswordReset(to:)`, and shows the **same** confirmation for known and unknown addresses ("If an account exists for …"). `AuthService` already refuses to distinguish the two. The reset completes on the provider's **hosted page** (A09 is absent by decision).
- **Observed design:** dark `85:85` implies an in-app reset form; the light `1:196` is a sent-confirmation, which matches reality.
- **Undecided:** whether the app ever brings reset in-app — that needs `oobCode` deep linking, an associated domain and a paid Apple Developer account (docs/09 R22). Recorded as a deviation, **not** as missing functionality.
- **Do not:** add a "no account found" message; add an in-app new-password form.


### 7.4.6 Role selection and server-side authorization

- **Verified today:** `AppRole` = student / tutor / admin (**Study Group Member is not a role** — it is a capability via `groupIds`). `UserSession.isTutor` = tutor *or* admin. `CustomClaims` parses claims and has **no writer**. `firestore.rules:112–114` accepts only `role == 'student' && plan == 'free'` on create; `:126–130` pins `role`/`plan` on update via `keeps(...)` **and** an `onlyChanges(editableProfileFields())` allowlist; `:132` allows delete only for admins.
- **Observed design:** A10 `85:99` draws a role picker; the light `1:207` already says *"Accounts start as students; tutor/admin roles are granted by the institution"* and its CTA reads "Continue as student".
- **Undecided:** nothing about the mechanism — this is a **closed decision** (docs/09 Q13). What remains open is only the **frame** requiring no redraw.
- **Do not:** add a role step, write `role`/`plan`, gate a screen on a client-side role where a rule is the real control, or ship the DEBUG account switcher in Release. **UI gating is not authorization** — the rules are.

### 7.4.7 Legal links and deferred sign-in methods

- **Verified today:** A05 renders the legal sentence as **one** `AttributedString` (Terms and Privacy styled with `primary` + underline) and is **not tappable**; `auth.signUp.termsUnavailable` states the documents do not exist yet. VoiceOver reads the sentence plus that note. "Continue with Apple" is **absent** (Guideline 4.8 would require Sign in with Apple, which needs a paid developer account); Face ID is **deferred to P1** and must not appear as a dead control.
- **Observed design:** dark `85:2` and light `1:125` both show a "Continue with Apple" affordance — an **approved deviation**, not a defect.
- **Undecided:** **D3** — when Terms and Privacy exist and who publishes them (M1 + institution). Until then the sentence stays, the links stay inert, and the screen must not pretend otherwise.
- **Do not:** ship a `Link` to a placeholder URL; add a disabled Apple button; implement Face ID to satisfy a frame.

### 7.4.8 Learning preferences and study-goal persistence

- **Verified today:** B02 stores exactly one `LearningStyle` (Visual / Verbal / Read-Write / Kinesthetic) with a **written** preview per card; B03 stores `weeklyHours` (1–40) and a `TargetGrade` (A–D). Both write through `ProfileService` into allowlisted profile fields; `ProfileSetupAnswers` rebuilds the summary and supports **resuming** at the first unanswered step. **Nothing reads B03's values yet** — F06's planner is the intended consumer; B02's value is intended for F03's prompt.
- **Observed design:** light `1:284` includes an **Exam dates** control — an **approved deferral** (docs/09 Q11) because exam dates are per-course and belong to F06.
- **Undecided:** the **contract** with M2 (F03) and M3 (F06) — which exact values they read and in what shape. This is a cross-owner agreement, not a unilateral change.
- **Do not:** capture answers in a shape F06 cannot consume; add exam dates to B03; store a second preference copy.

### 7.4.9 Session restoration

- **Verified today:** `AppContainer.session` initialises from `auth.currentSession()`; `start()` observes `auth.stateChanges()` and sets `hasResolvedAuth` the first time a resolved state arrives (re-checked on **every** event, so sign-out clears `session` **and** `profileStatus`). `RootView` renders **six** branches and cross-fades between them; the profile gate asks the **server** (`profileStatus`), with a session latch (`hasCompletedProfileSetup`) so a momentarily stale answer cannot re-open the wizard. A DEBUG `-seedProfileSetup` / `-profileSetupStep` hatch exists and is compiled out of Release.
- **Observed design:** the frames show no session concept; this is architecture, not design.
- **Undecided:** nothing functional. **Pending verification:** cold start with a persisted session, background→foreground restore, and sign-out from a second device.
- **Do not:** treat `session == nil` as "signed out" (that reintroduces the log-in flash); persist the profile answer on the device as a gate.

### 7.4.10 M14 logout confirmation

- **Verified today:** `SettingsView.signOut()` sets `isSigningOut` and calls `container.auth.signOut()` **immediately** — a single tap ends the session, with no confirmation and no copies question.
- **Observed design:** `85:2527` / `1:882` show **"Sign out?"**, a **"Keep offline copies"** control, **"Sign out"** and **"Cancel"**.
- **Undecided:** **D4** — dialog now with the copies control deferred, or both deferred. Either way the **dialog is the defect fix** and the copies control is **not** implementable until retention semantics are proven.
- **Do not:** ship a copies toggle that changes nothing; move sign-out semantics out of F01; duplicate the M14 PNGs into `f14/`.


### 7.4.11 "Keep offline copies" semantics

- **Verified today:** **nothing.** No offline-copy capability could be established by inspection (F01 §16: *"a keyword search is not proof"*). What exists is `FileNotificationStore` for preferences and the F02-intended local-first model, neither of which is an offline-copy store with a retention policy.
- **Observed design:** the control appears inside M14 as a checkbox labelled "Keep offline copies".
- **Undecided:** whether the control ships now, later, or with a different wording — **D4**. If it ships, it needs: a defined retention scope (which artefacts), a defined deletion rule on sign-out, and a verified store. None of those exist today.
- **Do not:** render the toggle enabled; promise retention in copy; infer absence of offline copies repo-wide — the correct statement is **not evidenced in this scope**.

### 7.4.12 Archived-light design approval

- **Verified today:** Figma titles page `1:4` *"3 · Light screens (archived, out of scope)"*, yet **product direction keeps light in scope** (F01 §10 intro). 15 light exports exist and are mapped in F01 §14a/§15. Several light frames are **more current** than their dark counterparts: `1:147` (link flow) is current where `85:27` (OTP) is outdated; `1:87` (vertical rail) matches the component where `84:42` (horizontal) does not; `1:207` agrees with the role decision where `85:99` does not; `1:284` carries a deferred control.
- **Undecided:** **D5** — the light-mode sign-off scope for F01. Until it is ruled, treating the archived page as an exclusion is **not acceptable**, and neither is treating every light frame as approved.
- **Do not:** raise "out of scope" as a reason to skip light verification; treat a known-outdated dark frame as the target when its light sibling is current.

## 7.5 F01 architecture mapping

### 7.5.1 Layer mapping (target structure from §5.1) — **mapping only, no moves**

| Target layer | Current file(s) | Mapped as | Note |
|---|---|---|---|
| `Features/Auth/Views/` | `SplashView.swift`, `AuthFlowView.swift`, `LoginView.swift`, `SignUpView.swift`, `ForgotPasswordView.swift`, `EmailVerificationView.swift` (＋`DemoAccounts.swift`, `DeveloperAccountSwitcher.swift`) | Views | Six screens + two DEBUG helpers. `AuthFlowView` is the only navigation container |
| `Features/Auth/ViewModels/` | `LoginViewModel.swift`, `SignUpViewModel.swift`, `ForgotPasswordViewModel.swift`, `EmailVerificationViewModel.swift` | ViewModels | All `@MainActor @Observable`, all injected with `any AuthService` |
| `Features/Auth/Services/` | — | **not created** | Every service is shared (`Core/Auth`) |
| `Features/Auth/Models/` | — | **not created** | `PasswordStrength` stays in `Core/Auth` per the approved decision |
| `Features/Onboarding/Views` · `ViewModels` | `OnboardingView.swift` · `OnboardingViewModel.swift` | Views · ViewModels | `OnboardingPage` → `Models/` |
| `Features/Onboarding/Services` | `OnboardingStore.swift` | Services | The **one** genuinely feature-owned service; it would move here in an approved relocation |
| `Features/ProfileSetup/Views` | `ProfileSetupFlowView`, `…AcademicView`, `…LearningStyleView`, `…StudyGoalsView`, `…CompleteView` | Views | Wizard container + 4 steps |
| `Features/ProfileSetup/ViewModels` | the five view models | ViewModels | `ProfileSetupFlowModel` is a flow model, not a view model — it stays a model |
| `Features/ProfileSetup/Models` | `ProfileSetupAnswers`, `ProfileSetupStep`, `ProfileSetupFlowModel` | Models | Feature-specific types |
| `Core/Auth/*` | 7 files | **Core — stays** | Shared app-wide; F11's `isTutor` gate consumes `UserSession` |
| `Core/Profile/*` | 12 files | **Core — stays** | Shared by F01, F02 and F14's account surfaces |
| `Core/State/*` | `AppError`, `LoadState` | **Core — stays** | Used by every feature |
| `App/*` | `AppContainer`, `RootView`, `StudyForgeApp` | **App — stays** | Routing and composition |


### 7.5.2 Reusable components and services — reuse, never re-create

| Need | Existing thing to reuse | Where |
|---|---|---|
| Any field, password field, strength meter | `SFTextField`, `SFPasswordField`, `SFPasswordStrengthMeter` | `DesignSystem/Components/` |
| Any primary/secondary action | `SFPrimaryButton`, `SFButtonStyles` | `DesignSystem/Components/` |
| Any error, empty, loading state | `SFErrorBanner`, `SFErrorView`, `SFEmptyStateView`, `SFLoadingView` | `DesignSystem/Components/` |
| Any user-facing error **text** | `AppError` (already localised, with `recoveryAction`) | `Core/State/AppError.swift` |
| Pager indicator, pipeline diagram | `SFPageDots`, `SFPipelineDiagram` | `DesignSystem/Components/` |
| Choice, radio, segmented, slider, chips, rows | `SFChoiceChip`, `SFRadioCard`, `SFSegmentedField`, `SFSlider`, `SFChipFlow`, `SFDetailRow` | `DesignSystem/Components/` |
| Auth I/O, session stream, claims, password rules | `AuthService`/`FirebaseAuthService`/`MockAuthService`, `AuthStateStream`, `CustomClaims`, `PasswordStrength` | `Core/Auth/` |
| Profile read/write, catalogue, gate | `ProfileService`, `FirebaseProfileService`, `MockProfileService`, `CourseCatalogueStore`, `StoredProfile` | `Core/Profile/` |
| Routing and composition | `RootView` branches, `AppContainer` (+ `.previewing(...)`) | `App/` |
| Copy | `L10n` + both `.strings` catalogues (960 keys each) | `Core/Localisation/`, `Resources/` |

**Everything F01 needs already exists.** That is why §7.6 contains **no** "create a service" task, and why the one optional new type (`SignOutConfirmation`) is a *view*, not a service.

### 7.5.3 Architectural constraints on the F01 work

1. **No physical restructuring.** The flat `Features/Auth/*.swift` layout stays until a separately approved relocation runs on macOS (doc 19 §13, §5.12 of this report). §7.5.1 is a map, not an instruction to move files.
2. **No duplicate services.** `Core/Auth` and `Core/Profile` are shared; a `Features/Auth/Services/` folder with a wrapper would violate doc 19 §16 and add a seam with no responsibility.
3. **No new design-system component.** Every element the frames show has a component; `tools/check-tokens.sh` and `docs/06` §1.1 stay authoritative for any colour or type decision.
4. **DI through `AppContainer` only.** A screen receives `any AuthService` / `any ProfileService` / the container; nothing constructs a service, and nothing reaches for a singleton.
5. **State discipline.** `@MainActor @Observable` view models; `LoadState` where a screen has load phases; `AppError` for all user-facing failure text; no `Task { }` inside a view body.
6. **Localisation discipline.** No string literals in views; every new key added to **both** catalogues so `check-strings.py` stays green.
7. **Security discipline.** No client write to `role`/`plan`; no authorization claimed on the basis of a hidden button.


## 7.6 F01 implementation task breakdown

**Twelve tasks: seven immediately actionable (A), five decision-blocked (B).** Each is small enough to be one commit and names the exact file it touches. `T-F01-01` is the only task that changes user-facing behaviour without waiting for a decision.

### 7.6.1 Actionable now

| ID | Objective | Files to modify | New files | Exact change | Preserve | Acceptance | Tests | Commits |
|---|---|---|---|---|---|---|---|---|
| **T-F01-01** | Ship the **M14 confirmation** (the one confirmed defect) | `Features/Notifications/SettingsView.swift`; both `Localizable.strings` | none (optional `SignOutConfirmation.swift`) | Replace the direct `signOut()` call with `confirmationDialog`/`alert`: title = sign-out confirmation key, destructive = "Sign out", `Cancel`. Cancel performs **no** call | The existing `isSigningOut` progress state and destructive row role | Tap → dialog; Cancel → session kept; confirm → session ends once | Manual (§7.7); no unit test without UI automation | `feat(F01): add sign-out confirmation dialog` + `feat(F01): add sign-out confirmation strings` (2) |
| **T-F01-02** | Rule on **D1** and record it | `docs/handover/F01-AUTHENTICATION.md` §12–§13 | none | Write the ruling into the design-state table. No Swift change either way | `SplashView` behaviour | Ruling recorded in writing | — | `docs(F01): rule on A01 splash dots` (1) |
| **T-F01-03** | Verify **A02–A04 dots** against `84:24` — verify, do not rebuild | none (evidence) | none | Record count, active treatment, tap-to-switch, swipe-never-completes, EN + AR | `SFPageDots`, `OnboardingViewModel.didSwipe` | All four hold, screenshot recorded | `OnboardingTests` | `docs(F01): record onboarding dot verification` (1) |
| **T-F01-04** | Record the **A03 arrangement** finding | `docs/handover/F01-AUTHENTICATION.md` §10 A03 | none | State which appearance is the reference (dark horizontal vs light vertical) | `SFPipelineDiagram` | Note added; no second diagram | — | `docs(F01): record A03 diagram comparison` (1) |
| **T-F01-05** | Verify the **A06 link flow** on device | none (evidence) | none | Real inbox round-trip; countdown observed; wrong-address sign-out | `EmailVerificationViewModel` | Pass/fail recorded with screenshots | `EmailVerificationTests` | `docs(F01): record A06 verification` (1) |
| **T-F01-06** | Add a **guard test** that sign-up sends no role/plan | `ios/StudyForge/StudyForgeTests/AuthViewModelTests.swift` | none | Assert the sign-up path carries only email/password/name and no role field | Existing tests | Test fails if a role field is introduced | new test | `test(F01): assert sign-up sends no role or plan` (1) |
| **T-F01-07** | Verify **session restoration** | none (evidence) | none | Cold start with persisted session; background→foreground; sign-out clears session **and** `profileStatus` | `AppContainer.start()` | No log-in flash; one destination | `ProfileGateTests` | `docs(F01): record session restoration` (1) |


### 7.6.2 Decision-blocked tasks

| ID | Objective | Blocked by | Files it would touch | Exact change once unblocked | Preserve | Acceptance | Tests | Commits |
|---|---|---|---|---|---|---|---|---|
| **T-F01-B1** | Publish and wire the **legal links** on A05 | **D3** (documents do not exist) | `Features/Auth/SignUpView.swift`; both catalogues; possibly `Core/Config/LegalLinks.swift` | Replace the inert styled ranges with real `Link`/`openURL` targets; remove `auth.signUp.termsUnavailable`; keep the **single-sentence** construction | The one-`AttributedString` RTL behaviour and the a11y label | Two working links; Arabic wraps correctly | Manual | `feat(F01): make legal links tappable` + `feat(F01): remove terms-unavailable copy` (2) |
| **T-F01-B2** | Resolve the **A04 privacy copy** | **D2** | `Resources/en.lproj/Localizable.strings`, `Resources/ar.lproj/Localizable.strings` (keys `onboarding.privacy.*`, `onboarding.*` body) | Rewrite the body/claims so **one** policy is stated and it matches `Core/AI/AIRouter` reality; align the headline with the frame only if the frame is approved | The three-claim card structure and `OnboardingView` layout | Two visible claims can no longer contradict | Copy review; screenshots | `docs(F01): record A04 privacy wording decision` + `feat(F01): align A04 privacy copy` (2) |
| **T-F01-B3** | Ship or defer the **M14 copies control** | **D4** | `SettingsView.swift` (same file as T-F01-01) | If shipped: a labelled control **disabled** with a footer explaining it arrives with offline copies — or omitted entirely | The dialog from T-F01-01 | No control that pretends to work | Manual | `feat(F14): add offline-copies control` (1) or none |
| **T-F01-B4** | Re-point **B04's** destination | **F07** (B05 screen does not exist) | `Features/ProfileSetup/ProfileSetupCompleteView.swift` / `RootView` | Change the destination to F07's dashboard when it lands; keep the label "Go to dashboard" | The completion latch + `resolveProfile()` call | Button lands on the real dashboard | `ProfileGateTests` | `feat(F01): point B04 at the progress dashboard` (1) |
| **T-F01-B5** | Approve **light-mode sign-off** for F01 | **D5** | `docs/handover/F01-AUTHENTICATION.md` §14a/§15 | Record which light frames are approved references vs archived-only, per screen | All 30 exports | Every screen has a stated light position | — | `docs(F01): rule on light-mode scope` (1) |

**Deliberately absent from both tables** (and why): no OTP screen (mechanism rejected), no role picker (`firestore.rules` forbids it), no in-app reset (hosted page), no Face ID (P1 deferral), no Apple sign-in (Guideline 4.8 / paid account), no file moves, no `project.pbxproj` edits, no new shared component. A task that would create any of those is **out of scope**, not a smaller version of one of the above.

**Sequencing rule:** T-F01-01 first (it closes a real defect and needs no decision), then the evidence tasks (T-F01-03/04/05/07) so the runtime record exists, then the blocked set as decisions land. **No commit, push or PR without separate explicit approval**, and never to `main` or `develop`.


### 7.6.3 Task detail cards (M04)

> **Added by M04, not yet applied.** The tables in §7.6.1–§7.6.2 above are unchanged and remain authoritative for the task ids. This subsection adds what a fresh implementation agent needs and the tables could not hold: the screens each task touches, its parts, its validation and — most importantly — **when to stop**. Screen ids, node ids and design paths come from the verified M01–M03 package; the full mapping is in `docs/handover/F01-AUTHENTICATION.md` §14 and `docs/design/_fresh/m04-f01/F01-TASK-SCREEN-MAP.md`.

**Register totals:** 12 tasks · 7 actionable · 5 blocked · 42 parts · 8 legacy ids (T1–T8, 2 of them Figma-only) · 5 owner decisions (D1–D5) · **15 of 15 canonical screens referenced**.

**What F01 verified in the design package:** 37 F01 frames — 15 canonical, 2 adjacent (B06/B07, conflict C03), 20 state frames — with 22 new dark PNGs and 37 specifications staged. **No runtime evidence was produced by any milestone**, so every task below still ends in a recorded run, not in a claim.

#### T-F01-01 — Ship the M14 sign-out confirmation (the one confirmed F01 defect).

| | |
|---|---|
| Status | **actionable now** |
| Screens | M14 (`85:2527`) |
| Files | `Features/Notifications/SettingsView.swift`<br>`Resources/en.lproj/Localizable.strings`<br>`Resources/ar.lproj/Localizable.strings` |
| Acceptance | Tap → dialog; Cancel keeps the session; confirm ends the session once. |
| Tests | none without UI automation (manual walkthrough recorded) |
| Commit | feat(F01): add sign-out confirmation dialog + feat(F01): add sign-out confirmation strings (2) |
| **Stop if** | Stop if the dialog would need a new shared component or a change to AuthService. |

Parts:
1. Replace the direct signOut() call with confirmationDialog/alert
2. Add Title + destructive "Sign out" + Cancel to both catalogues
3. Cancel performs no call and leaves session and profileStatus intact
4. Keep the existing isSigningOut progress state and destructive row role

#### T-F01-02 — Rule on D1 (A01 splash dots) and record it.

| | |
|---|---|
| Status | **actionable now** |
| Screens | A01 (`84:13`) |
| Files | `docs/handover/F01-AUTHENTICATION.md` |
| Acceptance | Ruling recorded in writing. |
| Tests | — |
| Commit | docs(F01): rule on A01 splash dots (1) |
| **Stop if** | Stop unless the ruling comes from M1 — it is an owner decision. |

Parts:
1. Decide remove-or-keep for the three dots
2. Record the ruling in the design-state table
3. Change no Swift either way

#### T-F01-03 — Verify the onboarding dots against 84:24 — verify, do not rebuild.

| | |
|---|---|
| Status | **actionable now** |
| Screens | A02 (`84:24`) · A03 (`84:42`) · A04 (`84:69`) |
| Files | `evidence only` |
| Acceptance | All four hold, screenshot recorded. |
| Tests | OnboardingTests |
| Commit | docs(F01): record onboarding dot verification (1) |
| **Stop if** | Stop before changing SFPageDots. |

Parts:
1. Count and order
2. Active-dot treatment
3. Tap-to-switch
4. Swipe never completes onboarding (EN + AR)

#### T-F01-04 — Record the A03 arrangement finding (dark horizontal vs light vertical).

| | |
|---|---|
| Status | **actionable now** |
| Screens | A03 (`84:42`) |
| Files | `docs/handover/F01-AUTHENTICATION.md` |
| Acceptance | Note added; no second diagram. |
| Tests | — |
| Commit | docs(F01): record A03 diagram comparison (1) |
| **Stop if** | Stop if a second diagram is the proposed fix. |

Parts:
1. Name the reference appearance
2. Record that the vertical rail is approved
3. Build no second diagram

#### T-F01-05 — Verify the A06 link flow on device (real inbox round-trip).

| | |
|---|---|
| Status | **actionable now** |
| Screens | A06 (`85:27`) |
| Files | `evidence only` |
| Acceptance | Pass/fail recorded with screenshots. |
| Tests | EmailVerificationTests |
| Commit | docs(F01): record A06 verification (1) |
| **Stop if** | Stop before any OTP work — it is not authorised. |

Parts:
1. Real inbox round-trip
2. Countdown observed
3. Wrong-address sign-out
4. Server-side re-check is the only source of truth

#### T-F01-06 — Add a guard test proving sign-up sends no role and no plan.

| | |
|---|---|
| Status | **actionable now** |
| Screens | A05 (`85:2`) · A07 (`85:44`) · A10 (`85:99`) |
| Files | `ios/StudyForge/StudyForgeTests/AuthViewModelTests.swift` |
| Acceptance | Test fails if a role field is introduced. |
| Tests | AuthViewModelTests |
| Commit | test(F01): assert sign-up sends no role or plan (1) |
| **Stop if** | Stop if the payload shape has to change to make the test pass. |

Parts:
1. Assert the payload carries only email/password/name
2. Assert no role field is written
3. Assert the test fails if a role field is introduced

#### T-F01-07 — Verify session restoration end to end.

| | |
|---|---|
| Status | **actionable now** |
| Screens | A01 (`84:13`) · A07 (`85:44`) |
| Files | `evidence only` |
| Acceptance | No log-in flash; one destination. |
| Tests | ProfileGateTests |
| Commit | docs(F01): record session restoration (1) |
| **Stop if** | Stop if AppContainer.start() needs a behavioural change. |

Parts:
1. Cold start with a persisted session
2. Background → foreground
3. Sign-out clears session **and** profileStatus

#### T-F01-B1 — Publish and wire the legal links on A05.

| | |
|---|---|
| Status | **blocked** by D3 |
| Screens | A05 (`85:2`) |
| Files | `Features/Auth/SignUpView.swift`<br>`both Localizable.strings`<br>`possibly Core/Config/LegalLinks.swift` |
| Acceptance | Two working links; Arabic wraps correctly. |
| Tests | manual |
| Commit | feat(F01): make legal links tappable + feat(F01): remove terms-unavailable copy (2) |
| **Stop if** | Stop if the documents do not exist yet — placeholders are not publishable. |

Parts:
1. Publish Terms and Privacy
2. Replace inert styled ranges with real Link/openURL targets
3. Remove auth.signUp.termsUnavailable
4. Keep the single-sentence construction for RTL

#### T-F01-B2 — Resolve the A04 privacy copy so one policy is stated and it matches the router.

| | |
|---|---|
| Status | **blocked** by D2 |
| Screens | A04 (`84:69`) |
| Files | `Resources/en.lproj/Localizable.strings`<br>`Resources/ar.lproj/Localizable.strings` |
| Acceptance | Two visible claims can no longer contradict. |
| Tests | copy review · screenshots |
| Commit | docs(F01): record A04 privacy wording decision + feat(F01): align A04 privacy copy (2) |
| **Stop if** | Stop at the wording decision — it is an owner decision, not an implementation choice. |

Parts:
1. Rule the policy (data vs material, cloud fallback)
2. Rewrite body + claims
3. Keep the three-claim card structure
4. Align the headline only if the frame is approved

#### T-F01-B3 — Ship or defer the M14 offline-copies control.

| | |
|---|---|
| Status | **blocked** by D4 |
| Screens | M14 (`85:2527`) |
| Files | `Features/Notifications/SettingsView.swift` |
| Acceptance | No control that pretends to work. |
| Tests | manual |
| Commit | feat(F14): add offline-copies control (1) or none |
| **Stop if** | Stop if the capability behind the control does not exist. |

Parts:
1. Ship a labelled control only with a real capability
2. or omit it entirely
3. Never ship a control that pretends to work

#### T-F01-B4 — Re-point B04's destination at F07's dashboard when B05 lands.

| | |
|---|---|
| Status | **blocked** by F07 B05 |
| Screens | B01 (`85:123`) · B02 (`85:157`) · B03 (`85:185`) · B04 (`85:214`) |
| Files | `Features/ProfileSetup/ProfileSetupCompleteView.swift`<br>`App/RootView.swift` |
| Acceptance | Button lands on the real dashboard. |
| Tests | ProfileGateTests |
| Commit | feat(F01): point B04 at the progress dashboard (1) |
| **Stop if** | Stop while B05 does not exist — do not stub a dashboard. |

Parts:
1. Confirm B05 exists and is routed
2. Change the destination only
3. Keep the label "Go to dashboard"
4. Keep the completion latch and resolveProfile() call

#### T-F01-B5 — Approve light-mode sign-off for F01, per screen.

| | |
|---|---|
| Status | **blocked** by D5 |
| Screens | A01 (`84:13`) · A02 (`84:24`) · A03 (`84:42`) · A04 (`84:69`) · A05 (`85:2`) · A06 (`85:27`) · A07 (`85:44`) · A08 (`85:67`) · A09 (`85:85`) · A10 (`85:99`) · B01 (`85:123`) · B02 (`85:157`) · B03 (`85:185`) · B04 (`85:214`) · M14 (`85:2527`) |
| Files | `docs/handover/F01-AUTHENTICATION.md` |
| Acceptance | Every screen has a stated light position. |
| Tests | — |
| Commit | docs(F01): rule on light-mode scope (1) |
| **Stop if** | Stop if the ruling would exclude light by default. |

Parts:
1. Classify every light frame approved / archived-only
2. Record it per screen
3. Change no Swift

## 7.7 F01 testing and academic demonstration

**Nothing in this subsection was executed.** No macOS build, simulator run, device run or test invocation was performed while writing this report; every result column below is a **scenario to run**, not an observed outcome.

### 7.7.1 Environment and fixtures

| Need | How to get it (verified names) |
|---|---|
| Project / scheme | `ios/StudyForge/StudyForge.xcodeproj` · scheme **`StudyForge`** · test target **`StudyForgeTests`** |
| Deterministic auth | `MockAuthService(latency: .zero)` with `initialState:` and `forceFailure(.wrongCredentials / .networkUnavailable / .tooManyRequests / .emailAlreadyInUse)` — already used by previews |
| Open a specific onboarding slide | `xcrun simctl launch <device> com.studyforge.app -onboardingPage 2` (DEBUG only) |
| Open the wizard without registering | `xcrun simctl launch <device> com.studyforge.app -seedProfileSetup -profileSetupStep 2` (DEBUG only, compiled out of Release) |
| Switch demo roles | The DEBUG `key` toolbar button on A07 (`developerAccountSwitcher`) |
| Verification email | A real inbox (A06 cannot be faked end to end — the link is sent by the provider) |
| Empty/first-run state | Delete the app from the simulator, or use a `previewing(session: nil, hasCompletedOnboarding: false)` container |

### 7.7.2 Automated checks to run

```bash
# 1. Build (must pass before any test claim)
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'platform=iOS Simulator,name=iPhone 16' build

# 2. F01 suites, quoted verbatim in the evidence log
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'platform=iOS Simulator,name=iPhone 16' test \
  -only-testing:StudyForgeTests/AuthServiceTests \
  -only-testing:StudyForgeTests/AuthViewModelTests \
  -only-testing:StudyForgeTests/AuthInputTests \
  -only-testing:StudyForgeTests/AuthErrorMappingTests \
  -only-testing:StudyForgeTests/EmailVerificationTests \
  -only-testing:StudyForgeTests/PasswordEvaluatorTests \
  -only-testing:StudyForgeTests/CustomClaimsTests \
  -only-testing:StudyForgeTests/OnboardingTests \
  -only-testing:StudyForgeTests/OnboardingStoreTests \
  -only-testing:StudyForgeTests/ProfileSetupAcademicTests \
  -only-testing:StudyForgeTests/ProfileSetupLearningStyleTests \
  -only-testing:StudyForgeTests/ProfileSetupStudyGoalsTests \
  -only-testing:StudyForgeTests/ProfileSetupCompleteTests \
  -only-testing:StudyForgeTests/ProfileSetupAnswersTests \
  -only-testing:StudyForgeTests/ProfileSetupStepTests \
  -only-testing:StudyForgeTests/ProfileSetupFlowModelTests \
  -only-testing:StudyForgeTests/ProfileGateTests \
  -only-testing:StudyForgeTests/StoredProfileTests \
  -only-testing:StudyForgeTests/AppErrorLocalizationTests \
  -only-testing:StudyForgeTests/L10nTests

# 3. Static gates that must stay green
python3 tools/check-strings.py
bash tools/check-tokens.sh
```

**Report the output verbatim.** If a suite cannot run, write **NOT RUN** and the reason; never summarise a failure as "mostly passing".

### 7.7.3 Manual scenarios — successful happy path (record each as pass/fail)

| # | Starting screen | Steps | Expected |
|---|---|---|---|
| M1 | **A01 Splash** (cold launch) | Wait | Tile + tagline + indicator → **exactly one** destination; no log-in flash for a signed-in user |
| M2 | **A02** (first run) | Swipe ×2 to A04, then tap "Get started" | Onboarding completes; `hasCompletedOnboarding` persists across relaunch |
| M3 | **A07** (signed out) | Enter valid credentials → submit | Button shows loading; `RootView` swaps to the verified branch; onboarding already done → home |
| M4 | **A05** | Name + email + strong password → Create account | Rules tick live; lands on **A06** |
| M5 | **A06** | Open the emailed link in Mail, return, tap "I've verified — check now" | Advances to **B01** only after the server confirms |
| M6 | **B01 → B02 → B03 → B04** | Free-text institution, add two subjects, pick a style, set 12 h + grade A, Finish, "Go to dashboard" | Summary echoes every answer; home appears; relaunch does **not** reopen the wizard |
| M7 | **B08 Settings** (via `SignedInHomeView:504`) | Tap "Sign out" → confirm | Dialog appears; confirming returns to **A07**; signing in again restores the profile |
| M8 | **A08** | Enter a registered address → Send | Confirmation panel with the address; one email arrives; reset completes on the hosted page |


### 7.7.4 Manual scenarios — failure, boundary and recovery paths

| # | Starting screen | Steps | Expected |
|---|---|---|---|
| N1 | **A07** | Wrong password | **One** banner; no field marked; no "account not found" wording |
| N2 | **A07** | Malformed email, then tap Log in | Email field error, **no network request** |
| N3 | **A07** | Double-tap Log in quickly | Exactly one request; button disabled while submitting |
| N4 | **A05** | Submit with empty name / weak password | Name and password errors inline; no account created |
| N5 | **A05** | Register an address that already exists | Error on the **email** field; sign-up does not proceed |
| N6 | **A06** | Tap "check now" before verifying | Still-unverified notice + retry; **no** advance |
| N7 | **A06** | Tap resend three times fast | First sends; the rest are blocked by the countdown; no `tooManyRequests` banner |
| N8 | **A06** | Tap "use a different address" | Signs out → **A07**; the wrong address is escapable |
| N9 | **A08** | Enter an **unknown** address | **Identical** confirmation; no enumeration signal |
| N10 | **A08** | Turn network off → Send | Error banner; form keeps the address; no false success |
| N11 | **B01** | Continue with an empty major | Inline error; does not advance |
| N12 | **B01** | Type an institution not in the catalogue | Accepted as typed (free text is allowed) |
| N13 | **B02** | Continue with no style selected | Blocked (no default preselected) |
| N14 | **B03** | Drag the hours slider to both ends | Clamped to 1–40; readout matches |
| N15 | **B08 Settings** | Tap "Sign out", then **Cancel** | **Session retained**; no sign-out call |
| N16 | **Any signed-in screen** | Sign out on a second device, return to this one | Session clears; `profileStatus` resets; lands on A07 — never on somebody's home |
| N17 | **Deep link / DEBUG switcher** | Switch to a tutor demo account | Role comes from the claim; no role screen is shown; Release build has no switcher |
| N18 | **A04** | Read the three claims | **One** privacy policy, consistent with the router's real behaviour (blocked until D2) |

### 7.7.5 Role and permission boundaries (must be attempted, not assumed)

| Boundary | Test | Expected |
|---|---|---|
| Unverified user reaching home | Sign in with an unverified account | `RootView` renders **A06**, never `SignedInHomeView` |
| Client-side role escalation | Attempt to write `role`/`plan` from a debug console or a test harness | Denied by `firestore.rules:126–130`; the app has **no** code path that tries |
| Self-promotion on create | Attempt to create `users/{uid}` with `role: 'tutor'` | Denied (`:112–114`) |
| Cross-user profile read | Read another uid's profile | Denied unless tutor/admin (`:110`) |
| Account deletion | Student attempts delete | Denied (`:132`, admin only) |

**Rules must be verified with the Firebase emulator** — a UI test that only hides a button proves nothing.

### 7.7.6 Localisation, RTL, accessibility and appearance

| Area | Test | Expected |
|---|---|---|
| Arabic RTL | Launch in Arabic; walk A01 → B04 and M14 | No clipped text; chips/cards mirror; slider direction mirrors; legal sentence keeps one word order |
| Catalogue parity | `python3 tools/check-strings.py` | 960 × 2 keys, no missing/extra |
| Dynamic Type AX5 | Settings → Accessibility → Larger Text → AX5; walk all 15 screens | No truncation of primary actions; splash spinner visible; wizard Continue reachable |
| VoiceOver | Walk each screen | Headings `.isHeader`; decorative glyphs silent; countdown announced politely; dialog title read; error banners announced once |
| Dark / Light | Toggle the in-app appearance picker (B08) and system Light/Dark | Tokens only; no hard-coded colours; contrast holds in both |
| Reduce Motion | Enable it; navigate | Cross-fades shorten, not disappear; no jank |

### 7.7.7 Evidence to file

Per screen: two screenshots (dark + light) and, where Arabic changes layout, two more (AR dark + AR light), plus a pass/fail line with the scenario ID from §7.7.3/§7.7.4. Store under `research/testing/` (doc 13 §M1) and reference the file names in the sprint log. **A screenshot without a scenario ID is not evidence**, and a scenario without a screenshot is an assertion.


## 7.8 F01 completion and limitations

### 7.8.1 What exists, in one table

| Category | State at `234a398` |
|---|---|
| **Implemented in source** | 12 of 15 screens (A01–A08, B01–B04) with 4 auth view models, 5 profile view models, 1 onboarding view model, a flow model, a step enum and an answers model |
| **Absent by decision** | A09 (hosted-page reset) and A10 (server-owned role) — **no code is missing**, the design rows are deviations |
| **Missing** | **M14 confirmation presentation** — the only behaviour defect F01 owns today |
| **Shared services** | `Core/Auth` (7 files) and `Core/Profile` (12 files), fully protocol-first with mocks |
| **Test coverage** | 23 relevant test files, **all at view-model/service/model level**; zero view coverage |
| **Runtime evidence** | **None** — no build, no simulator/device pass, no VoiceOver, no RTL, no dark/light comparison |
| **Design evidence** | 15 dark + 15 archived-light exports, all mapped to screens; M14's PNGs live under `docs/design/f01/` |
| **Decisions** | **5 open** (D1–D5) plus 2 cross-owner contracts (F03, F06) |

### 7.8.2 Required implementation, ranked

1. **M14 confirmation** (T-F01-01) — closes a real defect, needs no decision, two commits.
2. **Evidence tasks** (T-F01-03/04/05/07) — no code, but without them F01 stays 🟡 forever.
3. **D2 copy alignment** (T-F01-B2) — the only remaining screen whose *content* is wrong rather than unverified.
4. **D3 legal links** (T-F01-B1) — a release blocker for A05.
5. **D5 light scope, D4 copies, D1 dots, B04 destination** — decisions and one small re-point.

### 7.8.3 What is reusable and must not be rebuilt

`SplashView`'s scaled brand mark · `AuthFlowView`'s typed navigation path · `LoginViewModel`/`SignUpViewModel` error-routing pattern · `EmailVerificationViewModel`'s injectable cooldown and testable `tickCountdown()` · `ForgotPasswordViewModel`'s anti-enumeration rule · `OnboardingViewModel`'s swipe-vs-button distinction · `ProfileSetupFlowModel` + `ProfileSetupStep.resumePoint` · `ProfileSetupAnswers`' echo-don't-derive summary · `AppContainer`'s `hasResolvedAuth` + `profileStatus` gates · all 20+ design-system components listed in §7.2.7.

### 7.8.4 Unresolved decisions (restated, not resolved)

| ID | Decision | Consequence of leaving it open |
|---|---|---|
| **D1** | A01 splash dot strip: remove from frames or add to the app | A01 cannot be signed off in either appearance |
| **D2** | A04 privacy wording: one policy, "data" vs "material", cloud claim | A screen that states two contradictory policies stays shipped |
| **D3** | A05 legal documents: when do Terms/Privacy exist | A05 keeps an inert legal sentence — a release blocker |
| **D4** | M14: dialog now + copies later, or both deferred | The copies control cannot ship without retention semantics |
| **D5** | Light-mode sign-off scope for F01 | 15 light references stay unapproved; the archived page cannot be treated as an exclusion |
| — | A03: which appearance is the diagram reference | A fidelity note stays unwritten |
| — | F03 contract (learning style) · F06 contract (hours/grade) | Both values are stored but unread — an integration risk, not a screen bug |

### 7.8.5 Runtime verification requirements (all NOT RUN)

Build (`scheme StudyForge`) · 20 F01 suites (§7.7.2) · `check-strings.py` · `check-tokens.sh` · 8 happy-path scenarios · 18 failure scenarios · 5 permission boundaries against the emulator · AR RTL · AX5 + VoiceOver · Dark + Light · Reduce Motion · screenshots filed in `research/testing/`.

### 7.8.6 Cross-feature dependencies

| Direction | Dependency |
|---|---|
| F01 → F11 | `UserSession.isTutor` gates the tutor surface; the role claim is F01's to read, not to grant |
| F01 → F14 | F14 hosts Settings and presents M14; **sign-out semantics stay F01's** |
| F01 → F07 | B04's destination is F07's B05 dashboard |
| F03 → F01 | B02's stored learning style is consumed by F03's prompt |
| F06 → F01 | B03's hours/grade are consumed by F06's planner |
| F13 → F01 | `plan` claim and `SubscriptionPlan` are read by F01, written by F13's webhook |
| F02 → F01 | The privacy claim on A04 must match how materials are actually processed |

---

**Phase 2 status: Section 7 complete — 8 subsections, 15 screen specifications, 30 design references mapped, 53 source files and 23 test files inventoried, 12 tasks (7 actionable, 5 blocked), 5 decisions left open, 0 runtime claims.**


---

# Phase 3 · Section 8 — F11 Tutor Content Studio

> **What this section is.** The implementation handover for **F11**, built from `docs/handover/F11-TUTOR.md` (measured across `36e6a2e` and PR #168 at `c68c941`), the source files read at `234a398`, and the historical tree inspected **read-only** at `c68c941`. No Figma call, no export, no branch switch, no worktree change.
> **Authorship.** Every J-frame is **M2 Mohammed's** (`…_Mohammed_202401702`) and **the historical F11 code at `c68c941` is his too** — written before the 23 Nov 2026 reassignment. Saleh owns the feature now; authorship stays as recorded and **nothing in this section proposes reattribution, deletion or a history rewrite**.
> **Runtime status.** **NOT RUN.** No build, simulator, device, VoiceOver, RTL or dark/light pass exists for any F11 screen.

## 8.1 Official feature requirements

### 8.1.1 The requirement, verbatim from doc 02

| Field | Value |
|---|---|
| **Feature** | F11 — Tutor Content Studio |
| **User role** | **Tutor** (and **Admin**, who holds tutor capabilities through `isTutor()`) |
| **Main task** | *"Publish and manage course material for a cohort"* |
| **Documented flow** | *"Create course → build roster → publish material → AI content review queue → approve / edit / reject → cohort progress view → send announcement → export gradebook"* |
| **Sub-tasks (doc 02 §6)** | 1 Create course · 2 Build roster (invite / code / import) · 3 Publish material with visibility + schedule · 4 AI content lands in review queue · 5 Approve / edit / reject with reason · 6 View cohort progress · 7 Send announcement · 8 Export gradebook |
| **Documented edge cases** | Student not enrolled · re-publishing an edited material (versioning) · **bulk approve with low-confidence items (warn)** · export with no data |
| **Data touched** | `courses/{id}`, `enrollments/{id}`, `reviewQueue/{id}`, `announcements/{id}` — plus **reads** of `materials/{id}` (F02) and progress data (F07) |
| **Developer / tester** | **M1 Saleh** / **M3 Tasbeeh** (doc 02 §2.3 group M-G) |
| **Screens** | **10 + 1 variant** — J01–J10 + J07b |
| **Priority** | J01–J07b P0; J02, J08–J10 P1 by design weight |

### 8.1.2 The eight capabilities, as requirements rather than screens

| # | Capability | Official requirement | Screen(s) |
|---|---|---|---|
| 1 | **Course management** | Create and edit a course with name, code, term dates, cover colour and an enrolment mode; archive/restore | J01, J02, J03 |
| 2 | **Roster** | Students enrolled in **this** course, with mastery and last-active; invite by name + student number; CSV export of the roster | J04 |
| 3 | **Material publishing** | A staged material becomes visible to the cohort only when published; publish date, cohort target, **notify students is opt-in per publish** | J05 |
| 4 | **AI content review** | AI-drafted summaries/quizzes/cards wait in a queue; **the tutor sees the confidence**; low-confidence items can be isolated | J06 |
| 5 | **Approve / edit / reject** | Three distinct decisions: approve as drafted, **edit & approve** (the edited text is what publishes), **reject with a mandatory reason** that never deletes the source | J07, J07b |
| 6 | **Student progress** | Topic mastery and recent activity for a student **the tutor teaches**, with an aggregate-first privacy statement | J08 |
| 7 | **Announcements** | Compose with audience (course / group / individual), templates, send-now or schedule | J09 |
| 8 | **Gradebook export** | CSV of the tutor's own course, client-side generation | J10 |

### 8.1.3 Roles and authorization boundaries

| Boundary | Requirement | Evidence |
|---|---|---|
| Who may enter F11 | **Tutor or Admin** — never a student | `UserSession.isTutor` = `role == .tutor \|\| .admin`; gate at `SignedInHomeView:104`, link at `:555` |
| What the client gate proves | That the **link and the destination screen** are hidden from students | UI only — **it is not authorization** |
| What actually authorizes | `firestore.rules` `isTutor()` / `isAdmin()` per collection | `courses`: read for admin/tutor/self-enrolled; **create only if `tutorUid == uid()`**; update/delete only for admin or the course's own tutor |
| Course ownership | A tutor reads and writes only their own courses | `courses` rule `resource.data.tutorUid == uid()`; **not exercised in this session** |
| Student visibility of F11 data | Students may read a course only if `uid() in enrolledUids`; review items and announcements are tutor-scoped | rules; **emulator test NOT RUN** |

**The honest statement to keep in every report:** a hidden navigation link is a usability decision; the rule is the control. Neither the baseline nor the historical implementation has been tested against the emulator in this session.


### 8.1.4 Feature-level acceptance criteria

**Pass (from F11 §8, unchanged):** a tutor signs in → J01 shows the four KPIs and the review alert → J06 → J07 approve → the row leaves the queue → J01's alert count drops → J03 creates a course → J05 publishes with notify on → J10 exports a CSV containing that course's attempts.

**Fail (any one is a feature-level failure):**

1. A **student account** reaches any J-screen, or a direct deep link is accepted.
2. An **unreasoned rejection** is recorded, or a rejection deletes the source item.
3. A **low-confidence** item disappears from the queue or is hidden from the tutor.
4. A **draft** becomes visible to students before publication.
5. A review **failure loses the item** rather than preserving it.
6. An export contains **another tutor's** course.
7. The app claims **delivery, scheduling execution or sync** it cannot evidence.

### 8.1.5 Cross-feature ownership boundaries

| Feature | Interface with F11 | Who owns what |
|---|---|---|
| **F01** Auth | `UserSession.isTutor`, `role`/`plan` claims | F01 grants nothing; roles are server-issued |
| **F02** Library | `materials` are the publishable items; `MaterialStore` is F02's | F11 **selects** from materials; it does not create or own them (D24: local-first) |
| **F03** Summaries · **F05** Quizzes | The artefacts that land in the review queue | Their generation is theirs; **F11 owns the human gate** |
| **F07** Progress | Roster mastery, last-active, at-risk | F07 computes; F11 displays a taught student's aggregate |
| **F09** Groups | J09's "group" audience | F09 owns group membership |
| **F13** Payments | Not used by F11 directly | `plan` limits are F13's |
| **F14** Notifications | "Notify students" and announcement delivery | F14 owns delivery; **F11 may not claim it happened** |

### 8.1.6 What is officially required vs observed vs existing vs proposed

| Category | Statement |
|---|---|
| **Official requirement** | The eight capabilities in §8.1.2, the rules in §8.1.3, and the acceptance criteria above — these come from doc 02 and the handover, not from a frame |
| **Observed design (Figma, inspected by the earlier audit — not re-inspected here)** | The 11 frames' labels and controls, quoted per screen in §8.3 and in F11 §9. Frames are **design evidence, not requirements**; J10's own footer even labels that surface *"Design-only in this prototype"* |
| **Existing capability (source, `234a398`)** | 13 `Features/Tutor` files + 9 `Core/Tutor` files; J01, J03, J06, J07 (inline reason, no sheet), J09 and the J10 CSV engine are implemented and application-reachable through the dashboard → course detail chain — see §8.2 and §8.4 |
| **Proposed implementation** | Every "required change" in §8.3 and every task in §8.7. None of it exists yet, and none of it is authorized by this report |


## 8.2 Complete source-file inventory

**Classification vocabulary used in every row** (marks appear in the *Class* column):

| Mark | Class | Meaning |
|---|---|---|
| **RU** | Reuse unchanged | Already satisfies the handover; no code change |
| **RM** | Requires modification | Exists but needs an approved change |
| **RI** | Requires integration | Exists and works, but is not wired to the screen/flow that needs it |
| **HI** | Historical implementation — evaluate for reuse | Exists only at `c68c941` (PR #168) |
| **SD** | Shared dependency | `Core/`, `App/`, `DesignSystem/` — used, not owned by F11 |
| **PN** | Proposed new file | **Not created** |
| **RV** | Runtime verification required | Behaviour cannot be confirmed without a device run |

### 8.2.1 `Features/Tutor` — 13 files, 2,499 lines at `234a398`

| File · symbol | Responsibility | Current implementation | Reachable | Class | Required action | Dependencies · tests |
|---|---|---|---|---|---|---|
| `Features/Tutor/TutorDashboardView.swift` · `TutorDashboardView` (284) | **J01 + J02**: KPI grid, review badge, create, course list with archive swipe | **Implemented.** Single `List` so `.swipeActions` works (iOS 15+, no preview SDK); `dashboardRow` restores spacing/insets; KPI tiles, `reviewBanner`, `createLink`, `courseCard`, `emptyState`; loading/error/empty branches | **Yes** — `SignedInHomeView:555`, from `tutorLink` | **RU** | None for J01; **J02 is covered here, not by a separate screen** (note for owner: the design draws J02 as its own frame) | `TutorDashboardViewModel`, `CourseStore`, `CohortSnapshot` · `TutorDashboardViewModelTests` |
| `Features/Tutor/TutorDashboardViewModel.swift` · `TutorDashboardViewModel` (137) | J01/J02 state, cohort aggregation, archive action | **Implemented.** `state: LoadState<[Course]>`, `pendingReviewCount`, `cohort: CohortSnapshot`; `load()` sums pending review items and roster across courses; `setArchived(_:archived:)` re-reads; `reviewBadge` returns `nil` at zero | **Yes** | **RU** | None | `CourseStore`, `CohortSnapshot`, `L10n` · `TutorDashboardViewModelTests` |
| `Features/Tutor/CourseDetailView.swift` · `CourseDetailView` (485) | **J04 + J05 + J10 host** plus course hub | **Implemented.** Header, tutor actions (→ review queue :105, → announcement :111, invite :117, share gradebook :124), published materials, roster rows, publish sheet (`publishSheet` :308), invite sheet (:410), `writeGradebook()` (:461) to `temporaryDirectory/gradebook-<courseId>.csv` | **Yes** — `TutorDashboardView:94` | **RU / RI** | J05 is a **sheet here**, not a standalone screen; J04 and J10 are **sections of this screen**. Nothing is broken — the mapping to the frames needs an owner decision (§8.9) | `CourseDetailViewModel`, `GradebookExporter`, `MaterialStore` · `CourseDetailViewModelTests` |
| `Features/Tutor/CourseDetailViewModel.swift` · `CourseDetailViewModel` (262) | Course, roster, publish, invite, gradebook state | **Implemented.** Course + materials + roster load; `publishSelection`, `publishDate`, `notifyStudents`, `canPublish`, `publish()`; invite name/number, `canInvite`, `invite()`; `canExport`, `gradebook()`, copy strings | **Yes** | **RU** | None | `CourseStore`, `MaterialStore`, `GradebookExporter` · `CourseDetailViewModelTests` |
| `Features/Tutor/CourseEditorView.swift` · `CourseEditorView` (211) | **J03** create/edit | **Implemented.** Name, code (`.characters`), two `DatePicker`s, cover-colour swatches (`CourseColour`), enrolment-mode rows, visible validation message, Save → `dismiss()` | **Yes** — `TutorDashboardView:190` and `:264` | **RU** | None. Validation message is deliberate (a disabled Save with no reason is a dead end) | `CourseEditorViewModel`, `CourseColour` · `CourseEditorViewModelTests` |
| `Features/Tutor/CourseEditorViewModel.swift` · `CourseEditorViewModel` (144) | J03 validation and write | **Implemented.** Trims name/code; **validates name + code only**; assembles a complete `Course` in one step so a write cannot half-succeed; defaults: term today → +120 days, mode `.code`, colour 0 | **Yes** | **RM** (candidate) | **End-date-after-start-date is NOT validated** — the handover (§9 J03) requires it. Also **no course-code uniqueness check** (owner decision) | `CourseStore` · `CourseEditorViewModelTests` |

| `Features/Tutor/CourseColour.swift` · `CourseColour` (44) | Six-token cover palette | **Implemented.** `count`, `colour(at:)` mapping indices onto `ColorTokens` (no literal hex) | **Yes** | **RU** | None | `ColorTokens` · covered indirectly by `CourseEditorViewModelTests` |
| `Features/Tutor/ReviewQueueView.swift` · `ReviewQueueView` (166) | **J06** review queue | **Implemented.** Pending count, low-confidence `Toggle`, bulk-approve button with `confirmationDialog` naming the count, rows (kind, material, confidence, warning badge when low), empty state distinguishing "filter hid everything" | **Yes** — `CourseDetailView:105` | **RU** | None for J06. The frame shows **chips** (`Pending / Low conf. / All`); the app has a **toggle** — an approved substitution needing owner confirmation (§8.9 D-6) | `ReviewQueueViewModel`, `ReviewItem` · `ReviewWorkflowViewModelTests` |
| `Features/Tutor/ReviewQueueViewModel.swift` · `ReviewQueueViewModel` (124) | J06 filtering and bulk approve | **Implemented.** `lowConfidenceOnly`, `pendingCount`, `items`, `filterHidEverything`, `canBulkApprove`; `approveAll()` decides only the **shown** items, then reloads | **Yes** | **RU / RV** | Bulk approve has the mandated confirmation; the **low-confidence warning is not distinct** from a normal confirmation | `ReviewItem`, `CourseStore` · `ReviewWorkflowViewModelTests` |
| `Features/Tutor/ReviewDetailView.swift` · `ReviewDetailView` (219) | **J07** review detail (**with an inline reject reason, not J07b**) | **Implemented.** Header (kind, confidence, material, outcome banner), editable `TextEditor` while pending, source snippet card, `safeAreaInset` decision bar with approve / edit-and-approve / reject **and a reason field on the same screen** | **Yes** — `ReviewQueueView:90` | **RI** | **J07b (reject-reason sheet) does not exist.** The stacked (not split) draft/source is a **deliberate accessibility substitution** — keep it | `ReviewDetailViewModel`, `ReviewItem` · `ReviewWorkflowViewModelTests`, `ReviewItemTests` |
| `Features/Tutor/ReviewDetailViewModel.swift` · `ReviewDetailViewModel` (131) | J07 state and rule enforcement | **Implemented.** `editedDraft`, `rejectReason`, `isDeciding`, `validationMessage`, `hasEdited`, `canDecide`; `decide(_:)` maps `ReviewError` → localised sentence; **`ReviewItem.decide` throws** `reasonRequired` / `editedTextRequired` | **Yes** | **RM** (J07b) | Present rejection as a sheet with the frame's four reasons + optional note; **on failure the item stays pending** (already true) and an error must be visible | `ReviewItem`, `CourseStore` · `ReviewItemTests`, `ReviewWorkflowViewModelTests` |
| `Features/Tutor/AnnouncementComposeView.swift` · `AnnouncementComposeView` (217) | **J09** announcement composer | **Implemented.** Title, body `TextEditor`, templates, audience rows, schedule toggle + `DatePicker`, send-now/schedule button, confirmation label | **Yes** — `CourseDetailView:111` | **RU / RI** | **Audience is not validated against enrolment**, and **no delivery channel exists** — storing an `Announcement` is not sending it | `AnnouncementComposeViewModel`, `Announcement` · `AnnouncementComposeViewModelTests` |
| `Features/Tutor/AnnouncementComposeViewModel.swift` · `AnnouncementComposeViewModel` (150) | J09 validation and commit | **Implemented.** `validationMessage`, `canSend`, `reachesStudents` (`audience == .course`), `applyTemplate` fills the **title only**, `sendNow()`/`schedule()` both `upsert` | **Yes** | **RM** | Enforce "individual must be enrolled"; **never claim delivery or scheduled execution** | `CourseStore`, `Announcement` · `AnnouncementComposeViewModelTests` |


### 8.2.2 `Core/Tutor` — 9 files, 1,183 lines at `234a398`

| File · symbol | Responsibility | Current implementation | Reachable | Class | Required action | Dependencies · tests |
|---|---|---|---|---|---|---|
| `Core/Tutor/CourseStore.swift` · `CourseStore` (protocol), `TutorError` (92) | Persistence seam: courses, roster, review items, announcements | **Implemented.** Ten async methods (`courses(tutorUid:)`, `course(id:)`, `upsert(_ course:)`, `deleteCourse(id:)`, `enrollments(courseId:)`, `upsert(_ enrollment:)`, `reviewItems(courseId:)`, `upsert(_ item:)`, `announcements(courseId:)`, `upsert(_ announcement:)`); `TutorError.asAppError` | **Yes** — `AppContainer.courses` | **RU** | None — this is the seam a Firestore implementation lands behind (local-first today, docs/09 D22) | `AppError` · `CourseStoreTests` |
| `Core/Tutor/FileCourseStore.swift` · `FileCourseStore` (157) | Disk persistence for the running app | **Implemented.** JSON file store, selected at `AppContainer:586` | **Yes** | **RU** | None — **no server sync**; never claim cross-device behaviour | `CourseStore` · `CourseStoreTests` |
| `Core/Tutor/ReviewItem.swift` · `ReviewItem`, `ReviewKind`, `ReviewStatus`, `ReviewDecision`, `ReviewError` (232) | The human-in-the-loop record and its rules | **Implemented.** `draft` kept verbatim after a decision; `sourceSnippet`; `confidence` with `isLowConfidence` (< 0.7, documented); `publishedText` (nil when pending/rejected); `decide(_:editedText:reason:)` **throws** `reasonRequired` / `editedTextRequired` | **Yes** | **RU** | None — this is the model-level guarantee the rules mirror | `AppError` · `ReviewItemTests`, `ReviewWorkflowViewModelTests` |
| `Core/Tutor/Announcement.swift` · `Announcement`, `AnnouncementAudience`, `AnnouncementTemplate` (128) | Announcement record, audiences, templates | **Implemented.** `visibility` derived from audience; `sentAt` / `scheduledFor`; `isSent` distinguishes the two | **Yes** | **RU / RI** | **No delivery or scheduler exists** — `scheduledFor` is stored, never executed | `L10n` · `AnnouncementComposeViewModelTests` |
| `Core/Tutor/GradebookExporter.swift` · `GradebookExporter`, `GradebookColumn` (93) | J10's CSV engine | **Implemented.** Pure functions; RFC 4180 escaping; ISO-8601 dates; empty cell (not "Never") for absent last-active; **English headers on purpose** (wire format, not copy); header row emitted for an empty roster | **Yes** — `CourseDetailView.writeGradebook()` | **RU** | None. **J10's frame footer is a prototype note; it is not evidence that export is missing** | `Enrollment` · `GradebookExporterTests` |
| `Core/Tutor/CohortSnapshot.swift` · `CohortSnapshot` (64) | J01's four KPIs | **Implemented.** Pure `from(_:now:)`; counts `.active` only; `activeFraction` nil for an empty cohort; injectable `now` | **Yes** | **RU** | None | `Enrollment` · `TutorDashboardViewModelTests` |

### 8.2.3 Shared surfaces F11 consumes (not owned by F11)

| File · symbol | Responsibility | Reachable | Class | Note |
|---|---|---|---|---|
| `App/AppContainer.swift` · `AppContainer` (677) | Composition: `let courses: any CourseStore` (`:217`), default `InMemoryCourseStore()` (`:309`), `FileCourseStore()` in the running container (`:586`); also `materials` (`:217` area), `ai`, `notifications` | **Yes** | **SD** | F11 is injected here; **no F11 service is constructed inside a view** |
| `Features/Home/SignedInHomeView.swift` · `SignedInHomeView` (684) | Role gate and entry point | **Yes** | **SD** | `:104` `session?.isTutor == true`; `:555` → `TutorDashboardView(container:)`. Admin sees it too (matches `isTutor()`) |
| `Core/Localisation/L10n.swift` · `L10n` | All F11 copy (`tutor*` keys) | **Yes** | **SD** | Two catalogues, 960 keys each; `check-strings.py` enforces parity |
| `Resources/en.lproj/Localizable.strings` · `ar.lproj/…` | F11 strings | **Yes** | **SD** | `tutor*` group is sizeable — see the count in §8.2.5 |
| `DesignSystem/Components/*` | `SFErrorBanner`, `SFPrimaryButton`, `SFTextField`, `SFDetailRow`, `SFEmptyStateView`, `SFLoadingView`, tokens, type scale, spacing, radius, layout | **Yes** | **SD** | **No new component is required by any F11 screen** |
| `Core/State/AppError.swift` · `AppError`, `LoadState` | Error mapping and load phases | **Yes** | **SD** | Every F11 view model already maps through them |
| `Core/Materials/*` · `Material`, `MaterialStore` (F02) | J05's publishable items | **Yes** | **SD** | Read-only for F11 |
| `backend/firestore.rules` · `isTutor()`, `courses`, `enrollments`, `materials`, `reviewQueue`, `announcements` | Server authorization | n/a | **SD** | Quoted in §8.5; **emulator tests NOT RUN** |

| `Core/Tutor/InMemoryCourseStore.swift` · `InMemoryCourseStore` (118) | Test / preview double | **Implemented.** Seeded in-memory store | **Yes** (previews, tests) | **RU** | None | `CourseStore` · used by every Tutor suite |
| `Core/Tutor/Course.swift` · `Course`, `PublishedMaterial`, `EnrolmentMode` (205) | Course, publishing record, enrolment modes | **Implemented.** `tutorUid`, term dates, `enrolmentMode`, `colourIndex`, `enrolledUids`, `publishedMaterials`, `isArchived`, `updatedAt`; `PublishedMaterial.publishedAt` + `notifiesStudents` with `isLive(at:)` / `isScheduled(at:)`; `publish(_:at:)`, `enrol(uid:at:)`, `liveMaterialCount(at:)`, `isRunning(at:)` | **Yes** | **RU** | None | `EnrolmentMode` · `CourseStoreTests` |
| `Core/Tutor/Enrollment.swift` · `Enrollment`, `EnrollmentStatus` (94) | Roster row: name, number, mastery, last active, status, at-risk | **Implemented.** `masteryPercent`, `isActive(since:)`, `isAtRisk` (documented threshold), status incl. pending | **Yes** | **RU** | None | `CourseStore` · `CourseStoreTests`, `GradebookExporterTests` |


### 8.2.4 Tests that exist at `234a398` (`ios/StudyForge/StudyForgeTests/`)

| File | Covers | Lines |
|---|---|---|
| `TutorDashboardViewModelTests.swift` | KPI aggregation, pending badge, archive, load/error/empty | 157 |
| `CourseStoreTests.swift` | Store contract, both implementations | 105 |
| `CourseEditorViewModelTests.swift` | Name/code validation, create vs edit, defaults | 114 |
| `CourseDetailViewModelTests.swift` | Course/roster/publish/invite/export state | 222 |
| `GradebookExporterTests.swift` | CSV escaping, columns, empty roster, ISO dates | 100 |
| `AnnouncementComposeViewModelTests.swift` | Required title/body, templates, send vs schedule | 115 |
| `ReviewWorkflowViewModelTests.swift` | Queue filter, bulk approve, decide paths | 174 |
| `ReviewItemTests.swift` | `decide` rules, `publishedText`, low-confidence threshold | 110 |

`CourseCatalogueStoreTests.swift` exists too but tests **B01's academic catalogue** (F01), not the tutor store — it is not F11 coverage.

**What the suites do not cover:** no test renders any F11 view; `ReviewQueueView`, `ReviewDetailView`, `CourseDetailView`, `TutorDashboardView`, `CourseEditorView` and `AnnouncementComposeView` have **zero** view-level coverage. `CourseEditorViewModelTests` does not test date ordering, because the rule does not exist yet (§8.2.1).

### 8.2.5 Localisation, security and proposed files

- **Localisation:** **103 `tutor*` keys** in `Resources/en.lproj/Localizable.strings` (parity enforced by `tools/check-strings.py`, 960 keys total per language). Historical PR #168 added a **second** catalogue `Features/Tutor/{en,ar}.lproj/TutorStudio.strings` with **194 keys each** — a parallel localisation system that doc 19 §6 does not allow inside a feature folder. Reusing it is an owner decision (§8.9 D-11).
- **Security rules in play (read, not executed):** `courses` (read: admin/tutor/enrolled self; create: `isTutor() && tutorUid == uid()`; update/delete: admin or owning tutor), `enrollments` (read admin/tutor/self; write tutor), `materials` (read admin/tutor/owner/`visibility == 'course'`; write owner with `textHash`), plus `reviewQueue`/`announcements` rules as published. **No emulator run, no live project test.**
- **Proposed new files: none required for J01–J10 as specified.** Two optional ones are named in §8.7 (`TutorRejectReasonSheet` only if J07b ships as a sheet; a realtime/delivery adapter only if D-8/D-9 approve it). Both are **not created**.
- **Historical files:** not counted here — they are inventoried separately in §8.4, because they are **not part of this snapshot's source** and must not be confused with it.


## 8.3 Screen-by-screen implementation specifications

**Eleven screens, the same twenty fields as Phase 2.** Frame names and IDs are copied from the published handover §2; **where the handover records a light frame name partially (`99_…`), that limitation is stated rather than guessed.** All 22 PNGs exist in `docs/design/f11/` at `234a398`. Observed design is quoted from the handover's layer inspection; existing code is what the file contains; everything else is proposed.

### 8.3.1 J01 · Tutor dashboard

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J01** · `DARK_99_Home_Dashboard_Tutor_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`85:1948`** · archived light **`1:1400`** (light name recorded only as `99_…` in the handover — **not fully evidenced**) |
| 3 | References | `docs/design/f11/J01_tutor-dashboard_dark_85-1948.png` · `J01_tutor-dashboard_light-archived_1-1400.png` · [figma 85-1948](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-1948) |
| 4 | Purpose · role | The tutor's cohort overview and home; **tutor or admin only** |
| 5 | Entry · exit | Entry: `SignedInHomeView:555` via `tutorLink` (gated `:104`). Exit: course row → `CourseDetailView`; "+ Create course" → `CourseEditorView(course: nil)` |
| 6 | Existing source | `Features/Tutor/TutorDashboardView.swift` (284), `TutorDashboardViewModel.swift` (137), `Core/Tutor/CohortSnapshot.swift` (64) |
| 7 | Existing UI · components | One `List` of dashed-off rows (`dashboardRow`), `LazyVGrid` of four `kpiTile`s, `reviewBanner` (`checkmark.seal`), `createLink`, `coursesHeading`, `courseCard` (6 pt colour bar, name, mono code, enrolment · materials, term dates, archived capsule); `SFErrorBanner`, `ProgressView` |
| 8 | Required change | **None in code.** The frame draws `Tutor` + `+ Create course` + a KPI grid + alert + "Your courses"; the app renders all of them. **Difference to record:** the frame's numbers (`124 / 86 / 68% / 7`, `12 items await AI review`) are **design fixtures, not data** |
| 9 | ViewModel state · actions | `state: LoadState<[Course]>`, `pendingReviewCount`, `cohort: CohortSnapshot`; `load()`, `setArchived(_:archived:)`, `archiveActionTitle(_:)`; copy accessors (`title`, four KPI labels, `reviewBadge` (nil at 0), `enrolmentLabel`, `materialLabel`, `termLabel`) |
| 10 | Services · domain | `CourseStore` (`courses(tutorUid:)`, `reviewItems(courseId:)`, `enrollments(courseId:)`, `upsert`), `CohortSnapshot.from(_:)`, `AppContainer.courses` |
| 11 | Validation · business rules | Courses are scoped to the signed-in tutor's uid; KPIs count **active** enrolments only; low confidence threshold 0.7 lives in `ReviewItem`; archive is reversible; a badge must not render "0" |
| 12 | States | Loading (spinner) · empty (`noCoursesBody` + create CTA) · error (`SFErrorBanner` with retry) · success (KPIs + badge + rows). **KPI skeletons are proposed, not built** |
| 13 | Security · privacy | Cohort aggregates only — no individual mastery on this screen. UI gate is not authorization; the `courses` rule scopes reads |
| 14 | Offline | `FileCourseStore` reads locally, so the dashboard opens offline; no sync claim |
| 15 | Localisation · RTL | `L10n.tutorDashboardTitle`, `tutorKpi*`, `tutorReviewBadge(n)`, `tutorCoursesHeading`, `tutorNoCourses`, `tutorCourseEnrolments/Materials`, `tutorTermDates(start,end)`; grid mirrors; dates use the locale's abbreviated format |
| 16 | Accessibility | Each tile is one combined element; the alert tile uses `warningText` **and** a value (not colour alone); cards combine into one label; ≥ 44 pt; AX5 keeps the 2-column grid legible |
| 17 | Pass | Tutor signs in → four KPIs + review alert + course rows render from the store; the badge count equals the pending items across courses |
| 18 | Fail | A student can open it; a tutor sees a course they do not teach; the badge shows 0; an archived course still counts in KPIs |
| 19 | Tests | **Existing:** `TutorDashboardViewModelTests` (aggregation, badge, archive). **Proposed:** a test that KPIs ignore archived courses, and a `CohortSnapshot` test for `activeFraction == nil` |
| 20 | DoD | Four KPIs verified against a seeded store on device; EN + AR; dark + light; screenshots filed; role gate demonstrated with a student account |


### 8.3.2 J02 · Tutor course list

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J02** · `DARK_100_Tutor_Course_List_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`950:294`** · archived light **`1131:2`** |
| 3 | References | `J02_tutor-course-list_dark_950-294.png` · `J02_tutor-course-list_light-archived_1131-2.png` · [figma 950-294](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=950-294) |
| 4 | Purpose · role | The tutor's course inventory; **tutor or admin** |
| 5 | Entry · exit | **No separate route exists.** J02 renders **inside J01** (same view, same view model); rows → `CourseDetailView`; "+ New course" → `CourseEditorView` |
| 6 | Existing source | `TutorDashboardView.swift` (course-list section `:79–118`), `TutorDashboardViewModel.swift` (`courses`, `enrolmentLabel`, `materialLabel`, `termLabel`), `Core/Tutor/Course.swift` |
| 7 | Existing UI · components | `coursesHeading`, `courseCard` (colour bar, name, code, `N enrolled · M materials`, term dates, archived capsule), trailing `.swipeActions` archive/unarchive, `emptyState` with create CTA |
| 8 | Required change | **Owner decision (§8.9 D-1):** is J02 a *separate screen* (as drawn, with "Only courses you teach" footer) or the section of J01 it is today? **No code change until that is ruled** |
| 9 | ViewModel state · actions | Shares `TutorDashboardViewModel`: `courses`, `isEmpty`, `isLoading`, `error`, `setArchived(_:archived:)`, `archiveActionTitle(_:)` |
| 10 | Services · domain | `CourseStore.courses(tutorUid:)`, `Course.enrolmentCount`, `Course.liveMaterialCount(at:)` |
| 11 | Validation · rules | Only courses the tutor teaches are listed (query by uid); archiving keeps the row with a badge rather than deleting; counts are derived, never stored |
| 12 | States | Loading · empty (`No courses yet` + CTA) · error (retry) · success. **Row skeletons are proposed** |
| 13 | Security · privacy | Course titles and counts are visible to the owning tutor only |
| 14 | Offline | Local store: the list renders offline |
| 15 | Localisation · RTL | `tutorCoursesHeading`, `tutorCourseEnrolments(n)`, `tutorCourseMaterials(n)`, `tutorCourseArchived`, `tutorArchive`/`tutorUnarchive`; swipe actions mirror in RTL |
| 16 | Accessibility | Each card is one element; swipe actions are **not** the only route (verify the VoiceOver actions menu); ≥ 44 pt |
| 17 | Pass | Rows show enrolment and published-material counts matching the store; archive works; empty state offers create |
| 18 | Fail | A course the tutor does not teach appears; counts are static; archiving deletes data |
| 19 | Tests | **Existing:** `TutorDashboardViewModelTests`. **Proposed:** a store-scoped test that `courses(tutorUid:)` never returns another tutor's course |
| 20 | DoD | D-1 ruled; counts verified against a seeded store; EN + AR; dark + light; screenshot filed |



### 8.3.3 J03 · Course create / edit

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J03** · `DARK_101_Tutor_Course_Create_Edit_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`85:2541`** · archived light **`1:1433`** |
| 3 | References | `J03_tutor-course-create-edit_dark_85-2541.png` · `J03_tutor-course-create-edit_light-archived_1-1433.png` · [figma 85-2541](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2541) |
| 4 | Purpose · role | Create or edit a course; **tutor or admin** |
| 5 | Entry · exit | Entry: J01 create link (`:190`, `:264`). Exit: Save → `dismiss()` to J01, whose `task` reloads |
| 6 | Existing source | `CourseEditorView.swift` (211), `CourseEditorViewModel.swift` (144), `CourseColour.swift` (44) |
| 7 | Existing UI · components | `SFTextField` name, `SFTextField` code (`.characters`), two `DatePicker`s, six-swatch colour row (28 pt circles, 44 pt targets, selected state), enrolment-mode rows, validation message in `ColorTokens.error`, `SFPrimaryButton` Save |
| 8 | Required change | **T-F11-02:** enforce **end date after start date** — required by the handover (§9 J03) and **absent** from `validationMessage` today. Course-code uniqueness stays an open policy (§8.9 D-4) |
| 9 | ViewModel state · actions | `name`, `code`, `termStart`, `termEnd`, `enrolmentMode`, `colourIndex`, `isSaving`, `error`, `isEditing`; `validationMessage`, `canSave`; `save() async -> Bool`; `draftCourse()` |
| 10 | Services · domain | `CourseStore.upsert(_:)`, `Course`, `EnrolmentMode`, `CourseColour` |
| 11 | Validation · rules | Name **and** code required (trimmed); term end **must follow** start (proposed); a course is written complete or not at all; `tutorUid` comes from the session |
| 12 | States | Idle · invalid (message + disabled Save) · saving · saved (dismiss) · error (`SFErrorBanner`) |
| 13 | Security · privacy | The new document's `tutorUid` is the signed-in uid, matching the `courses` create rule; an edit touches only exposed fields |
| 14 | Offline | Save writes locally; failure keeps the form and shows an error |
| 15 | Localisation · RTL | `tutorNewCourse`/`tutorEditCourse`, name/code/term labels, `tutorCoverColour`, `tutorEnrolmentModeLabel`, mode names; dates follow the locale; swatches mirror |
| 16 | Accessibility | Swatches announce label + `.isSelected`; mode rows combine into one element; the disabled-Save reason is **visible text** |
| 17 | Pass | Valid name/code/dates save once and the course appears in J01 with the chosen colour and mode |
| 18 | Fail | End before start is accepted; an empty field saves; Save is disabled with no explanation; two taps create two courses |
| 19 | Tests | **Existing:** `CourseEditorViewModelTests`. **Proposed:** date-order test (red until T-F11-02) and a no-duplicate-write test |
| 20 | DoD | Date rule implemented and tested; EN + AR; dark + light; create **and** edit demonstrated on device |

### 8.3.4 J04 · Course roster

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J04** · `DARK_102_Tutor_Course_Roster_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`85:2574`** · archived light **`1:1463`** |
| 3 | References | `J04_tutor-course-roster_dark_85-2574.png` · `J04_tutor-course-roster_light-archived_1-1463.png` · [figma 85-2574](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2574) |
| 4 | Purpose · role | Who is enrolled, how they are doing, how recently they were active; **tutor or admin** |
| 5 | Entry · exit | Entry: `CourseDetailView` (roster section `:226`). Exit: row → *(J08 — not built)*; "Invite" → the invite **sheet** (`:410`); export → share sheet |
| 6 | Existing source | `CourseDetailView.swift` (`rosterSection` :226, `rosterRow` :266, `inviteSheet` :410), `CourseDetailViewModel.swift`, `Core/Tutor/Enrollment.swift` |
| 7 | Existing UI · components | Roster rows: name, student number, mastery, last-active relative date, at-risk badge; invite sheet with name + number fields; `SFTextField`, `SFPrimaryButton`, `badge(_:tint:)` |
| 8 | Required change | **T-F11-04:** a **search field** (frame) is absent; **`Export`** from this screen exists only as J10's CSV of the whole roster. **Row tap → J08 is missing.** Decide whether J04 stays a section of `CourseDetailView` or becomes its own screen (§8.9 D-1) |
| 9 | ViewModel state · actions | `enrollments`, `isLoading`, `error`; `inviteName`, `inviteNumber`, `isInviting`, `canInvite`; `invite()`, `roster`, mastery/last-active formatting |
| 10 | Services · domain | `CourseStore.enrollments(courseId:)`, `upsert(_ enrollment:)`, `Enrollment` (`masteryPercent`, `isActive(since:)`, `isAtRisk`), `GradebookExporter` |
| 11 | Validation · rules | Roster is **scoped to the course**; mastery and last-active come from progress records (F07 writes them); invite requires a name and a student number; only `.active` rows count as students in `CohortSnapshot` |
| 12 | States | Loading · empty (`No students enrolled` + invite) · error (retry) · success. **Search-with-no-results is proposed** |
| 13 | Security · privacy | A tutor may read the roster of **their own** course only (`enrollments` rule: read admin/tutor/self; write tutor — tutor-wide, **not** course-scoped in the rule as published). This gap is §8.9 D-3 |
| 14 | Offline | Local store renders the roster; invites queue nothing — a failed write surfaces an error |
| 15 | Localisation · RTL | `tutorRosterTitle`, invite labels/placeholders, at-risk and status copy; relative dates localised; table columns mirror |
| 16 | Accessibility | Each row is one element with name + mastery + recency; the at-risk badge is not colour-only; ≥ 44 pt; AX5 reflows rather than truncating a name |
| 17 | Pass | Roster lists exactly the course's students with mastery and last-active; invite adds one row; export contains every row |
| 18 | Fail | A student from another course appears; mastery is fabricated; an invite duplicates an existing student; export omits rows |
| 19 | Tests | **Existing:** `CourseDetailViewModelTests`. **Proposed:** scoping test (another course's enrolments never returned), and an invite-deduplication test |
| 20 | DoD | Scoping verified with two seeded courses; search (if approved) demonstrated; EN + AR; dark + light; screenshots filed |



### 8.3.5 J05 · Material publish

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J05** · `DARK_103_Tutor_Material_Publish_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`85:2615`** · archived light **`1:1501`** |
| 3 | References | `J05_tutor-material-publish_dark_85-2615.png` · `J05_tutor-material-publish_light-archived_1-1501.png` · [figma 85-2615](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2615) |
| 4 | Purpose · role | Make a staged material visible to the cohort at a chosen time, optionally notifying; **tutor or admin** |
| 5 | Entry · exit | Entry: `CourseDetailView` publish **sheet** (`showingPublish`, `publishSheet:308`). Exit: Publish → sheet closes, materials refresh, gradebook file rewritten |
| 6 | Existing source | `CourseDetailView.swift` (`publishSheet` :308, `materialRow` :365), `CourseDetailViewModel.swift` (`publishSelection`, `publishDate`, `notifyStudents`, `canPublish`, `publish()`), `Core/Tutor/Course.swift` (`PublishedMaterial`, `publish(_:at:)`) |
| 7 | Existing UI · components | Material radio rows with source glyph, `DatePicker` (date + time), `Toggle` notify students, `SFPrimaryButton` Publish, cancel toolbar, `SFErrorBanner` |
| 8 | Required change | **Target cohort is missing** — the frame offers All / Group A / Group B and `PublishedMaterial` has **no cohort field**. Decide whether targeting ships (§8.9 D-5) or is documented as not implemented. **Scheduled publishing is stored, not executed** |
| 9 | ViewModel state · actions | `availableMaterials`, `publishSelection`, `publishDate`, `notifyStudents`, `canPublish`, `publishEmpty`; `publish() async -> Bool`; `canExport`, `gradebook()` |
| 10 | Services · domain | `CourseStore.upsert(_ course:)` via `Course.publish(_:at:)`, `MaterialStore` (F02), `GradebookExporter` |
| 11 | Validation · rules | No publish without a selection; a **future** `publishDate` makes the record **scheduled**, not live (`isLive(at:)` / `isScheduled(at:)`); `notifiesStudents` is opt-in per publish; a failed publish keeps the draft |
| 12 | States | Loading · empty (`publishEmpty`, CTA disabled) · publishing · published (dismiss) · error (banner, draft preserved). **Upload progress is proposed — there is no upload here** |
| 13 | Security · privacy | Publishing writes a `PublishedMaterial` on the tutor's own course. Whether students can then read it depends on `materials.visibility == 'course'`, **which this flow does not set** — an unproven link (§8.9 D-5) |
| 14 | Offline | Publish writes locally; failure shows an error; **notify students** cannot be honoured offline and must not claim to be |
| 15 | Localisation · RTL | Publish title, date label, notify toggle, action label, empty copy; date/time follow the locale; the sheet mirrors |
| 16 | Accessibility | Material rows combine into one element with `.isSelected`; the toggle is labelled; ≥ 44 pt |
| 17 | Pass | Publishing with notify **on** adds a live material; a future date records it as scheduled; students see nothing until then |
| 18 | Fail | A draft becomes visible before publish; publish fails and the selection is lost; the app claims students were notified when nothing delivers |
| 19 | Tests | **Existing:** `CourseDetailViewModelTests`. **Proposed:** `Course.publish` tests for live vs scheduled thresholds and for `liveMaterialCount` excluding scheduled items |
| 20 | DoD | D-5 ruled; live vs scheduled demonstrated on device; notify claim checked against F14's real capability; EN + AR; dark + light |

### 8.3.6 J06 · AI content review queue

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J06** · `DARK_104_Tutor_AI_Content_ReviewQueue_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`85:2644`** · archived light **`1:1527`** |
| 3 | References | `J06_tutor-review-queue_dark_85-2644.png` · `J06_tutor-review-queue_light-archived_1-1527.png` · [figma 85-2644](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2644) |
| 4 | Purpose · role | Where AI-drafted artefacts wait for a human decision; **tutor or admin**. Students never see this |
| 5 | Entry · exit | Entry: `CourseDetailView:105` (`ReviewQueueView(container:courseId:)`). Exit: row → `ReviewDetailView` (J07) |
| 6 | Existing source | `ReviewQueueView.swift` (166), `ReviewQueueViewModel.swift` (124), `Core/Tutor/ReviewItem.swift` (232) |
| 7 | Existing UI · components | Pending-count label, low-confidence `Toggle`, `SFPrimaryButton` bulk approve with `confirmationDialog`, rows (kind + symbol, material title, confidence %, warning capsule when `isLowConfidence`), empty state that distinguishes *queue clear* from *filter hid everything* |
| 8 | Required change | **RM:** the frame shows **chips** (`12 Pending / Low conf. / All`) and a **`Bulk approve 3 items`** label that names the count; the app has a toggle and a count-naming dialog but **no chips** and no count in the button title. Whether chips ship is an owner call (§8.9 D-6) |
| 9 | ViewModel state · actions | `lowConfidenceOnly`, `state: LoadState<[ReviewItem]>`, `isBulkApproving`, `error`; `pendingCount`, `items`, `isEmpty`, `filterHidEverything`, `canBulkApprove`; `load()`, `approveAll()`; copy helpers `kindName(_:)`, `confidenceLabel(_:)`, `bulkConfirmTitle()` |
| 10 | Services · domain | `CourseStore.reviewItems(courseId:)`, `upsert(_ item:)`, `ReviewItem` (`status`, `confidence`, `isLowConfidence`), `ReviewDecision.approve` |
| 11 | Validation · rules | Only **pending** items are listed; the filter narrows what bulk approve touches; **bulk approve is never silent** — a confirmation names the count; confidence is always shown, never hidden |
| 12 | States | Loading (spinner) · empty (`tutorReviewEmptyTitle/Body`) · filtered-empty (different copy) · error (retry banner) · success (rows + bulk bar). **Row skeletons are proposed** |
| 13 | Security · privacy | Review items are tutor-scoped by rule; a student cannot read them; the source snippet shown here is the same material the tutor may already read |
| 14 | Offline | Local store renders the queue; approve writes locally; no cross-device sync claim |
| 15 | Localisation · RTL | `tutorReviewTitle`, `tutorReviewPendingCount(n)`, `tutorFilterLowConfidence`, `tutorBulkApprove`, `tutorBulkApproveConfirmTitle(n)`, `tutorLowConfidenceBadge`, `tutorConfidenceValue(n)`, `tutorReviewEmpty*`; kind names reuse `summaryTitle`/`deckTitle`/`quizTitle` so tutors and students share vocabulary |
| 16 | Accessibility | Each row is one element (kind + material + confidence); the warning uses a **badge plus colour**; the bulk dialog is announced with its count; ≥ 44 pt |
| 17 | Pass | Queue lists pending items with page/material and confidence; filtering to low confidence narrows the list; bulk approve removes exactly those rows and J01's badge drops |
| 18 | Fail | A low-confidence item is hidden by default; bulk approve touches filtered-out items; approve fails and the row disappears anyway |
| 19 | Tests | **Existing:** `ReviewWorkflowViewModelTests`, `ReviewItemTests`. **Proposed:** a test that `approveAll()` never decides an item outside `items`, and a `filterHidEverything` test |
| 20 | DoD | D-6 ruled (chips vs toggle); filter + bulk approve demonstrated on device; EN + AR; dark + light; screenshots filed |


### 8.3.7 J07 · AI content review detail — edit and approve

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J07** · `DARK_105_Tutor_AI_Content_EditApprove_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`85:2686`** · archived light **`1:1566`** |
| 3 | References | `J07_tutor-edit-approve_dark_85-2686.png` · `J07_tutor-edit-approve_light-archived_1-1566.png` · [figma 85-2686](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2686) |
| 4 | Purpose · role | Read the AI draft **against its source**, then approve, edit-and-approve or reject; **tutor or admin** |
| 5 | Entry · exit | Entry: J06 row (`ReviewQueueView:90`). Exit: decision recorded → banner shown on the same screen; back returns to J06, whose `task` reloads and drops the decided row |
| 6 | Existing source | `ReviewDetailView.swift` (219), `ReviewDetailViewModel.swift` (131), `Core/Tutor/ReviewItem.swift` (`decide`) |
| 7 | Existing UI · components | Header (kind, confidence — warning colour when low, material title, outcome banner), editable `TextEditor` while pending / read-only text after, **stacked** source card, bottom decision bar (`safeAreaInset`) with approve, edit-and-approve, reject and a reason `SFTextField`, inline validation message |
| 8 | Required change | **RI:** move the rejection reason into **J07b's sheet** (frame) while keeping the model rule; ensure a **failed decision keeps the item pending and shows an error** (true today by construction — the store write throws before mutation is persisted). The **stacked** layout is an approved accessibility substitution — do **not** "restore" the two-column split |
| 9 | ViewModel state · actions | `item: ReviewItem`, `editedDraft`, `rejectReason`, `isDeciding`, `error`, `validationMessage`; `isPending`, `hasEdited`, `publishedText`, `bannerText`, `canDecide`; `approve()`, `editAndApprove()`, `reject()` → `decide(_:)` |
| 10 | Services · domain | `ReviewItem.decide(_:editedText:reason:)`, `ReviewError` (`reasonRequired`, `editedTextRequired`), `CourseStore.upsert(_ item:)` |
| 11 | Validation · rules | Rejection **requires** a reason; edit-and-approve **requires** changed text (`hasEdited`); `draft` stays immutable as the record of what the model produced; approve publishes the draft as-is; a rejected item has **no** `publishedText` |
| 12 | States | Loading (item passed in — no fetch) · pending (editable) · decided (banner + read-only outcome) · rule violation (`validationMessage` in error colour) · store failure (`SFErrorBanner`, item unchanged) |
| 13 | Security · privacy | Only tutors decide what reaches students (rules + model); rejection never deletes the source material; the source snippet is read-only evidence |
| 14 | Offline | Decision writes locally; a failure surfaces and leaves the item pending |
| 15 | Localisation · RTL | `tutorReviewDetailTitle`, `tutorDraftHeading`, `tutorSourceHeading`, `tutorApprove`, `tutorEditAndApprove`, `tutorReject`, `tutorRejectReasonLabel/Placeholder`, `tutorApprovedBanner`/`tutorEditedBanner`/`tutorRejectedBanner`, `tutorPublishedTextHeading`; text areas mirror |
| 16 | Accessibility | Draft and source stacked so both stay legible at AX3+ (**reason for the substitution**); decision buttons ≥ 44 pt and labelled; the outcome banner is announced; `TextEditor` has an accessibility label |
| 17 | Pass | Approve removes the item from J06 and publishes the draft; edit-and-approve publishes the **edited** text; reject with a reason records it and publishes nothing |
| 18 | Fail | Reject with an empty reason succeeds; the item disappears on a failed write; the original draft is overwritten so no audit trail remains |
| 19 | Tests | **Existing:** `ReviewItemTests` (rule throws), `ReviewWorkflowViewModelTests`. **Proposed:** a store-failure test asserting the item stays `.pending` and `error != nil` |
| 20 | DoD | Three decisions demonstrated on device; failure path demonstrated (forced store error); EN + AR; dark + light; screenshots filed |


### 8.3.8 J07b · Reject with reason (sheet from J07)

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J07b** · `DARK_105b_Tutor_Reject_Reason_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`1739:215`** · archived light **`1742:59`** |
| 3 | References | `J07b_tutor-reject-reason_dark_1739-215.png` · `J07b_tutor-reject-reason_light-archived_1742-59.png` · [figma 1739-215](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=1739-215) |
| 4 | Purpose · role | Capture **why** a draft is refused, so the decision is auditable; **tutor or admin** |
| 5 | Entry · exit | Entry: the **Reject** action on J07. Exit: "Reject item" → sheet dismisses and J07 shows the rejected outcome; "Cancel" → sheet dismisses, **item untouched** |
| 6 | Existing source | **No sheet exists.** The reason field lives **inline** on `ReviewDetailView` (`:166–171`); the rule lives in `Core/Tutor/ReviewItem.swift` (`decide`, `ReviewError.reasonRequired`) |
| 7 | Existing UI · components | Needs: a sheet with four reason choices (frame: *Inaccurate or wrong · Not supported by the source · Off-topic for this course · Other*), an **optional** note field with placeholder, destructive "Reject item", "Cancel". Reusable: `SFTextField`, `SFPrimaryButton`, `SFRadioCard`/`SFChoiceChip`, tokens |
| 8 | Required change | **T-F11-03 (blocked by D-1/D-7):** introduce the sheet. **The four reason strings do not exist in `L10n`** — new keys in both catalogues, or an owner decision to keep a free-text reason (§8.9 D-7) |
| 9 | ViewModel state · actions | Proposed: `selectedReason: RejectReason?`, `note`, `isSubmitting`; `canConfirm` (reason chosen); `confirm()` → `ReviewItem.decide(.reject, reason:)` |
| 10 | Services · domain | `ReviewItem.decide`, `ReviewError.reasonRequired`, `CourseStore.upsert(_ item:)` |
| 11 | Validation · rules | **A reason is mandatory**, the note is optional; the reason is recorded on the item; **rejection never deletes the source material**; a rejection with no reason must be refused by the model, not merely hidden by a disabled button |
| 12 | States | Reason empty → confirm disabled **and** the model still refuses if invoked; submitting; success → dismiss; **failure → sheet stays, item preserved, error shown** |
| 13 | Security · privacy | The rejection record is the ethics audit trail for AI content; it must be durable |
| 14 | Offline | Rejection writes locally; on failure the sheet must not dismiss |
| 15 | Localisation · RTL | Four reason labels + note placeholder + "Reject item"/"Cancel" in **both** catalogues; sheet content mirrors |
| 16 | Accessibility | Sheet title announced; reason options are single-choice with `.isSelected`; destructive action labelled; Cancel first in VoiceOver order |
| 17 | Pass | Choosing a reason and confirming records `.rejected` with that reason; the note is stored when supplied; the item is not deleted |
| 18 | Fail | **A failed rejection drops the item without an error** — the explicit failure case in the handover; confirm enabled with no reason; reason lost after save |
| 19 | Tests | **Existing:** `ReviewItemTests` (throws on missing reason), `ReviewWorkflowViewModelTests`. **Proposed:** a sheet-model test (`canConfirm` false without a reason) and a failure-preserves-item test |
| 20 | DoD | D-7 ruled (fixed reasons vs free text); sheet demonstrated in EN + AR, dark + light; **failure path demonstrated**; screenshots filed |


### 8.3.9 J08 · Student progress detail

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J08** · `DARK_106_Tutor_StudentProgress_Detail_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`815:153`** · archived light **`818:217`** |
| 3 | References | `J08_tutor-student-progress_dark_815-153.png` · `J08_tutor-student-progress_light-archived_818-217.png` · [figma 815-153](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=815-153) |
| 4 | Purpose · role | One taught student's mastery and recent activity, aggregate-first; **tutor or admin** |
| 5 | Entry · exit | Entry: **intended** from J04's roster row — **not wired** (`rosterRow` has no `NavigationLink`). Exit: "Back to roster" |
| 6 | Existing source | **No baseline file.** `Core/Tutor/Enrollment.swift` carries `masteryPercent` / `isActive` / `isAtRisk`; progress aggregates belong to `Core/Progress` (F07) |
| 7 | Existing UI · components | Needs: student header (name + `At risk` chip), course line with last-active, **topic mastery bars** (frame: `Tree basics 70 · Traversal 60 · Balancing 30 · Complexity 55`), recent activity rows (`Quiz — Trees 5/10`, `Flashcards 20 cards 85% recall`), privacy line *"Aggregate-first"*, "Send encouragement", "Back to roster". Reusable: `SFRadarChart` exists but the frame draws **bars** — use bars, not radar |
| 8 | Required change | **T-F11-05 (blocked by D-8):** build the screen **and** wire J04's row to it. Depends on a progress read surface F07 owns; **"Send encouragement" has no delivery channel** |
| 9 | ViewModel state · actions | Proposed: `enrollment`, `topicMastery: [TopicScore]`, `recentActivity: [ActivityRow]`, `isLoading`, `error`; `sendEncouragement()` (logging only unless D-8 approves a channel) |
| 10 | Services · domain | F07 progress/topic-mastery read model; `Enrollment`; **no** tutor-owned writing except the encouragement log (historical `TutorEncouragementLog` at `c68c941` is the only precedent — see §8.4) |
| 11 | Validation · rules | Only students **the tutor teaches**; aggregate-first copy must match the data access actually performed; no cross-cohort comparison; encouragement may not claim delivery |
| 12 | States | Loading (chart) · empty (`No activity yet`) · error (retry) · success. **Bars have no loading skeleton today — proposed** |
| 13 | Security · privacy | Personal progress data: rules must scope it to the tutor's own courses. The published `enrollments` rule is **tutor-wide**, which is broader than "my course" (§8.9 D-3) |
| 14 | Offline | Local read model only; encouragement queued/logged locally |
| 15 | Localisation · RTL | Header, chip, topic labels (topic names come from F05/F07 data, **not** `L10n`), activity rows, privacy statement, both actions; bars mirror |
| 16 | Accessibility | Bars expose value + label per row (not colour-only); the at-risk chip is text, not just tint; AX5 keeps percentages readable |
| 17 | Pass | Opening a taught student shows their topic mastery and recent activity, and the privacy line matches what is shown |
| 18 | Fail | A student outside the tutor's courses is reachable; mastery is fabricated; "Send encouragement" implies delivery that never happened |
| 19 | Tests | **Existing:** none in the baseline. **Proposed:** a view-model test for taught-scope filtering and an encouragement-log test (no delivery claim) |
| 20 | DoD | D-8 ruled; F07 read surface agreed; screen built **and** wired; EN + AR; dark + light; privacy statement reviewed by Saleh |


### 8.3.10 J09 · Announcement compose

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J09** · `DARK_107_Tutor_Announcement_Compose_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`815:214`** · archived light **`818:263`** |
| 3 | References | `J09_tutor-announcement-compose_dark_815-214.png` · `J09_tutor-announcement-compose_light-archived_818-263.png` · [figma 815-214](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=815-214) |
| 4 | Purpose · role | Tell a cohort, group or student something that matters; **tutor or admin** |
| 5 | Entry · exit | Entry: `CourseDetailView:111`. Exit: send/schedule → confirmation label on the same screen (`confirmationText`) |
| 6 | Existing source | `AnnouncementComposeView.swift` (217), `AnnouncementComposeViewModel.swift` (150), `Core/Tutor/Announcement.swift` (128) |
| 7 | Existing UI · components | Title `SFTextField`, body `TextEditor`, template buttons, audience rows (course/group/individual with radio glyphs and selected container), schedule `Toggle` + `DatePicker`, primary Send now / Schedule, `checkmark.circle.fill` confirmation, `SFErrorBanner` |
| 8 | Required change | **RM:** (a) **audience validation** — an individual target must be enrolled, and "group" must reference a real group (F09); (b) **delivery truthfulness** — `sendNow()` stores an `Announcement` with `sentAt` but **nothing sends it**; the copy must not read as delivered if F14 has no channel (§8.9 D-9) |
| 9 | ViewModel state · actions | `title`, `body`, `audience`, `wantsSchedule`, `scheduledFor`, `isSending`, `error`, `sent`; `validationMessage`, `canSend`, `reachesStudents`, `confirmationText`; `applyTemplate(_:)`, `sendNow()`, `schedule()` |
| 10 | Services · domain | `CourseStore.upsert(_ announcement:)`, `Announcement` (`visibility`, `sentAt`, `scheduledFor`, `isSent`), `AnnouncementAudience`, `AnnouncementTemplate` |
| 11 | Validation · rules | Title **and** body required (trimmed); templates fill the **title only** (deliberate: the app must not put words in a teacher's mouth); `reachesStudents` is `true` only for `.course` because the rules let a student read an announcement only when visibility is `'course'`; scheduling gates: no past-date execution exists |
| 12 | States | Idle · invalid (message) · sending · sent / scheduled (confirmation) · error (banner, draft preserved) |
| 13 | Security · privacy | Announcements are composed for the tutor's own course; the **visibility derivation** is the security-relevant part — choosing "individual" changes who can read it, and the screen says so |
| 14 | Offline | Stored locally; **no delivery offline**, and the confirmation must not imply it |
| 15 | Localisation · RTL | `tutorAnnounceTitle`, audience label + three audience names, title/body labels and placeholders, `tutorTemplatesHeading`, `tutorSendNow`, `tutorSchedule`, `tutorSentBanner`/`tutorScheduledBanner`; the composer mirrors; a template's title is localised copy |
| 16 | Accessibility | Audience rows combine into one element with `.isSelected`; the schedule `DatePicker` is labelled; ≥ 44 pt; AX5 keeps the Send button reachable |
| 17 | Pass | Sending now posts **once** and shows the sent confirmation; scheduling records the date; an un-enrolled individual is refused (after T-F11-06) |
| 18 | Fail | A second tap sends twice; an un-enrolled individual is accepted; the app claims students received it when nothing delivers; a scheduled item is presented as already sent |
| 19 | Tests | **Existing:** `AnnouncementComposeViewModelTests`. **Proposed:** audience-enrolment test, and a copy test that `sent` vs `scheduled` banners differ |
| 20 | DoD | D-9 ruled (delivery vs record-only); duplicate-send prevention demonstrated; EN + AR; dark + light; screenshots filed |


### 8.3.11 J10 · Gradebook export

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **J10** · `DARK_108_Tutor_Gradebook_Export_Mohammed_202401702` |
| 2 | Frame IDs | Dark **`950:329`** · archived light **`1131:38`** |
| 3 | References | `J10_tutor-gradebook-export_dark_950-329.png` · `J10_tutor-gradebook-export_light-archived_1131-38.png` · [figma 950-329](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=950-329) |
| 4 | Purpose · role | Give the tutor a spreadsheet of their own course's roster and progress; **tutor or admin** |
| 5 | Entry · exit | Entry: `CourseDetailView` share action (`shareGradebook` :161, `writeGradebook()` :461). Exit: system share sheet with `gradebook-<courseId>.csv` |
| 6 | Existing source | `Core/Tutor/GradebookExporter.swift` (93), `CourseDetailView.swift` (`writeGradebook` :461), `CourseDetailViewModel.swift` (`canExport`, `gradebook()`, copy) |
| 7 | Existing UI · components | **No dedicated screen.** The app writes the CSV to `temporaryDirectory` and offers it through a **share link/sheet**; `GradebookColumn` defines `Student · Student ID · Mastery % · Last active · Status` with `defaultColumns` = the first four |
| 8 | Required change | **D-10:** the frame draws a full **export configuration screen** (File type CSV, include scores/attempts, scope, students "All 38", from-date, Export CSV) — **none of that configuration exists**. Decide: build the configuration screen, or keep the one-tap export and document the difference. **The frame's own footer reads "Design-only in this prototype"** — that describes the *surface*, **not** the absence of export: `GradebookExporter` is real and tested |
| 9 | ViewModel state · actions | `canExport`, `gradebook()` (CSV string from `enrollments`), `isLoading`, `error`; `writeGradebook()` on the view builds the file URL |
| 10 | Services · domain | `GradebookExporter.csv(for:columns:)`, `GradebookExporter.escape(_:)`, `Enrollment`, `CourseStore.enrollments(courseId:)` |
| 11 | Validation · rules | **Only the tutor's own course** (rule-scoped read); RFC 4180 escaping so `O'Brien, Sara` stays one field; ISO-8601 dates; an **empty roster still produces a header row**; English headers are a **wire format**, not localised copy |
| 12 | States | Loading (roster) · empty (header-only CSV, no crash) · error (inline, no file) · success (share sheet). **The frame's loading/empty states are proposed, not built** |
| 13 | Security · privacy | The export contains student names and mastery — personal data leaving the device by the tutor's deliberate action. Scope must be the tutor's own course; **no cross-course export** |
| 14 | Offline | Generation is entirely client-side, so export **works offline** |
| 15 | Localisation · RTL | The **screen** copy is localised (`tutorGradebook*` keys); the **file** is not (documented decision). Sheets and buttons mirror |
| 16 | Accessibility | Share action is a labelled button, not an icon-only control; the file name is announced; ≥ 44 pt |
| 17 | Pass | Export produces a CSV containing exactly this course's enrolled students; a name with a comma survives; an empty course yields a header-only file |
| 18 | Fail | The export includes another course's students; a comma in a name splits columns; an empty roster crashes or produces a 0-byte file |
| 19 | Tests | **Existing:** `GradebookExporterTests`, `CourseDetailViewModelTests`. **Proposed:** a scope test (two courses seeded, only one exported) |
| 20 | DoD | D-10 ruled (configuration screen vs one-tap); CSV opened in a real spreadsheet on macOS; EN + AR screen copy; dark + light; screenshots filed |

### 8.3.12 Screen completion checklist (Phase 3)

| Screen | Dark | Light | PNGs in `docs/design/f11/` | Spec § | Baseline state | Owner decision |
|---|---|---|---|---|---|---|
| J01 | `85:1948` | `1:1400` | 2 | 8.3.1 | **Implemented & reachable** | — |
| J02 | `950:294` | `1131:2` | 2 | 8.3.2 | Implemented **inside J01** | **D-1** |
| J03 | `85:2541` | `1:1433` | 2 | 8.3.3 | Implemented; **date rule missing** | **D-4** |
| J04 | `85:2574` | `1:1463` | 2 | 8.3.4 | Implemented as a section | **D-1**, D-3 |
| J05 | `85:2615` | `1:1501` | 2 | 8.3.5 | Implemented as a sheet; **no cohort** | **D-5** |
| J06 | `85:2644` | `1:1527` | 2 | 8.3.6 | Implemented (toggle, not chips) | **D-6** |
| J07 | `85:2686` | `1:1566` | 2 | 8.3.7 | Implemented (inline reason) | D-7 |
| J07b | `1739:215` | `1742:59` | 2 | 8.3.8 | **Absent** | **D-7** |
| J08 | `815:153` | `818:217` | 2 | 8.3.9 | **Absent, not wired** | **D-8** |
| J09 | `815:214` | `818:263` | 2 | 8.3.10 | Implemented; **no delivery** | **D-9** |
| J10 | `950:329` | `1131:38` | 2 | 8.3.11 | CSV engine **implemented**; no config screen | **D-10** |

**Coverage: 11 of 11 screens specified · 22 of 22 exports mapped · 7 implemented in source · 1 absent (J08) · 1 absent variant (J07b) · 0 runtime-verified.**


## 8.4 Existing Tutor implementation and the historical Tutor Studio

### 8.4.1 Method — what was inspected, and how

| Item | Evidence |
|---|---|
| Baseline tree | Working tree at `234a398` (`feat/ios-native-polish`) — 13 `Features/Tutor` files, 9 `Core/Tutor` files |
| Historical tree | Commit object **`c68c941` exists locally** (`git cat-file -t` → `commit`; subject *"fix(F15): build merged topic mastery without a long chained expression"*). Inspected with `git ls-tree` / `git show` / `git grep` **only** — **no branch switch, no checkout, no worktree, no stash, no modification** |
| Reachability test | `git grep -n '<TypeName>' c68c941 -- ios/StudyForge` and inspection of every call site, **excluding `#Preview`** |
| PR metadata | **Unverified.** PR **#168**'s state, base and head were **not** re-read (the repository is private and returns 404 unauthenticated; the instruction is not to retry). The handover's published statement — *"PR #168 @ `c68c941`; +28 files; PR-only"* — is used **as published evidence, labelled unverified** |
| Runtime | **NOT RUN** for both trees |

### 8.4.2 The four classifications, with evidence

**A · Current application-reachable implementation (baseline, `234a398`)**

`SignedInHomeView:555` → `TutorDashboardView` → `CourseDetailView` → {`ReviewQueueView` → `ReviewDetailView`, `AnnouncementComposeView`, publish sheet, invite sheet, share-gradebook}. That chain is **wired end to end** and is the only F11 path a user can take. Nine screens' worth of capability live on it (J01, J02, J03, J04, J05, J06, J07-with-inline-reason, J09, J10-CSV).

**B · Historical implementation, internally connected but with no application-reachable root**

At `c68c941` the studio graph is **connected to itself**:

| Edge | Evidence (file:line at `c68c941`) |
|---|---|
| `TutorStudioHomeView` → `TutorCourseHubView` | `TutorStudioHomeView.swift:178` |
| `TutorCourseHubView` → `TutorPublishView` | `TutorCourseHubView.swift:58` |
| `TutorCourseHubView` → `TutorGradebookView` | `:91` |
| `TutorCourseHubView` → `TutorReviewQueueView` | `:160` |
| `TutorCourseHubView` → `TutorStudentDetailView` | `:251` |
| `StudentCoursesView` → `StudentCourseView` | `StudentCoursesView.swift:116` |
| **Root has no non-preview caller** | `TutorStudioHomeView` is instantiated only by its own preview (`:237`); `StudentCoursesView` only by its preview (`:133`); `TutorCourseHubView` only by `TutorStudioHomeView` + its preview (`:394`) |

**Therefore: internally connected, application-unreachable.** This is not a defect claim about the code — it is a statement about **entry points**, and it is exactly what the handover recorded.

**C · Historical components reusable independently**

`TutorReviewDrafter` (146), `TutorContentParser` (89), `TutorRejectReason` (33), `TutorGradebook` (143), `TutorStudentInsights` (130), `TutorStudentProgress` (113), `TutorEncouragementLog` (120), `CourseDirectory` (126), `TutorStudioComponents` (176), `TutorStudioCopy` (194) — plus the eight studio view models. None of them is a UI-only artefact; each is a candidate on its own merits (reuse matrix below).

**D · Functionality not evidenced in the inspected source**

Real-time collaboration, push/FCM delivery of announcements, server-side scheduled publication, a Firestore-backed `CourseStore`, cross-device sync, and any server-side enforcement test. **None exists in either tree**; all persistence is local (`FileCourseStore`), and no scheduler or delivery adapter was found.


### 8.4.3 Historical file inventory at `c68c941` (41 files in `Features/Tutor`; 9 in `Core/Tutor` — unchanged)

| Group | Files (lines) | What each adds beyond the baseline |
|---|---|---|
| **Studio views** | `TutorStudioHomeView` (239), `TutorCourseHubView` (396), `TutorPublishView` (273), `TutorReviewQueueView` (236), `TutorGradebookView` (174), `TutorStudentDetailView` (258), `StudentCoursesView` (135), `StudentCourseView` (285) | Studio home with archived tabs; a per-course hub mounting publish/gradebook/review/student-detail; a dedicated publish screen (not a sheet) with **cohort targeting + scheduling + AI drafting**; dedicated review-queue and gradebook screens; **J08's student detail**; **student-facing** course list/detail |
| **Studio view models** | `TutorStudioHomeViewModel` (94), `TutorCourseHubViewModel` (145), `TutorPublishViewModel` (184), `TutorReviewQueueViewModel` (112), `TutorGradebookViewModel` (100), `TutorStudentDetailViewModel` (129), `StudentCoursesViewModel` (127), `StudentCourseViewModel` (169) | State for all of the above, including `CourseDirectory` joins; `TutorPublishViewModel` uses `container.materials` + `container.ai` |
| **Domain/support** | `TutorReviewDrafter` (146), `TutorContentParser` (89), `TutorRejectReason` (33), `TutorGradebook` (143), `TutorStudentInsights` (130), `TutorStudentProgress` (113), `TutorEncouragementLog` (120), `CourseDirectory` (126) | AI **draft generation**, artefact parsing into `ReviewItem`s, **fixed rejection reasons**, gradebook aggregation, cohort **insights/progress**, an encouragement **log**, a course/roster directory |
| **Presentation support** | `TutorStudioComponents` (176), `TutorStudioCopy` (194) | Studio components and a **parallel copy layer** (not `L10n`) |
| **Localisation** | `en.lproj/TutorStudio.strings` (**194 keys**), `ar.lproj/TutorStudio.strings` (**194 keys**) | A second catalogue inside the feature folder — contrary to doc 19 §6 and §2's Resources rule |
| **Tests** | `StudentCoursesTests`, `StudentHomeViewModelTests`, `TutorContentParserTests`, `TutorCourseScreensTests`, `TutorGradebookTests`, `TutorReviewDrafterTests`, `TutorReviewQueueViewModelTests`, `TutorStudentDetailTests`, `TutorStudentInsightsTests` (9 new) + the 8 baseline Tutor suites that also exist there | Coverage for the studio graph and its support types |

**Two architectural observations, stated as evidence and not as verdicts:** `TutorStudioHomeView` constructs `FileCourseDirectory.shared` — a **singleton**, which doc 19 §4 forbids — and the studio carries its **own copy system**, which doc 19 §6 forbids. Any reuse must therefore be **selective**, not wholesale.


### 8.4.4 Reuse matrix

| Capability | Current baseline | Historical implementation | Reuse candidate | Integration requirement | Owner decision | Tests |
|---|---|---|---|---|---|---|
| Tutor home (J01) | `TutorDashboardView` **reachable** | `TutorStudioHomeView` (unreachable root) | **Baseline is sufficient** | — | **D-1** canonical home | `TutorDashboardViewModelTests` |
| Course list (J02) | Section inside J01 | Studio home list + archived tabs | **Partial** — archived-tab pattern | Only if D-1 chooses studio | D-1 | historical `TutorCourseScreensTests` |
| Per-course hub | `CourseDetailView` (485) | `TutorCourseHubView` (396) | **Study both** — same job, different shape | None unless adopted | **D-2** | — |
| Course create/edit (J03) | `CourseEditorView` (reachable) | Reuses the **same** `CourseEditorView` | **Baseline** (identical) | The date rule is missing in **both** | D-4 | `CourseEditorViewModelTests` |
| Roster (J04) | Section of `CourseDetailView` | `TutorCourseHubView` roster + `CourseDirectory` | **`CourseDirectory` (126)** as roster/search helper | Must drop the `.shared` singleton | D-1, D-3 | historical `TutorCourseScreensTests` |
| Material publish (J05) | Sheet; no cohort; no AI drafting | `TutorPublishView` + VM (**cohort targets, scheduling, `TutorReviewDrafter`**) | **Strong candidate** | Cohort must be modelled in `PublishedMaterial`; drafting must respect F03/F05 ownership | **D-5** | historical `TutorReviewDrafterTests` |
| AI review queue (J06) | `ReviewQueueView` (reachable) | `TutorReviewQueueView` (236) | **Compare**; the baseline is wired | Chips vs toggle is a UI decision | D-6 | `ReviewWorkflowViewModelTests` |
| Review detail (J07) | `ReviewDetailView` (reachable, inline reason) | `ReviewDetailView` + `TutorRejectReason` | **`TutorRejectReason` (33)** for J07b's four reasons | New `L10n` keys, or a documented exception | **D-7** | historical `TutorReviewQueueViewModelTests` |
| Reject-reason sheet (J07b) | **Absent** | Present in the studio flow | **Yes — highest-value reuse** | Sheet + model rule + failure handling | D-7 | proposed |
| Student progress (J08) | **Absent, not wired** | `TutorStudentDetailView`/VM + `TutorStudentInsights` + `TutorStudentProgress` | **Yes — the only implementation that exists** | F07 read contract; privacy copy | **D-8** | historical `TutorStudentDetailTests`, `TutorStudentInsightsTests` |
| Encouragement (J08 action) | **Absent** | `TutorEncouragementLog` (120) | **Yes, as logging only** | Must not claim delivery | D-8 | historical tests |
| Announcements (J09) | `AnnouncementComposeView` (reachable) | Studio uses the same composer | **Baseline** | Delivery is still absent | **D-9** | `AnnouncementComposeViewModelTests` |
| Gradebook (J10) | `GradebookExporter` (CSV, reachable) | `TutorGradebook` (143) + `TutorGradebookView` (174) | **Compare** — historical adds aggregation + a screen | Decide config screen vs one-tap | **D-10** | `GradebookExporterTests`, historical `TutorGradebookTests` |
| Student course browsing | **Absent** | `StudentCoursesView`/`StudentCourseView` | **Not F11's to adopt** | Student-side surface — coordinate with F02/F07 owners | not F11 | historical `StudentCoursesTests` |

**Read the matrix as evidence, not as a plan.** No row is selected; the "Reuse candidate" column names what *could* be reused and why, and every adoption is gated by the owner decision beside it.


### 8.4.5 Integration options for Saleh — evidence, not a recommendation of one

**Neither `TutorDashboardView` nor `TutorStudioHomeView` is declared canonical here.** Three viable shapes exist, and each is described with what it costs and what it does **not** fix.

| | **Option 1 — Baseline extended** | **Option 2 — Selective adoption (hybrid)** | **Option 3 — Studio adopted** |
|---|---|---|---|
| **Root** | `TutorDashboardView` (unchanged) | `TutorDashboardView` (unchanged) | `TutorStudioHomeView` — **must be wired**; it has no non-preview caller today |
| **What is added** | J07b sheet, J08 screen + roster link, date validation, audience validation | Option 1 **plus** historical support types: `TutorRejectReason`, `TutorStudentInsights`, `TutorStudentProgress`, `TutorEncouragementLog`, `TutorGradebook` (aggregation), and `TutorPublishView`/`TutorReviewDrafter` **only if** D-5/D-6 approve | The 8 studio views + 8 view models, `TutorStudioComponents`, `TutorStudioCopy`, 194-key `TutorStudio.strings` |
| **Screens satisfied** | All 11 (J08 built new) | All 11, with historical logic behind J07b/J08/J10 | All 11, plus a richer J05 and student-side course browsing |
| **Effort (files touched)** | ~6 | ~10–14 | 41 + root wiring + a decision on the dashboard |
| **Architectural debt it inherits** | None new | Must **de-singleton** `CourseDirectory` and keep copy in `L10n` | Must **de-singleton** `CourseDirectory`, **fold 194×2 strings into `L10n`**, and reconcile two copy systems |
| **Risk** | Lowest; everything is already reachable | Medium; partial adoption can leave two publish paths | Highest; a second navigation model, and the only app-reachable root currently bypassed |
| **What it does NOT fix** | Cohort targeting, AI drafting, delivery, scheduling, realtime | Same — none of those exist in code, in either tree | Same — the studio is richer UI, **not** richer backend |
| **Evidence basis** | §8.2, §8.3 | §8.4.3 support types; `TutorPublishViewModel` uses `container.materials`/`ai` | §8.4.2 B/C; 41 files, 9 new test files |

**What every option shares, and no option changes:** no server-backed store, no push/FCM delivery, no scheduled execution, no realtime sync, and no emulator-verified rules. Choosing between these options is a **navigation and code-reuse** decision, not a capability decision.

### 8.4.6 Preservation rules (non-negotiable)

1. **Authorship is M2 Mohammed's** for all 41 historical files and the 9 historical test files — the reassignment moved *responsibility*, not authorship. Every commit message that touches adopted code names the adoption and keeps his authorship in history.
2. **No deletion of historical work.** If Option 1 is chosen, PR #168 stays open and unmodified as the record of that implementation.
3. **No rebase, re-target, force-push or squash** of PR #168 — or of #169/#170 — without explicit approval.
4. **No reattribution** in docs, code comments, commits or the report: adopted code is described as *"M2's historical implementation, adopted by M1 on <date>"*.
5. **No new PR** may claim the studio work as original; the source commit (`c68c941`) is cited in the PR description.
6. **Nothing is adopted without a decision in §8.9** — evidence is not consent.


## 8.5 Business rules, security and data contracts

**How to read this section.** Each rule states *what is required*, *what the code does today*, and *whether anything enforces it beyond the UI*. Three sentences are true throughout and are never abbreviated away: **a hidden link is not authorization**; **a Figma fixture is not production data**; **a stored date is not a scheduled job**.

### 8.5.1 Tutor and admin role boundaries

- **Required:** only a tutor (or admin) reaches F11, and only their own courses.
- **Today:** `UserSession.isTutor` (`role == .tutor || .admin`); `SignedInHomeView:104` hides the link; `:555` pushes `TutorDashboardView`. `firestore.rules` `isTutor()` mirrors the definition at `:26–28`.
- **Enforcement gap:** the **UI** gate is proven by reading code; the **server** gate is *written* but **NOT exercised** (no emulator run, no live project). `courses` create is restricted to `tutorUid == uid()`; `update/delete` to admin or the owning tutor.
- **Do not claim:** "students cannot access F11" as a verified security property. Say: *the link is role-gated, and the rules express the same intent; neither was tested.*

### 8.5.2 Course ownership

- **Required:** a tutor sees and edits only courses they own/teach.
- **Today:** `Course.tutorUid`; the dashboard queries `store.courses(tutorUid:)`; the create rule binds `tutorUid` to the caller.
- **Gap:** the **local store** returns whatever it holds for that uid; there is **no test** asserting a second tutor's courses cannot leak, and no server-side read test. `TutorError` has no "not your course" case, because ownership is expressed in the query, not in a guard.

### 8.5.3 Course creation and editing

- **Required:** name and code; term dates where **end follows start**; enrolment mode; cover colour; a course is written complete.
- **Today:** name/code validated (trimmed, required); dates **not validated for order**; `CourseEditorViewModel.draftCourse()` builds one complete `Course`; `EnrolmentMode` = open / code / approval.
- **Gaps:** **term ordering missing** (T-F11-02); **course-code uniqueness** undecided (D-4); no "versioning" of a re-published course (doc 02 §6 edge case) — **not evidenced in either tree**.

### 8.5.4 Enrolment

- **Required:** build a roster; invite by name/number (code / picker / import per doc 02).
- **Today:** `Enrollment` with `status` (incl. pending), `masteryPercent`, `lastActiveAt`, `isAtRisk`; `CourseDetailViewModel.invite()` writes an enrolment from a name + student number; `Course.enrolledUids` also exists as a **second** membership list.
- **Gap:** two sources of truth for "who is in this course" (`enrolledUids` vs `enrollments`); **code/import enrolment modes are not implemented**; invites are not deduplicated; no approval flow for `.approval` mode.

### 8.5.5 Roster access

- **Required:** a tutor reads the roster of **their** course; a student reads only their own enrolment.
- **Today:** the app scopes by course id in the query. `firestore.rules` `enrollments`: `read` for admin/tutor/**any self**, `write` for **any tutor** — i.e. **not** narrowed to the tutor's own course.
- **This is a real gap to record, not to fix in this report:** the published rule is broader than the product rule (§8.9 D-3). Any claim of course-scoped enforcement would be false today.

### 8.5.6 Material publishing and visibility

- **Required:** a staged material is invisible to students until published; publishing is per course.
- **Today:** `Course.publish(_ material:at:)` appends a `PublishedMaterial`; `isLive(at:)` / `isScheduled(at:)` decide liveness; `notifiesStudents` is stored; `CourseDetailView` offers the publish sheet.
- **Gaps:** (a) **no cohort field** on `PublishedMaterial`; (b) the flow does **not** write `materials.visibility`, yet the `materials` read rule gates student access on `visibility == 'course'` — the two mechanisms are **not shown to be connected**; (c) publishing is local-only, so "students can see it" is true only of a shared backend that does not exist.


### 8.5.7 Scheduled publishing

- **Required:** publishing at a chosen future time must be honest about what happens then.
- **Today:** `PublishedMaterial.publishedAt` in the future makes `isScheduled(at:)` true and `isLive(at:)` false; the UI accepts a date/time.
- **Evidence boundary:** **nothing executes at that time.** There is no scheduler, no background task, no server job. The record simply stops being "scheduled" once the clock passes. **Do not describe this as scheduled delivery.**

### 8.5.8 AI review queue

- **Required:** AI artefacts wait for a human; only pending items are queued; bulk approve warns.
- **Today:** `ReviewStatus.pending/approved/edited/rejected`; `ReviewQueueViewModel.items` filters to pending; `approveAll()` decides only the visible rows; a confirmation dialog names the count; **low confidence is not hidden**.
- **Gap:** the mandated **"warn"** on bulk-approving low-confidence items exists only as a generic count confirmation; there is no distinct low-confidence warning. Queue contents are **seeded locally** — no production AI pipeline feeds it in either tree.

### 8.5.9 Source grounding

- **Required:** the tutor can check a draft against the passage it came from.
- **Today:** `ReviewItem.sourceSnippet` is rendered beside the draft (stacked) on J07; the historical `TutorContentParser`/`TutorReviewDrafter` show how a draft *could* be produced from material text.
- **Gap:** **nothing verifies** that the snippet is the actual source of the draft, and no live F03/F05 output is connected. The honest statement: *a snippet field exists and is displayed; its provenance is not enforced.*

### 8.5.10 Confidence indicators

- **Required:** the tutor sees confidence, and low confidence is isolable.
- **Today:** `ReviewItem.confidence` 0…1, `confidencePercent`, `isLowConfidence` (**< 0.7**, documented and matching other thresholds); J06 shows the badge and filters; J07 colours it with `warningText`.
- **Gap:** the value is **fixture data** in every path — no router produces it in these trees. The threshold is a product choice, not a measured calibration.

### 8.5.11 Approval and rejection

- **Required:** three distinct decisions; the draft stays as an audit record; a rejected item never publishes.
- **Today:** `ReviewDecision.{approve, editAndApprove, reject}`; `decide(_:editedText:reason:)` sets `status`, `reason`, `approvedText`, `decidedAt`; `publishedText` is `nil` for pending/rejected; `draft` is never overwritten.
- **Enforcement:** the rule is enforced **in the model** (throws) *and* stated in the rules; the model guard means the UI cannot construct the illegal state even if a screen forgets to ask.

### 8.5.12 Rejection reasons — and the failure path (J07b)

- **Required:** a reason is mandatory, the note optional, the rejection recorded, **the source material never deleted**, and **a failed rejection must preserve the item and show an error**.
- **Today:** the reason is **inline text** on J07; empty reasons are refused by the model (`ReviewError.reasonRequired`, surfaced as a localised sentence). A store failure is caught into `error:` with **no state mutation**, so the item remains `.pending` — the correct behaviour, achieved by construction rather than by a test.
- **Gap:** the **sheet** (four fixed reasons + optional note) does not exist; the four reason strings are not in `L10n`; the failure path has **no test**.


### 8.5.13 Student progress and privacy (J08)

- **Required:** topic mastery and recent activity for a student **the tutor teaches**, under an **aggregate-first** privacy statement, with no cross-cohort comparison.
- **Today:** **no J08 screen exists**; `Enrollment` carries `masteryPercent`, `isActive(since:)`, `isAtRisk`; `CohortSnapshot` aggregates a roster; F07 owns real topic mastery. Historical `TutorStudentInsights`/`TutorStudentProgress` show a possible shape.
- **Gap:** the screen, the roster link, and the read contract all remain to be built. **The privacy line must match the data access actually performed** — an "aggregate-first" label over a per-student detail screen is a contradiction unless the detail is scoped to a taught student (which is the intent).

### 8.5.14 Announcements and delivery (J09)

- **Required:** audience selection (course / group / individual); an individual target must be **enrolled**; scheduling must not claim delivery the app cannot perform.
- **Today:** `Announcement` with `audience`, `visibility`, `sentAt`, `scheduledFor`, `isSent`; the composer validates title/body, applies a **title-only** template, and `upsert`s; `reachesStudents` is computed from the audience.
- **Evidence boundary — the single most important honesty point in F11:** **there is no delivery channel.** No FCM, no push, no inbox insert, no server write beyond the local store. `sentAt` records *when the tutor pressed the button*, not that anybody received it. `scheduledFor` is never executed. Copy and demo language must say **"saved"** / **"queued"**, not "delivered".

### 8.5.15 Gradebook export (J10)

- **Required:** export only the tutor's own course; CSV generation client-side.
- **Today:** `GradebookExporter.csv(for:columns:)` — pure, tested, RFC 4180 escaping, ISO-8601 dates, empty cell for absent last-active, header row for an empty roster; `CourseDetailView.writeGradebook()` writes `gradebook-<courseId>.csv` to `temporaryDirectory` and offers it via share.
- **Prototype footer:** J10's frame ends with **"Design-only in this prototype"**. That sentence describes **the drawn export-configuration surface**, not the capability: **the CSV engine exists and is tested**. The absent part is the *configuration UI* (file type, include attempts, from-date), which is D-10.
- **Gaps:** no scope test across two courses; PDF is **not** shown in the frame and is not implemented; the export carries personal data (names, mastery) and relies on the tutor's deliberate action.

### 8.5.16 Data-contract summary

| Contract | Owner | State |
|---|---|---|
| `courses/{id}` ↔ `Course` | F11 | Model complete; **local store only** |
| `enrollments/{id}` ↔ `Enrollment` | F11 / F07 data | Model complete; **rule broader than the product rule** |
| `reviewQueue/{id}` ↔ `ReviewItem` | F11 | Model complete; **no producer** |
| `announcements/{id}` ↔ `Announcement` | F11 | Model complete; **no consumer/delivery** |
| `materials/{id}` visibility | **F02** | Read by F11; **not written by the publish flow** |
| `topicMastery` | **F05/F07** | Not read by F11 yet (J08 absent) |
| Custom claims (`role`, `plan`) | **F01** | Read-only in F11 |


## 8.6 F11 architecture mapping

**Mapping only — no file moves, no renames, no `project.pbxproj` change.** Doc 19 §13 makes relocation a separate approved macOS task; §5.12 of this report restates it.

### 8.6.1 Layer map

| Target layer | Baseline file(s) at `234a398` | Historical counterpart (not adopted) | Note |
|---|---|---|---|
| `Features/Tutor/Views/` | `TutorDashboardView`, `CourseDetailView`, `CourseEditorView`, `ReviewQueueView`, `ReviewDetailView`, `AnnouncementComposeView` (6) | `TutorStudioHomeView`, `TutorCourseHubView`, `TutorPublishView`, `TutorReviewQueueView`, `TutorGradebookView`, `TutorStudentDetailView`, `StudentCoursesView`, `StudentCourseView` (8) | One screen per file is already true in the baseline |
| `Features/Tutor/ViewModels/` | `TutorDashboardViewModel`, `CourseDetailViewModel`, `CourseEditorViewModel`, `ReviewQueueViewModel`, `ReviewDetailViewModel`, `AnnouncementComposeViewModel` (6) | 8 studio view models | All `@MainActor @Observable`, all injected with `any CourseStore` |
| `Features/Tutor/Models/` | `CourseColour` (1) | `TutorRejectReason`, `TutorGradebook`, `TutorStudentProgress`, `TutorStudentInsights`, `TutorPublishResult`, `TutorStudioCopy` | `Course`, `Enrollment`, `ReviewItem`, `Announcement` belong to **Core** (shared with F02/F07), so they stay |
| `Features/Tutor/Services/` | **none — correctly absent** | `TutorReviewDrafter`, `TutorContentParser`, `CourseDirectory` (a **singleton**) | A feature service layer is justified **only** if AI drafting or directory joins move into F11 (§8.9 D-5/D-6) |
| `Core/Tutor/` | `Course`, `CourseStore`, `FileCourseStore`, `InMemoryCourseStore`, `Enrollment`, `ReviewItem`, `Announcement`, `GradebookExporter`, `CohortSnapshot` (9) | **identical 9** — PR #168 did not change `Core/Tutor` | The domain is already shared; **no duplicate service is needed** |
| `Core/` (other) | `Core/State` (`AppError`, `LoadState`), `Core/Materials` (F02), `Core/Progress` (F07 read), `Core/AI` (gating only) | same | Read, not owned |
| `App/` | `AppContainer.courses` (injection), `RootView` (routing), `SignedInHomeView` (role gate + entry) | same | **The only place a tutor store is constructed** |
| `DesignSystem/` | `SFErrorBanner`, `SFPrimaryButton`, `SFTextField`, `SFDetailRow`, `SFEmptyStateView`, `SFLoadingView`, tokens/type/spacing | `TutorStudioComponents` (a private component set) | **No new shared component required** |
| `Localisation` | `Core/Localisation/L10n` + 2 catalogues (960 keys each; **103 `tutor*`**) | `TutorStudio.strings` (194 × 2, feature-local) | Doc 19 §6 allows exactly one catalogue system |
| Tests | 8 Tutor suites (§8.2.4) | +9 studio suites | Historical tests are evidence of behaviour, not coverage of the baseline |


### 8.6.2 Duplicate and overlapping components (identified, not resolved)

| Overlap | Files | Nature | Consequence if both ship |
|---|---|---|---|
| Dashboard vs studio home | `TutorDashboardView` / `TutorStudioHomeView` | Two tutor landing screens | Two entry points, two copy sets, two KPI treatments. **D-1** |
| Course detail vs course hub | `CourseDetailView` (485) / `TutorCourseHubView` (396) | Same job, different structure | Duplicated roster, publish, gradebook routes. **D-2** |
| Review queue | `ReviewQueueView` (166) / `TutorReviewQueueView` (236) | Same job | Two filters, two row designs. **D-6** |
| Review detail | `ReviewDetailView` (219) (inline reason) / studio `ReviewDetailView` + `TutorRejectReason` | Divergent reject UX | The sheet exists only historically. **D-7** |
| Gradebook | `GradebookExporter` (CSV, tested) / `TutorGradebook` (143) + `TutorGradebookView` | Aggregation vs raw export | Two different column models. **D-10** |
| Copy systems | `L10n` (2 catalogues) / `TutorStudio.strings` (2 × 194) | Parallel localisation | Parity tooling (`check-strings.py`) does **not** cover the second system — a real audit hole. **D-11** |
| Membership lists | `Course.enrolledUids` **and** `enrollments/{id}` | Two sources of truth | Counts can disagree; the rules read `enrolledUids`, the roster UI reads `enrollments`. **D-3** |
| Publish paths | Sheet in `CourseDetailView` / `TutorPublishView` | Two publish flows if both are kept | Cohort + drafting exist only in the historical one. **D-5** |

### 8.6.3 Recommendations about **structure** (not about which option to take)

1. **No new service wrapper.** `CourseStore` already spans courses, roster, review and announcements; adding `TutorCourseService` or similar would create a pass-through layer with no responsibility (doc 19 §16).
2. **No duplicate models.** `Course`, `Enrollment`, `ReviewItem` and `Announcement` stay in `Core/Tutor/`; a `Features/Tutor/Models/Course` copy would split the domain.
3. **No `Features/Tutor/Services/` yet.** It becomes justified only by an approved adoption of drafting/directory logic (D-5/D-6).
4. **No physical restructuring in this phase.** The flat folder stays until a separately approved relocation runs on macOS with a build after each feature.
5. **One copy system.** Any adopted studio string moves into `L10n` (both catalogues) and `TutorStudio.strings` is retired **at adoption time**, not left as a parallel system.
6. **No singleton.** `FileCourseDirectory.shared` must become an injected `CourseStore`/directory dependency in `AppContainer` before any reuse.
7. **Accessibility substitutions are kept.** J07's stacked draft/source and J03's visible validation message are deliberate; "restoring" the frame layout would regress AX behaviour.


## 8.7 F11 implementation task breakdown

**Sixteen tasks in four classes. Nothing here is authorized** — each task needs Saleh's explicit go-ahead, and the commit, push and PR gates stay separate. Conventional Commit scopes follow doc 12 §4 (`feat(F11): …`, `test(F11): …`, `docs(F11): …`).

### 8.7.1 Immediately actionable — no owner decision required

| ID | Objective | Existing files | Proposed new | Intended change | Preserve | Acceptance · tests | Commits |
|---|---|---|---|---|---|---|---|
| **T-F11-01** | Enforce **term end after start** on J03 | `Features/Tutor/CourseEditorViewModel.swift`; `ios/StudyForge/StudyForgeTests/CourseEditorViewModelTests.swift` | none | Add a third clause to `validationMessage`: when `termEnd <= termStart`, return a new localised string (`tutorTermOrderInvalid`); add the key to **both** catalogues | Visible validation message (never a silent disabled button); complete-or-nothing write | End-before-start cannot be saved; test asserts both the message and `canSave == false` | `feat(F11): reject a course whose term ends before it starts` + `feat(F11): add term-order string` + `test(F11): cover term ordering` (3) |
| **T-F11-02** | Make the **bulk-approve warning** specific to low confidence | `Features/Tutor/ReviewQueueViewModel.swift`, `ReviewQueueView.swift` (dialog copy) | none | When every shown item `isLowConfidence`, use a distinct confirmation body (`tutorBulkApproveLowConfidenceBody`); otherwise keep the current one | The count-naming title; the "only what is shown" semantics | A low-confidence-only selection shows the warning; test asserts the chosen key | `feat(F11): warn when bulk-approving low-confidence drafts` + `test(F11): …` (2) |
| **T-F11-03** | Prove **a failed decision preserves the item** | `ios/StudyForge/StudyForgeTests/ReviewWorkflowViewModelTests.swift` (or a new `ReviewDetailViewModelTests.swift`) | optional new test file | Add a failing-store double and assert `item.status == .pending` **and** `error != nil` after a throwing `upsert` | No behaviour change — this is a **test only** | Test red if a future refactor mutates state before the write | `test(F11): keep a review item pending when the write fails` (1) |
| **T-F11-04** | Prove **roster scoping** | `ios/StudyForge/StudyForgeTests/CourseDetailViewModelTests.swift` | none | Seed two courses in `InMemoryCourseStore`; assert the view model never surfaces the second course's enrolments | Existing load behaviour | Test fails if the query stops being course-scoped | `test(F11): scope the roster to one course` (1) |
| **T-F11-05** | Prove **gradebook scoping and escaping** | `ios/StudyForge/StudyForgeTests/GradebookExporterTests.swift` | none | Add a case with `O'Brien, Sara` and a case with an empty roster; assert one quoted field and a header-only file | RFC 4180 behaviour; English headers | Tests fail if escaping or the header rule regresses | `test(F11): cover comma names and an empty roster` (1) |
| **T-F11-06** | Record the **role-gate evidence** | none (evidence) | none | Demonstrate a student account: link absent **and** a direct push attempt refused; capture both | — | Screenshots + a written pass/fail line in `research/testing/` | `docs(F11): record role-gate evidence` (1) |

**Why these six are safe:** five add or tighten tests and one adds a validation clause the handover already requires. None selects an architecture, none touches `Core/Tutor`'s shape, and none requires the studio.


### 8.7.2 Blocked by the canonical Tutor surface decision (D-1 / D-2)

| ID | Objective | Existing files | Proposed new | Intended change | Preserve | Blocked by | Acceptance · tests | Commits |
|---|---|---|---|---|---|---|---|---|
| **T-F11-07** | Decide and, if chosen, build **J02 as its own screen** (or keep it inside J01) | `Features/Tutor/TutorDashboardView.swift` (or a new `TutorCourseListView.swift`) | optional `TutorCourseListView.swift` | If split: move the course list into a view driven by the **same** `TutorDashboardViewModel` (no second view model, no second store query) | The single `List` swipe behaviour and the shared view model | **D-1** | Either outcome documented; if split, J01's KPIs and J02's list cannot disagree | `feat(F11): split the course list from the dashboard` (2–3) |
| **T-F11-08** | Decide **which root** is canonical and record it | `docs/handover/F11-TUTOR.md`, `SignedInHomeView.swift` (only if the root changes) | none | Write the ruling into the handover; the code change is a **one-line** link swap if studio wins | M2's authorship of the studio; the dashboard's reachability today | **D-1 / D-2** | Ruling recorded; exactly **one** tutor root reachable | `docs(F11): rule on the canonical tutor root` + (if applied) `feat(F11): point the tutor entry at the studio` (1–2) |
| **T-F11-09** | Adopt studio components **selectively**, behind the ruling | `Features/Tutor/TutorDashboardViewModel.swift`; adoption of `TutorRejectReason`, `StudentInsights`, `StudentProgress`, `EncouragementLog` | none new (port existing historical types) | Port only the support types the chosen option needs; **de-singleton** `CourseDirectory`; move any adopted string into `L10n` | M2's authorship; the baseline behaviour of every untouched screen | **D-1, D-2, D-11** | Adopted code compiles, is injected through `AppContainer`, and carries **no** second catalogue and **no** `.shared` | `refactor(F11): adopt <type> from c68c941` (one per type) |

### 8.7.3 Blocked by security or backend contracts (D-3 / D-5)

| ID | Objective | Existing files | Proposed new | Intended change | Preserve | Blocked by | Acceptance · tests | Commits |
|---|---|---|---|---|---|---|---|---|
| **T-F11-10** | Close the **enrolment rule gap** (tutor-wide → course-scoped) | `backend/firestore.rules` (emulator tests) | emulator rules test | Narrow `enrollments` read/write to the tutor's own course, or record that tutor-wide access is accepted | Admin access; self-read | **D-3** (Saleh + rules owner) | Emulator test proves a foreign course is refused; **NOT RUN in this session** | `fix(F11): scope enrolment rules to the tutor's course` + rules test (2) |
| **T-F11-11** | Connect **publish → student visibility** | `Features/Tutor/CourseDetailViewModel.swift`; `Core/Tutor/Course.swift` | none | Decide and implement the link to `materials.visibility == 'course'` (or document that publishing is a local record only) | The draft/scheduled distinction; opt-in notify | **D-5** | A student fixture can read a published material and **cannot** read a draft | `feat(F11): publish materials for the cohort` (2–3) |
| **T-F11-12** | Add **cohort targeting** to publishing (if approved) | `Core/Tutor/Course.swift` (`PublishedMaterial`), `CourseDetailViewModel`, publish sheet | none | Add a `cohort` field (all / group / named group) with a migration-safe default of `.all`; render the frame's All / Group A / Group B | Existing published materials decode unchanged | **D-5** | Targeting round-trips; an old record reads as `.all` | `feat(F11): target a publish at a cohort` + model migration test (2–3) |

**Note on T-F11-10:** the rule as published (`allow write: if isTutor();`) is broader than the product rule. Changing it is a **security** change and needs the owner plus an emulator run — it cannot be done from a UI claim.


### 8.7.4 Requiring cross-feature coordination (D-6 / D-7 / D-8 / D-9)

| ID | Objective | Existing files | Proposed new | Intended change | Preserve | Blocked by | Acceptance · tests | Commits |
|---|---|---|---|---|---|---|---|---|
| **T-F11-13** | Ship **J07b** (reject-reason sheet) | `Features/Tutor/ReviewDetailView.swift`, `ReviewDetailViewModel.swift`; both catalogues | optional `TutorRejectReasonSheet.swift` | Present the reason as a sheet with four options + optional note; keep the model refusal as the real guard; **failure keeps the sheet open and the item pending** | `ReviewItem.decide` semantics; the inline path may be retired only after the sheet passes | **D-7** (reason wording; four fixed reasons vs free text) | Reason required; cancel leaves the item untouched; forced failure shows an error and no state change | `feat(F11): move rejection into a reason sheet` + strings + `test(F11): …` (3–4) |
| **T-F11-14** | Build **J08** and wire the roster row | `Features/Tutor/CourseDetailView.swift` (row → link); `Core/Progress` read surface | `TutorStudentProgressView.swift`, `TutorStudentProgressViewModel.swift` | Bars for topic mastery, recent activity, privacy line, "Back to roster"; link from `rosterRow`; encouragement **logs only** | Course scoping; aggregate-first copy | **D-8** + F07 read contract (M3) | A taught student opens; a non-taught one is unreachable; encouragement claims nothing it cannot do | `feat(F11): add student progress detail` + `feat(F11): link the roster row` + tests (3–4) |
| **T-F11-15** | Make **J09** honest about delivery | `Features/Tutor/AnnouncementComposeViewModel.swift`, view copy | none | Validate an individual target is enrolled; change the success copy to "saved"/"queued" unless F14 supplies a real channel; refuse a past schedule date | Title-only templates; `reachesStudents` derivation | **D-9** + F14 capability (M1) + F09 for group targets | An un-enrolled individual is refused; no "delivered" claim anywhere | `feat(F11): validate announcement audience` + `feat(F11): correct delivery wording` + tests (2–3) |
| **T-F11-16** | Decide **J10's surface** | `Core/Tutor/GradebookExporter.swift` (unchanged), `CourseDetailView` share action | optional `TutorGradebookExportView.swift` | Either keep one-tap export (document it) or build the frame's configuration surface over the **same** exporter | The tested CSV engine; the share flow | **D-10** | Chosen option demonstrated; the exporter is not duplicated | `docs(F11): rule on the export surface` + (if built) `feat(F11): add export configuration` (1–3) |

### 8.7.5 Dependency-aware sequence

```text
Wave 0 (no decisions)      T-F11-01 · T-F11-02 · T-F11-03 · T-F11-04 · T-F11-05 · T-F11-06
Wave 1 (owner ruling)      D-1/D-2  →  T-F11-08  →  T-F11-07  →  T-F11-09
Wave 2 (review UX)         D-7      →  T-F11-13
Wave 3 (progress)          D-8 + F07 contract  →  T-F11-14
Wave 4 (publish/security)  D-3 · D-5  →  T-F11-10 · T-F11-11 · T-F11-12
Wave 5 (comms/export)      D-9 (F14) · D-10  →  T-F11-15 · T-F11-16
```

**Reading the sequence:** Wave 0 can run this week and makes the existing feature **provable** without choosing an architecture. Everything after Wave 0 is gated by a decision, and **no wave may start before its gate closes** — the order is advisory, the gates are not.

**What is deliberately absent:** no task recreates `TutorReviewDrafter`, `TutorContentParser` or `CourseDirectory` from scratch; no task creates a `Features/Tutor/Services/` folder without an approved adoption; no task moves or renames a file; no task touches `project.pbxproj`; no task rewrites history or closes PR #168.


## 8.8 F11 testing and academic demonstration

**Nothing in this subsection was executed.** Every "Result" column reads **NOT RUN**, and every scenario names a real entry point so a macOS session can start from it.

### 8.8.1 Environment and fixtures

| Need | How to get it |
|---|---|
| Scheme / target | `ios/StudyForge/StudyForge.xcodeproj`, scheme **`StudyForge`**, test target **`StudyForgeTests`** |
| Tutor identity | `MockAuthService` seeded tutor **or** the DEBUG `key` switcher on A07 (`developerAccountSwitcher`) |
| Student identity (negative tests) | A seeded student session, or `-seedLibrary`-style demo containers; the gate is `session?.isTutor == true` |
| Seeded tutor data | `InMemoryCourseStore` in previews/tests; the running app uses `FileCourseStore` (empty on first install) |
| Sample course | `Course.sample` (used by every preview) |
| Restart-clean state | Delete the app container, or use `AppContainer.previewing()` |

### 8.8.2 Automated checks to run

```bash
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'platform=iOS Simulator,name=iPhone 16' build

xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'platform=iOS Simulator,name=iPhone 16' test \
  -only-testing:StudyForgeTests/TutorDashboardViewModelTests \
  -only-testing:StudyForgeTests/CourseStoreTests \
  -only-testing:StudyForgeTests/CourseEditorViewModelTests \
  -only-testing:StudyForgeTests/CourseDetailViewModelTests \
  -only-testing:StudyForgeTests/GradebookExporterTests \
  -only-testing:StudyForgeTests/AnnouncementComposeViewModelTests \
  -only-testing:StudyForgeTests/ReviewWorkflowViewModelTests \
  -only-testing:StudyForgeTests/ReviewItemTests

python3 tools/check-strings.py
bash tools/check-tokens.sh
```

Quote the output verbatim. If the emulator rule tests are added later, they run under the Firebase emulator, **not** here.

### 8.8.3 Manual scenarios — dashboard and role restrictions

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| M1 | **J01** (`SignedInHomeView:555`) | Tutor seeded with 2 courses, 5 enrolments, 3 pending reviews | Open the tutor surface | Four KPIs match the seed; badge reads "3 items …"; both courses listed | Student account: link absent **and** push refused | Screenshot ×2 (tutor, student), written pass/fail |
| M2 | **J01** | Tutor with **no** courses | Open | Empty state with create CTA, no crash, badge hidden | Badge shows "0" | Screenshot |
| M3 | **J01** | Store forced to throw | Open | `SFErrorBanner` with retry; retry re-loads | Silent empty screen | Screenshot + console note |
| M4 | **J01** | One archived course | Swipe → Unarchive | Row returns to active; KPIs unchanged | Archive deletes the course | Screenshots before/after |

### 8.8.4 Manual scenarios — courses and roster

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| M5 | **J03** | Empty store | Create "Data Structures" / "CS201" / valid dates / colour 2 / mode Code → Save | Saves once, dismisses, row appears in J01 with that colour | Double tap creates two courses | Screenshot list + store dump |
| M6 | **J03** | Existing course | Change name only → Save | Other fields unchanged; `updatedAt` moves | A field resets to default | Screenshot |
| M7 | **J03** | — | Set **end before start** → Save | **Rejected with a visible message** (after T-F11-01) | Saves an impossible term | Screenshot of message |
| M8 | **J04** (`CourseDetailView` roster) | Two courses, 3 + 2 students | Open course A | Exactly 3 rows with mastery + last-active | Course B's students appear | Screenshot |
| M9 | **J04** | Course with no students | Open | "No students enrolled" + invite | Empty table with headers only | Screenshot |
| M10 | **J04** | — | Invite "Sara Ali / 202300999" | Row added, status per mode | Duplicate created | Screenshot |


### 8.8.5 Manual scenarios — material publishing

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| M11 | **J05** publish sheet (`CourseDetailView:308`) | Course with one unpublished material | Select it, publish now, notify **on** | Material becomes live; `liveMaterialCount` increments; sheet dismisses | Material live before publish | Screenshot + materials list |
| M12 | **J05** | Same material | Choose a **future** date, publish | Record is **scheduled**, not live; student view unchanged | Presented as already published | Screenshot + `PublishedMaterial` dump |
| M13 | **J05** | No materials staged | Open sheet | `publishEmpty` copy, Publish disabled | Empty picker with an enabled button | Screenshot |
| M14 | **J05** | Store forced to throw | Publish | `SFErrorBanner`; selection retained; nothing published | Failure silently clears the selection | Screenshot |
| M15 | **J05** | Material published with notify on | Inspect what occurred | Record shows `notifiesStudents == true`; **no delivery is claimed anywhere** | Copy claims "students were notified" | Screenshot + written note |

### 8.8.6 Manual scenarios — review queue and decisions

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| M16 | **J06** (`CourseDetailView:105`) | 4 items, 2 low-confidence | Open queue | Pending count 4; rows show kind, material, confidence %; low ones badged | A low-confidence item hidden | Screenshot |
| M17 | **J06** | Same | Toggle low-confidence filter | List narrows to 2; count still reads 4 | Filter silently deletes items | Screenshot |
| M18 | **J06** | Filter hides everything | Open with filter on | Copy says the **filter** hid items, not "queue clear" | Same copy as an empty queue | Screenshot |
| M19 | **J06** | Store forced to throw | Load | `SFErrorBanner` + retry | Blank screen | Screenshot |
| M20 | **J06** | 3 pending | Bulk approve → confirm dialog | Dialog names the count; approving removes exactly those 3; J01 badge drops to 0 | Approves filtered-out items | Screenshots before/after + J01 |
| M21 | **J07** (`ReviewQueueView:90`) | Pending item | Approve | Status `.approved`; published text = draft; back → row gone | Row remains | Screenshot |
| M22 | **J07** | Pending item | Edit the draft → "Edit & approve" | Status `.edited`; `approvedText` stored; original `draft` unchanged | Draft overwritten (audit lost) | Screenshot + model dump |
| M23 | **J07** | Pending item, reason empty | Reject | **Refused** with "a reason is required"; item still pending | Rejection recorded without a reason | Screenshot |
| M24 | **J07** | Pending item, reason typed | Reject | Status `.rejected`; `reason` stored; `publishedText == nil` | Item deleted or source removed | Screenshot |
| M25 | **J07** | Store forced to throw | Approve **and** reject | Error shown; item **stays pending**; screen usable | Item disappears (the handover's explicit failure case) | Screenshot + model dump |
| M26 | **J07b** (after T-F11-13) | Pending item | Reject → sheet | Four reasons + optional note; confirm disabled until a reason is chosen; failure keeps the sheet open | Sheet drops the item on failure | Screenshot ×2 |


### 8.8.7 Manual scenarios — progress, privacy, announcements, export

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| M27 | **J08** (after T-F11-14, from a J04 row) | Tutor's own student with topic data | Open | Mastery bars for the student's topics; recent activity; privacy line | A student outside the tutor's courses is reachable | Screenshot |
| M28 | **J08** | Student with no sessions | Open | `No activity yet`, no crash | Empty chart frame | Screenshot |
| M29 | **J08** | — | "Send encouragement" | Logged only; **no delivery claim** (unless D-8 approves a channel) | Copy implies the student received a message | Screenshot + note |
| M30 | **J09** (`CourseDetailView:111`) | Course audience | Title + body → Send now | One record, sent confirmation, no duplicate on re-tap | Two records from one tap | Screenshot + store dump |
| M31 | **J09** | Individual audience, un-enrolled target (after T-F11-15) | Send | **Refused** with a visible reason | Accepted silently | Screenshot |
| M32 | **J09** | Schedule tomorrow | Send | Record has `scheduledFor`; UI says **scheduled/queued**, never "delivered" | Presented as sent and executed | Screenshot |
| M33 | **J09** | Store forced to throw | Send | Banner; draft retained | Draft cleared | Screenshot |
| M34 | **J10** (`CourseDetailView` share) | Course with 5 students incl. `O'Brien, Sara` | Export → open in Numbers/Excel | 5 rows + header; comma name in **one** field; ISO dates | Name split across columns; wrong course | CSV file + spreadsheet screenshot |
| M35 | **J10** | Empty roster | Export | Header-only CSV, no crash | 0-byte file or crash | CSV file |
| M36 | **J10** | Two courses seeded | Export course A | Only A's students | B's students appear | CSV + note |

### 8.8.8 Offline behaviour

| # | Start | Actions | Expected |
|---|---|---|---|
| M37 | Any F11 screen | Enable Airplane Mode, reload | Screens render from `FileCourseStore`; no infinite spinner; **no sync or delivery claim** |
| M38 | **J05 / J07 / J09** | Publish / decide / send while offline | Local write succeeds; nothing is claimed as delivered or synced |
| M39 | **J05 / J07** | Store write fails offline | Error shown; draft/item preserved |

### 8.8.9 Localisation, Arabic RTL, Dynamic Type, VoiceOver, appearance

| Area | Test | Expected |
|---|---|---|
| English copy | Walk J01 → J10 | Every string from `L10n`; no raw keys, no placeholder text |
| Arabic RTL | Switch the app/device to Arabic and walk all 11 screens | No clipped labels; tables and lists mirror; swipe actions swap edges; date pickers mirror; confidence and `p.1-6` meta stay legible |
| Catalogue parity | `python3 tools/check-strings.py` | 960 × 2 keys, no missing/extra — **and confirm the 103 `tutor*` keys exist in both** |
| Dynamic Type **AX5** | Settings → Larger Text → AX5, then walk all screens | KPI grid reflows without truncation; J07's decision bar remains reachable; J06 rows wrap; nothing overlaps |
| VoiceOver | Walk each screen with VoiceOver | Cards/rows are single elements; the low-confidence badge is announced; the bulk dialog announces its count; the J03 colour swatches announce selected state; decorative glyphs silent |
| Dark / Light | Toggle appearance in B08 and system setting | Tokens only, no literal colours; contrast holds; the 6-colour course bar remains distinguishable **without** relying on colour alone (check the archived-light frames as the reference) |
| Reduce Motion | Enable | Transitions shorten; sheet presentation stays usable |

### 8.8.10 Evidence to file

Per scenario: the screenshot(s) named in the table, the pass/fail line with its scenario ID, and — where the check is data-shaped — a **store or CSV dump**. File under `research/testing/` (doc 13 §M1) and reference the file names in the sprint log. **A screenshot without a scenario ID is not evidence; a scenario without a screenshot is an assertion; and any result not produced on macOS must be written NOT RUN.**


## 8.9 F11 owner decision register

**A recommendation here is advice, never approval.** Each entry names the screens and files it governs, the evidence that exists today, the options that are genuinely available, and whether implementation is blocked until Saleh rules.

### D-1 · Canonical tutor surface — dashboard or studio

| Field | Content |
|---|---|
| **Affects** | J01, J02 (`TutorDashboardView`, `TutorStudioHomeView`); the tutor entry in `SignedInHomeView`; every §8.7 task in Wave 1 |
| **Evidence** | Baseline: `TutorDashboardView` is the **only** application-reachable F11 root (`SignedInHomeView:555`), 13 files, fully wired chain through `CourseDetailView`. Historical: 41 files, studio graph internally connected, **no non-preview root**; carries a singleton (`FileCourseDirectory.shared`) and a parallel copy system |
| **Options** | **(a)** Baseline extended. **(b)** Hybrid — baseline root + selective adoption of historical support types. **(c)** Studio adopted, with a wiring change and de-duplication first |
| **Recommendation** | **(b)**, phased: it delivers the two genuinely missing screens (J07b, J08) from the only implementation that has them, without adopting a second navigation model, a singleton or a second catalogue. Rationale: the missing capability is **two screens and some logic**, not a new shell — and (b) keeps every currently reachable screen reachable |
| **Risks** | (a) leaves J08 to be written from scratch; (c) risks a demo path with two competing homes and a 41-file import whose conventions contradict doc 19; (b) can drift into "both" if adoption is not strictly scoped |
| **Dependencies** | D-2 (PR integration), D-11 (copy), D-12 (wiring if studio) |
| **Blocked?** | **Yes** — T-F11-07/08/09 cannot start |

### D-2 · Historical PR integration (PR #168)

| Field | Content |
|---|---|
| **Affects** | Every historical file; the PR itself |
| **Evidence** | PR **#168** head `c68c941` exists locally and is inspectable. **PR state, base branch and mergeability were NOT verified** (private repo; unauthenticated access returns 404 and was not retried) |
| **Options** | **(a)** Leave #168 open and unmodified as a record; adopt types by re-implementing from it under new commits. **(b)** Re-target/rebase #168 onto the current branch (a history operation). **(c)** Cherry-pick selected commits |
| **Recommendation** | **(a)**. It is the only option that preserves M2's authorship cleanly, needs no force-push, and keeps the PR as auditable evidence. (b) and (c) both rewrite or transplant history on a shared remote |
| **Risks** | (a) duplicates code if adoption is careless — mitigate by citing `c68c941` in each adopting commit; (b) violates doc 12 §3 rule 5 |
| **Dependencies** | D-1 |
| **Blocked?** | **Yes** for any adoption action; **no** for reading the objects |

### D-3 · Course ownership and authorization (enrolment rule)

| Field | Content |
|---|---|
| **Affects** | J04 roster, J08 progress, `backend/firestore.rules` `enrollments`; T-F11-10 |
| **Evidence** | Product rule: a tutor sees only their own courses. App: queries scoped by course id. Rules: `enrollments` read = admin/tutor/**any self**, write = **any tutor** — broader than the product rule. `courses` is correctly owner-scoped. **No emulator run** |
| **Options** | **(a)** Narrow the rule to the owning tutor. **(b)** Keep tutor-wide access and document it as a deliberate staff capability. **(c)** Defer until the backend lands |
| **Recommendation** | **(a)**, with an emulator test. Rationale: student progress is personal data; "any tutor" is a wider grant than the product describes, and the fix is small and testable |
| **Risks** | A narrowing can break a legitimate cross-cohort tutor feature that does not exist yet; a wrong rule blocks a demo — hence the test |
| **Dependencies** | Rules owner; F07's progress collection |
| **Blocked?** | **Yes** for T-F11-10; roster UI work can proceed |


### D-4 · Course-code uniqueness and validation policy

| Field | Content |
|---|---|
| **Affects** | J03 (`CourseEditorViewModel`), `courses` data |
| **Evidence** | Name and code are required and trimmed; **no uniqueness check** exists; no term-order check (T-F11-01 fixes that independently) |
| **Options** | **(a)** Unique per tutor. **(b)** Globally unique. **(c)** Not enforced; duplicates allowed |
| **Recommendation** | **(a)**, enforced in the store with a case-insensitive comparison, because a code is the tutor's own label and two tutors in different institutions may legitimately share "CS201" |
| **Risks** | Uniqueness needs a read-before-write that can race; global uniqueness would block legitimate reuse |
| **Dependencies** | None technical; a product decision |
| **Blocked?** | Only the uniqueness part; T-F11-01 is **not** blocked |

### D-5 · Material publication contract with F02 (cohort + visibility)

| Field | Content |
|---|---|
| **Affects** | J05 (`CourseDetailViewModel`, publish sheet), `PublishedMaterial`, `materials` rules, T-F11-11 and T-F11-12 |
| **Evidence** | `PublishedMaterial` records `publishedAt` + `notifiesStudents`; **no cohort field**. The flow does **not** write `materials.visibility`, although student read access is gated on `visibility == 'course'`. No producer of `visibility` was found in the inspected paths |
| **Options** | **(a)** Add cohort to `PublishedMaterial` and have publish set `visibility` on the material. **(b)** Cohort only. **(c)** Neither — document publish as a local record |
| **Recommendation** | **(a)** as the target contract, agreed with F02's owner before any code: publishing is meaningless unless a student can then read it, and the two mechanisms must be one action |
| **Risks** | Touching F02's documents from F11 crosses an ownership line — it needs M4's agreement, not just Saleh's; a partial implementation (cohort stored, visibility not set) is worse than neither |
| **Dependencies** | F02 owner (M4); D-3 |
| **Blocked?** | **Yes** — T-F11-11/12 |

### D-6 · AI review contract with F03/F05, source grounding and confidence

| Field | Content |
|---|---|
| **Affects** | J06 (chips vs toggle, bulk warning), J07 (source panel), `ReviewItem`, the queue's producer |
| **Evidence** | Queue is **seeded locally** — no F03/F05 output feeds it; `sourceSnippet` is displayed but its provenance is unverified; `confidence` is fixture data; `isLowConfidence` threshold 0.7 is documented; the frame shows three chips, the app a toggle |
| **Options** | **(a)** Live queue from F03/F05 artefacts with a real confidence value. **(b)** Static/demo queue, clearly labelled. **(c)** Adopt the historical `TutorReviewDrafter`/`TutorContentParser` to generate items locally |
| **Recommendation** | **(b) now, (a) as the contract.** Demo evidence does not require a live pipeline, but nothing may claim the queue is fed by F03/F05 until it is. Chips: adopt only if they add filter semantics beyond the toggle |
| **Risks** | (a) couples F11's demo to two other features' readiness; (c) imports an AI path with its own ownership questions |
| **Dependencies** | F03/F05 owners (M2); ai router quota (docs/04) |
| **Blocked?** | Chips/bulk-warning: **no** (T-F11-02 proceeds). Live queue: **yes** |

### D-7 · Rejection reason semantics and the J07b sheet

| Field | Content |
|---|---|
| **Affects** | J07, J07b (`ReviewDetailView`, `ReviewDetailViewModel`, `ReviewItem`), `L10n` |
| **Evidence** | Model enforces a reason (throws); UI collects it **inline**; the frame's four reasons + optional note exist only as design; historical `TutorRejectReason` (33 lines) encodes them |
| **Options** | **(a)** Four fixed reasons + optional note in a sheet. **(b)** Free text only (today). **(c)** Fixed reasons + free text "Other" |
| **Recommendation** | **(c)** — it matches the frame's four options including "Other", keeps the audit record structured, and reuses `TutorRejectReason` rather than inventing strings |
| **Risks** | Fixed reasons can be too coarse; a note-only rejection loses structure. **(c)** mitigates both |
| **Dependencies** | D-1 (adoption), D-11 (strings) |
| **Blocked?** | **Yes** for T-F11-13 |


### D-8 · J08 student progress and encouragement delivery

| Field | Content |
|---|---|
| **Affects** | J08 (absent), J04's roster row, `Core/Progress` read surface, historical `TutorStudentInsights` / `TutorStudentProgress` / `TutorEncouragementLog` |
| **Evidence** | **No J08 screen exists and no roster link exists.** `Enrollment` carries mastery/last-active/at-risk; F07 owns real topic mastery; the historical studio has the only implementation of the screen and of an encouragement log. **No delivery channel exists** for encouragement |
| **Options** | **(a)** Build J08 on an F07 read contract; encouragement logs only. **(b)** Build J08 with fabricated demo progress; encouragement logs only. **(c)** Defer J08 and document it as unimplemented |
| **Recommendation** | **(a)**, with **(b)** only as an explicitly labelled demo fixture — and in both cases the encouragement action must say "logged", never "sent". Rationale: a tutor progress screen that invents numbers is the worst outcome for a marked demo |
| **Risks** | (a) depends on M3's progress contract; (c) leaves a P1 screen unbuilt; any option risks implying delivery |
| **Dependencies** | F07 owner (M3); D-1 (if the historical view is adopted) |
| **Blocked?** | **Yes** for T-F11-14 |

### D-9 · J09 announcement delivery and scheduling

| Field | Content |
|---|---|
| **Affects** | J09 (`AnnouncementComposeViewModel`, `Announcement`), F14 (delivery), F09 (group audience) |
| **Evidence** | `sendNow()` stores `sentAt`; `schedule()` stores `scheduledFor`; **no FCM, no inbox insert, no scheduler, no server write**. `visibility` is derived from audience and is the security-relevant part. Individual targets are **not** validated against enrolment |
| **Options** | **(a)** Record-only, with copy that says "saved"/"queued". **(b)** Integrate F14's local notification path for the author's device only. **(c)** Real push via FCM (out of scope for this phase) |
| **Recommendation** | **(a) now**, **(b)** if F14 can prove a channel, **(c)** never claimed without a backend. Rationale: the only defensible claim today is that a record was written |
| **Risks** | (b) can look like delivery while only notifying the tutor's own device; (c) needs Blaze/FCM and a device-token model that does not exist |
| **Dependencies** | F14 owner (M1); F09 for group targets |
| **Blocked?** | **Yes** for T-F11-15's wording decision; audience validation can proceed with it |

### D-10 · J10 export scope, privacy and surface

| Field | Content |
|---|---|
| **Affects** | J10 (`GradebookExporter`, `CourseDetailView` share action) |
| **Evidence** | CSV engine real and tested (RFC 4180, ISO dates, header row, English headers by design); **no configuration screen**; the frame's footer says *"Design-only in this prototype"*, which describes the **drawn surface**, not the capability; export carries names + mastery |
| **Options** | **(a)** Keep one-tap export; document the difference. **(b)** Build the frame's configuration surface over the same exporter. **(c)** Add PDF |
| **Recommendation** | **(a)** for the demo, **(b)** if time allows — the exporter is already the hard part. PDF is out of scope: it is not in the frame |
| **Risks** | (b) adds UI over a capability that already works; (c) invents a format nobody asked for |
| **Dependencies** | D-3 (scope enforcement) |
| **Blocked?** | Only (b); **(a)** needs no decision beyond being recorded |

### D-11 · Arabic localisation — `L10n` or `TutorStudio.strings`

| Field | Content |
|---|---|
| **Affects** | Any adopted studio string; `Resources/{en,ar}.lproj`; historical `Features/Tutor/{en,ar}.lproj/TutorStudio.strings` (194 keys each) |
| **Evidence** | Baseline: **103 `tutor*` keys** in `L10n`'s two catalogues, parity-checked by `tools/check-strings.py`. Historical: a **second** catalogue inside the feature folder, **not** covered by that tool |
| **Options** | **(a)** Fold adopted strings into `L10n`; retire `TutorStudio.strings`. **(b)** Keep both systems. **(c)** Keep `TutorStudio.strings` only for adopted screens |
| **Recommendation** | **(a)**. Doc 19 §6 allows one catalogue system, and a second system is invisible to the parity check — an audit hole, not a preference |
| **Risks** | Folding 194 keys is mechanical but touches both catalogues; a missed key shows as a raw identifier |
| **Dependencies** | D-1 |
| **Blocked?** | **Yes** for any adoption that carries strings |


### D-12 · Tutor Studio root navigation (wiring)

| Field | Content |
|---|---|
| **Affects** | `SignedInHomeView:555` (the only entry), `TutorStudioHomeView` (no non-preview caller), T-F11-08 |
| **Evidence** | `TutorStudioHomeView` is instantiated only by its own `#Preview` at `:237`; `TutorCourseHubView` only from `TutorStudioHomeView:178` and its preview `:394`; `StudentCoursesView` only from its preview `:133`. **No application call site exists at `c68c941`** |
| **Options** | **(a)** Keep the dashboard root and never wire the studio. **(b)** Replace the dashboard link with the studio root (one-line change). **(c)** Ship both behind a DEBUG toggle for comparison |
| **Recommendation** | **(a)** unless D-1 selects the studio; then **(b)**, in its own commit, after the de-duplication work — never as part of a feature commit |
| **Risks** | (b) without de-duplication leaves two copy systems and a singleton live; (c) doubles the demo surface |
| **Dependencies** | D-1, D-2, D-11 |
| **Blocked?** | **Yes** |

### D-13 · Archived-light approval for F11

| Field | Content |
|---|---|
| **Affects** | All 11 light frames (22 exports) |
| **Evidence** | Figma titles page `1:4` *"3 · Light screens (archived, out of scope)"*; the handover records the light frames as **reference-only**; product direction elsewhere (F01 D5) keeps light in scope. **No light frame was re-inspected here** |
| **Options** | **(a)** Light is reference-only; dark is the sign-off surface. **(b)** Light is a second sign-off surface for all 11. **(c)** Light for a named subset |
| **Recommendation** | **(c)**, mirroring whatever F01's D5 rules: one policy for the project, not two. Rationale: two features answering the same question differently is an audit finding |
| **Risks** | (a) may contradict the in-app appearance picker (Rule A), which lets a user pick Light — a light surface nobody signed off is a real risk |
| **Dependencies** | F01 D5 (same decision, project-wide) |
| **Blocked?** | **Yes** for light sign-off; dark verification proceeds |

### 8.9.1 Register summary

| ID | Ruling needed | Blocks |
|---|---|---|
| D-1 | Canonical tutor surface | T-F11-07/08/09, any adoption |
| D-2 | PR #168 integration method | Adoption actions |
| D-3 | Enrolment authorization | T-F11-10 |
| D-4 | Course-code uniqueness | Uniqueness only |
| D-5 | Publish ↔ F02 visibility/cohort | T-F11-11/12 |
| D-6 | Live queue, source grounding, chips | Live-queue work |
| D-7 | Rejection reason model | T-F11-13 |
| D-8 | J08 data source + encouragement | T-F11-14 |
| D-9 | Delivery truthfulness | T-F11-15 |
| D-10 | Export surface | Export configuration |
| D-11 | One copy system | Any string adoption |
| D-12 | Studio root wiring | Any studio entry |
| D-13 | Light sign-off | Light evidence |

**Six of the sixteen tasks (§8.7.1) need none of these.** Everything else waits.


## 8.10 F11 completion and limitations

### 8.10.1 Verified existing functionality (source inspection at `234a398`)

| Capability | Evidence | Confidence |
|---|---|---|
| Tutor dashboard with 4 KPIs, review badge, course rows, archive swipe | `TutorDashboardView` + VM + `CohortSnapshot` | High — code read end to end |
| Course create/edit with validation message, colour, enrolment mode | `CourseEditorView` + VM | High — **term ordering absent** |
| Course detail hub: materials, roster, invite, publish sheet, share-gradebook | `CourseDetailView` (485) + VM | High |
| Review queue: pending filter, low-confidence toggle, count-naming bulk confirm | `ReviewQueueView` + VM | High |
| Review decisions: approve / edit-and-approve / reject with mandatory reason, enforced in the model | `ReviewDetailView` + VM + `ReviewItem.decide` | High |
| Announcement composer: audience, templates (title only), send/schedule **records** | `AnnouncementComposeView` + VM + `Announcement` | High — **no delivery** |
| Gradebook CSV: RFC 4180, ISO dates, header-only empty case, English headers | `GradebookExporter` + tests | High |
| Role gate | `SignedInHomeView:104`, `:555`; rules `isTutor()` | **Medium** — UI proven, server unproven |

### 8.10.2 Historical reuse candidates (evaluated, none adopted)

`TutorRejectReason` (J07b reasons) · `TutorStudentDetailView`/VM + `TutorStudentInsights` + `TutorStudentProgress` (**the only J08 implementation**) · `TutorEncouragementLog` (logging-only encouragement) · `TutorPublishView`/VM (**cohort targets + scheduling + drafting**) · `TutorGradebook` (aggregation beyond CSV) · `CourseDirectory` (roster/search joins — **contains a singleton**) · `TutorReviewDrafter` + `TutorContentParser` (draft generation) · `TutorStudioComponents` (UI parts) · 9 historical test suites.

### 8.10.3 Required integrations

| Integration | With | Status |
|---|---|---|
| Publish → material visibility | **F02** (`materials.visibility`) | **Not connected** |
| Review queue producer | **F03 / F05** artefacts + confidence | **Not connected** (queue is seeded) |
| Topic mastery for J08 | **F07** progress read | **Not connected** (J08 absent) |
| Announcement delivery | **F14** channel | **Does not exist** |
| Group audience for J09 | **F09** group membership | **Not connected** |
| Role claims | **F01** session | Connected (read-only) |

### 8.10.4 Missing or unverified functionality

**Missing:** J08 screen and its roster link · J07b sheet · cohort targeting on publish · publish→visibility link · course-code uniqueness · term ordering · audience enrolment validation · export configuration surface · any delivery, scheduler, sync or realtime behaviour · a Firestore-backed `CourseStore`.

**Unverified (exists, unproven):** server-side course/enrolment authorization · confidence provenance and source grounding · bulk-approve low-confidence warning specificity · failure-path preservation of a review item (correct by construction, untested) · every screen's runtime behaviour on device.

### 8.10.5 Task position

- **Immediately actionable (6):** T-F11-01 date ordering · T-F11-02 bulk warning · T-F11-03 failure-path test · T-F11-04 roster scoping test · T-F11-05 CSV edge cases · T-F11-06 role-gate evidence.
- **Decision-blocked (10):** T-F11-07/08/09 (canonical surface) · T-F11-10 (rules) · T-F11-11/12 (publish contract) · T-F11-13 (J07b) · T-F11-14 (J08) · T-F11-15 (J09 wording/audience) · T-F11-16 (J10 surface).

### 8.10.6 Cross-feature dependencies and runtime requirements

**Dependencies:** F01 (role/claims) · F02 (materials + visibility) · F03/F05 (review content) · F07 (progress) · F09 (groups) · F13 (plan limits, not used directly) · F14 (delivery).

**Runtime verification (all NOT RUN):** build · 8 Tutor suites · `check-strings.py` · `check-tokens.sh` · 39 manual scenarios (M1–M39) · emulator rules tests for `courses`/`enrollments`/`materials` · Arabic RTL · AX5 + VoiceOver · Dark + Light · Reduce Motion · screenshots filed in `research/testing/`.

---

**Phase 3 status: Section 8 complete — 10 subsections, 11 screen specifications (all 20 fields), 22 of 22 design references mapped, 22 baseline source files + 8 baseline test files + 41 historical files + 9 historical test files inventoried, 16 tasks in 4 classes, 13 owner decisions open, 0 runtime claims.**


---

# Phase 4 · Section 9 — F14 Notifications and Settings

> **What this section is.** The implementation handover for **F14**, built from `docs/handover/F14-NOTIFICATIONS-SETTINGS.md`, the M14 boundary recorded in F01 (§7.3.15 of this report), and the source read at `234a398`. No Figma call, no export, no branch switch.
> **Runtime status.** **NOT RUN.** No build, device, permission, accessibility or localisation evidence exists for any F14 screen.
> **B10–B13 are documented, not authorized.** Their ownership tag is unassigned in docs/03; this section specifies them **completely** and grants **no** implementation scope (§9.10 F14-D1).

## 9.1 Official feature requirements

### 9.1.1 The requirement, verbatim from doc 02

| Field | Value |
|---|---|
| **Feature** | F14 — Notifications & Reminders |
| **User role** | **All** |
| **Main task** | *"Bring the user back at exactly the right moment"* |
| **Documented flow** | *"Server event or local schedule → relevance / quiet-hours filter → FCM push or local notification → tap → deep link → inbox → preferences"* |
| **Sub-tasks (doc 02 §6)** | 1 Server event or local schedule fires · 2 Relevance + quiet-hours filter · 3 FCM push or local notification delivered · 4 Tap deep-links to the exact screen · 5 Inbox lists history · 6 Preferences respected |
| **Documented edge cases** | Permission denied (in-app explanation + settings deep link) · duplicate notifications (dedupe key) · quiet hours · device offline (deliver on reconnect) |
| **Data touched** | `notifications/{id}`, `deviceTokens/{id}`, `notificationPrefs/{uid}` |
| **Developer / tester** | **M1 Saleh** / **M3 Tasbeeh** (doc 02 §2.3 group M-A) |
| **Screens** | **9** — B08, B09, B10, B11, B12, B13, M01, M02, M06 (+ the **F01-owned** M14 seam, not counted here) |

### 9.1.2 The twelve required behaviours, and where each stands

| # | Behaviour | Requirement | Status at `234a398` |
|---|---|---|---|
| 1 | **Notification inbox** | A grouped history of what the app raised, read/unread | **Implemented** — `NotificationsInboxView/VM`, day sections, unread dots, swipe actions |
| 2 | **Notification preferences** | Per-type toggles + quiet hours, persisted per device | **Implemented** — `NotificationPreferences`, `FileNotificationStore` |
| 3 | **Permission handling** | Primer → system prompt → denied is recoverable, never a dead end | **Partial** — primer and prompt implemented; **no denial recovery UI**, only a message |
| 4 | **Reminder scheduling** | Reminders derived from the plan and delivered | **Partial** — planner + one-shot delivery exist; **no scheduled (future) delivery** |
| 5 | **Settings navigation** | B08 hub reaching every settings surface | **Partial** — 5 of 7 designed rows; Accessibility/Language/AI&Data rows absent by decision |
| 6 | **Appearance preferences** | Dark / Light / System, app-wide | **Implemented** — `AppAppearance` + `@AppStorage` + `RootView` `.preferredColorScheme` |
| 7 | **Accessibility settings** | App-controlled preferences, live preview | **Not implemented** — B10 has no screen and no app-side preference model |
| 8 | **Language & region** | No fake switch; locale-driven region/currency/week start | **Not implemented** — no in-app switch; locale formatting exists via `L10n`/`Date` APIs |
| 9 | **AI & data privacy** | Real usage counters, export, deletion | **Not implemented** — no B12 screen; usage/deletion capabilities not evidenced |
| 10 | **Account settings** | Email, password change, 2FA, plan, delete account, sign out | **Partial** — sign-out exists (immediate); **no deletion path in any service** |
| 11 | **Offline indicator** | Banner only when offline, no invented counts | **Implemented** — `OfflineMonitor` (`NWPathMonitor`) + `SFOfflineBanner`, message-only, **no count** |
| 12 | **Sign-out presentation boundary** | Confirmation before ending a session | **Missing** — `SettingsView.signOut()` fires immediately; **F01 owns the fix (T-F01-01)** |


### 9.1.3 Scope boundaries — F14 versus its neighbours

| In F14 | Boundary |
|---|---|
| B08 Settings hub (host), B09 notification preferences, M01 inbox, M02 permission primer, M06 offline banner | **M14 is F01's**: F14 hosts the Settings row and the confirmation *presentation*; F01 owns session termination (§9.4) |
| Notification preferences, inbox records, local delivery seam, planner | **F06** produces the sessions the planner reads · **F05** produces quiz due-dates · **F09** produces group activity · **F13** owns the subscription row's flow · **F17/F04** own flashcard due counts |
| Appearance preference (Rule A) | **DesignSystem** owns `AppAppearance`; F14 only renders the picker |
| B10–B13 | **Unassigned feature tag in docs/03** — documented here as candidate screens, **not** authorized (§9.10 F14-D1) |
| M03/M04 (`130_Push_StudyReminder`, `131_Push_QuizDue`) | **Not located** in the inspected scope — recorded, **not** asserted absent, **not** specified (§9.3.10) |

### 9.1.4 Feature-level acceptance

**Pass (F14 §6, unchanged):** B08 reached from `SignedInHomeView` → B09 toggles persist across relaunch → permission is resolved before any local notification → M01 groups by day with relative times → M06 appears **only** when offline.

**Fail (any one is a feature-level failure):** a denied permission leaves the student with no explanation or no route to iOS Settings · a toggle changes nothing at delivery time · sign-out happens on one tap · an offline banner invents a pending-change count · the app claims push delivery, scheduled execution or sync it cannot prove · a B10–B13 screen ships before ownership is confirmed.

### 9.1.5 Official versus observed versus existing versus proposed versus unresolved

| Category | Statement |
|---|---|
| **Official requirement** | The six-step flow and six behaviours in doc 02 (§9.1.1); the rules in F14 §6; the acceptance above |
| **Observed design (Figma, from the published layer inspection — not re-inspected here)** | The 9 dark frames' labels and controls, quoted per screen in §9.3. **Design fixture values** (e.g. `15 of 40 generations`, `3 changes will sync`, `124 Students`) are **not** production data |
| **Existing capability (source, `234a398`)** | 7 `Features/Notifications` files + 8 `Core/Notifications` files + `AppAppearance`; inbox, preferences, primer, planner, one-shot delivery, banner all implemented — §9.2 |
| **Proposed implementation** | Every "required change" in §9.3, every task in §9.8. **None authorized** |
| **Unresolved ownership** | B10–B13 (F14-D1); the M14 split (F01/F14); delivery (F14-D7) |
| **Unverified runtime** | Everything at runtime: permission outcome, notification appearance, persistence across relaunch, RTL, AX5 |

## 9.2 Complete source-file inventory

**Classification marks** (same vocabulary as §8.2, plus **EX** = existing, requires modification):

| Mark | Meaning |
|---|---|
| **RU** | Existing — reuse unchanged |
| **RM** | Existing — requires modification |
| **RI** | Existing — requires integration |
| **SD** | Shared dependency |
| **PN** | Proposed new file — **not created** |
| **RV** | Runtime verification required |
| **NA** | Not evidenced in scope — not an absence claim |


### 9.2.1 `Features/Notifications` — 7 files, 707 lines

| File · symbol | Responsibility | Current implementation | Reachable | Class | Required action | Dependencies · tests |
|---|---|---|---|---|---|---|
| `Features/Notifications/SettingsView.swift` · `SettingsView` (121) | **B08** host | **Implemented.** `List` with: appearance `Picker` (`@AppStorage(AppAppearance.storageKey)`, footer), **Account** section → `ProfileView`, **Notifications** section → `NotificationPreferencesView(store:authorizer:scheduler:)`, **Subscription** section → `ManageSubscriptionView` (F13), destructive **Sign out** button calling `signOut()` **immediately** (:107–113) with an inline `ProgressView` | **Yes** — `SignedInHomeView:92` (property at `:502`) | **RM** | **M14 confirmation is F01's task, not F14's** (§9.4). B08's missing rows (Accessibility, Language, AI & Data) stay absent until F14-D1 | `AppContainer`, `ProfileView`, `ManageSubscriptionView`, `AppAppearance` · no dedicated test |
| `Features/Notifications/NotificationPreferencesView.swift` · `NotificationPreferencesView` (193) | **B09** preferences | **Implemented.** Per-type `Toggle`s over `muteableKinds`; quiet-hours toggle + caption + two hour `Menu` pickers (shown only when enabled); **"send a test reminder"** row with idle/sent/denied outcomes; "Enable notifications" → primer sheet (`:69`); Save | **Yes** — `SettingsView:66` | **RU / RI** | Rows for **`Tutor announcements`, `Moderation outcomes`, `Product news`** (frame) have **no preference model**; add only with F14-D2 | `NotificationPreferencesViewModel`, `NotificationPermissionView` · `NotificationStoreTests` |
| `Features/Notifications/NotificationPreferencesViewModel.swift` · `NotificationPreferencesViewModel` (174) | B09 state, validation, test reminder | **Implemented.** Working copy (`studyReminders`, `quizDue`, `groupActivity`, quiet hours + start/end) written on **Save**; `load()`, `save()`, `didSave`; `sendTestReminder()` resolves permission first (prompt if undetermined) then `scheduler.deliver(StudyNotification)`; `TestReminderOutcome.{idle,sent,denied}` | **Yes** | **RU** | None — the permission-first sequence is the model to keep | `NotificationStore`, `NotificationAuthorizer`, `NotificationScheduler` · `NotificationViewModelTests` (3 `@Test` cases) |
| `Features/Notifications/NotificationsInboxView.swift` · `NotificationsInboxView` (166) | **M01** inbox | **Implemented.** Loading / error / empty / list branches; day `Section`s; rows (kind symbol, title, unread dot hidden from VoiceOver, body, time, read rows dimmed); swipe → delete + mark read; toolbar **Mark all read** when unread exist | **Yes** — `SignedInHomeView:87` (property `:470`) | **RU / RV** | None for M01's structure; **row tap does not deep-link** (frame/flow step 4) — integration, see F14-D9 | `NotificationsInboxViewModel`, `StudyPlanStore` · `NotificationViewModelTests` |
| `Features/Notifications/NotificationsInboxViewModel.swift` · `NotificationsInboxViewModel`, `NotificationSection` (156) | M01 grouping and plan sync | **Implemented.** `LoadState<[StudyNotification]>`; `sections` (Today / Yesterday / Earlier, empties filtered); `unreadCount`; `load()` **syncs plan reminders first** (idempotent, stable ids), then reads; `markRead`, `markAllRead`, `delete`, private `reload()` that does **not** re-sync | **Yes** | **RU** | None — the sync-on-load idempotence is the reason duplicates cannot occur | `NotificationStore`, `StudyPlanStore`, `NotificationReminderPlanner` · `NotificationStoreTests` (reminder cases) |
| `Features/Notifications/NotificationPermissionView.swift` · `NotificationPermissionView` (91) | **M02** primer | **Implemented.** Bell glyph (hidden), title, body, status message (granted green / denied error colour), **Enable** (hidden once resolved), **Not now** (dismiss), presented as a sheet in its own `NavigationStack` | **Yes** — sheet from `NotificationPreferencesView:69` | **RU / RM** | **Denial recovery is a message, not a route**: no iOS-Settings deep link — the one explicit failure case in F14 §6 | `NotificationPermissionViewModel` · `NotificationViewModelTests` |
| `Features/Notifications/NotificationPermissionViewModel.swift` · `NotificationPermissionViewModel` (78) | M02 state machine | **Implemented.** `status: NotificationAuthorization`, `isResolved`, `statusMessage`, `isDenied`, `isRequesting`; `load()` reads standing status; `enable()` guarded so the prompt cannot be requested twice | **Yes** | **RU** | None | `NotificationAuthorizer` · `NotificationViewModelTests` |


### 9.2.2 `Core/Notifications` — 8 files, 700 lines

| File · symbol | Responsibility | Current implementation | Reachable | Class | Required action | Dependencies · tests |
|---|---|---|---|---|---|---|
| `Core/Notifications/NotificationStore.swift` · `NotificationStore` (protocol), `NotificationError` (59) | Inbox + preferences seam | **Implemented.** `all()`, `add(_:)` (**replaces by id**), `markRead(id:)`, `markAllRead()`, `delete(id:)`, `preferences()`, `savePreferences(_:)`; `NotificationError.storageFailed` → `AppError` | **Yes** — `AppContainer.notifications` | **RU** | None | `AppError` · `NotificationStoreTests` |
| `Core/Notifications/FileNotificationStore.swift` · `FileNotificationStore` (141) | On-device persistence | **Implemented.** `actor`; **two JSON files** in Application Support (`notifications.json`, `notification-prefs.json`) so a crash mid-inbox-write cannot lose preferences; atomic writes; per-launch caches; injectable directory for tests | **Yes** — `AppContainer:553` | **RU / RV** | None — this is the evidence that preferences **do** persist; it is **not** evidence of any sync | `NotificationStore` · `NotificationStoreTests` |
| `Core/Notifications/InMemoryNotificationStore.swift` · `InMemoryNotificationStore` (82) | Test/preview double | **Implemented.** Real conformance + `forceFailure(_:)` for failure paths | **Yes** (previews, tests, and the **default** in `AppContainer:296`) | **RU** | None | `NotificationStore` · used by 22 `@Test` cases |
| `Core/Notifications/NotificationPreferences.swift` · `NotificationPreferences` (77) | The preference value | **Implemented.** Three booleans + quiet hours (two hours, 0–23); `static default` = study kinds **on**, quiet hours **off**; `allows(_ kind:)`; **wrap-aware** `isQuiet(hour:)` (start > end crosses midnight; equal hours = empty window) | **Yes** | **RU** | None — this is the model any B09 change must extend, not replace | `NotificationKind` · `NotificationStoreTests` (quiet-hours wrap test) |
| `Core/Notifications/StudyNotification.swift` · `StudyNotification`, `NotificationKind`, `NotificationTarget` (108) | Inbox record | **Implemented.** `id`, `kind`, `title`, `body`, `target: NotificationTarget?` (flashcards/quiz/plan/group/progress), `isRead`, `createdAt`; `NotificationKind` (studyReminder/quizDue/groupActivity/achievement/system) with symbol + localised title + `isMuteable` (**only the first three**) | **Yes** | **RU** | `target` exists but **no row taps it** — integration, F14-D9 | `L10n` · `NotificationStoreTests` (round-trip, muteable kinds) |
| `Core/Notifications/NotificationAuthorizer.swift` · `NotificationAuthorizer` (protocol), `NotificationAuthorization`, `SystemNotificationAuthorizer`, `InMemoryNotificationAuthorizer` (100) | System permission seam | **Implemented.** `.notDetermined/.granted/.denied` with `allowsDelivery`; `currentStatus()`, `requestAuthorization()`; `UNAuthorizationStatus` mapped inside the adapter (**`.provisional` and `.ephemeral` map to `.granted`**); options requested: `.alert, .sound, .badge` | **Yes** — `AppContainer:554` (system), `:297` (in-memory default) | **RU / RI** | **No `openSettings` route exists** — required for denied recovery (F14-D6) | `UserNotifications` · `NotificationViewModelTests` (prompt-when-undecided, denied) |
| `Core/Notifications/NotificationScheduler.swift` · `NotificationScheduler` (protocol), `SystemNotificationScheduler`, `InMemoryNotificationScheduler` (78) | Delivery seam | **Implemented.** `deliver(_ notification:)` posts a `UNNotificationRequest` with **`trigger: nil`** (immediate); identifier = the notification id; failures swallowed. `InMemoryNotificationScheduler` records deliveries for tests | **Yes** — `AppContainer:575` | **RU / RM / RV** | **No future-dated trigger** — i.e. no scheduled delivery; required for reminders (F14-D8) | `StudyNotification`, `UserNotifications` · `NotificationViewModelTests` |
| `Core/Notifications/NotificationReminderPlanner.swift` · `NotificationReminderPlanner` (73) | Plan → reminders | **Implemented.** Pure; `limit = 10`; requires `preferences.studyReminders`; filters **pending, future** sessions, sorts by time, caps, drops sessions inside quiet hours, maps to `StudyNotification` with **stable id `reminder-<sessionId>`**, `target: .plan`, `createdAt` = session time; body copy fixed at creation language | **Yes** — via `NotificationsInboxViewModel.syncPlanReminders()` | **RU** | None — but note: copy is frozen at creation, so a language change does not re-render old reminders (F14-D4) | `StudyPlan`, `NotificationPreferences`, `L10n` · `NotificationStoreTests` (5 planner `@Test` cases) |


### 9.2.3 Shared surfaces, settings-adjacent code and tests

| File · symbol | Responsibility | Reachable | Class | Note |
|---|---|---|---|---|
| `DesignSystem/Appearance.swift` · `AppAppearance` (89) | Dark / Light / System, persisted | **Yes** | **SD** | `storageKey = "studyforge.appearance"`; `default = .dark`; `colorScheme` maps `.system → nil`; read by **both** `RootView` and `SettingsView` so they cannot disagree |
| `App/RootView.swift` · `RootView` (292) | Applies appearance; hosts the offline banner above **every** branch | **Yes** | **SD** | `.preferredColorScheme(appearance.colorScheme)`; `@State offline = OfflineMonitor()`; `if offline.isOffline { SFOfflineBanner(message: L10n.notificationOfflineBanner) }` at `:94–97` |
| `DesignSystem/Components/SFOfflineBanner.swift` · `SFOfflineBanner`, `OfflineMonitor` (98) | Offline indicator + connectivity | **Yes** | **SD** | `NWPathMonitor`; `path.status != .satisfied` → `isOffline`; **message-only** — it renders **no count** and promises **no sync**; one combined accessibility element |
| `App/AppContainer.swift` · `AppContainer` (677) | Composition | **Yes** | **SD** | `notifications: any NotificationStore` (:163), `notificationAuthorizer` (:167), `notificationScheduler` (:171); in-memory defaults (:296–298); **system** implementations in the running container (:553–575) |
| `Features/Home/SignedInHomeView.swift` · `SignedInHomeView` (684) | Entry points | **Yes** | **SD** | `notificationsLink` used at `:87` (defined `:470`) → `NotificationsInboxView(store:plans:)`; `settingsLink` at `:92` (defined `:502`) → `SettingsView` |
| `Core/Localisation/L10n.swift` · `L10n` | All F14 copy | **Yes** | **SD** | **32 `notification*` keys** + `appearance.*` (`appearanceTitle/Dark/Light/System/Footer`) + `session.*` (sign out) |
| `Core/Profile/*` · `ProfileView` (F01/B06) | The Account row's destination | **Yes** | **SD** | Settings' Account row opens the profile, **not** B13 |
| `Core/State/AppError.swift` · `AppError` | Error copy | **Yes** | **SD** | Includes `.offline`, whose copy is the banner's honest statement |
| `StudyPlanStore` (F06) | Plan data for the planner | **Yes** | **SD** | `container.studyPlans` injected into the inbox |
| `NotificationStoreTests.swift` (17 `@Test`) | Store, preferences, planner, round-trip | — | — | Swift Testing macros, not XCTest |
| `NotificationViewModelTests.swift` (22 `@Test`) | Inbox state, preference save, primer, **test reminder** (delivers / prompts / denied) | — | — | Covers the three permission outcomes at view-model level |

### 9.2.4 Not evidenced in scope (deliberately **not** called missing)

| Capability | Evidence position |
|---|---|
| B10 Accessibility screen and any app-side accessibility preference model | No file, no key, no `@AppStorage` — **NA** |
| B11 Language & region screen and any in-app language switch | No file; `L10n` provides copy only, no runtime locale override — **NA** (F14-D5) |
| B12 AI & data screen, usage counters, export, deletion | No file; `Core/AI` routing exists but no usage surface was inspected — **NA** (F14-D10) |
| B13 Account screen; password change; 2FA; **account deletion** | No screen; **`AuthService` has no deletion method** and `ProfileService` has none (grep: no match) — **NA**, and deletion is **not** implementable without a service (F14-D11) |
| Remote push (FCM), device tokens, server scheduling | Nothing in `Core/Notifications`; no `Messaging` usage found in the inspected files — **NA**, never claimable |
| A synchronization queue or pending-change counter | No queue type, no counter; `OfflineMonitor` observes the path only — **NA** (F14-D13) |
| M03/M04 (`130_Push_StudyReminder`, `131_Push_QuizDue`) | **Not located** in the inspected scope; not asserted absent (§9.3.10) |

### 9.2.5 Proposed files — none created

| Proposed | Why it is not required today | Status |
|---|---|---|
| A B09 row for tutor/moderation/product notifications | No preference model exists for those kinds; adding rows without a model is a UI lie | **blocked (F14-D2)** |
| `Features/Notifications/Services/` | Authorizer, scheduler, store **are** the feature's services and already live in `Core/Notifications` as shared seams | **not created** |
| A second notification store or preference source | `NotificationStore` covers both; a second would be a competing source of truth | **forbidden** |
| A logout service or independent session state | M14 is a **presentation** of `AuthService.signOut()` | **forbidden** |


## 9.3 Screen-by-screen implementation specifications

**Nine candidate screens, the same twenty fields.** Frame names and IDs are copied from F14 §2; **where the handover records no archived-light frame, that limitation is stated — no light ID is invented.** All 13 PNGs exist in `docs/design/f14/` at `234a398`. **B10–B13 are specified as candidates**: complete documentation, **zero** implementation authorization.

### 9.3.1 B08 · Settings — main

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B08** · `DARK_18_Settings_Main_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:365`** · archived light **`1:449`** |
| 3 | References | `B08_settings-main_dark_85-365.png` · `B08_settings-main_light-archived_1-449.png` · [figma 85-365](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-365) |
| 4 | Purpose · role | The single hub every settings surface hangs from; **all signed-in roles** |
| 5 | Entry · exit | Entry: `SignedInHomeView:92` (`settingsLink`, defined `:502`). Exit: Account → `ProfileView`; Notifications → B09; Subscription → `ManageSubscriptionView` (F13); Sign out → M14 (F01) |
| 6 | Existing source | `Features/Notifications/SettingsView.swift` (121); `DesignSystem/Appearance.swift` (`AppAppearance`) |
| 7 | Existing UI · components | `List`; appearance `Picker` (`.menu`) with a footer; three `NavigationLink` sections; destructive `Button(role:)` with inline `ProgressView` while signing out; `ColorTokens` background, `.scrollContentBackground(.hidden)` |
| 8 | Required change | **Nothing in F14.** The design's row list is `Account · Notifications · Accessibility · Language · AI & Data · Subscription · Sign out`; the app ships **five**: appearance (not in the frame), Account, Notifications, Subscription, Sign out. **Accessibility / Language / AI & Data rows stay absent** until F14-D1 authorizes B10–B13 — the file's own header says a row that leads nowhere is worse than no row |
| 9 | ViewModel state · actions | No view model by design (a hub). State: `@State isSigningOut`, `@AppStorage appearance`. Action: `signOut()` (to be replaced by confirmation — F01 T-F01-01) |
| 10 | Services · domain | `AppContainer` (auth, notifications, authorizer, scheduler), `AppAppearance` |
| 11 | Validation · rules | Appearance is applied at the **root**, not per screen; the picker and `RootView` read the **same** `UserDefaults` key; sign-out is destructive and requires confirmation (F01) |
| 12 | States | Always available (local store); no loading/empty/error state of its own; signing-out shows a progress indicator |
| 13 | Security · privacy | A hub only — it must not display account identity beyond what `ProfileView` shows; sign-out must confirm before ending a session |
| 14 | Offline | Fully functional offline (all destinations are local) |
| 15 | Localisation · RTL | `notificationSettingsTitle` (nav title), `appearanceTitle`/`appearanceFooter`, `notificationSettingsAccount`, `profileViewTitle`, `subscriptionTitle`, `sessionSignOut`; list rows mirror; footer text wraps |
| 16 | Accessibility | Every row is a labelled control; the picker announces label + value; sign-out is destructive-labelled; ≥ 44 pt; AX5 keeps rows legible |
| 17 | Pass | All five rows present and working; appearance changes immediately and survives relaunch; sign-out presents a confirmation (after F01 T-F01-01) |
| 18 | Fail | A row leads nowhere (inert) · appearance resets after relaunch · one tap signs out |
| 19 | Tests | **Existing:** none for this screen. **Proposed:** a settings-navigation test is only meaningful with UI automation; the **appearance** round-trip is testable as a value test on `AppAppearance` + key |
| 20 | DoD | Five rows demonstrated on device; appearance persisted across relaunch; sign-out confirmation evidence owned by F01; EN + AR; dark + light; screenshots filed |


### 9.3.2 B09 · Settings — notifications

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B09** · `DARK_19_Settings_Notifications_Saleh_202300540` |
| 2 | Frame IDs | Dark **`936:1158`** · archived light **not located in the inspected scope** (no ID invented) |
| 3 | References | `B09_settings-notifications_dark_936-1158.png` · [figma 936-1158](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=936-1158) |
| 4 | Purpose · role | Decide what the student is told about, and when silence applies; **all signed-in roles** |
| 5 | Entry · exit | Entry: B08's Notifications row (`SettingsView:66`). Exit: Save stays on screen (`didSave`); "Enable notifications" → **M02** sheet |
| 6 | Existing source | `NotificationPreferencesView.swift` (193), `NotificationPreferencesViewModel.swift` (174), `Core/Notifications/NotificationPreferences.swift` (77) |
| 7 | Existing UI · components | Per-type `Toggle`s; quiet-hours `Toggle` + caption + two hour `Menu`s (conditional); "send a test reminder" row with outcome text; "Enable notifications" text button; `SFPrimaryButton` Save; `SFErrorBanner` |
| 8 | Required change | **RM (gated by F14-D2):** the frame shows **seven** switches — `Study session reminders`, `Quiz due dates`, `Streak nudge` (REMINDERS) and `Tutor announcements`, `Group activity`, `Moderation outcomes`, `Product news` (UPDATES) — plus a footer *"Delivered locally on this device"* and an **Open notification inbox** row. The app models **three** (`studyReminder`, `quizDue`, `groupActivity`). Adding the other four requires preference fields **and** producers; neither exists. The inbox row is missing |
| 9 | ViewModel state · actions | `studyReminders`, `quizDue`, `groupActivity`, `quietHoursEnabled`, `quietStartHour`, `quietEndHour`; `isLoading`, `isSaving`, `didSave`, `error`; `muteableKinds`, `hours`, `preferences`, `isOn(_:)`, `setOn(_:_:)`, `load()`, `save()`, `sendTestReminder()` |
| 10 | Services · domain | `NotificationStore.preferences()/savePreferences(_:)`, `NotificationPreferences` (wrap-aware `isQuiet`), `NotificationAuthorizer`, `NotificationScheduler` |
| 11 | Validation · rules | The screen edits a **working copy** and writes on Save (a stray tap cannot persist half a change); quiet hours are a **daily window** that may cross midnight; equal start/end = no quiet window; toggles must correspond to **real** delivery paths |
| 12 | States | Loading (initial read) · saved (confirmation) · error (banner + retry) · test-reminder: idle / sending / sent / **denied** |
| 13 | Security · privacy | Preferences are **per device** (local-first); the frame's footer states this and the copy must not promise account-wide or push behaviour |
| 14 | Offline | Fully functional; preferences persist locally; a "test reminder" works offline (local notification) |
| 15 | Localisation · RTL | `notificationSettingsTitle`, `notificationKind*` (3 kinds), `notificationQuietHours(+)`, `notificationSave/Saving/Saved`, `notificationTestReminder/Sent`, `notificationPermissionEnable/Denied`; hour `Menu`s are `%02d:00` numerals; layout mirrors |
| 16 | Accessibility | Native `Toggle`s carry name + state; each hour picker announces label **and** value; the test-reminder row announces its outcome; ≥ 44 pt; AX5 keeps Save reachable |
| 17 | Pass | Toggles persist across relaunch (two JSON files, atomic writes); quiet hours actually suppress a reminder inside the window; the test reminder reports `sent` only when permission allows |
| 18 | Fail | A toggle has no effect on delivery · preference resets after relaunch · a "sent" claim with denied permission · seven switches shown while only three do anything |
| 19 | Tests | **Existing:** `NotificationStoreTests` (round-trip, `allows`, quiet-hours wrap), `NotificationViewModelTests` (save, 3 test-reminder outcomes). **Proposed:** a test that each rendered toggle maps to a `NotificationPreferences` field |
| 20 | DoD | F14-D2 ruled; three working toggles + quiet hours demonstrated; persistence proven by relaunch; EN + AR; dark surface (light pending F14-D14); screenshots filed |

### 9.3.3 B10 · Settings — accessibility *(candidate screen — ownership unassigned)*

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B10** · `DARK_20_Settings_Accessibility_Saleh_202300540` |
| 2 | Frame IDs | Dark **`936:1210`** · archived light **not located** (no ID invented) |
| 3 | References | `B10_settings-accessibility_dark_936-1210.png` · [figma 936-1210](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=936-1210) |
| 4 | Purpose · role | App-level accessibility preferences; **all signed-in roles**. Design tag in docs/03: **"−" (unassigned)** |
| 5 | Entry · exit | **No entry point exists.** Intended: B08 row (not rendered today, by decision). Exit: none defined |
| 6 | Existing source | **No file.** The app's accessibility behaviour lives in the components (`Dynamic Type` via `.font(.sf*)`, `Motion.respecting(_:reduceMotion:)`, `@Environment(\.accessibilityReduceMotion)`) — **there is no app-side preference model** |
| 7 | Existing UI · components | Would reuse `Toggle`, `SFSlider`/`SFSegmentedField` (if a text-size scale ships), `SFSectionHeader`, `SFDetailRow`, tokens. **No new component required** |
| 8 | Required change | **None authorized.** F14 §8 defines the requirement: app-controlled preferences affect **the app only**; the frame's PREVIEW must be a **live sample**, never a screenshot. Ownership is F14-D1 |
| 9 | ViewModel state · actions | Proposed (not created): `largerText`, `reduceMotion`, `dyslexiaSpacing`, `highContrast`, `haptics` with load/save through a store; **no such store exists** |
| 10 | Services · domain | Would need a new local preferences store **or** `@AppStorage` keys; `AppAppearance` is the only precedent |
| 11 | Validation · rules | **Never claim the app can change system-wide Dynamic Type, VoiceOver, Reduce Motion or Haptics.** Those are iOS Settings; an app may only *respect* them. "Larger text — Follows the system setting, up to …" must describe app scaling, not a system override |
| 12 | States | Not applicable beyond idle/selected (no async work exists) |
| 13 | Security · privacy | No personal data; the risk is **over-claiming** capability |
| 14 | Offline | Would be local-only |
| 15 | Localisation · RTL | New keys needed; the preview string must be localised and mirror |
| 16 | Accessibility | The screen about accessibility must itself pass AX5 and VoiceOver — including the preview; haptics must never be the only feedback |
| 17 | Pass | (If built) each app-controlled preference changes app presentation and nothing else; the preview updates live |
| 18 | Fail | A toggle claims to change a **system** setting; the preview is a static image; a preference resets on relaunch |
| 19 | Tests | **Existing:** none. **Proposed:** a value-level test per preference once a model exists |
| 20 | DoD | **Blocked (F14-D1).** If authorized: ownership recorded, live preview demonstrated, AX5 and VoiceOver evidence filed, no system-override claim anywhere |

### 9.3.4 B11 · Settings — language & region *(candidate screen — ownership unassigned)*

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B11** · `DARK_21_Settings_Language_Saleh_202300540` |
| 2 | Frame IDs | Dark **`936:1258`** · archived light **not located** |
| 3 | References | `B11_settings-language_dark_936-1258.png` · [figma 936-1258](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=936-1258) |
| 4 | Purpose · role | Language and regional formatting; **all roles**. Tag: **"−"** |
| 5 | Entry · exit | **No entry point.** Intended: B08 row (absent) |
| 6 | Existing source | **No screen.** What exists: `L10n` + `en`/`ar` catalogues (960 keys each), `Core/Localisation/LearningStyleName`, `WeekHoursReadout`, and locale-aware `Date`/number formatting in view models. **No runtime language override** |
| 7 | Existing UI · components | Would reuse `SFDetailRow` (read-only values), `SFSectionHeader`, `Toggle`/`Picker` only if a switch ships |
| 8 | Required change | **None authorized.** If built: App language row must stay **read-only** until a real override exists (`Bundle`/locale switching, RTL layout, restart semantics). Region, currency and week-start must be **read from the locale**, never hard-coded |
| 9 | ViewModel state · actions | Proposed: `appLanguage` (read-only), `region`, `currencyCode`, `firstWeekday` via `Locale`/`Calendar` — **no state to write** until a switch is authorized |
| 10 | Services · domain | `Locale`, `Calendar`, `L10n`; would need a relaunch/observation strategy for any switch |
| 11 | Validation · rules | **A fake switch is prohibited**: changing a displayed label without changing rendered copy, layout direction and date formats is a lie, and the handover says so explicitly. Currency `BHD` must come from locale, not a string literal |
| 12 | States | Read-only values — no loading state |
| 13 | Security · privacy | None |
| 14 | Offline | Local |
| 15 | Localisation · RTL | **The screen is the RTL test**: its own layout must mirror; Arabic text must not truncate `Language & region` |
| 16 | Accessibility | Rows announce label + value; the preview ("English layout") must describe the **current** layout truthfully |
| 17 | Pass | (If built) app language reflects the real bundle language; region/currency/week-start come from the locale and change with it |
| 18 | Fail | A picker switches to Arabic while the UI stays English · currency hard-coded · week start hard-coded |
| 19 | Tests | **Existing:** `L10nTests` (catalogue parity). **Proposed:** a locale-format test for currency/week-start once displayed |
| 20 | DoD | **Blocked (F14-D1, F14-D5).** If authorized: no fake switch, locale-driven values proven, Arabic layout verified |



### 9.3.5 B12 · Settings — AI & data *(candidate screen — ownership unassigned)*

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B12** · `DARK_22_Settings_AIDataPrivacy_Saleh_202300540` |
| 2 | Frame IDs | Dark **`936:1307`** · archived light **not located** |
| 3 | References | `B12_settings-ai-data_dark_936-1307.png` · [figma 936-1307](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=936-1307) |
| 4 | Purpose · role | Where AI runs, how much is used, control over AI data; **all roles**. Tag: **"−"** |
| 5 | Entry · exit | **No entry point.** Intended: B08 row (absent) |
| 6 | Existing source | **No screen.** Adjacent: `Core/AI` (`AIRouter` tiers), `SubscriptionPlan.dailyAIGenerationLimit` (`free 15 / plus 100 / pro .max`). **No usage counter, export or deletion service found** |
| 7 | Existing UI · components | Would reuse `SFDetailRow`, `SFSegmentedField` (engine), `SFSectionHeader`, destructive `Button`, `SFErrorBanner` |
| 8 | Required change | **None authorized.** The frame's `15 of 40 generations` is **fixture data** — the code's free-tier limit is **15**, and no 40-limit exists. `Delete AI history` / `Export my data` need real stores and a deletion path before they may be enabled |
| 9 | ViewModel state · actions | Proposed: `usedToday`, `dailyLimit`, `engine`, `whereItRuns`; `deleteHistory()`, `export()` — **no such state exists**; counters must read F13/F15 |
| 10 | Services · domain | `SubscriptionPlan.dailyAIGenerationLimit`; F13 entitlement; F15 usage; **no export/deletion service** |
| 11 | Validation · rules | The counter must be **real or absent**; `Where AI runs` must reflect `AIRouter`'s real tiers; no deletion offered unless it deletes; no export offered unless it exports |
| 12 | States | Would need loading/error for the counter; today none |
| 13 | Security · privacy | **Highest-risk screen in F14** — it makes data-handling claims; a false claim is a compliance problem |
| 14 | Offline | Local counters only; no cloud-usage claim offline |
| 15 | Localisation · RTL | All new keys; the disclaimer must exist in both catalogues |
| 16 | Accessibility | Rows announce label + value; destructive actions labelled; ≥ 44 pt |
| 17 | Pass | (If built) counters equal real usage; engine matches the router; deletion says what it removed |
| 18 | Fail | `15 of 40` invented · a delete that deletes nothing · an export that produces nothing · a label contradicted by `AIRouter` |
| 19 | Tests | **Existing:** none. **Proposed:** none until a usage/entitlement contract exists (F14-D10) |
| 20 | DoD | **Blocked (F14-D1, F14-D10).** Needs F13 entitlement + F15 usage contracts and a real deletion/export |



### 9.3.6 B13 · Settings — account *(candidate screen — ownership unassigned)*

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **B13** · `DARK_23_Settings_Account_Saleh_202300540` |
| 2 | Frame IDs | Dark **`936:1357`** · archived light **not located** |
| 3 | References | `B13_settings-account_dark_936-1357.png` · [figma 936-1357](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=936-1357) |
| 4 | Purpose · role | Account identity, plan, destructive zone; **all roles**. Tag: **"−"** |
| 5 | Entry · exit | **No entry point.** Intended: B08 row — today the Account row opens **`ProfileView`**, not B13 |
| 6 | Existing source | **No screen.** Existing: `UserSession` (email/role/plan), `AuthService` (`signIn`/`signOut`/`updateDisplayName`/`sendPasswordReset`; **no `deleteAccount`**), `ManageSubscriptionView` (F13), `ProfileView` |
| 7 | Existing UI · components | Would reuse `SFDetailRow`, destructive `Button`, `SFErrorBanner`, confirmation-dialog styling (as M14 will) |
| 8 | Required change | **None authorized.** If built: Email read-only from `session.email`; Password routes to **A08** (provider reset), never an in-app change; Two-factor has **no implementation**; Plan → F13; **Delete account** needs a service that does not exist (F14-D11); Sign out routes through **M14 (F01)** |
| 9 | ViewModel state · actions | Proposed: `email`, `plan`, `isDeleting`, `error`; `requestDelete()`, `confirmDelete()` — **no service to call** |
| 10 | Services · domain | `AuthService`, `ProfileService`, F13 entitlement; deletion would need `AuthService.deleteAccount()` **plus** server-side data removal |
| 11 | Validation · rules | **Sign-out ≠ deletion**; deleting local data ≠ deleting the server account; deletion must re-authenticate and state what is removed; nothing may claim deletion it cannot perform |
| 12 | States | Would need confirmation, in-flight, failure (**account intact**), success (signed out) |
| 13 | Security · privacy | Irreversible and legally meaningful — needs re-authentication, a server path and an explicit statement about retained data |
| 14 | Offline | Deletion cannot work offline; it must fail closed with a clear message |
| 15 | Localisation · RTL | New keys for every row plus the permanence warning; destructive label mirrored |
| 16 | Accessibility | Destructive action labelled; confirmation announced; Cancel first in VoiceOver order |
| 17 | Pass | (If built) rows show the truth; sign out goes through M14; deletion stays absent until a real server flow exists |
| 18 | Fail | Delete offered with no server deletion · sign-out presented as deletion · a password "change" that does nothing |
| 19 | Tests | **Existing:** `CustomClaimsTests` (role/plan parsing). **Proposed:** none until a deletion service exists |
| 20 | DoD | **Blocked (F14-D1, F14-D11).** Requires `AuthService` deletion + a server flow + re-authentication design |

### 9.3.7 M01 · Notifications inbox

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **M01** · `DARK_128_Notifications_Inbox_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:2392`** · archived light **`1:762`** |
| 3 | References | `M01_notifications-inbox_dark_85-2392.png` · `M01_notifications-inbox_light-archived_1-762.png` · [figma 85-2392](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2392) |
| 4 | Purpose · role | The history of what the app raised, with read state; **all signed-in roles** |
| 5 | Entry · exit | Entry: `SignedInHomeView:87` (`notificationsLink`, defined `:470`) → `NotificationsInboxView(store:plans:)`. Exit: swipe actions stay in place; **no row navigation exists** |
| 6 | Existing source | `NotificationsInboxView.swift` (166), `NotificationsInboxViewModel.swift` (156), `Core/Notifications/StudyNotification.swift` (108) |
| 7 | Existing UI · components | `List` with day `Section`s; rows (kind symbol hidden from VoiceOver, title, unread dot hidden, body, `HH:mm`, read rows at 0.6 opacity); trailing swipe: **Delete** (destructive) + **Mark read** (only when unread); toolbar **Mark all read**; empty state |
| 8 | Required change | **RI (F14-D9):** rows carry `target` (`flashcards`/`quiz`/`plan`/`group`/`progress`) but **no tap opens it** — flow step 4 ("tap → deep link") is unimplemented. Also: the frame uses **emoji + relative times** ("2h ago", "Yesterday"); the app uses **type symbols + clock times** and day sections. Decide the presentation (F14-D9) before changing copy |
| 9 | ViewModel state · actions | `state: LoadState<[StudyNotification]>`, `error`; `sections` (Today/Yesterday/Earlier, empty groups filtered), `unreadCount`, `hasUnread`; `load()` (**syncs plan reminders first**), `markRead(_:)`, `markAllRead()`, `delete(_:)`, private `reload()` |
| 10 | Services · domain | `NotificationStore` (`all/add/markRead/markAllRead/delete`), `StudyPlanStore` (F06), `NotificationReminderPlanner`, `StudyNotification` |
| 11 | Validation · rules | Grouping is by **calendar day**; the planner's **stable ids** make sync idempotent (one row per session, however often the inbox opens); `add` **replaces by id** rather than duplicating; marking an already-read or unknown id is **not** an error |
| 12 | States | Loading (spinner) · empty (`notificationEmptyTitle/Body`) · error (`SFErrorBanner` + retry) · list. Unread state is per row |
| 13 | Security · privacy | Inbox content is the student's own; bodies may contain subject names — no student data beyond their own |
| 14 | Offline | Fully offline (local store); plan sync is local |
| 15 | Localisation · RTL | `notificationInboxTitle`, `notificationToday/Yesterday/Earlier`, `notificationUnread(n)`, `notificationMarkRead`, `notificationMarkAllRead`, `notificationEmpty*`, `commonDelete`; sections and swipe edges mirror; time format follows locale |
| 16 | Accessibility | Row = one element, **value carries "unread"** so VoiceOver does not announce a shape; the dot is hidden; toolbar button labelled; ≥ 44 pt; AX5 wraps title and body without truncating |
| 17 | Pass | Notifications group by day; unread is visible and announceable; mark-read/mark-all/delete work and survive relaunch; opening twice does **not** duplicate a plan reminder |
| 18 | Fail | Duplicate reminder rows after repeated opens · unread state lost on relaunch · swipe deletes but the count does not update · a row that looks tappable and does nothing |
| 19 | Tests | **Existing:** `NotificationViewModelTests` (inbox state), `NotificationStoreTests` (ordering, replace-by-id, planner). **Proposed:** an idempotence test (`load()` twice → one row per session) and a section-boundary test at midnight |
| 20 | DoD | M01 demonstrated with seeded + plan-derived items; duplicate-free after three opens; EN + AR; dark + light; screenshots filed |


### 9.3.8 M02 · Notification permission request (primer)

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **M02** · `DARK_129_Notification_Permission_Request_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:2430`** · archived light **`1:797`** |
| 3 | References | `M02_notification-permission_dark_85-2430.png` · `M02_notification-permission_light-archived_1-797.png` · [figma 85-2430](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2430) |
| 4 | Purpose · role | Persuade **before** iOS's single prompt, then let the system ask once; **all roles** |
| 5 | Entry · exit | Entry: sheet from B09 (`NotificationPreferencesView:69`, "Enable notifications"). Exit: **Not now** → dismiss (a later re-ask stays possible); Enable → system prompt → status message; dismissal returns to B09 |
| 6 | Existing source | `NotificationPermissionView.swift` (91), `NotificationPermissionViewModel.swift` (78), `Core/Notifications/NotificationAuthorizer.swift` (100) |
| 7 | Existing UI · components | `NavigationStack` + `ScrollView`; bell glyph (`bell.badge`, hidden); title/body; status message (success colour granted, error colour denied); `SFPrimaryButton` Enable (**hidden once resolved**); Not now text button |
| 8 | Required change | **RM (F14-D6):** denial ends with a **message**. F14 §6 requires *"offer a Settings deep link, never a dead end"* — **no `openSettingsURLString` route exists** in the file. Also the frame's copy (`Stay on track`, `Turn on reminders so your revisi…`) differs from `L10n.notificationPermission*`; align or record the difference |
| 9 | ViewModel state · actions | `status` (`.notDetermined/.granted/.denied`), `isRequesting`, `error`; `isResolved`, `statusMessage`, `isDenied`; `load()` (standing status, no prompt), `enable()` (guarded against a second request) |
| 10 | Services · domain | `NotificationAuthorizer`; `SystemNotificationAuthorizer` maps `.authorized/.provisional/.ephemeral → granted`, `.denied → denied` |
| 11 | Validation · rules | **One system prompt**: once answered the button disappears; a denied status must never lead to a request that cannot appear; `.provisional` counts as granted |
| 12 | States | Not determined (Enable visible) · granted · denied · requesting (spinner) |
| 13 | Security · privacy | The primer must state **what reminders are for** — the only place the app can explain before iOS asks |
| 14 | Offline | Works offline (permission is local) |
| 15 | Localisation · RTL | `notificationPermissionTitle/Body/Enable/NotNow/Granted/Denied`; layout mirrors; body must not truncate in Arabic at AX5 |
| 16 | Accessibility | Bell decorative; title/body as statements; both buttons labelled, ≥ 44 pt; status change announced |
| 17 | Pass | Primer → prompt → granted shows success and hides Enable; denied shows the message; Not now dismisses and permits a later attempt |
| 18 | Fail | **Denied leaves no route to iOS Settings** (today's state) · Enable visible after a resolved status · a second prompt request · Not now blocking all future asks |
| 19 | Tests | **Existing:** `NotificationViewModelTests` (prompt-when-undetermined, denied, test-reminder denial). **Proposed:** an `enable()` no-op-when-resolved test |
| 20 | DoD | F14-D6 ruled; denied path reaches iOS Settings on device; EN + AR; dark + light; three status screenshots filed |



### 9.3.9 M06 · Offline banner

| # | Field | Specification |
|---|---|---|
| 1 | Screen code · frame | **M06** · `DARK_133_Error_NoInternet_OfflineBanner_Saleh_202300540` |
| 2 | Frame IDs | Dark **`85:2484`** · archived light **`1:845`** |
| 3 | References | `M06_offline-banner_dark_85-2484.png` · `M06_offline-banner_light-archived_1-845.png` · [figma 85-2484](https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2484) |
| 4 | Purpose · role | Tell the student they are offline **without** implying the app is broken (it is local-first); **all roles**, app-wide |
| 5 | Entry · exit | Not a screen: a banner at the **top of every branch** in `RootView` (`:94–97`), above splash, auth, onboarding and home |
| 6 | Existing source | `DesignSystem/Components/SFOfflineBanner.swift` (98, including `OfflineMonitor`), `App/RootView.swift` (`:36`, `:94–97`, `:162`) |
| 7 | Existing UI · components | `HStack` with `wifi.slash` (hidden), message, `warning` tint at 0.18 opacity + 1 pt bottom rule; one combined accessibility element; animated with `Motion.respecting(...)` so Reduce Motion is honoured |
| 8 | Required change | **None in code — and one prohibition.** The frame reads `⚠ Offline — 3 changes will sync`; **no pending-change queue exists**, so the app must **never** render a count. `L10n.notificationOfflineBanner` is message-only, which is correct. The frame's `Library` + `cached` rows and per-file "Available offline" states belong to **F02's** screen, not this banner |
| 9 | ViewModel state · actions | `OfflineMonitor.isOffline` (`NWPathMonitor`, `path.status != .satisfied`, hopped to `@MainActor`); `start()` idempotent, `stop()` cancels |
| 10 | Services · domain | `Network.NWPathMonitor`; `AppError.offline` copy for screen-level failures |
| 11 | Validation · rules | Show **only** when the path is unsatisfied; no fabricated counts; no sync promise unless a queue exists (none does) |
| 12 | States | Offline (visible) · online (absent). No loading/error variant |
| 13 | Security · privacy | None |
| 14 | Offline | **This is the offline state itself**: local data stays usable; nothing is blocked |
| 15 | Localisation · RTL | `notificationOfflineBanner` in both catalogues; banner mirrors; Arabic must not clip |
| 16 | Accessibility | One element reads icon + sentence together; text carries the meaning (no colour-only signalling); does not repeatedly steal VoiceOver focus |
| 17 | Pass | Airplane Mode → banner appears; reconnecting removes it; **no number** shown; nothing blocked |
| 18 | Fail | Banner appears while online · shows a pending-change count · claims data will sync · covers content permanently |
| 19 | Tests | **Existing:** none (system connectivity is not unit-testable). **Proposed:** none — the evidence is a manual on/off demonstration |
| 20 | DoD | Demonstrated offline→online on device; **no count**; EN + AR; dark + light; screenshot pair filed |

### 9.3.10 M03 / M04 · Push previews — **not located, not specified**

| Field | Value |
|---|---|
| Frames | `130_Push_StudyReminder` · `131_Push_QuizDue` (F14 §2) |
| Status | **Not located in the inspected scope** — **not** asserted absent from Figma; **no** frame ID, layout or behaviour is invented here |
| Consequence | Excluded from the screen count (9, not 11) and from every evidence claim |
| What would unblock them | Locating the frames, or an owner ruling that they are documentation artefacts rather than screens (F14-D15) |
| Related capability | **Silent/remote push is not implemented**: `NotificationScheduler` posts **local** notifications with `trigger: nil`. A "push preview" frame does not create a delivery channel |

### 9.3.11 Screen completion checklist (Phase 4)

| Screen | Dark | Light | PNGs in `docs/design/f14/` | Spec § | Implementation state | Ownership |
|---|---|---|---|---|---|---|
| B08 Settings main | `85:365` | `1:449` | 2 | 9.3.1 | **Implemented** (5 rows of 7) | F14 |
| B09 Settings notifications | `936:1158` | **not located** | 1 | 9.3.2 | **Implemented** (3 of 7 switches) | F14 |
| B10 Settings accessibility | `936:1210` | **not located** | 1 | 9.3.3 | **Absent** | **unassigned** (F14-D1) |
| B11 Settings language | `936:1258` | **not located** | 1 | 9.3.4 | **Absent** | **unassigned** |
| B12 Settings AI & data | `936:1307` | **not located** | 1 | 9.3.5 | **Absent** | **unassigned** |
| B13 Settings account | `936:1357` | **not located** | 1 | 9.3.6 | **Absent** (Account row → `ProfileView`) | **unassigned** |
| M01 Inbox | `85:2392` | `1:762` | 2 | 9.3.7 | **Implemented** (no row deep-link) | F14 |
| M02 Permission primer | `85:2430` | `1:797` | 2 | 9.3.8 | **Implemented** (no denial route) | F14 |
| M06 Offline banner | `85:2484` | `1:845` | 2 | 9.3.9 | **Implemented** (no count) | F14 |
| M03/M04 push previews | **not located** | — | 0 | 9.3.10 | **Not specified** | F14 |

**Coverage: 9 of 9 documented screens specified with all 20 fields · 13 of 13 exports mapped · 5 implemented in source · 4 absent (B10–B13, ownership unassigned) · 2 frames not located (M03/M04) · 0 runtime-verified.**


## 9.4 M14 cross-feature integration boundary

**This section does not re-specify M14.** The full twenty-field specification, its design references and its source inventory already exist in **§7.3.15** (F01), and the fix is task **T-F01-01** in **§7.6.1**. What follows is only the boundary F14 must respect.

### 9.4.1 The split, stated once

| Responsibility | Owner | Where it lives |
|---|---|---|
| Authentication, session lifetime, `AuthService.signOut()` semantics | **F01** | `Core/Auth/AuthService` (protocol), `FirebaseAuthService`, `MockAuthService` |
| The Settings row that triggers sign-out | **F14** | `Features/Notifications/SettingsView.swift` (destructive row, `signOut()` at `:107–113`) |
| The **confirmation presentation** ("Sign out?", Cancel, Sign out) | **F14** (host) wearing **F01's** semantics | Same file, presented as a dialog/sheet |
| Design references | Shared, **not duplicated** | `docs/design/f01/M14-logout-confirm-dark-85-2527.png` and `…light-archived-1-882.png` (frame `85:2527` / `1:882`) — **linked from F14, never copied into `docs/design/f14/`** |

### 9.4.2 Verified call path at `234a398`

```
SignedInHomeView:92  →  settingsLink (:502)  →  SettingsView(container:)
        └─ Section { Button(role: .destructive) { signOut() } }     // SettingsView:86–99
                └─ signOut() { isSigningOut = true
                               Task { try? await container.auth.signOut() } }   // :107–113
                        └─ AppContainer observes AuthStateStream → session = nil, profileStatus = .unknown
                                └─ RootView re-renders the signed-out branch
```

**No confirmation exists anywhere on this path.** A single tap ends the session.

### 9.4.3 What F14 may and may not do here

| May | May not |
|---|---|
| Add the **dialog** around the existing `signOut()` call (task **T-F01-01**, owned by F01) | Create a second sign-out service, a logout coordinator, or a parallel session state |
| Keep the existing `isSigningOut` progress indicator | Move `AuthService.signOut()` semantics out of F01 |
| Present the **"Keep offline copies"** control **disabled** — or omit it — until retention exists | Render an **enabled** copies toggle: no offline-copy store or retention policy was found (§9.4.4) |
| Duplicate nothing: link F01's PNGs | Copy the M14 PNGs into `docs/design/f14/`, or add a second M14 spec |

### 9.4.4 Unresolved "Keep offline copies" semantics

- **Design requirement (frame):** a checkbox labelled *Keep offline copies* inside the dialog.
- **Verified capability: none.** The app's persistence is per-store JSON under Application Support (`FileNotificationStore`, `FileCourseStore`, etc.); there is **no copy-on-sign-out mechanism**, **no retention policy**, and no code that would honour the flag.
- **Therefore:** the control ships **disabled with an explanatory footer**, or not at all. It is never shipped as a working switch.
- **Decision owner:** F01's **D4** (already registered in §6.6 / §7.8.4). F14 does not open a competing decision; it references it (**F14-D12** records the dependency).

### 9.4.5 Counting rule

**M14 is not a tenth F14 screen.** It was counted once, in Phase 2, among F01's 15. This section adds **no** screen to any total and **no** PNG to the 13 F14 references. The cumulative arithmetic in §9.11 reflects that.


## 9.5 Notification permission and delivery contracts

**The distinction that governs this whole section:** *application preferences* are not *system authorization*; *system authorization* is not *scheduling*; *scheduling* is not *local delivery*; *local delivery* is not *in-app records*; and none of them is *remote push*. The app implements the first, second (partially), fifth and fourth-seam; it does **not** implement third (future-dated scheduling) or sixth (remote push).

### 9.5.1 Authorization states

| State | Meaning | Where it comes from | App behaviour |
|---|---|---|---|
| **`.notDetermined`** | Never asked, or cleared by reinstall | `UNAuthorizationStatus.notDetermined` | Primer shows **Enable**; B09's test reminder **prompts first** |
| **`.granted`** | May post notifications | `.authorized` **and** `.provisional` **and** `.ephemeral` (all mapped to granted) | Delivery allowed; primer shows a success message and hides Enable |
| **`.denied`** | Refused | `.denied` | Delivery refused; primer shows an error message and hides Enable; **no recovery route exists** |
| Unknown | `@unknown default` | Mapped to `.notDetermined` | Treated as "ask again" — **safe but unproven** |

**Evidence:** `NotificationAuthorizer.swift:26–34` (enum + `allowsDelivery`), `:63–73` (mapping). **Not verified at runtime**: the mapping is source-only.

### 9.5.2 Primer → prompt → outcome

| Step | Implementation | Verified? |
|---|---|---|
| Primer copy | `L10n.notificationPermissionTitle/Body` — the only place the app explains *why* before the system asks | Source only |
| Enable | `enable()` guarded on `status == .notDetermined`; sets `isRequesting` | Source only |
| System prompt | `requestAuthorization(options: [.alert, .sound, .badge])` | **NOT RUN** — a real prompt cannot appear in a documentation task |
| Granted | Status message in `successText`; Enable hidden | Source only |
| Denied | Status message in `error` colour; Enable hidden; **dead end** | Source only — the gap F14-D6 addresses |
| Not now | `onDismiss()` — dismissal only, **no state written**, so a later ask remains possible | Source only |

### 9.5.3 Denial recovery — the one explicit failure case

- **Required (F14 §6):** *"denied (offer a Settings deep link, never a dead end)"*.
- **Implemented:** a message. **Not implemented:** any route to iOS Settings — no `openSettingsURLString`, no `UIApplication.open`, no `UIApplicationOpenSettingsURLString`.
- **Consequence for B09:** after denial, the toggles remain usable and persisted, but **no notification can be delivered**; the test reminder correctly reports `.denied` instead of pretending.
- **Honest copy rule:** the app must not say "turn notifications back on here" — only iOS Settings can.

### 9.5.4 Local notification scheduling — what actually exists

| Aspect | Reality at `234a398` |
|---|---|
| API | `UNUserNotificationCenter.add(UNNotificationRequest(identifier:content:trigger:))` |
| Identifier | The `StudyNotification.id` — **stable per session** for planner items (`reminder-<sessionId>`), random UUID otherwise |
| Trigger | **`nil` = deliver immediately.** There is **no** calendar/interval trigger anywhere in the codebase |
| Rescheduling | **Absent.** Calling `deliver` again with the same id replaces the **request**, but nothing computes a future date |
| Cancellation | **Absent.** No `removePendingNotificationRequests` / `removeDeliveredNotifications` call exists; deleting an inbox row does **not** cancel a system notification |
| Failure handling | Errors are swallowed (`try?`) — deliberate, since the caller resolves permission first |
| Consequence | **A reminder cannot fire while the app is closed.** What exists is "post a banner now", demonstrated by B09's test reminder |

### 9.5.5 Preference persistence and inbox records

| Concern | Implementation | Evidence |
|---|---|---|
| Preferences | `notification-prefs.json` in Application Support, atomic write, cached per launch | `FileNotificationStore:87–99` |
| Inbox | `notifications.json`, newest-first read, replace-by-id on add | `FileNotificationStore:36–69` |
| Failure | `NotificationError.storageFailed` → `AppError` | `NotificationStore.swift:48–59` |
| Idempotence | Planner ids derived from session ids; `add` replaces | `NotificationReminderPlanner:61`, `FileNotificationStore:42–46` |
| Reload after action | `reload()` reads **without** re-syncing | `NotificationsInboxViewModel:149–156` |

### 9.5.6 Reminder timing and cross-feature dependencies

- **F06 (study plan):** `NotificationReminderPlanner.reminders(for:preferences:now:)` reads `StudyPlan.sessions`, filters **pending + future**, sorts, caps at **10**, drops quiet-hour sessions, and stamps `createdAt = session.scheduledAt`. **Nothing fires at that time** — the inbox merely groups the row under the right day.
- **F05 (quizzes):** `NotificationKind.quizDue` and the `quizDue` preference exist, but **no producer** was found in the inspected scope — nothing creates a quiz-due notification.
- **F09 (groups) / F14 (moderation outcomes):** `groupActivity` is a modelled kind with a toggle; **no producer** evidenced.
- **F04/F17 (flashcards):** `NotificationTarget.flashcards` exists; **no producer** evidenced in the inspected scope.

### 9.5.7 The five layers, side by side

| Layer | Implemented? | What it would require |
|---|---|---|
| **Application preferences** (what the student wants) | **Yes** | — |
| **System authorization** (may the app notify) | **Yes**, with a denial dead end | A Settings deep link (F14-D6) |
| **Local scheduling** (fire at a future time) | **No** — immediate only | A `UNCalendarNotificationTrigger` path + rescheduling + cancellation (F14-D8) |
| **In-app records** (the inbox) | **Yes** | Deep-link targets (F14-D9) |
| **Remote push / backend scheduling** | **No** | APNs/FCM, device tokens (`deviceTokens/{id}` per docs/05), a server sender — **never** claimed (F14-D7) |


## 9.6 Settings-specific business rules

### 9.6.1 B08 — Settings main: navigation and boundaries

| Row (frame) | Present? | Destination today | Type | Boundary |
|---|---|---|---|---|
| *(appearance — not in frame)* | **Yes** | In-place `Picker` (`@AppStorage("studyforge.appearance")`) | **Implemented** | DesignSystem owns `AppAppearance`; F14 only renders it |
| **Account** | **Yes** | `ProfileView(container:)` | **Implemented**, but leads to **B06**, not B13 | F01 owns profile data; B13 unassigned |
| **Notifications** | **Yes** | `NotificationPreferencesView` (B09) | **Implemented** | F14 |
| **Accessibility** | **No** | — | **Absent by decision** (file header) | **Unassigned** (B10) |
| **Language** | **No** | — | **Absent by decision** | **Unassigned** (B11) |
| **AI & Data** | **No** | — | **Absent by decision** | **Unassigned** (B12) |
| **Subscription** | **Yes** | `ManageSubscriptionView(container:)` | **Implemented** — navigation only | **F13 owns the flow**; F14 supplies the row |
| **Sign out** | **Yes** (`role: .destructive`) | Immediate `signOut()` | **Implemented, missing confirmation** | **F01 owns semantics**; F14 owns presentation (M14, §9.4) |

**Rules:** a row that leads nowhere must not be rendered (the file's own stated rule) · appearance applies at the **root**, never per-screen · the hub must not become an auth implementation.

### 9.6.2 B09 — Notifications: design toggle → preference key → delivery behaviour

| Frame switch | Preference field | Default | What it actually gates |
|---|---|---|---|
| **Study session reminders** | `NotificationPreferences.studyReminders` | **true** | `NotificationReminderPlanner` returns **nothing** when false (`guard preferences.studyReminders`) |
| **Quiz due dates** | `quizDue` | **true** | **Nothing** — no producer was found; the flag is stored and honoured by `allows(_:)` only |
| **Streak nudge** | *(no field)* | — | **Unmodelled** — would need a new field and a producer (F14-D2) |
| **Tutor announcements** | *(no field)* | — | **Unmodelled** |
| **Group activity** | `groupActivity` | **true** | **Nothing** — no group-activity producer in scope |
| **Moderation outcomes** | *(no field)* | — | **Unmodelled** |
| **Product news** | *(no field)* | — | **Unmodelled** |
| *(quiet hours — not in frame)* | `quietHoursEnabled/StartHour/EndHour` | off / 22 / 7 | Filters planner output by the **session's start hour** |
| **Open notification inbox** row | — | — | **Absent** from B09 (the inbox is reached from home at `SignedInHomeView:87`) |
| Footer *"Delivered locally on this device"* | — | — | **Accurate**: delivery is local-only |

**Three switches work; four are unmodelled.** Adding any of the four requires a preference field **and** a real producer; without a producer the switch would be a lie. Achievement and system kinds are deliberately **not** muteable (`isMuteable == false`).

**Persistence proof:** the working copy is written on **Save** to `notification-prefs.json`; a stray toggle change is **not** persisted until then. `NotificationStoreTests` covers the model and the quiet-hours wrap; relaunch persistence is **runtime-unverified**.


### 9.6.3 B10 — Accessibility: app-controlled versus system-controlled

| Frame row | Who controls it | Can the app change it? | Correct behaviour |
|---|---|---|---|
| **Larger text** (+ *"Follows the system setting, up t…"*) | **iOS** (Display & Text Size); the app *respects* it through Dynamic Type | **No.** An app may scale **its own** text within a documented range; it cannot change the system setting | If an app-side scale ships, label it as an **app** scale and state the system setting still applies |
| **Reduce motion** | **iOS**; honoured via `@Environment(\.accessibilityReduceMotion)` and `Motion.respecting(_:reduceMotion:)` | **No** system change; an app-side preference is legitimate **if** it composes with the system flag | Never claim to switch off system motion |
| **Dyslexia-friendly spacing** | **App** | **Yes** — line height / letter spacing on app text | Through typography tokens, not per-screen hacks |
| **High contrast** | **App** (system "Increase Contrast" is user-owned) | **Yes**, within the app palette | Contrast-verified token pairs only |
| **Haptics** | **App** | **Yes** | Never the only feedback for an action |
| **PREVIEW "Large text example"** | **App** | — | A **live sample**, never a screenshot; the AX5 claim is **unverified** today |

**Rules:** the app may **respect** system settings and **add** app-level preferences; it may never present itself as a system switchboard. B10's ownership stays **conditional** (F14-D1); these capability rules hold regardless.

### 9.6.4 B11 — Language and region: resources versus a switch

| Row | Reality at `234a398` | Rule |
|---|---|---|
| **App language / English** | `L10n` + `en.lproj`/`ar.lproj` (**960 keys each**, parity-checked). UI language follows the **system**; **no runtime override** | **Row stays read-only.** A picker that changes a label without changing `Bundle`, layout and date formats is prohibited |
| Helper *"The app ships in English…"* | English **and** Arabic both exist | The helper is **inaccurate** if it claims English-only — correct the copy or document the claim |
| **Region / Bahrain** | `Locale`-driven; nothing hard-codes Bahrain | From the device locale |
| **Currency / BHD** | No currency formatting in F14's files; F13 owns pricing. **No hard-coded BHD found** | From `Locale`/StoreKit, never a literal |
| **Week starts on / Monday** | `Calendar.current` (planner uses it) — follows the device | From the calendar, never hard-coded |
| **PREVIEW "English layout"** | — | Must describe the **current** layout truthfully, including RTL |

**A real switch needs** a locale-override strategy, full parity (met), RTL verification of every screen, and a restart/observation policy. **None exists**, so B11 is documentation-only (F14-D5).

### 9.6.5 B12 — AI and data: what is real

| Frame element | Real capability | Rule |
|---|---|---|
| **Daily AI limit / "15 of 40"** | `SubscriptionPlan.dailyAIGenerationLimit` = **free 15, plus 100, pro `.max`** — **no 40 tier**. No usage counter found | **Fixture data**; the counter must be real or absent |
| **ENGINE: On-device first / Cloud when needed** | `Core/AI/AIRouter` exists; F14 has no view into it | Label must mirror the router, not a promise |
| **Where AI runs / On-device** | Depends on device capability and fallback | Cannot be a constant |
| **Delete AI history** | **No history store or delete API found** | Disabled/absent until one exists |
| **Export my data** | **No export API found** | Same |
| **Footer "AI can make mistakes…"** | Copy only | Legitimate and recommended |
| **View AI usage policy** | No policy document identified | Link only if a real document exists |

**Ownership:** F13 owns entitlement, F15 owns usage; F14 would only display. Nothing is enabled before those contracts exist (F14-D10).


### 9.6.6 B13 — Account: what the session can actually do

| Frame row | Implemented capability | Rule |
|---|---|---|
| **Email / `saleh@polytechnic.bh`** | `UserSession.email` (session-provided; F01's) | Read-only display; **never** a literal from the frame |
| **Password / Change** | `AuthService.sendPasswordReset(to:)` → provider **hosted page** (A08/A09) | Route to A08; **no in-app password form** exists or is authorised |
| **Two-factor / Off** | **Nothing** — no MFA code in the inspected scope | Must not be shown as operable |
| **Current plan / Plus · active** | `UserSession.plan` + `SubscriptionPlan.displayName`; F13 owns entitlement | Display only; "active" comes from entitlement, not the frame |
| **Delete account** | **No `deleteAccount` in `AuthService`; none in `ProfileService`** (verified by search) | **Cannot ship.** Sign-out is not deletion; local deletion is not server deletion |
| **Sign out** | `SettingsView.signOut()` — immediate | Routes through **M14** (F01 T-F01-01) |

**Security requirement for any future deletion:** re-authentication, an explicit statement of what is removed and retained, a server-side path, and a failure mode that leaves the account intact (F14-D11).

### 9.6.7 M06 — Offline banner: connectivity versus a queue

| Concern | Reality | Rule |
|---|---|---|
| **Network detection** | `NWPathMonitor` → `isOffline` when `path.status != .satisfied` | Banner only while the path is unsatisfied |
| **Local data availability** | Per-store JSON files; local-first by design | The banner must **not** imply data is unavailable |
| **Pending changes / sync queue** | **No queue, no counter, no sync engine found** | **Never** render a count; "3 changes will sync" is fixture copy |
| **Retry / recovery** | Screen-level `SFErrorBanner` retries; the banner has no action | No fake retry button |
| **Data unavailable offline** | Network-dependent actions fail with `AppError.offline` | Those failures are per-screen, not the banner's job |
| **Offline copy availability** | "Available offline" is F02's per-file concept; no copy store in F14 | Do not claim offline copies in the banner |

**Two absolute prohibitions:** no fabricated pending-change count, and no sync promise without a verified synchronization mechanism.

## 9.7 F14 architecture mapping

**Mapping only — no moves, no renames, no `project.pbxproj` change** (doc 19 §13; §5.12 of this report).

| Target layer | Files at `234a398` | Note |
|---|---|---|
| `Features/Notifications/Views/` | `SettingsView`, `NotificationPreferencesView`, `NotificationsInboxView`, `NotificationPermissionView` (4) | One screen per file; `SettingsView` is a **host**, not an auth implementation |
| `Features/Notifications/ViewModels/` | `NotificationPreferencesViewModel`, `NotificationsInboxViewModel`, `NotificationPermissionViewModel` (3) | All `@MainActor @Observable`, all injected with `any NotificationStore` / `Authorizer` / `Scheduler` |
| `Features/Notifications/Models/` | **none** — `NotificationSection` lives inside the inbox view model | Feature-specific type **already co-located**; moving it is optional and not proposed |
| `Features/Notifications/Services/` | **none — correctly absent** | `NotificationStore`, `NotificationAuthorizer`, `NotificationScheduler` are **shared seams** in `Core/Notifications`, injected by `AppContainer`; a feature-local wrapper would duplicate them |
| `Core/Notifications/` | 8 files (store protocol, file store, in-memory store, preferences, notification model, authorizer, scheduler, planner) | Shared by F14 today and by F04/F05/F06/F09 when they produce notifications |
| `DesignSystem/` | `Appearance.swift` (`AppAppearance`), `Components/SFOfflineBanner.swift` (`SFOfflineBanner` + `OfflineMonitor`), `SFToggle`-equivalent native toggles, tokens | **No new component required** for B08, B09, M01, M02, M06 |
| `App/` | `AppContainer` (three notification properties + defaults), `RootView` (appearance + banner) | The only place the real store/authorizer/scheduler are constructed (`:553–575`) |
| `Resources/` | `en.lproj`/`ar.lproj` (960 keys each; **32 `notification*`** + `appearance.*`) | `check-strings.py` enforces parity |
| Tests | `NotificationStoreTests` (17 `@Test`), `NotificationViewModelTests` (22 `@Test`) | Swift Testing; view-model and model level only |

### 9.7.1 Reuse rules and anti-duplication

1. **One notification store.** `NotificationStore` already spans inbox **and** preferences; a second store (e.g. a separate "settings store") would create competing sources of truth — exactly what §9.7 forbids.
2. **One preference source.** `NotificationPreferences` is the model; B10–B13 preferences must extend it (or a sibling value type with its own store) rather than adding ad-hoc `@AppStorage` keys per screen. The **only** existing ad-hoc key is `AppAppearance.storageKey`, which is deliberate because `RootView` must read it without a container.
3. **No authentication duplication.** Settings must not cache `UserSession` or re-implement sign-out; it reads the container and calls `AuthService`.
4. **No wrapper services.** Authorizer, scheduler and store are the feature's services.
5. **No new design-system component.** M02's primer and M06's banner are already components/screens.
6. **Accessibility substitutions are kept**: the banner's single combined element and the inbox row's "unread" accessibility **value** (instead of announcing a dot) are deliberate.


## 9.8 F14 implementation task breakdown

**Nothing here is authorized.** Each task needs Saleh's explicit go-ahead; commit, push and PR gates remain separate. Conventional Commit scopes follow doc 12 §4.

### 9.8.1 Immediately actionable — no owner decision required

| ID | Objective | Existing files | Proposed new | Intended change | Preserve | Acceptance · tests | Commits |
|---|---|---|---|---|---|---|---|
| **T-F14-01** | Give **denied permission** a route out (F14 §6 failure case) | `NotificationPermissionView.swift`, `NotificationPermissionViewModel.swift`, both catalogues | none | When `status == .denied`, show a **"Open Settings"** action that calls `UIApplication.openSettingsURLString` (via a thin, testable seam so the view model stays unit-testable); keep the explanatory message | The one-prompt rule; Enable hidden when resolved; `Not now` dismissal | Denied → Settings opens on device; the action is absent before a status exists | `feat(F14): offer iOS Settings when notifications are denied` + strings + `test(F14): …` (3) |
| **T-F14-02** | Add B09's **"Open notification inbox"** row | `NotificationPreferencesView.swift` | none | `NavigationLink` to `NotificationsInboxView(store:plans:)`, using the existing `notificationInboxTitle` copy | B09's toggles/quiet hours; the sheet-based primer | Row reaches M01; no duplicated inbox state | `feat(F14): link notification settings to the inbox` (1) |
| **T-F14-03** | Prove **each rendered toggle maps to a field** | `ios/StudyForge/StudyForgeTests/NotificationViewModelTests.swift` | none | Parameterised test: for every `muteableKinds` entry, `setOn(kind, false)` produces a `NotificationPreferences` whose `allows(kind) == false` | Existing model semantics | Test red if a switch is decorative | `test(F14): every preference toggle changes its field` (1) |
| **T-F14-04** | Prove **inbox sync idempotence** | `ios/StudyForge/StudyForgeTests/NotificationStoreTests.swift` | none | Seed a plan with 3 future sessions; call `load()` three times; assert exactly 3 reminder rows with stable ids | Planner stable-id rule | Test red if `add` stops replacing | `test(F14): opening the inbox cannot duplicate reminders` (1) |
| **T-F14-05** | Record **B08/B09/M01/M02/M06 evidence** | none (evidence) | none | Scenario run + screenshot per screen (see §9.9) | — | Pass/fail line per scenario in `research/testing/` | `docs(F14): record notification and settings evidence` (1) |

### 9.8.2 Ownership-blocked — B10–B13

| ID | Objective | Would touch | Blocked by | Rule |
|---|---|---|---|---|
| **T-F14-06** | B10 Accessibility screen (app-controlled preferences + live preview) | new view/VM + a preferences store; `SettingsView` row | **F14-D1**, F14-D3 | No system-override claims; preview must be live |
| **T-F14-07** | B11 Language & region screen | new view (+ no switch until F14-D5) | **F14-D1**, F14-D5 | Read-only language row; locale-driven region/currency/week-start |
| **T-F14-08** | B12 AI & data screen | new view/VM; F13 entitlement + F15 usage contracts | **F14-D1**, F14-D10 | Real counters only; no deletion/export without real stores |
| **T-F14-09** | B13 Account screen | new view/VM; `AuthService.deleteAccount()` + server flow | **F14-D1**, F14-D11 | Sign-out ≠ deletion; sign-out via M14 |

**All four are preceded by one decision (F14-D1).** None may begin from a frame alone; the handover's own §8 marks them *"conditional on ownership and scope approval"*.


### 9.8.3 F01 / M14 integration — **cross-referenced, not duplicated**

| ID | Objective | Status |
|---|---|---|
| **T-F01-01** *(F01's task — see §7.6.1)* | Add the M14 confirmation dialog around `SettingsView.signOut()` | **The only M14 implementation task.** F14 does **not** create a parallel one |
| **T-F14-10** | Decide whether the **"Keep offline copies"** control ships disabled or is omitted | **Blocked by F01-D4** (§7.8.4). If F01 rules "dialog only", this task closes as *not applicable* |
| **T-F14-11** | Ensure the confirmation copy exists in **both** catalogues and the row keeps its destructive role | **Depends on T-F01-01**; a copy-only task, no new service, no session state |

### 9.8.4 Backend / synchronization-blocked

| ID | Objective | What is missing | Blocked by | What must never happen |
|---|---|---|---|---|
| **T-F14-12** | **Future-dated local scheduling** for reminders (fire while the app is closed) | No `UNCalendarNotificationTrigger` path; no reschedule; **no cancellation** (`removePending…` absent) | **F14-D8** | Claiming a reminder will fire when only an immediate banner exists |
| **T-F14-13** | **Remote push** (APNs/FCM, `deviceTokens/{id}`) | No messaging SDK use, no token store, no server sender | **F14-D7** | Any "push" claim, any `M03/M04` preview treated as capability |
| **T-F14-14** | **Pending-change count / sync queue** for M06 | No queue, no counter, no sync engine | **F14-D13** | Rendering `3 changes will sync` |

### 9.8.5 Cross-feature coordination

| ID | Objective | Depends on | Rule |
|---|---|---|---|
| **T-F14-15** | Producers for the modelled kinds that have none (`quizDue` ← F05, `groupActivity` ← F09, flashcards ← F04/F17) | Those owners | A toggle without a producer is decorative — add the producer **or** hide the switch (F14-D2) |
| **T-F14-16** | Inbox **row → target** navigation (`NotificationTarget` → destination) | F06/F05/F07/F04/F09 screens | No URL scheme; resolve in `RootView`/navigation state; rows that cannot route stay non-tappable (F14-D9) |
| **T-F14-17** | Align B12's counters with F13 entitlement + F15 usage | F13 (M3), F15 (M2+M3) | Fixture `15 of 40` never ships (F14-D10) |

### 9.8.6 macOS / device verification tasks (all currently **NOT RUN**)

| ID | Objective | Evidence to capture |
|---|---|---|
| **T-F14-V1** | Build + F14 suites on macOS | Verbatim `xcodebuild` output for scheme `StudyForge`, target `StudyForgeTests` |
| **T-F14-V2** | Permission matrix on device | Screenshots of `.notDetermined` / `.granted` / `.denied` (primer + iOS dialog) |
| **T-F14-V3** | Preference persistence across relaunch | Screenshot before/after + `notification-prefs.json` dump |
| **T-F14-V4** | Notification delivery + inbox sync | Banner screenshot, inbox screenshot after three opens (no duplicates) |
| **T-F14-V5** | Offline transition | Banner appears/disappears with Airplane Mode; **no count visible** |
| **T-F14-V6** | Accessibility & localisation | AX5 walk, VoiceOver order, AR RTL, dark + approved light |

### 9.8.7 Dependency-aware sequence

```text
Wave 0 (no decisions)  T-F14-01 · T-F14-02 · T-F14-03 · T-F14-04
Wave 1 (F01 ruling)    T-F01-01 (F01) → T-F14-10 · T-F14-11
Wave 2 (ownership)     F14-D1 → T-F14-06 · T-F14-07 · T-F14-08 · T-F14-09 (each gated again by D3/D5/D10/D11)
Wave 3 (delivery)      F14-D8 → T-F14-12 ·  F14-D7 → T-F14-13 ·  F14-D13 → T-F14-14
Wave 4 (integration)   T-F14-15 · T-F14-16 · T-F14-17 (with their owners)
Continuous             T-F14-05 · T-F14-V1…V6
```

**Reading it:** Wave 0 is safe today and makes the feature **provable**; every later wave waits on a decision, and the order is advisory while the gates are not.


## 9.9 F14 testing and academic demonstration

**No runtime test was executed while writing this report.** Every scenario below is a **to-run** script; the "Result" is **NOT RUN** by definition, and any macOS session must record the real outcome rather than inherit one.

### 9.9.1 Environment and fixtures (verified names only)

| Need | How to get it |
|---|---|
| Project / scheme / target | `ios/StudyForge/StudyForge.xcodeproj` · scheme **`StudyForge`** · test target **`StudyForgeTests`** |
| Deterministic notification store | `InMemoryNotificationStore(seededWith:preferences:)` + `forceFailure(.storageFailed)` for failure paths |
| Deterministic authorizer | `InMemoryNotificationAuthorizer(status:outcome:)` — `.notDetermined`, `.granted`, `.denied` |
| Deterministic scheduler | `InMemoryNotificationScheduler` → `deliveredNotifications` |
| Seeded inbox rows | The pattern used by `#Preview("M01 Notifications inbox")` (two rows: unread reminder, read achievement) |
| Plan for reminder sync | `InMemoryStudyPlanStore` with future pending sessions (the planner reads `plans.all().first`) |
| Premium/demo launch hatches | `AppContainer` DEBUG arguments exist for library/profile seeding; **no notification-specific launch argument was found** |
| Restart-clean state | Delete the app container (preferences + inbox live in Application Support) |

### 9.9.2 Automated checks to run

```bash
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'platform=iOS Simulator,name=iPhone 16' build

xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination 'platform=iOS Simulator,name=iPhone 16' test \
  -only-testing:StudyForgeTests/NotificationStoreTests \
  -only-testing:StudyForgeTests/NotificationViewModelTests

python3 tools/check-strings.py
bash tools/check-tokens.sh
```

Both suites use **Swift Testing** (`@Test`), not XCTest: `NotificationStoreTests` has **17** cases, `NotificationViewModelTests` **22**. Quote the output verbatim; mark unavailable checks **NOT RUN**.

### 9.9.3 Settings navigation and preference persistence

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| S1 | **B08** (`SignedInHomeView:92`) | Signed-in student | Open Settings | Five rows: appearance, Account, Notifications, Subscription, Sign out — **no inert rows** | A row that leads nowhere | Screenshot |
| S2 | **B08** | — | Change appearance → relaunch | Theme applies immediately and persists (`studyforge.appearance`) | Resets to dark after relaunch | Two screenshots |
| S3 | **B08 → B09** | Default preferences | Save without changes | `didSave` confirmation; nothing else changes | Save silently fails | Screenshot |
| S4 | **B09** | Turn off **Study session reminders**, Save, relaunch | Reopen B09 | Toggle still off; `notification-prefs.json` shows `studyReminders=false` | Toggle resets | Screenshot + file dump |
| S5 | **B09** | Enable quiet hours 22→07, Save | Reopen | Values persist; window shown only when enabled | Pickers visible while disabled | Screenshot |
| S6 | **B09 → M01** | (after T-F14-02) | Tap "Open notification inbox" | Inbox opens | Row absent/inert | Screenshot |


### 9.9.4 Notification inbox (M01)

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| S7 | **M01** (`SignedInHomeView:87`) | Two seeded rows (1 unread reminder, 1 read achievement from yesterday) | Open | Sections **Today** and **Yesterday** only; read row dimmed; unread dot visible | Empty groups rendered | Screenshot |
| S8 | **M01** | Empty store, no plan | Open | `notificationEmptyTitle/Body`, no crash | Blank list with headers | Screenshot |
| S9 | **M01** | Store forced to fail (`forceFailure`) | Open | `SFErrorBanner` + retry; retry re-reads | Silent empty state | Screenshot |
| S10 | **M01** | One unread row | Swipe → Mark read | Dot disappears; unread count drops; persisted | Count stale | Screenshot |
| S11 | **M01** | Two unread rows | Toolbar → Mark all read | All rows read; toolbar button disappears | Some rows still unread | Screenshot |
| S12 | **M01** | One row | Swipe → Delete | Row removed; persists after relaunch | Row returns | Screenshot ×2 |
| S13 | **M01** | Plan with 3 future pending sessions, study reminders on | Open the inbox **three times** | Exactly **3** reminder rows (`reminder-<sessionId>`), no duplicates | Duplicates accumulate per open | Screenshot + store dump |
| S14 | **M01** | Same plan, one session at 23:00, quiet hours 22→07 | Open inbox | That session produces **no** reminder | It appears anyway | Screenshot |
| S15 | **M01** | Study reminders **off** | Open inbox | No plan-derived reminders (previously synced rows remain until deleted) | New reminders still appear | Screenshot |

### 9.9.5 Permission (M02)

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| S16 | **M02** (sheet from B09) | Fresh install, status `.notDetermined` | Open the primer | Title/body/enable/not now; **no** status message | Status message shown before an answer | Screenshot |
| S17 | **M02** | `.notDetermined` | Tap Enable → **Allow** | iOS prompt appears **once**; success message; Enable hidden | Prompt appears twice | Screenshot of prompt + result |
| S18 | **M02** | `.notDetermined` | Tap Enable → **Don't Allow** | Denial message; Enable hidden; **"Open Settings" offered** (after T-F14-01) | Dead end with no route — today's state | Screenshot |
| S19 | **M02** | `.denied` | Tap "Open Settings" | iOS Settings opens at the app's page | Nothing happens | Screenshot |
| S20 | **M02** | `.notDetermined` | Tap **Not now** | Sheet dismisses; no state written; a later primer still offers Enable | "Not now" blocks all future asks | Screenshot |
| S21 | **M02** | `.granted` (reopened) | Open the primer | Success message; **no Enable button** | Enable offered while granted | Screenshot |
| S22 | **B09** | `.denied` | Tap "send a test reminder" | Outcome = **denied**; no banner posted; nothing claims success | "Sent" with no notification | Screenshot |

### 9.9.6 Scheduling, cancellation and rescheduling

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| S23 | **B09** | `.granted` | Tap the test reminder | A system banner appears within a moment; outcome `sent` | Banner never appears yet "sent" | Screenshot (banner) |
| S24 | **B09 / M01** | A reminder row exists | Delete the inbox row | Row deleted; document whether a system notification is cancelled (**expected: not cancelled — no removal API**) | Claim that deletion cancels delivery | Written note + screenshot |
| S25 | **M01** | Plan with a session tomorrow 09:00 | Close the app before 09:00 | **No notification fires** — documents the missing trigger path (F14-D8) | A claim that it fired | Written note |
| S26 | **B09** | Toggle reminders off, then delete remaining reminder rows | Reopen the inbox | No new reminders appear | Reminders regenerate | Screenshot |


### 9.9.7 Offline transitions (M06)

| # | Start | Preconditions · data | Actions | Expected | Negative scenario | Evidence |
|---|---|---|---|---|---|---|
| S27 | **Any signed-in screen** | Online | Enable Airplane Mode | Banner appears at the top within a moment; content remains usable; **no count** | Banner absent, or shows a number | Screenshot |
| S28 | Same | Offline | Disable Airplane Mode | Banner disappears; no blocking overlay | Banner stuck on | Screenshot |
| S29 | Same | Offline | Open Settings → B09 → M01 | All reachable; local data shown; no "sync failed" claim | Feature blocked by the banner | Screenshot |
| S30 | Same | Offline, no pending work | Observe copy | Message-only banner; **nothing** about syncing | "3 changes will sync" appears | Screenshot |
| S31 | **A screen needing network** (e.g. AI generation) | Offline | Trigger it | `AppError.offline` banner on that screen | Silent failure | Screenshot |
| S32 | **M01** | Offline, plan seeded locally | Open the inbox | Plan reminders sync locally; inbox populated | Empty inbox because offline | Screenshot |

### 9.9.8 Accessibility, Dynamic Type, VoiceOver, RTL and appearance

| # | Area | Test | Expected |
|---|---|---|---|
| S33 | **AX5** | Settings → Larger Text → AX5; walk B08, B09, M01, M02, M06 | No truncated rows; toggles remain operable; the banner's sentence wraps; the primer's buttons stay reachable |
| S34 | **VoiceOver** | Walk the same five surfaces | Appearance picker announces label + value; each toggle announces name + state; hour pickers announce label **and** value; inbox row's value carries **"unread"** (no shape); banner reads as **one** statement; destructive sign-out labelled |
| S35 | **Hit targets** | Inspect every control | ≥ 44 pt (hour `Menu`, Not now, swipe actions verified) |
| S36 | **Arabic RTL** | Set the app to Arabic; walk all five surfaces | Lists and swipe edges mirror; `22:00 – 07:00` reads correctly; no clipped labels; banner mirrors |
| S37 | **English copy** | Walk as English | Every string from `L10n`; no raw keys; **no invented counts** |
| S38 | **Catalogue parity** | `python3 tools/check-strings.py` | 960 × 2 keys; all 32 `notification*` keys present in both |
| S39 | **Dark / approved light** | Toggle appearance + system setting | Tokens only; contrast holds; the banner's warning tint remains legible |
| S40 | **Reduce Motion** | Enable system Reduce Motion; trigger the banner | Transition shortens, does not disappear |
| S41 | **Conditional screens (B10–B13)** | — | **Not tested** — no screens exist. If built, each needs its own AX5/VoiceOver/RTL pass |

### 9.9.9 Evidence rules

Per scenario: the screenshot(s) named in the table and a **pass/fail line carrying the scenario ID**. Where the check is data-shaped (preference persistence, inbox idempotence), include a **file dump**. File under `research/testing/` and reference file names in the sprint log.

**Three statements this section refuses to make:** that a permission prompt was observed, that a notification fired, or that a banner appeared — unless the macOS run produced it. A scenario without evidence is an assertion; a screenshot without an ID is decoration.


## 9.10 F14 owner decision register

**Feature-prefixed IDs (`F14-Dn`) prevent collisions with F01's `D1–D5` and F11's `D-1…D-13`.** Where a decision already exists elsewhere it is **cross-referenced**, not duplicated. A recommendation is advice; it becomes scope only when Saleh records it.

### 9.10.1 Register, part 1 — ownership, categories, accessibility, localisation

| ID | Decision · affected | Verified current behaviour | Options | Recommendation (not approval) | Risks · dependencies | Blocked? |
|---|---|---|---|---|---|---|
| **F14-D1** | **Do B10–B13 belong to F14?** Affects all four candidate screens, `SettingsView` rows, §9.8.2 | docs/03 tags them **"−" (unassigned)**; no screens exist; the Settings file deliberately omits three of the four rows | **(a)** F14 owns all four. **(b)** F14 owns none. **(c)** Split by subject (Accessibility/Language → F14; AI & data → F12/F15; Account → F01/F13) | **(c)**, because each surface's *data* belongs to another owner: AI usage to F13/F15, account identity/termination to F01, region/currency to F13. F14 keeps what is genuinely settings-shaped | Ambiguous ownership is how a screen ships with no accountable owner; split ownership risks half-built screens | **Yes** — all four tasks |
| **F14-D2** | **Which notification categories exist?** Affects B09, `NotificationPreferences`, `NotificationKind`, producers | **Three** modelled (`studyReminder`, `quizDue`, `groupActivity`); the frame shows **seven**; only `studyReminder` has a working producer | **(a)** Keep three. **(b)** Add fields for the four missing, without producers. **(c)** Add field **and** producer together, per kind | **(c)**, and **(a)** until the producers exist. A switch with no producer is a decorative control | Each new kind needs an owner (F05/F09/F14) and a delivery path; (b) is the option that produces a false UI | **Yes** for the four extra toggles |
| **F14-D3** | **App-controlled accessibility preferences (B10)** | No preference model; the app already **respects** system Dynamic Type and Reduce Motion through components | **(a)** No app preferences. **(b)** Dyslexia spacing + high contrast + haptics only (genuinely app-level). **(c)** All five rows | **(b)** if D1 assigns B10 to F14. Dynamic Type and Reduce Motion **stay system-owned** | (c) invites system-override claims; every app-level preference needs AX5 re-verification | **Yes** |
| **F14-D4** | **Reminder copy language** | `NotificationReminderPlanner` stores **title/body as literal strings** at creation; a later language change does not re-render existing rows | **(a)** Accept frozen copy. **(b)** Store structured fields and localise at render | **(a)** now, **(b)** when reminders arrive from a server. Frozen copy is honest but visible | (b) is a data-model change and affects `StudyNotification`; (a) risks mixed-language inboxes after a switch | No — documentation only unless D5 opens |
| **F14-D5** | **In-app language switch (B11)** | `L10n` + two catalogues (960 keys each); UI language follows the **system**; **no override** | **(a)** No switch (row read-only). **(b)** Full switch with restart requirement. **(c)** Fake switch | **(a)** for this submission. A switch without bundle/layout/date handling is prohibited by the handover | (b) touches every screen's RTL and date formatting; (c) is a lie | **Yes** for B11 implementation |
| **F14-D6** | **Permission denial recovery** | Primer shows a message; **no Settings deep link** exists; F14 §6 requires one | **(a)** Add an "Open Settings" action (T-F14-01). **(b)** Leave the message. **(c)** Re-ask via the system prompt | **(a)** — it is the smallest change that removes the handover's named dead end | (c) is impossible once denied; (a) needs `UIApplication.openSettingsURLString` behind a testable seam | **No** — actionable |


### 9.10.2 Register, part 2 — delivery, scheduling, inbox, AI, account

| ID | Decision · affected | Verified current behaviour | Options | Recommendation (not approval) | Risks · dependencies | Blocked? |
|---|---|---|---|---|---|---|
| **F14-D7** | **Local versus remote notifications** | `SystemNotificationScheduler` posts **local** notifications only; no APNs/FCM, no `deviceTokens`; `M03/M04` frames not located | **(a)** Local-only, stated plainly. **(b)** Add remote push (server + tokens). **(c)** Local now, remote post-submission | **(a)** with **(c)** as roadmap. Remote push needs a backend sender, token storage and a Blaze-tier decision (docs/04) | (b) is a project, not a task; any "push" claim without it is false | **Yes** for (b) |
| **F14-D8** | **Reminder scheduling contract** | Delivery uses `trigger: nil` (**immediate**); no future trigger, no `removePending…`, no reschedule; a reminder row is an **inbox record**, not a scheduled job | **(a)** Inbox-only (honest). **(b)** Add calendar triggers + rescheduling + cancellation. **(c)** Keep the planner and add triggers only for the next N sessions | **(b)** as the target contract, **(a)** as today's truth. This is the single largest capability gap in F14 | (b) touches delivery, permissions, cancellation on delete, and quiet-hours interaction; (c) is a partial that can drift | **Yes** for (b) |
| **F14-D9** | **Inbox source and deep links** | Rows come from the local store **plus** plan-derived reminders (idempotent). `NotificationTarget` exists but **no row navigates** | **(a)** Inbox as-is, no navigation. **(b)** Resolve `target` → destination in `RootView`. **(c)** Add a server-fed inbox | **(b)** next, **(c)** never without D7 | (b) couples F14 to F05/F06/F07/F04/F09 screens; unresolved targets must remain non-tappable | **Yes** for (b) |
| **F14-D10** | **AI usage and entitlement contracts (B12)** | `SubscriptionPlan.dailyAIGenerationLimit` = **15 / 100 / .max**; **no usage counter**; frame's `15 of 40` has **no matching tier** | **(a)** No B12 until F13/F15 expose usage. **(b)** Display a real counter from an agreed contract. **(c)** Display the fixture | **(b)** as the contract, **(a)** now. **(c)** is prohibited | A fabricated quota is a compliance and demo risk; (b) needs both owners' data | **Yes** |
| **F14-D11** | **Account deletion and re-authentication (B13)** | **No `deleteAccount`** in `AuthService`; none in `ProfileService`; sign-out is immediate | **(a)** No deletion UI. **(b)** Add service + server-side deletion + re-auth + confirmation. **(c)** "Delete" that clears local data only | **(a)** now, **(b)** as the only legitimate path. **(c)** is prohibited: local deletion ≠ account deletion | (b) needs Firebase Auth deletion, Firestore cascade, and a policy on retained audit data | **Yes** |
| **F14-D12** | **M14 offline-copy retention** — **cross-reference: F01-D4** (§7.8.4) | No copy-on-sign-out mechanism, no retention policy | Same options as F01-D4; F14 adds only the **presentation** constraint | **Dialog only**; the copies control ships disabled or not at all | A working toggle would promise retention that does not exist | **Yes** — same gate as F01-D4 |


### 9.10.3 Register, part 3 — offline, design scope, region, export, surface shape

| ID | Decision · affected | Verified current behaviour | Options | Recommendation (not approval) | Risks · dependencies | Blocked? |
|---|---|---|---|---|---|---|
| **F14-D13** | **Offline synchronization capability (M06)** | `NWPathMonitor` only; **no queue**, no counter, no sync engine; local-first stores | **(a)** Banner message-only (today). **(b)** Build a real offline queue + sync + count. **(c)** Show a count from a placeholder | **(a)**; **(b)** is a subsystem, **(c)** is prohibited | (b) touches every store and needs conflict rules; (c) fabricates state | **Yes** for (b) |
| **F14-D14** | **Archived-light approval** — mirrors F01-D5 / F11-D13 | 4 of 9 frames have light exports (B08, M01, M02, M06); 5 were **not located**; Figma labels the page *"archived, out of scope"* | **(a)** Dark-only sign-off. **(b)** Light for all nine. **(c)** Light for the four with references | **(c)**, consistent with the project-wide policy in F01-D5 | Divergent policies across features are an audit finding | **Yes** for light evidence |
| **F14-D15** | **M03/M04 push-preview scope** | Frames `130_Push_StudyReminder` / `131_Push_QuizDue` **not located**; **no push delivery** exists | **(a)** Documentation artefacts only. **(b)** Screens to be designed. **(c)** Out of scope | **(a)** until located; a preview cannot substitute for a channel | Designing screens for a delivery mechanism that does not exist invites false claims | **Yes** |
| **F14-D16** | **Regional behaviour (B11's `Region / Currency / Week starts on`)** | Nothing hard-codes Bahrain/BHD; `Calendar.current` drives weeks; F13 owns pricing | **(a)** Locale-driven only, no UI. **(b)** A read-only row showing locale values. **(c)** Editable regional overrides | **(b)** if B11 is assigned; **(a)** is the honest baseline | (c) needs a formatting layer and an override store; wrong currency display is a financial-claim risk | **Yes** (depends on D1/D5) |
| **F14-D17** | **Data export and deletion (B12's `Export my data` / `Delete AI history`)** | No export API, no history store, no deletion path found | **(a)** Neither. **(b)** Export only (JSON of local stores). **(c)** Both, with a documented scope | **(a)** now; **(b)** is the cheaper legitimate half if a demo needs it | (c) without a server path claims more than it does; export of personal data needs a stated scope | **Yes** |
| **F14-D18** | **Settings surface shape — screens vs sections of B08** | B08 is a `List` of navigation rows; B09 is a pushed screen; B10–B13 have no route | **(a)** All as pushed screens (frame-faithful). **(b)** B09 screen + others as B08 sections. **(c)** Mixed per subject | **(a)** for B09 (already true) and **for any B10–B13 that is approved** — sections would bloat a hub that is already a list of links | (b) risks a very long B08 and duplicated scroll targets; (c) is easiest to explain but hardest to keep consistent | **Yes** |

### 9.10.4 Register summary and cross-references

| ID | Ruling needed | Blocks |
|---|---|---|
| F14-D1 | B10–B13 ownership (all four or split) | T-F14-06…09 |
| F14-D2 | Notification categories and their producers | B09's four extra switches |
| F14-D3 | App-controlled accessibility preferences | T-F14-06 |
| F14-D4 | Reminder copy localisation | nothing today |
| F14-D5 | In-app language switch | T-F14-07 |
| F14-D6 | Denial recovery route | **nothing — actionable now** |
| F14-D7 | Local vs remote notifications | T-F14-13 |
| F14-D8 | Future-dated scheduling contract | T-F14-12 |
| F14-D9 | Inbox deep links | T-F14-16 |
| F14-D10 | AI usage/entitlement display | T-F14-08 |
| F14-D11 | Account deletion + re-auth | T-F14-09 |
| F14-D12 | M14 copies control (**= F01-D4**) | T-F14-10 |
| F14-D13 | Offline sync queue | T-F14-14 |
| F14-D14 | Light sign-off (**mirrors F01-D5, F11-D13**) | light evidence |
| F14-D15 | M03/M04 scope | any push-preview claim |
| F14-D16 | Regional display | part of B11 |
| F14-D17 | Data export/deletion | part of B12 |
| F14-D18 | Screens vs sections | any B10–B13 build |

**Five tasks need no decision** (T-F14-01…05). Everything else waits on the table above.


## 9.11 F14 completion and limitations

### 9.11.1 Verified existing functionality (source at `234a398`)

| Capability | Evidence | Confidence |
|---|---|---|
| Settings hub with appearance, Account, Notifications, Subscription, Sign out | `SettingsView` (121 lines) | High |
| Appearance preference (dark default, light, system) applied at the root | `AppAppearance`, `RootView.preferredColorScheme`, shared storage key | High |
| Notification preferences with per-type toggles and wrap-aware quiet hours | `NotificationPreferences`, `NotificationPreferencesViewModel`, `FileNotificationStore` | High |
| Preferences + inbox persisted as two atomic JSON files | `FileNotificationStore` (Application Support) | High |
| Permission primer → single system prompt → status message | `NotificationPermissionView/VM`, `NotificationAuthorizer` | Medium — **no denial route** |
| Plan → reminder derivation (pending, future, capped at 10, quiet-hour filtered, stable ids) | `NotificationReminderPlanner` | High |
| Inbox grouped Today / Yesterday / Earlier, unread state, mark-read/all/delete | `NotificationsInboxView/VM` | High |
| Immediate local delivery + a demonstrable "send test reminder" | `SystemNotificationScheduler` (`trigger: nil`) | Medium — **immediate only** |
| Offline banner driven by `NWPathMonitor`, message-only | `SFOfflineBanner`, `OfflineMonitor`, `RootView` | High |
| Auth gate for the whole surface | `SignedInHomeView` (Settings/Inbox links only in the signed-in branch) | High |

### 9.11.2 Reusable source files (do not rebuild)

`NotificationStore` (+ file/in-memory conformances) · `NotificationPreferences` (wrap-aware `isQuiet`) · `StudyNotification`/`NotificationKind`/`NotificationTarget` · `NotificationAuthorizer` (+ system/in-memory) · `NotificationScheduler` (+ system/in-memory) · `NotificationReminderPlanner` · `NotificationsInboxViewModel.syncPlanReminders()` · `AppAppearance` · `SFOfflineBanner`/`OfflineMonitor` · `SettingsView`'s container-injection pattern.

### 9.11.3 Required implementation, ranked

1. **Denial recovery** (T-F14-01) — closes the handover's named dead end; no decision needed.
2. **B09 inbox row** (T-F14-02) — tiny, visible, frame-faithful.
3. **Two guard tests** (T-F14-03/04) — make the toggles and idempotence provable.
4. **M14 confirmation** — **F01's T-F01-01**, not duplicated here.
5. **Future-dated scheduling** (T-F14-12) — the largest capability gap, gated by F14-D8.
6. **B10–B13** — four candidate screens, all gated by F14-D1.

### 9.11.4 Missing or unverified

**Missing:** denial→Settings route · B10–B13 screens · future-dated triggers · cancellation/rescheduling · pending-change queue · remote push · account deletion · in-app language switch · AI usage counters · data export/deletion.
**Unverified at runtime:** permission outcomes · actual notification appearance · persistence across relaunch · RTL · AX5/VoiceOver · dark/light · the `@provisional → granted` mapping.

### 9.11.5 Task position

**Immediately actionable (5):** T-F14-01 … T-F14-05. **F01/M14 (2 + 1 cross-ref):** T-F14-10, T-F14-11, plus **T-F01-01**. **Ownership-blocked (4):** T-F14-06…09. **Backend/sync-blocked (3):** T-F14-12…14. **Cross-feature (3):** T-F14-15…17. **Verification (6):** T-F14-V1…V6.

### 9.11.6 Cumulative coverage — and one discrepancy to report

| Feature | Screens / variants | Design references | Source |
|---|---|---|---|
| **F01** | **15** (A01–A10, B01–B04, M14) | **30** PNGs | §7.3 |
| **F11** | **11** (J01–J10 + J07b) | **22** PNGs | §8.3 |
| **F14** | **9** (B08–B13, M01, M02, M06) | **13** PNGs | §9.3 |
| **Total (M14 counted once, inside F01)** | **35 distinct screens/variants** | **65 PNGs** | 15+11+9 · 30+22+13 |

**Arithmetic discrepancy — identified in Phase 4, corrected in Phase 5.** §6.4 originally read *"… evidence for any of the **34** screens in scope (15 + 11 + 9, M14 counted once)"*. The parenthetical was right and the numeral was not: **15 + 11 + 9 = 35**. §6.4 now reads **35**, and the verified totals are **35 distinct screens/variants and 65 design references** (30 + 22 + 13). No other aggregate count in the report was affected — a targeted search found this single instance.

### 9.11.7 Cross-feature dependencies

F01 (session, role, M14 semantics) · F06 (plan sessions → reminders; `StudyPlanStore` injected into the inbox) · F05 (quiz due producer — absent) · F09 (group activity producer — absent) · F04/F17 (flashcard due producer — absent) · F13 (subscription row + entitlement for B12) · F15 (AI usage for B12) · F02 (offline copies referenced by M14).

### 9.11.8 Runtime, security and privacy limitations

- **Runtime:** every device behaviour in §9.9 is **NOT RUN**; a permission prompt, a banner and a relaunch are all unobserved.
- **Security:** settings are reachable only in the signed-in branch, but **no server rule was exercised**; `notificationPrefs` has no cloud counterpart in this codebase (local-first).
- **Privacy:** the inbox holds study-subject text locally; B12 would make **data-handling claims** and must not ship before F14-D10/D17 close. **Nothing** in F14 may claim deletion, export, sync or push that the code cannot perform.
- **Conditional ownership:** **B10–B13 remain documented candidates.** They are specified in full (§9.3.3–9.3.6), they are **not** authorized, and no task in §9.8.2 may start before **F14-D1**.

---

**Phase 4 status: Section 9 complete — 11 subsections, 9 screen specifications (all 20 fields), 13 of 13 design references mapped, 7 feature files + 8 core files + shared surfaces inventoried, 24 tasks in 6 classes, 18 owner decisions open, 0 runtime claims, B10–B13 documented but unauthorized.**


---

# Phase 5 · Consolidated implementation package

> **What Phases 5 adds.** Sections 10–15 consolidate — they do **not** re-specify. Every screen, file and rule is already documented in Sections 7–9; what follows links them, de-duplicates the task and decision registers, and turns them into an executable plan for a macOS Cline session.
> **No implementation occurred in this phase.** No repository file was edited, staged, committed or pushed; no Figma call was made; no PNG was exported; no branch, worktree, stash or PR was touched.

## 10. Cross-feature dependency and ownership matrix

### 10.1 Five roles, kept apart (the vocabulary the rest of this section uses)

| Role | Meaning | Evidence at `234a398` |
|---|---|---|
| **Feature implementation ownership** | Who is accountable for a feature shipping correctly | doc 02 §2.3: **M1 → F01, F11, F14**; M2 → F03/F05/F15; M3 → F06/F07/F13/F15; M4 → F02/F08/F09/F10; M5 → F04/F12/F16/F17 |
| **Repository-wide editing access** | Permission to touch any file, irrespective of ownership | `tools/check-lane.sh`: **M1 `OWNER_MODE=1`** with `ios/StudyForge/StudyForge/` + `StudyForgeTests/` in `OWNED_DIRS` (`:96–125`); **M3 `PROJECT_WIDE=1`** with the same roots in `DIRS` (`:254–275`). `.xcodeproj`/`.xcworkspace` stay refused to **both** |
| **Formal tester assignment** | Who must produce test evidence for someone else's feature | doc 02 §7: **M1 tests F03, F05, F08, F09** — and nothing else (§3.3 of this report) |
| **Team-leader review** | Reading/approving PRs and holding the architecture standard | doc 02 §2.1 + doc 12: sole merger, architecture authority — **not** a tester record |
| **Historical contribution authorship** | Who wrote code that now sits under another owner | F11 = **M2 Mohammed** (frames + 41 files + 9 tests); F02's code = M1 (ownership M4) |

**Two facts this section refuses to blur:** editing access is **not** ownership, and ownership is **not** authorship. Saleh may edit any file; he is nonetheless the **implementation owner of exactly three features**.

### 10.2 Dependency matrix — technical contract

| Source → Dependent | Files and symbols | Existing contract → required contract | Status | Blocking decision | Required tests |
|---|---|---|---|---|---|
| **F01 → F11** | `Core/Auth/UserSession.swift` (`isTutor`, `AppRole`, `plan`); `Features/Home/SignedInHomeView.swift:104`, `:555` | **Exists:** `session?.isTutor == true` gates the tutor link; `firestore.rules` `isTutor()` mirrors it. **Required:** none new — but the **server** rule must be proven, not assumed | **UI verified in source; server unverified** | none | Emulator test that a student is refused `courses`/`reviewQueue` reads |
| **F01 → F14** | `AuthService` (`signOut`), `SettingsView:107–113`, M14 frame `85:2527` | **Exists:** sign-out works, immediately. **Required:** a confirmation presentation around the same call (F01's `T-F01-01`) | **Missing confirmation** | **F01-D4** (copies control) | Manual: cancel keeps session; confirm ends it once |
| **F11 ↔ F02** | `Core/Materials/Material.swift` (fields: `id,title,courseId,source,text,pageCount,tags,createdAt`), `MaterialStore`, `backend/firestore.rules` (`visibility == 'course'`) | **Exists:** F11 reads materials to publish; **the client `Material` has NO visibility field**, and the publish flow writes only `PublishedMaterial`. **Required:** one mechanism — either set visibility on publish or drop the rule dependency | **Not connected; verified gap** | **F11-D5** | Publish → a student fixture can read it; a draft cannot |
| **F11 ↔ F03** | `Core/Summaries` (F03), `ReviewItem.kind == .summary`, `TutorReviewDrafter` (historical only) | **Exists:** a review item can *describe* a summary; **no producer**. **Required:** decide whether review items are fed by F03 output or seeded locally | **Seeded locally only** | **F11-D6** | A queue item carries the real artefact id, page and confidence |
| **F11 ↔ F05** | `Core/Quizzes` (F05), `ReviewItem.kind == .quiz`, `NotificationKind.quizDue` | **Exists:** kinds and toggles; **no producer**. **Required:** same contract as F03 | **Seeded locally only** | **F11-D6**, **F14-D2** | Quiz-due notification and review item trace to a real attempt |
| **F11 ↔ F07** | `Core/Progress/ProgressSnapshot.swift` (`TopicMastery`), `ProgressCalculator.topicMastery(_:)`; J08 (absent) | **Exists:** progress computation for the student's own dashboard. **Required:** a **taught-student** read contract for J08 | **J08 absent** | **F11-D8** | Only a taught student's mastery is readable by the tutor |

| **F11 ↔ F09** | J09 audience `.group`; `Core/Groups` (F09), `AnnouncementAudience` | **Exists:** the audience enum and row. **Required:** validate that a group id exists and the tutor may target it | **Unvalidated** | **F11-D9** (delivery), F14-D2 | Group audience refused for a group the tutor does not own |
| **F14 ↔ F06** | `Core/Planning/StudyPlan.swift` (`StudyPlan`, `StudySession`), `StudyPlanStore`; `NotificationReminderPlanner`; `NotificationsInboxViewModel.syncPlanReminders()` | **Exists:** the planner reads `plans.all().first` and derives reminders from **pending, future** sessions. **Required:** a decision on **future delivery** (there is no trigger) and on multi-plan selection | **Planner works; delivery immediate only** | **F14-D8** | A session at 09:00 produces one reminder row, no duplicate, no quiet-hour row |
| **F14 ↔ F05** | `NotificationKind.quizDue`, `NotificationPreferences.quizDue` | **Exists:** the kind and the toggle. **Required:** a producer | **No producer** | **F14-D2** | Toggle off ⇒ no quiz-due notification; on ⇒ one per due quiz |
| **F14 ↔ F09** | `NotificationKind.groupActivity`, `groupActivity` preference | **Exists:** kind + toggle. **Required:** producer | **No producer** | **F14-D2** | Same shape as F05 |
| **F14 ↔ F13** | `Core/Payments/PaymentCatalogue.swift` (per-plan entitlements), `SubscriptionStore`, `SubscriptionPlan.dailyAIGenerationLimit`; B12 counters | **Exists:** entitlement data and plan limits. **Required:** a read contract for a **real usage counter** | **No counter** | **F14-D10** | The displayed limit equals `dailyAIGenerationLimit`, never `40` |
| **F14 ↔ F15** | `Core/Coach` (`RetrievalService`, `CoachPlanningService`, `CoachStore`); AI usage | **Exists:** the companion's services. **Required:** usage/engine facts for B12 | **Not connected** | **F14-D10**, F14-D17 | "Where AI runs" matches the router's actual behaviour |
| **F14 ↔ F02** | `MaterialStore` (local files), M14's "Keep offline copies" | **Exists:** per-store local JSON; **no copy/retention mechanism**. **Required:** either a retention capability or the control stays absent | **Not implemented** | **F01-D4 / F14-D12** | No toggle that promises retention |
| **F11 → F14** | "Notify students" on publish (`PublishedMaterial.notifiesStudents`), `NotificationKind` | **Exists:** a stored flag; **no delivery**. **Required:** honest copy, and a channel only if F14-D7/D8 approve one | **Not connected** | **F11-D9**, **F14-D7** | Publish with notify ⇒ no "students were notified" claim |
| **F01 ↔ F13** | `UserSession.plan`, `SubscriptionPlan`; B08 subscription row → `ManageSubscriptionView` | **Exists:** plan is read from claims; the row navigates. **Required:** none for F01 | **Connected** | — | Plan changes arrive only through the server |


### 10.3 Responsibility matrix — who owns what across each boundary

| Dependency | Data owner | Implementation owner | Integration responsibility | Security / privacy requirement |
|---|---|---|---|---|
| F01 → F11 | `Core/Auth` claims (**F01**) | F11 gating: **F11** | F11 must **not** grant a role; F01 must not gate a tutor screen | Server claim is the only source of privilege |
| F01 → F14 (M14) | Session (**F01**) | Semantics **F01**; presentation **F14** | F14 adds the dialog; F01 owns what sign-out *means* | Destructive action needs confirmation; no session caching in Settings |
| F11 ↔ F02 | `materials/{id}` (**F02**) | F11 publish flow | Agree one visibility mechanism before coding | A draft must be unreadable by students |
| F11 ↔ F03 / F05 | Artefacts (**F03/F05**) | Review gate **F11** | Producers supply id, page/section, confidence | Students must not read unapproved content |
| F11 ↔ F07 | `topicMastery` (**F05/F07**) | J08 screen **F11** | F07 supplies a taught-student read; F11 supplies the aggregate-first copy | Tutor sees only taught students; no cross-cohort comparison |
| F11 ↔ F09 | Group membership (**F09**) | Announcement audience **F11** | Validate target ownership | An individual target must be enrolled |
| F14 ↔ F06 | `studyPlans` (**F06**) | Reminder derivation **F14** | F06 owns the sessions; F14 reads them | No delivery claim without a channel |
| F14 ↔ F05 / F09 | Quiz attempts / group events (**F05/F09**) | Notification kinds **F14** | Each owner supplies a producer | Quiet hours and preferences must be honoured by the producer |
| F14 ↔ F13 / F15 | Entitlement (**F13**), usage (**F15**) | B12 display (**unassigned**) | F14 displays only | Never show a fabricated quota |
| F14 ↔ F02 | Local material files (**F02**) | Offline-copy retention (**nobody yet**) | Do not claim retention | Deletion must not silently destroy student work |
| F01 ↔ F13 | Plan claim (**F13** writes; F01 reads) | — | F01 reads `plan` only | Client never writes `plan` |

### 10.4 Ownership verification (checked against doc 02 §2.3, §7 and `tools/check-lane.sh`)

| Claim | Verified? | Evidence |
|---|---|---|
| Saleh implements **F01, F11, F14** | **Yes** | doc 02 §2.3 groups M-A (F01+F14) and M-G (F11) |
| Saleh is the **formal tester** of **F03, F05, F08, F09** and nothing else | **Yes** | doc 02 §7; §3.3 of this report records the cross-check column as *not* an assignment |
| Saleh + Tasbeeh hold **repository-wide editing access** | **Yes — enforced in tooling** | `check-lane.sh` M1 `OWNER_MODE=1` with `ios/` roots in `OWNED_DIRS`; M3 `PROJECT_WIDE=1` with the same roots in `DIRS` |
| `.xcodeproj`/`.xcworkspace` remain **refused** to both | **Yes** | `check-lane.sh` refusal rules; `ios/` paths deliberately do not start at `ios/StudyForge/` root |
| Saleh is the **sole merger** | **Yes** | doc 02 §2.1; doc 12 §3.1 (owner exempt from admin enforcement, still PR-gated for everyone else) |
| **No implementation work is reassigned** to Saleh by ownership of the repository | **Yes — and this report assigns none** | §7–§9 cover only F01/F11/F14; F02/F03/F05/F06/F07/F09/F13/F15 appear solely as dependencies or test subjects |

**One residual policy observation, recorded but not acted on:** editing access is *tooling-enforced locally*; **GitHub-side rights are separate** (neither `OWNER_MODE` nor `PROJECT_WIDE` grants a push, review or merge). That is a deliberate design in doc 02 §2.1, not a defect — it means the grant cannot be used to bypass review.

### 10.5 What this matrix deliberately does not do

- It does **not** assign any other member's implementation work to Saleh.
- It does **not** create a shared service to satisfy a boundary: every arrow above is satisfied by data or a protocol that already exists, except where a decision is pending.
- It does **not** treat the cross-check column in doc 02 §7 as a tester duty.
- It does **not** treat M2's historical F11 code as Saleh's authorship.


## 11. Consolidated owner decision register

### 11.1 How the identifiers reconcile

Three registers existed: **F01 `D1–D5`** (§7.4/§7.8.4), **F11 `D-1…D-13`** (§8.9) and **F14 `F14-D1…D18`** (§9.10). They were written per feature and used different punctuation, so a reader could not tell whether `D-3` and `F14-D3` were the same decision. This section fixes the naming **without rewriting the originals**:

- **Feature-local decisions** take a feature prefix: `F01-Dn`, `F11-Dn`, `F14-Dn`.
- **Decisions that span features** take `SHARED-Dn` with **one authoritative record** and cross-references.
- **Every original identifier maps** to exactly one consolidated ID (table below). Original IDs remain valid everywhere they were already cited.

| Consolidation | Original references | Authoritative record |
|---|---|---|
| `F01-D1` | F01 `D1` (§7.4.1, §7.8.4) | F01 |
| `F01-D2` | F01 `D2` | F01 |
| `F01-D3` | F01 `D3` | F01 |
| `SHARED-D2` (M14 copies) | **F01 `D4`** = **F14-D12** | **F01** (F14 supplies presentation only) |
| `SHARED-D1` (light scope) | **F01 `D5`** = **F11 `D-13`** = **F14-D14** | **F01** (project-wide policy; features inherit) |
| `F11-D1` … `F11-D12` | F11 `D-1` … `D-12` | F11 |
| `SHARED-D1` | (as above, includes F11 `D-13`) | F01 |
| `F11-D3` (enrolment authorization) | F11 `D-3` | F11, **with `backend/firestore.rules` owner** |
| `SHARED-D3` (notification delivery) | **F11 `D-9`** = **F14-D7** + **F14-D8** | **F14** (delivery owner); F11 inherits the copy rule |
| `SHARED-D4` (localisation architecture) | **F11 `D-11`** = constraint behind **F14-D5** | **F11** for catalogue consolidation; **F14** for switch scope |
| `F14-D1` … `F14-D11`, `F14-D13`, `F14-D15` … `F14-D18` | F14 originals | F14 |
| *(closed — no decision)* | F01 role model (§7.4.6), F11 rejection rule (§8.5.11) | Already ruled: no role step; reason mandatory |

**Counting:** **35 consolidated decision records, all pending** = F01 **3** (D1–D3) + F11 **12** (D1–D12) + F14 **16** (D1–D11, D13, D15–D18) + **4** shared (SHARED-D1…D4). The four shared records are **additional canonical entries, not duplicates inside the feature totals**: five original entries were *moved out of* their feature registers into them — F01 `D4` + F14-D12 → `SHARED-D2`; F01 `D5` + F11 `D-13` + F14-D14 → `SHARED-D1`; F11 `D-9` → `SHARED-D3`; F11 `D-11` → `SHARED-D4`. That is why F01 shows 3 (of 5), F11 shows 12 (of 13) and F14 shows 16 (of 18). F14-D7/D8 (delivery, scheduling) and F11-D11 / F14-D5 (localisation) are retained as **feature-specific consequences** cross-referenced from SHARED-D3/D4, not merged away. Check: 5 + 13 + 18 = 36 originals − 5 moved out + 4 shared records = **35**.

### 11.2 Register — F01 (3 open)

| ID | Original refs | Decision · maker | Affects | Verified now | Options → recommendation (not approval) | Risks · deps | Tasks · blocked |
|---|---|---|---|---|---|---|---|
| **F01-D1** | `D1` | **A01 splash dots** — remove from frames or add to the app · **Saleh** | J-frame `84:13`/`1:64`; `SplashView` | App shows an indicator, **no dots**; frames show three dots | (a) frames lose the dots · (b) app gains them · **(a)** — the indicator explains the wait; dots would page nothing | Dots that don't page are a worse defect than an absent decoration | T-F01-02 · **docs only** |
| **F01-D2** | `D2` | **A04 privacy wording** — one policy, "data" vs "material", cloud claim · **Saleh** | `onboarding.privacy.*` both catalogues; `AIRouter` | Body says files are *"never uploaded"*; claim 2 admits cloud fallback; light frame adds a third variant | (a) rewrite to match the router · (b) change routing to match copy · **(a)** | A compliance claim the code contradicts; needs `Core/AI` facts | T-F01-B2 · **blocked** |
| **F01-D3** | `D3` | **A05 legal documents** — when Terms/Privacy exist · **Saleh + institution** | `SignUpView` legal sentence; `auth.signUp.termsUnavailable` | Links styled but **inert**; copy says documents unavailable | (a) publish then link · (b) keep inert + note · **(a)**, it is a release blocker | (b) ships a visible false affordance | T-F01-B1 · **blocked** |


### 11.3 Register — shared decisions (4, each with one authoritative record)

| ID | Original refs | Decision · maker | Affects | Verified now | Options → recommendation | Risks · deps | Tasks · blocked |
|---|---|---|---|---|---|---|---|
| **SHARED-D1** | **F01-D5** = **F11-D-13** = **F14-D14** | **Archived-light approval** — is light a sign-off surface? · **Saleh** (one policy, project-wide) | All 65 PNGs; F01 15 light, F11 11 light, F14 4 light | Figma titles the page *"archived, out of scope"*; the app ships an **in-app appearance picker**, so Light is reachable by users; F11/F14 light frames are reference-only; 5 F14 frames have **no** light reference | (a) dark-only sign-off · (b) all light · **(c)** light for screens with a verified reference, recorded per screen | (a) leaves a user-selectable appearance unsigned; (b) asks for references that do not exist | T-F01-B5, T-F11-*, T-F14-* evidence · **blocks light evidence only** |
| **SHARED-D2** | **F01-D4** = **F14-D12** | **M14 "Keep offline copies"** — dialog only, or dialog + copies control · **Saleh** | `SettingsView` (F14 host), M14 frame `85:2527` | **No copy/retention mechanism exists** anywhere; sign-out is immediate; the control is a frame-only requirement | (a) dialog only · (b) dialog + control **disabled** · **(a)**, with (b) acceptable if the footer says it is not yet available | A working toggle would promise retention that does not exist | **T-F01-01** (not blocked), T-F14-10 (blocked) |
| **SHARED-D3** | **F11-D-9** = **F14-D7** + **F14-D8** | **Notification delivery and scheduling** — local only, or real scheduling/push · **Saleh** | J09 "Notify students"; F14 M02/M03/M04, `NotificationScheduler`, announcements | Delivery is **immediate local only** (`trigger: nil`); **no** future trigger, cancellation, FCM or token store; announcements store `sentAt`/`scheduledFor` without executing | (a) record-only + honest copy · (b) local calendar scheduling · (c) remote push · **(a) now, (b) as the next step, (c) only with a backend** | (b) needs permissions, rescheduling, cancellation-on-delete; (c) is a subsystem | T-F11-15, T-F14-12/13 · **blocked** |
| **SHARED-D4** | **F11-D-11** (catalogues) + constraint behind **F14-D5** | **Localisation architecture** — one catalogue system, and whether a language switch exists · **Saleh** | `L10n` + 2 catalogues (960×2); historical `TutorStudio.strings` (194×2); B11 | Baseline is **one** system (`check-strings.py` enforces parity); the studio adds a **second**, uncovered by that check; **no runtime language override** | (a) one system, no switch · (b) one system + real switch · **(a)** for the submission; fold any adopted string into `L10n` | (b) touches every screen's RTL, dates and bundle; a fake switch is prohibited | T-F11-09, T-F14-07 · **blocks** switch + adoption strings |

### 11.4 Register — F11 (12 open)

| ID | Original refs | Decision · maker | Affects | Verified now | Options → recommendation | Risks · deps | Tasks · blocked |
|---|---|---|---|---|---|---|---|
| **F11-D1** | `D-1` | **Canonical tutor surface** — dashboard or studio · **Saleh** | J01/J02, entry point, all Wave-1 tasks | `TutorDashboardView` is the **only** app-reachable root (`SignedInHomeView:555`); the 41-file studio has **no** non-preview caller | (a) baseline · (b) hybrid · (c) studio · **(b)** | (c) imports a singleton + second catalogue; (a) leaves J08 unwritten | T-F11-07/08/09 · **blocked** |
| **F11-D2** | `D-2` | **Historical PR #168 integration method** · **Saleh** | All 41 historical files; PR #168 | Object `c68c941` exists locally; **PR state/base unverified** | (a) leave open, re-implement selectively · (b) re-target/rebase · **(a)** | (b) rewrites shared history | adoption tasks · **blocked** |
| **F11-D3** | `D-3` | **Enrolment authorization** — narrow the rule to the owning course? · **Saleh + rules owner** | `enrollments` rule; J04/J08 | Rule: read admin/tutor/**any self**, write **any tutor** — broader than the product rule | (a) narrow + emulator test · (b) accept tutor-wide · **(a)** | A wrong rule blocks a demo; needs emulator evidence | T-F11-10 · **blocked** |
| **F11-D4** | `D-4` | **Course-code uniqueness** · **Saleh** | J03, `courses` | Required fields only; **no uniqueness check**; term ordering also missing (fixed by T-F11-01) | (a) unique per tutor · (b) global · (c) none · **(a)** | Race on read-before-write; global blocks legitimate reuse | uniqueness task · partial |

| **F11-D5** | `D-5` | **Publish ↔ F02 visibility/cohort** · **Saleh + M4 (F02)** | J05, `PublishedMaterial`, `materials` rules | `PublishedMaterial` has **no cohort**; the client `Material` has **no visibility field**, yet the rule gates student reads on `visibility == 'course'` | (a) cohort + visibility set on publish · (b) cohort only · (c) record-only · **(a)**, agreed with F02's owner | Touching F02's documents crosses an ownership line | T-F11-11/12 · **blocked** |
| **F11-D6** | `D-6` | **AI review contract + confidence + chips** · **Saleh + M2 (F03/F05)** | J06, `ReviewItem`, queue producer | Queue is **locally seeded**; `confidence` is fixture; `sourceSnippet` provenance unverified; frame shows chips, app a toggle | (a) live queue · (b) seeded, labelled · (c) adopt `TutorReviewDrafter` · **(b) now, (a) as contract** | (a) couples the demo to two features | T-F11-02 (not blocked), live-queue (blocked) |
| **F11-D7** | `D-7` | **Rejection reason model (J07b)** · **Saleh** | J07/J07b, `ReviewItem`, `L10n` | Reason mandatory in the **model**; collected **inline**; four frame reasons exist only as design; historical `TutorRejectReason` encodes them | (a) four fixed + note · (b) free text · **(c)** fixed + "Other" + note | Coarse reasons vs unstructured notes | T-F11-13 · **blocked** |
| **F11-D8** | `D-8` | **J08 progress + encouragement delivery** · **Saleh + M3 (F07)** | J08 (absent), J04 row, `TutorStudentInsights`/`TutorProgress`/`EncouragementLog` (historical) | **No J08, no roster link**; mastery data exists for the student's own dashboard; **no delivery channel** | (a) F07 contract + log-only · (b) demo fixtures · (c) defer · **(a)** | (b) invents numbers; any option risks implying delivery | T-F11-14 · **blocked** |
| **F11-D9** | `D-9` | **Announcement delivery** *(consequences recorded under **SHARED-D3**)* · **Saleh** | J09, `Announcement` | Stores `sentAt`/`scheduledFor`; **nothing sends**; individual targets **not** validated against enrolment | (a) record-only + honest copy · (b) local channel · **(a)** | Over-claiming delivery | T-F11-15 · **blocked** |
| **F11-D10** | `D-10` | **J10 export surface** · **Saleh** | J10, `GradebookExporter` | CSV engine **real and tested**; **no configuration screen**; frame footer says "design-only" about the *surface* | (a) one-tap + document · (b) build config screen · **(a)**, (b) if time | (b) adds UI over working code | T-F11-16 · **only (b) blocked** |
| **F11-D11** | `D-11` | **One copy system** *(authoritative for catalogues under **SHARED-D4**)* · **Saleh** | `L10n` vs `TutorStudio.strings` | 103 `tutor*` keys in `L10n` (parity-checked); 194×2 in the studio catalogue (**unchecked**) | (a) fold into `L10n` · (b) keep both · **(a)** | A second system is invisible to the parity gate | T-F11-09 · **blocked** |
| **F11-D12** | `D-12` | **Studio root wiring** · **Saleh** | `SignedInHomeView:555`, `TutorStudioHomeView` | Studio root has **no** non-preview caller | (a) keep dashboard · (b) swap the link · (c) DEBUG toggle · **(a)**, or (b) if F11-D1 selects studio | (b) without de-duplication leaves two copy systems live | T-F11-08 · **blocked** |

### 11.5 Register — F14 (16 open)

| ID | Original refs | Decision · maker | Affects | Verified now | Options → recommendation | Risks · deps | Tasks · blocked |
|---|---|---|---|---|---|---|---|
| **F14-D1** | `F14-D1` | **B10–B13 ownership** — F14, nobody, or split by subject · **Saleh** | B10, B11, B12, B13, `SettingsView` rows | docs/03 tag = **"−"**; screens absent; three designed rows deliberately omitted | (a) all F14 · (b) none · **(c)** split (Accessibility/Language → F14; AI/data → F12/F15; Account → F01/F13) | Split risks half-built screens; ambiguous ownership risks none | T-F14-06…09 · **blocked** |
| **F14-D2** | `F14-D2` | **Notification categories and producers** · **Saleh + F05/F09** | B09, `NotificationKind`, `NotificationPreferences` | **3** modelled, **7** in the frame; only `studyReminder` has a producer | (a) keep three · (b) fields without producers · **(c)** field + producer per kind | (b) is a decorative switch | T-F14-15 · **blocked** |
| **F14-D3** | `F14-D3` | **App-controlled accessibility prefs (B10)** · **Saleh** | B10 | No preference model; app already **respects** system settings | (a) none · **(b)** dyslexia spacing + contrast + haptics only · (c) all five rows | (c) invites system-override claims | T-F14-06 · **blocked** |
| **F14-D4** | `F14-D4` | **Reminder copy language** · **Saleh** | `NotificationReminderPlanner`, inbox rows | Copy is **frozen at creation** | (a) accept frozen · (b) structured + localise at render · **(a) now** | Mixed-language inbox after a switch | docs only |
| **F14-D5** | `F14-D5` | **In-app language switch** *(constraint under **SHARED-D4**)* · **Saleh** | B11, `L10n` | System language only; **no override** | (a) none · (b) real switch + restart · (c) fake · **(a)** | (b) touches everything; (c) prohibited | T-F14-07 · **blocked** |

| **F14-D6** | `F14-D6` | **Permission denial recovery** · **Saleh** | M02 | Message only; **no Settings route** | **(a)** add an "Open Settings" action · (b) leave the message | The handover's named dead end | T-F14-01 · **not blocked** |
| **F14-D7** | `F14-D7` | **Local vs remote notifications** *(delivery row of **SHARED-D3**)* · **Saleh** | M02/M03/M04, scheduler | Local immediate only; no FCM/tokens; M03/M04 not located | (a) local-only, stated · (b) add push · (c) local now, push later · **(a) now, (c) roadmap** | (b) is a subsystem | T-F14-13 · **blocked** |
| **F14-D8** | `F14-D8` | **Reminder scheduling contract** *(scheduling row of **SHARED-D3**)* · **Saleh** | `NotificationScheduler`, planner, M01 | `trigger: nil`; **no** future trigger, **no** cancellation | (a) inbox-only · **(b)** calendar triggers + reschedule + cancel | Largest F14 capability gap | T-F14-12 · **blocked** |
| **F14-D9** | `F14-D9` | **Inbox deep links** · **Saleh** | M01, `NotificationTarget` | Target stored; **no row navigates** | (a) none · **(b)** resolve target → destination · (c) server-fed inbox | (b) couples F14 to five features | T-F14-16 · **blocked** |
| **F14-D10** | `F14-D10` | **AI usage / entitlement display** · **Saleh + M3 (F13) + M2/M3 (F15)** | B12 | Plan limits exist (15/100/`.max`); **no usage counter**; frame's "40" has no tier | (a) no B12 · **(b)** real counters via contract · (c) fixture · **(a) now** | Fabricated quota | T-F14-08 · **blocked** |
| **F14-D11** | `F14-D11` | **Account deletion + re-authentication** · **Saleh** | B13 | **No `deleteAccount`** in `AuthService` or `ProfileService` | (a) no deletion UI · **(b)** real service + server flow + re-auth · (c) local-only "delete" · **(a) now** | (c) is prohibited | T-F14-09 · **blocked** |
| **F14-D13** | `F14-D13` | **Offline synchronization** · **Saleh** | M06 | `NWPathMonitor` only; **no queue, no count** | **(a)** message-only · (b) build a queue · (c) placeholder count | (c) fabricates state | T-F14-14 · **blocked** for (b) |
| **F14-D15** | `F14-D15` | **M03/M04 scope** · **Saleh** | `130_Push_StudyReminder`, `131_Push_QuizDue` | **Not located**; no push capability | **(a)** documentation artefacts · (b) screens to design · (c) out of scope | A preview is not a channel | — · **blocked** |
| **F14-D16** | `F14-D16` | **Regional display** · **Saleh** | B11 region/currency/week-start | Nothing hard-codes Bahrain/BHD; F13 owns pricing | (a) locale-only, no UI · **(b)** read-only row from locale · (c) editable overrides | (c) risks a financial misstatement | part of B11 |
| **F14-D17** | `F14-D17` | **Data export / AI-history deletion** · **Saleh** | B12 | **No export API; no history store** | (a) neither · (b) export only · (c) both | (c) claims more than it does | part of B12 |
| **F14-D18** | `F14-D18` | **Screens vs sections** · **Saleh** | B08 and any approved B10–B13 | B08 is a list of links; B09 is a pushed screen | (a) pushed screens · (b) sections · (c) mixed · **(a)** | Sections bloat a hub that is a link list | any B10–B13 build |

### 11.6 Priority order — what Saleh should settle first

Ranked by **how much work each unlocks** and **how much risk it removes**, not by feature order:

| # | Decision | Why first | Unlocks |
|---|---|---|---|
| 1 | **F11-D1** canonical tutor surface | Gates the largest block of F11 work and every J08/J07b adoption question | T-F11-07/08/09 |
| 2 | **F11-D3** enrolment authorization | A **security** rule broader than the product claim — needs an emulator test, not a UI check | T-F11-10 |
| 3 | **F11-D5** publish ↔ F02 visibility | The flagship tutor flow is **not connected** to what students can read (and `Material` has no visibility field) | T-F11-11/12 |
| 4 | **SHARED-D2** (F01-D4) M14 copies | Small, but decides whether the defect fix ships with a control | T-F01-01 (unblocked already), T-F14-10 |
| 5 | **F01-D3** legal documents | A05 is a **release blocker**; also the cheapest to close with the institution | T-F01-B1 |
| 6 | **F01-D2** privacy wording | Two contradictory claims ship on the trust screen today | T-F01-B2 |
| 7 | **SHARED-D1** light scope | One policy that governs evidence for all 35 screens | light evidence across F01/F11/F14 |
| 8 | **F14-D1** B10–B13 ownership | Unlocks or closes four screens at once | T-F14-06…09 |
| 9 | **SHARED-D3** delivery/scheduling | The largest F14 capability gap; also governs F11's "notify students" copy | T-F11-15, T-F14-12/13 |
| 10 | **F14-D2** notification categories | Prevents four decorative switches | T-F14-15 |

**Everything below #10 can wait without blocking Wave 0 or Wave 1.**


## 12. Unified implementation roadmap

### 12.1 How to read this roadmap

Each entry names an **existing task ID**; its full field set (files to modify, exact change, preserve, acceptance, tests, commit breakdown) lives where it was defined — **§7.6** (F01), **§8.7** (F11), **§9.8** (F14). This section adds only what those tables cannot: **ordering, gates, reconciliation and status**.

| Column used below | Meaning |
|---|---|
| **Approval** | What Saleh must say before the task starts: *scope* (task + files), *decision* (a specific ID), or *none* (Wave 1 after scope approval) |
| **Evidence** | The artefact that proves the task is done (screenshot pair, test output, file dump, doc commit) |
| **Status** | `not started` · `decision-blocked` · `ready after approval` — **nothing here is "done"** |

**Wave structure is a planning frame, not a mandatory feature order.** If verification in Wave 0 changes a dependency, move the task — but never move a task *before* the decision that gates it.

### 12.2 Reconciled task count (Correction B)

The feature sections reported **12 + 16 + 24 = 52 entries**. They are **not** 52 independent coding tasks:

| Category | F01 | F11 | F14 | Total | Notes |
|---|---|---|---|---|---|
| **Actionable (no decision required)** | 7 | 6 | 5 | **18** | T-F01-01…07 · T-F11-01…06 · T-F14-01…05 |
| **Decision-blocked** | 5 | 10 | 12 | **27** | T-F01-B1…B5 · T-F11-07…16 · T-F14-06…17 |
| **Verification-only** | 0 | 0 | 6 | **6** | T-F14-V1…V6 (build, permission matrix, persistence, delivery, offline, a11y) |
| **Unique task IDs** | **12** | **16** | **23** | **51** | 18 actionable + 27 blocked + 6 verification |
| — of which **code/test** deliverable | 6 | 15 | 16 | **37** | T-F01-01, 06, B1–B4 · T-F11-01–05, 07–16 · T-F14-01–04, 06–17 |
| — of which **evidence/documentation** | 6 | 1 | 1 | **8** | T-F01-02, 03, 04, 05, 07, B5 · T-F11-06 · T-F14-05 |
| **Cross-reference entry (not a task)** | — | — | 1 | **1** | **T-F01-01** restated in F14's list; it is **F01's** task |
| **Reported entries** | **12** | **16** | **24** | **52** | matches the section totals |

**Reconciled totals:**

- **Unique task IDs: 51** = **37** code/test + **8** evidence/documentation + **6** verification-only.
- **Reported entries: 52** = 51 + the single cross-reference entry (`T-F01-01` restated in F14's list, not a second task).
- **M14 implementation tasks: exactly one — `T-F01-01`.**
- **No task renumbers, no task merges, no task reassignment.**

*Arithmetic note (corrects the earlier draft):* 18 actionable + 27 decision-blocked = **45 implementation tasks**, of which **37** deliver code or tests and **8** deliver evidence or documentation; 45 + 6 verification = **51 unique IDs**. The previous note reached 52 by counting the 8 evidence tasks inside implementation **and** again as their own row, and then subtracted the cross-reference — so its "40 implementation" double-counted them. The partitions above sum to the real totals.


### 12.3 Wave 0 — environment and evidence verification (no code)

**Goal:** know exactly where you are before you change anything. **No task below writes a file.**

| # | Step | Command / action | Pass condition |
|---|---|---|---|
| W0.1 | Verify repository access | `git remote -v` · `git rev-parse --show-toplevel` | origin = `https://github.com/SalehAbdulla/IntelligentLearningPlatform.git` |
| W0.2 | Verify branch and Git state | `git branch --show-current` · `git status --porcelain` | current branch known; untracked files enumerated, **not** silently removed |
| W0.3 | Verify local vs remote | `git fetch --dry-run` · `git status -sb` | ahead/behind shown explicitly |
| W0.4 | Verify integration baseline | `git rev-parse HEAD` · `git log --oneline -5` | HEAD compared to the handover snapshot `234a398` |
| W0.5 | Read the policies | `docs/19` §1–§5, §13 · `docs/12` §2–§5 · `CONTRIBUTING.md` | the eight golden rules and the migration policy restated in your own words |
| W0.6 | Verify author identity | `git config --local user.name` · `user.email` | `<Full Name> <studentID@student.polytechnic.bh>` (doc 12 §12) |
| W0.7 | Verify Xcode configuration | `xcodebuild -list -project ios/StudyForge/StudyForge.xcodeproj` · `xcrun simctl list devices available` | scheme and **an installed** simulator chosen from the real output |
| W0.8 | Clean build baseline | build command in §14.3 | build succeeds **or** the exact failure is recorded |
| W0.9 | Test baseline | the suite command in §14.3 | pass/fail counts quoted verbatim; failures recorded, not fixed |
| W0.10 | Review pending PRs with **authenticated** access | GitHub UI | #167/#168/#169/#170 state, base and head written down |
| W0.11 | Diff the handover against today | `git log --oneline 234a398..HEAD` | any drift listed before planning |

**Evidence:** a short `research/testing/` note with the outputs of W0.1–W0.11. **This note is the baseline every later claim is measured against.**

### 12.4 Wave 1 — immediately actionable (approval still required)

| Task | Feature | Objective | Approval | Blocking decisions | Evidence | Status |
|---|---|---|---|---|---|---|
| **T-F01-01** | F01 (F14 host) | M14 confirmation around `SettingsView.signOut()` | scope | **none** (copies control is SHARED-D2, separate) | two screenshots (dialog, cancel path) | ready after approval |
| **T-F01-06** | F01 | Guard test: sign-up sends no `role`/`plan` | scope | none | test output | ready after approval |
| **T-F11-01** | F11 | Reject a course whose term ends before it starts (+ string, + test) | scope | none | test output + screenshot of the message | ready after approval |
| **T-F11-02** | F11 | Low-confidence bulk-approve warning | scope | none | test output + dialog screenshot | ready after approval |
| **T-F11-03** | F11 | Prove a failed decision preserves the item | scope | none | test output | ready after approval |
| **T-F11-04** | F11 | Roster scoping test | scope | none | test output | ready after approval |
| **T-F11-05** | F11 | CSV escaping + empty-roster tests | scope | none | test output | ready after approval |
| **T-F11-06** | F11 | Role-gate evidence (student sees no link; push refused) | scope | none | screenshot pair + note | ready after approval |
| **T-F14-01** | F14 | Denial → iOS Settings route | scope | none | screenshots (denied, Settings opened) | ready after approval |
| **T-F14-02** | F14 | B09 "Open notification inbox" row | scope | none | screenshot | ready after approval |
| **T-F14-03** | F14 | Every toggle maps to a field (test) | scope | none | test output | ready after approval |
| **T-F14-04** | F14 | Inbox sync idempotence (test) | scope | none | test output | ready after approval |
| **T-F14-05** | F14 | Evidence pack for B08/B09/M01/M02/M06 | scope | none (device required) | screenshots + pass/fail lines | ready after approval |

**Wave 1 is 13 tasks, 7 of which are tests or evidence.** It makes three features *provable* without selecting an architecture or touching a shared contract.


### 12.5 Wave 2 — F01 (authentication correctness first)

| Task | Objective | Depends on | Approval | Evidence | Status |
|---|---|---|---|---|---|
| **T-F01-01** | M14 confirmation (shipped here, repeated from Wave 1 as the F01 focal task) | none | scope + commit | dialog screenshots in EN/AR | ready after approval |
| **T-F01-02** | Record the **F01-D1** ruling | F01-D1 decided | decision | docs commit | decision-blocked |
| **T-F01-03** | Verify A02–A04 dots vs `84:24` (verify, never rebuild) | device | scope | screenshot + note | ready after approval |
| **T-F01-04** | Record the A03 arrangement finding | device | scope | docs commit | ready after approval |
| **T-F01-05** | Verify the A06 link flow end to end | real inbox | scope | screenshots + pass/fail | ready after approval |
| **T-F01-B1** | Legal links live | **F01-D3** | decision + scope | two working links in EN/AR | decision-blocked |
| **T-F01-B2** | A04 privacy copy aligned with the router | **F01-D2** | decision + scope | screenshots | decision-blocked |
| **T-F01-B3** | M14 copies control (ship disabled or omit) | **SHARED-D2** | decision | screenshot | decision-blocked |
| **T-F01-B4** | Re-point B04 at F07's dashboard | **F07 exists** | coordination | screenshot | decision-blocked |
| **T-F01-B5** | Light sign-off for F01 | **SHARED-D1** | decision | docs commit | decision-blocked |

**Order within the wave:** T-F01-01 → the evidence set (03/04/05/07) → the decision-blocked set, one ruling at a time. **Authentication correctness comes before polish**: no A04 wording change, no legal link and no light sign-off until the session, verification and role behaviour are demonstrated.

### 12.6 Wave 3 — F11 (canonical architecture before overlapping code)

| Task | Objective | Depends on | Approval | Evidence | Status |
|---|---|---|---|---|---|
| **T-F11-08** | Rule on and record the canonical root (**F11-D1**) | F11-D1 | decision | docs commit | decision-blocked |
| **T-F11-07** | J02 as its own screen, or keep it in J01 | F11-D1 | decision + scope | screenshots | decision-blocked |
| **T-F11-09** | Selective adoption of historical types (**F11-D2**, **SHARED-D4**) | F11-D1, F11-D2, SHARED-D4 | decision + scope | diff citing `c68c941`; compiling app | decision-blocked |
| **T-F11-13** | J07b reject-reason sheet (**F11-D7**) | F11-D1 (if adopting `TutorRejectReason`) | decision + scope | sheet screenshots + failure path | decision-blocked |
| **T-F11-14** | J08 progress + roster link (**F11-D8**) | F07 read contract | decision + coordination | screenshots + taught-scope test | decision-blocked |
| **T-F11-16** | J10 surface ruling (**F11-D10**) | F11-D10 | decision | docs commit (+ screenshots if built) | partially blocked |
| **T-F11-10** | Enrolment rule narrowed + emulator test (**F11-D3**) | rules owner | decision + scope | emulator output | decision-blocked |
| **T-F11-11/12** | Publish ↔ visibility, cohort field (**F11-D5**) | F02 owner (M4) | decision + coordination | CSV/visibility evidence | decision-blocked |
| **T-F11-15** | J09 audience validation + honest copy (**SHARED-D3**) | F14 capability | decision | screenshots | decision-blocked |

**Rule for this wave:** **no new Tutor UI until F11-D1 is ruled** and **no overlapping component before the historical implementation has been evaluated** (§8.4). M2's authorship is preserved in every adopting commit.

### 12.7 Wave 4 — F14 (verified improvements, conditional candidates)

| Task | Objective | Depends on | Approval | Evidence | Status |
|---|---|---|---|---|---|
| **T-F14-01…05** | Denial route, B09 inbox row, two guard tests, evidence pack | none | scope | screenshots + test output | ready after approval |
| **T-F14-V1…V6** | Build/suites, permission matrix, persistence, delivery, offline, a11y | device | scope | evidence pack | ready after approval |
| **T-F14-06** | B10 Accessibility (app-level only) | **F14-D1**, F14-D3 | decision + scope | live-preview screenshots | decision-blocked |
| **T-F14-07** | B11 Language & region (no fake switch) | **F14-D1**, **SHARED-D4** | decision + scope | locale evidence | decision-blocked |
| **T-F14-08** | B12 AI & data (real counters only) | **F14-D1**, F14-D10, F14-D17 | decision + coordination | counter screenshots | decision-blocked |
| **T-F14-09** | B13 Account (never sign-out-as-deletion) | **F14-D1**, F14-D11 | decision + scope | screenshots | decision-blocked |
| **T-F14-10/11** | M14 copies control and copy keys | **SHARED-D2** / T-F01-01 | decision | screenshot | decision-blocked |
| **T-F14-12/13** | Future-dated scheduling / push | **SHARED-D3** | decision | device evidence | decision-blocked |
| **T-F14-14** | Offline queue (only if D13 approves) | **F14-D13** | decision | queue evidence | decision-blocked |
| **T-F14-15/16/17** | Producers, deep links, B12 contracts | F05/F09/F06/F13/F15 owners | coordination | cross-feature evidence | decision-blocked |

**B10–B13 stay conditional.** No frame authorizes a screen; **F14-D1** does.


### 12.8 Wave 5 — cross-feature integration (no duplicated services)

| Task | Contract | Partner owner | Rule | Status |
|---|---|---|---|---|
| **T-F11-10** | `enrollments` rule scoped to the owning course | rules owner | emulator test required; no UI claim substitutes | decision-blocked |
| **T-F11-11/12** | publish → material visibility + cohort | **M4 (F02)** | one mechanism, agreed in writing | decision-blocked |
| **T-F11-14** | taught-student progress read | **M3 (F07)** | aggregate-first copy must match the access | decision-blocked |
| **T-F11-15** | group audience validation | **M4 (F09)** | target must exist and be owned | decision-blocked |
| **T-F14-15** | notification producers | **M2 (F05)**, **M4 (F09)** | a producer or no switch | decision-blocked |
| **T-F14-16** | inbox deep links | F04/F05/F06/F07/F09 | unresolved targets stay non-tappable | decision-blocked |
| **T-F14-17** | B12 counters | **M3 (F13)**, **M2/M3 (F15)** | read only; never recompute entitlement | decision-blocked |
| **T-F01-B4** | B04 destination | **F07** | label stays "Go to dashboard" | decision-blocked |

**Two absolute rules for this wave:** never duplicate another feature's service to satisfy a contract, and never implement another member's feature to unblock your own. If a partner's contract is missing, the task waits — the report records the dependency instead of resolving it by force.

### 12.9 Wave 6 — final verification and academic demonstration

| Step | Scope | Artefact |
|---|---|---|
| V6.1 | Build + all affected suites (F01 20, F11 8, F14 2) | verbatim `xcodebuild` output |
| V6.2 | Functional pass per feature (F01 M1–M8, F11 M1–M26, F14 S1–S26) | pass/fail table |
| V6.3 | **Negative** scenarios per feature (F01 N1–N18, F11 N-series, F14 denial/failure rows) | pass/fail table |
| V6.4 | Security boundaries (unverified user blocked; role writes refused; enrolment scoping) | emulator output |
| V6.5 | Accessibility: AX5 + VoiceOver walk per feature | screenshots + notes |
| V6.6 | Localisation: EN + AR RTL per screen | screenshot pairs |
| V6.7 | Offline: banner, local data, no invented counts | screenshots |
| V6.8 | Appearance: dark + approved light (per SHARED-D1) | screenshot pairs |
| V6.9 | VIVA pack: 35 screens' evidence indexed by scenario ID | `research/testing/` index |

### 12.10 Implementation-ready shortlist — the first safe task

**After Wave 0 passes, run `T-F01-01` (M14 confirmation).**

| Why this one | Evidence |
|---|---|
| It needs **no** open decision (copies control is SHARED-D2, a separate question) | §11.2, §12.4 |
| It closes the only **confirmed behaviour defect** in the three features | §7.3.15, §9.4.2 |
| It touches **one file** and adds **two keys** — smallest possible blast radius | `SettingsView.swift`; both catalogues |
| It exercises the full workflow (scope → edit → build → tests → diff → commit approval) on a trivial change **before** anything risky | §14.5 |
| It does **not** touch `Core/Auth`, the store layer, or any other feature's files | §7.6.1 |

**Second and third (if the first goes cleanly):** `T-F11-01` (term ordering — one validation clause plus a test) and `T-F14-01` (denial → iOS Settings route). Both are single-screen, single-decision-free, and each produces a demonstrable improvement for the VIVA.

**What not to start first:** anything in Wave 2–5. Every one of those tasks depends on a ruling that has not been made, and starting one would either biase the decision or produce code that must later be thrown away.

### 12.11 Status vocabulary for the roadmap

| Status | Meaning |
|---|---|
| `ready after approval` | No open decision; waiting only for Saleh's scope approval |
| `decision-blocked` | An open decision in §11 must close first |
| `coordination-blocked` | Another owner's contract is missing |
| `not started` | Nothing has begun — **the state of every task at the time of writing** |

**No task in this roadmap is complete, in progress or verified.** This is a plan, not a progress report.


## 13. Unified testing and academic demonstration matrix

### 13.1 Traceability, and what is *not* repeated here

Full scenario scripts — preconditions, test data, step-by-step actions, evidence names — live in **§7.7** (F01 M1–M8, N1–N18), **§8.8** (F11 M1–M26) and **§9.9** (F14 S1–S41). This section is the **index**: one row per screen that says which scenario exercises it, which test covers it, what proves success, what proves failure, and whether any of it has been run.

**Execution status for every row: `NOT RUN`.** No build, simulator, device, permission, accessibility or RTL check was executed while writing this report. A row that says `source only` means exactly that — the behaviour was read in code, never observed.

### 13.2 F01 — 15 screens

| Screen | Requirement exercised | Task | Test file (existing → proposed) | Scenario IDs | Positive outcome | Negative outcome | Security / privacy boundary | Evidence | Status |
|---|---|---|---|---|---|---|---|---|---|
| **A01** Splash | Resolve to exactly one destination | — | none → routing unit test | F01 M1 | one destination, no wrong-branch flash | never resolves / dots that page nothing | shows no user data | 2 screenshots (dark/light) + AR | NOT RUN |
| **A02** Value prop | Dots, Skip, advance | T-F01-03 | `OnboardingTests` | F01 M2 | 3 dots track the page; Skip completes | swipe completes onboarding | — | screenshot + note | NOT RUN |
| **A03** How it works | Pipeline legibility | T-F01-04 | — | F01 M2 | four steps, legible in AR | duplicate diagram built | — | side-by-side note | NOT RUN |
| **A04** AI privacy | **One** policy stated | T-F01-B2 | — | F01 N18 | claims consistent with routing | two contradictory claims | **privacy claim accuracy** | screenshot + signed copy | NOT RUN |
| **A05** Sign up | Rules, strength, legal | T-F01-B1, T-F01-06 | `AuthViewModelTests`, `AuthInputTests`, `PasswordEvaluatorTests` | F01 M4, N4, N5 | valid submit reaches A06 | duplicate email not explained | no `role` field sent | screenshots + test output | NOT RUN |
| **A06** Verify email | Server-decided verification | T-F01-05 | `EmailVerificationTests` | F01 M5, N6, N7, N8 | advances only when server says verified | claims verified while unverified | countdown cannot be bypassed | real inbox + screenshots | NOT RUN |
| **A07** Log in | Banner vs field errors | — | `AuthViewModelTests`, `AuthErrorMappingTests` | F01 M3, N1, N2, N3 | one banner, one request | credentials error on a field | no enumeration | screenshots + AR | NOT RUN |
| **A08** Forgot password | Identical confirmation | — | `AuthServiceTests` | F01 M8, N9, N10 | same copy for known/unknown | different wording leaks existence | **anti-enumeration** | screenshots (known + unknown) | NOT RUN |
| **A09** Reset confirm | Deviation stays documented | — | — | F01 M8 | hosted page works; A08 says so | in-app form appears | reset off-device | note | NOT RUN |
| **A10** Role select | No client role choice | — | `CustomClaimsTests` | F01 N17 | roles come from claims | a role picker ships | **privilege boundary** | emulator test (pending) | NOT RUN |
| **B01** Academic | Free text + minimums | — | `ProfileSetupAcademicTests` | F01 M6, N11, N12 | free text saves as typed | catalogue-only rejection | writes allowlisted fields | screenshots | NOT RUN |
| **B02** Learning style | One choice, F03 contract | — | `ProfileSetupLearningStyleTests` | F01 M6, N13 | value appears in B04 and F03 | style F03 cannot read | — | screenshots | NOT RUN |
| **B03** Study goals | 1–40 h, grade, F06 contract | — | `ProfileSetupStudyGoalsTests` | F01 M6, N14 | persisted, clamp works | exam-date control appears | — | screenshots | NOT RUN |
| **B04** Complete | Echo answers, destination | T-F01-B4 | `ProfileSetupCompleteTests` | F01 M6 | summary matches every step | re-derives defaults | own profile only | screenshots | NOT RUN |
| **M14** Logout confirm | Cancel keeps session | **T-F01-01** | none → proposed | F01 M7, N15 | dialog appears; Cancel keeps session | **one tap signs out** | destructive action | screenshots | NOT RUN |


### 13.3 F11 — 11 screens/variants

| Screen | Requirement exercised | Task | Test file (existing) | Scenario ID | Positive outcome | Negative outcome | Security / privacy boundary | Evidence | Status |
|---|---|---|---|---|---|---|---|---|---|
| **J01** | KPIs + badge + role gate | T-F11-06 | `TutorDashboardViewModelTests` | F11 M1–M4 | four KPIs match the store | student reaches the surface | `isTutor` gate; rules unverified | screenshots (tutor + student) | NOT RUN |
| **J02** | Course scoping + archive | T-F11-07 | `TutorDashboardViewModelTests` | F11 M4 | own courses only, reversible archive | another tutor's course appears | course ownership | screenshots | NOT RUN |
| **J03** | Name/code/term validation | **T-F11-01** | `CourseEditorViewModelTests` | F11 M5–M7 | end-before-start rejected | impossible term saved | `tutorUid` from session | screenshots + test | NOT RUN |
| **J04** | Roster scoping + invite | T-F11-04 | `CourseDetailViewModelTests` | F11 M8–M10 | exactly the course's students | course B's students shown | `enrollments` rule broader than product (**F11-D3**) | screenshots + test | NOT RUN |
| **J05** | Publish / schedule / notify | T-F11-11/12 | `CourseDetailViewModelTests` | F11 M11–M15 | draft hidden until publish | draft visible to students | visibility link **missing** | screenshots + model dump | NOT RUN |
| **J06** | Pending queue + filter + bulk | **T-F11-02** | `ReviewWorkflowViewModelTests` | F11 M16–M20 | filter narrows; bulk removes exactly those | approves filtered-out items | confidence never hidden | screenshots + test | NOT RUN |
| **J07** | Three decisions + failure path | T-F11-03 | `ReviewItemTests`, `ReviewWorkflowViewModelTests` | F11 M21–M25 | reject needs a reason; failure keeps item | item lost on failed write | reason is the audit record | screenshots + dump | NOT RUN |
| **J07b** | Reason sheet (absent) | **T-F11-13** | none → proposed | F11 M26 | reason required, item preserved | **failed rejection drops the item** | rejection never deletes source | screenshots ×2 | NOT RUN |
| **J08** | Taught-student progress (absent) | **T-F11-14** | none | F11 M27–M29 | only taught students | out-of-course student | aggregate-first copy must match access | screenshots + scope test | NOT RUN |
| **J09** | Audience + honest delivery | **T-F11-15** | `AnnouncementComposeViewModelTests` | F11 M30–M33 | one send, no duplicate | un-enrolled individual accepted | `visibility` derived from audience | screenshots + store dump | NOT RUN |
| **J10** | CSV scope + escaping | **T-F11-05** | `GradebookExporterTests` | F11 M34–M36 | comma name in one field; header-only empty | other course's students exported | personal data leaves by tutor action | CSV + spreadsheet screenshot | NOT RUN |

### 13.4 F14 — 9 candidate screens

| Screen | Requirement exercised | Task | Test file (existing) | Scenario ID | Positive outcome | Negative outcome | Security / privacy boundary | Evidence | Status |
|---|---|---|---|---|---|---|---|---|---|
| **B08** | Five live rows, appearance persists | T-F14-05 | none → proposed value test | F14 S1–S2 | rows work; theme persists | inert row; theme resets | sign-out = M14 (F01) | screenshots ×2 | NOT RUN |
| **B09** | Toggles persist; quiet hours | **T-F14-03** | `NotificationStoreTests`, `NotificationViewModelTests` | F14 S3–S6 | toggles survive relaunch | decorative switch | per-device preferences | screenshot + file dump | NOT RUN |
| **B10** | *candidate* — app-only prefs | **F14-D1**, T-F14-06 | none | — | (if built) app-only changes | claims a system change | conditional ownership | — | **not testable — screen absent** |
| **B11** | *candidate* — no fake switch | **F14-D1/D5**, T-F14-07 | `L10nTests` (parity) | — | (if built) locale-driven values | fake switch | conditional | — | **not testable — screen absent** |
| **B12** | *candidate* — real counters | **F14-D1/D10/D17**, T-F14-08 | none | — | (if built) real usage | fabricated `15 of 40` | data-handling claims | — | **not testable — screen absent** |
| **B13** | *candidate* — no deletion claim | **F14-D1/D11**, T-F14-09 | `CustomClaimsTests` | — | (if built) sign-out via M14 | sign-out presented as deletion | irreversible action | — | **not testable — screen absent** |
| **M01** | Grouping, unread, idempotence | **T-F14-04** | `NotificationViewModelTests` | F14 S7–S15 | one row per session after 3 opens | duplicates accumulate | student's own data | screenshots + dump | NOT RUN |
| **M02** | Primer → prompt → recovery | **T-F14-01** | `NotificationViewModelTests` | F14 S16–S22 | denied reaches iOS Settings | dead end (today) | one-prompt rule | screenshots ×3 | NOT RUN |
| **M06** | Banner only when offline, no count | T-F14-05 | none | F14 S27–S32 | appears/disappears; no number | invented sync count | no false capability claim | screenshot pair | NOT RUN |

**Coverage: 35 of 35 documented screens/variants indexed · 4 of them (B10–B13) are untestable because the screens do not exist · 31 are testable today, none executed.**


### 13.5 Cross-cutting scenario classes (apply to every feature)

| Class | What it proves | Where the script lives | Status |
|---|---|---|---|
| Authentication success / failure | session boundaries | §7.7.3 M1–M8, §7.7.4 N1–N18 | NOT RUN |
| Invalid input | field-level validation | §7.7.4 N2, N4, N11, N14 | NOT RUN |
| Role restrictions | tutor surface refused to students; no client role write | §7.7.5, §8.8.3 M1 | NOT RUN |
| Session restoration | no log-in flash; sign-out clears profile state | T-F01-07 | NOT RUN |
| Logout confirmation + cancellation | M14 both paths | §7.7.3 M7, §7.7.4 N15 | NOT RUN |
| Tutor course + roster authorization | ownership scoping | §8.8.3–§8.8.4 | NOT RUN |
| AI review approve / edit / reject | three decisions + failure preservation | §8.8.6 M21–M26 | NOT RUN |
| Material publication | draft hidden until publish | §8.8.5 M11–M15 | NOT RUN |
| Student-progress privacy | taught students only | §8.8.7 M27–M29 | NOT RUN |
| Announcements | audience + honest delivery | §8.8.7 M30–M33 | NOT RUN |
| Gradebook export | scope + RFC 4180 | §8.8.7 M34–M36 | NOT RUN |
| Notification permission states | not determined / granted / denied | §9.9.5 S16–S22 | NOT RUN |
| Reminder scheduling + cancellation | the missing trigger path is demonstrated, not claimed | §9.9.6 S23–S26 | NOT RUN |
| Settings persistence | relaunch proof | §9.9.3 S3–S5 | NOT RUN |
| Offline behaviour | banner + local data + no count | §9.9.7 S27–S32 | NOT RUN |
| Arabic RTL | every screen mirrors | §7.7.6, §8.8.9, §9.9.8 S36 | NOT RUN |
| English localisation | no raw keys, no invented copy | same rows | NOT RUN |
| Dynamic Type AX5 | nothing truncated, actions reachable | same rows | NOT RUN |
| VoiceOver | reading order, labels, combined elements | same rows | NOT RUN |
| Dark + approved light | tokens only, contrast holds | same rows, gated by **SHARED-D1** | NOT RUN |

### 13.6 Figma demonstration versus running-app verification

| Kind of demo | What it proves | What it does **not** prove |
|---|---|---|
| **Figma prototype walk** (frames `84:13`…`85:2527`, `950:294`…`1739:215`, `85:365`…`936:1357`) | the **design** exists and is navigable | that the app behaves that way. Frame fixtures (`124 Students`, `12 items await AI review`, `15 of 40 generations`, `3 changes will sync`) are **design data** |
| **Running-app demonstration** | the implementation behaves | nothing about a screen that has no implementation (J08, J07b, B10–B13) |
| **Emulator rules test** | server authorization | nothing about UI behaviour |

**VIVA rule:** never present a Figma frame as evidence that a feature works, and never present a screenshot of a seeded fixture as a quota, a count or a sync state.

### 13.7 Definition of Done — per task and per feature

**Every implementation task is done when all seven hold:**

1. The **scope approved** by Saleh matches the diff exactly — no unrelated edits.
2. The build for scheme `StudyForge` succeeds on the destination chosen in Wave 0.
3. The **affected suites** pass, output quoted verbatim.
4. `python3 tools/check-strings.py` and `bash tools/check-tokens.sh` pass.
5. The **positive and negative** scenarios for the touched screen are both demonstrated.
6. The exact diff and a changes report are produced **before** any commit.
7. Commit approval, push approval and PR approval were granted **separately**.

**A feature (F01 / F11 / F14) is done when, in addition:**

| # | Condition |
|---|---|
| 1 | Every in-scope screen has a **pass** and a **fail** scenario on device |
| 2 | Arabic RTL verified on every screen |
| 3 | AX5 walked with VoiceOver on every screen |
| 4 | Dark and (per **SHARED-D1**) approved light verified |
| 5 | Offline behaviour demonstrated where the screen touches data |
| 6 | Security boundaries attempted against the **emulator**, not just the UI |
| 7 | Screenshots filed in `research/testing/` with scenario IDs |
| 8 | The handover file updated where behaviour differs from the specification |
| 9 | No open decision remains **for a screen that ships** |

**Nothing in this report satisfies any of these conditions yet.** The checklists exist so a macOS session can prove them one screen at a time.


## 14. macOS, Xcode and Git execution guide

### 14.1 The handover snapshot — what it is and is not

| Item | Value |
|---|---|
| Repository | `IntelligentLearningPlatform` (`https://github.com/SalehAbdulla/IntelligentLearningPlatform.git`) |
| Branch referenced throughout | `feat/ios-native-polish` |
| Snapshot commit | `234a3986718e036be4d4e3c6fc6c7698bc63c16d` — *"docs(F01): update M1 handover index"* |
| Existing PR | **#167** (relationship described by the task brief; **its live state was never verified** — see §14.4) |

**What the snapshot is:** a fixed reference so every file path, line number and symbol in Sections 7–9 can be re-checked. **What it is not:** a guarantee that `develop`, `main`, or `feat/ios-native-polish` are in that state today, or that the snapshot is the right base for new work.

**Therefore Wave 0 requires you to compare, not assume:** `git log --oneline 234a398..origin/feat/ios-native-polish` and `git log --oneline 234a398..origin/develop`. If commits have landed, the file references in this report may still be valid but the **integration baseline has moved**, and the base branch decision is yours.

### 14.2 Project, scheme and destinations — all discovered, never assumed

| Item | Verified value |
|---|---|
| Xcode project | `ios/StudyForge/StudyForge.xcodeproj` (no workspace in the repository root) |
| Shared scheme | **`StudyForge`** — `ios/StudyForge/StudyForge.xcodeproj/xcshareddata/xcschemes/StudyForge.xcscheme` |
| Test target | `StudyForgeTests` (`ios/StudyForge/StudyForgeTests/`) |
| Bundle identifier | `com.studyforge.app` (used by `tools/run-ios.sh`) |
| StoreKit config | `ios/StudyForge/StudyForge.storekit` |
| CI runner image | `macos-26` (`.github/workflows/ios.yml`) — chosen for the iOS 26 SDK |

**Discover your own environment first** — do not copy a simulator name from a document:

```bash
xcodebuild -version
xcodebuild -showsdks | grep -i ios
xcrun simctl list devices available      # pick an installed iPhone, note its UDID
xcrun simctl list runtimes | grep -i ios
xcodebuild -list -project ios/StudyForge/StudyForge.xcodeproj   # confirms the StudyForge scheme
```

**Why the UDID and not the name:** the repository's own CI comment records that a name such as "iPhone 17" exists on several runtimes and `xcodebuild -destination` rejects the ambiguity. The workflow therefore resolves a **UDID**; do the same.

### 14.3 Verified commands

```bash
# 1. Packages (first run is slow: Firebase pulls ~13 packages including binary frameworks)
xcodebuild -resolvePackageDependencies \
  -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge

# 2. Build — the CI form (no signing, simulator SDK)
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj \
  -scheme StudyForge \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build

# 3. Test — the CI form, on a simulator you discovered above
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj \
  -scheme StudyForge \
  -destination "id=<YOUR-SIMULATOR-UDID>" \
  CODE_SIGNING_ALLOWED=NO test

# 4. One suite at a time (the form used by §7.7.2, §8.8.2, §9.9.2)
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
  -destination "id=<UDID>" CODE_SIGNING_ALLOWED=NO test \
  -only-testing:StudyForgeTests/NotificationStoreTests

# 5. Repository static gates (exactly what CI runs)
python3 tools/verify-docs.py
python3 tools/check-strings.py
bash tools/check-tokens.sh

# 6. Build, install and launch on the simulator (repo script)
bash tools/run-ios.sh                  # default simulator name is the script's, not a requirement
bash tools/run-ios.sh "<Your iPhone>"  # or pass one you discovered

# 7. Device run (needs a signing team; see the script's header)
bash tools/run-device.sh
```

**If `xcodebuild` reports "Unable to find a device matching…"**: run command 3 from §14.2 and use a UDID from the output. **Do not** hard-code a name from this report — none is asserted.


### 14.4 CI, branch protection and the PR landscape

| Item | Verified detail |
|---|---|
| Workflow file | `.github/workflows/ios.yml` — two jobs: **`Repo checks`** (ubuntu) and **`iOS build and test`** (`macos-26`) |
| Triggers | `pull_request` → `develop`, `main`; `push` → `develop`, `main`, `feat/**`, `fix/**`, `docs/**`, `chore/**`, `release/**`, `hotfix/**`; plus `workflow_dispatch` |
| `Repo checks` steps | `tools/check-commits.sh` (identity, message, lane — judged with the **base branch's** rules) · `tools/verify-docs.py` · `tools/check-strings.py` · `tools/check-tokens.sh` · `backend/functions` `npm test` · `tools/check-release.sh` |
| `iOS build and test` steps | resolve packages → discover simulator **UDID** → build (`generic/platform=iOS Simulator`, `CODE_SIGNING_ALLOWED=NO`) → test → summary → upload `xcodebuild-log` artifact |
| Required on `develop` (doc 12 §3.1) | **1 approval from any member** + **both checks green**; force-push and branch deletion blocked; `enforce_admins` **off** (owner hotpath) |
| Required on `main` | PR required; no approvals enforced; merge from `develop` only |

**Consequence for a macOS session:** a green local build is necessary but **not sufficient** — pushing a branch triggers CI on `feat/**`, so the branch you push must pass `Repo checks` too (which validates commit identity, message format and lane).

**The PR landscape — relationships only, status unverified:**

| PR | What this report says about it | What it does **not** say |
|---|---|---|
| **#167** | Recorded in every phase header as the published handover PR for the snapshot | Whether it is open, merged or closed; its base or head |
| **#168** | Holds M2's historical F11 studio (41 files, 9 tests) at `c68c941` — **object inspected locally** | Its live state, mergeability or base branch |
| **#169** | Referenced by the handover index as containing **existing flashcard code that must be assessed, not rebuilt** (F04) | Nothing further — not inspected here |
| **#170** | Recorded only as part of the "base branch and de-stacking" question (§6.6) | Nothing further |

**Rule:** every PR claim in this report is **documentation-derived and unverified**. Confirm all four with authenticated access in Wave 0 before planning any integration, and **do not** cherry-pick, rebase, retarget, force-push or merge historical work — Saleh decides that explicitly.

### 14.5 The approved execution workflow (eleven gates)

| # | Step | Saleh's decision | Cline must not |
|---|---|---|---|
| 1 | **Read-only preflight** — repo, branch, worktree, identity, Xcode, baseline build/test | — | edit, stage, switch branch, create a worktree |
| 2 | **Proposed scope** — the task ID and the exact file list | reads it | widen the list silently |
| 3 | **Explicit approval to implement** | approves | start early "because it's small" |
| 4 | **Scoped implementation** — one task | — | touch unrelated files, reformat, rename |
| 5 | **Build, tests, repository checks** | sees verbatim output | summarise a failure as a pass |
| 6 | **Exact diff + changes report + limitations** | reads it | claim a check it did not run |
| 7 | **Explicit approval before local commits** | approves | commit before the gate |
| 8 | **Granular commits** — one file per commit where separable, Conventional Commits, correct identity | — | squash unrelated changes, use `update`/`fix stuff` |
| 9 | **Separate explicit approval before push** | approves | push to `develop`/`main` |
| 10 | **Separate explicit approval before PR creation or modification** | approves | open a PR unasked, retarget, or edit #168–#170 |
| 11 | **Review and merge by Saleh** | merges | merge, rebase, or enable auto-merge |

**Saleh is the owner and team lead; that never authorises an agent to mutate Git.** Role is not permission: each of gates 3, 7, 9 and 10 is a separate instruction from him.

### 14.6 Identity, paths and platform differences

```bash
# Set repo-locally BEFORE the first commit (doc 12 §12)
git config --local user.name  "Saleh Abdulla"
git config --local user.email "202300540@student.polytechnic.bh"
git config --local --get user.name && git config --local --get user.email
```

| Concern | Correct on macOS | Must not be reused |
|---|---|---|
| Paths | repository-relative (`ios/StudyForge/StudyForge/…`) | any Windows absolute path (`C:\Users\…`) |
| Temporary artefacts | `$TMPDIR` | a Windows temp folder (the system TEMP directory) |
| Author identity | Saleh's own repo-local config (above) | another member's name, email or `OWNER_MODE` environment |
| Stash/worktree | neither created nor touched by this handover | any pre-existing stash or worktree in a clone - they belong to other work |
| Line endings | Git's configured `autocrlf` per checkout | committing CRLF churn |

### 14.7 Known limitations of the environment (with evidence)

1. **No runtime evidence exists** for F01, F11 or F14 at `234a398` — every status in this report is source inspection (§6.4).
2. **One recorded failing test elsewhere**: the F15 engine suite carries a **recorded failure** that this work neither caused nor fixed (§6.4). A red full run may be that, not your change — read the log before assuming.
3. **Simulator names drift**: the CI comment records the "iPhone 17 on several runtimes" ambiguity. Use a UDID.
4. **StoreKit/Tap and Firebase** are not configured on a fresh clone: the app runs against local stores and `MockAuthService` unless a project is configured (`AppContainer.firebaseSource`), so **authentication and payment flows are not device-verifiable without configuration**.
5. **The two static gates are the only automated documentation checks**; neither covers the historical `TutorStudio.strings` catalogue (§9.2.5).


## 15. Final handover and implementation starting guide

### 15.1 Read this much, in this order

| Order | Read | Why | Time |
|---|---|---|---|
| 1 | **§15** (this section) | the map, the checklist and the first task | 5 min |
| 2 | **§1.4** evidence vocabulary | so no sentence is misread as runtime proof | 2 min |
| 3 | **§2.2–§2.4** snapshot, worktree, branch rules | so you never work on the wrong base | 3 min |
| 4 | **§14.1–§14.5** environment and the eleven gates | so the first command is right | 5 min |
| 5 | **§11.6** priority decisions | so you know what is blocked before you plan | 3 min |
| 6 | the feature section for your task only | §7 (F01), §8 (F11) or §9 (F14) | as needed |

**Do not read the whole report per task.** It is a reference, not a briefing. Sections 10–13 are indexes to the feature sections; Sections 7–9 hold the detail.

### 15.2 Which sections serve which feature

| Need | F01 | F11 | F14 |
|---|---|---|---|
| Requirements | §7.1 | §8.1 | §9.1 |
| File inventory | §7.2 | §8.2 | §9.2 |
| Screens (20 fields each) | §7.3 | §8.3 | §9.3 |
| Architecture mapping | §7.5 | §8.6 | §9.7 |
| Decisions | §11.2 | §11.4 | §11.5 |
| Tasks | §7.6 | §8.7 | §9.8 |
| Tests | §7.7 | §8.8 | §9.9 |
| Historical work | — (no historical PR) | **§8.4** | — |
| Boundaries | §9.4 (M14) | §10.2 | §10.2, §9.4 |

### 15.3 Report navigation table

| § | Heading | Kind |
|---|---|---|
| 0 | Report map and build status | index |
| 1 | Executive summary and report purpose | orientation |
| 2 | Repository access, published snapshot and branch instructions | orientation |
| 3 | Saleh's ownership, testing responsibilities and team-lead duties | ownership |
| 4 | Authoritative documentation and GitHub reference index | reference |
| 5 | Feature-based MVVM architecture and implementation rules | standard |
| 6 | Overall current implementation status and scope boundaries | status |
| **7** | **F01** — requirements · inventory · 15 screens · decisions · mapping · tasks · tests · completion | feature |
| **8** | **F11** — requirements · inventory · 11 screens · **historical Studio** · rules · mapping · tasks · tests · decisions · completion | feature |
| **9** | **F14** — requirements · inventory · 9 screens · **M14 boundary** · permission/delivery · rules · mapping · tasks · tests · decisions · completion | feature |
| 10 | Cross-feature dependency and ownership matrix | consolidation |
| 11 | Consolidated owner decision register | consolidation |
| 12 | Unified implementation roadmap (Waves 0–6) | consolidation |
| 13 | Unified testing and demonstration matrix | consolidation |
| 14 | macOS, Xcode and Git execution guide | environment |
| 15 | Final handover and implementation starting guide | orientation |

### 15.4 Resolve these decisions first

The ten items in **§11.6**, in that order. Nothing in Waves 2–5 can start before its decision closes, and **no decision is closed by a recommendation** — only by Saleh writing it down (a doc edit or an explicit instruction).

### 15.5 How to select the first task

1. Complete **Wave 0** (§12.3) and record its evidence.
2. If Wave 0 shows drift from `234a398`, adjust file references before planning — do not assume a line number survived.
3. Take **`T-F01-01`** (M14 confirmation): no decision, one file, two strings, high value (§12.10).
4. Then **`T-F11-01`** and **`T-F14-01`**.
5. Only then open the decision-blocked backlog in priority order.

### 15.6 How to use the design PNGs

- They live in **`docs/design/f01/` (30)**, **`docs/design/f11/` (22)** and **`docs/design/f14/` (13)** — 65 files, 2× exports (780 × 1688), **outside the app target**.
- Each screen's §7.3/§8.3/§9.3 block names its **dark and light files**, the **frame IDs**, and a Figma link of the form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<dashed-id>`.
- **Five frames have no light reference** (B09–B13) and J01's light name was recorded only as `99_…`. Do not invent either.
- Use a PNG as a **design reference**, never as runtime evidence. Frame fixtures (`124 Students`, `15 of 40`, `3 changes will sync`) are design data.
- **No Figma call is needed** for any task in this report.

### 15.7 How to inspect historical implementations safely

```bash
# read-only object inspection — no checkout, no branch switch
git cat-file -t c68c941
git ls-tree -r --name-only c68c941 -- ios/StudyForge/StudyForge/Features/Tutor
git show c68c941:ios/StudyForge/StudyForge/Features/Tutor/TutorStudioHomeView.swift
git grep -n 'TutorStudioHomeView' c68c941 -- ios/StudyForge
```

Use `git show` / `git grep` only. **Never** `git checkout c68c941`, `git switch`, `git worktree add`, `git stash` or a rebase to "look at" the code — those change state that other work depends on.

### 15.8 How to avoid duplicate implementations

| Check before writing | Where |
|---|---|
| Does a screen already exist? | §7.2/§8.2/§9.2 inventory, then read the file |
| Does a service already do this? | §10.2 contract table; §5.4 DI rule |
| Is it in the historical tree? | §8.4.3 inventory + §8.4.4 reuse matrix |
| Is a component already in the design system? | §7.2.7 / §8.2.3 / §9.7 lists — **23 components**, all F01/F11/F14 needs covered |
| Would this create a second store/preference/copy system? | §5.13 "one source of truth" rules; §9.7.1 |


### 15.9 How to capture academic contribution evidence

| Evidence | Where it goes | Rule |
|---|---|---|
| Screenshots per scenario | `research/testing/` | file name carries the **scenario ID** (§13.2–§13.4) |
| Test output | same file as the scenario it proves | quoted **verbatim**; no summary in place of output |
| Store/CSV dumps | same | needed wherever a claim is data-shaped (persistence, scoping, escaping) |
| Sprint contribution log | `research/sprints/sprint-<N>/saleh-contribution.md` | filled **within 24 hours** of a session (doc 13 §0) |
| Commit trail | Git history | one file per commit where separable; Conventional Commits; Saleh's identity |
| Decisions | the handover's design-state section | a ruling is recorded, not remembered |
| VIVA pack | `research/testing/` index | one row per screen: scenario ID, screenshot names, pass/fail |

**Never** file a screenshot without an ID, or a "pass" without the command output that produced it.

### 15.10 How to report progress

Use this shape — it is what the report's own vocabulary expects:

```
Task: T-F01-01 · F01 · M14 confirmation
Scope approved: SettingsView.swift + en/ar Localizable.strings
Done: dialog + 2 keys; build OK; suites OK (output below); diff below
Not done (out of scope): copies control (SHARED-D2 pending)
Evidence: research/testing/f01-m14-{dark,light,ar}.png, build.log, test.log
Status: awaiting commit approval
```

Never write "F01 complete", "all tests pass" or "verified" unless the run happened in that session.

### 15.11 How to resume after a context limit

Write a checkpoint with exactly these fields and paste it back:

```
CHECKPOINT · <date>
Repo/branch/HEAD: <origin> · <branch> · <sha>
Baseline: Wave 0 evidence at <path>; last green build <sha>
Task in progress: <ID> — <state: preflight|approved|editing|built|tested|awaiting commit>
Files touched (uncommitted): <exact list>
Checks run: build=<pass/fail> suites=<pass/fail> strings=<pass/fail> tokens=<pass/fail>
Decisions closed this session: <IDs>
Next action: <one sentence>
Open question for Saleh: <one sentence or "none">
```

Then re-read only: §15.1, §12 (the wave you are in), and the feature section for the task.

### 15.12 How to update the roadmap after verified implementation

1. Change the task's **status** in §12.4–§12.7 from `ready after approval` to `done (<commit sha>)` — **only after** the commit exists.
2. Add the evidence path beside it.
3. If a decision closed, mark it in §11 and link the doc commit that records it.
4. If a dependency changed, adjust the wave **and write why**.
5. If a screen's behaviour diverged from the handover, update `docs/handover/Fxx-*.md` (Definition of Done, item 8).
6. Never delete a superseded row — strike it through and date it.

### 15.13 Executive action checklist

- [ ] Wave 0 complete: repo, branch, identity, Xcode, baseline build/test, PR states — **all recorded**
- [ ] Snapshot drift checked (`git log --oneline 234a398..origin/<branch>`)
- [ ] §11.6 decision #1 read and understood (it gates the largest block of work)
- [ ] First task chosen: **T-F01-01**
- [ ] Scope approved by Saleh, in writing, with the file list
- [ ] Implementation → build → tests → static gates → diff → **approval** → commit
- [ ] Evidence filed with scenario IDs
- [ ] Roadmap status updated after the commit exists
- [ ] Next task selected by decision availability, **not** by enthusiasm

### 15.14 What this package does — and does not — establish

| Statement | Status |
|---|---|
| **Documentation coverage: 35 screens/variants and 65 design references** (F01 15/30 · F11 11/22 · F14 9/13, M14 counted once inside F01) | **Complete** |
| **Documentation coverage is not implementation completion.** 12 of F01's 15 screens exist in source, 7 of F11's 11, 5 of F14's 9 — and **not one of them is runtime-verified** | **Stated plainly** |

---

**Phase 5 status: package complete.** Report = Sections 0–15 with 35 screens and 65 design references documented, **35 consolidated decision records (all pending)**, **51 unique task IDs** (37 code/test, 8 evidence/documentation, 6 verification; M14 counted once; 52 reported entries incl. 1 cross-reference), 0 runtime claims. Companion file: `StudyForge-M1-Saleh-Master-Cline-Prompt.md`.

*This report and its companion are maintained in `docs/handover/members/M1/`. They were produced without modifying any source file, branch, index, worktree, stash or pull request.*

| **All runtime verification remains pending** unless actual execution evidence exists — it does not | **NOT RUN** across the board |
| **Unresolved decisions remain pending:** **35 consolidated decision records** (§11.1: F01 3 + F11 12 + F14 16 + 4 shared) | **Pending** |
| **No implementation or repository mutation occurred** during this report-generation phase | **Confirmed**: HEAD, branch, index, worktree and stash unchanged |
| **Historical contributions preserved:** M2's 41 F11 files + 9 tests, Tasbeeh's documentation commits, M1's pre-reassignment F02 code | **Preserved, no reattribution** |

