# M4 · Shahad Abdulla (`202305767`) — member handover

> **Single entry point for all of M4's work.** Read [doc 19](../../19-FEATURE-MVVM-HANDOVER.md) once, then this file, then the feature file you are working on.
> **Status: handover prepared — no runtime verification has been performed.** Nothing in this batch is "delivered"; every screen is *prepared*, not *verified*.
> **How this reaches you:** through the approved team workflow — Saleh commits and pushes the feature branch, then the PR into `develop`. A handover that exists only on a local disk or an unmerged branch is **not yet available** to members.
> **Ownership is not access:** owning F02/F08/F09/F10 as developer does not grant merge rights or protected-branch access; **Saleh alone merges into `develop`/`main`.**

## 1. Ownership and testers (verified, `docs/02` §2 and §7)

| Feature | Developer | Primary tester | Secondary | Screens |
|---|---|---|---|---|
| **F02** Material Upload & Course Library | **M4** | **M2 Mohammed** | M2 | C01–C11 (11) |
| **F08** Shared Study Folders | **M4** | **M1 Saleh** | M1 | I01–I07 (7) |
| **F09** Group Revision Spaces | **M4** | **M1 Saleh** | M2 | I08–I14 + M13 (8) |
| **F10** Resource Bookmarking | **M4** | **M2 Mohammed** | M2 | I15–I18 + M05 (5) |

