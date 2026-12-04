# F07 / F06 owner-ready patch — 4 December 2026

**Tasbeeh Saeed** · `202305409` · F06 Study Planning · F07 Progress Tracking
**Apply to:** the integrated tree (`feat/F06-calendar-month-view` @ `3a7c1561`, or `develop` once it lands)
**Do not apply to:** `feat/F07-progress-completion` on its own — patches 2 and 3 name F06 types that branch
does not contain, which is exactly why they are owner-side.

---

## 0. What this document is

Every change in this document is **written out in full**, not described. There is no pseudocode and no
"TODO: wire this up". It covers the six items the delivery still owes the owner:

| # | Item | File(s) | Why it is owner-side |
|---|---|---|---|
| 1 | Reminder lifecycle hook | `App/AppContainer.swift` | `App/` is the project level, not a feature lane |
| 2 | Navigation injection | `App/SignedInShellView.swift` | same |
| 3 | Add to Plan hand-off | **new** `App/AddToPlanHandoff.swift` | imports F06 **and** F07 types |
| 4 | 20 localization keys | `Core/Localisation/L10n.swift` + `Resources/en.lproj/Localizable.strings` | owner's lane, and the only English-only files |
| 5 | Achievement heading + badge copy | covered by #4 | copy |
| 6 | `AddToPlanIntent` sheet identity | **already done in-lane** — see §6 | — |

**What this document is not.** It is not a claim that anything here has been compiled. Patches 1–3 touch
SwiftUI and the app shell, which no toolchain on this machine can build: there is no iOS SDK, no simulator
and no authorised macOS host. They are written against the real declarations, quoted below from the files
they reference, so that the reader can check every call against the code rather than taking it on trust.

---

## 1. `App/AppContainer.swift` — the reminder lifecycle hook

### 1.1 The gap, measured

`ReminderSyncingStudyPlanStore.reconcileReminders()` exists, is serialised, never throws and never writes to a
plan — and **nothing in the app called it** before this patch:

```console
$ grep -rn 'reconcileReminders' --include=*.swift ios/
ios/StudyForge/StudyForge/Core/Planning/ReminderSyncingStudyPlanStore.swift:140:    func reconcileReminders() async {
```

One hit: the declaration. The three situations its own doc comment names — relaunch, a permission change and
a preferences change — had no caller, so a student who never opened the planner kept a stale pending set.

### 1.2 Patch

**(a) A new stored property.** Insert immediately after the `studyPlans` property (currently line 153):

```swift
    /// F06/F14 — the reminder lifecycle seam. See `StudyPlanReminderReconciling`.
    ///
    /// Resolved ONCE, at construction, from whatever the container was handed. `nil` is a legitimate answer
    /// and not an error: a preview or a test passes an in-memory store that schedules nothing, and the call
    /// sites then skip rather than crash. Casting HERE rather than at each call site is what stops the app
    /// shell depending on one decorator class — wrap the chain differently and this still resolves, or
    /// returns `nil` and says so.
    let studyReminders: (any StudyPlanReminderReconciling)?
```

**(b) Resolve it in `init`.** Insert immediately after the existing `self.studyPlans = studyPlans` line
(currently line 338):

```swift
        // Cast rather than inject: `studyPlans` is already constructed by the caller, and asking for a second
        // parameter would let the two disagree. `ReminderSyncingStudyPlanStore` is the production
        // conformance; the in-memory default is not, and yields `nil` — which is the honest answer.
        self.studyReminders = studyPlans as? any StudyPlanReminderReconciling
```

**(c) One method.** Insert after `applyAIConfiguration()` (currently ending line 376):

```swift
    /// Brings pending session reminders in line with the plans that are actually persisted.
    ///
    /// Safe at any moment: `ReminderSyncingStudyPlanStore` serialises overlapping reconciliations, reads the
    /// plans afresh inside the serialised section, and never writes to a plan — so this cannot lose a save or
    /// disturb history. A failure leaves the student's pending reminders alone rather than cancelling them.
    func reconcileStudyReminders() async {
        await studyReminders?.reconcileReminders()
    }
```

