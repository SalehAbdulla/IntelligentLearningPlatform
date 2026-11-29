#!/usr/bin/env bash
# CANDIDATE check-commits.sh — isolated validation copy. Not installed anywhere.
set -uo pipefail
red(){ printf '\033[31m%s\033[0m\n' "$*"; }; grn(){ printf '\033[32m%s\033[0m\n' "$*"; }
ylw(){ printf '\033[33m%s\033[0m\n' "$*"; }; hdr(){ printf '%s\n' "$*"; }

RANGE=""; BRANCH_ARG=""; RULES_REF=""; MEMBER=""; EXPECT_HEAD=""; EXPECT_BASE_SHA=""; EXPECT_BASE_REF=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --range) RANGE="${2:-}"; shift 2 ;;
    --branch) BRANCH_ARG="${2:-}"; shift 2 ;;
    --rules-ref) RULES_REF="${2:-}"; shift 2 ;;
    --member) MEMBER="${2:-}"; shift 2 ;;
    --expect-head) EXPECT_HEAD="${2:-}"; shift 2 ;;
    --expect-base-sha) EXPECT_BASE_SHA="${2:-}"; shift 2 ;;
    --expect-base-ref) EXPECT_BASE_REF="${2:-}"; shift 2 ;;
    *) red "unknown argument '$1'"; exit 2 ;;
  esac
