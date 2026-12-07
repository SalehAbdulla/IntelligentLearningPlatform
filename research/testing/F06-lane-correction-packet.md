# Correction packet — two F06 regression tests (lane owner action)

| Field | Value |
|---|---|
| **Prepared by** | M3, Tasbeeh Saeed (`202305409`), 2 December 2026 |
| **Requested from** | **M5 Fatema** (owns `StudyForgeTests/` in the lane guard) **or** M1 Saleh (lane configuration) |
| **Branch** | `feat/F06-availability-grid` @ `79bad1b4` + working tree |
| **Why a packet** | `tools/check-lane.sh M3` refuses these two files, and the guard must not be edited without approval |
| **Blocking** | the F06 branch cannot be committed clean until these two corrections land |

## 1. Why these two files must change

The planner gave every subject the **same** start minute on the same day. Two approved tests encode that
defect, so after the fix they fail — for the **right** reason. Neither is deleted, neither is weakened;
both are re-stated to assert the requirement instead of the implementation.

| File | What changes | What does **not** change |
|---|---|---|
| `StudyForgeTests/StudyPlanAvailabilityTests.swift` | `noBlockedDaysKeepsLegacySchedule`: the expected **minute** is now per-day instead of per-subject, and the test gains the invariant `report.overlappingPairs.isEmpty`. Its name changes to say so. | `sessions.count == 16`, the **day** each occurrence falls on, the span arithmetic |
| `StudyForgeTests/StudyPlanReplanHistoryTests.swift` | `clampedExamWeekSessionsAreNeverDoubleBooked`: the fixture's exam moves from **+2 days to +1**. | every assertion, the count invariant, the preserved-session checks |

Measured facts behind the fixture change: with the old `?? now` failure mode removed, an exam two days
out spreads 13 sessions over the exam-eve day at 17:00–23:00 — legal, but with **no** wrapped times, so
the fixture's `clampedIndices` came out empty and the test asserted nothing. One day out puts 23
sessions on that day (00:00–04:00), restoring the premise. Verified: 40 sessions, 9 before 17:00,
0 overlapping pairs.

## 2. The exact patch

Apply from the repository root. Both hunks are independent; either can be applied alone.

```diff
diff --git a/ios/StudyForge/StudyForgeTests/StudyPlanAvailabilityTests.swift b/ios/StudyForge/StudyForgeTests/StudyPlanAvailabilityTests.swift
index 64dffe5c..6041d031 100644
--- a/ios/StudyForge/StudyForgeTests/StudyPlanAvailabilityTests.swift
+++ b/ios/StudyForge/StudyForgeTests/StudyPlanAvailabilityTests.swift
@@ -82,7 +82,7 @@ struct StudyPlanAvailabilityTests {
 
     // MARK: The untouched path stays untouched
 
-    @Test("With no blocked days the schedule is exactly the round-robin it always was")
+    @Test("With no blocked days the schedule keeps the legacy day rhythm and never overlaps")
     func noBlockedDaysKeepsLegacySchedule() {
         // The planner derives its own span from the same raw 7·86400 window; mirroring that
         // arithmetic here keeps the expectation calendar-correct even across a DST change.
@@ -90,20 +90,43 @@ struct StudyPlanAvailabilityTests {
             1,
             calendar.dateComponents([.day], from: now, to: now.addingTimeInterval(7 * 86_400)).day ?? 7
         )
+        let subjectCount = 2
         let sessions = StudyPlanner.schedule(input(), now: now)
 
         #expect(sessions.count == 16, "8 h ÷ 30 min, both subjects, nothing skipped")
         for (index, session) in sessions.enumerated() {
-            let occurrence = index / 2                       // two subjects, cycled
-            let expectedDay = day(occurrence % span)         // round-robin over the horizon
+            let occurrence = index / subjectCount          // two subjects, cycled
+            let expectedDay = day(occurrence % span)       // round-robin over the horizon — UNCHANGED
+
+            // THE CORRECTION (2 Dec 2026). This expectation used to be
+            //     minute: (occurrence / span) * 30
+            // which is a slot counted PER SUBJECT — so index 0 and index 1 (Maths and Physics,
+            // same occurrence) were both expected at 17:00 on the same day. The test therefore
+            // asserted a double-booking as the correct answer, and passed for a year.
+            //
+            // The slot is now counted PER DAY across every subject: each lap over the days adds
+            // `subjectCount` slots to the day it lands on, and the subject's position within that
+            // lap picks the offset. Measured output for this fixture:
+            //     day 0 → Maths 17:00, Physics 17:30, Maths 18:00, Physics 18:30
+            //     day 1 → Maths 17:00, Physics 17:30   … and so on
+            // The DAY each occurrence falls on is byte-identical to before; only the minute moved.
+            let lap = occurrence / span
+            let slot = lap * subjectCount + index % subjectCount
             let expected = calendar.date(
-                bySettingHour: 17,
-                minute: (occurrence / span) * 30,            // 17:00, second lap at 17:30
-                second: 0,
-                of: expectedDay
+                byAdding: .minute,
+                value: 17 * 60 + slot * 30,
+                to: expectedDay
             )
-            #expect(session.scheduledAt == expected, "session \(index) must match the old maths")
+            #expect(session.scheduledAt == expected, "session \(index) must keep the legacy day and slot")
         }
+
+        // The invariant the old expectation could not state: no two sessions share a minute.
+        let report = SessionCollisions.report(sessions, calendar: calendar)
+        #expect(report.isComplete, "every session is expressible, so the answer is final")
+        #expect(
+            report.overlappingPairs.isEmpty,
+            "two subjects must never be scheduled into the same interval: \(report.overlappingPairs)"
+        )
     }
 
     // MARK: The restriction itself
diff --git a/ios/StudyForge/StudyForgeTests/StudyPlanReplanHistoryTests.swift b/ios/StudyForge/StudyForgeTests/StudyPlanReplanHistoryTests.swift
index 7d86fdcf..35f4cd1b 100644
--- a/ios/StudyForge/StudyForgeTests/StudyPlanReplanHistoryTests.swift
+++ b/ios/StudyForge/StudyForgeTests/StudyPlanReplanHistoryTests.swift
@@ -233,13 +233,23 @@ extension StudyPlanReplanHistoryTests {
         }
     }
 
-    /// #6 EXAM-CLAMP REGRESSION (reuses the F05b shape): a hard exam in 2 days + a deep pool
-    /// produces sessions that the midnight clamp moved off the plain 17:00 grid (times before
-    /// 17:00 on the exam day). Preserve them as history; the re-plan must neither double-book
-    /// them nor change the count. Exercises the two-pass path when collisions exceed the target.
+    /// #6 EXAM-CLAMP REGRESSION (reuses the F05b shape): a hard exam ONE day out + a deep pool
+    /// produces sessions whose time-of-day wrapped past midnight and was pinned back inside the
+    /// exam-eve day (times before 17:00). Preserve them as history; the re-plan must neither
+    /// double-book them nor change the count. Exercises the two-pass path when collisions exceed
+    /// the target.
+    ///
+    /// FIXTURE CHANGED 2 Dec 2026 — the exam moved from +2 days to +1, and NOTHING ELSE did.
+    /// The old +2 fixture produced its "clamped" sessions only because the planner's
+    /// `date(bySettingHour:minute:)` call failed on a minute above 59 and fell back to `?? now`,
+    /// piling sessions onto one instant. With that failure mode removed the same fixture spreads
+    /// 13 sessions over the exam-eve day at 17:00–23:00 — legal, but with no wrapped times, so
+    /// `clampedIndices` came out empty and the test would have asserted nothing. One day out puts
+    /// 23 sessions on that day, which wraps again (00:00–04:00), and the test's premise holds.
+    /// Measured: 40 sessions, 9 before 17:00, 0 overlaps.
     @Test("Clamped exam-week sessions are never double-booked")
     func clampedExamWeekSessionsAreNeverDoubleBooked() async throws {
-        let examDate = Calendar.current.date(byAdding: .day, value: 2, to: t0)!
+        let examDate = Calendar.current.date(byAdding: .day, value: 1, to: t0)!
         let input = makeInput(
             weeklyHours: 20,                            // 20 h × 30 min → N = 80 (deep slots)
             intensity: .light,
```

