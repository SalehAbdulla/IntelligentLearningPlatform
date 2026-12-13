# F06 localisation — consumer audit and the exact owner patch (3 December 2026)

**Status: nothing applied.** `Core/Localisation/L10n.swift` is in the owner's lane and the two
`.strings` files are SHARED. This document replaces §32.11 of `F06-tasbeeh.md`, which listed **26**
keys; the audit below keeps **18** and names, for each one, the code that will read it.

> The old list was not wrong about the words. It was wrong about the *count*, because five of its keys
> name a slot that no screen has and three belong to a branch whose screen takes its copy by injection.
> A key nobody reads is dead copy in two languages — the exact thing "no unused keys" forbids.

---

## 1. The precondition, measured rather than assumed

`origin/develop` has **no `ar.lproj`**; this branch still does, because it predates that deletion.

```
git ls-tree --name-only origin/develop:ios/StudyForge/StudyForge/Resources
  Assets.xcassets
  en.lproj                      ← no ar.lproj
ls ios/StudyForge/StudyForge/Resources        (feat/F06-availability-grid)
  ar.lproj/  Assets.xcassets/  en.lproj/
```

So an English-only key added **today** fails the repository's own gate. Proven, not argued — the
probe appended one key to `en.lproj` and ran the checker:

```
x ar: missing 1 key(s) present in en: ['plan.replan.keep.probe']
VERDICT: CHECKS FAILED
```

The file was restored immediately, and the gate passes again:

```
VERDICT: ALL CHECKS PASSED (920 keys x 2 languages)
```

**Ordering is therefore a hard requirement, not a preference:** the patch lands **after** `develop`'s
deletion of `ar.lproj` has reached this branch. If the owner prefers to apply it sooner, it must carry
**18 Arabic entries as well**, and `check-strings.py` is what decides which of the two applies.

---

## 2. Key by key — the consumer, and whether the slot exists

"Slot" means: the place in a view that would render the string. A key whose slot does not exist is not
blocked by the owner; it is **unused**, and it is removed below.

### 2.1 Availability branch (`feat/F06-availability-grid`, PR #176) — 18 keys

| Key | Consumer (file · symbol) | Slot |
|---|---|---|
| `plan.replan.title` | `StudyPlanReplanPreviewView.swift:74` `.navigationTitle(viewModel.replanPreviewTitle)` | ✅ reads `L10n.planReplan` today |
| `plan.replan.accept` | `StudyPlanReplanPreviewView.swift:235` `primaryAction(title: viewModel.replanAcceptTitle)` | ✅ reads `L10n.planReplan` |
| `plan.replan.keep` | `StudyPlanReplanPreviewView.swift:241` `secondaryAction(title: viewModel.replanKeepTitle)` | ✅ reads `L10n.commonCancel` |
| `plan.diff.added` | `StudyPlanReplanPreviewView.swift:202-204` `.accessibilityLabel` of `changeRow` | ⚠ slot exists, **unfilled**: the row conveys its kind by symbol and colour only, so VoiceOver announces the subject and times with no word for *added* |
| `plan.diff.moved` | same | ⚠ same gap |
| `plan.diff.removed` | same | ⚠ same |
| `plan.diff.preserved` | same | ⚠ same |
| `plan.addSession.title` | `StudyPlanAddSessionView.swift:74` (sheet title via `viewModel.addSessionTitle`) | ✅ reads `L10n.planSessionDetail` |
| `plan.addSession.issue.unknownSubject` | `StudyPlanAddSessionView.swift:333` `issueValue(_:)` | ✅ slot exists; renders the subject's value, not a sentence |
| `plan.addSession.issue.invalidDuration` | same | ✅ |
| `plan.addSession.issue.invalidStart` | same | ✅ |
| `plan.addSession.issue.crossesMidnight` | same | ✅ |
| `plan.addSession.issue.inThePast` | same | ✅ |
| `plan.addSession.issue.blockedDay` | same | ✅ |
| `plan.addSession.issue.afterDeadline` | same | ✅ |
| `plan.addSession.issue.afterExam` | same | ✅ |
| `plan.addSession.issue.outsideAvailability` | same | ✅ |
| `plan.addSession.issue.overlapsExisting` | same | ✅ |

