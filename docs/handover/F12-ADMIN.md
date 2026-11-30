# F12 · Admin Content Management — SwiftUI developer handover

> **Implementation owner:** **M5 Fatema** (reassigned from **M4 Shahad**, 23 Nov 2026) · **Primary tester:** **M2 Mohammed** (doc 02 §2.3)
> **Historical authorship:** the `K` frames (`…_Shahad_202305767`) **and** the existing `Core/Admin` + `Features/Admin` code are **M4's**; they are preserved and never reattributed.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screens:** [doc 03](../03-SCREEN-INVENTORY.md) Group K · **Ownership:** [doc 02](../02-FEATURE-LIST-OWNERSHIP.md) §2.3
> **Registers:** decision status in [doc 20](../20-DECISION-REGISTER.md) · feature seams in [doc 21](../21-CROSS-FEATURE-CONTRACTS.md) · proposed task ids in [doc 23](../23-TASK-ID-REGISTER.md) · project rules in [doc 24](../24-PROJECT-RULES.md) *(Revision 1.0 · 68 rules · preliminarily approved)*.
> **Figma:** `uzTHnydXGeZSmImS5k2cLv` · dark **"6 · Screens (dark, default)"** (`83:2`) · light **"3 · Light screens (archived, out of scope)"** (`1:4`) · exports [`docs/design/f12/`](../design/f12/)
> **Status:** 🟡 **Handover Prepared — runtime NOT RUN.** **14 of 14** located design references exported at 2× (780 × 1688): **9 dark + 5 archived light**. Four archived-light references (K05, K06, K08, K09) **were not located** — recorded as a coverage gap, not filled by guesswork. No build, no device pass.

> **Latest design sync (M06):** verified frame identity, change notes and acceptance scenarios are in §15.
## 1. Feature card

| | |
|---|---|
| **Feature** | F12 — Admin Content Management |
| **Role** | Admin (platform operator) |
| **Main task** | Run the platform: see its health, manage people and roles, work the moderation queue, curate the subject/tag vocabulary, govern AI cost, audit actions, and broadcast |
| **Documented flow (doc 02 §6)** | 1 Admin home KPIs · 2 Search users · 3 Change role / suspend (with reason) · 4 Work the moderation queue · 5 Resolve flagged reports · 6 Manage taxonomy · 7 Configure AI routing + quotas · 8 Review audit log |
| **Documented edge cases (doc 02 §4)** | Self-suspension blocked · demoting the last admin blocked · removing content referenced elsewhere (cascade warning) · **audit log must be append-only** |
| **Screens** | **9** — K01–K09, group K, all 390 × 844 |
| **Code folders** | `Features/Admin` **14 files** · `Core/Admin` **21 files** |
| **Tests** | `Core/Admin` store round-trips and the AI-configuration governor (see §12 — **none executed**) |
| **Data** | `users/{uid}`, `reports/{id}`, `tags/{id}`, `aiConfig/{doc}`, `auditLog/{id}`, `announcements/{id}` (doc 05 §2) |

## 2. Screen inventory — verified frames and exports

Every ID and name was read from Figma by node traversal on 2026-11-25. All nine dark frames are **390 × 844** at source and **780 × 1688** as exported.

| Code | Exact frame name (dark) | Dark ID | Archived light | Tier | Dark export | Light export |
|---|---|---|---|---|---|---|
| **K01** | `DARK_109_Home_Dashboard_Admin_Shahad_202305767` | **`85:2881`** | `1:2490` | P0 | `K01-home-dashboard-admin-dark-85-2881.png` | `K01-home-dashboard-admin-light-archived-1-2490.png` |
| **K02** | `DARK_110_Admin_Users_List_Shahad_202305767` | **`85:2927`** | `1:2533` | P0 | `K02-admin-users-list-dark-85-2927.png` | `K02-admin-users-list-light-archived-1-2533.png` |
| **K03** | `DARK_111_Admin_User_Detail_Shahad_202305767` | **`85:2970`** | `1:2573` | P1 | `K03-admin-user-detail-dark-85-2970.png` | `K03-admin-user-detail-light-archived-1-2573.png` |
| **K04** | `DARK_112_Admin_Moderation_Queue_Shahad_202305767` | **`85:3004`** | `1:2604` | P0 | `K04-admin-moderation-queue-dark-85-3004.png` | `K04-admin-moderation-queue-light-archived-1-2604.png` |
| **K05** | `DARK_113_Admin_FlaggedReports_Shahad_202305767` | **`936:1507`** | **not located** | P1 | `K05-admin-flagged-reports-dark-936-1507.png` | — |
| **K06** | `DARK_114_Admin_Taxonomy_Manage_Shahad_202305767` | **`936:1550`** | **not located** | P1 | `K06-admin-taxonomy-manage-dark-936-1550.png` | — |
| **K07** | `DARK_115_Admin_AIConfig_Settings_Shahad_202305767` | **`85:3040`** | `1:2637` | P0 | `K07-admin-aiconfig-settings-dark-85-3040.png` | `K07-admin-aiconfig-settings-light-archived-1-2637.png` |
| **K08** | `DARK_116_Admin_AuditLog_Shahad_202305767` | **`936:1604`** | **not located** | P1 | `K08-admin-auditlog-dark-936-1604.png` | — |
| **K09** | `DARK_117_Admin_Broadcast_Shahad_202305767` | **`936:1646`** | **not located** | P1 | `K09-admin-broadcast-notification-dark-936-1646.png` | — |

Notes: the frame whose doc-03 name is `117_Admin_Broadcast_Notification` is **actually named `DARK_117_Admin_Broadcast`** in Figma — the export follows the real name. Link form: `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=85-2881` (dash, not colon). Archived light is **historical evidence**, pending `SHARED-D1`.

## 3. Observed design evidence

**Method.** Each dark frame's layer tree was read node-by-node on 2026-11-25 (name, type, geometry, `hidden`). **Observed** below means the frame contains it. **Prototype connector data was NOT read**; where a hidden layer names a state (`Segment · cloud selected`, `Handled chip · r1 removed`) that proves the *state was designed*, not that a working prototype transition exists. Doc 03's summaries are quoted separately, never merged into observation.

### K01 — Admin home

**Observed:** title `Admin`; four KPI cards — `1,284 Users`, `312 DAU`, `4.2k/15k AI calls today`, `3/5 GB Storage`; two alert banners — `⚠ AI quota at 28% - consider raising the cap` and `3 reports awaiting moderation`; a `Manage` list of six rows, each with an icon, a label and a chevron: `Users & roles`, `Moderation queue`, `Taxonomy`, `AI configuration`, `Audit log`, `Broadcast`; back chevron.
**Inconsistency to record:** the banner says the quota is **at 28 %** while the KPI shows **4.2k of 15k ≈ 28 %** — consistent — but the banner text says *"consider raising the cap"* at 28 %, which contradicts K07's purpose of *lowering* cost. Treat the banner copy as placeholder.
**Doc 03 description (not observed):** "KPI cards … alert banners (quota approaching, reports open) … quick-nav grid." The frame draws a **list**, not a grid.

### K02 — Users list

