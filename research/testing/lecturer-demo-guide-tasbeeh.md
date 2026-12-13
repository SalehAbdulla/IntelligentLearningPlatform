# Individual demonstration guide — F06 & F07

**Tasbeeh Saeed · 202305409 · demonstration 6 December 2026**

Purpose: explain what I built and *why*, not recite commit counts. Every "how I tested it" names a
command that actually ran, or says plainly that it did not.

## A0. How to run this yourself (2 minutes, no Mac needed)

**Corrected 4 December 2026.** The earlier revision said everything could be reproduced from a clean clone.
**The two harness commands cannot be.** `tools/tests/f06/` and `tools/tests/f07/` are **not on GitHub** — they
exist only as untracked files in my Windows worktrees, because `tools/` is refused to a member lane until
**PR #173** lands the 1 December allocation. Their results are **recorded evidence**, not something a marker
can re-run from the clone. Say that plainly if asked.

What a reader *can* verify from the clone:

```bash
git clone https://github.com/SalehAbdulla/IntelligentLearningPlatform.git
cd IntelligentLearningPlatform
git checkout -b feat/F07-progress-completion origin/feat/F07-progress-completion   # remote name; e2068dd9 at publication
git log -1 --format=%H                                  # expect e2068dd95990c77eff6a459669e6d787f8394252
```

The sources the harness compiled are on that branch; the harness that compiled them is not. The assertion
counts below are what the harness printed on my machine on 4 December 2026.

**To run the tests the way a Mac can** — Xcode's own suites, on the published branch:

```bash
xcodebuild test -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge \
                -destination 'platform=iOS Simulator,id=<UDID from: xcrun simctl list devices available>' \
                -only-testing:StudyForgeTests
```

or open the project in Xcode and press **⌘U**. That runs the Swift-Testing suites, not the harness.

**To see the app itself** — which I could not do, and will say so — these are the exact commands, on an
authorised macOS host running **Xcode 27**. What the project file itself demands, read on 5 December 2026:
`IPHONEOS_DEPLOYMENT_TARGET = 26.0` (so an **iOS 26 SDK** is mandatory — Xcode 26.0+ in principle),
`SWIFT_VERSION = 6.0` with `SWIFT_STRICT_CONCURRENCY = complete`, and `objectVersion = 77` with
`LastUpgradeCheck = 2700` — the project is **maintained by Xcode 27**.

Two different things, kept apart:

* **Historical compatibility finding (CI, October 2026):** while Xcode 27 was still a **preview**, the project
  compiled only on it and the then-stable Xcode **could not build the app at all**
  (`docs/09-RISKS-OPEN-QUESTIONS.md` R12). That is a recorded past observation, not a property of this tree.
* **Current requirement:** **no build of this tree has been attempted on Xcode 26 or 27 from this machine**, so
  there are **no current build results for either**. Xcode 27.0 is the only version with a recorded successful
  build anywhere, and an Xcode 26 build must not be claimed to work.

On Xcode 27 Simulator.app no longer exists; **Device Hub** replaced it, so `open -a Simulator` is wrong. No device
name is hardcoded, because a given Mac may not have one:

```bash
# 0. ask THIS Mac what it has, and note the UDID in parentheses
xcrun simctl list devices available

# 1. build — Debug only (see the note below)
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj \
           -scheme StudyForge -configuration Debug \
           -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
           -derivedDataPath .build-dd CODE_SIGNING_ALLOWED=NO build

# 2. boot the device you picked, by UDID — never by a name this Mac may not have
xcrun simctl boot <UDID>
open -a "$(xcode-select -p)/Applications/DeviceHub.app"    # Xcode 27; do NOT hardcode /Applications

# 3. install and launch on that UDID; the bundle id is verified, not a placeholder
xcrun simctl install <UDID> .build-dd/Build/Products/Debug-iphonesimulator/StudyForge.app
xcrun simctl launch <UDID> com.studyforge.app -seedDemo
```

**Why Debug is mandatory, and what is still unproven.** `GoogleService-Info.plist` is **gitignored**, so a
fresh clone has no Firebase config. `FirebaseBootstrap.configure` then `fatalError`s in any non-dev build
(`FirebaseBootstrap.swift:103-110`). Debug/dev instead uses `syntheticOptions()` and connects the emulators —
which is why no project credentials are needed — but **that path has never been run on a Mac**, so it removes
a hard stop rather than guaranteeing a launch. Never build Release for the demo.

