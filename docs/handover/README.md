# Feature handover index

> **Purpose:** one implementation specification per feature, in a fixed format, so the assigned developer can build their screens in SwiftUI without re-deriving the design or the architecture.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) — read §1–§5 once, then your feature file. **Screen truth:** [doc 03](../03-SCREEN-INVENTORY.md). **Ownership and testers:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2 and §7.
> **Design references:** `docs/design/<feature>/` — exported from the Figma file under read-only access, outside the compiled app target.

Ownership and testers below are copied from doc 02 and must not be changed here. If the two disagree, **doc 02 wins**.

> ## 📌 Current allocation (1 December 2026)
>
> **[`docs/TEAM-ALLOCATION-2026-12-01.md`](../TEAM-ALLOCATION-2026-12-01.md)** is the canonical current hub: the
> ten groups, all seventeen features with their official names, every member's development **and** testing
> responsibilities, what already exists and must be reused, live PR state and lane-policy status.
>
> **Start there, then use this index to open your feature file.** Owner and tester per feature are also listed in
> the table below and in [doc 02 §2.3](../02-FEATURE-LIST-OWNERSHIP.md); doc 02 remains authoritative.

> **Realigned 1 Dec 2026 — this index now reproduces the 1 Dec 2026 allocation in [doc 02 §2.3 and §7](../02-FEATURE-LIST-OWNERSHIP.md), which remains authoritative.** The columns below were updated for it: **four developer cells** (F02 → M1, F04 → M2, F05 → M5, F11 → M2) and **three tester cells** (F02 → M3, F03 → M4, F17 → M1). The superseded 23 Nov allocation, the full previous→current group mapping and the evidence each new developer inherits are recorded in the [1 Dec 2026 ownership transition record](../25-OWNERSHIP-TRANSITION-2026-12-01.md). **Group labels M-A – M-J were reused**, so eight of the ten now mean something different — always resolve a label through that record. A responsibility change transfers **no historical credit**: every commit, frame and test log keeps its actual author.
>
> **✅ Discrepancy (1) RESOLVED 1 Dec 2026 — discrepancy (2) is historical.** (1) M4's surname is confirmed by the team as **Shahad Ashoor** (`202305767`); every active reference in this repository now uses it, and the earlier *"Shahad Abdulla"* spelling in this file and in the F08/F09/F10 handovers has been corrected. **No Git authorship, GitHub username or `.mailmap` entry was changed** — historical aliases remain as the evidence they are. (2) The F02 note is kept as history: doc 02 §2.1's argument that reassigned features *"carry their current owners' student IDs"* does not hold for F02, because all 21 published F02 frames are `Shahad_202305767`. Per doc 03 §1 the suffix marks **who drew the frame**, not who owns the feature, so **no frame is renamed** — the rationale is annotated, not rewritten.

