#!/usr/bin/env bash
# test-ios.sh — run the suite on a DEDICATED simulator, so a demo device keeps a SIGNED install.
#
# WHY THIS EXISTS
#   `xcodebuild test` installs the app under test with `CODE_SIGNING_ALLOWED=NO`. On a simulator
#   that also serves demos, that replaces the signed install with an unsigned one — and an
#   unsigned bundle has no keychain entitlement, so FirebaseAuth cannot read or save a session
#   and EVERY sign-in fails. The switcher only says "Something went wrong" and the log carries
#   `SecItemCopyMatching (-34018)`.
#
#   That bit the team on 29 Nov 2026, `tools/run-ios.sh` documented it, and it bit again on
#   15 Dec 2026 — both times minutes after a green test run, because the rule was "remember to
#   re-run run-ios.sh" and remembering is not a mechanism. This script removes the class of
#   mistake instead: tests never touch the device a person is holding.
#
# USAGE
#   bash tools/test-ios.sh                                    # the whole suite
#   bash tools/test-ios.sh -only-testing:StudyForgeTests/RoleShellTests
#
# ENVIRONMENT
#   SIM_NAME      device name to test on   (default "StudyForge Tests")
#   SIM_RUNTIME   runtime for a new device (default iOS 27.0)
#
# After this, `bash tools/run-ios.sh` is only needed when the APP CODE changed — not because a
# test run broke the install.

set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

PROJECT="ios/StudyForge/StudyForge.xcodeproj"
SCHEME="StudyForge"
DEVICE_NAME="${SIM_NAME:-StudyForge Tests}"
DEVICE_TYPE="com.apple.CoreSimulator.SimDeviceType.iPhone-17"
RUNTIME="${SIM_RUNTIME:-com.apple.CoreSimulator.SimRuntime.iOS-27-0}"

step() { printf '\033[36m==> %s\033[0m\n' "$1"; }
die()  { printf '\033[31m✗ %s\033[0m\n' "$1" >&2; exit 1; }

[[ -f "$PROJECT/project.pbxproj" ]] || die "cannot find $PROJECT (run from the repo root)"

# `|| true` is load-bearing: with `set -euo pipefail` a `grep` that finds no such device fails
# the whole pipeline, and the assignment would abort the script BEFORE the "create it" branch —
# silently, with an empty log. Found by running it, not by reading it.
UDID=$(xcrun simctl list devices available \
  | grep -F "$DEVICE_NAME (" \
  | head -1 \
  | sed -E 's/.*\(([0-9A-Fa-f-]{36})\).*/\1/' || true)

if [[ -z "${UDID:-}" ]]; then
  step "Creating '$DEVICE_NAME'"
  UDID=$(xcrun simctl create "$DEVICE_NAME" "$DEVICE_TYPE" "$RUNTIME")
  xcrun simctl boot "$UDID" >/dev/null 2>&1 || true
fi

step "Testing on $DEVICE_NAME ($UDID)"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" \
  -destination "id=$UDID" CODE_SIGNING_ALLOWED=NO test "$@"