**GUI fallback if Xcode is not the default install**: open `ios/StudyForge/StudyForge.xcodeproj` in Xcode,
select the **StudyForge** scheme and any iOS Simulator destination, press **⌘R** to run and **⌘U** to test,
and view the device with **Xcode ▸ Open Developer Tool ▸ Simulator** (or Device Hub). No install path is
assumed.

`-seedDemo` fabricates a verified student with a **finished profile** and a populated **library**, so the demo
needs no Firebase project and no imported PDF. It is DEBUG-only and compiled out of Release. **It seeds no plan
and no deck or quiz**: `studyPlans`, `decks` and `quizzes` fall back to in-memory empty stores, and the seeded
path **bypasses `ReminderSyncingStudyPlanStore`** — so a plan built during the demo is **lost on relaunch**, and
every F06 capture must be taken in **one session, without relaunching**.

`-tab <home|library|study|progress|profile>` **does exist** (`SignedInShellView.swift:63`, values from `SFTab`),
so `-seedDemo -tab progress` opens F07 directly instead of tapping. `-seedEmpty` does **not** exist. The complete
set is `-seedDemo`, `-seedLibrary`, `-seedProfileSetup`, `-seedUnverifiedSession`, `-onboardingPage`,
`-profileSetupStep`, `-tab`. The empty-state captures still stay BLOCKED rather than claimed.
**No `.xcodeproj` edit is needed for any file this sprint added** — the project uses file-system synchronized
groups.

**Publication status, corrected 4 December 2026.** The two F06 integration merges were reported here as
"local only, not pushed". They are **now published**, by fast-forward push with explicit owner approval:
`feat/F06-availability-grid` is at `dc12eee2` (contains `196d347c`), `feat/F06-calendar-month-view` is at
`b2f6d411` (contains `3a7c1561`), and `feat/F07-progress-completion` is at `e2068dd9` or later (these
documentation commits sit on top of it). What remains unpublished is the `tools/tests/` harness (see A0) and
the F06×F07 integration, which exists only as a verified dry-run result.

## A. The 90-second opening (say this first)

> I built F06's planning loop and F07's progress loop. Three real defects were in the code I inherited and
> I found and fixed all three: the planner double-booked two subjects into the same minute; the test that
> covered that arithmetic could not detect the collision; and the store-change notification could never
> match in the app, because screens hold a decorator while the storage layer posts. I also added a
> capability that did not exist — asking for **more** study time — and kept it strictly separate from
> re-planning, because re-planning only *moves* time. **486 F06 assertions and 99 F07 assertions execute on
> Windows; 493 is the projected figure for an integrated tree and was never executed. Nothing has run on
> iOS**, because the required CI checks have executed **nothing at all since 3 December** — every run stops
> at 0 steps on an account-level billing lock, which is a startup failure, not a code failure — and I have no
> Mac. Historical CI runs up to 1 December did execute, but they describe earlier commits, not these. I will
> not pretend otherwise.

## A1. What the course actually requires (IT8108, verified against the PDFs)

Extracted from `IT8108 Project Demonstration Assessment Description.pdf` and
`Sprint Assessment Guidelines.pdf`, so the guide answers the real rubric rather than a guess.

**Project Demonstration — 60%, LO1 / LO2 / LO3**

| Item | Requirement |
|---|---|
| Submission | App as an **Xcode project or GitHub URL** on Moodle by **31 Dec 2026, 23:55** |
| Demonstration | **2–4 Jan 2027**, 08:00–18:00, at the group's scheduled slot |
| Format | **60 minutes**: 5 setup · 5 introduction (PPT) · **30 live demo** · 20 Q&A |
| Live demo | **iOS Simulator in Xcode** — pre-recorded presentations and screen recordings are **not allowed** |
| Everyone speaks | All members must speak and may be asked about *any* part of the project |
| README | A README must be **displayed and evaluated** during the demo |
| Build | *"The Xcode project must be built without warnings or errors"* |
| Platform | Swift + SwiftUI, Xcode 26/27, iOS 26.0+, iPhone **and** iPad adaptive layouts |
| App basics | Name, app icon/logo, Launch/Splash screen, HIG compliance, light and dark mode |
| Storage | Firebase (Firestore/Auth/Analytics) + Cloudinary for media |

**Sprint 1 — 10%, individual**

