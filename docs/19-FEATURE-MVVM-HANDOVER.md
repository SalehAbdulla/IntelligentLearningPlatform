# 19 · Feature-Based MVVM: the architecture and handover standard

> **Status:** approved project direction for **every** feature, F01–F17.
> **Owner:** M1 Saleh Abdalla (architecture) · every developer applies it to their own feature.
> **Related:** [doc 04](04-TECH-ARCHITECTURE-COST.md) (system architecture, AI router, costs) · [doc 06](06-DESIGN-SYSTEM.md) (tokens, components, accessibility) · [doc 12](12-GIT-WORKFLOW.md) (branches, commits) · [handover/](handover/README.md) (one specification per feature).
> **Companions added in the current synchronization:** [doc 20](20-DECISION-REGISTER.md) (decision status and approval evidence) · [doc 21](21-CROSS-FEATURE-CONTRACTS.md) (the seams between features) · [doc 23](23-TASK-ID-REGISTER.md) (proposed task identifiers) · [`design/TRACEABILITY-INDEX.md`](design/TRACEABILITY-INDEX.md) (frame → screen → task). **This document stays authoritative for structure**; those four record status, seams, ids and traceability without changing a single rule here.

This document defines **the structure every feature follows**, the rules that keep it consistent, and the format of the per-feature handover files. It does **not** claim the code already complies: §12 states exactly where it does and does not.

## 1. The target structure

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

**The rule that matters more than the folders:** dependencies point **downwards** only.

```
App ──▶ Features ──▶ Core ──▶ DesignSystem ──▶ (Foundation)
```

A `View` never reaches into another feature. A `Core` type never imports a `Feature`. A `DesignSystem` component never knows about a screen.

## 2. What each layer owns

| Layer | Owns | Must not |
|---|---|---|
| `App/` | Launch, the root view, the dependency container (`AppContainer`), which feature is shown | Contain screen layouts |
| `Features/<F>/Views` | Layout, composition, accessibility wiring, previews | Contain business rules or call Firebase directly |
| `Features/<F>/ViewModels` | Screen state, validation, commands, mapping errors → `AppError` | Import views or hold `View` types |
| `Features/<F>/Services` | Feature-only I/O or orchestration (**≥1 real type, or the folder does not exist**) | Duplicate a shared `Core/` service |
| `Features/<F>/Models` | Types used only by that feature | Re-declare a shared model |
| `Core/` | Domain services shared by 2+ features, plus `Networking`, `Storage`, `Analytics` adapters | Import `Features/` |
| `DesignSystem/` | Tokens and reusable components | Know feature names or read feature state |
| `Shared/` | Extensions, protocols, utilities with no better home (**only when a member exists**) | Become a dumping ground |
| `Resources/` | `.lproj` catalogues, asset catalogue, storekit config | Hold design references (those live in `docs/design/`) |

## 3. Naming

- Types carry their feature: `<Feature><Thing>View`, `<Feature><Thing>ViewModel`, `<Feature><Thing>Service`, `<Feature><Thing>`; services are protocol-first (`AuthService` + `FirebaseAuthService` + `MockAuthService`).
- One screen per view file; the file name is the type name.
- No `Manager`/`Helper`/`Utils` when a domain word exists.

## 4. Dependency injection

Everything a feature needs arrives through `AppContainer` (`StudyForge/App/AppContainer.swift`). Protocols in, implementations injected at the root. **No singletons, no `.shared`, no service constructed inside a view.** Tests inject fakes the same way.

## 5. State, loading and errors

- `LoadState` (`Core/State/LoadState.swift`) for idle / loading / loaded / failed.
- `AppError` (`Core/State/AppError.swift`) for everything user-facing; its `title`, `message` and `recoveryAction` are already localised, so a view never invents error copy.
- Views render `SFErrorBanner` / `SFErrorView` / `SFEmptyStateView` / `SFLoadingView`; no ad-hoc error UI.


## 6. Localisation and RTL

- Every visible string comes from `L10n` (`Core/Localisation/L10n.swift`) and exists in **both** catalogues; `tools/check-strings.py` enforces parity (currently 960 keys × 2).
- No string literals in views.
- Layout uses leading/trailing, never left/right; anything that must mirror is verified in Arabic.

## 7. Design tokens

`ColorTokens`, `TypeScale`, `Spacing`, `Radius`, `Layout` only — no literal colours, font sizes, paddings or corner radii. `tools/check-tokens.sh` keeps `docs/06` §1.1 and `ColorTokens.swift` in agreement (25 tokens).

## 8. Concurrency

