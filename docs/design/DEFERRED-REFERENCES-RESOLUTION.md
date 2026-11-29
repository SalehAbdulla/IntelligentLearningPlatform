# Deferred references — resolution and status (2026-11-29)

**Correction.** The previous version called F09 the only sprint-affecting gap while marking other rows
sprint-affecting. That was contradictory. The axes are now separate — and **classification is not verification**:
these frames were deferred because they were never extracted, so **no design specification exists for any of them**.

| Axis | Meaning |
|---|---|
| Classified | owning feature proposed from frame name, authorship and handover text |
| Spec available | whether a **published** `sf.designspec/4` exists — **no for all twelve**; twelve matching
**untracked** drafts do exist locally (see the Package 3 audit below) |
| Implementation required | whether code must be written for the state shown |
| Sprint-critical | whether 5 December deliverables are blocked without it |
| Later work | correct owner, not needed before 5 December |
| Unverified | mapping is name-based, not confirmed against the live frame |

| Node | Frame | Proposed owner | Evidence | Classified | Spec | Impl. required | Sprint-critical | Status |
|---|---|---|---|---|---|---|---|---|

| `950:137` | `DARK_180_Group_Create` | F09 | name + authorship | yes | **no** | yes | yes | UNVERIFIED |
| `2057:470` | `DARK_180b_Group_Create_Group` | F09 | name + authorship | yes | **no** | yes | yes | UNVERIFIED |
| `2057:575` | `DARK_180c_Group_Create_WhoCanJoin` | F09 | name + authorship | yes | **no** | yes | yes | UNVERIFIED |
| `2084:440` | `DARK_180d_Group_Create_Course` | F09 | name + authorship | yes | **no** | yes | yes | UNVERIFIED |
| `950:251` | `DARK_183_Recall_SessionSummary` | F17 | name + handover text | yes | **no** | yes | yes | UNVERIFIED |
| `946:2` | `DARK_184_AI_Disclaimer_Sheet` | F15 | name + handover text | yes | **no** | yes | yes | UNVERIFIED |
| `85:311` | `DARK_134_Error_Server_Retry` | shared F03/F04/F05 | handover retry text | yes | **no** | yes | no | UNVERIFIED |
| `2055:433` | `DARK_189_Terms_Sheet` | F01 | name + F01 legal sheet | yes | **no** | yes | yes | UNVERIFIED |
| `2055:465` | `DARK_190_Privacy_Sheet` | F01 | name + F01 privacy step | yes | **no** | yes | yes | UNVERIFIED |
| `952:84` | `DARK_188_DesignOnly_Legend` | design-only | name says DesignOnly | yes | **no** | n/a | no | NOT A SCREEN |
| `85:3090` | `DARK_138_Accessibility_LargeText_Example` | design-only | name says Example | yes | **no** | n/a | no | SPECIMEN |
| `946:30` | `DARK_185_ReportWrongContent_Sheet` | UNRESOLVED | F16 claim refuted | NO | **no** | no | unknown | UNVERIFIED |

## Refuted mapping — `946:30` `DARK_185_ReportWrongContent_Sheet`

Previously assigned to **F16**. **Withdrawn.** F16 already documents its report-message sheet as **`181` —
`DARK_181_GroupChat_ReportMessage` @ `950:184`** (message preview, four reason rows; F16 handover §8 and §113).
A second, differently named `ReportWrongContent` sheet is therefore **not** the chat report screen and its owner is
**undetermined**. Recorded `UNRESOLVED` until extracted. **Implement nothing against it.**

## What actually blocks 5 December

1. **Four F09 group-creation frames** — sprint-critical, implementation required, **specification missing**. They stay
   marked *missing specification* until extracted. F09 proceeds meanwhile on I08/I09/I10.
2. Everything else is **not** a blocker: the design-only pair are not screens, `946:30` is unresolved and out of scope,
   and the remaining states belong to features that already have extracted references to build from.

**No task id was invented.** `docs/23` stays preserved as proposals — not activated, approved or authoritative.
## Package 3 audit — the 19 untracked specification drafts (2026-11-29)