| Item | Requirement |
|---|---|
| In-person | Explain **what you personally** worked on, show it, explain how it helps the group, answer questions |
| Moodle | Submit evidence of what you completed; it must match the in-person explanation |
| Contribution | Must be relevant, real progress, substantial, and **clearly individual** |
| Attendance + submission | **Both** required — missing either scores **0** |

**What I can and cannot answer.** I can defend every assertion in this guide because I ran it. I cannot
show the app on a simulator, and if asked *"show me"* the honest answer is: no macOS host is authorised to
me and the required CI jobs never start (billing lock, verified from the run annotation). Everything I
claim is a Windows-compiled, executed assertion or an explicitly-labelled intention.

## B. Demonstration sequence (12 minutes)

| # | Show | Say |
|---|---|---|
| 1 | `bash tools/tests/f06/run.sh` → 486 / 0 failures | "This compiles the **real** `Core/Planning` sources, not copies, and executes them. 486 is what actually ran; 493 would need an integrated tree I have not built." |
| 2 | scroll to `legacy: two subjects never share an interval` | "Defect one: it asserts **zero overlapping pairs**. Before the fix it was 8." |
| 3 | scroll to `add: 60 more minutes actually adds 60 minutes` | "My own gap: the plan's total is asserted to **grow by 60**." |
| 4 | scroll to `add: scoped re-planning still REDISTRIBUTES` | "This proves the two features differ: re-planning keeps the total identical." |
| 5 | scroll to `change: a DECORATED store still matches the reader` | "Defect three: the comparison was false in production." |
| 6 | `bash tools/tests/f07/run.sh` → 99 / 0 | "F07's calculations, the two new stores, and the Make Quiz consumer." |
| 7 | scroll to `P25` / `P28` | "Awarding is idempotent, and a badge belongs to one student." |
| 7b | scroll to `P30` / `P31` | "An unreadable library says **unavailable**, not 'you own nothing'; and a double tap cannot open two generators." |
| 8 | `python tools/check-strings.py` | "935 keys, **one** language, no drift — `develop` carries no `ar` catalogue at all, so English-only is the shipped state, not a plan." |
| 9 | open `StudyPlanAddTimeView.swift` | "The capability is reachable: subject, minutes, four outcomes." |
| 10 | open the validator in `AddStudyTime.swift` | "Zero and negative are refused, and an indivisible remainder is refused rather than rounded." |
| 11 | open `ProgressExportFileStore.swift` | "The exported PDF used to live in `/tmp` until a later export happened to sweep it. Now it is refcounted: the file is deleted the moment the screen that shared it lets go, and a sweep can never delete a file a share sheet is reading — the store refuses to overwrite a live name at all." |

**If asked for a screenshot:** "I have none. The GitHub artefact list contains only `xcodebuild-log` — no
`.app` has ever been built there — and no macOS host is authorised to me. The capture matrix is prepared
and every row is marked BLOCKED, not done."

## C. F06 — requirement by requirement

### C1. Weekly availability grid (G02)
**Was:** the wizard collected hours as a single number. **I built:** a 7×18 grid of canonical hourly slots
(`TimeBlockSelection`), blocked weekdays removed once, capacity counted in *whole sessions* inside
*contiguous runs* (`BlockPlacement`). **Why:** two selected hours separated by an unselected hour cannot
hold a 90-minute session however many minutes they add up to, so the number shown must be the schedulable
one. **Files:** `TimeBlockSelection.swift`, `AvailabilityCapacity.swift`,
`StudyPlanAvailabilityGridView.swift`. **Failure case:** select 1 hour, request 8 → shortfall sheet, and
**nothing is written**.

### C2. Planner placement and collision prevention
**Was:** `occurrence / allowedDayCount` counted **per subject**, so two subjects both produced 17:00 every
day — 8 overlapping pairs measured. **Fixed:** the counter is per **day** across all subjects. **Tested:**
`legacy: two subjects never share an interval` asserts `overlappingPairs.isEmpty`. **Integration:**
`SessionCollisions` is reused by the manual-session validator and the re-plan check, so one definition of
"collision" serves three features. **Why the change was safe:** with a single subject the per-day counter
reduces to the old per-subject arithmetic exactly, so existing one-subject plans do not move at all — only
the *minute* changes, never the day, so exam horizons and blocked weekdays are still respected.
**Correction to the record:** I had earlier claimed the old test "pinned the defect for a year". Git history
does not support that — the file was added on 2026-11-05 and never asserted anything about overlapping
pairs, so it was *blind* to the collision rather than protective of it. It is an expectation written from
the code instead of the requirement, which is precisely how a test ends up guarding a defect.

