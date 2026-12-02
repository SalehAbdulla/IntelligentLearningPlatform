"""Keep the report's commit count and section cross-references in step with the repository."""

import pathlib
import subprocess

p = pathlib.Path("research/submissions/sprint-1-2026-12-05/report.html")
s = p.read_text()

base = subprocess.check_output(["git", "merge-base", "develop", "HEAD"], text=True).strip()
count = len(
    subprocess.check_output(
        ["git", "log", "--no-merges", "--format=%h", f"{base}..HEAD"], text=True
    ).splitlines()
)

s = s.replace('<b>63</b><span>commits this sprint</span>', f'<b>{count}</b><span>commits this sprint</span>')
s = s.replace("— 63 commits, clean tree, pushed", f"— {count} commits, clean tree, pushed")
s = s.replace("section 8 lists what I can defend live", "section 9 lists what I can defend live")

p.write_text(s)
print(f"commit count set to {count}")
