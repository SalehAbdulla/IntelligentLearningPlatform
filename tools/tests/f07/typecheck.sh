#!/usr/bin/env bash
# typecheck.sh — type-check F07's core without running it.
#
# Faster than run.sh when the question is only "does this compile": it uses `swiftc -typecheck`, so
# nothing is linked and no executable is produced. Same sources, same stubs.
#
# MODES (5 Dec 2026). This harness runs against two different trees:
#
#   STANDALONE  feat/F07-progress-completion on its own.
#   INTEGRATED  the F06+F07 integration, where `StudyPlan.swift` and `StudyPlanner.swift` additionally
#               resolve `SessionDurationRule`, `SessionDurationChoice`, `AvailabilityMinutes`,
#               `StudyInterval` and `BlockPlacement` from the F06 availability / granular-session branches.
#
# It decides which tree it is in by asking the filesystem, not by a flag. A PARTIAL set is refused
# (exit 3) rather than type-checked, because compiling a dependency set that matches neither tree would
# be a weaker check than this script claims. Nothing present is ever skipped.
#
set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
PROGRESS="$REPO_ROOT/ios/StudyForge/StudyForge/Core/Progress"
PLANNING="$REPO_ROOT/ios/StudyForge/StudyForge/Core/Planning"
HERE="$REPO_ROOT/tools/tests/f07"

FAILED=0

# Always required — both trees.
SOURCES=(
  "$PROGRESS/ProgressSnapshot.swift"
  # The v3 review-event contract, restored by the combine: `ProgressInput.reviewEvents` and
  # `ProgressCalculator.reviewPerformance` are typed by it, so the harness cannot compile without it.
  "$PROGRESS/ReviewEvent.swift"
  # F07 — the read seam for F06's approved archive contract.
  "$PROGRESS/ArchivedLearningHistory.swift"
  # F07 — the source-health decision `ProgressCalculator.dataQuality(for:)` returns.
  "$PROGRESS/ProgressDataQuality.swift"
  "$PROGRESS/ProgressCalculator.swift"
  "$PROGRESS/Achievement.swift"
  "$PROGRESS/AchievementEvaluator.swift"
  "$PROGRESS/ProgressExport.swift"
  "$PROGRESS/ProgressExportBuilder.swift"
  "$PROGRESS/WeaknessQuizRequest.swift"
  "$PROGRESS/ProgressMakeQuizRoute.swift"
  "$PROGRESS/AddToPlanIntent.swift"
  "$PROGRESS/ProgressWeakSpotActions.swift"
  "$PLANNING/StudyPlan.swift"
  "$PLANNING/StudyPlanner.swift"
)

for f in "${SOURCES[@]}"; do
  [[ -f "$f" ]] || { printf 'missing required source: %s\n' "$f" >&2; FAILED=1; }
done
[[ $FAILED -eq 0 ]] || exit 2

# Contributed by the F06 availability / granular-session branches. Present in the integrated tree,
# absent on a standalone F07 checkout.
INTEGRATION_DEPS=(
  "$PLANNING/SessionDuration.swift"
  "$PLANNING/AvailabilityMinutes.swift"
  "$PLANNING/StudyInterval.swift"
  "$PLANNING/BlockPlacement.swift"
)

PRESENT=()
ABSENT=()
for f in "${INTEGRATION_DEPS[@]}"; do
  if [[ -f "$f" ]]; then PRESENT+=("$f"); else ABSENT+=("$(basename "$f")"); fi
done

if [[ ${#PRESENT[@]} -eq ${#INTEGRATION_DEPS[@]} ]]; then
  MODE="INTEGRATED (F06/F07)"
elif [[ ${#PRESENT[@]} -eq 0 ]]; then
  MODE="STANDALONE (F07 only)"
else
  printf 'INCONSISTENT DEPENDENCY SET — a tree must carry all four F06 Planning files or none.\n' >&2
  printf '  found : %s\n' "$(for f in "${PRESENT[@]}"; do basename "$f"; done | paste -sd' ' -)" >&2
  printf '  absent: %s\n' "${ABSENT[*]}" >&2
  printf 'Refusing to type-check a partial dependency set.\n' >&2
  exit 3
fi

SOURCES+=("${PRESENT[@]}" "$HERE/ModelStubs.swift")

printf 'MODE: %s — compiling %d files\n' "$MODE" "${#SOURCES[@]}"
for f in "${SOURCES[@]}"; do printf '  %s\n' "${f#"$REPO_ROOT"/}"; done

if swiftc -typecheck "${SOURCES[@]}"
then
  printf 'TYPECHECK RESULT: PASS — %s — %d files compiled\n' "$MODE" "${#SOURCES[@]}"
else
  printf 'TYPECHECK RESULT: FAIL — %s\n' "$MODE" >&2
  exit 1
fi