The ten issue keys are ONE requirement, not ten: `ManualSessionIssue` has exactly ten cases, the sheet
lists **every** objection at once (not just the first), and a per-case key is the only shape that lets

### 2.2 Removed from the patch — five keys that no screen reads

| Key | Why it is gone |
|---|---|
| `plan.replan.moving` | The comparison card has no section header: `changeList` (`StudyPlanReplanPreviewView.swift:167`) is a bare `ForEach`. Adding a header would be new UI, not a translation. |
| `plan.replan.summary` | "3 missed, 5 knock-on changes" duplicates what the badge row already states — `countBadge(symbol:count:)` with `✓` / `=` and the numbers themselves. Two renderings of one fact. |
| `plan.replan.column` | "Session · Before → After" heads a two-row cell that already reads as subject-then-times. There is no column. |
| `plan.addSession.subject` | The subject field renders a `Menu` whose value IS the subject (`StudyPlanAddSessionView.swift:137-148`), with `label: nil` on purpose. A caption saying "Subject" above a control showing "Maths" adds a word, not information. |
| `plan.addSession.startTime` | Same shape: the start-time field is a clock symbol plus the time (`:178-189`). `plan.startTime` does not exist and a formatted time labels itself. |

### 2.3 Month-calendar branch (PR #175) — **zero keys required**

§32.11 listed three. Measured on `feat/F06-calendar-month-view`:

| Old key | Reality on #175 |
|---|---|
| `plan.month.segment.week` | The segmented control uses `viewModel.weekHeading` → `L10n.planWeekHeading`, which **already exists**. |
| `plan.month.segment.month` | The month segment's label is a local `monthTitle` derived from the displayed month, not a static word. |
| `plan.month.unavailable` | `StudyPlanMonthScreen` takes its copy as an **injected parameter** by design (`StudyPlanMonthScreen.swift:18`: "key passed in by the caller. `L10n.swift` … outside M3's lane"). A key would still be unread. |

Conclusion: **#175 needs no new key.** Its requirement is the existing `plan.weekHeading`, plus a
product decision on the unavailable-state sentence — which is a sentence nobody has written, not a
translation of one.

### 2.4 Targeted planning — **zero keys in this patch**

`ReplanRequest` scopes and the additive flow are model- and view-model-level. There is **no add-time
sheet** and no scoped-replan sheet: both reuse the existing G09 preview, so they add no copy. When the
add-time sheet is built it will need its own keys — title, an "extra time" caption, an
"*N* of *M* added" summary and a shortfall sentence — and they must join **that** patch, not this one.
Pre-adding them now would be exactly the dead copy §2.2 removes.


---

## 3. The exact patch — 18 keys, 18 accessors, 18 Arabic entries **or** none (see §1)

### 3.1 `Resources/en.lproj/Localizable.strings` — append after the `plan.*` block

```
/* F06 - G09 re-plan preview. Consumers: StudyPlanReplanPreviewView.swift:74,235,241 */
"plan.replan.title"   = "Rebalance the week?";
"plan.replan.accept"  = "Accept new plan";
"plan.replan.keep"    = "Keep current plan";

/* F06 - G09 change-row kinds, read by the ROW's accessibility label
 * (StudyPlanReplanPreviewView.swift:202-204). Symbol and colour carry the kind visually;
 * these keys are what makes it audible. No placeholder: a kind is a word. */
"plan.diff.added"     = "Added";
"plan.diff.moved"     = "Moved";
"plan.diff.removed"   = "Removed";
"plan.diff.preserved" = "Completed, kept";

/* F06 - S05 add-a-session sheet title (StudyPlanAddSessionView.swift:74) */
"plan.addSession.title" = "Add a session";

/* F06 - S05 validation sentences, one per ManualSessionIssue case, in the enum's
 * canonical order so the sheet can list EVERY objection. No placeholders: the value the
 * objection is about is already drawn beside it by issueValue(_:). */
"plan.addSession.issue.unknownSubject"      = "Choose one of your subjects";
"plan.addSession.issue.invalidDuration"     = "Choose a valid length";
"plan.addSession.issue.invalidStart"        = "Choose a start time";
"plan.addSession.issue.crossesMidnight"     = "A session can't run past midnight";
"plan.addSession.issue.inThePast"           = "Choose today or a later day";
"plan.addSession.issue.blockedDay"          = "You've blocked that day";
"plan.addSession.issue.afterDeadline"       = "That's after your deadline";
"plan.addSession.issue.afterExam"           = "That's on or after the exam";
"plan.addSession.issue.outsideAvailability" = "That time is outside your availability";
"plan.addSession.issue.overlapsExisting"    = "Another session is already there";
```

