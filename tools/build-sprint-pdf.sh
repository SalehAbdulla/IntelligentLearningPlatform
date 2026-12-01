#!/usr/bin/env bash
# build-sprint-pdf.sh - build a sprint contribution PDF from its committed HTML.
#
# WHY THIS EXISTS
#   The sprint submission is a PDF uploaded to Moodle, but a hand-exported PDF is generated from
#   whatever the draft looked like that afternoon: the classic failure is a submission whose numbers
#   disagree with the repository. Here the HTML is the source of truth and committed, and this script
#   regenerates the PDF from it in one command, with the app's running header and page numbers.
#
# WHAT IT DOES
#   1. checks the submission directory has report.html, report.css and assets/
#   2. stamps the generation date into the HTML (a copy, never the source) so a stale PDF is obvious
#   3. prints it with tools/pdf-headers.js - a running header and page numbers - falling back to
#      Chromium's plain --print-to-pdf if that path is unavailable
#   4. VERIFIES the output: page count and size, read from the PDF itself
#
# USAGE
#   bash tools/build-sprint-pdf.sh sprint-1          # -> research/submissions/sprint-1-2026-12-05/*.pdf
#   bash tools/build-sprint-pdf.sh sprint-2
#   bash tools/build-sprint-pdf.sh sprint-1 --no-headers
#
# The submission directory is found by glob, so the dated folder name can change without editing this
# script; exactly one match is required, which fails loudly rather than guessing.

set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

KEY="${1:-}"
HEADERS=1
[[ "${2:-}" == "--no-headers" ]] && HEADERS=0

die()  { printf '\033[31mFAIL: %s\033[0m\n' "$1" >&2; exit 1; }
info() { printf '\033[36m%s\033[0m\n' "$1"; }
ok()   { printf '\033[32m%s\033[0m\n' "$1"; }

[[ -n "$KEY" ]] || die "usage: bash tools/build-sprint-pdf.sh sprint-1|sprint-2 [--no-headers]"

matches=(research/submissions/"$KEY"-*)
[[ ${#matches[@]} -eq 1 ]] || die "expected exactly one directory matching research/submissions/$KEY-*, found ${#matches[@]}"
DIR="${matches[0]}"
HTML="$DIR/report.html"
OUT="$DIR/${KEY}-contribution-saleh-abdulla-202300540.pdf"

[[ -f "$HTML" ]] || die "no report.html in $DIR"
[[ -f "$DIR/report.css" ]] || die "no report.css in $DIR"

# ── 1. stamp the date into a copy ────────────────────────────────────────
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
STAMP="$(date +%Y-%m-%d)"
sed "s|<body>|<body data-generated=\"$STAMP\">|" "$HTML" > "$TMP/report.html"
# The stylesheet and the assets are referenced relatively, so the temp copy gets a symlinked sibling.
cp "$DIR/report.css" "$TMP/report.css"
[[ -f "$DIR/report.js" ]] && cp "$DIR/report.js" "$TMP/report.js"
ln -s "$PWD/$DIR/assets" "$TMP/assets"
info "building $KEY from $DIR (generated $STAMP)"

# ── 2. print ─────────────────────────────────────────────────────────────
PRINTED=0
if [[ "$HEADERS" -eq 1 ]] && command -v node >/dev/null 2>&1 && [[ -f tools/pdf-headers.js ]]; then
  LOGO=""
  LOGO_SRC="ios/StudyForge/StudyForge/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
  if [[ -f "$LOGO_SRC" ]] && command -v magick >/dev/null 2>&1; then
    magick "$LOGO_SRC" -resize x30 -strip "$TMP/logo30.png" >/dev/null 2>&1 && LOGO="$TMP/logo30.png"
  fi
  info "printing with a running header and page numbers"
  # The footer names the document; without this a sprint report is headed "Project Design Document".
  PDF_DOCUMENT_TITLE="Sprint ${KEY#sprint-} contribution - 202300540" \
    node tools/pdf-headers.js "$TMP/report.html" "$OUT" "$LOGO" >/dev/null 2>&1 && PRINTED=1
fi

if [[ "$PRINTED" -eq 0 ]]; then
  info "falling back to the plain Chromium print (no header, no page numbers)"
  BROWSER=""
  for candidate in \
    "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser" \
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
    "/Applications/Chromium.app/Contents/MacOS/Chromium"; do
    [[ -x "$candidate" ]] && { BROWSER="$candidate"; break; }
  done
  [[ -n "$BROWSER" ]] || die "no Chromium browser found in /Applications"
  "$BROWSER" --headless=new --disable-gpu --no-first-run \
    --user-data-dir="$TMP/profile" --print-to-pdf="$OUT" --no-pdf-header-footer \
    "file://$TMP/report.html" >/dev/null 2>&1 || die "the browser could not print the report"
fi

# ── 3. verify, do not assume ─────────────────────────────────────────────
[[ -f "$OUT" ]] || die "no PDF was produced"
PAGES=$(python3 - "$OUT" <<'PY'
import re, sys
data = open(sys.argv[1], 'rb').read()
print(len(re.findall(rb'/Type\s*/Page[^s]', data)))
PY
)
SIZE="$(du -h "$OUT" | awk '{print $1}')"
[[ "${PAGES:-0}" -ge 3 ]] || die "only ${PAGES:-0} pages - the stylesheet or the content did not render"

ok "built: $OUT"
printf '  pages : %s\n  size  : %s\n' "$PAGES" "$SIZE"
info "open it:  open \"$OUT\""