**Observed:** `Users`; search field `Search users…` with hidden `Focus ring · Search` and `Caret · Search` layers; four filter chips `All / Students / Tutors / Admins` — `All` visually selected, with hidden `Label · Students (selected)`, `Tutors (selected)`, `Admins (selected)` variants **and** four separate 78 × 44 hit areas; four user rows — `Saleh Abdulla · Student · active · 2h ago`, `Dr. Alhaddad · Tutor · active · 1d ago`, `Spam User 42 · Student · suspended · 9d ago`, `Shahad Ashoor · Admin · active · 5m ago`; a hidden `Status chip · suspended (Saleh)` variant proving the status chip was designed to change.
**Not drawn:** row overflow menu, pagination, empty search result, "no users" state.

### K03 — User detail

**Observed:** avatar disc `SA`; `Saleh Abdulla`; `202300540 · Student`; `Role` segmented control `Student / Tutor / Admin` with hidden `Segment · Tutor selected` and `Segment · Admin selected`; an inline notice `Changing a role requires confirmation` **plus** per-transition confirmation parts — `Prompt · to Tutor` / `Prompt · to Admin` / `Prompt · to Student`, each with `Cancel` and `Apply`; status chips `active` (shown) and `suspended` (hidden); `Activity log` with three rows — `Signed in · 2h ago`, `Generated a summary · 3h ago`, `Joined course CS201 · Yesterday`; a destructive row `Suspend account` with a hidden `Button · Reactivate account` / `Reactivate label` variant.
**Not drawn:** the *reason* field that doc 02 §6 requires for a suspension, and any "last admin" warning.

### K04 — Moderation queue

**Observed:** `Moderation` and `3 items reported`; three report cards, each with a 6 × 84 colour bar, a title, a reason chip, an age and a `Review` button over a 64 × 44 hit area — `Reported summary · Spam · 3h ago`, `Off-topic material · Copyright · 1d ago`, `Abusive chat message · Harassment · 2d ago`; footer `Showing 3 of 3 open reports`; hidden state layers per row: `Selected outline · report 1..3`, `Handled chip · r1 removed`, `Handled chip · r1 dismissed` (and r2, r3), plus `Queue note · removed` / `Queue note · dismissed`.
**Observation:** the design models **two** decisions per report — *removed* and *dismissed* — and a queue note that replaces the footer count. Doc 03's "Approve / Remove / Escalate" therefore does **not** match the frames: there is no Escalate affordance in K04.

### K05 — Flagged report detail

**Observed:** this frame is a **template**, not filled content: layers are named `Title`, `Item type`, `Item title`, `Item excerpt`, `Section Report`, `Row Reported by`, `Row Reason`, `Row Raised`, `Note`, `Primary CTA`, `Secondary CTA`, `Tertiary link` with **no literal copy**. Hidden overlays exist for `Prompt · Remove content` and `Prompt · Dismiss report`, each with `Confirm · Cancel` / `Confirm · Remove` / `Confirm · Dismiss`, and two info cards (`Info heading/value · Reason`, `Info heading/value · Raised`) with a close.
**Consequence:** the frame proves the *shape* (report summary → three metadata rows → note → two CTAs → a tertiary link → confirmation) but **not** the words, and it does **not** draw the "mandatory reason" field doc 03 asks for. That is a genuine design gap → **F12-D2**.

### K06 — Taxonomy

**Observed:** template frame with `Section Subjects` rows for `Data Structures`, `Organic Chemistry`, `Linear Algebra`, `Physics` (each with a label + value placeholder + chevron), an `Add subject` row, `Section Tags` with chips `exam`, `formulas`, `weak-topic`, `revision`, `lab`, `Add tag`, and a `Note`; every tag has a hidden `… selected` variant.
**Not drawn:** drag-reorder handles, the **merge duplicates** tool, and the per-tag **usage count** that doc 03 lists. → **F12-D3**.

### K07 — AI configuration

**Observed:** `AI configuration`; **Engine routing policy** segmented `On-device first / Cloud first / Offline only` with hidden `Segment · cloud` and `Segment · offline` selected variants and plain/selected label variants; **Per-user daily quota** stepper — `Icon · minus`, `15 generations`, `Icon · plus`, with hidden values `5 / 10 / 20 / 25 / 30` **and a 44 pt hit pair per value** (a fully specified stepping prototype); **Cost estimate** card `≈ BHD 0.000 today` + `4,214 on-device · 186 cloud calls`; **Prompt template (summary)** field containing `You are a study assistant. Answer only from the provided passages and cite the page.`; `Save configuration`.
**Gap:** the quota is described as *per-user*, but `AIConfiguration.dailyQuotaOverride` is a **single** platform-wide override — the design promises a per-user control the model does not have. → **F12-D1**.

### K08 — Audit log

**Observed:** template frame: `Title`, `Filter hint`, six identical log rows (dot + `Log action` + `Log meta`) — **no literal audit text and no filter controls**. No export affordance and no redacted-fields indicator are drawn, although doc 03 requires both.
**Consequence:** K08's *visual* truth is "a reverse-chronological list of rows with a dot, an action and a meta line". Everything else is a requirement, not a design → **F12-D4**.

### K09 — Broadcast

**Observed:** template frame with real interaction states: `Section Audience` + `Row Recipients` (placeholder value, hidden `Value · Students`); `Section Message`; `Subject field` with hidden `Subject · demo value`; `Body field`; a `Counter`; a **toggle row** `Also send as a notification` with ON and OFF track/knob pairs and matching 78 × 44 hit areas; a `Note`; a **disabled-looking** primary CTA variant `Primary CTA · subject empty` with its own label; and four hidden overlays — `Prompt · Send this announcement?` (+ `Confirm · Cancel` / `Confirm · Send`), `Card · Validation` (`Prompt · Add a subject` + close), `Card · Demo success` (`Headline · Demo announcement sent` + `Done`), and `Note · prototype` (an explicit note that the send is simulated).
**Observation:** K09 is the only F12 frame that specifies **success, validation and confirmation** states. Its "prototype" note is a warning: sending must not be faked in the shipping build.

**Design completion status — these four screens are NOT finished designs, and the proposed content below is NOT approved design.** Fatema must not invent the missing UI during implementation; each gap is escalated, not filled silently.

| Screen | What is missing in the design | Status of the proposal in this file | Who must complete it |
|---|---|---|---|
| **K05** | real copy for every placeholder; the **mandatory decision reason** field; **Escalate**; prior-action history; empty/error states | *proposed content, unapproved* | **M4** (author) or a recorded deviation; **Saleh** approves |
| **K06** | **usage count**, **merge**, **reorder** affordances; delete guard; empty state | *proposed, unapproved* | M4 / Saleh |
| **K08** | functional **filters** (only a text hint exists), **export** affordance, **redacted-fields indicator**, paging, empty state | *proposed, unapproved* | M4 / Saleh |
| **K09** | **send-failure** state (network/offline); empty-audience variant. Validation, confirmation and success **are** drawn | *only the failure card is proposed* | M4 / Saleh |

Dark Mode remains the priority; archived Light for K05/K06/K08/K09 stays deferred pending `SHARED-D1`, and none of these four is described anywhere as complete.

## 4. Existing code (verified at `bff7759`)

