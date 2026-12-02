#!/usr/bin/env python3
"""Regenerate the Sprint 1 evidence files with real GitHub links.

The tutor's brief asks for "links to your commits" and "the files you created or changed".
`git log` with stash records leaks WIP entries, so this script builds the list from
`merge-base(develop, HEAD)..HEAD` with `--no-merges`, and pairs every item with a URL that
resolves on the pushed branch.
"""

import pathlib
import subprocess

REPO = "https://github.com/SalehAbdulla/IntelligentLearningPlatform"
BRANCH = "feat/F02-firestore-data-layer"
OUT = pathlib.Path("research/submissions/sprint-1-2026-12-05/evidence")


def run(*args):
    return subprocess.check_output(list(args), text=True)


def main():
    base = run("git", "merge-base", "develop", "HEAD").strip()
    head = run("git", "rev-parse", "HEAD").strip()

    commits = run(
        "git", "log", "--no-merges", "--format=%h|%ad|%s", "--date=short", f"{base}..HEAD"
    ).splitlines()
    diff = run("git", "diff", "--name-status", f"{base}..HEAD").splitlines()

    lines = [
        "# Sprint 1 commits - Saleh Abdulla (202300540)",
        f"# branch {BRANCH}, base {base[:8]} .. {head[:8]}",
        f"# {len(commits)} commits. Each is followed by its GitHub URL.",
        "",
    ]
    for row in commits:
        sha, date, subject = row.split("|", 2)
        lines.append(f"{sha}  {date}  {subject}")
        lines.append(f"    {REPO}/commit/{sha}")
    (OUT / "commits.txt").write_text("\n".join(lines) + "\n")

    added = [d.split("\t", 1)[1] for d in diff if d.startswith("A")]
    modified = [d.split("\t", 1)[1] for d in diff if d.startswith("M")]

    lines = [
        "# Files created or changed in Sprint 1 - Saleh Abdulla (202300540)",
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
    (OUT / "files-changed.txt").write_text("\n".join(lines) + "\n")

    print(f"commits={len(commits)} created={len(added)} modified={len(modified)}")


if __name__ == "__main__":
    main()
