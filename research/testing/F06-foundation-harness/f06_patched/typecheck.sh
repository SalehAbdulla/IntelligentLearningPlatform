#!/usr/bin/env bash
# typecheck.sh — type-check the F06 scheduling core AND the wizard view model with Swift, on Windows.
#
# WHY THIS IS NOT `-parse`
#   `swiftc -parse` only checks grammar: it would accept `L10n.planNoSuchKey`, a misspelled
#   `StudyPlanInput(timeBlock:)` argument label, or a call to a method that does not exist. A
#   **type-check** resolves every name, every argument label and every overload against the real
#   declarations, which is the class of mistake this feature is most exposed to.
#
# WHAT IS REAL AND WHAT IS STUBBED
#   Real: the ten Core/Planning sources, the real `L10n` catalogue enum, and the real
#   `StudyPlanWizardViewModel`.
#   Stubbed: `AppError` only — the real one pulls in the AI, auth and profile error types, none of
#   which are in this feature's dependency set. The stub keeps the two members this feature uses.
#
#   `import Observation` is injected into the view-model COPY because Windows' Foundation does not
#   re-export `Observation`, while Apple's does. The repository file is never modified — the script
#   copies first and fails loudly if the copy step did not happen.
#
# WHAT IT CANNOT CHECK
#   SwiftUI views. There is no SwiftUI module on Windows, so `Features/StudyPlan/*View.swift` can
#   only be parsed. That is stated in the report and is not hidden here.
#
# USAGE
#   bash tools/tests/f06/typecheck.sh
#
set -uo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
PLANNING="$REPO_ROOT/ios/StudyForge/StudyForge/Core/Planning"
FEATURE="$REPO_ROOT/ios/StudyForge/StudyForge/Features/StudyPlan"
LOCALISATION="$REPO_ROOT/ios/StudyForge/StudyForge/Core/Localisation"
BUILD="$REPO_ROOT/tools/tests/f06/.typecheck"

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

if ! command -v swiftc >/dev/null 2>&1; then
  echo "swiftc not found. Install the Swift toolchain, or rely on the macOS CI runner." >&2
  exit 2
fi

rm -rf "$BUILD"
mkdir -p "$BUILD"

for file in "${SOURCES[@]}"; do
  [ -f "$PLANNING/$file" ] || { echo "missing source: $PLANNING/$file" >&2; exit 2; }
  cp "$PLANNING/$file" "$BUILD/"
done

cp "$LOCALISATION/L10n.swift" "$BUILD/"

# The one stub. If the real AppError ever gains a member this feature needs, this check will start
# failing at the call site, which is the correct place to notice it.
cat > "$BUILD/AppErrorStub.swift" <<'SWIFT'
import Foundation

/// Stand-in for the app's `AppError`, which depends on the AI, auth and profile error types.
/// Only the two members this feature uses are provided.
enum AppError: Error, Equatable {
    case server(reference: String)

    static func from(_ error: any Error) -> AppError {
        if let appError = error as? AppError { return appError }
        return .server(reference: "stub")
    }
}
SWIFT

# Copy the view model, then prepend the import Windows needs. The repository file is untouched.
{
  echo "import Observation // injected into this COPY only: Windows Foundation does not re-export it"
  cat "$FEATURE/StudyPlanWizardViewModel.swift"
} > "$BUILD/StudyPlanWizardViewModel.swift"

if ! cmp -s "$FEATURE/StudyPlanWizardViewModel.swift" "$BUILD/StudyPlanWizardViewModel.swift"; then
  :
else
  echo "copy step did not add the injected import" >&2
  exit 2
fi

if swiftc -typecheck "$BUILD"/*.swift; then
  echo "TYPECHECK RESULT: PASS — Core/Planning (${#SOURCES[@]} files) + L10n + StudyPlanWizardViewModel"
  STATUS=0
else
  echo "TYPECHECK RESULT: FAIL" >&2
  STATUS=1
fi

rm -rf "$BUILD"
exit $STATUS