**Domain — `Core/Admin` (21 files):**
`PlatformUser` (`AccountStatus`), `AdminDirectoryStore` + `FileAdminDirectoryStore` + `InMemoryAdminDirectoryStore`, `ContentReport` (`ReportedContentKind`, `ReportReason`, `ReportStatus`, `ageDays`), `ModerationStore` (+ file/in-memory), `TaxonomyTerm` (`TaxonomyKind`) + `TaxonomyStore` (+ file/in-memory), `AIConfiguration` (`policy`, `dailyQuotaOverride`, `effectiveQuota(planLimit:)`, `AdminError`), `AIConfigurationStore` (+ file/in-memory), `AuditEntry` (`AuditAction` — 8 cases), `Broadcast` (`AudienceSegment`) + `BroadcastStore` (+ file/in-memory).

**UI — `Features/Admin` (14 files, one view + one view model per screen):**
`AdminDashboardView`/VM · `AdminUsersView`/VM · `ModerationQueueView`/VM · `TaxonomyManageView`/VM · `AIAdminView`/VM · `AuditLogView`/VM · `BroadcastComposerView`/VM.

| Screen | Existing symbol | Status (source read, not run) |
|---|---|---|
| K01 | `AdminDashboardView` | implemented; the `SignedInHomeView` link is guarded by `if session?.role == .admin` |
| K02 | `AdminUsersView` | implemented — search field, role filter menu, role-change confirmation alert |
| K03 | inside `AdminUsersView` (user sheet) | **partial** — the role changer and confirmation exist; the activity log and suspend/reactivate are not evidenced |
| K04 | `ModerationQueueView` | implemented |
| K05 | inside `ModerationQueueView` (review sheet) | **unverified** — the decision panel's mandatory reason was not located |
| K06 | `TaxonomyManageView` | implemented; merge/reorder/usage count **not** evidenced |
| K07 | `AIAdminView` | implemented — routing policy, quota stepper, prompt template |
| K08 | `AuditLogView` | implemented — includes a `ShareLink` export |
| K09 | `BroadcastComposerView` + VM | implemented — audience, subject/body, notification toggle, inline push preview |

**Wiring (verified):** `AppContainer` exposes `adminDirectory`, moderation, taxonomy and broadcast stores plus `AIConfigurationStore`, all **local-first** (`FileAdminDirectoryStore` in the live container); `applyAIConfiguration()` pushes the saved policy into the live router at launch and after every save — so "the admin's settings are never only on disk" is a **design intent recorded in code comments**, and its runtime effect is **NOT RUN**.

**Reachability:** K01 is reachable from the signed-in home behind an **admin-only** `if`; K02–K09 are reached from K01's `Manage` rows (that navigation was not re-traced in this pass).

## 5. Historical attribution — M4 Shahad

| Item | Evidence | Rule |
|---|---|---|
| **Design** | All nine `K` frames are named `…_Shahad_202305767` and were drawn by **M4 Shahad Ashoor** | Preserved verbatim. No frame is renamed, re-authored or re-attributed to M5 |
| **Code** | `Core/Admin/` (21 files) and `Features/Admin/` (14 files) already exist on this branch and carry M4's authorship | Adoption must cite M4's work; M5 **extends** it and does not rewrite it to look new |
| **K01's entry point** | `Features/Home/SignedInHomeView.swift` — `if session?.role == .admin { adminLink }` | The admin-only gate is M4's; changing it is an F12 decision, not a drive-by edit |
| **Ownership** | Moved M4 → M5 on **23 Nov 2026** (doc 02 §2.3) | Ownership changes; **authorship does not** |

**Reuse position (proposal, not approval):** keep M4's 35 files as the baseline and add only what §3 shows is missing (K05's reason capture, K06's merge/usage, K08's filters/redaction, K03's activity log/suspend). No file is deleted, renamed or moved by M5 without a recorded decision.

## 6. Business rules and states

| Screen | Loading | Empty | Error | Success |
|---|---|---|---|---|
| K01 | KPI skeletons | zero users → `0` KPIs, banners hidden | retry banner | KPIs + banners + Manage list |
| K02 | row skeletons | "No users match" | retry | filtered rows |
| K03 | sheet load | n/a | role change refused → inline reason | chip + activity log update |
| K04 | list load | "No open reports" | retry | rows; handled rows show `removed`/`dismissed` |
| K05 | report load | n/a | decision refused without a reason | decision recorded + audit row |
| K06 | list load | "No subjects yet" | retry | new/merged term visible |
| K07 | config load | defaults = shipped policy | save refused → inline | save + audit row |
| K08 | log load | "No activity yet" | retry | rows + export |
| K09 | n/a | Send disabled while subject empty (drawn) | validation card `Add a subject` (drawn) | confirmation → success card (drawn) |

**Rules (each is either *observed*, *in code* or *proposed*):**

| Rule | Source | Status |
|---|---|---|
| An account may not change its own `role` or `plan` | `firestore.rules` `users/{userId}` — `keeps('role') && keeps('plan')` + allowlist | **static rule**, read from the repo, **not executed** |
| An admin may update any user, including role | `firestore.rules` — `allow update: if isAdmin() \|\| …` | static rule |
| Only admins decide reports | `firestore.rules` `reports/{reportId}` — `allow update, delete: if isAdmin()` | static rule |
| Any signed-in user may file a report as themselves | `firestore.rules` — create requires `reporterUid == uid()` | static rule |
| Taxonomy is world-readable to signed-in users, admin-writable | `firestore.rules` `tags/{tagId}` | static rule |
| AI config is admin-only read **and** write | `firestore.rules` `aiConfig/{docId}` | static rule |
| `auditLog` is **append-only for everyone, including admins** | `firestore.rules` — `create: if false`, `update, delete: if false` | static rule |
| A decision requires a reason | `ContentReport.decisionReason` exists; K05 does **not** draw the field | **proposed** (F12-D2) |
| Self-suspension blocked · last admin cannot be demoted | doc 02 §4 lists both as required edge cases | **proposed** — no code and no frame state implements either |
| Quota is per-user | K07 draws "Per-user daily quota"; `AIConfiguration` stores one override | **conflict** (F12-D1) |

**Input validation (proposed unless the frame draws it):**

| Field / action | Rule | Drawn? |
|---|---|---|
| K02 search | trims whitespace; empty query = all rows; no matches → "No users match" | field + focus ring drawn; result state not drawn |
| K03 role change | a transition to the *current* role is a no-op; a change requires confirmation; suspend/reactivate requires a **reason** | confirmation drawn; reason **not** drawn |
| K04 decision | a decision requires a reason before it commits | **not drawn** (K05) |
| K06 add / merge | name non-empty after trimming; duplicates detected case-insensitively; a merge needs a surviving target | `Add subject` drawn; merge not drawn |
| K07 quota | integer within the stepped set (5…30 in the frame); a value outside the offered range is refused in the UI and clamped in the model | stepper + hit areas drawn |
| K09 subject / audience | subject non-empty to enable Send; audience required; body length bounded by the counter | Send-disabled + `Add a subject` card **drawn** |

**Navigation and integration (proposed — no prototype connector data was read):**

| Screen | Entry | Exit |
|---|---|---|
| K01 | the signed-in home, behind `if session?.role == .admin` | `Manage` row → K02 / K04 / K06 / K07 / K08 / K09 · back → home |
| K02 | K01 `Users & roles` | row → **K03** · back → K01 |
| K03 | K02 row | apply role → back to K02 with the new role · suspend → K02 · back → K02 |
| K04 | K01 `Moderation queue` | `Review` → **K05** · back → K01 |
| K05 | K04 `Review` | decision → back to K04 with the handled chip · back → K04 |
| K06 | K01 `Taxonomy` | `Add subject` / `Add tag` inline · back → K01 |
| K07 | K01 `AI configuration` | `Save configuration` → back to K01, policy pushed to the router · back → K01 |
| K08 | K01 `Audit log` | export share sheet · back → K01 |
| K09 | K01 `Broadcast` | confirm → success → back to K01 · back → K01 |