**(d) Call it at launch.** Inside `start()`, alongside the two existing launch tasks (currently lines
396–402). Add as the third:

```swift
        // F14: reconciled once per launch, so a student who never opens the planner still gets the reminders
        // their own plan implies. The store's `all()` also reconciles on screen load, which is why this is
        // cheap: the two converge on the same desired set and the second is a no-op.
        Task { await reconcileStudyReminders() }
```

### 1.3 Why not a cast inside `SignedInShellView`

Because the cast would name `ReminderSyncingStudyPlanStore`. The day a second decorator wraps it, or the
wrapper is swapped for `FileStudyPlanStore`, `as? ReminderSyncingStudyPlanStore` returns `nil` and reminders
stop reconciling **with nothing failing** — the exact silent gap this patch closes. Naming the capability
(`StudyPlanReminderReconciling`, added in-lane) means any decorator in the chain can answer.

---

## 2. `App/SignedInShellView.swift` — navigation injection, foreground reconcile

### 2.1 The gap, measured

`SignedInShellView` mounts F07's dashboard with five arguments and no more (currently lines 97–107):

```swift
            NavigationStack {
                ProgressDashboardView(
                    materials: container.materials,
                    decks: container.decks,
                    quizzes: container.quizzes,
                    studyPlans: container.studyPlans,
                    profile: container.profile
                )
            }
```

So `ai` is `nil`, both control titles are `""`, and `onAddToPlan` is `nil`. Consequence, stated exactly:
**the "Make quiz" and "Add to plan" controls are not drawn, and the badge grid has no heading.** Nothing
crashes and nothing lies — the controls are gated on the very values that were never passed. That is the
defect this patch ends.

### 2.2 Patch — two additions to the struct

**(a)** Next to the existing `@State private var selection: SFTab` (line 44):

```swift
    /// The "Add to plan" intent awaiting F06's Add Study Time sheet. `nil` ⇒ no sheet. `AddToPlanIntent` is
    /// `Identifiable` as of the F07 change, so this drives `.sheet(item:)` and the sheet is rebuilt per tap.
    @State private var addToPlanIntent: AddToPlanIntent?

    /// Read to reconcile session reminders when the app returns to the foreground (F14).
    ///
    /// `scenePhase` is the only signal the app gets for "the student may have changed their notification
    /// permission in Settings", which is one of the three triggers the reconciler names and the only one no
    /// in-app action can observe.
    @Environment(\.scenePhase) private var scenePhase
```

**(b)** Replace the Progress `NavigationStack` above with:

```swift
            NavigationStack {
                ProgressDashboardView(
                    materials: container.materials,
                    decks: container.decks,
                    quizzes: container.quizzes,
                    studyPlans: container.studyPlans,
                    profile: container.profile,
                    // F07 G11/G12 wiring. `ai` and the two titles are passed TOGETHER on purpose: the
                    // dashboard draws a control only when it has both a label and a way to act, so a
                    // half-wired screen can never offer a button that fails at the tap.
                    ai: container.ai,
                    addToPlanTitle: L10n.progressSubjectAddToPlan.string,
                    makeQuizTitle: L10n.progressSubjectMakeQuiz.string,
                    onAddToPlan: { addToPlanIntent = $0 },
                    achievementsTitle: L10n.progressAchievementsTitle.string,
                    achievementsEmptyTitle: L10n.progressAchievementsEmpty.string
                )
                // G11 → F06. Presented here rather than inside F07, because building F06's sheet needs F06's
                // view model and this shell is the first place that knows both features exist.
                .sheet(item: $addToPlanIntent) { intent in
                    AddToPlanHandoff(intent: intent, container: container)
                }
            }
```

**(c)** Attach the foreground hook to the `TabView`'s modifier chain, next to `.tint(ColorTokens.primary)`
(line 121):

```swift
        // F14 — one reconciliation per return to the foreground. Cancelled implicitly with the view, and the
        // store de-duplicates, so a fast app-switch loop costs one no-op pass rather than a queue.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await container.reconcileStudyReminders() }
        }
```

