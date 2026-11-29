# Deferred references — resolution and status (2026-11-29)

**Correction.** The previous version called F09 the only sprint-affecting gap while marking other rows
sprint-affecting. That was contradictory. The axes are now separate — and **classification is not verification**:
these frames were deferred because they were never extracted, so **no design specification exists for any of them**.

| Axis | Meaning |
|---|---|
| Classified | owning feature proposed from frame name, authorship and handover text |
| Spec available | whether `sf.designspec/4` exists — **no for all twelve** |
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

