"""Keep the report's commit count and section cross-references in step with the repository."""

import pathlib
import re
import subprocess

p = pathlib.Path("research/submissions/sprint-1-2026-12-05/report.html")
s = p.read_text()

base = subprocess.check_output(["git", "merge-base", "develop", "HEAD"], text=True).strip()
count = len(
    subprocess.check_output(
        ["git", "log", "--no-merges", "--format=%h", f"{base}..HEAD"], text=True
    ).splitlines()
)

s = re.sub(r'<b>\d+</b><span>commits this sprint</span>', f'<b>{count}</b><span>commits this sprint</span>', s)
# The document is dash-free by request, so the cover reads ", 68 commits, clean tree, pushed".
s = re.sub(r', \d+ commits, clean tree, pushed', f', {count} commits, clean tree, pushed', s)
s = re.sub(r'All \d+ commits in one link:', f'All {count} commits in one link:', s)
s = s.replace("section 8 lists what I can defend live", "section 9 lists what I can defend live")

p.write_text(s)
print(f"commit count set to {count}")
