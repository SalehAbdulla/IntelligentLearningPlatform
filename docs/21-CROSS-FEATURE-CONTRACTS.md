# 21 · Cross-feature contracts

> **What this file is.** One row per seam where two features must agree on data or behaviour. It exists
> because a seam that is nobody's file is where two developers each build half of the same thing.
>
> **Claim discipline.** Each contract states its **evidence status**:
> **DOCUMENTED** (a decision or requirement states it), **PRESENT** (the named Swift/store types exist),
> or **PROPOSED** (planning direction only). **None of these is a runtime result**, and no contract below
> claims to be *implemented end to end* unless the row says so. Where a decision is pending, the contract
> is deliberately **incomplete** rather than guessed.
>
> **Related:** [doc 20](20-DECISION-REGISTER.md) (status of every pending item) · [doc 02](02-FEATURE-LIST-OWNERSHIP.md)
> (owners and testers) · [doc 04](04-TECH-ARCHITECTURE-COST.md) (system architecture) · [doc 19](19-FEATURE-MVVM-HANDOVER.md)
> (where shared code is allowed to live — `Core/`, never inside a feature).

## How to use a contract

1. **Producer owns the shape.** The producing feature defines the stored fields and the write path; the
   consuming feature must not re-derive them.
2. **Consumer owns the tolerance.** The consumer must behave correctly when the producer's data is absent
   — that is where "no assessment is not zero mastery" lives.
3. **Both owners sign off.** F15 is co-owned, so its rows need both M2 and M3.
4. **A pending decision leaves the contract open.** Do not close the gap with a placeholder value.


---

## C-01 · F01 ↔ F06 — profile study goals

| Field | Value |
|---|---|
| **Producer** | **F01** (M1) — the profile wizard's study-goals step |
| **Consumer** | **F06** (M3) — the planner's target |
| **Shared data** | `users/{uid}.weeklyStudyGoalHours` (1–40, default 12) and `users/{uid}.targetGrade` (A–D placeholder), both **already allowlisted** in `firestore.rules` (D25, Q11/Q12). Exam dates are **not** in B03 — deferred to F06 (Q11) |
| **Responsibility** | F01 writes and renders the answers back; **F06 decides what they mean** for scheduling |
| **Evidence** | **DOCUMENTED** (Q11, Q12). **Not PRESENT end to end:** the F01 handover records that the study-goals answers are consumed by F06's planner and **nothing reads them yet** |
| **Pending** | Exact default-influence semantics; whether a plan override is stored per plan |
| **Rule that already binds** | A **profile default must never overwrite an explicit plan value or a saved draft** |
| **Acceptance** | Changing the profile goal does not retro-edit a saved plan · a new plan with no override uses the profile value · an absent goal uses the documented default (12 h) rather than 0 |

## C-02 · F02 ↔ F11 — shared course details

| Field | Value |
|---|---|
| **Producer** | **F02** (M4 today) — the course catalogue the library files materials under |
| **Consumer** | **F11** (M1 today) — tutor course editor, roster and gradebook |
| **Shared data** | `courses/{id}` plus the typed-subject rule (Q10: a typed name is its id; a known name selects the existing course) |
| **Responsibility** | F02 owns browsing/filing; F11 owns authoring, enrolment mode and publishing |
| **Evidence** | **DOCUMENTED** (Q10, doc 02 §8 traceability). **Not verified** as one implementation |
| **Pending** | Nothing blocking — but doc 22's proposal would move **both** sides, making the seam intra-owner |
| **Acceptance** | A course created in F11 becomes selectable in F02 without duplication · a typed free-text subject never creates a duplicate catalogue row · rename/delete respects the other side's references |
| **Risk noted** | `C07` (doc 03 tags B02/B03 to F03/F06 while they publish under `f01/`) shows how a shared screen drifts from its tag; the same care applies here |

## C-03 · F02 ↔ F03 / F04 / F05 / F15 — authorized materials

