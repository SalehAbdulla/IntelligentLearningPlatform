# UI pass — evidence (Sprint 4, 23 Dec 2026)

Four simulator screenshots, captured from the **iPhone 17** simulator (iOS 27.0) on **23 Dec 2026**
from the working-tree build. They are the screenshots that show the Sprint 4 changes: the
notification bell now reachable from every shell (F14-b), and the student-only Profile.

## How they were produced

```bash
# boot the iPhone 17 simulator (UDID 08D34825-D798-4328-929A-18616BEA64CB)
xcrun simctl boot 08D34825-D798-4328-929A-18616BEA64CB

# build the app for the simulator
xcodebuild -project ios/StudyForge/StudyForge.xcodeproj -scheme StudyForge -configuration Debug \
  -destination 'id=08D34825-D798-4328-929A-18616BEA64CB' CODE_SIGNING_ALLOWED=NO build
APP=~/Library/Developer/Xcode/DerivedData/StudyForge-*/Build/Products/Debug-iphonesimulator/StudyForge.app
xcrun simctl install 08D34825-D798-4328-929A-18616BEA64CB "$APP"

# STUDENT (Home with the bell; Profile with the student-only Plan chip)
xcrun simctl launch <udid> com.studyforge.app -seedDemo -seedRole student -tab home
sleep 12; xcrun simctl io <udid> screenshot assets/student-home.png
xcrun simctl launch <udid> com.studyforge.app -seedDemo -seedRole student -tab profile
sleep 12; xcrun simctl io <udid> screenshot assets/student-profile.png

# TUTOR Studio (the new bell in the header) and ADMIN dashboard (the new bell in the header)
xcrun simctl launch <udid> com.studyforge.app -demoStaffProfile tutorBusy -tab studio
sleep 12; xcrun simctl io <udid> screenshot assets/tutor-studio.png
xcrun simctl launch <udid> com.studyforge.app -demoStaffProfile adminBusy
sleep 12; xcrun simctl io <udid> screenshot assets/admin-home.png
```

`-seedDemo` fabricates the student account; `-seedRole student` picks the role; `-tab <name>` picks
the root; `-demoStaffProfile <name>` swaps in the offline staff fixture. All are `#if DEBUG` hatches.

## What each shot proves

| File | Proves |
|---|---|
| `student-home.png` | The bell at the top-right of the Home greeting row (the shared `SFNotificationBell`), the 5-tab spine |
| `student-profile.png` | The student-only **Plan: Free** chip (D36); the Notifications hub row sits below the fold |
| `tutor-studio.png` | The **new bell in the Tutor Studio header** beside the avatar — F14-b: the tutor shell had no bell before |
| `admin-home.png` | The **new bell in the Admin header** beside the avatar (card-based shell) |
| `ax3-home.png` | **Student Home at AX3** (largest accessibility Dynamic Type) — after the two truncation fixes (greeting stacks and wraps; streak strip stacks its label). Produced by `xcrun simctl ui <udid> content_size accessibility-extra-extra-extra-large` then launching `-seedDemo -seedRole student -tab home`. |
| `ax3-tutor-studio.png` | **Tutor Studio at AX3** — after the header stacking fix: greeting wraps, bell on its own row, avatar monogram reads "DA". `-demoStaffProfile tutorBusy -tab studio` at AX3. |
| `ax3-library.png` | **Library at AX3** — the title wraps over three lines ("Big-O cheat sheet") after the row stacks; `-seedDemo -seedRole student -tab library` at AX3. |
| `ax3-progress.png` | **Progress at AX3** — the three stat tiles stack, labels read "Mastery · Day streak · This week" in full (`SFStatRow` stacks at AX); `-tab progress`. |
| `ax3-study.png` | **Study at AX3** — the inline title "Study companion" and the wrapped scope chip "3 materials · 28 pages"; `-tab study`. |
| `student-library.png`, `student-study.png`, `student-progress.png` | The rest of the student roots at standard size (23 Dec 2026) |
| `tutor-courses.png`, `tutor-review.png`, `tutor-profile.png` | The tutor's other tabs — **tutor-profile** shows no Plan chip and no Subscription row (D36) |
| `reduce-motion-home.png` | Home with **Reduce Motion on** (`simctl spawn <udid> defaults write com.apple.Accessibility ReduceMotionEnabled -bool true`): all content renders, animations dropped |
| `cold-start-onboarding.png`, `cold-start-signin.png` | Erased-simulator cold start: onboarding then the sign-in screen |

## What these do NOT show, and why

- The Notifications **hub** and **inbox** screens need a tap to reach; the environment has no tap
  automation, so the figures stop at the bells that open the hub.
- Only the launch-hatch-reachable screens are here.
- The standard-size pass covers the shells; **AX3** covers Home, Tutor Studio, Library, Progress and
  Study. iPhone SE is covered by code previews only.
