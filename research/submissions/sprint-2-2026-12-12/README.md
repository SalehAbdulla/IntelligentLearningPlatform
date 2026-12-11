# Sprint 2 submission — Saleh Abdulla (202300540)

> **Due: Saturday 12 December 2026, 23:59** — Moodle upload **and** the in-person assessment.
> Missing either half scores 0 for this sprint.

**Status: evidence being collected.** This directory exists now so that evidence is collected *as the
sprint happens* rather than reconstructed from memory on 11 December — which is exactly what the
individual sprint mark is designed to catch.

## What has to be in here by 12 Dec

| File | State |
|---|---|
| `assets/` | ✅ **4 figures**: the library cloud badge, A02, A02's second slide, A07 |
| `evidence/commits.txt` | ✅ **128 commits of work**, anchored at the Sprint 1 boundary (`7a6a7051`), each with a GitHub URL |
| `evidence/files-changed.txt` | ✅ **15 created, 52 modified**, each with a blob URL |
| `evidence/tests.txt` | ✅ **1075 tests in 153 suites**, the summary line plus the suites this sprint touched |
| `evidence/firestore-read.txt` | ✅ real `materials`/`users` documents as the server sees them |
| `evidence/deployed-rules.txt` | ✅ deployed rules match the repo |
| `evidence/cloudinary-delivery.txt` | ✅ **A5 recorded as broken**: two stored PDFs return `401 deny or ACL failure` |
| `report.html` / `.css` / `.js` | ✅ written; 8 sections, 10 pages, 3 figures |
| `sprint-2-contribution-saleh-abdulla-202300540.pdf` | ✅ **built, 10 pages** — `bash tools/build-sprint-pdf.sh sprint-2`, verified with `bash tools/check-sprint-pack.sh 2` |

Regenerate the first five:

```bash
python3 tools/build-sprint-evidence.py --sprint 2      # commits + files, from git
node tools/check-deployed-rules.js > research/submissions/sprint-2-2026-12-12/evidence/deployed-rules.txt
cd backend && GOOGLE_APPLICATION_CREDENTIALS="$HOME/.studyforge/serviceAccountKey.json" \
  node scripts/verify-writes.mjs > ../research/submissions/sprint-2-2026-12-12/evidence/firestore-read.txt
```

## What Sprint 2's report should be able to claim

Only claim what is true on 12 December. The intended shape, from [doc 25](../../../docs/25-MASTER-TODOLIST.md):

- the remaining Firestore collections, in dependency order, each with a mapper test and a rules test;
- the core loop running on an **erased** simulator, twice;
- the library showing which materials are in the cloud, and opening a remote one;
- the integration work: teammates' branches reviewed, tested and merged, with the counts before and after;
- an honest §7 listing anything cut, with the reason.

## Landed so far this sprint (10 Dec)

| Change | Tests | Where it is provable |
|---|---|---|
| A05 collects **first and last name**, not one string; `users/{uid}` gains both halves | +5 in `Person name` | `PersonName.swift`, `PersonNameTests` |
| Registration refuses an **invented email domain** (`ggg@gg.com`) while keeping `ac.uk`/`co.uk` valid | +7 in `Auth input validation` | `AuthInput.emailProblem(_:)` |
| The library **badges a material whose copy is in the cloud**, and says it to VoiceOver | +4 in `Material library (C08)` | `MaterialLibraryViewModel.accessibilityLabel(for:)` |

## Known gap, recorded rather than hidden

**A5 — Cloudinary delivers a stored PDF as `401 deny or ACL failure`.** The badge is honest (the copy
was uploaded), but *opening* a remote material cannot work until the account allows PDF/ZIP delivery.
The Admin API does not expose that switch. Evidence: `evidence/cloudinary-delivery.txt`.

## Rebuild

```bash
bash tools/build-sprint-pdf.sh sprint-2
```

The build refuses to write a PDF under three pages, so a half-empty scaffold cannot be submitted by
accident.

## Before uploading

- [ ] `bash tools/check-sprint-pack.sh 2` prints **"uploadable"**. It checks the PDF is newer than
      its sources, that no placeholder survived into it, that every figure reached it, and that the
      numbers in the report still match the evidence.
- [ ] Open the PDF and read the cover: the date must be today, not the word "building".
- [ ] Upload to Moodle before **Sat 12 Dec 2026, 23:59**, and keep the confirmation.
- [ ] Before the in-person session: `bash tools/run-ios.sh`. Never straight after
      `xcodebuild test` — a test run leaves the simulator with an UNSIGNED app and sign-in fails
      with `SecItemCopyMatching -34018`.
