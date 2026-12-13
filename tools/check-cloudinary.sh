#!/usr/bin/env bash
# check-cloudinary.sh - prove the media host credentials actually work, before a demo.
#
# WHY THIS EXISTS
#   `MediaCloudConfiguration` reports `isConfigured` from two strings being present, which is
#   not the same as those strings being VALID. A wrong cloud name, a missing preset, or a preset
#   left in "signed" mode all look configured and then fail at the tap - in the demo, in front of
#   a marker. This sends one real 300-byte PDF to the same endpoint the app uses and explains
#   whatever comes back.
#
# WHAT IT NEVER DOES
#   Print a credential. Lengths only. A build log is not the place for configuration.
#
# USAGE
#   bash tools/check-cloudinary.sh          # reads .env.local
#   bash tools/check-cloudinary.sh --quiet  # silent on success, for scripts
#
# EXIT
#   0 = provider accepted the upload   1 = refused or unreachable   2 = not configured

set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2

QUIET=0
[[ "${1:-}" == "--quiet" ]] && QUIET=1

say() { [[ "$QUIET" -eq 1 ]] || printf '%s\n' "$1"; }
fail() { printf '\033[31mFAIL: %s\033[0m\n' "$1" >&2; printf '%s\n' "$2" >&2; exit 1; }

[[ -f .env.local ]] || fail ".env.local is missing" "See the header of that file for what goes in it."

read_value() { sed -n "s/^$1=//p" .env.local | tail -1 | tr -d '\r' | xargs; }

CLOUD="$(read_value CLOUDINARY_CLOUD_NAME)"
PRESET="$(read_value CLOUDINARY_UPLOAD_PRESET)"
URL="$(read_value CLOUDINARY_URL)"

# cloudinary://<api_key>:<api_secret>@<cloud_name>. The part after '@' is the cloud name, and
# deriving it is what distinguishes "wrong account" from "no preset" - the two failures that
# look identical when only the preset name is wrong.
FROM_URL=""
[[ "$URL" == *@* ]] && FROM_URL="${URL##*@}"

if [[ -n "$FROM_URL" && -n "$CLOUD" && "$FROM_URL" != "$CLOUD" ]]; then
  say "warn: CLOUDINARY_CLOUD_NAME (${#CLOUD} chars) disagrees with CLOUDINARY_URL (${#FROM_URL} chars)."
  say "      using the URL's cloud name; fix the other line to match it."
  say ""
fi

CLOUD="${FROM_URL:-$CLOUD}"

[[ -n "$CLOUD" ]] || fail "no cloud name" "Set CLOUDINARY_CLOUD_NAME, or paste CLOUDINARY_URL."
[[ -n "$PRESET" ]] || fail "no upload preset" "Set CLOUDINARY_UPLOAD_PRESET to the NAME of an UNSIGNED preset."

say "check-cloudinary.sh - probing the account in .env.local"
say "  cloud  : ${CLOUD:0:2}... (${#CLOUD} chars)"
say "  preset : ${#PRESET} chars"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/probe.pdf" <<'PDF'
%PDF-1.4
1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj
2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj
3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj
trailer<</Root 1 0 R>>
%%EOF
PDF

STATUS="$(curl -sS -o "$TMP/body.json" -w '%{http_code}' \
  -F "upload_preset=$PRESET" \
  -F "public_id=studyforge/probe-$(date +%s)" \
  -F "file=@$TMP/probe.pdf;type=application/pdf" \
  "https://api.cloudinary.com/v1_1/$CLOUD/raw/upload" 2>/dev/null)" \
  || fail "could not reach api.cloudinary.com" "Check the connection, not the credentials."

MESSAGE="$(sed -n 's/.*"message":"\([^"]*\)".*/\1/p' "$TMP/body.json" | head -1)"

case "$STATUS" in
  2*)
    grep -q '"secure_url"' "$TMP/body.json" \
      || fail "HTTP $STATUS but no secure_url" "The response was not an upload result; inspect the account."
    say "PASS: the unsigned preset accepted a PDF and returned a delivery URL"
    say "      (a probe file stays in the Media Library; delete it when convenient)"
    exit 0
    ;;
  401)
    fail "provider answered 401 - $MESSAGE" \
      "The cloud name is not this account's. Use the value after '@' in CLOUDINARY_URL
      (Dashboard -> Programmable Media -> Dashboard, or Settings -> API Keys)."
    ;;
  400)
    case "$MESSAGE" in
      *"preset not found"*|*"Upload preset not found"*)
        fail "provider answered 400 - preset not found" \
          "CLOUDINARY_UPLOAD_PRESET must be the NAME of an existing preset, not a key or UUID.
          Create it: Settings -> Upload -> Add upload preset -> Signing Mode: Unsigned.
          Then paste that name (e.g. studyforge_unsigned) into .env.local."
        ;;
      *whitelist*|*unsigned*)
        fail "provider answered 400 - $MESSAGE" \
          "The preset exists but is SIGNED. Open it and set Signing Mode: Unsigned.
          The app must never hold the API secret (docs/09 D29)."
        ;;
      *)
        fail "provider answered 400 - $MESSAGE" "See the Upload preset's format and folder settings."
        ;;
    esac
    ;;
  *)
    fail "provider answered HTTP $STATUS - ${MESSAGE:-no message}" "Re-run with the console open."
    ;;
esac