done
[[ -n "$RANGE" ]] || { red "no --range"; exit 2; }
if [[ -n "$BRANCH_ARG" ]]; then BRANCH="$BRANCH_ARG"; else BRANCH="$(git symbolic-ref -q --short HEAD || echo HEAD)"; fi
[[ "$BRANCH" == "HEAD" ]] && { red "detached HEAD and no --branch given"; exit 2; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

rules_file() {
  local path="$1"
  if [[ -z "$RULES_REF" ]]; then printf '%s\n' "$(dirname "${BASH_SOURCE[0]}")/$(basename "$path")"; return 0; fi
  git show "$RULES_REF:$path" > "$TMP/$(basename "$path")" 2>/dev/null || return 1
  printf '%s\n' "$TMP/$(basename "$path")"
}
COMMIT_SH="$(rules_file tools/commit.sh)" || { red "cannot read tools/commit.sh from '${RULES_REF:-working tree}'"; exit 2; }
CONV_RE="$(sed -n "s/^CONV_RE='\(.*\)'$/\1/p" "$COMMIT_SH")"
BAD_WORDS="$(sed -n "s/^BAD_WORDS='\(.*\)'$/\1/p" "$COMMIT_SH")"
DESIGN_PATHS="$(sed -n "s/^DESIGN_PATHS='\(.*\)'$/\1/p" "$COMMIT_SH")"
[[ -n "$CONV_RE" && -n "$BAD_WORDS" ]] || { red "CONV_RE/BAD_WORDS missing from $COMMIT_SH"; exit 2; }

# ── trusted-policy capabilities (FIX: legacy policy compatibility) ───────────
# A trusted policy that PREDATES the `design` type must be honoured AS WRITTEN, not
# abort the whole run. Judging continues and every `design(...)` subject then fails the
# trusted message rule — exactly what that policy says — so no capability is granted
# that the trusted policy does not declare.
# A trusted policy that ACCEPTS `design` but declares no DESIGN_PATHS is a different
# thing: malformed or half-applied. Judging would then admit design subjects with no
# docs/design scope enforcement, so that one still fails closed.
LEGACY_POLICY=0
if [[ -z "$DESIGN_PATHS" ]]; then
  if [[ "$CONV_RE" == *design* ]]; then
    red "REFUSING: policy at '${RULES_REF:-working tree}' accepts 'design' but declares no DESIGN_PATHS"
    red "  judging would admit design subjects with no docs/design scope enforcement — failing closed"
    exit 2
  fi
  LEGACY_POLICY=1
  ylw "  NOTE trusted policy '${RULES_REF:-working tree}' predates the design type:"
  ylw "       'design(...)' subjects cannot pass this check until that policy is activated (docs/12 §4.6)"
fi

resolve_identity() {
  if [[ -n "$RULES_REF" ]]; then git -c "mailmap.blob=$RULES_REF:.mailmap" check-mailmap "$1" 2>/dev/null
  else git check-mailmap "$1" 2>/dev/null; fi
}
TEAM_EMAIL_RE='<[0-9]+@student\.polytechnic\.bh>'
ALLOWLIST="$(rules_file tools/commit-hygiene-allowlist.txt)" || ALLOWLIST=""
# FIX: the allowlist belongs to the SAME policy the rules came from. It used to be looked
# up beside the temporary copy of commit.sh, where it never exists, so under `--rules-ref`
# every exemption was silently ignored — and, worse, a branch could have been made to look
# compliant by adding an entry to its own copy. It is now read from the rules ref.
[[ -n "$ALLOWLIST" && -f "$ALLOWLIST" ]] || ALLOWLIST=""
allowlisted(){ [[ -n "$ALLOWLIST" ]] || return 1
  grep -v '^[[:space:]]*#' "$ALLOWLIST" 2>/dev/null | awk '{print $1}' | grep -qx "${1:0:12}"; }

verify_endpoints() {
  local end base end_sha base_sha rules_sha want
  end="${RANGE##*..}"; base="${RANGE%%..*}"
  git rev-parse --verify --quiet "${end}^{commit}" >/dev/null || { red "REFUSING: range end '$end' does not resolve"; exit 2; }
  git rev-parse --verify --quiet "${base}^{commit}" >/dev/null || { red "REFUSING: base '$base' does not resolve (fetch it)"; exit 2; }
  end_sha="$(git rev-parse "${end}^{commit}")"; base_sha="$(git rev-parse "${base}^{commit}")"
  if [[ -n "$EXPECT_HEAD" ]]; then
    want="$(git rev-parse --verify --quiet "${EXPECT_HEAD}^{commit}")" || { red "REFUSING: --expect-head '$EXPECT_HEAD' does not resolve"; exit 2; }
    [[ "$end_sha" == "$want" ]] || { red "REFUSING: range ends at ${end_sha:0:12}, event head is ${want:0:12}"; exit 2; }
  fi
  if [[ -n "$EXPECT_BASE_SHA" ]]; then
    git merge-base --is-ancestor "${EXPECT_BASE_SHA}^{commit}" "$base_sha" 2>/dev/null ||
      { red "REFUSING: resolved base ${base_sha:0:12} does not contain event base ${EXPECT_BASE_SHA:0:10}"; exit 2; }
  fi
  if [[ -n "$EXPECT_BASE_REF" ]]; then
    git rev-parse --verify --quiet "origin/${EXPECT_BASE_REF}^{commit}" >/dev/null ||
      { red "REFUSING: origin/${EXPECT_BASE_REF} missing"; exit 2; }
    [[ "$(git rev-parse "origin/${EXPECT_BASE_REF}^{commit}")" == "$base_sha" ]] ||
      { red "REFUSING: base '$base' is not origin/${EXPECT_BASE_REF}"; exit 2; }
  fi
  if [[ -n "$RULES_REF" && -n "$EXPECT_BASE_REF" ]]; then
    rules_sha="$(git rev-parse --verify --quiet "${RULES_REF}^{commit}")" || { red "REFUSING: --rules-ref '$RULES_REF' does not resolve"; exit 2; }
    [[ "$rules_sha" == "$base_sha" ]] ||
      { red "REFUSING: rules-ref ${rules_sha:0:12} differs from judged base ${base_sha:0:12}"; exit 2; }
  fi
  hdr "  base    : ${base_sha:0:12}  (${EXPECT_BASE_REF:-$base})"
  hdr "  head    : ${end_sha:0:12}"
}
verify_endpoints

if ! git rev-list --no-merges --reverse "$RANGE" > "$TMP/a" 2>"$TMP/err"; then
  red "REFUSING: git rev-list failed: $(head -1 "$TMP/err")"; exit 2; fi
if ! git rev-list --no-merges "$RANGE" 2>/dev/null | sort > "$TMP/b"; then
  red "REFUSING: second enumeration failed"; exit 2; fi
sort "$TMP/a" > "$TMP/a.sorted"
cmp -s "$TMP/a.sorted" "$TMP/b" || { red "REFUSING: the two enumerations disagree"; diff "$TMP/a.sorted" "$TMP/b" | head -6; exit 2; }
mapfile -t ALL < "$TMP/a"; TOTAL="${#ALL[@]}"

# ── performance: one batched metadata read instead of two spawns per commit ──
META_LOADED=1
declare -A M_NAME M_EMAIL M_SUBJECT M_IDENT
while IFS=$'\x01' read -r _h _n _e _s; do
  [[ -z "$_h" ]] && continue
  M_NAME["$_h"]="$_n"; M_EMAIL["$_h"]="$_e"; M_SUBJECT["$_h"]="$_s"
done < <(git log --no-merges --reverse --format='%H%x01%an%x01%ae%x01%s' "$RANGE")
# identity is resolved once per distinct address, not once per commit
while IFS=$'\x01' read -r _e; do
  [[ -z "$_e" || -n "${M_IDENT[$_e]+x}" ]] && continue
  M_IDENT["$_e"]="$(resolve_identity "<$_e>")"
done < <(printf '%s\n' "${M_EMAIL[@]}" | sort -u)
UNIQ="$(printf '%s\n' "${ALL[@]:-}" | sed '/^$/d' | sort -u | wc -l | tr -d ' ')"
[[ "$UNIQ" -eq "$TOTAL" ]] || { red "REFUSING: $TOTAL entries, $UNIQ distinct — duplicates"; exit 2; }
hdr "  range   : $RANGE  ($TOTAL non-merge commits, $UNIQ distinct)"
hdr "  policy  : ${RULES_REF:-working tree} — design scope ${DESIGN_PATHS:+declared}${DESIGN_PATHS:-not declared}"


# ── FIX-03: object types (reject symlink 120000 / gitlink 160000) ────────────
judge_modes(){
  local m bad=""
  while IFS= read -r m; do
    case "$m" in
      100644|100755|000000) : ;;
      *) bad="${bad:+$bad,}$m" ;;
    esac
  done < <(git diff-tree -r --no-commit-id --raw "$1" 2>/dev/null | awk '{gsub(/^:/,"",$1); print $1; print $2}')
  [[ -n "$bad" ]] && { printf '%s' "$bad"; return 0; }
  return 1
}