**Placeholder validation.** Every one of the 18 is a plain sentence: **0 placeholders**. That is not
an accident — it is what makes `check-strings.py`'s rule 4 and rule 6 trivially satisfiable across
languages, and it is why the keys with a `%@` in the old list (`plan.replan.summary`) were removed with
the slot that would have needed them. Nothing here is a plural.

**Wording validation.** Each sentence is written for the control that shows it: the ten issue lines are
imperatives ("Choose…") except the four that report a state ("You've blocked that day", "That's after
your deadline", "That's on or after the exam", "Another session is already there"), because those are
facts about the student's own plan, not instructions. `plan.diff.preserved` is "Completed, kept" and not
"Preserved": the word the student used is *completed*, and the comma carries the rule.

### 3.2 `Core/Localisation/L10n.swift` — append to the F06 block

```swift
    // MARK: F06 re-plan preview (G09), change kinds, add-session sheet (S05)
    // 18 keys, one entry each: no key here is plural and none carries a placeholder, so
    // Resources/ has exactly one line per key per language — see the audit for why the
    // other 8 candidates were removed rather than translated.
    case planReplanTitle     = "plan.replan.title"
    case planReplanAccept    = "plan.replan.accept"
    case planReplanKeep      = "plan.replan.keep"
    case planDiffAdded       = "plan.diff.added"
    case planDiffMoved       = "plan.diff.moved"
    case planDiffRemoved     = "plan.diff.removed"
    case planDiffPreserved   = "plan.diff.preserved"
    case planAddSessionTitle = "plan.addSession.title"
    case planAddSessionIssueUnknownSubject      = "plan.addSession.issue.unknownSubject"
    case planAddSessionIssueInvalidDuration     = "plan.addSession.issue.invalidDuration"
    case planAddSessionIssueInvalidStart        = "plan.addSession.issue.invalidStart"
    case planAddSessionIssueCrossesMidnight     = "plan.addSession.issue.crossesMidnight"
    case planAddSessionIssueInThePast           = "plan.addSession.issue.inThePast"
    case planAddSessionIssueBlockedDay          = "plan.addSession.issue.blockedDay"
    case planAddSessionIssueAfterDeadline       = "plan.addSession.issue.afterDeadline"
    case planAddSessionIssueAfterExam           = "plan.addSession.issue.afterExam"
    case planAddSessionIssueOutsideAvailability = "plan.addSession.issue.outsideAvailability"
    case planAddSessionIssueOverlapsExisting    = "plan.addSession.issue.overlapsExisting"
```

### 3.3 The consumer edits this patch unblocks — all in M3's lane, one line each

| After the patch lands | File | Edit |
|---|---|---|
| 3 replan labels + sheet title | `StudyPlanViewModel` | `replanPreviewTitle`, `replanAcceptTitle`, `replanKeepTitle`, `addSessionTitle` return the new accessors instead of the borrowed ones |
| 4 change kinds | `StudyPlanViewModel` | add `changeKindTitle(_ kind:)`; `StudyPlanReplanPreviewView` folds it into `changeRow`'s `.accessibilityLabel` |
| 10 issue sentences | `StudyPlanViewModel` | add `issueTitle(_ issue:)`; the sheet renders it **above** `issueValue(issue)`, keeping the value as the detail |

Those four edits are the whole remaining work, and none of them can be written before the accessors
exist — a `L10n.planAddSessionIssueBlockedDay` reference does not compile against a catalogue that has
no such case. That is why the consumer side is *prepared* here rather than applied.

it do so without concatenating words in code.
