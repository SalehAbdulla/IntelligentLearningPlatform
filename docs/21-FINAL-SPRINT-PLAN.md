# 21, Final Sprint Plan: cloud media, a complete Firebase schema, and the layered app

> Written **29 Nov 2026** by M1 (Saleh Abdulla, 202300540), after verifying `develop` at
> `cbbb5bb` and reviewing M3's merged work. It supersedes nothing: [docs/19](19-PROTOTYPE-FINAL-SPRINT-PLAN.md)
> and [docs/20](20-BATCH-2-AUDIT-AND-SPEC.md) still describe the Figma/prototype sprint. This is
> the **app** sprint that gets the product to "done" and the evidence that goes with it.

---

## 1. Why this document exists

Two things happened at once this week.

1. **M3's work landed.** Tasbeeh's F06 study-plan lane is merged into `develop` (PRs #151–#163):
   the wizard's deadline validation, availability capture, re-planning that keeps history, and a
   reminder scheduler that reconciles pending notifications on every plan change. That is real,
   merged, tested behaviour and it is the largest single feature block on the app today.
2. **Two structural gaps were named out loud.** The app does not yet reach a cloud for the files
   it imports, and most of its Firestore collections are declared in `firestore.rules` but never
   written to by the app. Both are addressed below with a decision, not a workaround.

This document is therefore three things in one: **a verified status**, **the two engineering
decisions** (cloud media, layered structure), and **the dated backlog** that closes the gap before
the VIVA.

---

## 2. Verified state, 29 Nov 2026

Everything in this table was checked in the working tree, not recalled.

| Fact | Evidence |
|---|---|
| `develop` is the integration branch and is clean of my local work | `git log --oneline develop` → `cbbb5bb Merge pull request #161` |
| Local branch is one commit ahead: the pre-demo checklist | `docs/pre-demo-checklist` → `f69654a` |
| App source files | **334 Swift files** in `ios/StudyForge/StudyForge/` |
| Test files | **93** suites' worth in `ios/StudyForge/StudyForgeTests/` |
| Build toolchain | Xcode 27.2 · Swift 6.4.2 · `SWIFT_STRICT_CONCURRENCY = complete` · iOS 26.0 target |
| Firebase | `GoogleService-Info.plist` present locally (gitignored) → real project, emulator fallback in Debug |
| Firebase products linked | **Auth, Firestore, Functions only.** No `FirebaseStorage`, no `FirebaseAI` |
| `*.xcodeproj` | **forbidden to every member** by `tools/check-lane.sh`, so no new Firebase product can be added |
| Working tree vs `HEAD` | **537 entries on 29 Nov, resolved to 0**: 343 punctuation-only reverted, 26 sprint files committed, the remaining prior work landed in grouped commits (**D32**), six untracked Swift files tracked. See §2.3 |

### 2.1 What M3 shipped (and how to explain it in the VIVA)

| Commit | What it does | Why it matters |
|---|---|---|
| `b45d7b4` | Wires the reminder decorator into the production container | reminders are part of the real plan store, not a demo flag |
| `dd54141` | Pins the clock in the scheduler tests | the reconciliation logic is testable rather than time-dependent |
| `7e3dcc2` | Re-plan preserves history and progress | F06's "adaptive" claim is behavioural, not cosmetic |
| `462aea8` | Re-plan keeps history (PR #153) | as above, as a reviewable PR |
| `b824288` | Wizard deadline validation (PR #151) | stops a plan being generated for a past exam |
| `b734055` | Availability capture (PR #152) | the planner allocates against real study hours |
| `3133376` | Session reminders (PR #154) | F14 + F06 integration, 39 commits of tests |
| `AICostGovernorResetTests` | Daily allowance resets | ties the cost story in docs/04 §5 to code |

The honest summary for a marker: **F06 is the most complete feature in the app**, and its evidence
is a branch, a PR trail, a pinned-clock test suite, and a container wiring commit.

### 2.2 The gap that is not about features

```
Collection (docs/05)      Declared in rules      Written by the app today
users/{uid}               yes                    yes  (FirebaseProfileService)
collections, bookmarks    yes                    yes  (FirestoreBookmarkStore)
subscriptions             yes                    yes  (FirestoreSubscriptionStore, CF path)
materials                 yes                    NO   (FileMaterialStore, device only)
summaries                 yes                    NO   (FileSummaryStore)
decks, quizzes            yes                    NO   (FileDeckStore, FileQuizStore)
studyPlans                yes                    NO   (FileStudyPlanStore)
folders, groups           yes                    NO   (FileFolderStore, FileGroupStore)
progress, activityEvents  yes                    NO
aiUsage, aiCache          yes                    NO
```

The rules are *hardened for a backend that is not there yet*. That is the honest state, it is
already stated in `backend/README.md`, and closing it is the work in §5.

### 2.3 The working tree: resolved 29 Nov 2026 (was 537 files of apparent churn)

`git status` reported **537 entries** before this sprint, which is the number a reader sees in
VS Code's Source Control panel. Nothing was staged; the index was empty. The real composition:

| Group | Was | Now | What it was | Action |
|---|---|---|---|---|
| Punctuation churn | 343 | **0** | `—` replaced by `-` or `,` across text, comments and docs. No token changed. | **Reverted** with `git checkout --`, verified file by file |
| Sprint work | - | **0 pending** | The cloud-media seam, its tests, the docs and the plan | **Committed** on `feat/F02-cloud-media` |
| Real prior-session work | 115 | **0** | Genuine earlier edits: the dark-theme pivot, the `SFBadge`/`AuthFormChrome` adoption, `ProgressDashboardView`, rebuilt deliverables, Figma notes | **Landed** in grouped commits (**D32**) |
| Untracked | 66 | **0** | Six Swift files the app compiled, `docs/19`/`20`, the Figma audit scripts, proof folders | **Tracked**, plus `__pycache__` now ignored |

`git status` went from **537 entries to 0**. Every file above was either reverted because it
carried no change, or committed because it did.

**How "revert" was decided, not guessed.** Each modified file was compared to `HEAD` with the
rule: *the alphanumeric token sequence, line by line, must be identical.* A punctuation pass
leaves that sequence untouched; any real edit - a changed word, number, identifier or flag -
changes it. 343 files passed and were reverted. Then the whole 962-test suite was re-run and
**stayed green**, which is the empirical proof that no behaviour lived in those files.

**The one that was not cosmetic, now fixed.** Six Swift files that the app **compiles** were
untracked - `SignedInShellView`, `SFTabBar`, `SFBadge`, `SFProgressBar`, `AuthFormChrome` and
`SFTabBarTests` - so a fresh clone could not build. They are tracked as of `fd0364c`, and a
detached worktree of the committed tree is what the build below was verified against.

**What that build then found, and why it matters more than the cleanup.** Building the *committed*
tree - not the working directory - failed:

```
Features/Summaries/SummaryScreenModels.swift:145:28: error: type 'L10n' has no member 'summaryLanguageArabic'
** BUILD FAILED **
```

`SummaryScreenModels`' `OutputLanguage.optionTitle` referenced a localisation key that had never
been declared in `L10n`. **`develop` had not built from a clean checkout since that commit
(`c60f3b07`, F03) landed**, and nobody noticed because every working copy "fixed" it locally by
deleting the `.arabic` line. This is the single best argument for the C0 check being in the
definition of done: a green local suite proves the working directory, not the repository.

**Resolved as D31: one language.** The two states disagreed - the committed tree had `.arabic`
plus (now) its keys, the working tree had removed Arabic entirely. The team's call was
**descope**, so the branch now has a single language: `OutputLanguage` is `.english` only, the
lenient decoder still accepts an old document that says `arabic`, the two keys are gone, and
`ar` is out of `knownRegions`. `check-strings.py` reports **923 keys**, `check-l10n-refs.py`
reports every reference resolving, and the guard runs in CI so a dangling key cannot come back.

---

## 3. Decision D29, cloud media without Firebase Storage

### 3.1 The constraint, restated

D24 (docs/09) closed the Storage question: `projects.defaultBucket.create` needs **Blaze**, this
project reports `billingEnabled: false`, and billing setup fails with `OR_BACR2_59`. So the
Firebase Storage bucket does not exist and cannot be created by this team this term. Two further
facts sit on top of that:

- `FirebaseStorage` is not linked, and **linking it would require editing `*.xcodeproj`**, which
  `tools/check-lane.sh` refuses to every member including the owner.
- D24's accepted cost was: *a material does not roam between a student's own devices, and a shared
  folder cannot show a group member the PDF it is discussing.*

### 3.2 The decision

**Send imported source files to a media host over plain HTTPS, with an unsigned upload preset, and
keep the record and the extracted text exactly where they are.**

| Question | Answer |
|---|---|
| Which host | Cloudinary's free tier, reachable at `https://api.cloudinary.com/v1_1/{cloud}/{raw\|image}/upload` |
| Why this and not Firebase Storage | no Blaze plan (D24), no `*.xcodeproj` edit (lane guard), no Swift package, works in the Simulator |
| What the client holds | **cloud name + unsigned upload preset.** Never the API secret |
| Why not the secret | it can delete and overwrite every asset in the account; a key in an iOS binary is a published key |
| What an unsigned preset can do | **add** assets only, scoped to a folder and an allow-list on the provider side |
| Where the file's location is recorded | `materials/{id}.storagePath` in Firestore, exactly as docs/05 §3 specifies |
| What stays local | the material record, the extracted text, its `textHash`, and the on-device vector index (docs/05 rule 9) |
| What this does NOT change | generation is still grounded on extracted text; tier 0 still runs on-device; nothing about the privacy story in F15 moves |

### 3.3 What is already implemented (this sprint, today)

| File | Role | Layer |
|---|---|---|
| `Core/Materials/MediaStorageService.swift` | the port: `upload(_:fileName:kind:) -> StoredMedia`, `MediaKind`, `MediaUploadLimits`, `MediaStorageError` | **Service port** |
| `Core/Materials/CloudinaryMediaStorageService.swift` | the adapter: one `multipart/form-data` POST, response decoding, refusal mapping | **Data (remote)** |
| `Core/Materials/InMemoryMediaStorageService.swift` | the double every preview, test and `-seedDemo` launch uses | **Data (fake)** |
| `Core/Config/MediaCloudConfiguration.swift` | `CLOUDINARY_CLOUD_NAME` + `CLOUDINARY_UPLOAD_PRESET`, environment then `Info.plist` | **Config** |
| `App/AppContainer.swift` | `let media: any MediaStorageService`, wired to `CloudinaryMediaStorageService()` in `live()` | **Composition root** |
| `Core/Materials/Material.swift` | `storagePath` + `isInCloud`: the wire field docs/05 §3 names, `nil` meaning "device only" | **Domain** |
| `Features/Library/ImportMaterialViewModel.swift` | best-effort upload on PDF import; size checked before the bytes are read; a failure can never fail the import | **Presentation (use case)** |
| `StudyForgeTests/MediaStorageServiceTests.swift` | 13 tests: happy path, request shape, refusals, transport, the double | **Test** |
| `StudyForgeTests/ImportMaterialTests.swift` | 4 new tests: upload success records the path, unconfigured imports anyway, failed upload imports anyway, oversize is never read | **Test** |

**To switch it on:** create a free Cloudinary account → Settings → Upload → *Add upload preset* →
signing mode **Unsigned**, folder `studyforge` → then set the two values in the Xcode scheme (or
`Info.plist`). Until then the service reports `isConfigured == false` and the UI is expected to say
so rather than spin. No secret ever enters this repository.

### 3.4 What is deliberately NOT in this slice

- **Deletion.** The unsigned preset cannot delete, by design. Retention is a server-side job
  (docs/05 rule 4), and pretending otherwise in a client would be a false claim.
- **Compression.** `MediaStorageService` sends what it is given; the compressor stays in the import
  path where it already belongs.
- **The Firestore write.** `storagePath` is persisted when the material write itself moves to
  Firestore (§5, task D1), so the record has exactly one owner of truth rather than two.

---

## 4. Decision D30, the layer boundaries, and what "best practice" means HERE

### 4.1 The problem with a big-bang restructure

The app is 334 files and 962 passing tests. A "clean architecture" rewrite in the last two weeks
of term is how projects stop working. The industry practice that actually applies is not *move
every file*; it is **make the boundaries explicit, then migrate the domain you are already
touching**. So this section names the layers, states the dependency rule, and gives the physical
home for each so migration is mechanical.

### 4.2 The four layers (dependency rule: arrows point INWARD, never out)

```
Features/<Feature>/View  →  ViewModel  →  Service (use case)  →  Data (repository)  →  Port
      SwiftUI                @Observable      business rules        Firestore / file / HTTP     protocol
```

| Layer | Responsibility | Lives in | May depend on |
|---|---|---|---|
| **Presentation** | render state, forward intents. No IO, no Firebase, no formatting rules | `Features/<Feature>/` | ViewModel only |
| **Application (Service)** | one use case per method, orchestration, policy (quota, ordering, provenance) | `Core/Services/` — **new**, and `Core/<Domain>/` where a service already exists | Ports + domain models |
| **Data (repository)** | persistence and transport: mapping to/from documents, retries, caching | `Core/Data/Remote/`, `Core/Data/Local/` — **new**, plus the existing `File*Store` / `Firestore*` types | Ports + domain models |
| **Domain** | values and rules with no IO. `Material`, `StudyPlan`, `SpacedRepetition` | `Core/<Domain>/` models, `Core/Scheduling/` | nothing |

**Where the ports live.** A protocol (`MaterialStore`, `MediaStorageService`, `AuthService`) is a
Domain-side *contract*; its implementations are Data. That is why `FileMaterialStore` and
`InMemoryMaterialStore` sit beside the protocol today and why the new media types follow the same
shape. This is the smallest change that makes the rule true, and it is what `AppContainer` already
enforces: nothing reaches for `FirebaseFirestore.firestore()` from a view.

### 4.3 The naming convention (one rule, no exceptions)

| Suffix | Means | Example |
|---|---|---|
| `*Store` | a repository behind a protocol, by collection or domain | `StudyPlanStore`, `FirestoreStudyPlanStore`, `FileStudyPlanStore` |
| `*Service` | a use case with policy in it | `MediaStorageService`, `CoachService`, `StudyPlanner` |
| `*Mapper` | document ⇄ domain translation, pure, unit-tested with no Firebase | `BookmarkFirestoreMapper` |
| `*Configuration` | runtime settings read from environment/plist, never secrets in source | `MediaCloudConfiguration` |
| `InMemory*` / `File*` / `Firestore*` / `Cloudinary*` | the four implementation families | — |

**Two rules that keep this honest**, and both are checkable by a reviewer:

1. A `View` file that contains `import Firebase` or a `FileManager` call is a defect, full stop.
2. A `Firestore*` implementation is only ever tested through its mapper. The test target links no
   Firebase product (docs/04 §8, D23), so a mapper that is not pure does not compile in tests,
   which is the guard that stops the mapping logic drifting into the adapter.

### 4.4 Migration order (cheapest first, demo-critical first)

| Step | Domain | Why first | Risk |
|---|---|---|---|
| 1 | **Media** (done) | the seam is new, so it was written in the right shape from the start | none, nothing else calls it yet |
| 2 | **Materials metadata** | it is the record every other artefact points at | medium, one store + one mapper |
| 3 | **Bookmarks / subscriptions** (already Firestore) | proves the pattern end-to-end | low, they already work |
| 4 | **Summaries, decks, quizzes** | derived artefacts, all append-only, same shape | medium, three stores |
| 5 | **Study plans, folders, groups** | more complex, and F06 just churned `StudyPlan` | highest, schedule last |
| 6 | **Admin, tutor, notifications** | local-first is defensible in the VIVA; least demo value | low value, do not start unless time allows |

**Explicitly out of scope:** a DI framework, a third-party networking library, SwiftData
re-architecture. `AppContainer` + protocols already IS the industry pattern for an app this size,
and the rubric rewards work you can defend, not dependencies you cannot explain.

---

## 5. The backlog: 30 Nov → 13 Dec

Two weeks. Every task below names an owner, a lane that `tools/check-lane.sh` already permits, and
an acceptance test — a task without an acceptance test is not on this list.

### Sprint 5 · 30 Nov – 6 Dec, "cloud + database"

| # | Task | Owner | Lane | Done when |
|---|---|---|---|---|
| **A1** | ✅ Media port, Cloudinary adapter, config, in-memory double, 13 tests | M1 | `Core/Materials/`, `Core/Config/` | `MediaStorageServiceTests` green (13/13) |
| **A2** | ✅ Import path uploads the source and records `storagePath` on the material | M1 | `Core/Materials/`, `Features/Library/` | done 29 Nov: `Material.storagePath`, best-effort upload in `ImportMaterialViewModel`, `media` threaded through `MaterialLibraryView` / `ImportMaterialView`, 4 new tests (success, unconfigured, failed, oversize) |
| **A3** | Library row shows "in the cloud" and opens the remote file when it is not local | M1 | `Features/Library/` | aeroplane-mode test: local copy opens, absent copy explains itself |
| **A4** | Real Cloudinary account, unsigned preset, values in the scheme + `.env.local` template | M1 | `docs/`, `tools/` | `isConfigured == true` on a signed Simulator build, one real upload recorded |
| **C0** | ✅ Land the untracked app source (`SignedInShellView`, `SFTabBar`, `SFBadge`, `SFProgressBar`, `AuthFormChrome`, `SFTabBarTests`) so a fresh clone builds | M1 | `App/`, `DesignSystem/`, `Features/Auth/` | done 29 Nov: five `feat` commits + `test`, `fd0364c`; a detached worktree of the committed tree is built as the proof |
| **B1** | `MaterialFirestoreMapper` + `FirestoreMaterialStore` (metadata only, never the text body) | M1 | `Core/Materials/` | mapper tests; a material written from device A is readable on device B |
| **B2** | `SummaryFirestoreMapper` + `FirestoreSummaryStore`, `DeckStore`, `QuizStore` | M2 | `Core/Summaries/`, `Core/Flashcards/`, `Core/Quizzes/` | three mappers tested; a generated summary survives a reinstall |
| **B3** | `StudyPlanFirestoreMapper` + `FirestoreStudyPlanStore`, keeping M3's reminder decorator OUTSIDE it | M3 | `Core/Planning/` | F06's 39-commit suite still passes unchanged; plan syncs |
| **B4** | `FolderFirestoreStore` + `GroupFirestoreStore` (members subcollection first) | M4 + M5 | `Core/Folders/`, `Core/Groups/` | two accounts see the same shared folder |
| **B5** | Rules tests for every newly-written path; deploy rules only after they pass | M1 | `backend/` | `npm test` in `backend/` green, then `firebase deploy --only firestore:rules` |

**The rule that makes Sprint 5 safe:** the `File*Store` implementations are **not deleted**. Each
domain gets a Firestore store behind the same protocol, `AppContainer.live()` chooses, and the file
store stays as the offline fallback and as the thing the tests use. Nothing is migrated by deletion.

### Sprint 6 · 7 – 13 Dec, "hardening + VIVA"

| # | Task | Owner | Done when |
|---|---|---|---|
| **C1** | Full regression: build + whole suite, on a clean simulator | M1 | test count recorded in `ios/README.md`, zero warnings |
| **C2** | `research/demo/pre-demo-checklist.md` walked end to end, twice | all | every box ticked, on the demo device |
| **C3** | Each member rehearses two features and their own commits | all | `git log --author` output matches what they can explain |
| **C4** | Docs 04/05/09 updated to match the shipped reality (D29, D30, Firestore coverage) | M1 | no doc claims a store that does not exist |
| **C5** | Feature freeze + tag `demo-v1` | M1 | tag pushed, `develop` merged to `main` |

### What we are explicitly NOT doing

- Rewriting the file stores.
- Adding Firebase Storage (impossible: Blaze + lane guard, D24/D29).
- A combined "big fix" branch. One task, one branch, one PR — that is the sprint evidence.

---

## 5A. Finishing the app end-to-end: the single path to "done"

The sprint backlog in §5 is organised by *who does what*. This section reorganises the same work
by **what the app must do**, in the order that finishes it, so nothing can be skipped and nothing
double-counted. Six gates, each with a binary acceptance test; the app is "done" when all six pass
on a device that was freshly installed.

```
G1 clean repo  →  G2 cloud media  →  G3 database  →  G4 the loop  →  G5 hardening  →  G6 VIVA
```

### G1 · The repository builds what we demo (29 Nov — **passed**)

| | |
|---|---|
| **What** | A clone of `feat/F02-cloud-media` builds and tests with no local files beyond `GoogleService-Info.plist` and `.env.local`. |
| **Why first** | Everything else is measured against this. It was failing: `develop` referenced two localisation keys that never existed (D31). |
| **Proof** | detached worktree build → **BUILD SUCCEEDED**; `git status` → **0 entries**; suite → **966 tests / 142 suites**. |
| **Owner** | M1. |
| **Test** | `git worktree add --detach /tmp/x HEAD && xcodebuild build` exits 0. |

### G2 · An imported file reaches the cloud (30 Nov — credentials half done)

| | |
|---|---|
| **What** | Cloudinary unsigned preset live; an imported PDF appears in the Media Library and its `storagePath` is on the material; the library shows which items are in the cloud and can open a remote one (A3, A4). |
| **Blocker today** | The **preset name** in `.env.local` is a 36-character token, not a preset. Create one: Settings → Upload → *Add upload preset* → **Signing Mode: Unsigned** → name `studyforge_unsigned`. |
| **Proof** | `bash tools/check-cloudinary.sh` → `PASS`. |
| **Owner** | M1. |
| **Test** | Import a PDF on the Simulator; the material's `storagePath` is non-nil and `res.cloudinary.com/<cloud>/raw/upload/...` opens in Safari on another device. |

### G3 · The database is real, not declared (1–5 Dec)

The eleven collections in §2.2 that the app writes to a JSON file instead of Firestore. Each one is
the same shape of task, which is why they can run in parallel across members:

1. a pure `*FirestoreMapper` (document ⇄ domain), tested with no Firebase;
2. a `Firestore*Store` behind the **existing** protocol;
3. `AppContainer.live()` chooses it; the `File*Store` stays as the offline fallback;
4. rules tests in `backend/` before any deploy.

| Order | Collection | Owner | Why this order |
|---|---|---|---|
| 1 | `materials` | M1 | Every other artefact cites a material |
| 2 | `summaries`, `decks`, `quizzes` | M2 | Append-only, identical shape, his own features |
| 3 | `studyPlans` + sessions | M3 | F06 just churned the model; her suite is the regression test |
| 4 | `folders`, `groups` | M4 + M5 | Needs the members subcollection first |
| 5 | `progress`, `aiUsage` | M1 | Read by the dashboard; write once the rest exist |

**Gate:** two accounts, two devices — a material imported on A is summarised on B, and the tutor
account sees the review queue entry.

### G4 · The core loop runs end-to-end on a fresh install (6–9 Dec)

Sign in → import → extract → summarise → make cards → review → make a quiz → take it → plan
generated → dashboard populated → remind → coach answers with a citation. No dead ends, no
placeholder values, and every number traceable to a store.

| | |
|---|---|
| **Test** | The pre-demo checklist (`research/demo/pre-demo-checklist.md`), walked twice, on an erased Simulator and on a physical device. |
| **Owner** | All; M1 runs it. |
| **Failure it catches** | The classic: works on the machine that built it, fails on a clean install with no seeded data. |

### G5 · Hardening (10–12 Dec)

| Task | Owner | Acceptance |
|---|---|---|
| Aeroplane-mode pass over every screen | M1 | Each screen renders a real state, none hangs |
| Accessibility pass (VoiceOver, AX5, contrast) | M4 | Every control announces a label; layout survives AX5 |
| Rules deployed and the audit re-run | M1 | `backend npm test` green, then `firebase deploy --only firestore:rules` |
| Zero warnings, suite recorded | M1 | Build log has no warnings; count in `ios/README.md` |
| Feature freeze | all | Tag `demo-v1`; only `fix/` branches after |

#### F13 correction evidence (10 December 2026)

**Academic delivery scope (J-11):** Card, BenefitPay and Apple Pay use the labelled Development simulator. Verify success, failure, cancellation and pending on all three methods. Success writes a demo receipt and entitlement, then Done returns to the originating feature. External payments, credentials and Tap sandbox verification are future provider work. KNET remains history-only.

- **Checkout / N3:** Previously, receipt Done always opened a new management screen. `PaywallView` now refreshes allowance and entitlement before dispatching the completion context. Existing management reloads its subscription and receipts and closes its upgrade route. The locked-feature callback is available for F03 adoption after review.
- **Restore / N6:** `PaymentGateway.currentEntitlement` separates display from explicit restoration. `StoreKitGateway.restoreEntitlements` now returns no purchase when StoreKit has no qualifying transaction, while preserving the independent subscription record. Verified purchases still persist through the store.
- **Lifecycle / N7:** `PaywallViewModel.currentPlan` shows Free for an expired paid record. `ManageSubscriptionView` offers local cancellation only through the simulator; provider renewal cancellation requires a provider flow.
- **Evidence:** The worktree checks passed 59 backend unit cases, localization and design-token consistency. New cases `completionContexts`, `expiredEntitlementShowsFree` and `emptyRestorePreservesIndependentEntitlement` are pending Xcode execution. Demonstrate receipt Done from direct checkout and from Settings, decline without a grant, and a no-purchases restore while an independent entitlement survives.
- **Attribution:** Saleh's original F13 baseline is PR #30. Tasbeeh's earlier reset regression is PR #147. WIP backup `c5e5efb5` contains recovered and assisted work. This correction is a separate, uncommitted delta under Tasbeeh's direction. Fatema is the assigned tester.

### G6 · VIVA readiness (13 Dec)

Every member presents **two features they can defend** and their own `git log --author` trail. The
questions to rehearse are in [doc 11](11-APP-IMPLEMENTATION-VIVA.md); the two this document adds are
*"why is the file in a cloud host instead of Firebase Storage"* (D29) and *"why did the repository
not build, and what stops it happening again"* (D31, `tools/check-l10n-refs.py`).

### What "done" does not include

Arabic output (D31), real Tap payments (needs Blaze + a merchant account), Firebase Storage,
offline write-sync beyond the file-store fallback, and the admin/tutor collections in Firestore.
Each is written down as a decision or a limitation, which is the difference between a scoped
project and an unfinished one.

---

## 6. Definition of done, per task and for the sprint

A task is done when **all four** are true, not when the code compiles:

1. The file sits in a layer that matches §4.2, and its name matches §4.3.
2. A test covers the failure it is most likely to hit in a demo (a refusal, an empty state, a
   re-entry), not only the happy path.
3. `bash tools/check-lane.sh owner` (or the member's form) passes, and the commits are one file
   each with a `feat(Fxx):` / `fix:` / `docs:` message.
4. The claim is written down where a marker can find it: `docs/21` here, `backend/README.md` for
   rules, `ios/README.md` for the build/test count.

The sprint is done when the app is **demonstrable on a clean install, in aeroplane mode, with a
second device**, and every number in the docs was measured rather than remembered.

---

## 7. Risks this plan carries, stated up front

| Risk | Likelihood | Mitigation |
|---|---|---|
| Cloudinary free tier changes its unsigned-preset policy | low | the port is provider-agnostic; one adapter file changes, nothing else |
| Firestore store for F06 breaks Tasbeeh's reminder decorator | medium | the decorator wraps the PORT (`StudyPlanStore`), so a new inner store cannot change its behaviour; her suite is the regression test |
| Two stores disagree during migration (file + Firestore both live) | medium | `AppContainer.live()` picks exactly one per domain; the file store is only a fallback, never a mirror |
| Firestore cost from unindexed list queries | low | docs/05 rule 5 is paginate-at-20 + an index per query; a new query without an index fails loudly in the emulator |
| Demo runs out of time on Sprint 5 | medium | §5's order is demo-critical first: media (A) before summaries (B2), plans (B3) last |
| The test count grows and the docs drift again | high, it already happened | C1 records the measured number; this document cites 947, not 723 |

> **On the test count.** `ios/README.md` said *"723 tests in 117 suites"*. On 29 Nov, before this
> sprint touched anything, the suite on `develop` reported **947 tests in 141 suites**, all passing.
> With this sprint's new media suite, the same command now reports **962 in 142**.
> Both figures are corrected in `ios/README.md`, because a stale figure in a status table is exactly
> the kind of claim a VIVA examiner checks.
