#!/usr/bin/env bash
# run.sh — compile F06's planning core with the checks and EXECUTE them on Windows.
#
# The production files are compiled as they stand; only `F06Checks.swift` is test code. Nothing is
# stubbed, so every assertion below runs against the real scheduler, the real block geometry and the
# real capacity maths. Exits non-zero on a compile failure or any failed assertion.
#
# Usage:  bash tools/tests/f06/run.sh
set -uo pipefail

ROOT="$(git rev-parse --show-toplevel)"
PLAN="$ROOT/ios/StudyForge/StudyForge/Core/Planning"
HERE="$ROOT/tools/tests/f06"
BUILD="$HERE/.build"

SOURCES=(
  "$PLAN/StudyPlan.swift"
  "$PLAN/StudyInterval.swift"
  "$PLAN/AvailabilityMinutes.swift"
  "$PLAN/SessionDuration.swift"
  "$PLAN/BlockPlacement.swift"
  "$PLAN/AvailabilityCapacity.swift"
  "$PLAN/StudyPlanner.swift"
  # FULL tier — add study time and re-planning. Pure Foundation; the same four files typecheck.sh's
  # FULL tier compiles, so the assertions below run against production code, not a copy of it.
  "$PLAN/StudyPlanDiff.swift"
  "$PLAN/ReplanRequest.swift"
  "$PLAN/ReplanProposal.swift"
  "$PLAN/AddStudyTime.swift"
)

for f in "${SOURCES[@]}" "$HERE/F06Checks.swift"; do
  [[ -f "$f" ]] || { printf 'missing source: %s\n' "$f" >&2; exit 2; }
done

rm -rf "$BUILD" && mkdir -p "$BUILD"
for f in "${SOURCES[@]}"; do cp "$f" "$BUILD/"; done

# Top-level statements are only legal in a file named `main.swift`, so the checks are copied under
# that name rather than compiled as they sit.
cp "$HERE/F06Checks.swift" "$BUILD/main.swift"

if ! swiftc -o "$BUILD/f06checks" "$BUILD"/*.swift; then
  printf 'COMPILE FAILED\n' >&2; exit 2
fi

"$BUILD/f06checks"
STATUS=$?

rm -rf "$BUILD"
exit $STATUS
