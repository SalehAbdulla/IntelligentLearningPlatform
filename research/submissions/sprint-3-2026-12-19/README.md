# Sprint 3 submission — Saleh Abdulla (202300540)

> **Due: Saturday 19 December 2026, 23:59 — Moodle upload only.**
> Sprint 3 has **no in-person assessment** (the week after is the academic break, 20–26 Dec); the document
> is the only evidence for this sprint. It may still be asked about during the Sprint 4 assessment, so every
> claim here must be one I can explain.

## Contents

| File | What it is |
|---|---|
| `report.html` | the report as source; the content lives here, not in the PDF |
| `report.css` | print-first stylesheet (copied from Sprint 2) |
| `report.js` | generation date, figure numbers, tick counts — nothing that can print blank |
| `assets/` | the **11** Sprint 3 simulator screenshots, **captured 19 Dec 2026** from the working-tree build: 5 student roots (Home · Library · Study · Progress · Profile), 4 tutor screens (Studio · Courses · Review · Profile), the Course editor and the Admin dashboard. Each screen in §2 also has its commits listed under it. |
| `evidence/commits.txt` | **72 commits** from `5a63e493` to `1cba77ee`, each with its GitHub URL |
| `evidence/files-changed.txt` | **90 created, 53 modified**, each with a blob URL |
| `evidence/tests.txt` | the last recorded run: **1227 tests in 177 suites** — **re-run before upload** |
| `evidence/firestore-read.txt` | real `materials`/`users` documents as the server sees them |
| `evidence/deployed-rules.txt` | `check-deployed-rules.js` — currently reports **DRIFT** (see below) |
| `evidence/ui-pass/` | the capture commands + a per-screenshot "what this proves" table |
| `sprint-3-contribution-saleh-abdulla-202300540.pdf` | the built submission, **13 pages** |

## Regenerate everything

```bash
python3 tools/build-sprint-evidence.py --sprint 3      # commits + files, from git (base 5a63e493)
node tools/check-deployed-rules.js > research/submissions/sprint-3-2026-12-19/evidence/deployed-rules.txt
cd backend && GOOGLE_APPLICATION_CREDENTIALS="$HOME/.studyforge/serviceAccountKey.json" \
  node scripts/verify-writes.mjs > ../research/submissions/sprint-3-2026-12-19/evidence/firestore-read.txt
bash tools/test-ios.sh                                   # then paste the summary line into evidence/tests.txt
bash tools/build-sprint-pdf.sh sprint-3                  # rebuild the PDF from report.html
bash tools/check-sprint-pack.sh 3                        # must print "uploadable"
```

## What this sprint covers (13–19 Dec 2026)

- **F02** — the Library → reader → generators → bookmarks loop; material reader (`MaterialDetailView`),
  action sheet, filter, page markers; **photo import with on-device OCR** (`ImageTextExtractor`,
  `ImageCompressor`), pasted links, material covers; the student **course library** (phase 1).
- **F01** — `SessionEndReason`, `SignOutCoordinator`, one material shelf per account, the pending-tutor screen.
- **F14** — `NotificationRoute` deep links, `AppBadge`, `ScheduledRemindersView`.
- **UI pass** — one design-system layer (`Elevation`, `SFPressStyle`, `SFSectionHeader`, `SFRing`,
  `SFStatRow`, `SFGreetingHeader`, `SFStreakChip`) and the five student roots rebuilt on it; `SFTabBar`
  frosted pill with the raised Study button and a scroll-edge fade per root.
- **Tutor** — the four-tab spine (**D35**: Studio · Courses · raised Create · Review · Profile),
  `TutorCoursesView`, `TutorReviewView` / `TutorReviewLoader`, `CourseEditorView` rebuilt.
- **Visibility** — the plan chip and Subscription row are student-only (**D36**), the DEBUG "Your Access"
  plan row is student-only (**D37**); `ProfileVisibility` + tests pin it.

## Known gap, recorded rather than hidden

**Deployed Firestore rules drift from the repo** (`evidence/deployed-rules.txt`). The deployed copy
(2026-12-03) lacks the profile-text bounds the repo's `backend/firestore.rules` now has; the check is
fail-closed. Fix: `cd backend && npm test && firebase deploy --only firestore:rules`.

## Before uploading

- [ ] `bash tools/test-ios.sh` is green at `1cba77ee` (or the latest pushed commit) and the summary line in
      `evidence/tests.txt` is the real one.
- [ ] `bash tools/check-sprint-pack.sh 3` prints **"uploadable"**.
- [ ] Open the PDF and read the cover: the date is today, the cover says **Sprint 3 of 4**.
- [ ] Upload to Moodle before **Sat 19 Dec 2026, 23:59** and keep the confirmation.
- [ ] `git status` is clean and the branch is pushed (the evidence URLs must resolve on the pushed branch).
