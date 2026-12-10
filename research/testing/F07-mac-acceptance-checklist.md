# F07 — Mac acceptance checklist (10 December 2026)

Everything here needs a Mac with Xcode; nothing on this list has been run, and nothing below is
claimed as passed. Windows evidence is in `F07-tasbeeh.md` §18.5 (154 assertions, 15-file typecheck).

## 0. Preconditions

- [ ] `feat/F06-plan-firestore-compat` (`9fd9300f`) merged, or the archive steps in §4 skipped.
- [ ] Branch `feat/F07-progress-completion` checked out; `git status` clean after the approved commits.
- [ ] `python3 tools/check-strings.py` → passes (no `.strings` file was touched by F07; this proves it).
- [ ] Copy `tools/tests/f07/` from the handover worktree — it is **not** in the repo (`tools/` is
      owner-lane per #173) — and run `bash tools/tests/f07/run.sh` → expect **160 assertions, 0 failures**.

## 1. Build and unit tests

- [ ] `xcodebuild -scheme StudyForge -destination 'platform=iOS Simulator,name=iPhone 15' build`
- [ ] `xcodebuild test -scheme StudyForge -destination 'platform=iOS Simulator,name=iPhone 15'`
- [ ] **Expected new suites:** `F07 unavailable figures` (7 cases), `F07 progress data quality` (7),
      `F07 activity sources` (7), `Progress achievements` (5), `Progress dashboard (F07)` (11).
- [ ] Failure triage: a failed `#expect(... == 0)` where the app shows "Not available" means a fixture
      is asserting the old non-optional type, not that the rule is wrong.

## 2. Nil is not zero — the four headline figures

Run with the app pointed at a store that throws (the in-memory stores' `forceFailure` is not reachable
from the UI, so use the Xcode debugger to inject, or a temporary launch argument).

| # | Step | Expected |
|---|---|---|
| 1 | Plan store fails; quizzes/decks fine; open Progress | Mastery shows a number; **hours this week and streak read "Not available"** — never `0` |
| 2 | Deck store fails only | Cards caption absent; mastery "Not available"; study time and streak still real |
| 3 | Quiz store fails only | Mastery and the weakness radar absent; adherence and cards still real |
| 4 | Archive reader throws (after §4 wiring) | Hours and streak "Not available"; subject rows and adherence intact |
| 5 | Healthy student, no sessions at all | Hours `0`, streak `0`, empty state — **a real zero** |
| 6 | Compare 1 against 5 | The two screens must not read the same; that is the whole requirement |

Screenshot 1, 3 and 5 (they are the evidence for the distinction).

## 3. Export

- [ ] With the plan unreadable: Progress → export → the report's *Minutes*, *Mastery*, *Cards* rows
      read **"Not available"**, never `0`.
- [ ] With a real zero: the same rows read `0`.
- [ ] The PDF renders and the share sheet opens (existing behaviour, must not regress).

## 4. Archive coordination (needs F06-Compat)

- [ ] Apply `F07-F06-archive-adapter.patch` §3 (`recordedEvents()` + the reader) and wire the one line
      in `AppContainer`.
- [ ] Study two sessions, mark both done, delete that plan.
- [ ] Open Progress: the streak **and** the week's minutes still include both sessions.
- [ ] Re-open Progress twice: the totals are **identical** (no double counting on re-read).
- [ ] A plan that still exists is not counted twice: create a plan, complete a session, open Progress
      with that plan live → one item, not two.
- [ ] A skipped archived session: still not counted as activity.
- [ ] Confirmed in Firestore: `activityEvents` documents carry `ownerUid`, `planId`, `sessionId`,
      `measuredMinutes` (absent, not zero), and a `completedAt` distinct from `scheduledAt`.

## 5. Sign-off

- [ ] Record the exact Xcode version, simulator, and each result in `F07-tasbeeh.md` under a new
      §20 — with the same honesty rule used everywhere else: *executed* means run, *parsed* means not.