## 7. Authorization: three layers, and what is actually proven

This section exists because the distinction is the whole feature.

1. **UI visibility gate (verified in source).** `SignedInHomeView` renders the admin link only when `session?.role == .admin`. That is **cosmetic**: it hides an entry point. It does **not** stop a modified client from calling the same view models.
2. **Stored role claim (verified in source).** `AppRole` ∈ {student, tutor, admin} and `CustomClaims` decodes `role` from the Firebase token, defaulting to `.student` when absent. Every admin store here is **local-first** (`FileAdminDirectoryStore` etc.), so today the *data* is on the device and no claim is consulted at the point of a write.
3. **Server rules (static text, unverified at runtime).** `backend/firestore.rules` encodes `isAdmin()`, append-only `auditLog`, admin-only `aiConfig`/`tags`/`reports`, and moderator permanence. **Nothing in this pass deployed, emulated or executed those rules.** `backend/rules-tests/firestore.rules.test.mjs` exists; its result is **NOT RUN**.

**Therefore:** do **not** claim that privileged server immutability is proven. The correct statement is: *"a server-side rule that would enforce this is written and reviewed; it has not been executed in this pass, and the shipping build currently writes admin data locally, so client-side denial is not evidence of server enforcement."*

## 8. Security requirements (kept separate from feature behaviour)

These are **requirements**, not observed behaviour. They are listed separately so a feature demo cannot silently satisfy them.

| ID | Requirement | Evidence today |
|---|---|---|
| **SEC-F12-01** | Authorization decisions are made server-side; the UI gate is convenience only | rules written; **not executed** |
| **SEC-F12-02** | `auditLog` is append-only; no client, and no admin, may update or delete an entry | rule written; `AuditAction` has 8 cases; **not executed** |
| **SEC-F12-03** | A role change, suspension, moderation decision, taxonomy change, AI-config change and broadcast each write **exactly one** audit entry with actor, target, timestamp and reason | `AuditEntry` type exists; emission from each surface is **unverified** |
| **SEC-F12-04** | A moderation decision without a reason is refused **and recorded as refused** | `decisionReason` exists; refusal not evidenced |
| **SEC-F12-05** | The audit export redacts personal fields and says so on screen | not drawn (K08), not evidenced |
| **SEC-F12-06** | AI prompt templates are served from remote configuration, never edited into a device-only file | `AIConfiguration` holds a local editor and its own header comment argues the limitation |
| **SEC-F12-07** | A broadcast cannot be sent twice, and cannot be sent without an audience and a subject | drawn as validation in K09; not evidenced in code |
| **SEC-F12-08** | Suspending an account does not delete its data and does not orphan shared content (cascade warning) | doc 02 §4 requirement; **not implemented** |

## 9. MVVM mapping and dependencies

`Views` ← the 7 view files · `ViewModels` ← the 7 VM files (all `@MainActor`, one screen each) · `Models` ← `PlatformUser`, `ContentReport`, `TaxonomyTerm`, `AIConfiguration`, `AuditEntry`, `Broadcast` (**stay in `Core/Admin`** — each is read by more than one screen) · `Services` ← the five store protocols and their file/in-memory implementations (**stay in `Core/Admin`**) · **no `Features/Admin/Services/`** is created unless a new admin-only service appears.

**Injected via `AppContainer`:** `adminDirectory`, `moderation` (as `ModerationStore`), `taxonomy`, `broadcasts`, `aiConfiguration`, plus `aiRouter`/governor for K07's effect.

**Cross-feature contracts:** F13 (quota/plan limits that `effectiveQuota(planLimit:)` overrides) · F15/F03 (the prompt template K07 edits) · **F16** (K04 receives flagged group messages; K01's "reports awaiting moderation" counter) · F14 (K09's push) · F01 (`AppRole`, `CustomClaims`) · F02/F09 (content kinds that can be reported).

## 10. Offline, localisation, RTL, accessibility

- **Offline.** Every admin store is local-first, so the screens read and write on-device. There is **no sync queue**, so multi-admin divergence is unaddressed — two admins editing the same report on two devices is an open risk, not a solved problem. K01's KPIs must not be presented as live platform truth while the source is a local file.
- **Localisation.** Every visible string comes from `L10n`; `adminStatusActive`, `adminAudit*`, `adminReportStatus*`, `adminBroadcast*` keys already exist. No new key may be added without both catalogues (`tools/check-strings.py`, currently 960 × 2).
- **RTL.** All layout uses leading/trailing (K04's 6 pt colour bar must flip to the trailing edge in Arabic; K02's status chip alignment must follow the text direction).
- **Accessibility.** Each user row and each report card is **one** element with a composed label (name + role + status + age). The 6 pt colour bar is decorative, so the reason must be announced in text. Contrast of the suspended/removed chips must be verified at AX5 rather than assumed. The K09 toggle needs an explicit `On/Off` accessibility value.

## 11. Tasks — `T-F12-01…T-F12-14`

| ID | Type | Screens | Readiness | Change | Blocked by |
|---|---|---|---|---|---|
| T-F12-01 | impl | all | **blocked** | put authorization on the server path: every write goes through a claim-checked callable or the rules; remove the local-first assumption for privileged writes | F12-D1 |
| T-F12-02 | impl | K01 | ready | KPI derivation from the stores, not literals; banner copy corrected | — |
| T-F12-03 | impl | K02 | ready | search + role filter with an empty-result state | — |
| T-F12-04 | impl | K03 | ready | activity log + suspend/reactivate with a captured reason | — |
| T-F12-05 | impl | K03 | **blocked** | refuse self-suspension and last-admin demotion | F12-D2 |
| T-F12-06 | impl | K04 | ready | `removed` / `dismissed` handled chips + queue note (the states the frame draws) | — |
| T-F12-07 | impl | K05 | **blocked** | mandatory decision reason; escalate affordance **only** if the decision says so | F12-D2 |
| T-F12-08 | impl | K06 | **blocked** | merge duplicates + usage count + reorder | F12-D3 |
| T-F12-09 | impl | K07 | **blocked** | per-user vs platform-wide quota — pick one and make the label match the model | F12-D1 |
| T-F12-10 | impl | K07 | ready | cost readout from the AI governor (not `≈ BHD 0.000` as a literal) | — |
| T-F12-11 | impl | K08 | **blocked** | filters, export redaction, redacted-fields indicator | F12-D4 |
| T-F12-12 | impl | K09 | ready | real send path or an explicit "not available in this build" state; never a simulated success | — |
| T-F12-13 | impl | all | ready | one audit entry per privileged action (SEC-F12-03) | — |
| T-F12-14 | **verify** | K01–K09 | **blocked** | run `backend/rules-tests/firestore.rules.test.mjs` and record the result, then the §12 device matrix | F12-D1 |

**Task origins.** F12 had **no handover before the M5 review**, so all fourteen IDs are **newly authored** — derived from doc 02 §6 and the gaps §3 records. They are *not* new feature scope: each maps to a requirement already in doc 02. Mark them `new` when reporting; no F12 task is `orig`.

