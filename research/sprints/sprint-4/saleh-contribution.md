# Contribution Log, `Saleh Abdulla` · Sprint `4`

> **This file is my individual sprint evidence.** A row goes in **within 24 hours** of each session.
> The rows below were written on the day the work happened; nothing here is a back-fill.

| Field | Value |
|---|---|
| **Name** | Saleh Abdulla |
| **Student ID** | `202300540` |
| **Sprint** | S4 · Intelligence & polish (16 Nov – 29 Nov 2026) |
| **Dates** | Mon 16 Nov – Sun 29 Nov 2026 |
| **My assigned tasks this sprint** | From [doc 10 §4](../../../docs/10-SPRINT-PLAN.md): F14 local reminders + deep links, offline sync queue and conflict handling. In practice the sprint moved onto **project-level** work when M3's F06 lane landed and the two structural gaps (cloud media, Firestore coverage) became the critical path. |

---

## Work log

| Date | Feature / task ID | What I personally did | Evidence (commit / PR / file) | Hours | Blocker |
|---|---|---|---|---|---|
| **2026-11-29** | S4-M1 · state verification | Verified `develop` at `cbbb5bb` rather than trusting the docs: **947 tests in 141 suites pass** on iPhone 17 / iOS 27 before any edit (the README and doc tables still claimed 723 in 117). Reviewed M3's merged F06 lane (PRs **#151–#163**) file by file and wrote the result up as a status table a marker can check. | [docs/21 §2](../../../docs/21-FINAL-SPRINT-PLAN.md) · corrected count in [ios/README](../../../ios/README.md) | 3 | - |
| **2026-11-29** | S4-M1 · **D29** cloud media | Designed and shipped the seam that lets a material's **source file** leave the device without Firebase Storage: `MediaStorageService` (port), `CloudinaryMediaStorageService` (multipart `URLSession` adapter), `InMemoryMediaStorageService` (double), `MediaCloudConfiguration` (runtime keys, no secret on the device), wired through `AppContainer`. Reasoned from the three constraints in writing: no Blaze (`OR_BACR2_59`), `*.xcodeproj` forbidden by the lane guard, and a secret-bearing key being unacceptable in an iOS binary. | `Core/Materials/MediaStorageService.swift` · `Core/Materials/CloudinaryMediaStorageService.swift` · `Core/Materials/InMemoryMediaStorageService.swift` · `Core/Config/MediaCloudConfiguration.swift` · [docs/09 D29](../../../docs/09-RISKS-OPEN-QUESTIONS.md) | 5 | - |
| **2026-11-29** | S4-M1 · **D30** layer boundaries | Answered "what is best practice for a Swift app" with a **rule the codebase can keep**, not a folder rewrite: four layers, inward dependencies, a naming convention (`*Store` / `*Service` / `*Mapper` / `*Configuration` / `InMemory*`), and a migration order that touches a domain only when it is being edited anyway. Recorded in the decision register with the options that were rejected and why. | [docs/21 §4](../../../docs/21-FINAL-SPRINT-PLAN.md) · [docs/09 D30](../../../docs/09-RISKS-OPEN-QUESTIONS.md) | 2 | - |
| **2026-11-29** | S4-M1 · test evidence for D29 | Wrote **13 tests** for the new seam against an intercepted `URLProtocol`: happy path, request shape, multipart body, public-id generation, MIME selection, and the four refusals a demo actually hits (unconfigured, oversize, 429, 2xx-with-no-URL). Added the `media` string area deliberately instead of filing the copy under another screen. Whole suite re-run afterwards: **962 tests in 142 suites, all passing**. | `StudyForgeTests/MediaStorageServiceTests.swift` · `StudyForgeTests/L10nTests.swift` · `python3 tools/check-strings.py` → 923 keys OK · `xcodebuild test` → 962/142 green | 2 | - |
| **2026-11-29** | S4-M1 · sprint plan | Turned the verification and the two decisions into a dated backlog with **one owner per task and an acceptance test per task**: cloud media (A1–A4), Firestore completion (B1–B5), hardening and VIVA (C1–C5). Named what is explicitly *not* being done, because "we chose not to" is a defensible answer and silence is not. | [docs/21 §5](../../../docs/21-FINAL-SPRINT-PLAN.md) | 2 | - |
| **2026-11-29** | S4-M1 · working tree | Diagnosed the 537 entries in `git status`: 343 were punctuation-only churn, 115 were real prior-session work, 66 untracked. Wrote a token-comparison classifier so "revert" was decided by evidence rather than by eye, reverted the 343, re-ran the suite (**962 green**), ignored `__pycache__`, and recorded the split plus the six untracked Swift files a fresh clone needs. | [docs/21 §2.3](../../../docs/21-FINAL-SPRINT-PLAN.md) · `.gitignore` · `git status` 537 → 186 | 2 | - |
| **2026-11-29** | S4-M1 · **A2** import → cloud | Wired the media seam into the import path: `Material.storagePath`, a best-effort upload in `ImportMaterialViewModel` (size checked before the bytes are read, failure never blocks the import), and `media` threaded through `MaterialLibraryView`, `ImportMaterialView` and `CollectionListView` so no import path can silently skip it. Four tests, including the two that matter in a demo: unconfigured and failing cloud still import. Whole suite afterwards: **966 tests in 142 suites, all passing**. Landed as **13 commits** on `feat/F02-cloud-media`, one file each. | `Core/Materials/Material.swift` · `Features/Library/ImportMaterialViewModel.swift` · `Features/Library/ImportMaterialView.swift` · `Features/Library/MaterialLibraryView.swift` · `Features/Bookmarks/CollectionListView.swift` · `Features/Home/SignedInHomeView.swift` · `App/SignedInShellView.swift` · `StudyForgeTests/ImportMaterialTests.swift` · branch `feat/F02-cloud-media` | 4 | - |
| **2026-11-29** | S4-M1 · **C0** land the untracked app source | Found six Swift files the app compiles but git had never tracked - `SignedInShellView`, `SFTabBar`, `SFBadge`, `SFProgressBar`, `AuthFormChrome` and `SFTabBarTests` - meaning a fresh clone could not build. Landed them as five commits and verified the **committed** tree by building a detached worktree of it, not the working directory. | commits `7a9ebb2`–`fd0364c` · `git worktree add --detach /tmp/sf-clone fd0364c` · `/tmp/sf-clone-build.log` | 2 | - |

---

## Sprint summary

- **Tasks completed:** the state of the project verified against the code instead of the docs; **D29** (cloud media without Firebase Storage) designed, implemented, wired and tested; **D30** (layer boundaries) decided and recorded so the next Firestore store has an obvious shape; the final two-week backlog written with owners and acceptance tests.
- **Tasks slipped (and why):** F14's offline sync queue did **not** ship this sprint, it moved to Sprint 5's database work (task B1–B3), because a sync queue written before the Firestore stores exist would be a queue with nothing to push.
- **What I personally demoed at the sprint review:** the media seam's four refusal paths and the new test suite (13 tests, green).
- **What I learned / what I'd do differently:** the docs drifted by **224 tests** because the count was copied rather than measured. Every status number in [doc 21](../../../docs/21-FINAL-SPRINT-PLAN.md) cites how it was obtained, and C1 in the backlog makes measuring it part of the definition of done.
