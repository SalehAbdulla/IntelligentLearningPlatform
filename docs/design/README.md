# Design references

> **What this is.** The verified visual and machine-readable design references for F01–F17, exported read-only from
> Figma file `uzTHnydXGeZSmImS5k2cLv` (dark page `83:2`) and verified frame by frame.
> **A design reference is an implementation input, not an approved requirement.** Requirements live in
> [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) and [doc 03](../03-SCREEN-INVENTORY.md); structure in
> [doc 19](../19-FEATURE-MVVM-HANDOVER.md). Where a frame and a requirement disagree, the requirement wins and the
> frame is recorded as *Figma Update Required* in that feature's handover.

## Layout

| Path | Contents |
|---|---|
| `f01/` … `f17/` | PNGs, one per screen reference. `<SCREEN-ID>-<slug>-dark-<node>.png` in hyphen directories, `<SCREEN-ID>_<slug>_dark_<node>.png` in underscore directories; archived light references carry `light-archived`. The **Figma node id is always in the filename**. |
| `specifications/f01/` … `f17/` | `sf.designspec/4` JSON per frame — node tree, layout, fills, typography, text, prototype actions, resolved styles and variables. Filename `<Frame-Name>__<node>.json`. |
| `DESIGN-MANIFEST.json` | Machine index: every reference with its feature, screen id, node id, Figma deep link, PNG, specification, approval status and conflicts. **Start here from code or from an agent.** |
| `../handover/Fxx-*.md` | The implementation handover per feature — the human-readable counterpart. |

## Reading a reference correctly

1. **Screen ids are feature-scoped.** `A01`, `B01`, `B02` and `E01`–`E09` are reused across features (conflict **C09**); always read the id with its feature — *F01/A01*, *F13/A01*, *F04/E01*, *F05/E01*.
2. **The node id in the filename is the identity.** Two similar-looking files are different frames; compare node ids, not names. Duplicate renders exist (`11j`/`11k`/`11l`) — one drawing exported under several node ids.
3. **Dark first, light archived.** Dark is the primary submitted prototype; `light-archived` files are historical evidence for the light workstream — preserved, never deleted, never assumed approved.
4. **`PENDING_REVIEW` is not approval.** Only `APPROVED_REFERENCE` files are linked by a feature handover; the rest are verified references awaiting a decision.

## Per-feature reference counts

| Feature | References | Canonical | Suppl. | Variant | Shared | Flagged | Dir |
|---|---|---|---|---|---|---|---|
| **F01** Authentication & Role-Based Onboarding | 37 | 17 | 0 | 20 | 0 | 7 | [`f01/`](f01/) |
| **F02** Material Upload & Course Library | 11 | 11 | 0 | 0 | 0 | 0 | [`f02/`](f02/) |
| **F03** AI Summary & Notes Generation | 9 | 7 | 2 | 0 | 0 | 0 | [`f03/`](f03/) |
| **F04** Flashcards & Spaced Repetition | 10 | 9 | 0 | 1 | 0 | 0 | [`f04/`](f04/) |
| **F05** Quiz Generation & Analytics | 10 | 9 | 0 | 1 | 0 | 9 | [`f05/`](f05/) |
| **F06** Study Plan & Adaptive Re-planning | 34 | 14 | 0 | 20 | 0 | 26 | [`f06/`](f06/) |
| **F07** Progress Tracking | 7 | 5 | 1 | 1 | 0 | 0 | [`f07/`](f07/) |
| **F08** Shared Study Folders | 8 | 7 | 0 | 1 | 0 | 0 | [`f08/`](f08/) |
| **F09** Group Revision Spaces | 10 | 9 | 0 | 1 | 0 | 0 | [`f09/`](f09/) |
| **F10** Resource Bookmarking | 9 | 9 | 0 | 0 | 0 | 0 | [`f10/`](f10/) |
| **F11** Tutor Content Studio | 11 | 10 | 0 | 1 | 0 | 0 | [`f11/`](f11/) |
| **F12** Admin Content Management | 17 | 9 | 0 | 8 | 0 | 0 | [`f12/`](f12/) |
| **F13** Subscription & Payments (Tap) | 29 | 9 | 20 | 0 | 0 | 2 | [`f13/`](f13/) |
| **F14** Notifications & Reminders | 9 | 9 | 0 | 0 | 0 | 0 | [`f14/`](f14/) |
| **F15** AI Study Companion | 8 | 8 | 0 | 0 | 0 | 0 | [`f15/`](f15/) |
| **F16** Admin-Moderated Group Chat | 9 | 6 | 3 | 0 | 0 | 2 | [`f16/`](f16/) |
| **F17** Active Recall Space | 7 | 7 | 0 | 0 | 0 | 0 | [`f17/`](f17/) |

**Totals:** 235 references across 17 features, 235 specifications, **46 flagged by a recorded conflict**.

> **Revision note (2026-11-29).** Two frames previously listed as *deferred* were reclassified as **F03
> supplementary references** once their content was read from the existing extraction chunks:
> `946:88` (*rename sheet*, supplementary of `D05`) and `946:66` (*delete confirmation*, supplementary of
> `D03`). **References 233 → 235 · deferred 14 → 12 · rejected 5 (unchanged).** No canonical screen id was
> created, `docs/03` was not modified, and the historical extraction counts (252 extracted frames,
> 233 originally published) are preserved as recorded.

