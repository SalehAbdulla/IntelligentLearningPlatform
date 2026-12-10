#!/usr/bin/env bash
# run.sh — compile and run the F06 scheduling checks with the Swift toolchain.
#
# WHAT THIS DOES
#   Compiles the REAL Core/Planning sources (never copies of the logic) together with
#   `F06Checks.swift` into a throwaway directory, runs the resulting executable, and reports
#   PASS/FAIL. Exit 0 = every assertion held.
#
# WHY IT EXISTS
#   F06's models and planner are Foundation-only, so they build and run on Windows with Swift
#   installed — which is the only way this developer can execute the scheduling maths before a PR.
#   The macOS CI runner still owns the SwiftUI suites in `StudyForgeTests/`; this does not replace
#   them and does not claim to.
#
# USAGE
#   bash tools/tests/f06/run.sh
#
set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
PLANNING="$REPO_ROOT/ios/StudyForge/StudyForge/Core/Planning"
HARNESS="$REPO_ROOT/tools/tests/f06/F06Checks.swift"
BUILD="$REPO_ROOT/tools/tests/f06/.build"

# The files the harness needs. If one is renamed, this list is the first thing to update —
# and the script fails loudly rather than silently testing less.
SOURCES=(
  StudyPlan.swift
  StudyPlanner.swift
  StudyInterval.swift
  AvailabilityMinutes.swift
  BlockPlacement.swift
  SessionCollisions.swift
  TimeBlockSelection.swift
  AvailabilityCapacity.swift
  StudyPlanDiff.swift
  ManualSessionDraft.swift
  ManualSessionForm.swift
  SessionDuration.swift
  StudyWeekProjection.swift
  ReplanProposal.swift
  ReplanRequest.swift
  AddStudyTime.swift
  SessionReschedule.swift
  AddStudyTimePreselection.swift
  StudyPlanStore.swift
  InMemoryStudyPlanStore.swift
)

# The harness needs the app's error type only for `StudyPlanError`; a two-member stub keeps the real
# store protocol and the real in-memory store in the build.
STUB="$REPO_ROOT/tools/tests/f06/AppErrorStub.swift"

if ! command -v swiftc >/dev/null 2>&1; then
  echo "swiftc not found. Install the Swift toolchain, or run the iOS suites on a Mac." >&2
  exit 2
fi

rm -rf "$BUILD"
mkdir -p "$BUILD"

for file in "${SOURCES[@]}"; do
  if [ ! -f "$PLANNING/$file" ]; then
    echo "missing source: $PLANNING/$file" >&2
    exit 2
  fi
  cp "$PLANNING/$file" "$BUILD/"
done

# Swift only allows top-level statements in a file called `main.swift`, so the harness is copied
# under that name rather than compiled as-is.
cp "$STUB" "$BUILD/AppErrorStub.swift"
cp "$HARNESS" "$BUILD/main.swift"

if ! swiftc -O -o "$BUILD/f06checks" "$BUILD"/*.swift; then
  echo "compile failed" >&2
  exit 2
fi

"$BUILD/f06checks"
STATUS=$?

rm -rf "$BUILD"
exit $STATUS
