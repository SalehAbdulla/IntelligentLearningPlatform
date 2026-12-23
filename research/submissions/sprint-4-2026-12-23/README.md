# Sprint 4 submission — Saleh Abdulla (202300540)

> **Due date TBC** (the Sprint 4 goal records it as not yet announced). Sprint 4 **has an in-person
> assessment** (per docs/26 and the goal), so this document is evidence *plus* a defence.
>
> **State: evidence generated; report + screenshots + PDF + the human test are PENDING.** This
> README records exactly what exists and what is left, so the pack can be finished without
> re-deriving anything.

## What exists now (generated 23 Dec 2026)

| File | What it is |
|---|---|
| `evidence/commits.txt` | **197 commits** from `1cba77ee` to `e6ad99c5` (each with its GitHub URL) — `python3 tools/build-sprint-evidence.py --sprint 4` |
| `evidence/files-changed.txt` | **65 created, 75 modified**, each with a blob URL |

## What is still to do (all need the device or the owner)

| Item | How |
|---|---|
| `report.html` / `report.css` / `report.js` | copy the Sprint 3 ones as the template, rewrite §2 for Sprint 4 |
| `assets/` screenshots | capture from the final build (`tools/capture-screenshot.sh`, see Sprint 3's `evidence/ui-pass/README.md`) |
| `evidence/tests.txt` | `bash tools/test-ios.sh` → last measured **1318 tests in 190 suites** |
| `evidence/firestore-read.txt` | `node scripts/verify-writes.mjs` (needs the service account key) |
| `evidence/deployed-rules.txt` | `node tools/check-deployed-rules.js` — **currently DRIFT**; fix: `cd backend && npm test && firebase deploy --only firestore:rules` |
| PDF | `bash tools/build-sprint-pdf.sh sprint-4` |
| Pack check | `bash tools/check-sprint-pack.sh 4` → *uploadable* |

## What this sprint delivered (code + tests, committed)

- **F14 notifications end-to-end** — inbox reachable from every shell with one shared unread badge
  (`NotificationBadgeModel`, `NotificationsHubView`, `SFNotificationBell`); the three
  reminder-reconciliation hooks (M3's blocked M1 handover); the event planner (quiz due, group
  activity, achievement).
- **F02 library tail** — confirmed delete (F02-f), browse state survives relaunch (F02-e), reader
  resumes at the last-read page (F02-c).
- **Five dependency merges** under the 4-step protocol (F06-reconciliation, F06-granular, F04, F03,
  F09) — including reconciling two duplicate-collisions with M2's branches. See `docs/24` §4.2–4.3.
- **H-1** Sprint 3 tail committed; **1318 tests in 190 suites** measured.

## Before uploading (owner)

Any commit bumps the counts, so after the last commit do this **refresh order** (it is the loop the
pack check enforces):

- [ ] `python3 tools/build-sprint-evidence.py --sprint 4` — regenerates `evidence/commits.txt` + `files-changed.txt`
- [ ] `python3 tools/sync-report-counts.py --sprint 4` — writes the commit count into `report.html`
      (`check-sprint-pack.sh` will tell you the file-count line if that number moved too)
- [ ] `bash tools/build-sprint-pdf.sh sprint-4` — rebuild the PDF (it must be newer than the report)
- [ ] `bash tools/test-ios.sh` green at HEAD; paste the summary into `evidence/tests.txt`
- [ ] `cd backend && npm test && firebase deploy --only firestore:rules`; regenerate `deployed-rules.txt` (must say *match*)
- [ ] the docs/26 §6 human test (erased simulator ×2, then as the demo) + screenshots
- [ ] `bash tools/check-sprint-pack.sh 4` → **uploadable**
- [ ] `git status` clean and the branch pushed (the evidence URLs must resolve on the pushed branch)
