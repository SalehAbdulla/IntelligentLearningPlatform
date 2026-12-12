#!/usr/bin/env bash
# run.sh — compile and run F07's progress checks with the Swift toolchain.
#
# WHAT THIS DOES
#   Compiles the REAL Core/Progress sources (never copies of the logic) together with
#   `F07Checks.swift` into a throwaway directory, runs the executable and reports PASS/FAIL.
#
# WHY IT EXISTS
#   ProgressSnapshot / ProgressCalculator / Achievement* / ProgressExport* are Foundation-only, so
#   they build and run on Windows. That is the only way this developer can execute the maths before a
#   PR. It does NOT replace the macOS suites in StudyForgeTests/, which cover the view models.
#
# WHAT IS STUBBED
#   `ModelStubs.swift` stands in for Material / Deck / Quiz with the member shapes the calculator
#   reads. StudyPlan and StudyPlanner are the REAL files.
#
set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
PROGRESS="$REPO_ROOT/ios/StudyForge/StudyForge/Core/Progress"
PLANNING="$REPO_ROOT/ios/StudyForge/StudyForge/Core/Planning"
HERE="$REPO_ROOT/tools/tests/f07"
BUILD="$HERE/.build"

SOURCES=(
  "$PROGRESS/ProgressSnapshot.swift"
  # The v3 review-event contract, restored by the combine: `ProgressInput.reviewEvents` and
  # `ProgressCalculator.reviewPerformance` are typed by it, so the harness cannot compile without it.
  "$PROGRESS/ReviewEvent.swift"
  # F07 — the read seam for F06's approved archive contract (record + reader protocol only).
  "$PROGRESS/ArchivedLearningHistory.swift"
  # F07 — which figures may be shown, given which sources failed. Listed because
  # `ProgressCalculator.dataQuality(for:)` returns it, so the harness cannot compile without it.
  "$PROGRESS/ProgressDataQuality.swift"
  "$PROGRESS/ProgressCalculator.swift"
  "$PROGRESS/Achievement.swift"
  "$PROGRESS/AchievementEvaluator.swift"
  "$PROGRESS/AchievementStore.swift"
  "$PROGRESS/WeaknessQuizRequest.swift"
  "$PROGRESS/ProgressExport.swift"
  "$PROGRESS/ProgressExportBuilder.swift"
  # G11 — the make-quiz route, the add-to-plan intent and the forwarding seam.
  "$PROGRESS/ProgressMakeQuizRoute.swift"
  "$PROGRESS/AddToPlanIntent.swift"
  "$PROGRESS/ProgressWeakSpotActions.swift"
  "$PLANNING/StudyPlan.swift"
  "$PLANNING/StudyPlanner.swift"
)

# Contributed by the F06 availability / granular-session branches. Mirrors `typecheck.sh`, because once
# those branches are integrated `StudyPlan.swift` resolves `SessionDurationRule`,
# `SessionDurationChoice`, `AvailabilityMinutes`, `StudyInterval` and `BlockPlacement` — so copying the
# REAL planner without them does not compile. Skipped on a standalone F07 checkout, where they are
# absent; a PARTIAL set is refused rather than silently compiled.
INTEGRATION_DEPS=(
  "$PLANNING/SessionDuration.swift"
  "$PLANNING/AvailabilityMinutes.swift"
  "$PLANNING/StudyInterval.swift"
  "$PLANNING/BlockPlacement.swift"
)
INTEGRATION_PRESENT=()
INTEGRATION_ABSENT=()
for f in "${INTEGRATION_DEPS[@]}"; do
  if [[ -f "$f" ]]; then INTEGRATION_PRESENT+=("$f"); else INTEGRATION_ABSENT+=("$(basename "$f")"); fi
done

if [[ ${#INTEGRATION_PRESENT[@]} -eq ${#INTEGRATION_DEPS[@]} ]]; then
  SOURCES+=("${INTEGRATION_PRESENT[@]}")
elif [[ ${#INTEGRATION_PRESENT[@]} -ne 0 ]]; then
  printf 'INCONSISTENT DEPENDENCY SET — a tree must carry all four F06 Planning files or none.\n' >&2
  printf '  absent: %s\n' "${INTEGRATION_ABSENT[*]}" >&2
  exit 3
fi

for f in "${SOURCES[@]}" "$HERE/ModelStubs.swift" "$HERE/F07Checks.swift"; do
  [[ -f "$f" ]] || { printf 'missing source: %s\n' "$f" >&2; exit 2; }
done

rm -rf "$BUILD" && mkdir -p "$BUILD"

for f in "${SOURCES[@]}"; do cp "$f" "$BUILD/"; done
cp "$HERE/ModelStubs.swift" "$BUILD/ModelStubs.swift"

# `import Observation` is injected into the COPIED presenter only. Windows' Foundation does not re-export
# Observation while Apple's does, which is why the repository file does not import it — the same device
# `tools/tests/f06/typecheck.sh` uses for the wizard view model. The repository file is never modified.
PRESENTER="$PROGRESS/ProgressMakeQuizPresenter.swift"
[[ -f "$PRESENTER" ]] || { printf 'missing source: %s\n' "$PRESENTER" >&2; exit 2; }
{
  printf 'import Observation // injected into this COPY only: Windows Foundation does not re-export it\n'
  cat "$PRESENTER"
} > "$BUILD/ProgressMakeQuizPresenter.swift"
grep -q '^import Observation' "$BUILD/ProgressMakeQuizPresenter.swift" \
  || { printf 'copy step did not add the injected import\n' >&2; exit 2; }

# Swift allows top-level statements only in a file called `main.swift`, so the harness is copied
# under that name rather than compiled as-is.
cp "$HERE/F07Checks.swift" "$BUILD/main.swift"

if ! swiftc -o "$BUILD/f07checks" "$BUILD"/*.swift; then
  printf 'COMPILE FAILED\n' >&2; exit 2
fi

"$BUILD/f07checks"
STATUS=$?

rm -rf "$BUILD"
exit $STATUS
