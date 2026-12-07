#!/usr/bin/env bash
# check-actions-cost.sh - what GitHub Actions has cost this account this month, by repo.
#
# WHY THIS EXISTS
#   On 1 Dec 2026 the account received a **$19.46** invoice for November, and nothing had warned
#   anyone it was coming. The breakdown, measured after the fact with this script:
#
#       IntelligentLearningPlatform   macOS 3-core   1,246 min   $14.20
#       beyond                        Linux          3,932 min    $5.00
#       IntelligentLearningPlatform   Linux            142 min    $0.26
#
#   A macOS runner bills at ~10x a Linux one ($0.062 vs $0.006 a minute), and this repository is
#   mostly DOCUMENTS - so documentation commits were queueing Mac minutes. That is what
#   `.github/workflows/ios.yml`'s `paths:` filter now prevents.
#
#   It was billed because the repository was PRIVATE for part of November. Standard GitHub-hosted
#   runners are free on PUBLIC repositories, and this repository is public now, so today's bill is
#   $0 for the same work. This script is how anyone can CHECK that rather than trust it.
#
# THE ONE GUARANTEE THIS SCRIPT CANNOT GIVE
#   Only a budget with the hard stop enabled prevents a bill. The API does not expose it, so it is
#   set by hand, once, at **Settings → Billing → Budgets and alerts**:
#
#       Budget type   Product-level
#       Product       Actions
#       Amount        $1                       (worst case $1, not $19.46)
#       "Stop usage when budget limit is reached"   ← MUST be ticked
#
#   Without the tick it is an EMAIL, not a cap. GitHub's own wording: "If you do not select one of
#   these options, you will be notified by email if you exceed your budget, but usage will not be
#   stopped." The stop applies to METERED usage only, so free minutes on a PUBLIC repository do not
#   touch it - which is why CI keeps running at $0 with the budget capping the worst case.
#
# USAGE
#   bash tools/check-actions-cost.sh              # this month
#   bash tools/check-actions-cost.sh --month 11   # a specific month of the current year
#   bash tools/check-actions-cost.sh --quiet      # one verdict line, for scripts
#
# EXIT
#   0 = nothing charged this month   1 = something was charged   2 = cannot ask GitHub
#
# REQUIRES
#   gh, authenticated (`gh auth status`). The billing endpoint needs a token with the `user` scope.

set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2

QUIET=0
MONTH=$(date -u +%-m)
YEAR=$(date -u +%Y)

while [[ $# -gt 0 ]]; do
  case "$1" in
    --quiet) QUIET=1; shift ;;
    --month) MONTH="${2:?--month needs a number}"; shift 2 ;;
    --year)  YEAR="${2:?--year needs a number}"; shift 2 ;;
    *) echo "usage: bash tools/check-actions-cost.sh [--month N] [--year N] [--quiet]" >&2; exit 2 ;;
  esac
done

command -v gh >/dev/null 2>&1 || { echo "✗ gh is not installed"; exit 2; }
gh auth status >/dev/null 2>&1 || { echo "✗ gh is not authenticated (gh auth login)"; exit 2; }

USER_LOGIN=$(gh api /user --jq .login 2>/dev/null) || { echo "✗ cannot read the authenticated user"; exit 2; }

JSON=$(gh api "/users/${USER_LOGIN}/settings/billing/usage?year=${YEAR}&month=${MONTH}" 2>/dev/null) || {
  echo "✗ GitHub refused the billing request."
  echo "  The usage endpoint needs a token with the 'user' scope: gh auth refresh -s user"
  exit 2
}

printf '%s' "$JSON" | python3 -c '
import json, sys, collections

data = json.load(sys.stdin)
items = [i for i in data.get("usageItems", []) if i["unitType"] == "Minutes"]

by = collections.defaultdict(lambda: [0.0, 0.0, 0.0])
for i in items:
    row = by[(i["repositoryName"], i["sku"])]
    row[0] += i["quantity"]
    row[1] += i["grossAmount"]
    row[2] += i["netAmount"]

total_due = sum(i["netAmount"] for i in items)
total_minutes = sum(i["quantity"] for i in items)

quiet = len(sys.argv) > 1 and sys.argv[1] == "quiet"

if not quiet:
    print(f"{len(items)} billable line(s), {total_minutes:,.0f} runner-minutes")
    print("{0:34} {1:22} {2:>9} {3:>8}".format("repo", "runner", "minutes", "due"))
    for (repo, sku), (q, gross, due) in sorted(by.items(), key=lambda kv: -kv[1][2]):
        print(f"{repo[:34]:34} {sku:22} {q:9,.0f} {due:8.2f}")

if total_due > 0.004:
    print(f"VERDICT: ${total_due:,.2f} WILL BE BILLED this month - see the spending limit note in this script")
    sys.exit(1)
print(f"VERDICT: nothing billed this month (${total_due:,.2f} due)")
sys.exit(0)
' $([[ $QUIET -eq 1 ]] && echo quiet)