**Status and readiness (authoritative; supersedes the `ready`/`blocked` column above).**

| ID | Status | What exists | Readiness |
|---|---|---|---|
| T-F12-01 | **D** | local-first stores; UI gate only | **Awaiting product decision / approval** (F12-D1) |
| T-F12-02 | **D** | `AdminDashboardView` with literal KPIs | Ready for implementation |
| T-F12-03 | **A** | `AdminUsersView` search + role filter wired | **Ready for verification** |
| T-F12-04 | **D** | user sheet has the role changer; no activity log, no suspend/reactivate | Ready for implementation |
| T-F12-05 | **D** | neither guard exists | Ready for implementation (approved requirement) |
| T-F12-06 | **D** | no `removed`/`dismissed` chips or queue note | Ready for implementation |
| T-F12-07 | **D** | no reason capture, no Escalate | Ready for implementation (approved requirement) |
| T-F12-08 | **C** | `TaxonomyManageView` CRUD exists; usage/merge/reorder absent | Partially actionable (usage count now; merge needs a cascade rule) |
| T-F12-09 | **D** | one platform-wide override vs a *per-user* label | **Awaiting product decision** (F12-D1) |
| T-F12-10 | **D** | cost readout is a literal (`≈ BHD 0.000`) | Ready for implementation |
| T-F12-11 | **C** | `AuditLogView` + `ShareLink`; no filters, no redaction | Partially actionable (filters now; export/redaction design) |
| T-F12-12 | **C** | `BroadcastComposerView` exists; send path unused | Ready for implementation |
| T-F12-13 | **C** | `AuditEntry` with 8 actions; emission per surface unverified | Ready for implementation |
| T-F12-14 | **I** | rules suite present, never executed | Partially actionable (run it now) |

**All F12 code is M4 Shahad's.** Nothing in this register is Fatema's work; the tasks re-use and extend it, and her authorship line stays out of it.


## 12. Per-screen pass / fail scenarios

| Screen | Pass scenario | Fail scenario |
|---|---|---|
| **K01** | signed in as admin → KPIs match the stores · banners appear only when their condition holds | a student sees the link · KPI shows a literal that never changes |
| **K02** | filter `Tutors` → only tutor rows; search `sal` → one row | suspended account renders as active · filter chip changes label but not the list |
| **K03** | Student → Tutor asks for confirmation, applies, writes one audit row, log shows it | self-demotion succeeds · last admin demoted · second tap applies the change twice |
| **K04** | `Review` opens the report; after removal the row shows `removed` and the footer count drops | handled row still shows `Review` · count says 3 after two decisions |
| **K05** | decision without a reason is refused inline; with a reason it is recorded and audited | decision saved with an empty reason · the reason never reaches the audit row |
| **K06** | merge two tags → one term, usage totals preserved; reorder persists | merge loses the usage count · duplicates reappear after relaunch |
| **K07** | switch to `Offline only` + quota 5 → save → next generation is refused at 5 | save succeeds but the router keeps the old policy · label says per-user, applies globally |
| **K08** | filter by actor and date → only those rows; export omits redacted fields | export contains a redacted field · a row can be edited in place |
| **K09** | subject empty → Send disabled; fill it → confirm → real send path; the success card is not faked | "sent" success with nothing sent (the K09 prototype note) · send twice on double tap |

## 13. Tests

**Existing, not run:** none identified for `Core/Admin` beyond store round-trips; `backend/rules-tests/firestore.rules.test.mjs` exists and is **NOT RUN**.
**Required:** role-change authorization (positive **and** negative) · append-only audit (attempt update/delete → refused) · decision-without-reason refusal · self-suspension refusal · last-admin refusal · taxonomy merge preserving usage · quota override effective at the router · broadcast send-once · K01 KPI derivation · one negative test per §12 fail row.

## 14. Pending decisions and Definition of Done

| ID | Decision | Blocks |
|---|---|---|
| ID | Decision | Evidence in the repository | Blocks |
|---|---|---|---|
| **F12-D1** | **Authorization and quota, separately.** Keep **mandatory server-side authorization**; keep the **documented per-user daily budget**. The exact write path (rules vs callable) and the F13 integration contract **require approval** | `docs/05` line 33 (*auditLog — CF only*); `backend/firestore.rules` `isAdmin()`; `docs/04` line 175 (*Per-user daily AI budget*) | T-F12-01, T-F12-09, T-F12-14 |
| **F12-D2** | **Retain mandatory reasons, Escalate, self-suspension protection and last-admin protection.** These are **approved requirements**, not selectable features; what remains is implementation detail | `docs/02` §4 (*self-suspension blocked · last admin blocked*); `docs/03` **K04** (*Approve / Remove / Escalate*); `ContentReport.decisionReason` | T-F12-05, T-F12-07 |
| **F12-D3** | **Retain taxonomy merge, reorder and usage count.** Approved requirements are not deferred because a frame omits them | `docs/03` **K06** (*drag-reorder, merge duplicates, usage count per tag*) | T-F12-08 |
| **F12-D4** | **Retain filters, export and redaction.** The exact **export format** and the **redacted-field list** are technical proposals unless already approved | `docs/03` **K08** (*filterable, export, redacted-fields indicator*) | T-F12-11 |

**Client-only checks are not authorization.** The `if session?.role == .admin` gate in `SignedInHomeView` hides an entry point; it enforces nothing. **Subscription limits, per-user consumption, admin overrides and platform-wide configuration are four different things** — the first belongs to F13, the second to `aiUsage/{uid}/days/{day}`, the third to `AIConfiguration.dailyQuotaOverride`, and conflating them is what produced the K07 label/model mismatch.

**Definition of Done:** builds on Simulator and device · `check-strings` + `check-tokens` pass · every K-screen's pass **and** fail scenario demonstrated · the static rules **executed** against emulator (that is the difference between a written rule and a proven one) · Arabic RTL verified for the colour bar and chips · AX5 + VoiceOver walked · dark **and** approved light for the five screens that have one, with the four missing light references recorded as missing · screenshots filed · M4's authorship intact in history · one audit entry per action proven by a test.

## 15. Verified design synchronization (M06)

> **Added by the design-sync pass.** Everything above is preserved unchanged; this section records the
> verified frame identity, what changed against the previous design, and the implementation guidance that
> follows from it. Machine index: [`docs/design/DESIGN-MANIFEST.json`](../design/DESIGN-MANIFEST.json) →
> feature `F12`. Specifications: `docs/design/specifications/f12/`.

### 15.1 Verified references (17)

