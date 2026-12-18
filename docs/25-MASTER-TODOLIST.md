# 25, Master TODOLIST: the road to a finished app

> **Owner:** Saleh Abdulla · `202300540` · M1 (data, auth, admin + project level) ·
> **Last verified:** 1 Dec 2026 · **Branch:** `feat/F02-firestore-data-layer` · `git status: 0`
>
> This is the single list of what is finished, what is left, and what is blocking it.
> It is written so that either of us can read it cold. Everything ticked below was **measured**,
> and the command that measured it is named beside it.
> Companions: [doc 21 plan](21-FINAL-SPRINT-PLAN.md) · [doc 23 data layer](23-FIRESTORE-AND-REALTIME.md) · [doc 24 integration](24-TEAM-INTEGRATION-STATUS.md).

---

## 0. The graded submissions (this is the hard deadline)

The course assesses **four sprints**. Each sprint is graded **twice**: a **Moodle document** (each student
submits their own) and an **in-person explanation in the first session of the following implementation
week**. Per the tutor's 2 Dec email, **missing either part costs at least 50% of that sprint's grade**, and
the work explained must match the work submitted. The required document contents are mapped item by item in
[`26-SPRINT-EXECUTION-AND-HUMAN-TEST.md`](26-SPRINT-EXECUTION-AND-HUMAN-TEST.md) §8. Two dates are known:
**Sprint 1 due Sat 5 Dec 2026 23:59**, **Sprint 2 due Sat 12 Dec 2026 23:59**.

| | **Sprint 1** | **Sprint 2** | Sprint 3 | Sprint 4 |
|---|---|---|---|---|
| Due | **Sat 5 Dec 2026, 23:59** | **Sat 12 Dec 2026, 23:59** | TBC | TBC |
| Directory | `research/submissions/sprint-1-2026-12-05/` | `research/submissions/sprint-2-2026-12-12/` | — | — |
| PDF | ✅ **built, 12 pages** — `bash tools/build-sprint-pdf.sh sprint-1` | ⬜ scaffold (README lists what to fill) | ⬜ | ⬜ |
| Evidence | ✅ commits, tests, Firestore read, deployed rules | ⬜ | ⬜ | ⬜ |
| Screenshots | ✅ 4 captured (`assets/`) | ⬜ | ⬜ | ⬜ |
| In-person assessment | ⬜ rehearse the two features you will defend | ⬜ | ⬜ | ⬜ |
| Moodle upload | ⬜ | ⬜ | ⬜ | ⬜ |

**Sprint 1 content (what I personally did, 29 Nov – 5 Dec):** cloud media (D29), the Firestore data
layer and `materials` (D34), four production defects found and fixed, the deployed-rules guard, and
the documentation set that makes the state auditable. Everything in §1 is fair game for the
assessment because it is mine and I can explain it.

---

## 1. DONE — measured, with the evidence beside it

### 1.1 The app and its features

- [x] **17 of 17 features implemented**, each with its own tests — `docs/02` master table, verified by
      `tools/verify-docs.py` → *"master-table rows: 17, F01..F17 present: True"*
- [x] **1057 tests in 152 suites pass** — `xcodebuild test`, suite log in
      `research/submissions/sprint-1-2026-12-05/evidence/tests.txt`
- [x] **A clean checkout builds** — detached worktree of the committed tree → `BUILD SUCCEEDED`
- [x] **Dark-only theme** landed (D33-era pivot), design-system components `SFTabBar`, `SFBadge`,
      `SFProgressBar`, `AuthFormChrome` now tracked instead of untracked
- [x] **Arabic descoped** (D31): one language, lenient decoder, no dangling keys
- [x] **M3's F06 clock-consistency fix verified and merged** — 951 green in isolation, 973 after merge

### 1.2 My own features (F01, F02, F14)

- [x] **F01 auth, roles, onboarding** — sign-in, verification, role routing, profile gate
- [x] **F01 profile wizard can go backwards** — `ProfileSetupStep.previous`, `goBack()`, Back control
      + accessibility hint, 3 tests (found missing on a device, 29 Nov)