### 2.3 Why the sheet is attached to the destination, not the `TabView`

Because F06's Add Study Time sheet pushes its own preview and confirmation inside the same stack; presenting
from the shell root would place it above the tab bar, which is where the design's sheets are **not**
(docs/03 §5 draws the bar behind every sheet). Attaching it to the destination keeps the presentation inside
the progress root's stack.


---

## 3. New file `App/AddToPlanHandoff.swift` — the F06 half of "Add to plan"

F07 decides *what* to forward; this is the only file that has to know both halves. It is deliberately in
`App/` and not in either feature: it is the single place where an F06 type and an F07 type meet, and putting
it inside either feature would make that feature depend on the other.

```swift
//
//  AddToPlanHandoff.swift
//  StudyForge
//
//  F07 G11 → F06 G09 — opens Add Study Time with the tapped subject already selected.
//
//  WHY THIS EXISTS AS ITS OWN FILE
//  ------------------------------
//  F07 cannot name `StudyPlanAddTimeView` (it must compile on its own branch, where that file does not
//  exist) and F06 cannot name `AddToPlanIntent` (same reason, mirrored). This is the one seam where the two
//  meet, so it lives at the composition level and nowhere else.
//
//  WHAT IT DOES NOT DO
//  -------------------
//  No planning, no capacity maths, no write. It builds F06's view model, waits for the plan, and hands the
//  subject over. Every rule below this line belongs to F06 and is executed by `tools/tests/f06/run.sh`.
//

import SwiftUI

struct AddToPlanHandoff: View {

    let intent: AddToPlanIntent
    let container: AppContainer

    @State private var viewModel: StudyPlanViewModel

    init(intent: AddToPlanIntent, container: AppContainer) {
        self.intent = intent
        self.container = container
        // F06's own view model over the container's SINGLE plan store — the decorator the container installs,
        // so a confirmed addition reconciles reminders exactly as it does from the planner screen.
        _viewModel = State(initialValue: StudyPlanViewModel(store: container.studyPlans))
    }

    var body: some View {
        Group {
            if let plan = viewModel.plan {
                // `preselectedSubject` is the seam added in-lane (see §6.2). It resolves F07's spelling to the
                // PLAN's own spelling, and falls back to the first subject when the request names none.
                StudyPlanAddTimeView(
                    viewModel: viewModel,
                    plan: plan,
                    preselectedSubject: intent.subject
                )
            } else {
                // The plan has not loaded yet. A spinner rather than an empty form: the subject menu and the
                // availability note are both read from the plan, so a form drawn before it could not be
                // submitted — and would look like a refusal.
                ProgressView()
                    .task { await viewModel.load() }
            }
        }
    }
}
```

### 3.1 Every call above, checked against the real declarations

| Call | Declared in | Signature as it exists today |
|---|---|---|
| `StudyPlanViewModel(store:)` | `Features/StudyPlan/StudyPlanViewModel.swift:41` | `init(store: any StudyPlanStore, now: @escaping () -> Date = { .now }, calendar: Calendar = StudyPlanCalendar.make())` |
| `viewModel.plan` | same file, line 138 | `var plan: StudyPlan? { state.value }` |
| `viewModel.load()` | same file, line 485 | `func load() async` |
| `StudyPlanAddTimeView(viewModel:plan:preselectedSubject:)` | `Features/StudyPlan/StudyPlanAddTimeView.swift:48` | `init(viewModel: StudyPlanViewModel, plan: StudyPlan, preselectedSubject: String? = nil)` — the third label is the in-lane seam |
| `container.studyPlans` | `App/AppContainer.swift:153` | `let studyPlans: any StudyPlanStore` |

### 3.2 The `extraMinutes` decision, and why F07 does not make it

`AddToPlanIntent` carries `subject`, `topic`, `mastery` and `origin` — and **no minutes**. That is deliberate,
and it is the one place a reader might expect symmetry with
`AddStudyTimeRequest(subject:extraMinutes:topic:)`.