**Your testing duties (other members' features — `docs/02` §7):**

| Feature | Owner | What you must evidence |
|---|---|---|
| **F04** Flashcards & Spaced Repetition | M5 Fatema | scheduler correctness, due counts, session summary |
| **F15** AI Study Companion *(shared)* | M2 + M3 | retrieval grounding, citation accuracy, fallbacks |
| **F17** Active Recall Space | M5 Fatema | queue ordering, settings, session behaviour |

Three features, none of them yours. Write each as a **test log in `research/testing/`** with the pass **and** fail scenario, command output and screenshots. You test none of your own features; M1 and M2 test those.

## 2. Feature handovers and design references

| Feature | Handover | Design references |
|---|---|---|
| F02 | [F02-LIBRARY.md](../F02-LIBRARY.md) — 11 specs, ten steps, C10 storage finding | [`f02/`](../../design/f02/) — **21** PNGs (11 dark + 10 archived light) |
| F08 | [F08-FOLDERS.md](../F08-FOLDERS.md) — 7 specs, ten steps, I06 enforcement finding | [`f08/`](../../design/f08/) — **14** PNGs (7 dark + 6 archived light + join-by-code) |
| F09 | [F09-GROUPS.md](../F09-GROUPS.md) — 8 specs, ten steps, live-quiz truth | [`f09/`](../../design/f09/) — **17** PNGs (9 dark + 7 archived light + members variant) |
| F10 | [F10-BOOKMARKS.md](../F10-BOOKMARKS.md) — 5 specs, ten steps | [`f10/`](../../design/f10/) — **13** PNGs (5 dark + 4 archived light + 4 variants) |

**65 design references in total.** Light files come from the page Figma titles *"3 · Light screens (archived, out of scope)"* — **reference only, never an approval**.

## 3. Implementation status (source-verified, 2026-11-24)

| Feature | Implemented | Partial | Missing / unlocated |
|---|---|---|---|
| **F02** | C03 source picker (2 sources), C05 extraction (PDFKit, **not OCR**), C06 success (implicit), C07 error, C08 list, C09 text search | C01 courses list, C02 student course detail (both unproven) | **C04** compression (required, unimplemented), **C09** filter sheet, **C10** viewer, **C11** action sheet |
| **F08** | I01 list, I02 detail, I06 permissions (UI + **local** persistence) | I03 create-only sheet, I04 typed-name add, I07 empty state unverified | **I05** invite code (no model field, no store operation) |
| **F09** | I08 list, I09 join (6-char code), I10 board + 3 variants, I11 chat, I12–I14 three states of one sheet | — | **M13** dashboard (no frame, no implementation) |
| **F10** | I15 collections, I16 detail, I17 save sheet, M05 shared search | — | **I18** empty state unverified |

## 4. Remaining implementation tasks

- **F02:** C04 compression **only after an owner decision**; C09's filter sheet; C10 viewer **only after the storage decision** (see §5); C11 unified action sheet routing to existing sheets; confirm C01/C02 by reading `Features/Tutor`.
- **F08:** I05 invite code (blocked on the model decision); I04 classmate picker (blocked on member persistence); I07 empty state; I03 colour/icon/course-link and an edit path; I02 Activity tab decision.
- **F09:** reconnect/resync (`TODO(M4 · F09)` in `LiveQuizSession.swift:16–19`); non-host start test; M13 pending the F07 boundary.
- **F10:** read `CollectionListView` and confirm I18; define the offline badge against what F02 actually keeps.

## 5. Security, persistence and synchronisation limitations (read before demoing)

1. **Materials keep text only.** No PDF bytes, no file path, no re-open after restart (`Material.swift:14–19`, `FileMaterialStore`). A document viewer has nothing to render — **C10's direction is undecided**.
2. **Folders persist locally only.** `FileFolderStore` writes JSON on device; **no server rule is exercised**, and `canAddItems` is a display test, not authorisation. Do not claim per-user enforcement.
3. **Folders have no invite code**; groups do (`StudyGroup.inviteCode`). Do not copy one model onto the other.
4. **Live quiz is not multiplayer.** Your own answering/scoring is real; **other players are simulated deterministically**; sessions are not persisted; resync is a TODO.
5. **No runtime evidence exists** for any M4 screen. Every "implemented" above is source inspection, not a test run.

## 6. Cross-feature dependencies

`Material` is shared with F08/F09/F10 — **changing its shape requires their owners' agreement**. `SharedFolder` is shared with F09. `LiveQuizSession` touches F05 (quiz questions) and F16 (moderation — **out of bounds**). M05 search is **shared**, not exclusively yours. M13 depends on F07's dashboard shell. **Never edit** `Core/Groups/Moderation`.

## 7. Recommended order

**F02 → F08 → F09 → F10.** F02 establishes materials/courses everything else composes; F08 has the largest gap and must land early; F09 reuses F08's board patterns; F10 is smallest and most complete. Adjust only for a verified dependency, and record why.

## 8. Definition of Done (per feature)

Every screen: ① verified frame **or** a recorded "pending design reference" note · ② states covered: loading, empty, success, error, validation, offline · ③ Dark **and** Light · ④ Arabic RTL (mirroring, no clipping) · ⑤ **VoiceOver** pass **and separately** **Dynamic Type at AX5** pass · ⑥ documented **pass** and **fail** scenario demonstrated · ⑦ tests run with quoted output · ⑧ one-file-per-commit plan approved before committing.

**Pass/fail evidence:** screenshots (Dark/Light/Arabic), VoiceOver transcript, AX5 screenshots, test output, and a one-line status per screen: *implemented / partial / deferred / pending design reference*.

## 9. Approval gates

0. **Implementation report first:** exact diff per file, real test output, screenshots, and a per-screen status table — reviewed before anything is staged.
1. **Implementation plan** approved before any code (a table of screen → exists → required change → files).
2. **Diff review** approved before staging.
3. **Commit** only after explicit approval, one file per commit, scope `F02`/`F08`/`F09`/`F10`.
4. **Commit approval and push/PR approval are separate decisions**, each explicit. **Saleh owns merges.**
5. Never commit to `develop` or `main`; never force-push; never rewrite history.

## 10. Master prompt for your Cline agent

```text
You are assisting M4 Shahad on StudyForge: developer of F02, F08, F09, F10; tester of F04, F15, F17.
Work one feature at a time, in this order: F02 → F08 → F09 → F10, unless a verified dependency forces a
change — if so, say why before proceeding.

Read first: docs/19-FEATURE-MVVM-HANDOVER.md §1–§5,§13; docs/handover/members/M4-SHAHAD.md; then the
feature handover in hand; then docs/03 rows for its screens; then its design references under
docs/design/f0x/ (light files are archived — reference only).

Ground rules:
- Feature branch only. Never implement on develop or main. Report branch + HEAD first.
- Never invent a frame, measurement or screen. Where a reference is missing, implement structure and
  logic and mark visuals "pending design reference".
- Reuse Core/Materials, Core/Folders, Core/Groups, Core/Bookmarks and DesignSystem components. To add
  a component, quote file+line proving none covers the case.
- Never touch Core/Groups/Moderation (F16). Never write a second quiz scorer (F05 owns scoring). Never
  restructure Features/Search (shared). Never move or rename Swift files. Never duplicate a service.
- Do not resolve an owner decision. The open ones are: F02 source reduction, F02 compression, F02
  viewer storage, F08 invite-code model, F08 member persistence, F08 I02 Activity tab, F08 server-side authorisation
  scope, F09 resync, F09/F07 M13 boundary,
  F10 offline-badge semantics, F10 M05 wording.
- Feature-Based MVVM: Views/ViewModels/Services/Models per feature; shared services stay in Core;
  tokens and components in DesignSystem; DI through AppContainer.

Per feature: produce screen | exists | required change | deferred | files and WAIT for approval. After
coding, deliver a DETAILED IMPLEMENTATION AND VERIFICATION REPORT: the exact `git diff` for every changed
file, the real test output, screenshots for Dark/Light/Arabic, a VoiceOver transcript, AX5 screenshots,
and a per-screen status table. Verify Dark and Light, Arabic RTL, VoiceOver and Dynamic Type at AX5 as
SEPARATE passes; demonstrate the pass AND the fail scenario; run the feature's tests and paste the real
output; then give a one-file-per-commit plan.

Approval gates — all four, in order, each explicit:
1. implementation plan approved before any code;
2. implementation + verification report and exact diff approved before staging;
3. LOCAL COMMIT approved separately — never commit without it;
4. PUSH and PR approved separately again — never push or open a PR without it.
Never push to `develop` or `main`, never force-push, never rewrite history. Saleh alone merges into
`develop`/`main`; your branches are yours to prepare, not to merge. If you cannot run something, write
"not run" — never imply a pass.

For F04/F15/F17 testing: write research/testing/ logs with pass and fail evidence. Never claim a pass
you did not run. Never claim live multiplayer for F09 — other players are simulated.
```
