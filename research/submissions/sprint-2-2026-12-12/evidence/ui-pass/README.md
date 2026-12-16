# UI pass — evidence (15–16 Dec 2026)

Seven simulator screenshots, captured from a **signed** Debug build on **iPhone 17** (iOS 27.0),
after `bash tools/run-ios.sh "iPhone 17"` reported `bundle is signed (keychain available to
FirebaseAuth)`.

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