F06's sheet seeds the minutes from `plan.input.effectiveSessionMinutes` and lets the student step them. F07
has no basis for choosing a number: it knows a mastery percentage, not a study duration, and inventing "add
30 minutes because mastery is 40 %" would be a product rule nobody approved. F06's capacity maths also answers
a different question ("does it fit?") than F07's ("is it weak?"). So the field F07 omits is the field F06
owns. If the owner wants a default other than one session, that is a one-line change in F06's sheet, not a new
field on F07's intent.


---

## 4. The 20 localization keys — exact patch

### 4.1 How the inventory was derived, and why it is 20

Every key below was produced by grepping the consumers first and counting second. **8 + 12 = 20**, and no key
appears twice:

| Group | Keys | Consumer |
|---|---|---|
| Achievement screen chrome | 2 | `ProgressDashboardView.achievementsTitle`, `ProgressAchievementsView.emptyTitle` |
| Six badge titles + details | 12 | `AchievementCatalogue.approved` → `Achievement.titleKey` / `.detailKey` → `ProgressAchievementsView`'s `accessibilityLabel` |
| Export report labels | 4 | `ProgressDashboardViewModel.exportLabels` → `ProgressExportLabels` |
| The two weak-spot controls | 2 | `ProgressDashboardView` init → `ProgressSubjectDetailView.addToPlanTitle` / `.makeQuizTitle`, and the radar row's button |

**Where the deduplication is.** Four of these *replace* borrowed keys rather than adding to them. Until the
patch, `exportLabels` borrowed:

| `ProgressExportLabels` field | Borrowed today | Precise key after the patch |
|---|---|---|
| `title` | `progress.title` | `progress.export.title` |
| `period` | `progress.weeklyHeading` (**"This week"**) | `progress.export.period` |
| `activeDays` | `progress.streak` (**"Streak"**) | `progress.export.activeDays` |
| `sessionsCompleted` | `plan.status.completed` | `progress.export.sessions` |

That is the defect the four keys fix: an exported 30-day PDF currently heads its period **"This week"** and
its active-day count **"Streak"**, because the export reused dashboard words. The other 16 keys are genuinely
new — 14 for the badge grid (which has never had copy) and 2 for the weak-spot controls. Nothing is
duplicated, so the catalogue is exactly `923 + 20 = 943` keys afterwards.

### 4.2 `Core/Localisation/L10n.swift` — 20 new cases

Insert after `case progressSubjectsHeading = "progress.subjectsHeading"` (currently line 506), keeping the
file's aligned-column style:

```swift
    // MARK: G11 — weak-spot controls
    case progressSubjectAddToPlan   = "progress.subject.addToPlan"
    case progressSubjectMakeQuiz    = "progress.subject.makeQuiz"

    // MARK: G12 — achievements
    case progressAchievementsTitle  = "progress.achievements.title"
    case progressAchievementsEmpty  = "progress.achievements.empty"

    case progressAchievementsStreak7Title    = "progress.achievements.streak7.title"
    case progressAchievementsStreak7Detail   = "progress.achievements.streak7.detail"
    case progressAchievementsStreak30Title   = "progress.achievements.streak30.title"
    case progressAchievementsStreak30Detail  = "progress.achievements.streak30.detail"

    case progressAchievementsMastery75Title  = "progress.achievements.mastery75.title"
    case progressAchievementsMastery75Detail = "progress.achievements.mastery75.detail"
    case progressAchievementsMastery90Title  = "progress.achievements.mastery90.title"
    case progressAchievementsMastery90Detail = "progress.achievements.mastery90.detail"

    case progressAchievementsCards50Title    = "progress.achievements.cards50.title"
    case progressAchievementsCards50Detail   = "progress.achievements.cards50.detail"
    case progressAchievementsCards250Title   = "progress.achievements.cards250.title"
    case progressAchievementsCards250Detail  = "progress.achievements.cards250.detail"

    // MARK: G13 — export report labels (replacing four BORROWED keys: see §4.1)
    case progressExportTitle        = "progress.export.title"
    case progressExportPeriod       = "progress.export.period"
    case progressExportActiveDays   = "progress.export.activeDays"
    case progressExportSessions     = "progress.export.sessions"
```