## Not published as implementation references

| Status | Count | Why |
|---|---|---|
| REJECTED — D29 / D30 | 5 | Exam Boost and Study-to-Unlock are rejected; listed in `DESIGN-MANIFEST.json → rejected`, never implementation references |
| DEFERRED | 12 | no documented screen id and no documented feature — listed in `DESIGN-MANIFEST.json → deferred`, deliberately without a path *(was 14; `946:88` and `946:66` moved to F03 supplementary on 2026-11-29)* |

**Open conflicts** — recorded, none resolved here (full detail in `DESIGN-MANIFEST.json → conflicts`):

| ID | Severity | Summary |
|---|---|---|
| **C01-F05-SCREEN-ID-SCHEME** | MEDIUM | F05 quiz screens carry two code schemes: docs/03 Group F uses `F01`–`F09`, while docs/17 §4, docs/handover/F05-QUIZZES.md and docs/design/f05/ all use `E01`–`E09`. |
| **C02-F06-FRAME-NUMBERING-DRIFT** | MEDIUM | docs/03 rows G07/G08/G09 name frames 66/67/68, but in Figma 66 is FocusSession (731:2), 67 is FocusSummary (733:2), and the month / session-detail / reschedule frames are 65d / 68 / 68b. |
| **C03-B06-B07-CANONICAL-STATUS** | LOW | docs/03 carries B06 (`16_Profile_View`) and B07 (`17_Profile_Edit`) as F01 P1 screens, while docs/17 §6 lists 85:285 and 85:339 as "present but NOT F01 canonical". |
| **C04-F13-R25-PAYWALL-ENTITLEMENTS** | HIGH | The paywall design still advertises the group-space entitlement that Q14 Option 2 says must stop being advertised, and its AI-generation numbers do not match the values the app enforces. |
| **C05-AUTHOR-SUFFIX-NOT-ON-ROSTER** | LOW | Four frame names carry `Fatema_202304804`, which is not the roster ID for M5, and docs/03 §1 states M5 drew no frames. Three further frames carry no author suffix at all. |
| **C06-FRESH-INVENTORY-DOES-NOT-COVER-F06-EXPLORATORY-X-FRAMES** | LOW | Six dark PNGs already published under docs/design/f06/ (X01–X06, nodes 940:59, 940:80, 940:154, 964:137, 949:141, 975:2) are not part of the 252-frame page-83:2 inventory. |
| **C07-DOC03-FEATURE-TAG-VS-PUBLISHED-DIR** | MEDIUM | docs/03 tags B02 (`12_ProfileSetup_LearningStyle`) to F03 and B03 (`13_ProfileSetup_StudyGoals`) to F06, but both screens are published under docs/design/f01/ with the rest of F01. |
| **C08-PAYWALL-ADVERTISES-REJECTED-CONCEPTS** | HIGH | The paywall frames teams are told to implement still advertise D29 Exam Boost and D30 Study-to-Unlock, both of which are rejected. |
| **C09-SCREEN-CODES-ARE-FEATURE-SCOPED** | MEDIUM | Screen codes are unique only inside a feature: A01, B01 and B02 exist in both f01 and f13, and E01–E09 in both f04 and f05. |

## Using these references from SwiftUI

- Build with the app's tokens and components ([doc 06](../06-DESIGN-SYSTEM.md), `DesignSystem/`), **not** with Figma coordinates: the frames are
  Inter at 390 × 844, while the app is SF Pro with Dynamic Type to AX5 and full Arabic mirroring.
- Reuse the components each handover lists before adding one.
- A specification file is for measurement and copy, not for generating layout constants.
- Presence of a reference implies **no** runtime, device or accessibility evidence.

---

# Fresh Figma verification — 2026-11-29 (live file read, read-only)

> **Every number below was measured against the live Figma file `uzTHnydXGeZSmImS5k2cLv` on 2026-11-29** via
> `tools/figma-cli.js` (Figma MCP, read-only property access). **No Figma edit was made.** The repository PNG and
> specification set below is still the **2026-11-28 snapshot**; where the two disagree, the snapshot is stale.

## 1. Page inventory (live)

| Page | Node | Children |
|---|---|---|
| 0 · Cover & Legend | `0:1` | 3 |
| 1 · Design System | `1:2` | 2 |
| 2 · Flow Overview | `1:3` | 23 |
| 3 · Light screens (archived) | `1:4` | 4 |
| 4 · States & Prototype Wiring | `1:9` | 2 |
| 5 · Low-Fi Wireframes | `54:2` | 123 |
| **6 · Screens (dark, default)** | **`83:2`** | **216 top-level** |

## 2. Dark frame inventory — live versus baseline

| Measure | Historical baseline | **Live 2026-11-29** | Delta |
|---|---|---|---|
| `DARK_*` frames | **252** | **273** | **+21** |
| Frames removed from the earlier set | — | **0** | none |
| Nodes walked on page `83:2` | — | 16 838 | — |

