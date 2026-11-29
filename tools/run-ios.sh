#!/usr/bin/env bash
# run-ios.sh - build StudyForge, install it on a simulator and launch it.
#
# Xcode 27 replaced Simulator.app with Device Hub, so "open -a Simulator" no
# longer works. This script drives the whole cycle from the command line, which
# is what makes the app runnable from the VS Code terminal and from CI.
#
# Usage:
#   bash tools/run-ios.sh                  # build + install + launch (iPhone 17)
#   bash tools/run-ios.sh "iPhone Air"     # pick the simulator by name
#
# ⚠️ RUN THIS AFTER ANY `xcodebuild test`
#   A test run installs the app under test with `CODE_SIGNING_ALLOWED=NO`, which replaces a signed
#   install with an UNSIGNED one. An unsigned bundle has no keychain entitlement, so FirebaseAuth
#   cannot read or save a session and every sign-in fails - the switcher shows the generic
#   "Something went wrong", and the log carries `SecItemCopyMatching (-34018)`.
#   Observed on 29 Nov 2026: a green test run broke manual testing minutes later.
#   Rule: tests on one simulator, demo on another, or re-run this script before tapping anything.
#
# Environment:
#   SIM_RUNTIME  runtime used only when the device has to be created
#                (default com.apple.CoreSimulator.SimRuntime.iOS-27-0)

set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

SIM_NAME="${1:-iPhone 17}"
SIM_DEVICE_TYPE="com.apple.CoreSimulator.SimDeviceType.${SIM_NAME// /-}"
SIM_RUNTIME="${SIM_RUNTIME:-com.apple.CoreSimulator.SimRuntime.iOS-27-0}"

PROJECT="ios/StudyForge/StudyForge.xcodeproj"
SCHEME="StudyForge"
BUNDLE_ID="com.studyforge.app"
DEVICE_HUB="/Applications/Xcode.app/Contents/Applications/DeviceHub.app"

die()  { printf '\033[31m✗ %s\033[0m\n' "$1" >&2; exit 1; }
ok()   { printf '\033[32m✓ %s\033[0m\n' "$1"; }
step() { printf '\033[36m==> %s\033[0m\n' "$1"; }

[[ -d "$PROJECT" ]] || die "cannot find $PROJECT (run from the repo root)"

# ── 1. resolve the simulator, creating it on first run ────────────────────
step "Resolving simulator '$SIM_NAME'"
UDID="$(xcrun simctl list devices available \
        | sed -n "s/^ *$SIM_NAME (\([0-9A-F-]\{36\}\)) (.*/\1/p" \
        | head -1)"

if [[ -z "$UDID" ]]; then
  step "No device named '$SIM_NAME' yet, creating it"
  UDID="$(xcrun simctl create "$SIM_NAME" "$SIM_DEVICE_TYPE" "$SIM_RUNTIME")"
fi
ok "simulator $SIM_NAME ($UDID)"

# ── 2. boot it and bring up the device UI ─────────────────────────────────
step "Booting"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null

# Xcode 27: Device Hub is the device UI. Not fatal if it cannot open (headless
# or CI), because simctl can install, launch and screenshot without it.
open -a "$DEVICE_HUB" 2>/dev/null || true

# ── 3. build ──────────────────────────────────────────────────────────────
step "Building $SCHEME"
# Ad-hoc signed on purpose - do NOT add `CODE_SIGNING_ALLOWED=NO`.
# That flag produced a bundle with no entitlements, so the Keychain was
# unavailable and FirebaseAuth failed at sign-in with
# `SecItemCopyMatching (-34018) A required entitlement is not present`
# (the log line is `ERROR_KEYCHAIN_ERROR`, and the app shows the generic
# "couldn't find an account"). The Simulator signs ad-hoc with no developer
# identity required, and that is enough for the keychain, so signing stays ON.
xcodebuild -project "$PROJECT" \
           -scheme "$SCHEME" \
           -configuration Debug \
           -destination "id=$UDID" \
           build

# ── 4. install and launch ─────────────────────────────────────────────────
step "Resolving the built product"
APP_PATH="$(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Debug \
            -destination "id=$UDID" -showBuildSettings 2>/dev/null \
            | awk '/ BUILT_PRODUCTS_DIR = /{d=$3} / FULL_PRODUCT_NAME = /{n=$3} END{print d"/"n}')"
[[ -d "$APP_PATH" ]] || die "no .app found at '$APP_PATH'"

step "Installing $(basename "$APP_PATH")"
xcrun simctl install "$UDID" "$APP_PATH"

# ── 3a. prove the install can use the keychain ────────────────────────────
# Sign-in needs the keychain. A bundle with no signature has no keychain entitlement, and the
# failure surfaces as the app's generic "Something went wrong" plus `SecItemCopyMatching (-34018)`
# in the log - which reads like a credentials problem and is not one. Cheap to check, expensive
# to diagnose from a screenshot.
if codesign -dv "$APP_PATH" >/dev/null 2>&1; then
  ok "bundle is signed (keychain available to FirebaseAuth)"
else
  printf '\033[31m⚠ the bundle is NOT signed: sign-in will fail with keychain error -34018.\033[0m\n'
  printf '  This happens when a `xcodebuild test` run installed an unsigned copy; re-run this script.\n'
fi

# ── 3b. runtime keys ──────────────────────────────────────────────────────
# `simctl launch` forwards an environment variable to the app only when it is
# prefixed SIMCTL_CHILD_. The app reads its keys from the process environment at
# runtime (AICloudConfiguration, MediaCloudConfiguration), so this is how a key
# reaches a Simulator build WITHOUT ever being written into a tracked file.
# Values are taken from .env.local, which .gitignore already covers.
if [[ -f .env.local ]]; then
  while IFS='=' read -r key value; do
    case "$key" in
      GEMINI_API_KEY|CLOUDINARY_CLOUD_NAME|CLOUDINARY_UPLOAD_PRESET)
        if [[ -n "${value:-}" ]]; then
          export "SIMCTL_CHILD_$key=$value"
        fi
        ;;
    esac
  done < <(grep -E '^(GEMINI_API_KEY|CLOUDINARY_CLOUD_NAME|CLOUDINARY_UPLOAD_PRESET)=' .env.local || true)
fi

step "Launching $BUNDLE_ID"
xcrun simctl launch "$UDID" "$BUNDLE_ID"

ok "StudyForge is running on '$SIM_NAME'"
