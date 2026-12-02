# Sprint 1 submission — Saleh Abdulla (202300540)

> **Due: Saturday 5 December 2026, 23:59** — Moodle upload **and** the in-person assessment.
> Missing either half scores 0 for this sprint.

This is the **assessed** Sprint 1 submission. It is deliberately separate from
`research/sprints/sprint-1/`, which holds the older *internal* logs — same word, different purpose.

## Contents

| File | What it is |
|---|---|
| `report.html` | the report as source; the content lives here, not in the PDF |
| `report.css` | print-first stylesheet: A4, page breaks, no dark backgrounds |
| `report.js` | generation date, figure numbers, tick counts — nothing that can print blank |
| `assets/` | four screenshots from the iPhone 17 simulator |
| `evidence/` | `commits.txt`, `tests.txt`, `firestore-read.txt`, `deployed-rules.txt` |
| `sprint-1-contribution-saleh-abdulla-202300540.pdf` | the built submission (10 pages) |

## Rebuild

```bash
bash tools/build-sprint-pdf.sh sprint-1
```

Stamps the generation date, prints with a running header and page numbers, and **verifies the page
count from the PDF itself**; it refuses to emit a shell under three pages.

## Before uploading

- [ ] **Group name filled in** on the report cover (`data-fill="group"` — one word edit in `report.html`)
- [ ] Re-run `python3 tools/build-sprint-evidence.py` so commit and file links match the final tree
- [ ] **Re-run the gates**, one line each:
      `xcodebuild … test` (the suite) · `python3 tools/verify-docs.py` · `python3 tools/check-strings.py`
      · `python3 tools/check-l10n-refs.py` · `node tools/check-deployed-rules.js` ·
      `( cd backend && node scripts/verify-writes.mjs ) > evidence/firestore-read.txt`
      ⚠️ After the suite the simulator holds an **unsigned** app — sign-in fails until you run
      `bash tools/run-ios.sh`. Tests on one simulator, demo on another.
- [ ] Screenshots still match the app
- [ ] Rebuild the PDF and **open it**
- [ ] Upload the PDF to Moodle
- [ ] For the in-person session: clone the branch yourself, `bash tools/run-ios.sh`, and rehearse the
      three stories in `docs/26 §8.2`
- [ ] Read §8 aloud: the two features below must be explainable without notes
- [ ] Upload before 23:59 and keep the confirmation

## The two features I will defend

1. **F02 cloud media (D29)** — why a media host instead of Firebase Storage, why the client holds an
   unsigned preset and never the API secret, and why an upload can never fail an import.
2. **F02 Firestore (D34)** — the mapper/store/protocol pattern, why the mapper imports no Firebase, and
   why the text is flagged rather than truncated at the 1 MiB boundary.

## Known gap

`materials` is the only collection in Firestore so far; a reinstall still loses summaries, decks,
quizzes and plans. Order and estimate: [doc 25 §2.2](../../../docs/25-MASTER-TODOLIST.md).