| Screen | Node | Figma frame | PNG (permanent path) | sha256 | Specification | Class | Status | Conflicts |
|---|---|---|---|---|---|---|---|---|
| K01 | `85:2881` | `DARK_109_Home_Dashboard_Admin_Shahad_202305767` | `K01-home-dashboard-admin-dark-85-2881.png` | `6453bd9c529c` | `DARK-109-Home-Dashboard-Admin-Shahad-202305767__85-2881.json` | canonical | unchanged | — |
| K02 | `85:2927` | `DARK_110_Admin_Users_List_Shahad_202305767` | `K02-admin-users-list-dark-85-2927.png` | `55d93133d6f7` | `DARK-110-Admin-Users-List-Shahad-202305767__85-2927.json` | canonical | unchanged | — |
| K03 | `85:2970` | `DARK_111_Admin_User_Detail_Shahad_202305767` | `K03-admin-user-detail-dark-85-2970.png` | `fb40f53da9f1` | `DARK-111-Admin-User-Detail-Shahad-202305767__85-2970.json` | canonical | unchanged | — |
| K04 | `85:3004` | `DARK_112_Admin_Moderation_Queue_Shahad_202305767` | `K04-admin-moderation-queue-dark-85-3004.png` | `5611c5896de7` | `DARK-112-Admin-Moderation-Queue-Shahad-202305767__85-3004.json` | canonical | unchanged | — |
| K07 | `85:3040` | `DARK_115_Admin_AIConfig_Settings_Shahad_202305767` | `K07-admin-aiconfig-settings-dark-85-3040.png` | `c79d83fb0f94` | `DARK-115-Admin-AIConfig-Settings-Shahad-202305767__85-3040.json` | canonical | unchanged | — |
| K05 | `936:1507` | `DARK_113_Admin_FlaggedReports_Shahad_202305767` | `K05-admin-flagged-reports-dark-936-1507.png` | `3b01ca57a9c2` | `DARK-113-Admin-FlaggedReports-Shahad-202305767__936-1507.json` | canonical | unchanged | — |
| K06 | `936:1550` | `DARK_114_Admin_Taxonomy_Manage_Shahad_202305767` | `K06-admin-taxonomy-manage-dark-936-1550.png` | `70db393d150a` | `DARK-114-Admin-Taxonomy-Manage-Shahad-202305767__936-1550.json` | canonical | unchanged | — |
| K08 | `936:1604` | `DARK_116_Admin_AuditLog_Shahad_202305767` | `K08-admin-auditlog-dark-936-1604.png` | `d6b6f3f4bba0` | `DARK-116-Admin-AuditLog-Shahad-202305767__936-1604.json` | canonical | unchanged | — |
| K09 | `936:1646` | `DARK_117_Admin_Broadcast_Shahad_202305767` | `K09-admin-broadcast-notification-dark-936-1646.png` | `033127083c7b` | `DARK-117-Admin-Broadcast-Shahad-202305767__936-1646.json` | canonical | unchanged | — |
| `111b` (state) | `1915:409` | `DARK_111b_Admin_User_Detail_DrAlhaddad_Shahad_202305767` | `111b-admin-user-detail-dr-alhaddad-dark-1915-409.png` | `12f0ef2e7b97` | `DARK-111b-Admin-User-Detail-DrAlhaddad-Shahad-202305767__1915-409.json` | variant | **new** | — |
| `111c` (state) | `1915:500` | `DARK_111c_Admin_User_Detail_SpamUser42_Shahad_202305767` | `111c-admin-user-detail-spam-user42-dark-1915-500.png` | `11387976da83` | `DARK-111c-Admin-User-Detail-SpamUser42-Shahad-202305767__1915-500.json` | variant | **new** | — |
| `111d` (state) | `1915:591` | `DARK_111d_Admin_User_Detail_ShahadAshoor_Shahad_202305767` | `111d-admin-user-detail-shahad-ashoor-dark-1915-591.png` | `ed7f5aa7a839` | `DARK-111d-Admin-User-Detail-ShahadAshoor-Shahad-202305767__1915-591.json` | variant | **new** | — |
| `113b` (state) | `1915:717` | `DARK_113b_Admin_FlaggedReport_OffTopic_Shahad_202305767` | `113b-admin-flagged-report-off-topic-dark-1915-717.png` | `5835c8c59957` | `DARK-113b-Admin-FlaggedReport-OffTopic-Shahad-202305767__1915-717.json` | variant | **new** | — |
| `113c` (state) | `1915:772` | `DARK_113c_Admin_FlaggedReport_AbusiveChat_Shahad_202305767` | `113c-admin-flagged-report-abusive-chat-dark-1915-772.png` | `8927a27905f5` | `DARK-113c-Admin-FlaggedReport-AbusiveChat-Shahad-202305767__1915-772.json` | variant | **new** | — |
| `113d` (state) | `1915:862` | `DARK_113d_Admin_MessageReporter_Shahad_202305767` | `113d-admin-message-reporter-dark-1915-862.png` | `4d3d32ba8ab9` | `DARK-113d-Admin-MessageReporter-Shahad-202305767__1915-862.json` | variant | **new** | — |
| `114b` (state) | `1937:471` | `DARK_114b_Admin_Subject_Detail_Shahad_202305767` | `114b-admin-subject-detail-dark-1937-471.png` | `6da4182e0880` | `DARK-114b-Admin-Subject-Detail-Shahad-202305767__1937-471.json` | variant | **new** | — |
| `117b` (state) | `1947:464` | `DARK_117b_Admin_Broadcast_Audience_Shahad_202305767` | `117b-admin-broadcast-audience-dark-1947-464.png` | `5becdb96dd14` | `DARK-117b-Admin-Broadcast-Audience-Shahad-202305767__1947-464.json` | variant | **new** | — |

All 17 links use the Figma deep-link form `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<node>`;
the full URL, `sha256`, approval status and conflict detail per screen are in the manifest.

### 15.2 What changed against the previous design

Eight references are new — all **data variants** of existing admin screens: user detail (`111b` Dr Alhaddad, `111c` SpamUser42, `111d` Shahad Ashoor), flagged reports (`113b` off-topic, `113c` abusive chat, `113d` message reporter), subject detail (`114b`) and broadcast audience (`117b`). The 9 canonical K01–K09 frames are unchanged.

Newly published here: `111b` (1915:409) · `111c` (1915:500) · `111d` (1915:591) · `113b` (1915:717) · `113c` (1915:772) · `113d` (1915:862) · `114b` (1937:471) · `117b` (1947:464).

### 15.3 Task continuation (no new task ids)

The task ids already used in this handover are **unchanged** — 4 found: `F12-D1`, `F12-D2`, `F12-D3`, `F12-D4`. This sync adds **no** new id, subtask or part.

Where §15.5 adds a state, extend **the task that already owns that screen** rather than opening a new
one: the screen listed in the group label is the anchor, and the existing task for that screen keeps its id, its
acceptance line and its commit scope.

### 15.4 Implementation guidance (SwiftUI)

- Populate the existing detail screens from real data; do not create eight new views. A preview fixture per variant proves the layout without seeding production data.
- **Preserve:** K01–K09 behaviour — these additions are data states, so no screen is replaced.
- **Tokens and components only.** Build with `ColorTokens`, `TypeScale`, `Spacing` and the components this
  feature already uses. The frames are Inter at 390 × 844; the app is SF Pro with Dynamic Type to AX5 and
  Arabic mirroring, so read a frame for relationship and emphasis — never for an x/y to copy.
- **A design export is not approval.** Only `APPROVED_REFERENCE` files are linked by a handover; the rest are
  verified references awaiting a decision. Extraction never confers approval.

### 15.5 States, navigation and validation

- **User-detail and flagged-report variants (111b–d, 113b–d)** — The same detail layouts with different account and report data, including reporter attribution.
- **Subject detail (114b) and broadcast audience (117b)** — Subject/taxonomy detail with linked content, and the audience selector with the chosen cohort shown.

### 15.6 Acceptance scenarios for the newly published frames