- [x] **F01 only students are gated by the student wizard** — admins/tutors no longer asked
      "How you learn best"
- [x] **F02 library + import** — PDF/paste → on-device extraction → library
- [x] **F02 cloud media (D29)** — `MediaStorageService` port, Cloudinary adapter over `URLSession`,
      in-memory double, runtime config (no secret on the device), best-effort upload on import,
      17 tests across the two suites
- [x] **F02 `materials` in Firestore (D34)** — pure mapper (8 tests), `FirestoreMaterialStore` behind
      the existing protocol, wired in `AppContainer.live()`
- [x] **F02 proven against the live project** — material document read back with `ownerUid`,
      `textHash`, 71 chars inlined, `visibility: private` (`evidence/firestore-read.txt`)
- [x] **F14 notifications** — local notifications, preferences, reminder scheduling

### 1.2a Front-end fidelity — role layouts and the five student roots (15 Dec 2026)

- [x] **Role-accurate shells** — `RoleShellView` routes student → five-tab spine, tutor → `DARK_99`
      card dashboard, admin → `DARK_109` card dashboard, per docs/03 §5's measured statement that
      neither role home has a tab bar. Profile (and sign-out) in every shell's toolbar; a
      "Your study tools" card keeps Library · Study · Progress one tap away. `RoleShellTests`.
- [x] **Tutor tab bar (D35, 19 Dec 2026)** — the tutor now has the student's floating `SFTabBar` (generalised over `SFTabItem`, student bar pixel-identical): **Studio · Courses · [raised Create] · Review · Profile**. The centre **Create** button presents `CourseEditorView(course: nil)` as a sheet; on close the courses reload and the Courses tab is selected. **Review** carries a pending-count badge (hidden at 0, `99+` above 99) fed by a shell-owned `TutorReviewLoader` (one concurrent `reviewItems(courseId:)` per course; pure `TutorReviewAggregation` for grouping / filter / count). Notification targets route per tutor tab (`NotificationTarget.tutorTab`); `RoleShell.tutorCards` → `.tutorTabs`; the **admin stays card-based** and the student spine is untouched. Not tabbed: J08, J10, J09, assignments (not built). `TutorTabTests`, `RoleShellTests`. Studio slimmed: hero · tiles · "Recent courses" carousel (max 5, "See all" → Courses tab) · study tools · DEBUG Development; the full course list (search, Active/Archived, archive swipe) is the Courses tab.
- [x] **B05 Home** — "Good morning/afternoon/evening," over the **first** name with the streak pill
      (`SFGreetingHeader`, `SFGreetingHeaderTests`), the design's **two tiles** (cards due, quizzes),
      quick actions, and the nine-row link index moved to DEBUG — the bar owns those roots.
- [x] **C08 Library** — real "Newest / Title" sort (`LibrarySortTests`) and the overflow menu that
      now holds folders, bookmarks and groups (docs/03 §5 files them under this tab).
- [x] **H01 Study** — "Try asking" heading, chevroned suggestion rows, the frame's scope line
      ("Searching: N materials · M pages", summed from `Material.pageCount`, materials-only when no
      page counts exist), and a composer with a circular send button.
- [x] **G10 Progress** — the frame's order: stats → activity this week → subjects → goal → radar →
      weak topics.
- [x] **B06 Profile** — centred identity, real stat row (`SFStatRow`, same snapshot as G10), badge
      strip earned from thresholds (`ProfileBadges`, `ProfileBadgesTests`), shortcut card; the
      "why this is missing" note is deleted from the screen.
- [x] **Persona** — `.preview` and the seeded student are **Saleh Abdulla**
      (`202300540@student.polytechnic.bh`), matching the frames that were drawn for him; `-seedRole
      student|tutor|admin` reaches each shell in one launch, and `-seedDemo` now seeds a plan whose
      sessions are today, so B05's hero card renders real rows.

### 1.2b F01 / F02 / F14 end-to-end (15–16 Dec 2026)

Five phases, each with a build and a green suite (`tools/test-ios.sh`, dedicated device), each
committed on its own:

- [x] **F02 Course Library** (`879e6918`) — C01/C02, derived from the student's own enrolment plus
      filed materials; unknown course ids shown as ids; "Unfiled" so nothing is invisible.
- [x] **F02 Photo import** (`c222a991`) — Vision OCR on the original bytes, then C04's 2000 px
      downscale; success is a state (title, characters, before/after size, course) not a dismissal.
- [x] **F02 Reader + actions** (`26432fac`) — C10 splits extracted text at the page markers, C11
      routes to the four generators. The reader shows text, not a PDF canvas: the store owns the
      file path and widening that seam is a data-layer change, not a UI one.
- [x] **F14 deep links + badge** (`2c8087be`) — `NotificationTarget` was stored and never read;
      rows now push the screen it names, and the icon badge comes from the same unread count.
- [x] **F01 pending approval** (`48d7b98b`) — a screen, not a two-line note; keyed on the GRANTED
      role so it disappears on approval. No "check again" button, because the app cannot grant or
      refresh a claim from there.

Recorded gaps, each with its reason rather than an omission: thumbnails and bookmarking (F02),
expiry re-auth + tutor first-run wizard (F01). Evidence:
`research/submissions/sprint-2-2026-12-12/evidence/ui-pass/`.

- [x] **Per-account local library** (`FileMaterialStoreScopingTests`, 4 cases) — the store kept one
      `materials.json` for the whole app, so a second student signing in on a shared device saw the
      first one's PDFs. Each account now has `materials-<uid>.json`, the uid resolved **per call**
      (the store outlives a sign-out), the old file adopted by the first account that reads it, and
      `deleteEverythingForCurrentOwner()` as the primitive M14's checkbox needs.

- [x] **Foreground banner + reminders list** — iOS drops a notification while the app is open unless
      a delegate says otherwise, so every F14 path that worked was retroactive; `ForegroundNotificationPresenter`
      now presents banner/list/sound (not badge — the app mirrors its own unread count). Settings →
      *Scheduled reminders* lists what the system will deliver and cancels through the same seam the plan
      store writes through, backed by `pendingRequests()` on the scheduler protocol.

- [x] **Banner taps route (`NotificationRoute`, 11 tests)** — the delegate holds no views, and the
      five tab roots had no shared navigation path, so a tapped notification used to just open the
      app. The delegate now states an intent: the scheduler puts the target and the notification id
      in the banner's `userInfo`, `didReceive` writes a pending `NotificationRoute`, the shell moves
      to the tab that OWNS the destination (`NotificationTarget.owningTab` — decks/quizzes/groups/
      plan → Home, progress → Progress), and that root pushes `NotificationTargetView` inside its
      own stack. Ownership rather than eagerness is what the tests pin: a root takes only what
      belongs to its tab, so a tap can never be shown under the wrong tab; a tap is taken once; a
      new tap replaces an unseen one. Landing also marks the tapped row read through the same
      `NotificationStore` the inbox writes to. The tutor/admin card shells have no tabs — they
      adopt any target (`notificationDestinationsAny`), the same destination table the inbox uses.

- [x] **Sign-out choice** (`SignOutCoordinatorTests`, 4 cases) — M14 answers the question the app had
      been dodging: what happens to what is on the device. Two named actions rather than the frame's
      checkbox (a checkbox defaults to a state the student did not choose), the destructive one shown
      only when the container actually holds per-account copies, and clearing **before** the session
      ends because the store scopes by the signed-in account. The old dialogue's copy also changed: it
      claimed materials "stay safely in your account", which was untrue for a library that lives on
      the device.

- [x] **Session-expiry notice** (`SessionEndTrackerTests`, 5 cases) — Firebase reports an expired token
      and a chosen log-out identically, so the app records which it was itself (`SessionEndTracker`:
      it knows when *it* called `signOut()`). The log-in screen now says "Your session expired, so we
      logged you out" instead of reciting a log-out the student did not perform. A notice, not the
      planned re-auth sheet: Firebase email/password has no silent re-auth, so the sheet's promise
      ("confirm and resume") cannot be kept — this screen *is* the re-auth step. It also refuses to
      guess for a launch whose saved token had already lapsed, because nothing distinguishes that
      from a first-run install and crying wolf is the failure that matters.

