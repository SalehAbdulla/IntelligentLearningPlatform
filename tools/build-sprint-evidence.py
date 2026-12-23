#!/usr/bin/env python3
"""Regenerate a sprint's evidence files with real GitHub links.

The tutor's brief asks for "links to your commits" and "the files you created or changed".
`git log` with stash records leaks WIP entries, so this script builds the list from a base
commit up to HEAD with `--no-merges`, and pairs every item with a URL that resolves on the
pushed branch.

USAGE
    python3 tools/build-sprint-evidence.py                 # Sprint 1 (the original behaviour)
    python3 tools/build-sprint-evidence.py --sprint 2      # Sprint 2
    python3 tools/build-sprint-evidence.py --sprint 2 --since 2026-12-06

WHY --since EXISTS
    Sprint 1's range was `merge-base(develop, HEAD)..HEAD`, which was right when the sprint was
    the whole branch. Sprint 2 continues on the SAME branch, so that range would re-claim every
    Sprint 1 commit - inflating the count and, worse, claiming work the Sprint 1 document already
    submitted. `--since` anchors the range at the first commit of the sprint instead, and the
    header states which base was used so the number can be checked.

EXIT
    0 = both files written   2 = unknown sprint, or an empty range (a silent empty evidence file
    is the failure mode worth refusing)
"""

import argparse
import pathlib
import subprocess

REPO = "https://github.com/SalehAbdulla/IntelligentLearningPlatform"
BRANCH = "feat/F02-firestore-data-layer"

SPRINTS = {
    1: {"dir": "research/submissions/sprint-1-2026-12-05/evidence", "since": None},
    # The commit that closed Sprint 1. Sprint 2's range starts after it.
    2: {"dir": "research/submissions/sprint-2-2026-12-12/evidence", "since": "2026-12-06"},
    # Sprint 2 closed on 13 Dec 2026 (last bookkeeping commit 5a63e493); Sprint 3's range starts
    # after it. No in-person assessment for Sprint 3 - graded on the Moodle document only.
    3: {"dir": "research/submissions/sprint-3-2026-12-19/evidence", "since": "2026-12-14"},
    # Sprint 3 closed on 19 Dec 2026 (its HEAD 1cba77ee); Sprint 4's range starts the day after.
    # The due date is TBC (docs/goal - submission date not yet announced), so SPRINT_DUE has none.
    4: {"dir": "research/submissions/sprint-4-2026-12-23/evidence", "since": "2026-12-20"},
}

# The date a sprint's submission is due, shown in the evidence header so a reader can tell which
# sprint a file belongs to without opening its directory.
SPRINT_DUE = {1: "2026-12-05", 2: "2026-12-12", 3: "2026-12-19"}


def run(*args):
    return subprocess.check_output(list(args), text=True)


def main():
    parser = argparse.ArgumentParser(description="Regenerate a sprint's evidence files.")
    parser.add_argument("--sprint", type=int, default=1, choices=sorted(SPRINTS))
    parser.add_argument(
        "--since",
        default=None,
        help="anchor the range at the first commit on/after this date (default: the sprint's own)",
    )
    args = parser.parse_args()

    sprint = SPRINTS[args.sprint]
    since = args.since or sprint["since"]
    out = pathlib.Path(sprint["dir"])
    out.mkdir(parents=True, exist_ok=True)

    head = run("git", "rev-parse", "HEAD").strip()

    if since:
        base = run("git", "rev-list", "-1", f"--before={since} 00:00", "HEAD").strip()
        anchor = f"first commit before {since}"
    else:
        base = run("git", "merge-base", "develop", "HEAD").strip()
        anchor = "merge-base(develop, HEAD)"

    commits = run(
        "git", "log", "--no-merges", "--format=%h|%ad|%s", "--date=short", f"{base}..HEAD"
    ).splitlines()
    if not commits:
        raise SystemExit(
            f"refusing to write empty evidence: {base[:8]}..{head[:8]} contains no commits"
        )
    diff = run("git", "diff", "--name-status", f"{base}..HEAD").splitlines()

    # ── Contribution commits vs bookkeeping ──────────────────────────────────
    # Regenerating this evidence and rebuilding the report are commits too, and they are not work
    # on the app. Counting them has a nastier consequence than inflation: the count changes every
    # time the evidence is refreshed, so any number quoted in the report is stale one commit later.
    # So a commit whose every changed path lives inside this sprint's submission directory is
    # listed separately and NOT counted. The rule is by path, not by message, so a real code commit
    # cannot escape the count by being described as documentation.
    submission_prefix = f"research/submissions/sprint-{args.sprint}-"

    # The submission directory is also excluded from the file lists, for the same reason its commits
    # are excluded from the count: writing the report is not work on the app, and counting its files
    # would make the "created / modified" figures move every time the evidence is refreshed.
    diff = [d for d in diff if not d.split("\t", 1)[-1].startswith(submission_prefix)]

    def touched_paths(sha):
        return run("git", "show", "--pretty=format:", "--name-only", sha).splitlines()

    contribution, bookkeeping = [], []
    for row in commits:
        sha = row.split("|", 1)[0]
        paths = [p for p in touched_paths(sha) if p.strip()]
        if paths and all(p.startswith(submission_prefix) for p in paths):
            bookkeeping.append(row)
        else:
            contribution.append(row)

    label = f"Sprint {args.sprint}"
    due = SPRINT_DUE.get(args.sprint, "")
    due_note = f" - due {due}" if due else ""
    lines = [
        f"# {label} commits - Saleh Abdulla (202300540){due_note}",
        f"# branch {BRANCH}, base {base[:8]} ({anchor}) .. {head[:8]}",
        f"# {len(contribution)} commits. Each is followed by its GitHub URL.",
        f"# {len(bookkeeping)} further commits only touched this submission directory and are listed",
        f"#   at the end, uncounted: refreshing the evidence must not change the number it reports.",
        "",
    ]
    for row in contribution:
        sha, date, subject = row.split("|", 2)
        lines.append(f"{sha}  {date}  {subject}")
        lines.append(f"    {REPO}/commit/{sha}")
    if bookkeeping:
        lines.append("")
        lines.append("BOOKKEEPING (not counted as contribution)")
        for row in bookkeeping:
            sha, date, subject = row.split("|", 2)
            lines.append(f"{sha}  {date}  {subject}")
    (out / "commits.txt").write_text("\n".join(lines) + "\n")

    added = [d.split("\t", 1)[1] for d in diff if d.startswith("A")]
    modified = [d.split("\t", 1)[1] for d in diff if d.startswith("M")]

    lines = [
        f"# Files created or changed in {label} - Saleh Abdulla (202300540)",
        f"# {len(added)} created, {len(modified)} modified, against base {base[:8]}",
        "",
        "CREATED",
    ]
    for path in added:
        lines.append(f"  {path}")
        lines.append(f"    {REPO}/blob/{BRANCH}/{path}")
    lines.append("")
    lines.append("MODIFIED")
    for path in modified:
        lines.append(f"  {path}")
        lines.append(f"    {REPO}/blob/{BRANCH}/{path}")
    (out / "files-changed.txt").write_text("\n".join(lines) + "\n")

    print(f"{label}: commits={len(contribution)} (+{len(bookkeeping)} bookkeeping) created={len(added)} modified={len(modified)}")
    print(f"  written to {out}")


if __name__ == "__main__":
    main()