`@MainActor` on view models, `async` services, no `Task { }` inside a view body, cancellation respected on disappear.

## 9. Accessibility baseline

44 pt minimum targets · labels on every icon-only control · `.isHeader` on headings · decorative images hidden · Dynamic Type to AX5 · VoiceOver order matching visual order · no colour-only state.

## 10. Testing per layer

| Layer | Expected |
|---|---|
| ViewModel | Unit tests for validation, state transitions, error mapping |
| Service | Unit tests against a fake backend, failure paths included |
| Model | Pure logic tests (parsing, rules, formatting) |
| View | No unit tests; verified by the screen's pass/fail scenarios plus screenshots |

## 11. Definition of done

1. Builds for the Simulator and on device. 2. `check-strings` and `check-tokens` pass. 3. Every screen's **pass** scenario demonstrated and its **fail** scenario demonstrated. 4. Arabic RTL checked. 5. AX5 walked with VoiceOver. 6. Dark **and** Light checked. 7. Screenshots recorded in the sprint log. 8. The handover file updated if behaviour differs from the specification.

## 12. Where the code stands today (measured at `c362ce5`)

| Layer | Present? | Note |
|---|---|---|
| `App/` | **Yes** | `StudyForgeApp.swift`, `RootView.swift`, `AppContainer.swift` — already matches the target |
| `Features/` nested layers | **No — 0 of 23 folders** | Every feature folder is flat: `FooView.swift` and `FooViewModel.swift` side by side |
| `Core/` | **Yes, by domain** | 22 modules, 153 files; `Networking`/`Storage`/`Analytics` are not folders yet because their adapters sit inside domain modules (`Core/AI`, `Core/Summaries`, …) |
| `DesignSystem/` | **Yes** | `ColorTokens`, `TypeScale`, `Spacing`, `Appearance` (the theme), `Components/` (23) |
| `Shared/` | **No** | No extension or utility has needed a home yet |
| `Resources/` | **Yes** | `en.lproj`, `ar.lproj`, `Assets.xcassets` |

**Therefore the project is NOT yet fully compliant.** The systemic gap is the `Views/ ViewModels/ Services/ Models/` nesting, and it is a **relocation** task, not a redesign (§13).

## 13. Migration policy (read before moving any file)

1. **Relocation is a separate, approved task per feature.** Never mix a move with a behaviour change.
2. **Moving a file edits `StudyForge.xcodeproj`.** Do it on macOS, build after each feature, never move two features in one commit.
3. **These paths are load-bearing for CI — do not move them:** `DesignSystem/ColorTokens.swift`, `DesignSystem/TypeScale.swift`, `DesignSystem/Spacing.swift`, `Resources/*.lproj/*.strings` (`tools/check-tokens.sh`, `tools/check-strings.py`).
4. **Do not rename types during a move.** 92 test files reference type names, not paths; a rename breaks them silently.
5. **Keep shared services in `Core/`.** If two features use it, it is not a feature service; do not create `Features/X/Services/` for something that already lives in `Core/`.
6. **No empty folders, no placeholder types.** A layer exists when it holds a real type.
7. One commit per moved file (`docs/12` §5.1), message naming the feature scope.

## 14. The handover file format

> **Structural status, measured 2026-11-30 — read before relying on a section number.** The twelve-section
> format below is the **intended standard** and is **not** what the seventeen applied handovers currently do.
> They use **sixteen different layouts**, several out of numeric order (`F02` runs 1, 2, **4**, 5, 6, **3a, 3c**,
> 3d; `F08` has `§5A` and `§6A`; `F10` has **two** `§5`; `F15` has **two** `§15`; `F17` jumps 13 → 15), and
> consequentially **`§7` means a different thing in every file** (`Required changes` in F03/F05/F06/F15,
> `States` in F07, `Code inventory` in F01, `Offline/RTL/a11y` in F16, `MVVM mapping` in F04/F11/F14/F17,
> `Authorization` in F12, absent in F02/F08/F09/F10/F13). **Never cite "§7" or "§8" without the feature id and
> the section title.** Each handover's own §"Implementation register" (added 2026-11-30) is the navigation
> target; a mechanical migration to the twelve sections is a **separate, approved task** and must not be
> simulated by renumbering a file.

Every `docs/handover/Fxx-*.md` uses the same twelve sections, so a reader can jump to the same place in any feature:

1. **Feature card** — ID, name, owner, tester, folders, file counts at a stated commit.
2. **Structure now → target** — where the code is, where it should live.
3. **Views** — file, responsibility.
4. **ViewModels** — file, responsibility, published state.
5. **Services** — protocol, implementations, where they live.
6. **Models** — file, purpose.
7. **Dependencies** — `Core/`, `DesignSystem/`, `Shared/` types actually used.
8. **Resources** — localisation keys, assets, storekit.
9. **Tests** — files and what they cover.
10. **Screen specifications** — one block per screen, with the fields in §15.
11. **Design state** — approved, outdated, rejected, unresolved.
12. **Outstanding tasks and decisions** — with pass/fail and acceptance criteria.

## 15. Required fields for every screen specification

Screen ID and purpose · exact Figma frame name and ID · direct Figma link · dark and light reference (or an explicit "unavailable") · approved layout and component hierarchy · dimensions, spacing, safe areas · colour and typography tokens · navigation and prototype interaction · functional requirements · business rules · validation, loading, empty, success and error states · Arabic RTL notes · accessibility notes · **existing implementation** · **remaining implementation** · current Swift paths · target paths · developer and tester · dependencies · pass scenario · fail scenario · acceptance criteria.

**Honesty rules for handovers:** a component verified in source is *existing*; behaviour not run is *testing pending*; something absent is *missing*; an approved substitution is an *approved deviation*; anything else is a *pending owner decision*. Never write "not built" from a keyword search — read the file, and check the design system first.

## 16. Prohibited

Do not create `F01`…`F17` folders · duplicate a `Core/` service into a feature · add placeholder classes · put design references inside the app target · implement another member's feature · change ownership or permissions · reintroduce Exam Boost or Study-to-Unlock (rejected, see [doc 02](02-FEATURE-LIST-OWNERSHIP.md)).

## 17. The implementation workflow every task follows (added 2026-11-30)

**This is the policy that connects an audit finding to a member's actual work.** It applies **equally to all five members
and all seventeen features**, and it is deliberately short because the detail lives in the registers it points at.

### 17.1 Before writing code — in this order

1. **Read the updated requirements and decisions** for the task: the feature's §"Implementation register" (the section
   index is in `docs/IMPLEMENTATION-TASKS-2026-11-29.md` §0), then the decision status in
   [doc 20](20-DECISION-REGISTER.md) — a `BLOCKED-DECISION` unit is not started.
2. **Review the relevant Figma references** by node id: the PNG and the JSON specification named in the register row.
   A reference is an **implementation input, not an approved requirement** (`TRACE-03`, `TRACE-10`).
3. **Inspect the existing Swift implementation** — the files and symbols the register names, by `file:line`. Not the
   filenames, not the folder.
4. **Review the recorded defects and missing functionality** for that task: the register's `MISSING`/`PARTIAL` notes, the
   ten self-declared source `TODO`s, and any defect recorded against the task elsewhere. **A defect already covered by an
   existing task is fixed inside that task** — do not open a parallel task for it (`TASK-15`), and do not renumber or
   replace the identifier (`TASK-01`, `TASK-02`).

### 17.2 While implementing

5. **Preserve and reuse correct existing code** (`OWN-19`, `FC-04`): extend the view model, service or model that already
   owns the behaviour; never fork a second one.
6. **Correct the relevant existing defects** in the same task that owns the affected behaviour.
7. **Implement only approved, missing functionality.** Unresolved business behaviour — a pending decision, an
   unapproved design state, a preliminary approval — is **not** implemented, and a provisional identifier is **not**
   activated (`docs/23` stays `PENDING APPROVAL`).
8. **Complete the required integrations** (routing, `AppContainer`, cross-feature contract) — a screen that is
   unreachable is not implemented (`C-01…C-13`).

### 17.3 Before a task is called complete

9. **Implement and execute the relevant tests.** Extending an existing suite is preferred to adding a parallel one; a
   failing assertion is never weakened to make a task pass.
10. **Verify pass, fail and boundary scenarios** from the register, on the evidence the environment allows. Anything not
    run is written **NOT RUN** — never implied as passing.
11. **Update the task status and the implementation evidence**: the register row, the sprint/contribution log, and the
    quoted build/test output.

### 17.4 Non-negotiable gates

- **Security, authorization, privacy, payment and data-integrity work is verified before the affected functionality is
  marked complete.** A written rule that has not been executed supports **no** claim of enforcement; a client-side
  denial is not a server-side decision (`SEC-F12-*`, `SEC-F17-*`, `F08-PR01…PR10`, C-09).
- **A pending decision blocks only its own part** (`TASK-16`, `FC-18`); independent approved work continues.
- **A grep result is evidence of a search, not proof of absence**: widen the search before writing *missing*.
- **Historical evidence is never restated as current evidence**: a CI result belongs to its SHA, and a green build is not
  a passed scenario.
