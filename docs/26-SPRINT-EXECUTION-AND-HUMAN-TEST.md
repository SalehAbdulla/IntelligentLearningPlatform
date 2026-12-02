# 26 · Sprint execution: what I do, what only you can do, and the time it takes

**Status:** living document · created 1 Dec 2026
**Read with:** [`25-MASTER-TODOLIST.md`](25-MASTER-TODOLIST.md) (the task list), [`21-FINAL-SPRINT-PLAN.md`](21-FINAL-SPRINT-PLAN.md) (the gates), [`24-TEAM-INTEGRATION-STATUS.md`](24-TEAM-INTEGRATION-STATUS.md) (whose code is where).

Four sprints are assessed. Each is **submitted** (Moodle) *and* **defended in person**; missing either
half scores 0 for that sprint. This document splits every sprint into three columns — **mine**,
**yours**, and **ours** — and gives the *minutes of human testing* each sprint needs, so the time gets
booked instead of discovered the night before.

---

## 1. Why there is a human half at all

A green suite proves the **repository**. It cannot prove the **deployment**. Every defect found in this
project so far lived in the half a unit test cannot reach:

| Defect | Would a test have caught it? | Who caught it |
|---|---|---|
| Deployed rules stale since 30 Sep (profile writes denied) | No — the repo's rules were correct | A human tapping Save |
| Offline banner lying while the network worked | No — `NWPathMonitor` was genuinely unsatisfied | A human reading the screen |
| Cache-only "no document" read as "no profile" | No — the code was doing what it said | A human who had already finished the wizard |
| Unsigned test install → sign-in fails | No — signing is not in the test target | A human signing in |

So the human half is not ceremony. It is the only place those four bugs are visible, and it is what the
in-person assessment actually probes.

---

## 2. What only you can do

1. **Real authentication** — create an account, open the verification email, sign in on a device.
2. **Firebase console / Cloudinary dashboard** — read a document, create the unsigned preset. I verify
   through the Admin SDK, which needs a key only you hold.
3. **Push notifications** — need a real device or an interactive simulator prompt.
4. **Camera, photo picker, files app** — need a human finger.
5. **Two-device sync** — the point of "summaries sync" needs two devices, or a simulator plus a wiped one.
6. **Judgement calls** — copy, tone, what to show, what to admit as a limitation.
7. **The in-person defence**, the Moodle upload, and the push to `origin`.

Everything else — code, tests, docs, evidence, PDFs — is mine.

---

## 3. The time budget, per sprint

Minutes are **focused** time with the simulator in front of you. "Reserve" is what to put in a calendar,
including switching cost. Estimates assume the app is already built and signed.

| Sprint | Human testing | Reserve | New work vs. re-running a known script |
|---|---|---|---|
| **1** (due 5 Dec) | **~60 min** | **90 min** | 25 min first-time (console, Cloudinary preset), 35 min re-runnable |
| **2** (due 12 Dec) | **~75 min** | **2 h** | 40 min new surfaces, 35 min regression |
| **3** (TBC) | **~90 min** | **2 h** | depends which collections land |
| **4** (TBC) | **~120 min** | **3 h** | full core loop twice from an erased simulator, then as the demo |

**Rule of thumb:** *each new synced collection costs about 15 minutes of human time* — one import, one
relaunch, one look at the console, one second device.


---

## 4. Sprint 1 — due Sat 5 Dec 2026, 23:59

### Mine (done)

- Repo hygiene: 537 uncommitted entries → 0, without reverting real work (token-equality proof).
- **F02 cloud media**: `MediaStorageService` port, Cloudinary implementation, best-effort upload that
  can never fail an import, `Material.storagePath`/`isInCloud`, threaded through three screens. 17 tests.
- **F02 Firestore data layer**: `MaterialFirestoreMapper` (8 tests, incl. the 700 KB / 1 MiB boundary),
  `FirestoreMaterialStore` behind the unchanged protocol, wired in `AppContainer.live()`.
