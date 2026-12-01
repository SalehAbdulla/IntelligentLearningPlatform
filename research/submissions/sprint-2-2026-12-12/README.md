# Sprint 2 submission — Saleh Abdulla (202300540)

> **Due: Saturday 12 December 2026, 23:59** — Moodle upload **and** the in-person assessment.
> Missing either half scores 0 for this sprint.

**Status: scaffold.** This directory exists now so that evidence is collected *as the sprint happens*
rather than reconstructed from memory on 11 December — which is exactly what the individual sprint mark
is designed to catch.

## What has to be in here by 12 Dec

| File | State |
|---|---|
| `assets/` | ⬜ screenshots of the work: each new collection in Firestore, the library showing cloud state, and the core loop on a clean install |
| `evidence/` | ⬜ `commits.txt`, `tests.txt`, `firestore-read.txt`, `deployed-rules.txt` — refreshed, not copied |
| `report.html` / `.css` / `.js` | ⬜ copy Sprint 1's three files and replace the content; the CSS and JS need no changes |
| `sprint-2-contribution-saleh-abdulla-202300540.pdf` | ⬜ built with `bash tools/build-sprint-pdf.sh sprint-2` |

## What Sprint 2's report should be able to claim

Only claim what is true on 12 December. The intended shape, from [doc 25](../../../docs/25-MASTER-TODOLIST.md):

- the remaining Firestore collections, in dependency order, each with a mapper test and a rules test;
- the core loop running on an **erased** simulator, twice;
- the library showing which materials are in the cloud, and opening a remote one;
- the integration work: teammates' branches reviewed, tested and merged, with the counts before and after;
- an honest §7 listing anything cut, with the reason.

## Rebuild

```bash
bash tools/build-sprint-pdf.sh sprint-2
```

The build refuses to write a PDF under three pages, so a half-empty scaffold cannot be submitted by
accident.