| # | Pass | Fail |
|---|---|---|
| 1 | Each variant renders its data shape: long names wrap, a spam account shows its flags, and a report shows reporter and offending excerpt. | A variant is treated as a new screen, or long names / missing avatars break the layout. |
| 2 | A subject edit returns to the list with the change visible; a broadcast shows its audience before sending. | The audience is implied rather than shown, or a subject edit creates a duplicate. |


### 15.7 Unresolved and flagged

- docs/17 §7 keeps these as unverified candidates; the manifest publishes them as references, not canonical screens.
- **Rejected, never implementation scope:** D29 Exam Boost · D30 Study-to-Unlock (doc 02, doc 17 §8). Their
  frames are listed in the manifest under `rejected` and carry no permanent path.
- **Deferred frames** (no documented screen id or feature) are listed under `deferred` in the manifest and are
  deliberately unpublished.

<!-- RECON-2026-11-29 -->
## 15. Sprint reconciliation — 2026-11-29 (18 points)

*Reconciled from repository evidence — manifest, specifications, Swift sources, git history. Not runtime-verified;
Figma simulation is not implementation evidence.*

1. **Requirements and approved decisions.** §4 stands unchanged. No item reconciled below depends on an unresolved
   decision (`docs/20-DECISION-REGISTER.md` §11 `U1–U10`); the design of every reference below already exists, so the
   work can start now. Implementing a `U` item's outcome without a recorded decision is out of scope.
2. **Authoritative ownership.** §3 stands unchanged and is the only authority. `docs/22-OWNERSHIP-CHANGE-PROPOSAL.md`
   is **not in force** and grants nobody anything.
3. **Tasks, subtasks and parts.** Existing official identifiers are preserved exactly; nothing is renumbered. The 151
   ids in `docs/23-TASK-ID-REGISTER.md` are **preserved as proposals — not activated, approved or authoritative** — do not cite them as tasks.
4. **Existing implementation and history.** **14 files indexed** · **0** self-declared `TODO`/`FIXME` markers · **14 `NOT ANALYSED`**. The `REUSE`/`COMPLETE` classes this line previously carried were **retracted** by revision 2 of `docs/SWIFT-FILE-MAPPING.md`; the 10 files it called "COMPLETE" contained no marker at all. `NOT ANALYSED` records that the requirement-by-requirement comparison has **not** been executed — it is **not** a completeness claim. Tests in `ios/StudyForge/StudyForgeTests`: 92 files (shared).
   Historical authorship and commit history are untouched by this reconciliation.
5. **Previous versus updated Figma.** 17 references are live-verified for this
   feature (0 production, 0 sample, 0 test-only, 17 unclassified legacy). Amendment
   `SUPPLEMENTARY-27` in `DESIGN-MANIFEST.json` records the 27 frames added on this date; nothing was removed.
6. **Screens, node ids and direct links.** Every row below resolves on disk; the Figma link is
   `https://www.figma.com/design/uzTHnydXGeZSmIm5k2cLv/?node-id=<node with `-` for `:`>`.

| Screen | Node | Class | Approval | PNG | Spec |
|---|---|---|---|---|---|
| `—` | `1915:409` | variant / unclassified | NOT_APPROVED | `111b-admin-user-detail-dr-alhaddad-dark-1915-409.png` | `DARK-111b-Admin-User-Detail-DrAlhaddad-Shahad-202305767__1915-409.json` |
| `—` | `1915:500` | variant / unclassified | NOT_APPROVED | `111c-admin-user-detail-spam-user42-dark-1915-500.png` | `DARK-111c-Admin-User-Detail-SpamUser42-Shahad-202305767__1915-500.json` |
| `—` | `1915:591` | variant / unclassified | NOT_APPROVED | `111d-admin-user-detail-shahad-ashoor-dark-1915-591.png` | `DARK-111d-Admin-User-Detail-ShahadAshoor-Shahad-202305767__1915-591.json` |
| `—` | `1915:717` | variant / unclassified | NOT_APPROVED | `113b-admin-flagged-report-off-topic-dark-1915-717.png` | `DARK-113b-Admin-FlaggedReport-OffTopic-Shahad-202305767__1915-717.json` |
| `—` | `1915:772` | variant / unclassified | NOT_APPROVED | `113c-admin-flagged-report-abusive-chat-dark-1915-772.png` | `DARK-113c-Admin-FlaggedReport-AbusiveChat-Shahad-202305767__1915-772.json` |
| `—` | `1915:862` | variant / unclassified | NOT_APPROVED | `113d-admin-message-reporter-dark-1915-862.png` | `DARK-113d-Admin-MessageReporter-Shahad-202305767__1915-862.json` |
| `—` | `1937:471` | variant / unclassified | NOT_APPROVED | `114b-admin-subject-detail-dark-1937-471.png` | `DARK-114b-Admin-Subject-Detail-Shahad-202305767__1937-471.json` |
| `—` | `1947:464` | variant / unclassified | NOT_APPROVED | `117b-admin-broadcast-audience-dark-1947-464.png` | `DARK-117b-Admin-Broadcast-Audience-Shahad-202305767__1947-464.json` |
| `K01` | `85:2881` | canonical / unclassified | PENDING_REVIEW | `K01-home-dashboard-admin-dark-85-2881.png` | `DARK-109-Home-Dashboard-Admin-Shahad-202305767__85-2881.json` |
| `K02` | `85:2927` | canonical / unclassified | PENDING_REVIEW | `K02-admin-users-list-dark-85-2927.png` | `DARK-110-Admin-Users-List-Shahad-202305767__85-2927.json` |
| `K03` | `85:2970` | canonical / unclassified | PENDING_REVIEW | `K03-admin-user-detail-dark-85-2970.png` | `DARK-111-Admin-User-Detail-Shahad-202305767__85-2970.json` |
| `K04` | `85:3004` | canonical / unclassified | PENDING_REVIEW | `K04-admin-moderation-queue-dark-85-3004.png` | `DARK-112-Admin-Moderation-Queue-Shahad-202305767__85-3004.json` |
| `K05` | `936:1507` | canonical / unclassified | PENDING_REVIEW | `K05-admin-flagged-reports-dark-936-1507.png` | `DARK-113-Admin-FlaggedReports-Shahad-202305767__936-1507.json` |
| `K06` | `936:1550` | canonical / unclassified | PENDING_REVIEW | `K06-admin-taxonomy-manage-dark-936-1550.png` | `DARK-114-Admin-Taxonomy-Manage-Shahad-202305767__936-1550.json` |
| `K07` | `85:3040` | canonical / unclassified | PENDING_REVIEW | `K07-admin-aiconfig-settings-dark-85-3040.png` | `DARK-115-Admin-AIConfig-Settings-Shahad-202305767__85-3040.json` |
| `K08` | `936:1604` | canonical / unclassified | PENDING_REVIEW | `K08-admin-auditlog-dark-936-1604.png` | `DARK-116-Admin-AuditLog-Shahad-202305767__936-1604.json` |
| `K09` | `936:1646` | canonical / unclassified | PENDING_REVIEW | `K09-admin-broadcast-notification-dark-936-1646.png` | `DARK-117-Admin-Broadcast-Shahad-202305767__936-1646.json` |

7. **PNG and JSON specifications.** Every `darkPng` and `specification` above exists, and its SHA-256 is recorded in
   the manifest and re-verified after this edit (0 missing, 0 mismatched).