Nineteen structurally valid `sf.designspec/4` documents exist **untracked** under
`docs/design/_fresh/specifications/` (extracted 2026-11-28). They were audited against this table and against
`docs/design/DESIGN-MANIFEST.json`. **An untracked draft is not evidence**, and publishing any of them is a separate
decision that also needs its PNG, a manifest entry and owner sign-off.

| Disposition | Nodes |
|---|---|
| **Deferred here — drafts exist for all 12** | `946:2` `946:30` `950:137` `950:251` `952:84` `2057:470` `2057:575` `2084:440` `85:2511` `85:3090` `2055:433` `2055:465` |
| **Rejected family (D29/D30) — must not be published** | `359:2` `359:54` `359:106` `359:157` `359:294` |
| **Already published — F03 supplementary states** | `946:66` (`D03b` delete confirmation), `946:88` (`D05b` rename sheet) |

**Correction to the row above.** The claim "no design specification exists for any of them" is true for the
repository and false for this machine: all twelve deferred nodes have a valid draft. The published-state claim stands —
none is tracked, indexed or verifiable against the manifest.

**`DARK-157` (`359:106`) is not a publication candidate.** It sits in the manifest's `rejected` array with the reason
"reachable only from the rejected…" flow, so its draft belongs to the rejected family. Any earlier note that treated it
as publishable is superseded by this line.

**`DARK-188` (`952:84`) and `DARK-138` (`85:3090`)** are design-only specimens, not screens; their drafts do not
change that classification.

**`946:66` and `946:88` are not drafts awaiting a decision — they are published.** F03 handover §24 ("Supplementary
states recovered") records them as `D03b` and `D05b`, with a tracked PNG
(`docs/design/f03/D03b_summary-delete-confirm_dark_946-66.png`, `D05b_summary-rename-sheet_dark_946-88.png`), a tracked
`sf.designspec/4` (`docs/design/specifications/f03/DARK-186…__946-66.json`, `DARK-187…__946-88.json`), a manifest entry
under F03 `supplementary`, and status **PENDING_REVIEW**. `docs/design/README.md` records the move: "DEFERRED 12 … was
14; `946:88` and `946:66` moved to F03 supplementary on 2026-11-29".

Their untracked copies under `_fresh/specifications/` are **stale drafts**: they are not byte-identical to the tracked
specifications (sha256 differs for both), so they are redundant and must not be published over the tracked files.

**Prototype verification is a different axis from specification publication.** For these two frames the prototype
evidence is *partial*: each frame's own wiring returns to an F03 screen, which is what justifies the F03 mapping, but
`D05b`'s **Cancel** and `D03b`'s **Delete** "are drawn but carry no prototype" wiring, and the post-delete destination
is unverified (F03 §24.2, §305, §323). Publication state and prototype completeness therefore disagree for these two
nodes, and neither substitutes for the other.

**Other members' drafts** (`2055:433`, `2055:465`, `85:2511` and the M4/M5 sets) are recorded here for completeness
only. Their authorship is preserved and no ownership is claimed by M3.

**Blocked on live access — in this environment only.** None of these drafts has been re-read against Figma in this
package because **Cline has no Figma credentials here** (no token, no CLI session). That is a statement about this
tool's access, **not** about the team's other Figma access: a maintainer — or another tool with its own authorisation,
such as ChatGPT's separate Figma access — may well be able to verify these frames. Frame identity in this document is
therefore **as extracted on 2026-11-28**, not re-verified today, and every live check in the Package 3 report stays
open until someone with access performs it.


## Manifest count repair (same date)

The manifest's per-feature `counts` were stale for **F08, F09 and F11**: `counts.references` and `counts.variant`
disagreed with the feature's own `screens[]` array (F08 8/1 vs 17/6, F09 10/1 vs 12/3, F11 11/1 vs 21/11;
supplementary corrected to 4 for F08). The arrays and `totals.references` (262) were already correct; only those three
count blocks were repaired, and `counts.references` now equals the number of non-`design-only` screens, which is the
definition the other fourteen features already followed. `design-only` entries stay outside the count by design.