| Feature | Name | Developer | Primary tester | Feature code folder(s) | Handover |
|---|---|---|---|---|---|
| **F01** | Authentication & Role-Based Onboarding | M1 Saleh | **M3** | `Features/Auth`, `Features/Onboarding`, `Features/ProfileSetup` | 🟡 **[F01-AUTHENTICATION.md](F01-AUTHENTICATION.md)** — **Handover Prepared, visual verification pending** (15 screens, **52 design references** after the M06 sync — 30 previously published (15 dark + 15 archived light) **plus 22 new dark**, includes M14 (85:2527 dark / 1:882 light); 5 open decisions (§17), evidence gaps (§23)) |
| F02 | Material Upload & Course Library | **M1 Saleh** | **M3** | `Features/Library` (+ course surfaces in `Features/Tutor`) | 🟡 **[F02-LIBRARY.md](F02-LIBRARY.md)** — **11 dark + 10 archived-light exports**, 11 technical specs, self-contained instructions, C10 storage finding (viewer direction withdrawn); C09 light unavailable; **runtime verification pending**; owner decisions open |
| F03 | AI Summary & Notes Generation | M2 Mohammed | **M4** | `Features/Summaries` | 🟡 **[F03-SUMMARIES.md](F03-SUMMARIES.md)** — **7 screens (D01–D07)**, **7 dark + 5 light exports = 12 PNG** (D01-D07; light reference-only), layer content inspected; source exists on develop (20 files); **runtime verification pending** |
| **F04** | Flashcards & Spaced Repetition | **M2 Mohammed** | M4 | `Features/Flashcards` | 🟡 **[F04-FLASHCARDS.md](F04-FLASHCARDS.md)** — **9 screens (E01–E09)**, **18 exports (9 dark + 9 archived light)**, all 18 layer-inspected; E08 absent from this tree (PR #169, **M2's**, head `c88c7be`); 5 design defects recorded; 4 open decisions (F04-D1–D3 + shared F17-D1); **runtime NOT RUN** |
| F05 | Quiz Generation & Analytics | **M5 Fatema** | M1 | `Features/Quizzes` | 🟡 **[F05-QUIZZES.md](F05-QUIZZES.md)** — **10 screens (E01–E09 + E08b)**, **10 dark + 8 light exports = 18 PNG** (E01-E09 + E08b; light reference-only); two overlapping view pairs flagged, canonical surface **pending owner decision** |
| F06 | Study Plan & Adaptive Re-planning | M3 Tasbeeh | M5 | `Features/StudyPlan` | 🟡 **[F06-STUDY-PLANNER.md](F06-STUDY-PLANNER.md)** — **9 canonical frames located** (`85:1984`, `85:2015`, `85:2091`, `85:2124`, `85:2153`, `85:2175`, `841:2`, `85:2217`, `703:2`) + 27 variants + **154 exploratory `F06-S1…S6` states**; **exported design references: 20 dark** in [`design/f06/`](../design/f06/), **0 light**; **6 of 9 screens implemented** — no month view, no time-block grid; source progress **partial**; prototype wiring **6 steps, no back nav**; **runtime NOT RUN**; 5 open decisions |
| F07 | Progress Tracking | M3 Tasbeeh | M5 | `Features/Progress` | 🟡 **[F07-PROGRESS.md](F07-PROGRESS.md)** — **6 canonical frames located** (`85:2237`, `1142:2`, `85:2291`, `1152:2`, `1159:2`, supplementary `1159:96`); **exported design references: 6 dark** in [`design/f07/`](../design/f07/), **0 light**; **1 of 6 screens implemented**; prototype: only `85:2291` is wired (4 reactions), Subject Details back **drawn but unwired**, historical Present Mode **PASS** preserved; **runtime NOT RUN**; 5 open decisions |
| F08 | Shared Study Folders | M4 Shahad | M1 | `Features/Folders` | 🟡 **[F08-FOLDERS.md](F08-FOLDERS.md)** — **7 dark + 6 archived-light exports + `87b`**, 7 specs; I01/I02/I06 implemented (I06 = **local persistence only, no authorization enforcement**), I03/I04 partial, **I05 missing**; I07 unverified |
| F09 | Group Revision Spaces | M4 Shahad | M1 | `Features/Groups` | 🟡 **[F09-GROUPS.md](F09-GROUPS.md)** — **9 dark + 7 archived-light exports + members variant**, 8 specs; I08–I14 UI implemented, **other players are simulated (no realtime backend)**, M13 unlocated |
| F10 | Resource Bookmarking | M4 Shahad | M2 | `Features/Bookmarks` (+ shared `Features/Search`) | 🟡 **[F10-BOOKMARKS.md](F10-BOOKMARKS.md)** — **13 exports (5 dark defaults + 4 archived-light + 4 variants)**, 5 specs; I15–I17 + shared M05 implemented, I18 unverified; I18 has no light frame |
| F11 | Tutor Content Studio | **M2 Mohammed** | M3 | `Features/Tutor` | 🟡 **[F11-TUTOR.md](F11-TUTOR.md)** — **10 screens (J01–J10) + J07b variant**, **22 exports (11 dark + 11 light)**, 11/11 dark frames layer-inspected; **13 files on the branch, 41 in PR #168 (M2's historical work; internally connected but application-unreachable)**; runtime pending |
| **F12** | Admin Content Management | M5 Fatema | M2 | `Features/Admin` | 🟡 **[F12-ADMIN.md](F12-ADMIN.md)** — **9 screens (K01–K09)**, **14 exports (9 dark + 5 archived light; K05/K06/K08/K09 light not located)**, all 9 dark frames layer-inspected; **M4's** frames and code preserved; authorization = UI gate + claim + **static, unexecuted** rules; 4 open decisions (F12-D1–D4); **runtime NOT RUN** |
| F13 | Subscription & Payments (Tap) | M3 Tasbeeh | M5 | `Features/Subscription` | 🟡 **[F13-PAYMENTS.md](F13-PAYMENTS.md)** — **34 frames located** (9 canonical `L01`–`L09`, **`L10` has no frame — superseded by `174`/`177`/`178`**, 25 supplementary incl. BenefitPay, Restore and Apple Pay states); **exported design references: 22 dark** in [`design/f13/`](../design/f13/), **0 light**; source progress **partial** — Tap sandbox integrated but **SANDBOX UNVERIFIED**, simulated demo gateway delivered; prototype **several orphan states**; **`D29`/`D30` REJECTED and excluded**; **runtime NOT RUN**; 4 open decisions + a recorded `R25` decision conflict |
| F14 | Notifications & Reminders | M1 Saleh | M3 | `Features/Notifications` | 🟡 **[F14-NOTIFICATIONS-SETTINGS.md](F14-NOTIFICATIONS-SETTINGS.md)** — **9 screens + the F01-owned M14 seam**, **13 exports (9 dark + 4 light)** · **9/9 dark frames layer-inspected**, B10–B13 carry an **unassigned feature tag**; sign-out confirmation **missing**; runtime pending |
| F15 | AI Study Companion *(advanced)* | M2 + M3 | M4 | `Features/Coach` + `Core/AI/Companion` | 🟡 **[F15-AI-COMPANION.md](F15-AI-COMPANION.md)** — **one shared spec for M2 + M3**, **8 screens (H01–H08)**, **8 dark + 4 light exports = 12 PNG** (H01-H08; light reference-only); H05/H06 remain M3's design authorship; **duplicate Coach/Companion surfaces** and **one failing engine test** recorded (not fixed) |
| **F16** | Admin-Moderated Group Chat | M5 Fatema | M2 | `Core/Groups/Moderation` + `Features/Groups` | 🟡 **[F16-MODERATION.md](F16-MODERATION.md)** — **6 canonical (N01–N06) + 3 supplementary (142b/181/182)**, **15 exports (6 dark + 6 archived light + 3 supplementary dark)**; the **dark N01 gap is closed** (`163:2` recovered, repaired, re-parented into `Section 1` with zero displacement); model + policy exist (262 lines) but **no UI in the baseline**; moderator permanence is written twice and **executed zero times**; **prototype connectors read/written and user-verified 6/6 in Present Mode** (interaction evidence only); 4 open decisions (F16-D2–D5); **runtime NOT RUN** |
| **F17** | Active Recall Space | M5 Fatema | **M1** | `Core/Recall` (+ screens to build) | 🟡 **[F17-RECALL.md](F17-RECALL.md)** — **7 screens (O01–O07)**, **14 exports (7 dark + 7 archived light)**, all 7 dark frames layer-inspected; **engine complete (318 lines), `Features/Recall` absent**, not wired in `AppContainer`; **M3's** frames, **M5's** engine and unmerged branch `0fe41b9`; 2 open decisions (F17-D1 shared with F04, F17-D2); **runtime NOT RUN** |

**Not one feature per folder.** `Features/` holds 23 folders for 17 features, plus cross-cutting ones (`Search`, `Profile`, `ProfileEdit`, `AISpike`, `DesignSystemGallery`). The handover tables, not the folder names, are the mapping.

## Member handovers

| Member | Entry point | Features |
|---|---|---|
| **M1** Saleh Abdulla | **[members/M1-SALEH.md](members/M1-SALEH.md)** | **F01, F02, F14** (dev, group **M-A**) · **M-F** (F08, F09) and **M-H** (F05, F17) (testing) |
| **M2** Mohammed | **[members/M2-MOHAMMED.md](members/M2-MOHAMMED.md)** | **F03, F04, F11**, **F15** (dev, shared with M3; groups **M-B**, **M-C**, **M-J**) · **M-G** (F10) and **M-I** (F12, F16) (testing) |
| **M3** Tasbeeh Saeed | **[members/M3-TASBEEH.md](members/M3-TASBEEH.md)** | **F06, F07, F13** (dev, groups **M-D**, **M-E**) · **F15** (dev, shared with M2, group **M-J**) · **M-A** (F01, F02, F14) and **M-C** (F11) (testing) |
| **M4** Shahad Ashoor | **[members/M4-SHAHAD.md](members/M4-SHAHAD.md)** | **F08, F09, F10** (dev, groups **M-F**, **M-G**) · **M-B** (F03, F04) and **M-J** (F15) (testing) |
| **M5** Fatema Ghareeb | **[members/M5-FATEMA.md](members/M5-FATEMA.md)** | **F05, F12, F16, F17** (dev, groups **M-H**, **M-I**) · **M-D** (F06, F07) and **M-E** (F13) (testing) |

A member file is the single entry point for that person: their features, their testing duties, the recommended order, the shared components, the outstanding decisions and one master Cline prompt.

**Consolidated member packages.** Where a member's work spans several features, a consolidated package sits beside the member file and is linked from it. M1's is in [`members/M1/`](members/M1/): [**Complete Implementation Report**](members/M1/StudyForge-M1-Saleh-Complete-Implementation-Report.md) · [**Master Cline Prompt**](members/M1/StudyForge-M1-Saleh-Master-Cline-Prompt.md). M3's is in [`members/M3/`](members/M3/): [**Complete Implementation Report**](members/M3/StudyForge-M3-Tasbeeh-Complete-Implementation-Report.md) · [**Master Cline Prompt**](members/M3/StudyForge-M3-Tasbeeh-Master-Cline-Prompt.md). M5's is in [`members/M5/`](members/M5/): [**Complete Implementation Report**](members/M5/StudyForge-M5-Fatema-Complete-Implementation-Report.md) · [**Master Cline Prompt**](members/M5/StudyForge-M5-Fatema-Master-Cline-Prompt.md).

### Five delivery states — a frame is not a handover, and a handover is not an export

**Added 2026.** The row summaries above conflate five different things unless they are separated. Read every status row against this table.

| State | What it means | Where it is visible |
|---|---|---|
| **Frames located in the original Figma file** | the screen is drawn in `uzTHnydXGeZSmImS5k2cLv` | the frame name and `node-id` quoted in the handover |
| **Exported design references published** | a PNG exists in `docs/design/<feature>/` and is in git | **the `Dark refs` / `Light refs` counts in [doc 17](../17-FIGMA-FEATURE-MAP.md)** — currently **20 / 6 / 22** dark for F06, F07 and F13, and **0 light** for all three |
| **Feature handover written** | this index row links a file | the link itself; `⬜ not started` means no file exists |
| **Source implementation progress** | Swift exists and compiles | the handover's *existing implementation* and *remaining work* columns |
| **Prototype / runtime verification** | Present Mode links, or a run on a Simulator or device | quoted evidence with a date, or **NOT RUN** |

**A frame existing in Figma does not mean a handover or an export package is complete**, and a written handover does not mean the feature is implemented or verified. `docs/design/f06/`, `f07/` and `f13/` **now exist** — 20, 6 and 22 dark PNGs, exported 2026 and uncommitted at the time of writing. **No archived-light reference exists for any of the three**, which is the gap the Light Mode workstream still has to close.

A consolidated package **indexes** the feature handovers; it does **not** replace them and is **not** a second source of requirements. Authority order when sources disagree: [`docs/02`](../02-FEATURE-LIST-OWNERSHIP.md) (ownership) → [`docs/03`](../03-SCREEN-INVENTORY.md) (screen behaviour) → [`docs/19`](../19-FEATURE-MVVM-HANDOVER.md) (structure) → the feature handover → the consolidated report (planning only). The snapshot a consolidated package measures is **historical evidence**, never a guarantee of the current integration baseline.

## Status vocabulary

`🟡 Handover Prepared` — the specification is written and every allocated screen has its frame ID or a recorded reason, but **visual/runtime verification is pending** · `⬜ not started` — no file yet, and **no empty placeholder file is created for it** (doc 19 §16). Only a feature whose screens have all been verified at runtime may be marked `✅ Verified`.

## How to use a feature file

1. Read doc 19 §1–§5, then your file's **feature card** and **structure now → target**.
2. For each screen, read **existing implementation** before writing anything — several screens are already built, and the file says so.
3. Build only what the **remaining implementation** line lists, using `L10n`, tokens and the design-system components the file names.
4. Prove the **pass** scenario, then the **fail** scenario, then screenshot both appearances.
5. Commit one file per commit (doc 12 §5.1) with your feature scope.

## Where artifacts live, and what "delivered" means

**GitHub is the intended central shared reference** for team-relevant artifacts: feature and member
handovers, consolidated reports, master Cline prompts, approved design references, architecture and
requirements documents, and the evidence a sprint review reads.

> **Status of this section.** It records the **M3 documentation practice adopted on this branch**, and is
> **proposed as a team-wide standard pending Saleh's confirmation**. It does not claim that the team
> leader or every member has already accepted it as a new obligation.

A document that exists only on one machine, in a temporary folder, or inside a single agent conversation
is **not published or delivered through the repository** — there is no commit, no push, no PR and no link
the team can open. That is a statement about *delivery*, not about an artifact's academic worth: local
drafts and working notes are normal and often useful; they are simply not yet available to anyone else.

| Publish on the feature branch | Do not publish |
|---|---|
| feature handovers · member handovers · consolidated reports · master Cline prompts | credentials, tokens, `GoogleService-Info.plist`, `.env`, keys |
| approved design references in `docs/design/<feature>/` | unrelated screenshots, scratch renders, stray root images, `nul` |
| architecture, requirements, decisions, test plans and the evidence a review reads | temporary execution artifacts, duplicates of an existing specification |

The repository's existing secret-handling policy is unchanged — see
[doc 12 §3 rule 6](../12-GIT-WORKFLOW.md) and the PR template. Publish only documentation that is
**useful, non-duplicative and appropriately sanitised**.

### Publication status is not verification status

`🟡 Handover Prepared` and `✅ Verified` (§"Status vocabulary") describe *how far the work has been
verified*. They say nothing about whether a document is published. Track delivery separately:

| Stage | Means | Evidence |
|---|---|---|
| 1 **Drafted locally** | exists on one machine | — (not yet delivered) |
| 2 **Reviewed and explicitly approved** | the owner has read it **and** said so | an approval note — reading it is not approval |
| 3 **Committed locally** | a commit exists | commit SHA |
| 4 **Pushed** | the remote branch carries it | live `git ls-remote`, commit URL |
| 5 **In a pull request** | a PR references it | PR number |
| 6 **Merged** | present on the integration branch | the integration-branch commit, or a verified merge/squash result — a merge commit is not required by every strategy |

**Deliver documents as GitHub links** from the pushed branch or the merged base — never as a local path
such as `C:\…`, and never as "it is in my temp folder".

**Feature handovers remain the authoritative detailed references.** A consolidated member report or
master Cline prompt **may** carry implementation explanations, task breakdowns, dependencies, decisions,
acceptance criteria and testing instructions — it is **not** restricted to being a bare index. It must
not duplicate a specification that already exists: it links to it. Member packages keep their established
structure under [`members/`](members/).

## Adding the next file

Copy the F01 section order exactly (doc 19 §14), keep the same headings, and list any missing design evidence as missing rather than guessing. A file reaches `🟡 Handover Prepared` when every allocated screen has its frame ID — or a recorded reason why no frame was located — and reaches `✅ Verified` only after the runtime pass in doc 19 §11.