- [x] **Pasted link** (`PastedLinkTests`, 6 cases) — C03's fourth source, and the one "your call" I could
      settle without you: the page is **not fetched**, the URL becomes the material's `text`, so nothing
      behind a log-in or a paywall is copied, `http`/`https` only, and the same link pasted twice is a
      duplicate by the same hash check as any other import. A title is derived from the path when the
      student does not type one.

- [x] **Library covers** (C08, `MaterialCoverTests`, 6 cases) — a row leads with a rendered page image
      instead of a type icon. Derived, not stored: the app keeps no original bytes (a material is its
      text), so the JPEG is rendered once at import while the bytes are in hand, at a 240 px edge with
      renderer scale pinned to 1. Per account, and cleared by M14's "remove offline copies" via
      `CompositeOfflineClearing`. Two of the six tests failed first and were real bugs: a cache keyed by
      material id alone (second account served the first one's cover from memory) and a 3× render.

### 1.2c Where the remaining gaps are, precisely

Each of these is a named decision rather than an unfinished screen:

- **F02 thumbnails** (C08) — `MaterialStore` exposes text and metadata, not the file path, so a
  thumbnail would have to re-render from extracted text or widen the store's contract.
- **F01 tutor first-run wizard** — the tutor dashboard's empty state already offers Create course and
  the editor explains itself; a second wizard would duplicate `CourseEditorView`.
- **Landscape** — no orientation control exists in `simctl`; needs a device or manual rotation.

- [x] **C06 "Generate now"** — the import success state carries the just-imported material and a primary button that opens C11's `MaterialActionsSheet` for it, from the library, Home and C02's course detail. Shown only when the caller passes a generate closure; the view model's `importedMaterial` is pinned by a test, including the duplicate "Keep both" path.

- [x] **C09 filter: type and tag** (`LibraryFilterTests`, 6 cases) — `MaterialFilter` narrows the library on top of the search query (both facets AND together; the filter narrows the results rather than replacing the query), the sheet offers only the sources and tags the library actually holds, a toolbar button lights when a filter is active, and the active-filter chips use `SFChoiceChip`/`SFChipFlow` (tapping one clears that facet). Course, date and has-AI-artefact remain recorded, not faked: each needs a join the filter does not have.

### 1.2d UI pass — tab bar, Library, Study, Progress, Profile, Home (17–18 Dec 2026)

Seven steps, each built and green (`tools/test-ios.sh`, 1193 tests / 173 suites) and committed
on its own. UI only: no models, view-model logic, protocols, Firebase or dependencies changed;
dark-only kept; every new token string went into both catalogues and the guards passed.

- [x] **Tab bar** (`4bbdb2e6`) — four regular tabs + a 64 pt raised, accent-gradient Study
      button (still a tab), long-press shortcuts routed to the owning tab, gradient fade behind
      the bar; `SFTab.regularTabs`; 3 L10n keys.
- [x] **Library** (`638fe520`) — the row that squeezed its title to "Data Struc…" is a material
      card now (tile · title ≤ 2 lines · one-line subtitle · `fixedSize` status chip · one … menu);
      large title, `.searchable` only, sort + secondary destinations merged into one menu, one
      "+", designed empty card.
- [x] **Study** (`5f86ab45`) — title, compact scope chip opening a read-only scope sheet, an
      "Examples" horizontal chip scroller (hidden when the library is empty), the composer pinned
      above the tab bar via a `floatingBarClearance` environment value; intro paragraph and the
      "Your study path" heading/card removed; the bar's measured height now includes its padding.
- [x] **Progress** (`779ad179`) — equal-height stat tiles with a numeric content transition, the
      weekly goal as a `SFRing`, the empty weekly chart hidden until there is data, one
      "Start your first session" card as the empty state, "N of 1 hour" pluralisation.
- [x] **Profile** (`23383274`) — the duplicate Mastery/Streak/This-week tiles removed, a pencil
      "Edit profile" button beside the name (the shortcut row is gone), the plan chip (moved
      from Home), all five badges with locked ones dimmed and "n / target" progress
      (`ProfileBadges.all(from:)`, same thresholds as `earned(from:)`).
- [x] **Home** (`78e1ef58`) — streak zero shows "Start your streak" neutral, a streak shows the
      accent flame and count; the plan chip moved to Profile; `SFPrimaryButton.prominent` for the
      hero's Start.
- [x] **Polish** (`05a201b6`) — zoom from a library card to the reader (Reduce Motion safe),
      AX3/long-text/empty previews for Library, Study, Profile and the streak chip; one large
      title on Library, Study, Progress and Profile (Home keeps its greeting and no bar).

Recorded and not done: Study remains a tab rather than a full-screen cover (logic, not UI);
`SFPrimaryButton.prominent` and `floatingBarClearance` are additive APIs; the "1 hour" fix covers
the goal caption only.

> Closed since: **F02 bookmarking from the reader** — the reader's toolbar now raises F10's
> `BookmarkSaveSheet` for the material it shows, with a hollow/filled glyph driven by
> `BookmarkCollection.contains(referenceId:kind:)` on the collection list (a list-wide lookup, because
> a save is filed in one collection and the reader does not know which). One test in
> `BookmarkStoreTests` pins that lookup.

### 1.3 Production defects found and fixed (each was invisible to a green suite)

- [x] **Deployed rules were two months stale** — the wizard could not be completed on the real
      project (`profile-write-denied`); found by reading the *deployed* ruleset, fixed by deploying
      the tested repo rules; guarded by `tools/check-deployed-rules.js`
- [x] **The offline banner lied** — `NWPathMonitor` reported "offline" while writes synced;
      now confirmed with a real request before the banner appears (2 tests)
- [x] **A cache-only miss sent completed students back to an empty wizard** — now treated as
      "could not ask", never as "no profile"
- [x] **Seeded demo roles had no `users` document** — the seeder now writes it, so tutor/admin start
      complete
- [x] **`develop` had not built from a clean clone since October** — two localisation keys were
      referenced but never declared; fixed and guarded by `tools/check-l10n-refs.py` in CI

### 1.4 Project-level work (the part that makes the above defensible)

- [x] `docs/21` final sprint plan · `docs/23` Firestore/realtime plan · `docs/24` integration register
- [x] **D29–D34 recorded** in the decision register with what was rejected and why
- [x] **R27** (stale integration line) and **Q15** (design-spec decision) recorded
- [x] `tools/` — `check-deployed-rules.js`, `check-l10n-refs.py`, `check-cloudinary.sh`,
      `verify-writes.mjs`, and a signature check in `run-ios.sh`
- [x] Repository hygiene: 537 uncommitted entries → **0**, 343 punctuation-only files reverted with
      proof, 6 untracked Swift files tracked so a clone builds

---

## 2. WHAT IS LEFT

### 2.1 Blocked on you — hours, not days

- [x] **P1 · Push the integration line** — **done 2 Dec**: `origin/develop` went `4a7ab1b3` → **`1bab7f41`**,
      and `feat/F02-firestore-data-layer` was pushed and tracks its remote. The only part still open is
      **merging the feature branch into `develop`** (a PR, per docs/24 §4), which is a review decision
      rather than a push.
- [x] **P2 · Cloudinary unsigned preset** — **done 2 Dec**: created `studyforge_unsigned` through the
      Cloudinary **Admin API** (no dashboard step), verified `unsigned: True`, then
      `bash tools/check-cloudinary.sh` printed `PASS` with a real PDF upload. Evidence:
      `research/submissions/sprint-1-2026-12-05/evidence/cloudinary-upload.txt`.
- [ ] **P3 · Q15 decision** — how `feat/ios-native-polish` lands: **A** all 732 files,
      **B** 470 docs/tooling + specs on their own branch *(recommended)*, **C** not at all.
- [x] **P4 · Shareable config, decided 2 Dec** — `.env.example` is committed (no secrets). The Firebase
      **`GoogleService-Info.plist` stays gitignored**: it is not a secret in Firebase's model, but the owner
      chose not to publish the project's configuration. **Consequence, recorded so it cannot ambush the
      assessment:** a fresh clone builds but cannot sign in against the real project, because
      `FirebaseBootstrap` takes its "Local" path without the plist. Mitigation for the in-person session:
      run from this machine's working copy (which has it), or hand the plist to the assessor on the day.
      *Do not "fix" this by committing the plist without deciding it consciously.*

### 2.2 My queue — the database (G3), in dependency order

Each item is the same four steps: **pure mapper + tests → store behind the existing protocol →
`AppContainer.live()` selects it → rules test before any deploy.** `materials` is the worked example.

- [x] `materials` — done, proven live
- [x] **`summaries`** — **done 1 Dec**: mapper (12 tests), `FirestoreSummaryStore`, container wiring,
  composite index added, 3 rules tests (owner creates, another student denied, borrowed `ownerUid`
  denied). Rules suite 74 pass. *Not yet seen live* — that is Sprint 2 human-test item 1 (docs/26 §5).
- [x] **`decks` + `cards`** — **done 1 Dec**: mapper (11 tests), `FirestoreDeckStore` with the card
  **reconcile** (write, then delete the cards that vanished, in one atomic batch), container wiring,
  4 rules tests (owner deck, owner card, stranger denied read, stranger denied write). Rules 78 pass.
  *Not yet seen live* — Sprint 2 human-test item 5.
- [x] **`quizzes` + `questions`** — **done 1 Dec**: three collections (quiz, questions subcollection,
  immutable `quizAttempts`), 11 mapper tests, **append-only attempts** (an existing attempt may never be
  rewritten — the rule forbids updates), answer-key and index changes, 3 new rules tests. Rules 81 pass.
  *Not yet seen live* — Sprint 2 human-test item 5.
- [x] **`studyPlans` + `sessions`** — **done 1 Dec**: mapper (11 tests), sessions reconciled on every write,
  index added, 3 rules tests. **M3's `ReminderSyncingStudyPlanStore` stays OUTSIDE**
  (`inner: planStorage`), so the reminder logic is untouched and storage is swappable under it. Rules 84 pass.
  *Not yet seen live* — Sprint 2 human-test item 5.
- [x] **`folders` + `items`/`members`** — **done 2 Dec**: 10 mapper tests, membership document written with
  the folder (the read permission IS that document), list query is `memberUids arrayContains uid`, invites
  kept as names rather than invented uids. 2 rules tests added (owner without membership is locked out).
  Rules 86 pass. *Not yet seen live* — Sprint 2 human-test item 5.
- [x] **`groups` + `members`/`messages`** — **done 2 Dec**: 7 mapper tests, append-only chat (the rules give a
  message one author), pinned resources inline on the group document, 9 rules tests added where there were
  none. Invite-code join needs a callable function and the store says so. Rules 95 pass. *Not yet seen live*.
- [ ] **`progress` + `topicMastery` + `aiUsage`** — **NOT a store**: the rules are `allow write: if false`
  because these are derived server-side from `quizAttempts` (docs/05 §2.3). The correct shape is a
  read-only repository, and any write path is a Cloud Function. Audited 2 Dec (docs/23 §3.8).
- [x] **`notifications` rules** — **done 2 Dec**: the collection had an index and NO rule, so every client
  read and write was denied (an empty inbox with no error). Owner-scoped rule added, 5 rules tests, suite
  100 pass. **The store must not be wired until the rules are deployed** (docs/23 §3.8).
- [x] **`notifications` store** — **done 2 Dec**: 7 mapper tests, inbox in `notifications` and choices in `users/{uid}/private/prefs`, `markAllRead` as one query, scheduling stays device-local. Rules 100 pass.
- [ ] **`courses`/`enrollments`/`reviewQueue`** — 8 h, tutor-facing role checks

### 2.3 My queue — product gaps found while testing

- [ ] **A3 · Library shows cloud state** — "in the cloud" badge, and open a remote file when the local copy
      is absent (the `storagePath` is already written, and as of 2 Dec it is genuinely set)
- [ ] **A5 · Cloudinary delivery, not just upload** — the stored PDF returns **401 deny or ACL failure**
      from its own delivery URL, because the account blocks PDF/ZIP delivery by default. Fix: Cloudinary →
      Settings → Security → allow delivery of PDF and ZIP files, or deliver through signed URLs. Until then
      the cloud copy is an archive the student cannot reopen. Found 3 Dec 2026 while capturing figures.
- [ ] **A6 · Clean up the test accounts** — the project holds 11 `users` documents; only two have a complete
      profile (learning style, weekly goal, target grade). The rest are leftovers from rules probes and testing,
      and signing in as one of them sends the app to the profile wizard, which looks like a defect during a
      demo. Delete the incomplete ones (or seed them properly) before Sprint 2.
- [x] **A4 · Cloudinary end-to-end** — **done 2 Dec**: preset created via the Admin API, `unsigned`
      confirmed, `tools/check-cloudinary.sh` PASS with a real PDF. Next: import a PDF in the app and see
      `storagePath` in `verify-writes.mjs`.
- [ ] **G4 · Core loop on a clean install** — erase the simulator, sign in, run the whole loop twice
- [ ] **Gradebook/KPI honesty pass** — every number on a screen traceable to a store (no placeholders)

### 2.4 Team queue — reviewed and merged by me (protocol in doc 24 §4)

- [ ] M2: `feat/F03-AI-SUMMARY` (99) → `F04-flashcards` (84) → `F05-quizzes` (78) →
      `F15-companion` (70) → `F11-studio-polish` (91) → `F03-summary-polish` (31) — **stacked, merge in
      this order**
- [ ] M4: `feat/F09-group-revision-spaces` (15)
- [ ] M3: `feat/ios-native-polish` (901) — after P3 decides
- [ ] Each: diff review → test in isolation → `--no-ff` merge → re-run suite → delete review branch

### 2.5 Hardening and VIVA (G5, G6)

- [ ] Aeroplane-mode pass on every screen
- [ ] Accessibility pass: VoiceOver labels, AX5 layout, contrast
- [ ] Rules deployed + `backend npm test` (71) green in the same session
- [ ] Zero build warnings; test count recorded in `ios/README.md`
- [ ] Feature freeze, tag `demo-v1`
- [ ] Each member rehearses **two features they can defend** + their own `git log --author`

---

## 3. Dates, and what has to be true on each

| Date | Must be true | Gate |
|---|---|---|
| **1 Dec** | P1 pushed, P3 decided, `summaries` mapped and tested | — |
| **3 Dec** | `decks`, `quizzes` in Firestore; library shows cloud state | G3 ½ |
| **5 Dec** | **Sprint 1 submitted** (PDF + screenshots + evidence) and the in-person assessment passed | G2, G3 ½ |
| **8 Dec** | `studyPlans`, `folders`, `groups` in Firestore; two devices see the same data | G3 |
| **10 Dec** | Core loop on a clean install, twice | G4 |
| **12 Dec** | **Sprint 2 submitted** + in-person assessment | G5 |
| **13 Dec** | Feature freeze, `demo-v1` tagged, VIVA rehearsed | G6 |

---

## 4. Definition of done (unchanged, restated so it is checkable)

A task counts as done only when **all five** hold:

1. The file sits in the layer doc 23 §1 describes, named per the convention.
2. A test covers the failure the demo would hit, not only the happy path.
3. `check-lane` / commit hygiene passes, one file per commit.
4. The claim is written where a marker looks: doc 21/23/24, `backend/README.md`, `ios/README.md`.
5. **It was measured**, not remembered — and the command is recorded.

## 5. Evidence map (which artefact proves which claim)

| Claim | Artefact |
|---|---|
| 986 tests pass | `evidence/tests.txt`, `ios/README.md` |
| My commits | `evidence/commits.txt` (`git log --author`), sprint log |
| `materials` works live | `evidence/firestore-read.txt` (Admin SDK read) |
| Rules deployed and current | `evidence/deployed-rules.txt` (`check-deployed-rules.js`) |
| App runs | `assets/*.png` (sign-in, wizard with Back, admin home, seeded student home) |
| Decisions and their reasons | `docs/09` D29–D34, R27, Q15 |
| Integration state | `docs/24` |
