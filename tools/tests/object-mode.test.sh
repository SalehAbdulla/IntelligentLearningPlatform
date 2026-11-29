#!/usr/bin/env bash
# Deterministic object-mode tests for the PRODUCTION gate in tools/commit.sh.
# Modes are created with plumbing so Windows `git add` normalisation cannot interfere.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
P=0; F=0
ok(){ P=$((P+1)); printf 'ok   %s\n' "$*"; }
no(){ F=$((F+1)); printf 'FAIL %s\n' "$*"; }

# extract the real function from the real production file — not a copy
FN="$(sed -n '/^gate_object_modes()/,/^}/p' "$REPO/tools/commit.sh")"
[[ -n "$FN" ]] && ok "production gate extracted from tools/commit.sh" || { no "gate function not found"; exit 1; }
DESIGN_PATHS="$(sed -n "s/^DESIGN_PATHS='\(.*\)'$/\1/p" "$REPO/tools/commit.sh")"

run_case(){ # run_case <mode> <path>
  local mode="$1" path="$2" d rc h0 after out
  d="$(mktemp -d)"; ( cd "$d" && git init -q -b feat/F08-x \
    && git config user.name "Tasbeeh Saeed" \
    && git config user.email "202305409@student.polytechnic.bh" \
    && mkdir -p "$(dirname "$path")" && printf 'x\n' > seed.txt && git add -A && git commit -qm "feat(F08): seed" \
    && printf 'placeholder\n' > "$path" \
    && oid="$(printf 'content' | git hash-object -w --stdin)" \
    && git update-index --add --cacheinfo "$mode,$oid,$path" )
  local idx; idx="$( cd "$d" && git ls-files -s "$path" | awk '{print $1}' )"
  [[ "$idx" == "$mode" ]] && ok "[$mode] index really carries $mode at $path" || no "[$mode] index is $idx"
  local script; script="$d/t.sh"
  { echo 'die(){ echo "DIE:$*"; exit 1; }'; echo "DESIGN_PATHS='$DESIGN_PATHS'";
    echo "msg='design(F08): add a deterministic mode fixture'"; echo "$FN"; echo 'gate_object_modes'; } > "$script"
  h0="$( cd "$d" && git rev-parse HEAD )"
  out="$( cd "$d" && bash t.sh 2>&1 )"; rc=$?
  after="$( cd "$d" && git rev-parse HEAD )"
  echo "$out" | grep -qi 'prohibited object type' && ok "[$mode] object-mode branch reached (diagnostic)" \
    || no "[$mode] diagnostic was: $(echo "$out" | head -1 | cut -c1-90)"
  [[ "$rc" -ne 0 ]] && ok "[$mode] nonzero exit ($rc)" || no "[$mode] exit was 0"
  [[ "$h0" == "$after" ]] && ok "[$mode] HEAD unchanged" || no "[$mode] HEAD moved"
  [[ "$( cd "$d" && git rev-list --count HEAD )" == "1" ]] && ok "[$mode] no unintended commit" || no "[$mode] extra commit created"
  echo "$out" | sed 's/^/     /' | head -2
  rm -rf "$d"
}

run_case 120000 docs/design/f08/test-symlink.json
run_case 160000 docs/design/f08/test-gitlink.png

printf '\nRESULT: %s passed, %s failed\n' "$P" "$F"
[[ "$F" -eq 0 ]]