### 4.3 `Resources/en.lproj/Localizable.strings` — the same 20, in English

Insert after `"progress.subjectsHeading" = "Subjects in progress";` (currently line 480), keeping the quoted
`"key" = "value";` form and the closing semicolon:

```strings
/* G11 — weak-spot controls on the weakness radar / subject detail */
"progress.subject.addToPlan" = "Add to plan";
"progress.subject.makeQuiz"  = "Make quiz";

/* G12 — the badge grid */
"progress.achievements.title" = "Achievements";
"progress.achievements.empty" = "Finish a session, a subject or a streak to earn your first badge.";

"progress.achievements.streak7.title"    = "7-day streak";
"progress.achievements.streak7.detail"   = "Study 7 days in a row";
"progress.achievements.streak30.title"   = "30-day streak";
"progress.achievements.streak30.detail"  = "Study 30 days in a row";

"progress.achievements.mastery75.title"  = "75% mastery";
"progress.achievements.mastery75.detail" = "Reach 75% in any one subject";
"progress.achievements.mastery90.title"  = "90% mastery";
"progress.achievements.mastery90.detail" = "Reach 90% in any one subject";

"progress.achievements.cards50.title"    = "50 cards mastered";
"progress.achievements.cards50.detail"   = "Master 50 flashcards";
"progress.achievements.cards250.title"   = "250 cards mastered";
"progress.achievements.cards250.detail"  = "Master 250 flashcards";

/* G13 — export report, replacing four borrowed keys */
"progress.export.title"      = "Progress report";
"progress.export.period"     = "Period";
"progress.export.activeDays" = "Active days";
"progress.export.sessions"   = "Sessions completed";
```

### 4.4 What this makes work, and what it does not

| After the patch | Effect |
|---|---|
| The two control titles are non-empty | "Add to plan" and "Make quiz" are **drawn** — the gating in `ProgressSubjectDetailView` and `canMakeQuiz` is exactly `title.isEmpty` |
| `progress.achievements.title` exists | the badge grid gains a heading |
| `progress.achievements.empty` exists | the empty grid gains a sentence instead of a bare glyph |
| The 12 badge keys exist | `ProgressAchievementsView`'s `accessibilityLabel` stops reading `progress.achievements.streak7.title` aloud |
| The 4 export keys exist | the PDF stops saying "This week" over a 30-day range |

**It does not make a single screenshot possible.** A screen still has to be captured on an authorised macOS
host; keys make a screen *correct*, not *photographed*.

### 4.5 Arabic, and why these are English-only

`tools/check-strings.py` requires `en.lproj` and `ar.lproj` to agree. On the standalone F07 branch `ar.lproj`
still exists, so adding 20 English-only keys there would fail that check **locally**. On `develop` the Arabic
bundle was consolidated, and after the F06 integration merges this work sits on that state — so the check
passes there. Apply this patch **after** the F06 branches reach `develop`, and add Arabic entries in the same
commit if the owner wants parity immediately. That is the owner's call and is not assumed here.


---

## 5. The localization inventory, verified against actual consumers

This is the check the instruction asked for, run rather than asserted. Each row is a key from §4 and the line
of Swift that reads it.

