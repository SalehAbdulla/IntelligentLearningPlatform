#!/usr/bin/env bash
# check-sprint-pack.sh - the pre-upload gate for an assessed sprint submission.
#
# WHY THIS EXISTS
#   On 10 Dec 2026 the Sprint 2 report built, passed its own page-count check, and was still
#   broken three ways: the cover printed the literal word "building" because the HTML never
#   referenced report.js; the figure was pushed to a blank page eight because it did not fit;
#   and the document had unbalanced <section> tags from a mis-aimed edit. `build-sprint-pdf.sh`
#   cannot catch any of that - it verifies how many pages it printed, not what is on them.
#
#   So this gate asks the questions a marker would: is every required file present, is the PDF
#   newer than the source it was built from, does the PDF still contain a placeholder, and did
#   every <img> in the HTML actually make it into the PDF?
#
# USAGE
#   bash tools/check-sprint-pack.sh 1
#   bash tools/check-sprint-pack.sh 2 --quiet
#
# EXIT
#   0 = the pack is uploadable
#   1 = something must be fixed first (each failure names the fix)

set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

SPRINT="${1:-}"
QUIET=0
[[ "${2:-}" == "--quiet" ]] && QUIET=1

if [[ -z "$SPRINT" ]]; then
  echo "usage: bash tools/check-sprint-pack.sh <sprint-number> [--quiet]" >&2
  exit 1
fi

say() { [[ $QUIET -eq 1 ]] || echo "$@"; }
FAIL=0
fail() { echo "  ✗ $1"; [[ -n "${2:-}" ]] && echo "      fix: $2"; FAIL=1; }
ok()   { say "  ✓ $1"; }