### C3. Insufficient time and partial plans
**Was:** nothing. **Built:** `AvailabilityCapacity` reports requested / raw / effective / schedulable /
missing; the wizard warns before generating; a generation that comes up short is **never written**. **Why
no `partial` flag:** J-4 (may a partial plan be persisted?) is unapproved, so the field was deliberately
removed rather than shipped permanently `false` — a decision recorded in the code.

### C4. Session length (G04)
**Was:** the planner read the intensity and ignored the student's choice. **Built:** three named cases —
`.intensity` (no choice), `.explicit(n)`, `.refused(n)`. **Why three and not `Int?`:** `nil` meant both
"never chose" and "chose something invalid, silently discarded". The second is data loss dressed as a
default; `.refused` *names* it and leaves the policy to a caller.

### C5. Write safety
**Was:** the screen held a copy of the plan and wrote it back, erasing concurrent changes. **Changed:**
every mutation re-reads the document, validates, writes **once**. **Honest limit:** this narrows the
window, it does not close it — two writers inside the window both win, last one replacing the first.
Closing it needs a version check in `StudyPlanStore`, a protocol change, so it is recorded as a limitation
rather than invented.

### C6. Add study time — the capability that did not exist
**Requirement:** "give me 60 more minutes on Maths."
**Why it is not re-planning:** a scoped re-plan moves sessions and leaves the total identical; adding time
must *grow* the total. Two types, no shared code path, and one test whose only job is to prove the first
never grows the week.
**How it works:** validate the subject (must be one of the plan's) → accept `extraMinutes` in the plan's
own session length, honouring the remainder only when `SessionDurationRule` could produce it → reject
zero, negative and indivisible values → place earliest-day-first inside the selected availability,
respecting blocked days, exam horizons and the deadline → never overlap an existing session (occupied
**regardless of status**) → report a shortfall instead of shrinking → preview → revalidate against the
stored document → write **once**.
**Why the topic is not stored:** a topic is a quiz-mastery label, not a calendar field; persisting it
would be a schema change, and a test encodes the plan and asserts the topic's text is absent.

### C7. Store-change notifications
`AppContainer` wires `ReminderSyncingStudyPlanStore(inner: FileStudyPlanStore())`. The event is posted by
the **inner** store; the screen holds the **decorator**; so `note.object === store` was **false for every
production write**, and it passed in tests because tests never wrap the store. **Fix:** the store answers
"what does my event carry" (`changeSource`, **one hop**), and `StudyPlanChangeScope` walks the chain
iteratively with cycle detection. My first version had `changeSource` return a *resolved* identity, which
re-entered the walker — the loop bounded its own iterations, not the nested calls. That is why the contract
is one hop and the walker owns the traversal.

## D. F07 — requirement by requirement

### D1. Calculations
`ProgressCalculator` blends only what exists (one mastered card alone is 100%, not 50%), counts
`.completed` sessions only — so a skipped session can never inflate study time — and derives the streak
from consecutive active days. **P21 pins the blending rule.**

### D2. Which plan is "the" plan
**Was:** `plans.first` — whichever the store returned. **Now:** `activePlan` — latest `updatedAt`, then
latest session, then smallest id. Deterministic, statable in one sentence, pinned by P7/P8.

### D3. Live refresh
`.task` + `.refreshable` + foreground + store change, all through **one** gate (`scheduleReload`), so four
triggers cannot stack into overlapping passes. A pass that finishes after a newer one started is
**discarded** by `loadGeneration`, so fresh numbers can never be overwritten by older ones.

### D4. Make quiz (G11)
**Contract:** F05 owns generation end to end; `QuizGenerateViewModel` needs a `Material`. **So F07 decides one
thing:** *which material* seeds it for the tapped topic (`WeaknessQuizPlanner`: title, then tag, then body,
newest first) and hands back the answer. `ProgressMakeQuizPresenter` is the production consumer that used to
be missing — it reads the library, resolves, and opens **at most one** generator, which the harness pins as
P29–P33.
**Honest limit, verified in F05's own source:** `QuizGenerateViewModel.generate()` calls
`router.makeQuiz(QuizRequest(context:…))` from the selected material's text. There is **no topic-only
generation path anywhere in F05**, so a topic no material mentions returns `.noSource` and the screen says so
— it does **not** invent an empty material, because a quiz generated from nothing is fabricated content
presented as study material. Adding a "generate from topic" entry point to F05 would be another member's lane.
**Not iOS-run:** the seed → generator hand-off has never been seen on a device.

### D5. Achievements (G12)
**Was:** evaluation only — nothing kept, so "when did I earn this" and "is it still mine" were unanswerable.
**Built:** `AchievementStore` (file + in-memory), keyed by `(id, userID)`, storing a written `earnedAt`.
**Idempotent:** re-evaluating on every refresh writes nothing and never moves the timestamp.
**Account isolation:** records carry the owner and every read filters, because one device is shared between
students. **Thresholds are now decided:** `AchievementCatalogue.approved` — 7- and 30-day streaks, 75 % and
90 % in *one individual subject* (never the blended average), 50 and 250 mastered cards — approved 4 December
2026 and recorded in `F07-tasbeeh.md` §16. **The grid is now mounted** on the dashboard. What is still missing
is the **copy**: 20 catalogue keys are prepared for the owner and not applied, so a badge's accessibility
label currently reads its key name.

### D6. Export (G13)
Deterministic document builder → A4 paginated renderer with header/footer, long-text wrapping and a
retryable failure path. **Not iOS-run:** the PDF has never been rendered on a device.


## E. Likely questions

**"You have 493 assertions. Does that mean the app works?"**
Two corrections in the question. It is **486 for F06 plus 99 for F07 that actually executed** — the 493 is a
projection for a combined tree I have not built — and **no**, they do not mean the app works. They compile and execute the Foundation-only `Core/Planning` layer on Windows — real sources, real
`NotificationCenter` delivery — and say nothing about layout, navigation, VoiceOver or a running screen.
Nothing has run on iOS.

**"Why is some code uncommitted?"**
Two regression files and four harness files are outside my lane under the policy on `origin/develop`.
PR #173 is the one-file correction. It is a process blocker, not unfinished work.

**"Isn't 'add time' the same as re-planning?"**
No, and the difference is testable: a scoped re-plan of a plan with no spare room leaves the total minutes
identical; the additive request either raises them or refuses. Calling the first "added time" would be a
lie about the student's week.

**"What is your biggest mistake this sprint?"**
Shipping scoped re-planning and describing it as "additional study time". It does not add a minute. I
recorded it as a gap and implemented the real thing separately.

**"Why not store the topic on the session?"**
A topic is a quiz-mastery label. Storing it on a calendar entry is a schema change with no reader, and a
test asserts it is absent from the encoded plan.

**"What happens if two writes race?"**
Both can win; the last replaces the first. Re-reading narrows the window and makes the loser *visible*
(`replanStaleRejected`), but it is not transactional. Closing it needs a version check in `StudyPlanStore`
— a protocol change — so it is recorded as a limitation.

**"Why do the achievements show nothing?"**
Because the demo has no qualifying activity — not because the rules are missing. The six rules **are** activated:
`ProgressDashboardViewModel.achievementRules` defaults to `AchievementCatalogue.approved`, the activation recorded
on **4 December 2026**. Each badge needs real data: a 7- or 30-day streak, 75 % / 90 % mastery in one subject, or
50 / 250 mastered cards. Producing that data means running quiz and flashcard generation through the AI router
(`.onDevice` first), and **that chain has not been proven to work offline** — so do not promise an unlocked badge.

---

## F. Detailed backup — if the demonstration is short

1. **The single-writer rule.** Every F06 mutation goes through one `StudyPlanStore`. F07 reads it and
   writes only through F06's view models, so there is no second writer and no second store in the whole
   delivery.
2. **Why capacity is counted in runs.** `AvailabilityCapacity.schedulableMinutes` walks contiguous runs
   and divides by the session length. A fragmented selection therefore reports *less* capacity than its
   raw minutes, which is the honest number.
3. **Why the harness copies sources.** `run.sh` copies the real files into a throwaway directory, so a
   rename fails the script rather than silently testing less.
4. **Determinism.** Added sessions take `extra-<subject>-<epoch>` ids, so proposing twice yields an equal
   proposal and a re-proposal does not cancel and reschedule the same reminder under a new identifier.
5. **What I would do with a Mac tomorrow.** Boot a simulator, `xcodebuild -sdk iphonesimulator`, install,
   `launch -seedDemo`, then capture the 27 rows of the matrix in order — the commands are in §9.3 of the
   Sprint 1 report.
