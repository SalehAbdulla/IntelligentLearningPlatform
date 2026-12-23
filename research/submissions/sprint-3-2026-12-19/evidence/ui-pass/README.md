# UI pass — evidence (19 Dec 2026, the working-tree build)

Eleven simulator screenshots, captured from the **iPhone 17** simulator (iOS 27.0) on **19 Dec 2026**
from the build of the working tree (which includes the final UI commits of 18–19 Dec).

## How they were produced

```bash
# build the working tree for the simulator (the same build the screenshots show)
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge -configuration Debug \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
UDID=08D34825-D798-4328-929A-18616BEA64CB   # iPhone 17
APP=~/Library/Developer/Xcode/DerivedData/StudyForge-*/Build/Products/Debug-iphonesimulator/StudyForge.app
xcrun simctl install $UDID "$APP"

# STUDENT spine — one launch per tab (the tab is chosen by a DEBUG launch argument)
for t in home library study progress profile; do
  xcrun simctl terminate $UDID com.studyforge.app
  xcrun simctl launch $UDID com.studyforge.app -seedDemo -seedRole student -tab $t
  sleep 6; xcrun simctl io $UDID screenshot assets/student-$t.png
done

# TUTOR spine — the offline staff demo profile (populated) + the tab
for t in studio courses review profile; do
  xcrun simctl terminate $UDID com.studyforge.app
  xcrun simctl launch $UDID com.studyforge.app -demoStaffProfile tutorBusy -tab $t
  sleep 6; xcrun simctl io $UDID screenshot assets/role-tutor.png   # or tutor-$t.png
done

# the Course editor sheet (the Create centre button)
xcrun simctl launch $UDID com.studyforge.app -demoStaffProfile tutorBusy -openCourseEditor
xcrun simctl io $UDID screenshot assets/tutor-course-editor.png

# ADMIN shell (card-based)
xcrun simctl launch $UDID com.studyforge.app -demoStaffProfile adminBusy
xcrun simctl io $UDID screenshot assets/role-admin.png
```

`-seedDemo` fabricates the **Saleh Abdulla** account (`202300540@student.polytechnic.bh`) with a library,
plan and streak; `-seedRole student` picks the role; `-tab <home|library|study|progress|profile>` picks
the root. `-demoStaffProfile <tutorBusy|tutorEmpty|tutorEdge|adminBusy|adminEmpty|adminEdge>` swaps the
whole container for an offline staff fixture (tutor courses, roster, review queue; admin directory,
usage counts). `-openCourseEditor` opens the Create sheet at launch. All are `#if DEBUG` hatches in
`AppContainer` / `SignedInShellView` / `TutorShellView` / `RootView`.

## What each shot proves

| File | Proves |
|---|---|
| `student-home.png` | No navigation bar, greeting + date, 7-day streak strip, paged hero with the 0/3 ring and Start, chip row, Due now, Continue studying, Development card |
| `student-library.png` | Search field, filter + "+", material cards (link / scan / PDF glyphs, tags, per-row menu) |
| `student-study.png` | Scope chip, "Try asking" chips, pinned composer |
| `student-progress.png` | Equal stat tiles, the ring goal, the designed empty card |
| `student-profile.png` | Centred identity, edit by the name, the plan chip (student only), badge strip with all five, Your Studies, sign out |
| `role-tutor.png` | Tutor Studio: the four-tab spine (Studio · Courses · raised Create · Review · Profile), review hero, three tiles, Recent Courses, Study Tools |
| `tutor-courses.png` | Tutor Courses: search, Active / Archived segmented filter, the course rows |
| `tutor-review.png` | Tutor Review: the filter chips, the review groups by course, "Approve all" |
| `tutor-profile.png` | Tutor Profile: the Teaching card, shortcut card, **no plan chip, no Subscription row** (D36) |
| `tutor-course-editor.png` | The rebuilt Course editor (Create sheet): details, term, cover colour, joining mode |
| `role-admin.png` | Admin dashboard: KPI grid (Accounts · Active this week · AI today), Platform usage, Manage list, study-tools card |

## What these do NOT show, and why

- **Deeper screens** (the material reader's inner page, a specific review item, the admin sub-screens) —
  the environment has no tap automation, so only screens reachable by a launch hatch are captured.
- **Dynamic Type at AX3 / iPhone SE** — these are the default-size iPhone 17 captures; previews in code
  cover AX3 and SE.


## How they were produced

```bash
bash tools/run-ios.sh "iPhone 17"

# student spine — one launch per tab, because a tab is chosen by a launch argument
xcrun simctl launch <device> com.studyforge.app -seedDemo -seedRole student -tab home      # …library/study/progress/profile
xcrun simctl io <device> screenshot student-home.png

# role shells
xcrun simctl launch <device> com.studyforge.app -seedDemo -seedRole tutor                # role-tutor.png
xcrun simctl launch <device> com.studyforge.app -seedDemo -seedRole admin                # role-admin.png
```

`-seedDemo` fabricates the **Saleh Abdulla** account (`202300540@student.polytechnic.bh`) with a
library and a plan dated **today**, so the Home hero renders real sessions rather than its empty
state. `-seedRole` chooses which role's shell mounts. Both are `#if DEBUG` hatches in
`AppContainer`.

## What each shot proves

| File | Proves |
|---|---|
| `student-home.png` | No navigation bar, greeting + streak chip + plan chip, Today hero with ring and Start, the day's timeline, due tiles with *encouraging* empty copy, quick actions |
| `student-library.png` | Search field, real **Newest/Title** sort, rows with tags and per-row actions, the disclosure chevron into the material reader |
| `student-study.png` | "Searching: N materials · M pages" from real page counts, "Try asking" with chevrons, composer |
| `student-progress.png` | Stats → activity → subjects → goal, in the frame's order, on the shared `SFStatRow` |
| `student-profile.png` | Centred identity, real stat row, earned badge strip, shortcut card, sign out |
| `role-tutor.png` | `DARK_99`'s card-based shell: no tab bar, profile in the toolbar, "Your study tools" card |
| `role-admin.png` | `DARK_109`'s card-based shell: KPI grid, content counts, Manage list, same study-tools card |

## What these do NOT show, and why

- **Deeper screens** (Courses list, course detail, the material reader, the action sheet, pending
  tutor approval). Reaching them needs a tap, and this environment has no tap automation — the same
  constraint that produced the `-seedRole`/`-tab` hatches. They have SwiftUI previews instead, and
  three of them were driven by unit tests (`CourseLibraryTests`, `ImportImageTests`,
  `TutorPendingTests`).
- **Landscape.** `simctl` exposes no orientation control in this Xcode; see the note in docs/25.
- **Accessibility sizes.** Verified by hand at AX5 on iPhone SE during the pass (two clipping bugs
  found and fixed: `SFRing`'s percentage and `SFTabBar`'s labels). Not re-shot here because a
  screenshot of text reflow is weak evidence compared with the two fixes it produced.