# ── 0. Locate the directory ───────────────────────────────────────────────────
shopt -s nullglob
DIRS=(research/submissions/sprint-"$SPRINT"-*)
if (( ${#DIRS[@]} == 0 )); then
  echo "✗ no directory matching research/submissions/sprint-$SPRINT-*"; exit 1
fi
if (( ${#DIRS[@]} > 1 )); then
  echo "✗ more than one directory matches sprint-$SPRINT-*: ${DIRS[*]}"; exit 1
fi
DIR="${DIRS[0]}"
say "sprint $SPRINT -> $DIR"

# ── 1. Required files ─────────────────────────────────────────────────────────
say ""
say "required files"
for f in report.html report.css report.js; do
  [[ -f "$DIR/$f" ]] && ok "$f" || fail "$f is missing" "copy it from the previous sprint's directory"
done

PDFS=("$DIR"/*contribution-saleh-abdulla-202300540.pdf)
if (( ${#PDFS[@]} == 0 )); then
  fail "the PDF is missing" "bash tools/build-sprint-pdf.sh sprint-$SPRINT"
  PDF=""
else
  PDF="${PDFS[0]}"
  ok "$(basename "$PDF")"
fi

for f in commits files-changed tests firestore-read deployed-rules; do
  EV="$DIR/evidence/$f.txt"
  if [[ ! -f "$EV" ]]; then
    fail "evidence/$f.txt is missing" "python3 tools/build-sprint-evidence.py --sprint $SPRINT"
  elif [[ $(wc -c < "$EV") -lt 120 ]]; then
    fail "evidence/$f.txt is suspiciously small ($(wc -c < "$EV") bytes)" "regenerate it; an empty evidence file is worse than none"
  else
    ok "evidence/$f.txt ($(wc -c < "$EV") bytes)"
  fi
done

# ── 2. The report must actually load its script and its images ────────────────
say ""
say "report wiring"
if grep -q 'src="report.js"' "$DIR/report.html"; then
  ok "report.html references report.js"
else
  fail "report.html never references report.js" \
       "without it the cover prints <b>building</b> and figure numbers stay blank"
fi

MISSING_ASSETS=0
while read -r src; do
  [[ -z "$src" ]] && continue
  [[ -f "$DIR/$src" ]] || { fail "report.html references a missing asset: $src" "capture it into assets/ or drop the figure"; MISSING_ASSETS=$((MISSING_ASSETS+1)); }
done < <(grep -o 'src="assets/[^"]*"' "$DIR/report.html" | sed 's/src="//; s/"$//')
(( MISSING_ASSETS == 0 )) && ok "every referenced asset exists"

# ── 2b. The evidence must describe the CURRENT tree, and the report must agree ──
say ""
say "evidence consistency"
COMMITS="$DIR/evidence/commits.txt"
if [[ -f "$COMMITS" ]]; then
  HEAD_SHORT="$(git rev-parse --short HEAD)"
  EVIDENCE_HEAD="$(sed -n '2p' "$COMMITS" | sed 's/.*\.\. //' | tr -d ' ')"
  if [[ -z "$EVIDENCE_HEAD" ]]; then
    fail "cannot read the head sha from commits.txt line 2" "regenerate with build-sprint-evidence.py"
  elif [[ "$EVIDENCE_HEAD" != "$HEAD_SHORT" ]]; then
    # The chicken-and-egg at the end of a sprint: regenerating the evidence and COMMITTING it adds
    # commits, so an exact match cannot hold after the refresh. Any number of trailing commits is
    # allowed - but every one of them must touch nothing except evidence files, so a real code
    # commit made after the refresh is still caught.
    TRAILING_OK=1
    if ! git merge-base --is-ancestor "$EVIDENCE_HEAD" HEAD 2>/dev/null; then
      TRAILING_OK=0
    else
      while read -r sha; do
        [[ -z "$sha" ]] && continue
        # The same boundary the evidence BUILDER uses to decide what counts as contribution: any
        # path under research/submissions/ is bookkeeping, so a commit that only touches the report
        # or its evidence cannot invalidate the evidence it produced.
        if git diff-tree --no-commit-id --name-only -r "$sha" \
             | grep -qv '^research/submissions/'; then
          TRAILING_OK=0
          break
        fi
      done < <(git rev-list "$EVIDENCE_HEAD..HEAD")
    fi

    if [[ "$TRAILING_OK" -eq 1 ]]; then
      ok "evidence trails HEAD only by its own refresh commits ($EVIDENCE_HEAD)"
    else
      fail "evidence describes $EVIDENCE_HEAD but HEAD is $HEAD_SHORT" \
           "python3 tools/build-sprint-evidence.py --sprint $SPRINT   (the numbers in the report go stale too)"
    fi
  else
    ok "evidence was generated from HEAD ($HEAD_SHORT)"
  fi

  CLAIMED="$(grep -o '<td>[0-9]\+ commits' "$DIR/report.html" | grep -o '[0-9]\+' | head -1)"
  ACTUAL="$(sed -n '3p' "$COMMITS" | grep -o '[0-9]\+' | head -1)"
  if [[ -n "$CLAIMED" && -n "$ACTUAL" && "$CLAIMED" != "$ACTUAL" ]]; then
    fail "the report claims $CLAIMED commits, the evidence holds $ACTUAL" \
         "update the number in section 7 (and anywhere else it appears) after regenerating"
  elif [[ -n "$CLAIMED" ]]; then
    ok "the report's commit count ($CLAIMED) matches the evidence"
  fi

  CLAIMED_FILES="$(grep -o '<td>[0-9]\+ files created, [0-9]\+ modified' "$DIR/report.html" | head -1 | grep -o '[0-9]\+' | tr '\n' ' ')"
  if [[ -n "$CLAIMED_FILES" ]]; then
    read -r CREATE_CLAIM MOD_CLAIM <<< "$CLAIMED_FILES"
    CREATE_ACTUAL="$(grep -o '^# [0-9]\+ created' "$DIR/evidence/files-changed.txt" | grep -o '[0-9]\+')"
    MOD_ACTUAL="$(grep -o '[0-9]\+ modified' "$DIR/evidence/files-changed.txt" | grep -o '[0-9]\+' | head -1)"
    if [[ "$CREATE_CLAIM" != "$CREATE_ACTUAL" || "$MOD_CLAIM" != "$MOD_ACTUAL" ]]; then
      fail "the report claims $CREATE_CLAIM created / $MOD_CLAIM modified, evidence says $CREATE_ACTUAL / $MOD_ACTUAL" \
           "update section 7 after regenerating the evidence"
    else
      ok "file counts match ($CREATE_ACTUAL created, $MOD_ACTUAL modified)"
    fi
  fi
fi

# ── 3. The PDF is newer than the source it was built from ─────────────────────
if [[ -n "$PDF" ]]; then
  say ""
  say "freshness"
  STALE=0
  for src in "$DIR/report.html" "$DIR/report.css" "$DIR/report.js"; do
    [[ -f "$src" ]] || continue
    if [[ "$src" -nt "$PDF" ]]; then
      fail "$(basename "$src") is newer than the PDF" "bash tools/build-sprint-pdf.sh sprint-$SPRINT"
      STALE=1
    fi
  done
  for src in "$DIR"/assets/*.png; do
    [[ -e "$src" ]] || continue
    if [[ "$src" -nt "$PDF" ]]; then
      fail "$(basename "$src") is newer than the PDF" "rebuild after capturing figures"
      STALE=1
    fi
  done
  (( STALE == 0 )) && ok "the PDF is newer than every source file"

  # ── 4. Nothing placeholder-ish survived into the PDF ───────────────────────
  say ""
  say "what the PDF actually says"
  if command -v pdftotext >/dev/null 2>&1; then
    TEXT="$(pdftotext "$PDF" - 2>/dev/null)"
    PLACEHOLDERS=("building" "data-figure-number" "data-generated-date" "TODO" "lorem ipsum" "{{")
    FOUND=0
    for p in "${PLACEHOLDERS[@]}"; do
      if printf '%s' "$TEXT" | grep -qi -- "$p"; then
        fail "the PDF still contains the placeholder \"$p\"" "the script or the template did not run; rebuild and re-read"
        FOUND=1
      fi
    done
    (( FOUND == 0 )) && ok "no placeholder text survived"

    if printf '%s' "$TEXT" | grep -q 'Report built'; then
      ok "the cover carries a build date"
    else
      fail "the cover has no \"Report built\" line" "report.js fills it; check the script tag"
    fi
  else
    say "  ! pdftotext is not installed - placeholder scan skipped (brew install poppler)"
  fi

  # ── 5. Every figure in the HTML is a figure in the PDF ─────────────────────
  if command -v pdfimages >/dev/null 2>&1; then
    WANT=$(grep -c '<img' "$DIR/report.html")
    GOT=$(pdfimages -list "$PDF" 2>/dev/null | awk 'NR>2 && $3=="image" && $4>200' | wc -l | tr -d ' ')
    if [[ "$WANT" -eq "$GOT" ]]; then
      ok "$WANT figure(s) in the HTML, $GOT embedded in the PDF"
    else
      fail "HTML has $WANT figure(s) but the PDF embeds $GOT" \
           "a figure that silently drops out is the failure this line exists to catch"
    fi
  fi
fi

# ── Verdict ──────────────────────────────────────────────────────────────────
say ""
if (( FAIL == 0 )); then
  echo "VERDICT: sprint $SPRINT is uploadable"
  exit 0
fi
echo "VERDICT: NOT ready to upload - fix the ✗ items above"
exit 1
