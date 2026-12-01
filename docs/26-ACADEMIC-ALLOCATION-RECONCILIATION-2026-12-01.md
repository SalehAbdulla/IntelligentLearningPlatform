# 26 · Academic allocation reconciliation — **PROPOSAL, NOT APPLIED**

> ## Status: prepared · **not built, not submitted, nothing overwritten**
>
> | Field | Value |
> |---|---|
> | **Purpose** | Reconcile the graded Design Document's feature table with the [1 Dec 2026 allocation](02-FEATURE-LIST-OWNERSHIP.md) |
> | **Effective date of the allocation** | 1 December 2026 |
> | **Prepared** | 1 December 2026 |
> | **Applied?** | **NO** — no PDF, DOCX, ZIP or Design Document source was modified, rebuilt or resubmitted |
> | **Authoritative in-repo position** | [doc 02 §2.3](02-FEATURE-LIST-OWNERSHIP.md) |
> | **Full transition record** | [doc 25](25-OWNERSHIP-TRANSITION-2026-12-01.md) |
> | **Decision needed from** | Saleh (team leader) and the team — **not from an agent** |
>
> **This file exists so the discrepancy is written down and a fix is ready, without any academic artefact being
> touched.** Applying it requires an explicit decision because it changes what a marker reads.

---

## 1. The three artefacts, kept distinct

These are **not** the same document and must not be conflated in any conversation with the tutor.

| Artefact | Path | Size / role | Contains an allocation? |
|---|---|---|---|
| **Design Document** | `deliverables/submission/01-Design-Document/` — `.pdf`, `.docx`, `DESIGN-DOCUMENT.md` | **197 pages, 159 figures, 25.1 MB** — the **graded** artefact for Design Document (10%) | **Yes — §7**, per-feature developer + tester |
| **Prototype Submission README (PDF)** — **`Section01 - Group03(4).pdf`** | **submitted separately; not present in this repository** | a **three-page** submission README | **Reported by M3 to contain allocation tables.** ⚠️ **Not inspected here — see the limitation note below** |
| **Bundle guide (Markdown)** | `deliverables/submission/README.md` | a bundle guide, **not** the three-page PDF above | **No** — this Markdown file holds no M-A–M-J table |
| **Submission ZIP** | `deliverables/StudyForge-Submission.zip` | packaged upload | inherits the above |

> **⚠️ LIMITATION — corrected 1 Dec 2026, and the earlier statement is WITHDRAWN.**
> An earlier version of this section asserted that *"no such table exists in that README"* and that *"the only
> per-feature allocation in the graded material is the Design Document §7"*. **Both statements are withdrawn as
> unsupported.** They were based on `grep` of the **Markdown** file `deliverables/submission/README.md` at
> commit `40fd59d3` — **not** of the three-page PDF.
>
> **What is actually known:**
> - The **three-page Prototype Submission README is the PDF `Section01 - Group03(4).pdf`**, supplied by M3, and
>   **M3 reports that it contains team-allocation tables.**
> - **That PDF is not present in this repository and was not available in the environment used for this audit.**
>   `git ls-files` shows no such file; the only PDFs tracked are the root IT8108 template/brief and the Design
>   Document PDF/DOCX.
> - Therefore **no claim is made here about the PDF's exact contents, page positions or table structure.**
>   **The PDF must be supplied before any statement about its contents is asserted.**
>
> **Consequence for `docs/02`:** its original "page 2" provenance note may well be **correct**. It was removed as
> *unverifiable in this repository* — which it is — not as *false*. If the PDF confirms the ten-group table, that
> provenance should be restored and cited to the PDF.

---

## 2. What the graded Design Document currently says — and where it differs

`deliverables/submission/01-Design-Document/DESIGN-DOCUMENT.md` **§7 Feature list**, lines 419–432, plus **§7.1**
for F15:

| F | Doc §7 developer / tester | 1 Dec 2026 developer / tester | Differs? |
|---|---|---|---|
| F01 | M1 / **M5** | M1 / **M3** | tester |
| F02 | M1 / M3 | M1 / M3 | — |
| F03 | M2 / **M1** | M2 / **M4** | tester |
| F04 | **M2** / M4 | M2 / M4 | — |
| F05 | **M2** / **M5** | **M5** / **M1** | **both, inverted** |
| F06 | M3 / **M2** | M3 / **M5** | tester |
| F07 | M3 / **M1** | M3 / **M5** | tester |
| F08 | M4 / **M3** | M4 / **M1** | tester |
| F09 | M4 / M1 | M4 / M1 | — |
| F10 | M4 / **M3** | M4 / **M2** | tester |
| F11 | **M2** / **M4** | M2 / **M3** | tester (developer already matches) |
| F12 | **M4** / M2 | **M5** / M2 | developer |
| F13 | M3 / M5 | M3 / M5 | — |
| F14 | M1 / M3 | M1 / M3 | — |
| F16 | M5 / **M4** | M5 / **M2** | tester |
| F17 | M5 / **M2** | M5 / **M1** | tester |
| F15 | M2 + M3 / M4 | M3 + M2 / M4 | — (same two people, order only) |

**Five features already agree (F02, F04, F09, F13, F14) and F15 agrees in substance. Eleven rows differ** — in
most cases the **tester** column only, but **F05 differs in both columns and F12 in the developer column.**

---

## 3. Proposed replacement for Design Document §7 (developer / tester columns only)

**Nothing else in the document changes** — not the feature names, roles, main tasks, flows, the F15 advanced-feature
section, the mockup tables, the design system or any figure. This is a **two-column correction across 16 rows**.

| ID | Developer (proposed) | Tester (proposed) |
|---|---|---|
| F01 | M1 | **M3** |
| F02 | M1 | M3 |
| F03 | M2 | **M4** |
| F04 | M2 | M4 |
| F05 | **M5** | **M1** |
| F06 | M3 | **M5** |
| F07 | M3 | **M5** |
| F08 | M4 | **M1** |
| F09 | M4 | M1 |
| F10 | M4 | **M2** |
| F11 | M2 | **M3** |
| F12 | **M5** | M2 |
| F13 | M3 | M5 |
| F14 | M1 | M3 |
| F15 | M2 + M3 | M4 |
| F16 | M5 | **M2** |
| F17 | M5 | **M1** |

**If applied, one further sentence needs review:** any prose in the document claiming the grouping is
*"ten groups, two per member as developer"* must be **softened**, because **M1 holds one development group**
(§4.1). §7's legend line *"Nobody tests a feature they developed"* remains true and needs no edit, and §7.1's F15
developer split is unchanged.

---

## 4. Two disclosures the academic text must not omit

1. **Development-group count.** Under 1 Dec 2026, **M1 holds one development group (M-A)** while M2–M5 hold two
   (M2 and M3 sharing M-J). If any marking criterion expects *two development groups per member*, that is
   **not met for M1** and must be raised with the tutor — **not papered over**. Full record:
   [doc 25 §8](25-OWNERSHIP-TRANSITION-2026-12-01.md).
2. **Testing independence.** **M1's two testing groups (M-F, M-H) are not authorship-independent** — he wrote 10 of
   10 F08 commits, 22 F09, 17 F05 and 2 F17. Disclosed in [doc 02 §7.1](02-FEATURE-LIST-OWNERSHIP.md). Whether a
   substitute reviewer is required is **for the tutor and team leader**.

**No tutor approval, academic exemption or approval timestamp is invented in this file.**

---

## 5. How it would be applied, if approved

| Step | Action | Artefact touched |
|---|---|---|
| 1 | Edit `DESIGN-DOCUMENT.md` §7's two columns | the **source** only |
| 2 | `bash tools/build-pdf.sh` | regenerates the PDF |
| 3 | `bash tools/build-docx.sh` | regenerates the DOCX |
| 4 | `bash tools/build-bundle.sh` | rebuilds the submission ZIP |
| 5 | Human re-submission decision | **Saleh**, not an agent |

**Until step 5 happens, the previously submitted PDF/DOCX/ZIP remain the submitted artefacts and are preserved
byte-for-byte.** No rebuild has been performed by this task.

---

## 6. Recommendation

**Do not rebuild close to the 5 Dec 2026 deadline** unless the team decides the discrepancy is material to the
marks. The **question to settle first is §4.1**, because it changes whether a rebuild is worthwhile at all. If the
team decides the submitted document stands, record that decision here — **an explicit decision is better than an
undocumented divergence.**

