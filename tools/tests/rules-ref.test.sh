#!/usr/bin/env bash
# Trusted-policy (--rules-ref) compatibility and security tests for tools/check-commits.sh.
#
# What this file exists to prove — each case fails if the property is lost:
#   1  an exemption recorded in the TRUSTED policy is honoured when --rules-ref is used
#      (before the fix the allowlist was looked up beside the temporary copy of commit.sh,
#      where it never exists, so no exemption ever applied under --rules-ref)
#   2  an exemption added on the FEATURE BRANCH is ignored under --rules-ref — a branch
#      cannot make itself compliant by editing its own allowlist
#   3  a trusted policy that PREDATES the design type still judges the range: the design
#      subject fails the trusted message rule and the run reports it, instead of aborting
#      with exit 2 before a single commit is judged
#   4  under such a legacy policy an ALLOWLISTED design subject is still refused, because
#      there is no scope regex to enforce and an empty regex matches every path
#   5  a trusted policy that ACCEPTS design but declares no DESIGN_PATHS is malformed and
#      is refused (exit 2) rather than judging design commits without scope enforcement
#   6  without --rules-ref the working tree's own allowlist is still read
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"; CHK="$REPO/tools/check-commits.sh"; HLP="$REPO/tools/commit.sh"
PASS=0; FAILN=0
ok(){ PASS=$((PASS+1)); printf 'ok   %s\n' "$*"; }
no(){ FAILN=$((FAILN+1)); printf 'FAIL %s\n' "$*"; }

setup(){
  local d="$1"; rm -rf "$d"; mkdir -p "$d"; git -C "$d" init -q -b feat/F08-x
  git -C "$d" config user.name "Tasbeeh Saeed"; git -C "$d" config user.email "202305409@student.polytechnic.bh"
  mkdir -p "$d/tools" "$d/docs/design/f08" "$d/ios/App"
  cp "$CHK" "$d/tools/check-commits.sh"; cp "$HLP" "$d/tools/commit.sh"
  printf 'Tasbeeh Saeed <202305409@student.polytechnic.bh> <202305409@student.polytechnic.bh>\n' > "$d/.mailmap"
  : > "$d/tools/commit-hygiene-allowlist.txt"
  printf 'x\n' > "$d/ios/App/A.swift"; git -C "$d" add -A
  git -C "$d" commit -qm "feat(F08): seed the fixture repository"; git -C "$d" tag base0
}
# policy variants are derived from the REAL policy file, so they cannot drift from it
legacy_policy(){ sed -e 's/|design//' -e '/^DESIGN_PATHS=/d' "$REPO/tools/commit.sh" > "$1/tools/commit.sh"; }
no_scope_policy(){ sed -e '/^DESIGN_PATHS=/d' "$REPO/tools/commit.sh" > "$1/tools/commit.sh"; }

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
O="$T/out"
run(){ local d="$1"; shift; ( cd "$d" && bash tools/check-commits.sh "$@" ) >"$O" 2>&1; echo $?; }
expect(){ local want="$1" name="$2" d="$3"; shift 3
  local rc; rc="$(run "$d" "$@")"
  if [[ "$rc" == "$want" ]]; then ok "$name (rc=$rc)"; else no "$name (rc=$rc want=$want)"; sed 's/^/     /' "$O" | head -6; fi; }
says(){ if grep -q -- "$1" "$O"; then ok "$2"; else no "$2"; sed 's/^/     /' "$O" | tail -6; fi; }


# ── cases 1, 2, 6: one fixture, three invocations ───────────────────────────
d="$T/policyal"; setup "$d"
printf '{}' > "$d/docs/design/f08/x.json"; git -C "$d" add -A
git -C "$d" commit -qm "design: updates"            # deliberately non-meaningful subject
bad="$(git -C "$d" rev-parse --short=12 HEAD)"
printf '%s  reviewed exemption, docs/12 §4.2\n' "$bad" >> "$d/tools/commit-hygiene-allowlist.txt"
git -C "$d" add -A; git -C "$d" commit -qm "chore(F08): record the reviewed exemption in the policy"
git -C "$d" tag policy1

expect 0 "1 trusted allowlist honoured under --rules-ref" "$d" \
  --range base0..HEAD --branch feat/F08-x --rules-ref policy1
says 'exempt by the allowlist: 1' "1 exemption counter is 1"

expect 1 "2 branch-local allowlist ignored under --rules-ref" "$d" \
  --range base0..HEAD --branch feat/F08-x --rules-ref base0
says 'exempt by the allowlist: 0' "2 branch-local exemption not applied"

expect 0 "6 working tree allowlist still read without --rules-ref" "$d" \
  --range base0..HEAD --branch feat/F08-x
says 'exempt by the allowlist: 1' "6 worktree exemption counter is 1"

# ── case 3: legacy trusted policy judges instead of aborting ────────────────
d="$T/legacy"; setup "$d"
legacy_policy "$d"; git -C "$d" add -A
git -C "$d" commit -qm "chore(F08): freeze the pre-design policy for the fixture"; git -C "$d" tag legacy
printf '{}' > "$d/docs/design/f08/l.json"; git -C "$d" add -A
git -C "$d" commit -qm "design(F08): add a well-formed design artefact"

expect 1 "3 legacy policy judges the range (exit 1, not an abort)" "$d" \
  --range legacy..HEAD --branch feat/F08-x --rules-ref legacy
says 'message failures       : 1' "3 design subject fails the trusted message rule"
says 'design scope not declared' "3 header records that the trusted policy declares no scope"
says 'predates the design type' "3 diagnostic names the activation dependency"
says 'judged exactly once    : 1' "3 judged exactly once under legacy policy"

# ── case 4: allowlisted design subject cannot escape a missing scope ───────
d="$T/legacyal"; setup "$d"
printf '{}' > "$d/docs/design/f08/al.json"; git -C "$d" add -A
git -C "$d" commit -qm "design(F08): add an allowlisted design artefact"
al="$(git -C "$d" rev-parse --short=12 HEAD)"
legacy_policy "$d"
printf '%s  reviewed exemption\n' "$al" >> "$d/tools/commit-hygiene-allowlist.txt"
git -C "$d" add -A; git -C "$d" commit -qm "chore(F08): record the reviewed exemption"
git -C "$d" tag legacyal

expect 1 "4 allowlisted design subject still refused under a legacy policy" "$d" \
  --range base0..HEAD --branch feat/F08-x --rules-ref legacyal
says 'declares no design scope' "4 refusal names the missing design scope"
says 'design/mode failures   : 1' "4 counted as a design-scope failure"

# ── case 5: accepting design without a scope is refused, not judged ────────
d="$T/noscope"; setup "$d"
no_scope_policy "$d"; git -C "$d" add -A
git -C "$d" commit -qm "chore(F08): install a policy that accepts design without a scope"
git -C "$d" tag noscope
printf '{}' > "$d/docs/design/f08/n.json"; git -C "$d" add -A
git -C "$d" commit -qm "design(F08): add a design artefact"

expect 2 "5 policy accepting design without DESIGN_PATHS refused" "$d" \
  --range noscope..HEAD --branch feat/F08-x --rules-ref noscope
says 'declares no DESIGN_PATHS' "5 refusal names the missing scope declaration"
says 'failing closed' "5 refusal states it fails closed"

printf '\nRESULT: %s passed, %s failed\n' "$PASS" "$FAILN"
[[ "$FAILN" -eq 0 ]]