**The 21 new frames are exactly the reported "21 design/sample frames"**, and none carries a root-level prototype
reaction (`rx=0` on all 21):

| Node | Frame name | Feature | Kind |
|---|---|---|---|
| `2442:57` | `DARK_F08_Folder_Edit_Shahad_202305767` | F08 | correction (production-style) |
| `2446:49` | `DARK_F08_Delete_Folder_Confirmation` | F08 | correction |
| `2448:49` | `DARK_F08_Access_Denied` | F08 | correction |
| `2449:52` | `DARK_F08_Remove_Member_Confirmation` | F08 | correction |
| `2444:84` | `DARK_F08_Folder_Detail_Editor_SAMPLE` | F08 | **sample / simulation** |
| `2444:98` | `DARK_F08_Folder_Detail_Viewer_SAMPLE` | F08 | sample |
| `2448:53` | `DARK_F08_Joined_Viewer_SAMPLE` | F08 | sample |
| `2449:57` | `DARK_F08_Commenter_SAMPLE` | F08 | sample |
| `2449:63` | `DARK_F08_Content_Action_SAMPLE` | F08 | sample |
| `2457:467` | `DARK_F11_StudentProgress_Morgan_SAMPLE` | F11 | sample |
| `2457:528` | `DARK_F11_StudentProgress_Jamie_SAMPLE` | F11 | sample |
| `2457:589` | `DARK_F11_StudentProgress_Riley_SAMPLE` | F11 | sample |
| `2457:650` | `DARK_F11_StudentProgress_Casey_SAMPLE` | F11 | sample |
| `2458:467` | `DARK_F11_CourseRoster_CS310_SAMPLE` | F11 | sample |
| `2458:476` | `DARK_F11_CourseRoster_CS101_SAMPLE` | F11 | sample |
| `2460:467` | `DARK_F11_AIReview_Trees_SAMPLE` | F11 | sample |
| `2460:487` | `DARK_F11_AIReview_Sorting_SAMPLE` | F11 | sample |
| `2460:501` | `DARK_F11_AIReview_Complexity_SAMPLE` | F11 | sample |
| `2462:467` | `DARK_F11_BulkApproval_Pending_SAMPLE` | F11 | sample |
| `2462:475` | `DARK_F09_GroupInvite_SAMPLE` | F09 | sample |
| `2462:484` | `DARK_F09_HostRequired_SAMPLE` | F09 | sample |

**Distribution:** F08 9 (4 correction + 5 sample) · F11 9 (all sample) · F09 2 (both sample) · **17 of the 21 carry an explicit `_SAMPLE` suffix** — the file itself marks them as simulation, which is the strongest possible classification evidence.

## 3. Test harnesses — live

**Six screen-shaped harnesses** (matching the reported count exactly), plus **two 334 px inspector tooling nodes that are not screens**:

| Node | Name | Size | Screen-shaped? |
|---|---|---|---|
| `2403:2` | `TEST_ONLY_F03_Rename_Validation_Harness` | 390×**1200** | ✅ harness |
| `2440:85` | `TEST_ONLY_F03_Delete_Harness` | 390×844 | ✅ harness |
| `2442:58` | `TEST_ONLY_F08_Edit_Harness` | 390×844 | ✅ harness |
| `2446:50` | `TEST_ONLY_F08_Delete_Harness` | 390×844 | ✅ harness |
| `2448:59` | `TEST_ONLY_F08_Access_Harness` | 390×844 | ✅ harness |
| `2462:491` | `TEST_ONLY_F09_Host_Harness` | 390×844 | ✅ harness |
| `2434:2` | `TEST_ONLY Live Variable Inspector` | 334×340 | ❌ **tooling, not a screen** |
| `2434:18` | `TEST_ONLY Seed Reset State` | 334×50 | ❌ **control inside the tooling** |

**21 + 6 = 27 supplementary frames — reconciled exactly.** The two tooling nodes must **never** be published as
design references and never counted as screens.

## 4. What is still stale in this repository, stated plainly

- **235 specifications and 61 PNGs remain the 2026-11-28 snapshot.** They do **not** contain any of the 21 new
  frames, and they **predate the correction round**, so the published `D05b`/`D03b` and the five F08 frames may no
  longer match the file.
- **Naming for the 27 is not yet decided**, so nothing new has been written into `f03/…f17/` or
  `specifications/…`. Exports are staged outside the published tree until the naming is confirmed.
- **`docs/03` is untouched.**

## 5. A live design-file/repo drift found while reading

The page-1 annotation node `1070:4` refers to **`docs/19-PROTOTYPE-FINAL-SPRINT-PLAN.md`** and to
`tools/figma-state-audit.js` and `tools/figma-hig-audit.js` — **none of which exists in this repository** (`docs/19`
is `19-FEATURE-MVVM-HANDOVER.md`; `tools/` holds only `figma-cli.js` and `figma-phase5-audit.js`). The Figma file
therefore points readers at repository paths that are absent. Recorded here as a **documentation drift finding**;
**no Figma edit was made**.

