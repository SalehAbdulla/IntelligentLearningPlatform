#!/usr/bin/env bash
# Executed regression harness for the candidate checker/helper. Isolated temp fixtures only.
set -uo pipefail
# fail-fast fixture construction: a failed git command must abort the run, not shrink a fixture
bcommit(){ git -C "$1" add -A >/dev/null 2>&1 && git -C "$1" commit -q -m "$2" || { echo "FIXTURE BUILD FAILED: $2 in $1" >&2; exit 1; }; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"; CHK="$REPO/tools/check-commits.sh"; HLP="$REPO/tools/commit.sh"
PASS=0; FAILN=0; O="$HERE/.out"
ok(){ PASS=$((PASS+1)); printf 'ok   %s\n' "$*"; }
no(){ FAILN=$((FAILN+1)); printf 'FAIL %s\n' "$*"; }
setup(){
  local d="$1"; rm -rf "$d"; mkdir -p "$d"; git -C "$d" init -q -b feat/F08-x
  git -C "$d" config user.name "Tasbeeh Saeed"; git -C "$d" config user.email "202305409@student.polytechnic.bh"
  mkdir -p "$d/tools" "$d/docs/design/f08" "$d/ios/App"
  cp "$CHK" "$d/tools/check-commits.sh"; cp "$HLP" "$d/tools/commit.sh"
  printf 'Tasbeeh Saeed <202305409@student.polytechnic.bh> <202305409@student.polytechnic.bh>\n' > "$d/.mailmap"
  : > "$d/tools/commit-hygiene-allowlist.txt"
  printf 'x\n' > "$d/ios/App/A.swift"; git -C "$d" add -A; git -C "$d" commit -qm "feat(F08): seed the fixture repository"
  git -C "$d" tag base0
}
run(){ local d="$1"; shift; ( cd "$d" && bash tools/check-commits.sh "$@" ) >"$O" 2>&1; echo $?; }
expect(){ local want="$1" name="$2" d="$3"; shift 3
  local rc; rc="$(run "$d" "$@")"
  if [[ "$rc" == "$want" ]]; then ok "$name (rc=$rc)"; else no "$name (rc=$rc want=$want)"; sed 's/^/     /' "$O" | head -6; fi; }
expect_says(){ local pat="$1" name="$2"; if grep -q -- "$pat" "$O"; then ok "$name"; else no "$name"; sed 's/^/     /' "$O" | tail -6; fi; }
hlp(){ local d="$1"; shift; ( cd "$d" && bash tools/commit.sh "$@" ); }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT   # isolated per run: concurrent runs must not share fixtures

for t in feat fix test docs ci refactor chore style perf; do
  d="$T/t_$t"; setup "$d"; printf '{}' > "$d/docs/design/f08/n.json"
  hlp "$d" docs/design/f08/n.json "$t(F08): exercise the $t type" >/dev/null 2>&1
  expect 0 "type $t accepted" "$d" --range base0..HEAD --branch feat/F08-x
done

# D-1 (approved 2026-11-29): `ci` is a supported type. The published commit `8a7d58bf`
# used exactly this shape, so the shape itself is exercised, not only the bare type.
d="$T/t_ci_ios"; setup "$d"; mkdir -p "$d/.github/workflows"
printf 'name: x\n' > "$d/.github/workflows/ios.yml"
hlp "$d" .github/workflows/ios.yml "ci(ios): build and test every batch on a macOS runner" >"$O" 2>&1
[[ $? -eq 0 ]] && ok "helper accepts a ci(ios) commit (rc=0)" || { no "helper refused a ci(ios) commit"; sed 's/^/     /' "$O" | head -3; }
expect 0 "checker accepts a ci(ios) commit" "$d" --range base0..HEAD --branch feat/F08-x

# adding one type must not open the vocabulary: an unlisted type stays a message failure
d="$T/t_build"; setup "$d"; mkdir -p "$d/.github/workflows"
printf 'name: x\n' > "$d/.github/workflows/ios.yml"
hlp "$d" .github/workflows/ios.yml "build(ios): compile the app for every configuration" >"$O" 2>&1
[[ $? -eq 1 ]] && ok "helper refuses an unlisted type (rc=1)" || no "helper accepted an unlisted type"
d="$T/c_build"; setup "$d"; mkdir -p "$d/.github/workflows"
printf 'name: x\n' > "$d/.github/workflows/ios.yml"; git -C "$d" add -A
git -C "$d" commit -qm "build(ios): compile the app for every configuration"
expect 1 "checker rejects an unlisted type" "$d" --range base0..HEAD --branch feat/F08-x
expect_says 'message failures       : 1' "unlisted type counted as a message failure"

d="$T/d_ok"; setup "$d"; printf '{}' > "$d/docs/design/f08/ok.json"
hlp "$d" docs/design/f08/ok.json "design(F08): add folder detail specification" >/dev/null 2>&1
expect 0 "valid design commit" "$d" --range base0..HEAD --branch feat/F08-x

d="$T/d_bad"; setup "$d"; printf '{}' > "$d/docs/design/f08/ok.json"
hlp "$d" docs/design/f08/ok.json "design: updates" >"$O" 2>&1
[[ $? -eq 1 ]] && ok "helper refuses banned word in design subject (rc=1)" || no "helper accepted banned-word subject"

d="$T/d_code"; setup "$d"; printf 'x\n' > "$d/ios/App/B.swift"
hlp "$d" ios/App/B.swift "design(F08): add a view for the folder list" >"$O" 2>&1
[[ $? -eq 1 ]] && ok "helper refuses code path as design (rc=1)" || no "helper accepted code path as design"

d="$T/c_code"; setup "$d"; printf 'x\n' > "$d/ios/App/B.swift"; git -C "$d" add -A
git -C "$d" commit -qm "design(F08): add a view for the folder list"
expect 1 "checker flags code disguised as design" "$d" --range base0..HEAD --branch feat/F08-x
expect_says 'design-scope' "checker names design-scope"

d="$T/sp"; setup "$d"; git -C "$d" config core.autocrlf false
printf '{}\n' > "$d/docs/design/f08/a b.json"
hlp "$d" "docs/design/f08/a b.json" "design(F08): add a spaced artefact name" >"$O" 2>&1
rc=$?
before_n="$(git -C "$d" rev-list --count base0..HEAD)"
if [[ $rc -eq 0 ]] && [[ "$before_n" -eq 1 ]] && git -C "$d" ls-tree -r --name-only HEAD | grep -qx 'docs/design/f08/a b.json'; then
  ok "helper accepts a spaced design path (rc=0, one new commit, correct path)"
else
  no "spaced design path: rc=$rc commits=$before_n $(tail -1 "$O" | cut -c1-60)"
fi
d="$T/e"; setup "$d"; git -C "$d" config core.autocrlf false
printf '{}\n' > "$d/docs/design/f08/e.json"
git -C "$d" add -A >/dev/null 2>&1; git -C "$d" commit -qm "design(F08): add the artefact that will not change"
staged_before="$(git -C "$d" diff --cached --name-only | wc -l | tr -d ' ')"
commits_before="$(git -C "$d" rev-list --count base0..HEAD)"
head_before="$(git -C "$d" rev-parse HEAD)"
( cd "$d" && bash tools/commit.sh docs/design/f08/e.json "design(F08): nothing at all changes here" ) >"$O" 2>&1
rc=$?
staged_after="$(git -C "$d" diff --cached --name-only | wc -l | tr -d ' ')"
head_after="$(git -C "$d" rev-parse HEAD)"
if [[ "$staged_before" -eq 0 ]] && [[ "$staged_after" -eq 0 ]] && [[ $rc -eq 1 ]] \
   && grep -qi "empty commit cannot be a design commit" "$O" && [[ "$head_before" == "$head_after" ]] \
   && [[ "$commits_before" -eq 1 ]] && [[ "$(git -C "$d" rev-list --count base0..HEAD)" -eq "$commits_before" ]]; then
  ok "empty design commit refused with its own diagnostic (rc=1, HEAD unchanged)"
else
  no "empty design: rc=$rc staged=$staged_before/$staged_after head=$(git -C "$d" rev-parse --short HEAD) msg=$(head -1 "$O" | cut -c1-60)"
fi
d="$T/id"; setup "$d"; printf '{}' > "$d/docs/design/f08/i.json"; git -C "$d" add -A
git -C "$d" -c user.email="someone@gmail.com" commit -qm "design(F08): add an artefact under a personal address"
expect 1 "identity failure detected" "$d" --range base0..HEAD --branch feat/F08-x
expect_says 'identity failures      : 1' "identity counter is 1"

d="$T/id2"; setup "$d"; printf '{}' > "$d/docs/design/f08/i.json"; git -C "$d" add -A
git -C "$d" -c user.email="x@gmail.com" commit -qm "updates"
expect 1 "identity+message both fail" "$d" --range base0..HEAD --branch feat/F08-x
if grep -q 'identity failures      : 1' "$O" && grep -q 'message failures       : 1' "$O"; then ok "failures aggregated independently"; else no "failures not independent"; fi

d="$T/al"; setup "$d"; printf '{}' > "$d/docs/design/f08/al.json"; git -C "$d" add -A
git -C "$d" commit -qm "design: updates"
printf '%s  fixture legacy subject\n' "$(git -C "$d" rev-parse --short=12 HEAD)" >> "$d/tools/commit-hygiene-allowlist.txt"
expect 0 "allowlist exemption honoured" "$d" --range base0..HEAD --branch feat/F08-x
expect_says 'exempt by the allowlist: 1' "exempt counter is 1"


# SUITE_FAST=1 is an explicit, self-labelling opt-in for a quick affected-case run: it skips
# ONLY the three fixtures that build 199/201/205 commits, prints SKIP lines for them, and is
# never used by CI or by the documented full-regression command (docs/12 §4.4, Command 1).
FAST="${SUITE_FAST:-0}"
if [[ "$FAST" == "1" ]]; then SIZES=(0 1); else SIZES=(0 1 199 201); fi
for n in "${SIZES[@]}"; do
  d="$T/n$n"; setup "$d"
  for ((k=0;k<n;k++)); do printf '{}' > "$d/docs/design/f08/n$k.json"
    git -C "$d" add -A >/dev/null 2>&1
    git -C "$d" commit -qm "design(F08): add artefact number $k" || echo "BUILD-FAIL k=$k" >&2
  done
  built="$(git -C "$d" rev-list --count base0..HEAD)"
  [[ "$built" -eq "$n" ]] || no "fixture built $built commits, wanted $n"
  expect 0 "range of $n commits judged" "$d" --range base0..HEAD --branch feat/F08-x
  expect_says "commits checked        : $n" "range of $n reports $n checked"
  expect_says "judged exactly once    : $n" "range of $n judged exactly once"
  [[ "$n" -gt 200 ]] && expect_says 'batch 1/2' "range of $n split into 2 batches"
done

if [[ "$FAST" == "1" ]]; then
  printf 'SKIP range sizes 199 and 201 (SUITE_FAST=1) — not a pass, not counted\n'
else
  for n in 199 201; do
    d="$T/n$n"; setup "$d"
    for ((k=0;k<n;k++)); do printf '{}' > "$d/docs/design/f08/n$k.json"
      git -C "$d" add -A >/dev/null 2>&1
      git -C "$d" commit -qm "design(F08): add artefact number $k" || echo "BUILD-FAIL k=$k" >&2
    done
    built="$(git -C "$d" rev-list --count base0..HEAD)"
    [[ "$built" -eq "$n" ]] || no "fixture built $built commits, wanted $n"
    expect 0 "range of $n commits judged" "$d" --range base0..HEAD --branch feat/F08-x
    expect_says "commits checked        : $n" "range of $n reports $n checked"
    expect_says "judged exactly once    : $n" "range of $n judged exactly once"
    [[ "$n" -gt 200 ]] && expect_says 'batch 1/2' "range of $n split into 2 batches"
  done
fi

d="$T/rn"; setup "$d"; mkdir -p "$d/docs/design/f08" "$d/docs/design/f09"
printf 'a\n' > "$d/docs/design/f08/old.json"; git -C "$d" add -A
git -C "$d" commit -qm "design(F08): add the artefact before the rename"
git -C "$d" mv docs/design/f08/old.json docs/design/f09/new.json
git -C "$d" commit -qm "design(F08): move the artefact between design folders"
expect 0 "rename permitted-to-permitted" "$d" --range base0..HEAD --branch feat/F08-x

d="$T/rn2"; setup "$d"
printf 'a\n' > "$d/ios/App/art.json"; git -C "$d" add -A
git -C "$d" commit -qm "feat(F08): add a code-adjacent json"
git -C "$d" mv ios/App/art.json docs/design/f08/moved.json
git -C "$d" commit -qm "design(F08): move the artwork into the design tree"
expect 1 "rename prohibited-to-permitted rejected" "$d" --range base0..HEAD --branch feat/F08-x
expect_says 'design-scope' "rename violation names design-scope"

d="$T/sym"; setup "$d"
# A REAL 120000 entry, written through the index with plumbing. `ln -s` is unusable here:
# where core.symlinks=false it fails and the old `|| printf` fallback created an ordinary
# 100644 file, so the case failed for a reason that had nothing to do with the checker.
# Same technique as tools/tests/object-mode.test.sh.
sym_oid="$(printf './A.swift\n' | git -C "$d" hash-object -w --stdin)"
git -C "$d" update-index --add --cacheinfo "120000,$sym_oid,docs/design/f08/link.png" >/dev/null 2>&1
[[ "$(git -C "$d" ls-files -s docs/design/f08/link.png | awk '{print $1}')" == "120000" ]] \
  && ok "fixture really carries 120000 at docs/design/f08/link.png" \
  || no "symlink fixture index mode is not 120000"
git -C "$d" commit -qm "design(F08): add a linked artefact"
expect 1 "symlink object type (120000) rejected" "$d" --range base0..HEAD --branch feat/F08-x
expect_says 'prohibited object type: 120000' "object-type violation reported"

d="$T/em"; setup "$d"
git -C "$d" commit -q --allow-empty -m "design(F08): nothing at all changes here"
expect 1 "empty design commit rejected by checker" "$d" --range base0..HEAD --branch feat/F08-x
expect_says 'design-scope' "empty commit names design-scope"

if [[ "$FAST" == "1" ]]; then
  printf 'SKIP middle-batch failure fixture (205 commits, SUITE_FAST=1) — not a pass\n'
else
  d="$T/bp"; setup "$d"
  for k in $(seq 0 204); do printf '{}' > "$d/docs/design/f08/b$k.json"; git -C "$d" add -A >/dev/null 2>&1
    if [[ "$k" -eq 100 ]]; then git -C "$d" commit -qm "design: updates"; else git -C "$d" commit -qm "design(F08): add artefact b$k"; fi
  done
  expect 1 "failure in the middle batch fails the run" "$d" --range base0..HEAD --branch feat/F08-x
  expect_says 'batches                : 2 (1 failed)' "middle-batch failure counted"
fi

d="$T/lane"; setup "$d"; printf '{}' > "$d/docs/design/f08/l.json"
git -C "$d" add -A; git -C "$d" commit -qm "design(F08): add an artefact for the lane probe"
expect 0 "lane SKIPPED without a member" "$d" --range base0..HEAD --branch feat/F08-x
expect_says 'lane                   : SKIPPED' "lane reported as SKIPPED not PASS"

d="$T/ep"; setup "$d"; printf '{}' > "$d/docs/design/f08/a.json"; git -C "$d" add -A
# origin/develop must exist and EQUAL the judged base, otherwise the rules-ref case below
# would trip on "origin/develop missing" and pass for the wrong reason.
git -C "$d" update-ref refs/remotes/origin/develop "$(git -C "$d" rev-parse base0)"
git -C "$d" commit -qm "design(F08): add the first artefact"
mid="$(git -C "$d" rev-parse HEAD)"
printf '{}' > "$d/docs/design/f08/b.json"; git -C "$d" add -A
git -C "$d" commit -qm "design(F08): add the second artefact"
expect 2 "mismatched expect-head refused" "$d" --range base0..HEAD --branch feat/F08-x --expect-head "$mid"
expect_says 'range ends at' "diagnostic names the endpoint"
expect 2 "wrong event base refused" "$d" --range base0..HEAD --branch feat/F08-x --expect-base-sha 0000000000000000000000000000000000000000
expect 2 "rules-ref must equal judged base" "$d" --range base0..HEAD --branch feat/F08-x --expect-base-ref develop --rules-ref HEAD
expect_says 'rules-ref' "the refusal names the rules ref"
expect 2 "missing --range refused" "$d" --branch feat/F08-x

# Contract, docs/12 §4.2: `--expect-base-ref` requires the judged base to BE origin/<ref>.
# An advanced base is therefore refused on purpose — a range based on a stale base cannot be
# judged against rules it was never written for, and CI always fetches the base immediately
# before judging, so equality holds there by construction. This assertion used to demand
# acceptance (rc=0); it demanded the opposite of the implemented and documented contract.
d="$T/div"; setup "$d"; printf '{}' > "$d/docs/design/f08/d.json"; git -C "$d" add -A
git -C "$d" commit -qm "design(F08): add an artefact on the feature branch"
git -C "$d" update-ref refs/remotes/origin/develop "$(git -C "$d" rev-parse base0)"
cur="$(git -C "$d" rev-parse --abbrev-ref HEAD)"
git -C "$d" checkout -q -b advanced; printf 'y\n' > "$d/ios/App/C.swift"; git -C "$d" add -A
git -C "$d" commit -qm "feat(F08): advance the base branch"
git -C "$d" update-ref refs/remotes/origin/develop HEAD; git -C "$d" checkout -q "$cur"
expect 2 "base older than origin/develop refused" "$d" --range base0..HEAD --branch feat/F08-x --expect-base-ref develop
expect_says 'is not origin/develop' "refusal names the moved base"

# the accepted half of the contract: the judged base IS origin/<ref>
d="$T/divok"; setup "$d"; printf '{}' > "$d/docs/design/f08/d.json"; git -C "$d" add -A
git -C "$d" commit -qm "design(F08): add an artefact on the feature branch"
git -C "$d" update-ref refs/remotes/origin/develop "$(git -C "$d" rev-parse base0)"
expect 0 "base equal to origin/develop accepted" "$d" --range base0..HEAD --branch feat/F08-x --expect-base-ref develop

d="$T/sw"; setup "$d"
printf 'z\n' > "$d/docs/design/f08/from-code.swift"; git -C "$d" add -A
git -C "$d" commit -qm "design(F08): move the artwork into the design tree"
expect 1 "swift file under docs/design rejected" "$d" --range base0..HEAD --branch feat/F08-x
expect_says 'design-scope' "swift under design names design-scope"


d="$T/hook"; setup "$d"
printf '#!/bin/sh\nexit 1\n' > "$d/.git/hooks/pre-commit"; chmod +x "$d/.git/hooks/pre-commit" 2>/dev/null
printf '{}\n' > "$d/docs/design/f08/hook.json"
( cd "$d" && bash tools/commit.sh docs/design/f08/hook.json "design(F08): add an artefact while a hook refuses" ) >"$O" 2>&1
rc=$?
if [[ $rc -ne 0 ]] && grep -qi "git commit failed" "$O" \
   && [[ "$(git -C "$d" rev-list --count HEAD)" == "1" ]] && ! grep -q "✓" "$O"; then
  ok "commit-hook failure reported, HEAD unchanged, no false success (rc=$rc)"
else
  no "hook failure case: rc=$rc commits=$(git -C "$d" rev-list --count HEAD) msg=$(head -1 "$O" | cut -c1-60)"
fi

printf '\nRESULT: %s passed, %s failed\n' "$PASS" "$FAILN"
[[ "$FAILN" -eq 0 ]]