| Field | Value |
|---|---|
| **Producer** | **F02** (M4 today) |
| **Consumers** | **F03** (M2), **F04** (M5), **F05** (M2), **F15** (M2 + M3) |
| **Shared data** | `Material` = **text + `pageCount` only**; `materials/{id}/chunks`. **No Cloud Storage** — D24 forbids it, and R21 is closed by that decision |
| **Responsibility** | F02 guarantees the text and its page markers; consumers must never assume a file survives import |
| **Evidence** | **DOCUMENTED** (D24, R21). **PRESENT in part:** `MaterialStore` exposes `all()` / `add(_:)` and a text extractor exists |
| **Pending** | F02 needs a viewer-scope decision (`F02-DC1`) — a PDFKit viewer is **impossible**, not deferred |
| **Acceptance** | Every consumer works from `Material.text` alone · an empty or unreadable extraction is refused at import, never silently consumed · no consumer offers an action the store cannot perform |
| **Consequence for F15** | Because no original file survives, a **citation must resolve to a text excerpt and page marker**, never to "open the PDF" |

## C-04 · F04 ↔ F17 — spaced repetition and recall

| Field | Value |
|---|---|
| **Producer** | **F04** (M5) writes card reviews and scheduling state |
| **Consumer / co-owner** | **F17** (M5) reviews *across every deck* in one queue |
| **Shared data** | `decks/{id}/cards` with an `sr` record; **F17 adds `learningStep`**; F17 also owns `recallSettings/{uid}` (daily new/review limits, learning steps) |
| **Responsibility** | F04 owns per-deck scheduling; F17 owns the cross-deck due queue and the learning-step ladder. **One scheduler, not two** |
| **Evidence** | **DOCUMENTED** (doc 02 §6 F04/F17 rows; F17's engine recorded as complete at 318 lines). **Not verified** that both surfaces share one implementation |
| **Pending** | `F17-D1` is **shared with F04** — one decision, two features; until it is answered neither side may change rating semantics |
| **Acceptance** | A rating in F17 is visible in F04's deck view and vice versa · a card is never double-counted in one day's totals · changing daily limits mid-session does not corrupt state |
| **Explicit non-goal** | The **global study streak (F07)** is a different counter from F17's **recall streak** — see C-06 |

## C-05 · F05 ↔ F07 — quiz evaluation and mastery

| Field | Value |
|---|---|
| **Producer** | **F05** (M2) — quiz attempts and evaluation |
| **Consumer** | **F07** (M3) — mastery, weakness radar, achievements |
| **Shared data** | `quizAttempts`; `topicMastery/{uid}/{topic}` (named in doc 02 §6, F05 row) |
| **Responsibility** | **F05 evaluates**; **F07 aggregates and presents**. F07 never re-scores an answer |
| **Evidence** | **DOCUMENTED** (doc 02 §6, §8). **Not verified** end to end |
| **Pending** | F07's mastery formula and thresholds must be **verified before any change** (Decision Package 02); timezone and aggregation policies are open |
| **Acceptance** | One attempt produces exactly one mastery update · **no attempt = "no assessment", never 0 %** · a corrected attempt updates mastery without duplicating history |
| **Anti-rule** | F07 must never infer weakness from absent evidence, and AI generation alone is not study activity |

## C-06 · F06 ↔ F07 — study sessions and progress

| Field | Value |
|---|---|
| **Producer** | **F06** (M3) — planned and completed sessions |
| **Consumer** | **F07** (M3) — hours studied, streak, dashboard |
| **Shared data** | `studyPlans`, `sessions` → `activityEvents` → `progress/{uid}` |
| **Responsibility** | F06 owns the session lifecycle (planned → completed / missed / skipped); F07 owns the rollup and the **single global streak contract** |
| **Evidence** | **DOCUMENTED** (doc 02 §6). **Not verified** |
| **Pending** | Partial-replan policy (F06) and the timezone day-boundary for streaks (F07) — **both open** |
| **Acceptance** | **Breaks are excluded from study minutes** · an overnight session counts **once** toward the period while appearing on both dates · a **skipped** session is not study activity · login/app-open generates no study minutes · a failed replan changes no progress metric |

## C-07 · F06 ↔ F14 — reminders and scheduling

| Field | Value |
|---|---|
| **Producer** | **F06** derives reminders from the persisted plan |
| **Consumer** | **F14** (M1) — the notification surface, preferences and quiet hours |
| **Shared data** | `notifications`, `notificationPrefs/{uid}`; the existing F14 services are **reused, not duplicated** |
| **Responsibility** | F06 owns *what* should be reminded and *when*; F14 owns *whether it may be delivered* |
| **Evidence** | **DOCUMENTED**; **PRESENT in part** — the F06 handover names a `ReminderSyncingStudyPlanStore` decorator that diffs pending system requests, and F06 PR #154 is the session-reminder history |
| **Pending** | Quiet-hours semantics **conflict on record**: exploratory frame `F06-S5-NOTIF-SUPPRESSED` implies *held until 07:00* while PR #154's behaviour differs (F06 §9.4). Also `J-21` (five preference keys) |
| **Binding rule** | **Quiet hours are evaluated on the notification's fire time**, not when the plan was created; a suppressed reminder must not silently change the plan; a scheduling failure must not delete the plan or touch unrelated reminders |
| **Acceptance** | A reminder inside quiet hours is suppressed under the ruled policy · a plan edit re-derives only its own reminders · a dropped permission is a visible state, not silence |

## C-08 · F06 / F07 ↔ F15 — adaptive study paths

| Field | Value |
|---|---|
| **Producer** | **F07** supplies mastery; **F06** supplies the planner and validation |
| **Consumer** | **F15** (M2 + M3) — the adaptive study path |
| **Shared data** | `topicMastery` (read), `chunks` (read), and the planner's validation/preview surface |
| **Responsibility** | F15 proposes; **F06 validates, previews, confirms, de-duplicates and protects history** |
| **Evidence** | **DOCUMENTED** (doc 02 §5 ownership split). **Not implemented** |
| **Pending** | F15's engine choice (Coach vs Companion) is **CONFLICTING**; F07's formula verification; the default privacy mode |
| **Acceptance** | **Missing assessment is not proof of weakness** · path duration is computed from the **actual planned activities**, not a fixed total · "Add All to Plan" passes through F06's validation and confirmation and cannot create duplicates · re-adding the same path is idempotent |

## C-09 · F03 / F04 / F05 / F15 ↔ F13 — the shared AI allowance

| Field | Value |
|---|---|
| **Producer / authority** | **F13** (M3) — `PaymentCatalogue`, `AICostGovernor`, `AIRouter` |
| **Consumers** | **F03**, **F04**, **F05** (M2) and **F15** (M2 + M3) |
| **Shared data** | `aiUsage/{uid}/{date}`, `aiCache/{hash}`, and the plan's allowance. **One allowance contract across all four features** |
| **Responsibility** | F13 decides *whether a cloud generation is allowed and when it returns*; the consumer renders the refusal and its reset time |
| **Evidence** | **DOCUMENTED** (R25, Q14, doc 02 §6). **PRESENT in part:** `AICostGovernor` exposes `hasBudget`, `remaining`, `resetsAt` and is wired into `AIRouter`; `record` deliberately ignores `.onDevice` |
| **Pending** | **Exact numeric limits must not be invented.** Also `R25`/`C04`/`C08` and `J-10` |
| **Binding rules** | Reserve for **one eligible logical cloud generation** · commit usage on **confirmed success** · release on **confirmed failure** · reconcile an **uncertain** outcome · prevent duplicate deductions and concurrent overspending · **never charge** a local operation, saved-content access, cache hit or failed validation as a new cloud generation · **preserve usage across a plan change** |
| **Acceptance** | A free user's on-device generation consumes nothing · a cancelled cloud generation is released · two concurrent requests cannot both spend the last unit · a plan upgrade preserves the day's usage · the refusal names when the allowance returns |

## C-10 · F12 ↔ F13 — authorized quota overrides

| Field | Value |
|---|---|
| **Producer** | **F12** (M5 today) — admin `aiConfig` and user administration |
| **Consumer** | **F13** (M3) — the allowance that must honour an override |
| **Shared data** | `aiConfig/{doc}` and a per-user override **separate from** role, subscription plan and entitlement |
| **Responsibility** | F12 authorises and audits the override; F13 applies it. **An override is not a plan and not a role** |
| **Evidence** | **DOCUMENTED** in direction (doc 02 §6 F12 `aiConfig`); **PROPOSED** in detail (Decision Package 03) |
| **Pending** | F13 `J-11`; F12's authorization is **static and unexecuted** per its own handover, so an override path cannot be claimed working |
| **Acceptance** | An override records who/when/why · it never mutates the user's role, plan or entitlement · removing it restores the plan allowance without losing usage · every override lands in the append-only audit log |

## C-11 · F09 ↔ F16 — group moderation

| Field | Value |
|---|---|
| **Producer** | **F16** (M5) — moderation actions and moderator presence |
| **Consumer** | **F09** (M4) — the group space and its chat surface |
| **Shared data** | `groups/{id}/messages` gaining `hiddenAt`, `hiddenBy`, `hiddenReason`, `pinnedBy`; `groups/{id}/moderation/{actionId}`; `groups/{id}/members` moderator role; `auditLog/{id}` |
| **Responsibility** | F16 owns the policy and the audit; **F09 renders the tombstone** and must never re-show a hidden message |
| **Evidence** | **DOCUMENTED** (doc 02 §6 F16 row). **PRESENT:** model + policy exist (~262 lines); **no UI in the baseline** |
| **Pending** | `F16-D2`–`D5` |
| **Acceptance** | A hidden message becomes a "Removed by a moderator" tombstone for every member · the admin is **always** present and cannot be removed or demoted by the group owner · an offline moderation action queues and resolves on reconnect · flagging an already-hidden message is handled, not duplicated |

## C-12 · F14 ↔ F15 — AI privacy settings

| Field | Value |
|---|---|
| **Producer** | **F14** (M1) — the app-controlled preferences surface |
| **Consumer** | **F15** (M2 + M3) — routing decisions |
| **Shared data** | The privacy mode: **`On-device Only` · `Ask Before Using Cloud` · `Allow Cloud Fallback`** |
| **Responsibility** | F14 stores and renders the choice; **F15 obeys it** and shows which tier answered |
| **Evidence** | **PROPOSED** (Decision Package 04). B10–B13's feature tag is itself **CONFLICTING** (doc 03 "−" vs doc 17 §6), so the owning surface is not settled |
| **Pending** | **The default mode is explicitly unconfirmed**; provider retention, deletion capability and storage policy are unresolved |
| **Binding rules** | **Do not automatically upload raw materials or raw audio** · no silent tier switch · cloud **processing** is not cloud **synchronisation** (D24) · "Delete AI Data" must not reset the allowance or resurrect deleted content through a late response |
| **Acceptance** | Changing the mode takes effect without relaunch · `On-device Only` never reaches a network path and says so when it cannot answer · a late cloud response cannot repopulate deleted data |

---

## C-13 · F02 / F09 / F10 / profile identity ↔ F08 — folder artefacts, membership and shared search

| Field | Value |
|---|---|
| **Producer(s)** | **F02** (material shape) · **F09** (shared `Core/Folders` consumer) · **F10** (`GlobalSearchView`) · `Core/Profile` (member identity) |
| **Consumer** | **F08** (M4) |
| **Shared data** | `FolderItem` (`kind`, `referenceId`, `title`, `addedAt`) referencing **other features' artefacts**; `folders/{id}/members`; `Core/Folders` shared with **F09**; one search surface (`M05` = `GlobalSearchView`) shared by **F02 / F08 / F10** |
| **Responsibility** | F08 stores the **reference and the membership**, never a copy of the artefact. F02 owns the material's shape; F09 owns the group board; F10 owns search |

**Relationship status — three states kept apart, per relationship:**

| Relationship | State | Evidence |
|---|---|---|
| **F02 → F08 · material references** | **DOCUMENTED + PRESENT** | D24 (no Cloud Storage; `Material` = text + pageCount); `FolderItem.referenceId`/`kind`; F08 handover §5A names `Core/Materials` as F02-owned |
| **F08 · membership and permission contract** | **PRESENT in part, PROPOSED in part** | `FolderPermission` (`.view/.comment/.edit`) and the owner guard exist; **per-user authorization is absent** and is the subject of the preliminarily approved authorization decision (F08 §11) |
| **F09 ↔ F08 · shared folder/group dependencies** | **DOCUMENTED, not verified end to end** | `Core/Folders` is shared; F08 §5A: *"F09 reuses folder boards for pinned resources — agree the item model with F09"* |
| **F10 ↔ F02/F08 · shared search** | **DOCUMENTED (F10 handover)** | `M05` = `GlobalSearchView` is F10-canonical and cross-referenced by F02/F08 — **implemented once, never twice** |
| **`Core/Profile` · member identity/display** | **PRESENT as a service reference** | F08 §5A lists `Core/Profile` for member identity and avatars; no personal-data sharing follows from it |

**Pending** | `F08-DC1` (Phase 2 server invitations must satisfy the UID-based model in `docs/05` §2.4) · the F08 authorization decision · **who owns the `FolderItem` shape** when F09's board shows the same items · whether `M05` search indexes folder items (currently unstated) |

**Binding rules that already apply**

- **A shared interface does not authorize shared personal data.** Reusing `Core/Profile` or `Core/Materials` grants no right to disclose student identity (`F08-PR01`–`F08-PR03`).
- **No shared material-distribution policy exists**, and none may be inferred: folder membership does **not** authorize uploading or distributing raw student materials (`F08-PR09`, D24).
- **One implementation per surface**: `GlobalSearchView` is built once (F10), and `Core/Folders` is extended, never forked.

**Acceptance (proposed)** | *Pass:* a folder item shows the artefact's current title without copying it · F09's board and F08's folder show the same item model · one search surface serves library, folders and bookmarks · no member's email or student id appears in folder UI. *Fail:* a second item model, a second search, an artefact copy inside the folder, or any personal data disclosed through the shared interface.

---

## Contract index — who must agree before the seam is touched

| Contract | Producer | Consumer | Notes |
|---|---|---|---|
| C-01 | F01 (M1) | F06 (M3) | profile default never overwrites a plan value |
| C-02 | F02 (M4) | F11 (M1) | both sides move together under doc 22's proposal |
| C-03 | F02 (M4) | F03 (M2) · F04 (M5) · F05 (M2) · F15 (M2+M3) | text-only materials, D24 |
| C-04 | F04 (M5) | F17 (M5) | one owner, two surfaces; still needs `F17-D1` |
| C-05 | F05 (M2) | F07 (M3) | evaluation vs aggregation |
| C-06 | F06 (M3) | F07 (M3) | one owner; streak ≠ minutes |
| C-07 | F06 (M3) | F14 (M1) | quiet hours on fire time |
| C-08 | F07 (M3) · F06 (M3) | F15 (M2+M3) | M2/M3 coordinate internally |
| C-09 | F13 (M3) | F03/F04/F05 (M2) · F15 (M2+M3) | one allowance, three separate concerns |
| C-10 | F12 (M5) | F13 (M3) | override ≠ plan ≠ role |
| C-11 | F16 (M5) | F09 (M4) | tombstone rendering |
| C-12 | F14 (M1) | F15 (M2+M3) | default privacy mode unconfirmed |
| **C-13** | F02 (M4) · F09 (M4) · F10 (M4) · `Core/Profile` | **F08 (M4)** | folder references, membership contract, one shared search; **a shared interface is not permission to share personal data** |

**No contract above claims an end-to-end implementation, and none is a test result.** Each seam's holding
decision is tracked in [doc 20 §6](20-DECISION-REGISTER.md); the native-conventions side of the same seams
is in [doc 06](06-DESIGN-SYSTEM.md) §native iOS.



