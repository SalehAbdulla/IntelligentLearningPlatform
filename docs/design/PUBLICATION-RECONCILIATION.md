# Publication reconciliation — exact counts

Baseline `HEAD 1bb9a86d` on `feat/ios-native-polish`, **0 ahead / 0 behind** `origin`: the remote already contains
every tracked file, so *"already on GitHub"* and *"needs no commit"* are the same set.

| Quantity | Value | Note |
|---|---|---|
| Modified tracked documents | **39** | on the remote, changed here -> need commits |
| New documents | **12** | absent from the remote -> need commits |
| **Documents requiring commits** | **51** | this is the "46" |
| New design assets | **351** | this is the "354", all untracked |
| **Total paths requiring commits** | **402** | this is the "400" |
| Documents scanned for dependency analysis | 65 | includes **14** unchanged tracked files |
| Unchanged tracked documents | 14 | **need no commit** - source of the "64" confusion |
| Assets cited by the documents | 351 | required by the instructions themselves |
| Assets cited by no document | 0 | manifest-referenced; needed for manifest integrity |
| **Minimum independent package** | **402** | documents + assets their text actually cites |
| Manifest-referenced files | 524 | 262 PNG + 262 spec = 524 |

## Why the numbers disagreed

- **46** = documents needing commits - correct.
- **64** = documents *scanned*; 14 are unchanged and already on the remote, so treating them as commits was wrong.
- **354** = design assets - correct.
- **364** = 64 + 300 cited assets: it mixed scanned-but-unchanged documents with cited assets, so it is neither a
  commit count nor a minimum package.
- **400** = 51 + 351 - the real publication set.

## Dependency closure against the remote

Every path exists locally and is either absent from the remote (new) or differs from it (modified). No referenced
file is missing. Only three repository references are unresolvable - the `1070:4` trio, documented in
`ANNOTATION-1070-4-CORRECTION.md`, excluded from blocking publication.

**Minimum package:** 402 paths - `docs/design/_fresh/MINIMUM-PACKAGE.txt`.
**Full package:** 402 paths - `docs/design/_fresh/PUBLICATION-PATHS.txt`.
The 0 uncited assets are required for `DESIGN-MANIFEST.json` integrity, so publish them in the same
package unless reviewers accept a temporarily unverifiable manifest.

<!-- FINAL-GATE -->
## Live-synchronization status — what this package does NOT claim

**No claim of complete live Figma synchronization.** Local SHA-256 values prove that local files match local records;
they prove nothing about the live file.

| Frame | Status |
|---|---|
| **H06 `85:1094`** (`DARK_78_Coach_QuizMe_Voice_Tasbeeh`) | **UNVERIFIED.** Manifest marks it `CHANGED` / `replace`. A local SHA-256 was recomputed from the existing PNG during an earlier pass — that repaired manifest arithmetic and is **not** live verification. The PNG must be **re-exported and structurally compared** before it is trusted. Live re-read failed twice this session (`Invalid fileKey argument`, RPC `-32602`) |
| All other pre-existing frames (235 legacy references) | **Parity unverified** in this pass: not re-extracted, not re-exported |
| 27 frames added 2026-11-29 | Verified at extraction: 27/27, all coverage checks passed, PNG integrity confirmed by decode |

**Four F09 group-creation references** (`950:137`, `2057:470`, `2057:575`, `2084:440`) remain explicitly **missing
specification** and block nothing else. `946:30` is **UNRESOLVED** (its F16 assignment was refuted) and out of scope.

## Excluded from this package

| Excluded | Reason |
|---|---|
| `docs/design/_fresh/` (scripts, ledger, checkpoint, logs, `MINIMUM-PACKAGE.txt`, `PUBLICATION-PATHS.txt`) | scratch |
| 27 root-level PNGs (`a2.png`, `a_ach.png`, `a_dash.png`, `a_subj.png`, …) | stray exports, not in any manifest entry |
| `nul` | Windows device artifact |
| `*.bak`, `*.log`, `__pycache__`, `*.pyc` | build and backup debris |
| No MCP token, no `~/.mcp-auth` content | credentials never enter the repository |

## Commit plan — ordering and messages

**402 commits, one path per commit, no blanket staging.** Ordering matters in one direction only: assets before the
documents that describe them, and the manifest last.

| Phase | Paths | Commit message form |
|---|---|---|
| 1 · assets | 351 (351 separate commits) | `design(f03): add TEST_f03_rename-validation-harness-dark-2403-2 PNG` / `design(f03): add spec DARK-185-…__946-30` |
| 2 · documents | 50 (one per document) | `docs(handover): reconcile F08 §15 with verified evidence` · `docs(design): record deferred-reference status` |
| 3 · manifest **last** | 1 | `docs(design): index 262 references — 27 supplementary, usageClass axes` |

**Dependency order inside phase 2:** feature handovers after the mapping (`docs/SWIFT-FILE-MAPPING.md`), the mapping
after the manifest data it cites, member entry points after their handovers, and
`PUBLICATION-RECONCILIATION.md` / `DEFERRED-REFERENCES-RESOLUTION.md` last of the documents so they describe the
final state.

**Exception, stated rather than hidden:** PNG and JSON are never combined. `DESIGN-MANIFEST.json` is the only file
whose correctness depends on files in an earlier commit, which is why it is ordered last rather than bundled.

**No artificial commits.** A commit exists only where a file genuinely changes; nothing is split to inflate counts.