- **Four production defects** found and fixed (rules drift, offline banner, profile cache, signing).
- **Tools + CI**: doc integrity, string catalogue, L10n references, rules drift, live write verification,
  signed-build check, PDF build.
- **Submission package**: 10-page PDF, 4 screenshots, evidence files, pre-upload checklist.

### Yours (~60 min)

| # | Task | Min | Done when |
|---|---|---|---|
| 1 | `bash tools/run-ios.sh`, sign in as `student@studyforge.test` | 5 | Home opens, **no** wizard, no red banner |
| 2 | Import a **text** material | 10 | Row appears **and** `materials` in the console has `ownerUid`, `textHash` |
| 3 | Create the Cloudinary **unsigned** preset `studyforge_unsigned` | 10 | Re-import a PDF and the cloud badge appears |
| 4 | New account → wizard → **Back** | 5 | Step 1 returns with the answer kept |
| 5 | Re-capture the 4 screenshots if anything looks different | 10 | Files in `assets/` match the app |
| 6 | `bash tools/build-sprint-pdf.sh sprint-1`, then **open the PDF** | 10 | Cover date right, 10 pages, figures legible |
| 7 | Upload to Moodle | 5 | Confirmation on screen |
| 8 | Rehearse the two features out loud | 5 | You can say *why* `addSnapshotListener`, not Realtime DB |

> **P2 is HELD, deliberately (decided 1 Dec).** The unsigned preset does not exist yet, so
> `CLOUDINARY_UPLOAD_PRESET` is commented out in `.env.local`. With it unset,
> `MediaCloudConfiguration.isConfigured` is false and `ImportMaterialViewModel` skips the upload entirely
> (`guard media.isConfigured else { return nil }`) — no network call, no added delay, and the import still
> succeeds locally. **Nothing else changes when the preset arrives:** un-comment one line, relaunch, and
> the cloud badge starts appearing. Until then **task 3 above is not part of the test script**, and "a PDF
> import shows no cloud badge" is expected, documented behaviour — state it as a known limitation rather
> than reporting it as a defect.

### Ours (same day)

Push `develop` (P1). Until then nothing since 7 Nov exists anywhere but this machine — the largest risk
to *all four* sprints, because a lost laptop loses the evidence.

---

## 5. Sprint 2 — due Sat 12 Dec 2026, 23:59

### Mine

| Item | State |
|---|---|
| `summaries` mapper + store + 12 tests + container wiring | ✅ **done 1 Dec** — "only summaries sync" is now true in code |
| `decks` / `cards` mapper + store + 11 tests + card reconcile + 4 rules tests | ✅ **done 1 Dec** — the subcollection case |
| `quizzes` mapper + store + 11 tests + append-only attempts + 3 rules tests | ✅ **done 1 Dec** — rules decide the three-collection shape |
| `studyPlans` mapper + store + 11 tests + session reconcile + 3 rules tests | ✅ **done 1 Dec** — M3's reminder decorator stays **outside** (`inner: planStorage`) |
| `folders`, `groups`, `progress`, `notifications`, `courses` | ⬜ next |
| A3: cloud badge + open-from-cloud in the library | ⬜ |

### Yours (~75 min)

| # | Task | Min | Done when |
|---|---|---|---|
| 1 | Generate and **save** a summary on device A | 10 | `summaries` has a document with `materialId` + `pageNumbers` |
| 2 | Open the app on device B, same account | 10 | The summary is there — the sprint's headline |
| 3 | Delete it on B, relaunch A | 5 | Gone on both (a delete, not a hide) |
| 4 | Sprint 1 regression: import text + PDF, wizard Back | 15 | Still green |
| 5 | One deck, one quiz, one study plan | 15 | Each survives a relaunch |
| 6 | Rebuild the PDF, upload | 10 | Confirmed |
| 7 | Rehearse the sync story | 10 | You can explain what does *not* sync, and why |

---

## 6. Sprints 3 and 4 — dates TBC