# ── FIX-01/02: BOTH sides of a rename/copy must be permitted ────────────────
design_paths_ok(){
  local st a b n=0
  while IFS= read -r -d '' st; do
    case "$st" in
      R*|C*) IFS= read -r -d '' a; IFS= read -r -d '' b; n=$((n+1))
             [[ "$a" =~ $DESIGN_PATHS && "$b" =~ $DESIGN_PATHS ]] || { printf '  %s -> %s\n' "$a" "$b"; return 1; } ;;
      *)     IFS= read -r -d '' a; n=$((n+1))
             [[ "$a" =~ $DESIGN_PATHS ]] || { printf '  %s\n' "$a"; return 1; } ;;
    esac
  done < <(git diff-tree -r -z --no-commit-id --name-status -M -C "$1" 2>/dev/null)
  [[ "$n" -gt 0 ]] || { printf '  (no paths)\n'; return 1; }
  return 0
}
DESIGN_RE='^design(\([^)]*\))?:'
is_design(){ [[ "$1" =~ $DESIGN_RE ]]; }

FAILED=0; BAD_IDS=0; BAD_MSGS=0; BAD_DESIGN=0; MULTI=0; EXEMPT=0; JUDGED=0
check_one(){
  local sha="$1" short="${1:0:12}" name email subject resolved low problems="" files=0 modebad="" scope="" scope2=""
  name="${M_NAME[$sha]:-}"; email="${M_EMAIL[$sha]:-}"; subject="${M_SUBJECT[$sha]:-}"
  if [[ -z "$email" ]]; then red "  $short  ABORT: no cached metadata"; FAILED=1; return 1; fi
  resolved="${M_IDENT[$email]:-}"
  [[ "$resolved" =~ $TEAM_EMAIL_RE ]] || { problems+="identity "; BAD_IDS=$((BAD_IDS+1)); }
  if allowlisted "$sha"; then EXEMPT=$((EXEMPT+1)); else
    low="$(printf '%s' "$subject" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
    if [[ "$low" =~ $BAD_WORDS ]] || ! [[ "$subject" =~ $CONV_RE ]]; then
      problems+="message "; BAD_MSGS=$((BAD_MSGS+1)); fi
  fi
  files="$(git diff-tree -r --no-commit-id --name-only "$sha" 2>/dev/null | grep -c . || true)"
  [[ "${files:-0}" -gt 1 ]] && MULTI=$((MULTI+1))
  if modebad="$(judge_modes "$sha")"; then
    problems+="mode "; BAD_DESIGN=$((BAD_DESIGN+1)); scope="prohibited object type: $modebad"
  fi
  if is_design "$subject"; then
    if [[ -n "$DESIGN_PATHS" ]]; then
      if ! scope2="$(design_paths_ok "$sha")"; then
        problems+="design-scope "; BAD_DESIGN=$((BAD_DESIGN+1)); scope="${scope}outside docs/design:${scope2}"
      fi
    # FIX: with a legacy policy there is no scope regex, and an empty regex matches every
    # path. An ALLOWLISTED design subject would then escape both the message rule and the
    # scope rule. It is still refused, and still reported as a design-scope failure.
    elif [[ "$problems" != *message* ]]; then
      problems+="design-scope "; BAD_DESIGN=$((BAD_DESIGN+1))
      scope="${scope}trusted policy declares no design scope"
    fi
  fi
  JUDGED=$((JUDGED+1)); SEEN+=("$sha")
  if [[ -n "$problems" ]]; then
    FAILED=1; red "  $short  FAILED: ${problems% }"
    printf '      author  : %s <%s>%s\n      subject : %s\n      files   : %s\n' \
      "$name" "$email" "${resolved:+  ->  $resolved}" "$subject" "$files"
    [[ -n "$scope" ]] && printf '%s\n' "$scope" | sed 's/^/      /'
    return 1
  fi
  grn "  $short  ok"; return 0
}

