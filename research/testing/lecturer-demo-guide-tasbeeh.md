# Individual demonstration guide — F06 & F07

**Tasbeeh Saeed · 202305409 · demonstration 6 December 2026**

Purpose: explain what I built and *why*, not recite commit counts. Every "how I tested it" names a
command that actually ran, or says plainly that it did not.

## A. The 90-second opening (say this first)

> I built F06's planning loop and F07's progress loop. Three real defects were in the code I inherited and
> I found and fixed all three: the planner double-booked two subjects into the same minute; the test that
> covered that arithmetic could not detect the collision; and the store-change notification could never
> match in the app, because screens hold a decorator while the storage layer posts. I also added a
> capability that did not exist — asking for **more** study time — and kept it strictly separate from
> re-planning, because re-planning only *moves* time. **486 assertions execute on Windows for F06 and 71
> for F07; nothing has run on iOS**, because the repository's required CI checks fail at account level
> before any step executes and I have no Mac. I will not pretend otherwise.

## B. Demonstration sequence (12 minutes)

| # | Show | Say |
|---|---|---|
| 1 | `bash tools/tests/f06/run.sh` → 486 / 0 failures | "This compiles the **real** `Core/Planning` sources, not copies, and executes them." |
| 2 | scroll to `legacy: two subjects never share an interval` | "Defect one: it asserts **zero overlapping pairs**. Before the fix it was 8." |
| 3 | scroll to `add: 60 more minutes actually adds 60 minutes` | "My own gap: the plan's total is asserted to **grow by 60**." |
| 4 | scroll to `add: scoped re-planning still REDISTRIBUTES` | "This proves the two features differ: re-planning keeps the total identical." |
| 5 | scroll to `change: a DECORATED store still matches the reader` | "Defect three: the comparison was false in production." |
| 6 | `bash tools/tests/f07/run.sh` → 71 / 0 | "F07's calculations and the two new stores." |
| 7 | scroll to `P25` / `P28` | "Awarding is idempotent, and a badge belongs to one student." |
| 8 | `python tools/check-strings.py` | "923 keys, **one** language, no drift — `develop` carries no `ar` catalogue at all, so English-only is the shipped state, not a plan." |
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
**Contract:** F05 owns generation end to end; `QuizGenerateViewModel` needs a `Material`. **So F07 does one
thing:** decide *which material* seeds it for the tapped topic (`WeaknessQuizPlanner`) and hand back the
answer. **Honest limit:** if no material mentions the topic it returns `.noSource` and the screen says so —
it does **not** invent an empty material, because a quiz generated from nothing is fabricated content
presented as study material. Adding a "generate from topic" entry point to F05 would be another member's
lane.

### D5. Achievements (G12)
**Was:** evaluation only — nothing kept, so "when did I earn this" and "is it still mine" were
unanswerable. **Built:** `AchievementStore` (file + in-memory), keyed by `(id, userID)`, storing a written
`earnedAt`. **Idempotent:** re-evaluating on every refresh writes nothing and never moves the timestamp.
**Account isolation:** records carry the owner and every read filters, because one device is shared between
students. **Thresholds are unapproved:** supplied parameters, `[]` in production; the six proposed values
are test fixtures only and are not presented as decided business rules.

### D6. Export (G13)
Deterministic document builder → A4 paginated renderer with header/footer, long-text wrapping and a
retryable failure path. **Not iOS-run:** the PDF has never been rendered on a device.


## E. Likely questions

**"You have 486 assertions. Does that mean the app works?"**
No. They compile and execute the Foundation-only `Core/Planning` layer on Windows — real sources, real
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
Because no threshold is approved. The rules arrive as parameters and production passes `[]`, so the grid
ships empty **by decision, not by accident**. The six proposed thresholds exist only as test fixtures.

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
