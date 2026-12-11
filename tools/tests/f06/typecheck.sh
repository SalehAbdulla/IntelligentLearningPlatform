#!/usr/bin/env bash
# typecheck.sh — type-check F06's PLANNING core on Windows.
#
# WHY THIS EXISTS
# ---------------
# F06's 20 Swift Testing suites need Xcode and a simulator, so on Windows they are unrun code. The
# planning core they exercise is pure Foundation: no Firebase, no SwiftUI, no Observation. This script
# compiles the ORIGINAL production files — nothing is copied, stubbed or re-implemented for the maths —
# so a Windows machine can at least prove the core still type-checks after every edit.
#
# It compiles in two tiers, and reports which tier it reached:
#   CORE  StudyPlan, StudyPlanner, StudyInterval, AvailabilityMinutes, SessionDuration,
#         BlockPlacement, AvailabilityCapacity        (no platform dependency)
#   FULL  CORE + AddStudyTime, ReplanProposal           (only if they stay free of UI/l10n types)
#
# Usage:  bash tools/tests/f06/typecheck.sh [core|full]
set -uo pipefail

ROOT="$(git rev-parse --show-toplevel)"
PLAN="$ROOT/ios/StudyForge/StudyForge/Core/Planning"

CORE=(
  "$PLAN/StudyPlan.swift"
  "$PLAN/StudyInterval.swift"
  "$PLAN/AvailabilityMinutes.swift"
  "$PLAN/SessionDuration.swift"
  "$PLAN/BlockPlacement.swift"
  "$PLAN/AvailabilityCapacity.swift"
  "$PLAN/StudyPlanner.swift"
)
EXTENDED=("$PLAN/StudyPlanDiff.swift" "$PLAN/AddStudyTime.swift" "$PLAN/ReplanProposal.swift" "$PLAN/ReplanRequest.swift")

FAILED=0
for f in "${CORE[@]}"; do [[ -f "$f" ]] || { printf 'missing required source: %s\n' "$f" >&2; FAILED=1; }; done
[[ $FAILED -eq 0 ]] || exit 2

TIER="${1:-core}"
SOURCES=("${CORE[@]}")
if [[ "$TIER" == "full" ]]; then
  for f in "${EXTENDED[@]}"; do [[ -f "$f" ]] && SOURCES+=("$f"); done
fi

printf 'MODE: %s — compiling %d production files\n' "${TIER^^}" "${#SOURCES[@]}"
for f in "${SOURCES[@]}"; do printf '  %s\n' "${f#"$ROOT"/}"; done

if swiftc -typecheck "${SOURCES[@]}"; then
  printf 'F06 TYPECHECK RESULT: PASS — %s — %d files compiled\n' "${TIER^^}" "${#SOURCES[@]}"
else
  printf 'F06 TYPECHECK RESULT: FAIL — %s\n' "${TIER^^}" >&2
  exit 1
fi
