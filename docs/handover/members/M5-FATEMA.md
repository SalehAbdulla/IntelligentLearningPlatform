# M5 · Fatema Ghareeb (`202304804`) — member handover

> **You own four features and test three.** Everything below is copied from [doc 02](../../02-FEATURE-LIST-OWNERSHIP.md) §2.3 and §7 and must not diverge from it: if the two disagree, **doc 02 wins**.
> **Your consolidated package:** [`members/M5/`](M5/) — [Complete Implementation Report](M5/StudyForge-M5-Fatema-Complete-Implementation-Report.md) · [Master Cline Prompt](M5/StudyForge-M5-Fatema-Master-Cline-Prompt.md). The package **indexes** the feature handovers; it is not a second source of requirements.
> **Snapshot these files describe:** branch `feat/ios-native-polish` · HEAD `bff775900637e96865f81acb5a1467b263131aaf`.
> **Status of all four features:** 🟡 **Handover Prepared — runtime NOT RUN.**

**Identity — verify this before committing anything**

| Field | Value |
|---|---|
| Member | **M5 — Fatema Ghareeb** |
| Student ID | **`202304804`** |
| GitHub | **`FatemaGhareeb`** |
| University email / commit address | **`202304804@student.polytechnic.bh`** |
| `git config user.name` / `user.email` | must be `Fatema Ghareeb` / `202304804@student.polytechnic.bh` |

**Do not use `Tasbeeh37`.** That account is **Tasbeeh Saeed (M3)** and authored PR #167 and these documentation files. **This M5 package is Tasbeeh's documentation contribution**, prepared for commit as `Tasbeeh Saeed <202305409@student.polytechnic.bh>` — it is currently **local and uncommitted**; Fatema's own commits stay under her own identity.

## 1. Ownership and testers (verified, doc 02 §2 and §7)

| Feature | Name | Developer | Primary tester | Code you own | Your handover |
|---|---|---|---|---|---|
| **F04** | Flashcards & Spaced Repetition | **M5** | M4 Shahad | `Features/Flashcards` (8) · `Core/Flashcards` (5) — **M2's historical code**, PR #169 | [F04](../F04-FLASHCARDS.md) |
| **F12** | Admin Content Management | **M5** | M2 Mohammed | `Features/Admin` (14) · `Core/Admin` (21) — **M4's historical code** | [F12](../F12-ADMIN.md) |
| **F16** | Admin-Moderated Group Chat | **M5** | M2 Mohammed | `Core/Groups/Moderation` (1) + a `Features/Groups` extension | [F16](../F16-MODERATION.md) |
| **F17** | Active Recall Space | **M5** | M4 Shahad | `Core/Recall` (2) + `Features/Recall` (**to build**) | [F17](../F17-RECALL.md) |

**Your testing duties — three features, none of them yours:**

| Tested feature | Developer | What "tested" means for you |
|---|---|---|
| **F06** Study Plan & Adaptive Re-planning | M3 Tasbeeh | run the wizard → plan → missed-session re-plan; record pass **and** fail |
| **F07** Progress Tracking | M3 Tasbeeh | mastery, activity, streak; confirm the numbers agree with F04's due counts and F17's stats |
| **F13** Subscription & Payments (Tap) | M3 Tasbeeh | paywall, upgrade, restore, quota-exhausted path; **never** handle real card data in a test log |

**What you must not do:** edit F06/F07/F13 code to make your own features work; merge `main` or `develop` into a feature branch; push without approval; rename or re-author someone else's frames or files.

## 2. Feature handovers and design references

| Feature | Handover | Design exports | Count |
|---|---|---|---|
| F04 | [F04-FLASHCARDS.md](../F04-FLASHCARDS.md) | [`docs/design/f04/`](../../design/f04/) | **18** (9 dark + 9 archived light) |
| F12 | [F12-ADMIN.md](../F12-ADMIN.md) | [`docs/design/f12/`](../../design/f12/) | **14** (9 dark + 5 archived light; K05/K06/K08/K09 light **not located**) |
| F16 | [F16-MODERATION.md](../F16-MODERATION.md) | [`docs/design/f16/`](../../design/f16/) | **15** (6 canonical dark + 6 archived light + 3 supplementary dark — the dark N01 banner and the N01b sheet are now included) |
| F17 | [F17-RECALL.md](../F17-RECALL.md) | [`docs/design/f17/`](../../design/f17/) | **14** (7 dark + 7 archived light) |

