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
}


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

    label = f"Sprint {args.sprint}"
    lines = [
        f"# {label} commits - Saleh Abdulla (202300540)",
        f"# branch {BRANCH}, base {base[:8]} ({anchor}) .. {head[:8]}",
        f"# {len(commits)} commits. Each is followed by its GitHub URL.",
        "",
    ]
    for row in commits:
        sha, date, subject = row.split("|", 2)
        lines.append(f"{sha}  {date}  {subject}")
        lines.append(f"    {REPO}/commit/{sha}")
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

    print(f"{label}: commits={len(commits)} created={len(added)} modified={len(modified)}")
    print(f"  written to {out}")


if __name__ == "__main__":
    main()