8. **Business rules.** §5 stands unchanged. The reconciled frames add *presentation* of states already governed by
   those rules; no new rule is inferred from a picture.
9. **Validation and authorization.** Unchanged. Where a state exists only in a supplementary frame, authority still
   comes from the rule and the server, never from the mock.
10. **Cross-feature dependencies.** `docs/21-CROSS-FEATURE-CONTRACTS.md` `C-01…C-13`; screen-id collisions
    (`C09`) mean a screen id is only meaningful together with its feature id.
11. **Required implementation changes.** Reuse the files below — **do not recreate working code**. Files marked
    `COMPLETE` carry an unfinished marker (`TODO`/`FIXME`/`fatalError`/placeholder) and are the real work queue;
    files marked `REUSE` need verification and tests only.

    Unfinished today: `AdminUsersView.swift`, `AdminUsersViewModel.swift`, `AuditLogView.swift`, `AuditLogViewModel.swift`, `BroadcastComposerView.swift`, `BroadcastComposerViewModel.swift`, `ModerationQueueView.swift`, `ModerationQueueViewModel.swift` ….
12. **Pass/fail scenarios.** Fail unless: the built screen matches its specification's `fingerprint` for text,
    layout, visibility and reactions; every documented state is reachable; every reaction lands on a real
    destination; authorization is enforced server-side as well as in the view. Pass = those hold and a test exists.
13. **Pending decisions.** None blocking the above. Items that would change *scope* are `U1–U10`; do not pre-empt.
14. **Definition of Done.** Screens implemented to spec · unfinished markers removed · tests added for each state ·
    no new business rule invented · design references cited by node id · ownership and task ids unchanged.
15. **December 5 deliverables.** The screens in point 6 that this feature owns, their states, and passing tests;
    everything in point 16 stays out of the sprint.
16. **Later work.** Re-extraction/hash diff of frames not re-verified in this pass, manual Present-Mode testing, and
    any feature work blocked on `U1–U10`.
17. **Evidence.** `docs/design/DESIGN-MANIFEST.json` (262 refs), `docs/design/specifications/**`, `git log`,
    `docs/design/_fresh/recon-audit.json` (audit result), `docs/SWIFT-FILE-MAPPING.md` (full file-level table).
18. **Status.** *Reconciled — documentation and design evidence only. No runtime claim, no authorization claim.*

## §19 Package 4 readiness (2026-11-29)

Reconciled against [`docs/IMPLEMENTATION-READINESS-2026-11-29.md`](../IMPLEMENTATION-READINESS-2026-11-29.md). For **F12**: **17** reference entries (**9** canonical, **0** design-only), **9** still `PENDING_REVIEW`, **0** flagged by a manifest conflict, **14** rows in the per-feature index of `docs/SWIFT-FILE-MAPPING.md`, and **0** item(s) in the ten-item evidence-backed queue.

**Status: documentation and design evidence reconciled — no runtime claim.** **No** self-declared marker exists in F12's indexed files, and that is **not** evidence of completeness — the authorization gap (§7) and the unexecuted rules are the real open items. Owner and pending decisions are in the readiness document §1 and §4.

## 14. Requirement-level verification of `T-F12-01…14` (2026-11-30)

**No id is renumbered and no status letter is removed** — this section records what the code shows *now*, and corrects
two rows whose recorded status has moved. **Runtime `NOT RUN`.**

| ID | Recorded (§11) | What the code shows (2026-11-30) | Correction / next |
|---|---|---|---|
| `T-F12-01` | D — local-first, UI gate only | confirmed: `FileAdminDirectoryStore` etc.; `SignedInHomeView` gates the link by `role == .admin` | unchanged; **`F12-D1` still blocks** |
| `T-F12-02` | D — literal KPIs | `AdminDashboardViewModel` (2 funcs) + `AdminDashboardView` | unchanged |
| `T-F12-03` | **A** — search + role filter wired | `AdminUsersViewModel` (8 funcs), `AdminUsersView` (5) | unchanged; **verify only** |
| `T-F12-04` | D — role changer only, no suspend | **stale**: `setRole(_:for:)` (`:109`) **and** `toggleSuspension(_:)` (`:120`) exist, with `suspendConfirmTitle`/`suspendConfirmBody` (`:79–80`) | **PARTIAL** — suspend is implemented with a confirmation; the **activity log** is the missing half |
| `T-F12-05` | D — neither guard exists | confirmed: no self-suspension and no last-admin check in `AdminUsersViewModel` | **MISSING** — an approved requirement, implementable now |
| `T-F12-06` | D — no `removed`/`dismissed` chips | `ModerationQueueViewModel` holds `ModerationDecision` with a **status per decision** and an `auditAction` | **PARTIAL** — verify the chips render from `decision.status` |
| `T-F12-07` | **D — "no reason capture"** | **stale**: `ModerationQueueViewModel` has `reasonFilter` (`:69`), **`reasonError`** (`:75–80`) and the file states *"the decision write is refused until a reason [is given]"*; the reason string is held by the detail sheet **on purpose** (*"switching reports cannot carry the previous reason over"*) | **PARTIAL** — the rule is enforced in the view model; verify the sheet + the store write; the **Escalate** affordance stays decision-gated (`F12-D2`) |
| `T-F12-08` | C — CRUD exists, no merge/usage | `TaxonomyManageViewModel` (15 funcs) + `TaxonomyMergeSheet` | unchanged; merge needs a cascade rule (`F12-D3`) |
| `T-F12-09` | D — platform-wide override vs per-user label | `AIConfiguration.effectiveQuota(planLimit:)` is the seam; the label/model mismatch stands | **`F12-D1` blocks** |
| `T-F12-10` | D — cost readout is a literal `≈ BHD 0.000` | **not found** in `AIAdminView`/`AIAdminViewModel` (`grep`) | **re-check `Core/Admin/AIConfiguration.swift`** before building; the claim may describe an older build |
| `T-F12-11` | C — no filters, no redaction | `AuditLogViewModel` (6 funcs); `ShareLink` export present | unchanged; redaction is `F12-D4` |
| `T-F12-12` | C — composer exists, send path unused | `BroadcastComposerViewModel` (10 funcs) | unchanged: implement a real send or an explicit *not available in this build* — **never a simulated success** |
| `T-F12-13` | C — `AuditEntry` 8 actions, emission unverified | **the seam is `any AIConfigurationStore`** in every admin view (`AdminDashboardView:138,159,169,177,185`; `AdminUsersView:27`) | **verify** that this store records **append-only** entries and that it is the intended seam (C-10). One entry per privileged action remains unproven |
| `T-F12-14` | I — rules suite never executed | `backend/rules-tests/firestore.rules.test.mjs` present; result **NOT RUN** | run it; record verbatim |

**The three-layer authorization statement (§7) is confirmed by code and must be repeated in any demo:** UI gate
(cosmetic) → stored `CustomClaims.role` (decoded, defaulting to `.student`) → **static, unexecuted** `firestore.rules`.
Client-side denial is **not** server enforcement, and the shipping build writes admin data locally.

**Authorship:** all F12 code is **M4 Shahad's**; this register adds no authorship claim and no reattribution.
**Not inspected:** `AuditLogViewModel`, `TaxonomyManageViewModel`, `BroadcastComposerViewModel`, `AIAdminViewModel`
bodies, and the `Core/Admin` store bodies.