Total: **61 PNGs** — 58 canonical (31 dark + 27 archived light) + 3 supplementary — all exported at 2× (780 × 1688) from Figma file `uzTHnydXGeZSmImS5k2cLv`. They live outside the compiled app target and are references, never authorities.

## 3. Implementation status (source-verified at `bff7759`)

| Feature | What exists | What does not |
|---|---|---|
| **F04** | 8 UI files + 5 domain files + the SM-2 engine; 3 test files | **E08** (manual card editor) is absent from this tree (it lives in PR #169); E03/E07 unverified; reachability not traced |
| **F12** | 14 UI files + 21 domain/store files; local-first stores wired in `AppContainer`; the admin link is role-gated in `SignedInHomeView` | server enforcement **not proven**; K05's mandatory reason, K06's merge/usage, K08's filters/redaction not evidenced; the quota label contradicts the model |
| **F16** | the complete moderation **model and policy** (262 lines) **in the baseline**; and on her **published branch** `ModeratorPresenceBanner` (103), `ModerationSheet` (301), `HiddenMessageTombstone` (113), `ModerationCopy` (84), `ChatModerationStore` + File (115) + InMemory (56), plus chat integration in M4's `GroupChatView`/`GroupChatViewModel` and 2 moderation test suites | **not integrated** (0 commits in develop); **no moderation-log view**; no slow mode, mute or escalate type anywhere |
| **F17** | the complete **queue + learning-step engine** (318 lines) **in the baseline**; and on her branch `RecallSpaceView` (353), `RecallSpaceViewModel` (212), `RecallSessionView` (424), `RecallSessionViewModel` (492), `RecallSettingsStore` + File (82) + InMemory (47) and 2 recall test suites | **not integrated**; no statistics (retention/maturity/heatmap/streak); single-deck filter only; the learning-step map is not persisted; `AppContainer` not wired |

**One sentence each.** F04 needs a diff-and-port decision. F12 needs authorization moved server-side before anything else. F16 needs its screens. F17 needs its screens *and* persistence.

## 4. Remaining implementation tasks

The canonical registers live in the feature files — do not fork them:

| Register | IDs | Status split (A/B/C/D/I) | Readiness split |
|---|---|---|---|
| F04 | `T-F04-01…T-F04-12` | A 2 · B 0 · C 6 · D 3 · I 1 | impl 2 · verify 3 · partial 4 · approval 3 |
| F12 | `T-F12-01…T-F12-14` | A 1 · B 0 · C 4 · D 8 · I 1 | impl 8 · verify 1 · partial 3 · decision 2 |
| F16 | `T-F16-01…T-F16-13` | A 0 · B 5 · C 2 · D 4 · I 2 | integration 5 · impl 2 · partial 3 · decision 2 · closed 1 |
| F17 | `T-F17-01…T-F17-14` | A 0 · B 8 · C 4 · D 1 · I 1 | integration 9 · impl 3 · interface 1 · partial 1 |
| **Total** | **53** | **A 3 · B 13 · C 16 · D 16 · I 5** | **impl 15 · verify 4 · partial 11 · integration 17 · decision 4 · interface 1 · closed 1 · other-member 0** |

**Read the two columns separately.** `B` means *implemented but not integrated* — 13 tasks that exist and are **not** actionable until integration is approved; they are not "ready" merely because the code exists. **30 tasks are actionable fully or partially; 22 remain gated; 1 (`T-F16-01`) is closed** — the dark N01 reference was recovered, not missing. The full per-task table lives in report §14.1 and in each feature file's "Status and readiness" table — including the two that are preparation-only (**T-F16-06**, the log view, and **T-F17-11**, the wiring) and **T-F16-13**, the N01b sheet.

## 5. Security, persistence and synchronisation limitations (read before demoing)

1. **Client denial is not server enforcement.** `firestore.rules` is **written and unexecuted**. Never say "the server prevents that" in a viva; say "the rule is written, the emulator suite has not been run".
2. **Admin and moderation data are local-first.** `FileAdminDirectoryStore` and `ChatModerationState` keep data on the device. A second device, or a second admin, sees a different truth.
3. **No sync queue exists anywhere.** Offline creation in F04, offline moderation in F16 and offline settings in F17 must either be refused with honest copy or marked "will sync" — never claimed as synced.
4. **Learning-step progress is not persisted.** O02's "your progress is saved" is currently untrue for learning cards.
5. **The AI quota is one platform-wide override** while K07's label says per-user.

### 5.1 Her published branch — the single most important fact in this file

| Item | Value |
|---|---|
| Branch | **`origin/feat/F17-recall-space`** · tip **`0fe41b9`** |
| Commits / files / lines | **25 commits · 23 files · +4,458 / −25** (vs merge-base `afd293f` with `develop`) |
| Sprint split | **22 commits in S2** (16 files, +2,866 at `29c1ce3`) · **3 commits in S3** (7 files, +1,592) |
| Integrated? | **No** — 0 commits in `develop`, 0 in `main` |
| PR? | **None authored by her.** PR #86 shares the branch name but is **Saleh's** scaffolding, merged 15 Oct |
| What it contains | F17: 4 view/view-model files, settings store (3), 2 test suites. F16: banner, sheet, tombstone, copy, moderation store (3), chat integration, 2 test suites |

**Do not rewrite it.** The views, view models, stores and ≥ 48 tests already exist; the work is integration, adaptation (multi-deck filter, durable learning-step map, statistics, wiring) and verification.

### 5.2 Formal testing and sprint evidence — what is missing

| Item | State |
|---|---|
| Assigned tester features (`docs/02` §2.3, §7) | **F06, F07, F13** |
| Her own records (`research/cheatsheets/fatema.md` line 13, `research/sprints/sprint-2/fatema-contribution.md` line 18) | say **F01, F05, F13** — **conflict, needs Saleh's confirmation** (doc 02 wins until he rules) |
| Test logs in `research/testing/` | **none for her**, under either assignment |
| `research/sprints/sprint-1/` | **no Fatema file** (joined mid-sprint) |
| `research/sprints/sprint-2/fatema-contribution.md` | **empty template** — zero work rows |
| `research/sprints/sprint-3/` | **directory does not exist**, though her 3 S3 commits (14 Nov) fall inside 2–15 Nov |
| Cheat sheet | present (97 lines), only S1 ticked |

**Do not back-date.** The commits above are real and dated; the logs should be written *from* them, after the fact and labelled as reconstructed.


## 6. Cross-feature dependencies

| Depends on | Why | Owner |
|---|---|---|
| `Core/Scheduling/SpacedRepetition` | the only interval engine; **F04 and F17 share it** | M2's historical code — **do not edit** |
| `Core/Flashcards` (`Deck`, `Flashcard.sr`) | F17's queue reads it | M2's historical code |
| `Features/Groups` (`GroupChatView`) | F16 extends it | M4 — extend, do not rewrite |
| `Features/Home/SignedInHomeView` | the admin entry point's role gate | M1 |
| `AppRole` / `CustomClaims` | admin and moderator identity | M1 |
| F07 progress | mastery ring (E01), streak (E07/O05/O07) | M3 |
| F13 quota/plan | K07's ceiling and the AI quota | M3 |

## 7. Recommended order

1. **Read** doc 19 §1–§5, then doc 02 §2.3, then your four handover files in the order **F17 → F16 → F12 → F04** (engine-first, then UI, then the inherited code).
2. **Decide** F17-D1 first — it unblocks both F04 and F17 and is the only decision that touches M2's scheduler.
3. **Build** F17's screens on the existing engine (no new maths), then F16's screens on the existing model.
4. **Then** F12's authorization question (F12-D1) — it changes where writes go, so it must precede feature polish.
5. **Last**, F04's port decision (F04-D1), because it is the only one that involves another member's PR.
6. **Test** F06, F07 and F13 in parallel — they are M3's code and your marks.

## 8. Definition of Done (per feature)

Builds on Simulator and device · every screen's pass **and** fail scenario demonstrated · `python tools/check-strings.py`, `bash tools/check-tokens.sh` and `python tools/verify-docs.py` pass · Arabic RTL screenshotted · AX5 + VoiceOver walked · dark **and** approved light · screenshots filed in the feature's design folder · the handover updated where behaviour differs · **no second `.strings` catalogue** · historical authorship intact.

## 9. Approval gates

**No commit** without the repository's own convention (`bash tools/commit.sh`), **no push**, **no PR**, **no merge/rebase** until your lead approves. Figma is **read-only**. `main` and `develop` are never targets of your feature branches.

## 10. Master prompt for your Cline agent

Copy **[StudyForge-M5-Fatema-Master-Cline-Prompt.md](M5/StudyForge-M5-Fatema-Master-Cline-Prompt.md)** into Cline on your own machine. It is standalone: it names the snapshot, the four features, the 61 references, the 13 open decisions, the task registers and the gates, and it tells the agent what it must never do.