| Key | Read by | File |
|---|---|---|
| `progress.subject.addToPlan` | `addToPlanTitle` → `Label(addToPlanTitle, systemImage: "plus.circle")` | `ProgressSubjectDetailView.swift` |
| `progress.subject.makeQuiz` | `makeQuizTitle` → `Label(makeQuizTitle, systemImage: "checklist")` | `ProgressDashboardView.swift` (radar row) + `ProgressSubjectDetailView.swift` |
| `progress.achievements.title` | `achievementsTitle` → `heading(achievementsTitle, systemImage: "rosette")` | `ProgressDashboardView.swift` |
| `progress.achievements.empty` | `emptyTitle` → `Text(emptyTitle)` | `ProgressAchievementsView.swift` |
| `progress.achievements.{streak7,streak30,mastery75,mastery90,cards50,cards250}.title` | `Achievement.titleKey` | `AchievementCatalogue.approved`, read by `ProgressAchievementsView.badge(_:)` |
| `progress.achievements.{…}.detail` | `Achievement.detailKey` | same |
| `progress.export.title` | `ProgressExportLabels.title` | `ProgressDashboardViewModel.exportLabels` |
| `progress.export.period` | `ProgressExportLabels.period` | same |
| `progress.export.activeDays` | `ProgressExportLabels.activeDays` | same |
| `progress.export.sessions` | `ProgressExportLabels.sessionsCompleted` | same |

**Two keys were dropped from an earlier draft because they have no consumer.** `progress.achievements.locked`
and `progress.achievements.earned` were proposed, then grepped: the badge renders `current/threshold` as a
value and states "earned" through `.accessibilityAddTraits(.isSelected)` plus the ring, never through a word.
Nothing would read them, so they are **not** in this patch. The inventory is 20, not 22.

**And one group is deliberately excluded.** `StudyPlanAddTimeView` still borrows four keys for F06's add-time
sheet. Those belong to F06's own patch and are not double-counted here.

---

## 6. What is already done in-lane — no owner action

Listed so the owner knows what **not** to look for, and so no reader assumes these are still pending.

### 6.1 F07 — Make Quiz, complete except the composition line

| File | Status |
|---|---|
| `Core/Progress/ProgressMakeQuizRoute.swift` | `MakeQuizRoute` (+ `Identifiable`), `MakeQuizOutcome` (+ `.storeUnavailable`), `MakeQuizPresenting`, `MakeQuizRouter` |
| `Core/Progress/ProgressMakeQuizPresenter.swift` | **new** — the production consumer: reads the library, resolves, opens at most one generator |
| `Core/Progress/ProgressWeakSpotActions.swift` | **new** — the Add to Plan hand-over, extracted so it is executable |
| `Core/Progress/AddToPlanIntent.swift` | `Identifiable`, so the composition can drive `.sheet(item:)` |
| `Features/Progress/ProgressMakeQuizSheet.swift` | **new** — F05's `QuizGenerateView`, seeded; no second generator |
| `Features/Progress/ProgressDashboardView.swift` | wired: radar-row button, subject-detail hooks, `ai` / titles / `onAddToPlan` parameters, `.sheet` on the route, badge grid mounted |
| `Features/Progress/ProgressSubjectDetailView.swift` | `onMakeQuiz` hook + `makeQuizTitle` (empty ⇒ not drawn) |
| `Features/Progress/ProgressAchievementsView.swift` | `emptyTitle`, so the empty-state key has a consumer |
| `ios/StudyForge/StudyForgeTests/ProgressMakeQuizPresenterTests.swift` | **new** — 8 Swift-Testing cases (macOS runner) |
| `tools/tests/f07/` | P29–P36 added; **executed: 99 assertions, 0 failures** |

### 6.2 F06 — the preselect seam, on the integrated branch

| File | Status |
|---|---|
| `Core/Planning/AddStudyTimePreselection.swift` | **new** — the plan-spelling rule, in `Core` so it is executable |
| `Core/Planning/StudyPlanReminderReconciling.swift` | **new** — the lifecycle capability protocol |
| `Core/Planning/ReminderSyncingStudyPlanStore.swift` | conforms to it (no behaviour change) |
| `Features/StudyPlan/StudyPlanAddTimeView.swift` | `preselectedSubject: String? = nil` — every existing call site unchanged |

Both F06 changes are **type-checked** on `feat/F06-calendar-month-view` @ `3a7c1561`:
`typecheck.sh` **PASS — Core/Planning (20 files) + L10n + StudyPlanWizardViewModel**.
The `f06/run.sh` figure **cannot be produced on that branch**, which carries no harness, so
**486, executed on `feat/F06-availability-grid`, is the executed number**; **493 (486 + 7) is
projected for the integrated tree and was never executed**.

