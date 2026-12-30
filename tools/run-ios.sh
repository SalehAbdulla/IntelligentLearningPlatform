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

# ── 3b. runtime keys ──────────────────────────────────────────────────────
# `simctl launch` forwards an environment variable to the app only when it is
# prefixed SIMCTL_CHILD_. The app reads its keys from the process environment at
# runtime (AICloudConfiguration, MediaCloudConfiguration), so this is how a key
# reaches a Simulator build WITHOUT ever being written into a tracked file.
# Values are taken from .env.local, which .gitignore already covers.
if [[ -f .env.local ]]; then
  while IFS='=' read -r key value; do
    case "$key" in
      GEMINI_API_KEY|GEMINI_MODEL|CLOUDINARY_CLOUD_NAME|CLOUDINARY_UPLOAD_PRESET)
        if [[ -n "${value:-}" ]]; then
          export "SIMCTL_CHILD_$key=$value"
        fi
        ;;
    esac
  done < <(grep -E '^(GEMINI_API_KEY|GEMINI_MODEL|CLOUDINARY_CLOUD_NAME|CLOUDINARY_UPLOAD_PRESET)=' .env.local || true)
fi

# Xcode scheme Run environment variables are useful in the editor, but `simctl
# launch` does not inherit them. Fall back to the existing user-local scheme so
# the VS Code launcher reaches the same runtime configuration. This only reads
# gitignored user data; it never creates or writes a key.
if [[ -z "${SIMCTL_CHILD_GEMINI_API_KEY:-}" ]]; then
  SCHEME_FILE="$(find "$PROJECT"/xcuserdata -path '*/xcschemes/'"$SCHEME"'.xcscheme' -print -quit 2>/dev/null || true)"
  if [[ -n "$SCHEME_FILE" ]]; then
    SCHEME_GEMINI_KEY="$(python3 - "$SCHEME_FILE" <<'PY'
import sys
import xml.etree.ElementTree as ET

try:
    root = ET.parse(sys.argv[1]).getroot()
    for variable in root.findall('.//EnvironmentVariable'):
        if variable.get('key') == 'GEMINI_API_KEY' and variable.get('isEnabled') == 'YES':
            value = variable.get('value', '').strip()
            if value:
                print(value)
                break
except Exception:
    pass
PY
)"
    if [[ -n "$SCHEME_GEMINI_KEY" ]]; then
      export SIMCTL_CHILD_GEMINI_API_KEY="$SCHEME_GEMINI_KEY"
    fi
  fi
fi

if [[ -z "${SIMCTL_CHILD_GEMINI_MODEL:-}" ]]; then
  SCHEME_FILE_FOR_MODEL="$(find "$PROJECT"/xcuserdata -path '*/xcschemes/'"$SCHEME"'.xcscheme' -print -quit 2>/dev/null || true)"
  if [[ -n "$SCHEME_FILE_FOR_MODEL" ]]; then
    SCHEME_GEMINI_MODEL="$(python3 - "$SCHEME_FILE_FOR_MODEL" <<'PY'
import sys
import xml.etree.ElementTree as ET

try:
    root = ET.parse(sys.argv[1]).getroot()
    for variable in root.findall('.//EnvironmentVariable'):
        if variable.get('key') == 'GEMINI_MODEL' and variable.get('isEnabled') == 'YES':
            value = variable.get('value', '').strip()
            if value:
                print(value)
                break
except Exception:
    pass
PY
)"
    if [[ -n "$SCHEME_GEMINI_MODEL" ]]; then
      export SIMCTL_CHILD_GEMINI_MODEL="$SCHEME_GEMINI_MODEL"
    fi
  fi
fi

if [[ -z "${SIMCTL_CHILD_GEMINI_MODEL:-}" ]]; then
  export SIMCTL_CHILD_GEMINI_MODEL="gemini-3.5-flash-lite"
fi

step "Launching $BUNDLE_ID"
xcrun simctl launch "$UDID" "$BUNDLE_ID"

ok "StudyForge is running on '$SIM_NAME'"