| Sprint | Theme | Mine | Your human test |
|---|---|---|---|
| **3** | **Realtime + tutor side** | F09 live quiz (`addSnapshotListener`), F16 chat, F08 folder activity, listener cleanup, offline queue | ~90 min: two simulators side by side, answer on one, watch the other |
| **4** | **Hardening + demo** | G5 (erased simulator, cold start, airplane mode), accessibility pass, `demo-v1` tag | ~120 min: the whole core loop **twice** from an erased simulator, then once as the demo |

When the dates arrive, the only edits are two cells in `25 §0` and one directory per sprint.

---

## 7. When a sprint counts as done

---

## 8. The tutor's submission spec, mapped to where each item lives

From the tutor's 2 Dec email. **Both halves are graded: the Moodle document and the in-person
explanation. Missing either costs at least 50% of the sprint.** The work explained must match the work
submitted.

### 8.1 The document (one per student, per sprint)

| # | Required | Where it is satisfied | Check |
|---|---|---|---|
| 1 | Name, student ID, **group**, **sprint number** | Report cover: `Student`, `Student ID`, `Group`, `Sprint 1 of 4` | ⚠️ **group name still to be filled** |
| 2 | Tasks/goals for the week, to be completed | §1 "Goals I set for this week, and where each one stands" (7 goals, status + landing place) | ✅ |
| 3 | Features or screens worked on, and what each does *at this point* | §2 "The features and screens I worked on, and what each does now" | ✅ |
| 4 | Screenshots of the running app | §4 "The app, running" — 4 figures in `assets/`, captured with `xcrun simctl io booted screenshot` | ✅ |
| 5 | Files created or changed (views, view models, models, services) | §7 table + `evidence/files-changed.txt` (**40 created, 24 modified**, each with a GitHub URL) | ✅ |
| 6 | **Links to your commits** in the group repo | §7 commit table + `evidence/commits.txt` (63 commits, each with a `/commit/<sha>` URL) + one `compare` link for all 63 | ✅ |
| 7 | How the work connects to the rest of the group's app | §6 "How this work connects to the rest of the group's app" — per-teammate table | ✅ |
| 8 | PDF named and ready to upload | `sprint-1-contribution-saleh-abdulla-202300540.pdf`, rebuilt by `bash tools/build-sprint-pdf.sh sprint-1` | ✅ |

Regenerate items 5 and 6 at any time with `python3 tools/build-sprint-evidence.py` — they are derived from
git, never typed, so they cannot drift from the repository.

### 8.2 The in-person explanation (first session of the following week)

| Requirement | What that means for you | Ready? |
|---|---|---|
| **Project open and running in the simulator** | Build it from **your own clone**, not a group member's machine. Verified: a fresh `git clone` of the branch builds (`docs/26` evidence) — but do it once yourself on the day | ⬜ do once |
| Show the work in the app itself | The five walkthroughs in `docs/26 §4` (sign in, import + console, wizard Back, decks/quiz, plan) | ⬜ rehearse |
| Explain the code and answer questions | The three stories worth memorising: the mapper/store seam, the append-only attempts rule, the decorator kept outside | ⬜ rehearse |
| Discuss what's next | `docs/25 §2.2` — `folders`/`groups` (shared visibility), then `progress`, `notifications`, `courses` | ✅ written |

**The trap to remember:** after any `xcodebuild test`, the simulator holds an **unsigned** app and
sign-in fails (`SecItemCopyMatching -34018`). Run `bash tools/run-ios.sh` before the session, and never
run the tests just before walking in.


1. ✅ Suite green, and the count written to `evidence/tests.txt`.
2. ✅ Every new synced collection **seen in the console** — not only in the app.
3. ✅ The four gates pass: docs, strings, L10n, rules drift.
4. ✅ `git status` is 0 and the branch is **pushed**.
5. ✅ The PDF is rebuilt *after* the last evidence refresh, and opened.
6. ✅ You can explain every defect fixed in that sprint, and why a test would not have caught it.

Point 6 is what separates a good mark from a great one: it shows you know what your tests actually prove.
