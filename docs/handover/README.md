# Feature handover index

> **Purpose:** one implementation specification per feature, in a fixed format, so the assigned developer can build their screens in SwiftUI without re-deriving the design or the architecture.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) — read §1–§5 once, then your feature file. **Screen truth:** [doc 03](../03-SCREEN-INVENTORY.md). **Ownership and testers:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2 and §7.
> **Design references:** `docs/design/<feature>/` — exported from the Figma file under read-only access, outside the compiled app target.

Ownership and testers below are copied from doc 02 and must not be changed here. If the two disagree, **doc 02 wins**.

| Feature | Name | Developer | Primary tester | Feature code folder(s) | Handover |
|---|---|---|---|---|---|
| **F01** | Authentication & Role-Based Onboarding | M1 Saleh | **M3** | `Features/Auth`, `Features/Onboarding`, `Features/ProfileSetup` | 🟡 **[F01-AUTHENTICATION.md](F01-AUTHENTICATION.md)** — **Handover Prepared, visual verification pending** (15 screens, **28 exports: 14 dark + 14 light**, 18 light frames mapped; 5 open decisions, §16 limitations) |
| F02 | Material Upload & Course Library | M4 Shahad | M2 | `Features/Library` (+ course surfaces in `Features/Tutor`) | 🟡 **[F02-LIBRARY.md](F02-LIBRARY.md)** — **11 dark + 10 archived-light exports**, 11 technical specs, self-contained instructions, C10 storage finding (viewer direction withdrawn); C09 light unavailable; **runtime verification pending**; owner decisions open |
| F03 | AI Summary & Notes Generation | M2 Mohammed | M1 | `Features/Summaries` | ⬜ not started |
| F04 | Flashcards & Spaced Repetition | M5 Fatema | M4 | `Features/Flashcards` | ⬜ not started |
| F05 | Quiz Generation & Analytics | M2 Mohammed | M1 | `Features/Quizzes` | ⬜ not started |
| F06 | Study Plan & Adaptive Re-planning | M3 Tasbeeh | M5 | `Features/StudyPlan` | ⬜ not started |
| F07 | Progress Tracking | M3 Tasbeeh | M5 | `Features/Progress` | ⬜ not started |
| F08 | Shared Study Folders | M4 Shahad | M1 | `Features/Folders` | 🟡 **[F08-FOLDERS.md](F08-FOLDERS.md)** — **7 dark + 6 archived-light exports + `87b`**, 7 specs; I01/I02/I06 implemented (I06 = **local persistence only, no authorization enforcement**), I03/I04 partial, **I05 missing**; I07 unverified |
| F09 | Group Revision Spaces | M4 Shahad | M1 | `Features/Groups` | 🟡 **[F09-GROUPS.md](F09-GROUPS.md)** — **9 dark + 7 archived-light exports + members variant**, 8 specs; I08–I14 UI implemented, **other players are simulated (no realtime backend)**, M13 unlocated |
| F10 | Resource Bookmarking | M4 Shahad | M2 | `Features/Bookmarks` (+ shared `Features/Search`) | 🟡 **[F10-BOOKMARKS.md](F10-BOOKMARKS.md)** — **13 exports (5 dark defaults + 4 archived-light + 4 variants)**, 5 specs; I15–I17 + shared M05 implemented, I18 unverified; I18 has no light frame |
| F11 | Tutor Content Studio | M1 Saleh | M3 | `Features/Tutor` | ⬜ not started |
| F12 | Admin Content Management | M5 Fatema | M2 | `Features/Admin` | ⬜ not started |
| F13 | Subscription & Payments (Tap) | M3 Tasbeeh | M5 | `Features/Subscription` | ⬜ not started |
| F14 | Notifications & Reminders | M1 Saleh | M3 | `Features/Notifications` | ⬜ not started |
| F15 | AI Study Companion *(advanced)* | M2 + M3 | M4 | `Features/Coach` | ⬜ not started |
| F16 | Admin-Moderated Group Chat | M5 Fatema | M2 | `Core/Groups/Moderation` + `Features/Groups` | ⬜ not started |
| F17 | Active Recall Space | M5 Fatema | M4 | `Core/Recall` (+ screens to build) | ⬜ not started |

**Not one feature per folder.** `Features/` holds 23 folders for 17 features, plus cross-cutting ones (`Search`, `Profile`, `ProfileEdit`, `AISpike`, `DesignSystemGallery`). The handover tables, not the folder names, are the mapping.

## Member handovers

| Member | Entry point | Features |
|---|---|---|
| **M4** Shahad Abdulla | **[members/M4-SHAHAD.md](members/M4-SHAHAD.md)** | F02, F08, F09, F10 (dev) · F04, F15, F17 (testing) |

A member file is the single entry point for that person: their features, their testing duties, the recommended order, the shared components, the outstanding decisions and one master Cline prompt.

## Status vocabulary

`🟡 Handover Prepared` — the specification is written and every allocated screen has its frame ID or a recorded reason, but **visual/runtime verification is pending** · `⬜ not started` — no file yet, and **no empty placeholder file is created for it** (doc 19 §16). Only a feature whose screens have all been verified at runtime may be marked `✅ Verified`.

## How to use a feature file

1. Read doc 19 §1–§5, then your file's **feature card** and **structure now → target**.
2. For each screen, read **existing implementation** before writing anything — several screens are already built, and the file says so.
3. Build only what the **remaining implementation** line lists, using `L10n`, tokens and the design-system components the file names.
4. Prove the **pass** scenario, then the **fail** scenario, then screenshot both appearances.
5. Commit one file per commit (doc 12 §5.1) with your feature scope.

## Adding the next file

Copy the F01 section order exactly (doc 19 §14), keep the same headings, and list any missing design evidence as missing rather than guessing. A file reaches `🟡 Handover Prepared` when every allocated screen has its frame ID — or a recorded reason why no frame was located — and reaches `✅ Verified` only after the runtime pass in doc 19 §11.
