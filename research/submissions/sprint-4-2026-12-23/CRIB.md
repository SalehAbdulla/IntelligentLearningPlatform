# In-person assessment crib — Sprint 4 (Saleh Abdulla, 202300540)

> One page. The two features to defend, the commits to open, the tests to run, and the one thing
> per feature worth memorising. See `docs/11-APP-IMPLEMENTATION-VIVA.md` for the wider question bank.

## The two features

### 1. F14 — notifications end-to-end

**The 60-second story.** A notification has three lives: *deciding* one should exist (the planner),
*delivering* it (the scheduler), and *landing* on the right screen when tapped (the route). This
sprint finished all three: one shared unread badge, an inbox reachable from every shell, an event
planner for the events the app actually has, and the reminder-reconciliation hooks M3 handed over.

**Open these files.**
- `Core/Notifications/NotificationBadgeModel.swift` — the one `unread` count every bell reads.
- `Features/Notifications/NotificationsInboxView.swift` — the inbox (`init(container:)`), pushed
  directly by every bell / Notifications row; preferences & scheduled reminders are Profile rows.
- `DesignSystem/Components/SFNotificationBell.swift` — the bell on Home, Tutor Studio, Admin.
- `Core/Notifications/NotificationEventPlanner.swift` — quiz due, group activity, achievement.
- `Core/Planning/ReminderReconciliation.swift` — M3's coordinator; the three hooks applied in
  `SignedInHomeView`/`RootView`/`NotificationPermissionViewModel`/`NotificationPreferencesViewModel`.

**Commits to open** (in the report §7 and `evidence/commits.txt`): the `feat(F14)` block —
`2099ba87` (badge model) → `4cd421d5` (bell) → `c929b265` (hub) → `599be868` (event planner) →
`15debbff`/`5e3afe2a`/`510128e8` (the three reconciliation hooks).

**Tests to run.**
`NotificationBadgeModelTests` · `NotificationEventPlannerTests` · `ReminderReconciliationWiringTests` ·
`StudyReminderReconciliationTests` · `NotificationRouteTests` · `NotificationAccessibilityTests`.

**The hard part (say this).** Deciding *when* to notify is a pure function — `NotificationReminderPlanner`
and `NotificationEventPlanner` take the stores' state + preferences + `now` and return notifications,
with ids derived from the thing they're about, so re-syncing is idempotent. That is why a quiet hour
or a muted kind just makes the function return nothing, rather than a filter buried in a view.

**The one thing that is deliberately cut:** a tutor's review-decision notification and server push —
both need a backend function this build does not have, so the planner covers only what the app knows
locally.

### 2. F02 — the library tail

**The 60-second story.** Three things a library a student actually lives in needs: deleting safely,
coming back to the same view, and reopening where you left off. All three were missing and are now
tested seams.

**Open these files.**
- `Features/Library/MaterialLibraryView.swift` — the `confirmationDialog` delete (F02-f).
- `Core/Materials/LibraryBrowseStateStore.swift` — search/sort/filter survive a relaunch (F02-e).
- `Core/Materials/ReadingPositionStore.swift` — the `[page N]` per material; the reader resumes (F02-c).
- `Features/Library/MaterialDetailView.swift` — `scrollPosition(id:)` resume.

**Commits to open:** the `feat(F02)` block — `042627c5` (confirm delete) → `ab0cd2ab`/`07e69a68`
(browse state) → `6dd845d3`/`d2ca180e` (reading position).

**Tests to run.** `MaterialLibraryTests` (delete + confirmation) · `LibraryBrowseStateTests` ·
`ReadingPositionTests` · `ImportMaterialTests`.

**The hard part (say this).** The position is a **page number**, not a scroll offset — a page survives
a different screen width or type size; an offset does not. And a stored page the material no longer has
falls back to the top instead of scrolling to nowhere (`ReadingPosition.resumePage`).

## The integration story (it's half the sprint)

The notification work *depended on* teammates' branches: M3's reminder-reconciliation coordinator, M2's
flashcards and summaries stores, M4's groups. So the sprint was **integration first** — five branches
merged `--no-ff` under doc 24 §4's protocol, after reconciling two duplicate-collision files (F04/F03)
and fixing real defects in them (a missing `statTile`, an accuracy test that contradicted its code).
That is in `docs/24` §4.2–4.3 — worth knowing how it was resolved, not just that it built.

## What I'd say to "what would a test not catch?"

The AX3 truncations (greeting "Good afternoon,…", streak "3-day…", header "Good…" and an avatar
monogram clipped to a dot). They compiled, the suite was green, the previews looked fine — only
running the app at the largest Dynamic Type showed them. Fixed in `SignedInHomeView` /
`SFStreakWeekStrip` / `SFDashboardHeader`; the AX3 figures are in the report.
