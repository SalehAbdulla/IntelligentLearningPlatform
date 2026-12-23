"""Keep the report's commit count and section cross-references in step with the repository."""

import argparse
import pathlib
import re

# The report's count line is plain text ("NNN commits of work"), not the Sprint 1 markup this
# script used to look for, so match the Sprint-1 patterns AND that line. If neither is present the
# script says so and does not write, rather than silently reporting a count it did not apply.
SPRINT1 = r'<b>(\d+)</b><span>commits this sprint</span>'
SPRINT1_COVER = r', \d+ commits, clean tree, pushed'
SPRINT1_ALL = r'All \d+ commits in one link:'
COUNT_LINE = r'(\d+) commits of work'


def current_sprint() -> int:
    dirs = sorted(pathlib.Path("research/submissions").glob("sprint-*-*"))
    if not dirs:
        raise SystemExit("no research/submissions/sprint-*-* directory")
    # By the sprint number, not the name, so sprint-10 sorts after sprint-9.
    return max(int(d.name.split("-")[1]) for d in dirs)


def main() -> None:
    parser = argparse.ArgumentParser(description="Sync a report's commit count to the repo.")
    parser.add_argument("--sprint", type=int, default=None, help="sprint number (default: the highest)")
    args = parser.parse_args()

    n = args.sprint if args.sprint is not None else current_sprint()
    matches = sorted(pathlib.Path("research/submissions").glob(f"sprint-{n}-*/report.html"))
    if not matches:
        raise SystemExit(f"no report.html for sprint {n}")
    p = matches[0]

    # The number the report must match is the one in evidence/commits.txt — the same line
    # check-sprint-pack.sh compares against. Recomputing from merge-base(develop, HEAD) would
    # count 663 (everything since the branch diverged), not this sprint's range.
    evidence = p.parent / "evidence" / "commits.txt"
    if not evidence.exists():
        raise SystemExit(f"no {evidence} - run tools/build-sprint-evidence.py first")
    m = re.search(r"^# (\d+) commits", evidence.read_text(), flags=re.M)
    if not m:
        raise SystemExit(f"cannot read the count from {evidence}")
    count = int(m.group(1))

    s = p.read_text()
    patterns = [SPRINT1, SPRINT1_COVER, SPRINT1_ALL, COUNT_LINE]
    if not any(re.search(pattern, s) for pattern in patterns):
        raise SystemExit(f"no count line matched in {p} - nothing written")

    s = re.sub(SPRINT1, lambda m: f'<b>{count}</b><span>commits this sprint</span>', s)
    s = re.sub(SPRINT1_COVER, f", {count} commits, clean tree, pushed", s)
    s = re.sub(SPRINT1_ALL, f"All {count} commits in one link:", s)
    s = re.sub(COUNT_LINE, f"{count} commits of work", s)

    p.write_text(s)
    print(f"commit count set to {count} in {p}")


if __name__ == "__main__":
    main()