SEEN=(); BATCH_LIMIT=200; BATCHN=0; BATCHFAIL=0
if [[ "${#ALL[@]}" -eq 0 ]]; then
  ylw "  NOTE no non-merge commits in range — nothing to judge"
else
  NB=$(( (${#ALL[@]} + BATCH_LIMIT - 1) / BATCH_LIMIT ))
  for ((i=0; i<${#ALL[@]}; i+=BATCH_LIMIT)); do
    chunk=("${ALL[@]:i:BATCH_LIMIT}"); BATCHN=$((BATCHN+1)); bok=1
    printf '\n-- batch %d/%d -- %d commit(s) %s..%s\n' "$BATCHN" "$NB" "${#chunk[@]}" "${chunk[0]:0:8}" "${chunk[-1]:0:8}"
    for s in "${chunk[@]}"; do check_one "$s" || bok=0; done
    [[ "$bok" -eq 0 ]] && BATCHFAIL=$((BATCHFAIL+1))
  done
fi
SEENU="$(printf '%s\n' "${SEEN[@]:-}" | sed '/^$/d' | sort -u | wc -l | tr -d ' ')"
[[ "$SEENU" -eq "${#ALL[@]}" ]] || { red "REFUSING: judged $SEENU distinct of ${#ALL[@]}"; exit 2; }

LANE="NOT REACHED"
LANE_GUARD="$(dirname "${BASH_SOURCE[0]}")/check-lane.sh"
if [[ "$FAILED" -eq 0 ]]; then
  if [[ ! -f "$LANE_GUARD" ]]; then LANE="SKIPPED (no check-lane.sh)"
  elif [[ -z "$MEMBER" ]]; then LANE="SKIPPED (branch '$BRANCH' names no member lane)"
  elif ! git symbolic-ref -q HEAD >/dev/null; then LANE="SKIPPED (detached HEAD)"
  elif bash "$LANE_GUARD" "$MEMBER" >"$TMP/lane" 2>&1; then LANE="PASS ($MEMBER)"
  else LANE="FAIL"; FAILED=1; sed 's/^/      /' "$TMP/lane"; fi
fi

printf '\n'
if [[ "$FAILED" -eq 1 ]]; then
  red "VERDICT: STOP."
  printf '  commits checked        : %s\n  batches                : %s (%s failed)\n  identity failures      : %s\n  message failures       : %s\n  design/mode failures   : %s\n  exempt by the allowlist: %s\n  lane                   : %s\n  judged exactly once    : %s\n' \
    "${#ALL[@]}" "$BATCHN" "$BATCHFAIL" "$BAD_IDS" "$BAD_MSGS" "$BAD_DESIGN" "$EXEMPT" "$LANE" "$SEENU"
  exit 1
fi
grn "VERDICT: log OK."
printf '  commits checked        : %s\n  batches                : %s (0 failed)\n  identity failures      : 0\n  message failures       : 0\n  design/mode failures   : 0\n  exempt by the allowlist: %s\n  lane                   : %s\n  judged exactly once    : %s\n' \
  "${#ALL[@]}" "$BATCHN" "$EXEMPT" "$LANE" "$SEENU"
[[ "$MULTI" -gt 0 ]] && ylw "NOTE $MULTI commit(s) changed more than one file"
exit 0