## 3. How to apply — option A (recommended): the lane owner applies it

```bash
git switch -c fix/F06-overlap-regression-tests
# paste the patch above, or:
git apply --3way f06-tests.patch
bash tools/check-lane.sh M5          # M5 owns StudyForgeTests/
swiftc -parse ios/StudyForge/StudyForgeTests/StudyPlanAvailabilityTests.swift
swiftc -parse ios/StudyForge/StudyForgeTests/StudyPlanReplanHistoryTests.swift
```

Commit messages (one file per commit, `docs/12` §4):

```
test(F06): expect no overlap instead of the old double-booking
test(F06): rebuild the clamp fixture on the fixed planner
```

## 4. How to apply — option B: the lane configuration is corrected

Add the two paths to **M3's `TOUCH` block** in `tools/check-lane.sh`:

```bash
        "ios/StudyForge/StudyForgeTests/StudyPlanAvailabilityTests.swift"
        "ios/StudyForge/StudyForgeTests/StudyPlanReplanHistoryTests.swift"
```

This is a **permission change**, so it is proposed, never applied by the developer who benefits from
it. Justification for the owner: both files are F06 tests, M3 is the F06 developer and the author of
both, and the same gap was repaired for F11's test files in the 1 Dec revision of this script.

## 5. Current status of the lane permissions — checked, not assumed

| Question | Answer | Evidence |
|---|---|---|
| Is PR #173 merged? | **No** | `git merge-base --is-ancestor chore/lane-1dec-allocation origin/develop` → not an ancestor |
| What is PR #173? | head `aa8beddd`, i.e. `chore/lane-1dec-allocation` | `git ls-remote origin refs/pull/173/head` → `aa8beddd…` |
| Does PR #173 grant these two files to M3? | **No** | `git grep -c 'StudyPlanAvailabilityTests\|StudyPlanReplanHistoryTests' chore/lane-1dec-allocation -- tools/check-lane.sh` → **0 matches** |
| Has any commit on any ref granted them? | **No** | `git log --all -S'StudyPlanAvailabilityTests' -- tools/check-lane.sh` → empty |

**Consequence:** merging #173 alone will **not** unblock these two corrections. Either option above is
still required, and the answer is not "wait for #173".

## 6. Verification after the corrections land

```bash
bash tools/check-lane.sh M3          # must be exit 0 once the permission or the M5 commit exists
bash tools/tests/f06/run.sh          # the planner-level evidence, unaffected by these files
python tools/check-strings.py        # 920 × 2
```

The two corrected tests are **Xcode-only** (they import `Testing` and `@testable import StudyForge`),
so neither this machine nor the harness can execute them. They are parse-checked here and belong to
the macOS runner — stated plainly rather than implied.

