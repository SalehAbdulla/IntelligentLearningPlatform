#!/usr/bin/env bash
# capture-screenshot.sh - put a simulator screenshot into the sprint submission with the right name.
#
# WHY THIS EXISTS
#   The report's figures must match what the app actually shows, and the tutor asks for screenshots of the
#   running app. Taking one by hand means remembering the naming convention and the directory under
#   deadline pressure; this makes it one command, so a figure cannot end up half-named or in /tmp.
#
# USAGE
#   bash tools/capture-screenshot.sh summary-result
#   bash tools/capture-screenshot.sh summary-config "the three pickers, before Generate"
#
#   The first argument becomes assets/<name>.png in the current sprint's submission directory.
#   An optional second argument is written beside it as a caption note for whoever edits the report.
#
# WHAT IT DOES NOT DO
#   It does not tap. Reaching a screen is the human's job; this only records what is on it.

set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

NAME="${1:-}"
CAPTION="${2:-}"

# The current sprint's submission directory is the HIGHEST sprint number that exists, found by
# glob (the same rule build-sprint-pdf.sh uses), so a new sprint needs no edit here and an old
# one cannot be captured into by mistake. An optional SPRINT=<n> overrides it for an older sprint.
if [[ -n "${SPRINT:-}" ]]; then
  matches=(research/submissions/sprint-"$SPRINT"-*)
else
  matches=()
  for d in research/submissions/sprint-*-*/; do
    [[ -d "$d/assets" ]] && matches+=("${d%/}")
  done
  # sort by the sprint number (sprint-10 after sprint-9), then take the last
  IFS=$'\n' matches=($(for m in "${matches[@]}"; do printf '%s\\t%s\\n' "$(basename "$m" | sed 's/^sprint-\\([0-9]*\\).*/\\1/')" "$m"; done | sort -n -k1,1 | cut -f2))
fi

if (( ${#matches[@]} == 0 )); then
  printf 'FAIL: no sprint submission directory with an assets/ folder (research/submissions/sprint-*-*/assets)\\n' >&2
  exit 1
fi
SPRINT_DIR="${matches[${#matches[@]}-1]}"

if [[ -z "$NAME" ]]; then
  printf 'usage: bash tools/capture-screenshot.sh <name> ["caption"]\n' >&2
  exit 2
fi

[[ -d "$SPRINT_DIR/assets" ]] || { printf 'FAIL: %s/assets is missing\n' "$SPRINT_DIR" >&2; exit 1; }

TARGET="$SPRINT_DIR/assets/$NAME.png"
xcrun simctl io booted screenshot "$TARGET" >/dev/null 2>&1 || {
  printf 'FAIL: could not capture. Is a simulator booted?\n' >&2
  printf '      xcrun simctl list devices booted\n' >&2
  exit 1
}

BYTES=$(wc -c < "$TARGET" | tr -d ' ')
printf 'captured: %s (%s bytes)\n' "$TARGET" "$BYTES"

if [[ -n "$CAPTION" ]]; then
  printf '%s: %s\n' "$NAME" "$CAPTION" >> "$SPRINT_DIR/assets/captions.txt"
  printf 'caption : %s\n' "$CAPTION"
fi

# A screenshot of a blank or black screen is almost always the wrong window or a crashed app, and it is
# better to say so now than to discover it in the PDF.
if [[ "$BYTES" -lt 40000 ]]; then
  printf 'warn: that is a small PNG. If the screen is blank, the app may not be in the foreground.\n' >&2
fi

printf 'next   : bash tools/build-sprint-pdf.sh sprint-1\n'
