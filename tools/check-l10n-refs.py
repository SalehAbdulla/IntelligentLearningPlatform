#!/usr/bin/env python3
"""check-l10n-refs.py - every `L10n.<member>` used in code must exist in the enum.

WHY THIS EXISTS
    On 29 Nov 2026 a detached build of `develop` failed with
    `type 'L10n' has no member 'summaryLanguageArabic'`, and a second time with
    `coachLevelArabic`. Both files had been committed referencing localisation keys
    that were never declared, so the repository had not built from a clean checkout
    for weeks - and nobody noticed, because every working copy quietly deleted the
    offending line locally. A green test run proves the working directory, not the repo.

    `check-strings.py` validates the .strings catalogue against itself. This validates
    the SWIFT side against the enum, which is the half that was untested.

WHAT IT CHECKS
    Reads every tracked .swift file at HEAD (the committed tree, which is what CI and a
    fresh clone build) and reports any `L10n.<member>` the enum does not declare.

USAGE
    python3 tools/check-l10n-refs.py            # verify HEAD, exit 1 on a missing member
    python3 tools/check-l10n-refs.py --worktree # check the files on disk instead
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENUM = "ios/StudyForge/StudyForge/Core/Localisation/L10n.swift"

# Not enum members: the protocol requirement on `CaseIterable`, and matches that are
# really prose (`L10n.swift`) or a single-letter placeholder in a doc comment.
IGNORED = {"allCases", "swift"}


def git(*args: str) -> bytes:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, check=True).stdout


def read_at_head(path: str) -> str:
    return git("show", f"HEAD:{path}").decode("utf-8", errors="replace")


def main() -> int:
    use_worktree = "--worktree" in sys.argv

    declared = set(
        re.findall(
            r"^\s*case\s+(\w+)\s*=",
            (ROOT / ENUM).read_text(errors="replace") if use_worktree else read_at_head(ENUM),
            re.M,
        )
    )
    if not declared:
        print("FAIL: could not read any case from L10n.swift - has it moved?")
        return 2

    tracked = [
        path
        for path in git("ls-files", "*.swift").decode().split()
        if "/StudyForgeTests/" not in path  # the test target asserts parity itself
    ]

    missing: dict[str, set[str]] = {}
    for path in tracked:
        if not use_worktree and path == ENUM:
            continue
        text = (ROOT / path).read_text(errors="replace") if use_worktree else read_at_head(path)
        for member in re.findall(r"\bL10n\.([A-Za-z_]\w*)", text):
            if member in declared or member in IGNORED or len(member) < 2:
                continue
            missing.setdefault(member, set()).add(path)

    scope = "working tree" if use_worktree else "HEAD (the committed tree)"
    print(f"check-l10n-refs.py - {scope}")
    print(f"  declared L10n cases : {len(declared)}")
    print(f"  swift files scanned : {len(tracked)}")

    if not missing:
        print("\nVERDICT: every L10n reference resolves")
        return 0

    print(f"\nFAIL: {len(missing)} reference(s) to keys the enum does not declare:")
    for member in sorted(missing):
        files = ", ".join(sorted(missing[member])[:3])
        print(f"  L10n.{member}")
        print(f"      {files}")
    print("\nFix: declare the case in L10n.swift AND add the key to every .strings catalogue,")
    print("     or remove the reference. Do not leave HEAD unbuildable again (docs/21 section 2.3).")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
