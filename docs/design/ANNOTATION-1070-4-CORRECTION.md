# Figma annotation `1070:4` — correction record

**Status: correction text approved and prepared. NOT applied — no write access to Figma from this repository.**

## The defect

Annotation node `1070:4` cites three repository references that do not exist in this repository, in any branch:

| Cited | Actual state |
|---|---|
| `docs/19-PROTOTYPE-FINAL-SPRINT-PLAN.md` | absent — `docs/19-FEATURE-MVVM-HANDOVER.md` exists, unrelated subject |
| `tools/figma-state-audit.js` | absent |
| `tools/figma-hig-audit.js` | absent |

Verified by scanning every backticked path in all 62 documentation files: these three are the only genuinely dangling
repository references (remaining hits are glob patterns such as `docs/design/f02/*.png`, which are not paths).

## Exact replacement text (to be pasted verbatim into `1070:4`)

```
Earlier audit references (historical, obsolete)
- docs/19-PROTOTYPE-FINAL-SPRINT-PLAN.md  — does not exist in this repository (historical)
- tools/figma-state-audit.js              — does not exist in this repository (historical)
- tools/figma-hig-audit.js                — does not exist in this repository (historical)
Current authority: docs/design/DESIGN-MANIFEST.json, docs/design/TRACEABILITY-INDEX.md,
docs/03-SCREEN-INVENTORY.md. No replacement path is implied or invented.
```

## Why it was not applied

`tools/figma-cli.js` exposes read-only MCP operations (inventory, node read, script evaluation, export); it has no
document or node mutation call, and no Figma write credential exists here. Editing the annotation would require a
capability this repository does not have; inventing replacement paths instead would create a false statement, which
the approved scope explicitly forbids.

**Action owner:** whoever holds Figma edit rights on `uzTHnydXGeZSmIm5k2cLv` pastes the block above into `1070:4`,
preserving the frame and its design structure. No other change to that frame is authorized.