---

## 7. What remains, honestly

| Item | Who | Blocked on |
|---|---|---|
| Patches 1–3 above | owner | nothing technical — they are written out |
| Patch 4, the 20 keys (12 consumed today + 8 not yet consumed) | owner | apply after the F06 branches reach `develop` (Arabic parity) |
| Any screenshot | anyone with a Mac | an authorised macOS host with Xcode |
| The Swift-Testing suites (41 + 8 cases) | CI | a macOS runner; CI currently fails at 0 steps on account billing |
| Pushing the two F06 merge commits | owner | a PR, by policy |

**No claim here rests on code executed for the app shell.** The executed evidence is
`tools/tests/f06/run.sh` (**486 executed**; 493 projected, never executed), `tools/tests/f07/run.sh` (99 executed), and the two
`typecheck.sh` scripts. Everything touching SwiftUI is written, parsed for grammar, and **not built**.



---

## 8. Re-verification after the 4 December publication (evening)

Sections 1–3 were written before the branches were published. They were re-checked against the pushed tips
`e2068dd9` (F07) and `b2f6d411` (F06 month); **nothing in them has drifted**, and the patches remain correct
and unapplied.

**What was re-measured, and where:**

| Claim | Evidence, re-read tonight |
|---|---|
| `onAddToPlan` is never supplied | `App/SignedInShellView.swift:97-103` passes five arguments only; `grep -rn onAddToPlan ios/…/App/` → **0 hits** |
| The intent is produced but stops at the closure | `Core/Progress/ProgressWeakSpotActions.swift:53,55`; `Features/Progress/ProgressDashboardView.swift:56,77` |
| The reconciler has no caller | `grep -rn 'scenePhase\|ReconcileEvent\|reconcileReminders' ios/…/App/` → **0 hits**; coordinator at `Core/Planning/ReminderReconciliation.swift:77`, `handle(_:)` at `:126`, events at `:57-70` |
| `StudyPlanAddTimeView` accepts a preselect | `Features/StudyPlan/StudyPlanAddTimeView.swift:48` — `init(viewModel:plan:preselectedSubject:)` |
| `AddStudyTimePreselection` resolves the spelling | `Core/Planning/AddStudyTimePreselection.swift:24,31` (`subject(from:in:)`) |
| The seam cannot compile on F07 alone | `Features/StudyPlan/` holds **5** files on `e2068dd9` and **20** on `b2f6d411` |

**Lane verdicts, against the deployed `origin/develop` guard (not PR #173):**

- `ios/StudyForge/StudyForge/App/AppContainer.swift` → **SHARED** — M3 may modify it (warning: *"keep it to 1-2 lines"*). §1's reminder hook therefore has a permitted route, but it is a composition change that must ship with §2 to have a caller.
- `ios/StudyForge/StudyForge/App/SignedInShellView.swift` → **OUT OF LANE** for M3 (absent from `DIRS`, `TOUCH`, `NEW` and `SHARED`). §2 and §3 need **owner** application.
- `App/AddToPlanHandoff.swift` (new, §3) → **OUT OF LANE** (new file in `App/`, and M3 has no `NEW=` entry for it).

**Status after re-verification — unchanged, and not closeable from this lane:**

| Requirement | Status |
|---|---|
| `AddToPlanIntent` produced by the radar | implemented + harness-tested |
| Intent opens F06 with the subject preselected | **NOT WIRED** (§2 + §3) |
| Minutes persist; progress refreshes | **NOT WIRED** — follows from the above |
| Reconciler routes one event per lifecycle moment | implemented + 8 + 28 harness cases |
| Scene activation / permission / preference dispatch | **NOT WIRED** (§1 + §2) |

**Nothing here has been compiled.** No macOS host exists on this machine, and the patches touch a tree
(F06+F07 combined) that does not exist as a branch. Neither blocker may be marked closed while they are
unapplied.

