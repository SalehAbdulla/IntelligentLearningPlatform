# 02, Feature List & Ownership

> Rubric area **b · Features List, 4 marks**. Requirement text, verbatim:
> *"Submit a structured feature list. Include feature name, user role, main task, flow, developer, and tester. Use at least three user roles. Each student must develop at least two features. Include one approved advanced feature assigned to one or two developers."*

**How this document satisfies it, point by point:**

| Requirement | Where satisfied |
|---|---|
| Structured feature list | §4 master table (`ID · Feature · Role · Main task · Flow · Developer · Tester`) |
| Feature name | §4, column *Feature* |
| User role | §4, column *Role*, 4 distinct roles used |
| Main task | §4, column *Main task* (user-perspective outcome) |
| Flow | §4, column *Flow* (compact) + expanded sub-task steps in §6 |
| Developer | §4, column *Developer* |
| Tester | §4, column *Tester* |
| ≥3 user roles | 4 roles: Student, Tutor, Study Group Member, Admin |
| Each student ≥2 features | §3 workload-balance table: every member owns at least 3 (**3 / 3 / 3 / 3 / 4** as developer from 1 Dec 2026) |
| One advanced feature, 1–2 developers | §5, **F15 AI Study Companion**, developers M2 + M3 |

---

## 1. Ownership convention

Feature IDs are **stable** and referenced across every other document (`F03` → screens `D01–D07` → Firestore collections → test cases → rubric evidence). Never renumber; supersede instead.

| Prefix | Meaning |
|---|---|
| `F01…F14`, `F16…F17` | Standard feature |
| `F15` | Approved **advanced** feature (co-owned) |
| `M1…M5` | Team member handle (see §2) |
| `P0 / P1 / P2` | Priority tier, P0 = MVP must ship, P1 = should ship, P2 = stretch |

---

## 2. Team roster

> ✅ **Group size: 5 members, the brief's own default.** The brief states *"each group should consist of 5 members only."* Between 28 Sep and 14 Oct the group ran with **four** (the tutor confirmed four was acceptable, decision D16), and the fifth seat was **empty**. On **14 Oct 2026 Fatema Ghareeb joined**, filling that seat, so the group now **matches the brief's default exactly** and the earlier four-member deviation is closed. The features redistributed while the seat was empty were **F11→M2, F12→M4, F13→M3** *(superseded 23 Nov 2026 by the submitted allocation — see the box below)*; M5 also owns the two features added with her, **F16** and **F17** (§2.1). **Record the tutor's approval of the fifth member here for the audit trail:** `Approved by: ____________ on ____________`.

| Handle | Name | Student ID | Role in team | Features owned | Frame suffix | Count |
|---|---|---|---|---|---|---|
| **M1** | **Saleh Abdulla** | `202300540` | Data, Auth & Tutor lead | **F01, F02, F14** | `Saleh_202300540` | 3 |
| **M2** | **Mohammed Almadhoon** | `202401702` | AI/ML lead | **F03, F04, F11**, **F15 (co)** | `Mohammed_202401702` | 3 + shared |
| **M3** | **Tasbeeh Saeed** | `202305409` | Architecture & Payments lead | F06, F07, **F13**, **F15 (co)** | `Tasbeeh_202305409` | 3 + shared |

> **M3's student ID — the one value to read carefully.** Her ID was recorded as `202300549` until
> **23 Oct 2026**, when two digits were found transposed and it was corrected to **`202305409`** at
> her request. Every **identity** reference and every **frame suffix** now carries `202305409`
> (renamed on 24 Oct 2026; see `deliverables/prototype/figma-content-audit.md` F3).
> **`.mailmap` is the deliberate exception:** her twelve merged commits are authored under
> `202300549@student.polytechnic.bh`, and rewriting merged history is not an option, so that address
> is kept as an **alias** so `git shortlog` still credits her. Deleting it would orphan all twelve.
| **M4** | **Shahad Ashoor** | `202305767` | UI/UX, Collaboration & Library lead | **F08, F09, F10** | `Shahad_202305767` | 3 |
| **M5** | **Fatema Ghareeb** | `202304804` | Recall, Admin & Content lead | **F05**, **F12**, **F16**, **F17** | — (owns four features; their frames were drawn by the original authors) | 4 |

**How the assignment was made:** the two heaviest workstreams (the F01/F02 data foundation and the F15 advanced feature) were matched to technical fit rather than spread evenly, and the two members sharing F15 (M2 + M3) were deliberately given **disjoint** feature areas so neither can block the other. Every member owns at least two features, above the rubric's minimum, and the four feature areas map cleanly onto the four rubric roles (Student = M1, Tutor = M2, Admin = M5, Study Group Member = M4/M5).

> **SUPERSEDED 23 Nov 2026 — the assignment below is the submitted one, and it differs in four places.**
> The **submitted Figma PDF** is authoritative for feature ownership. Four features changed hands:
> **F02** M1 → **M4**, **F04** M2 → **M5**, **F11** M2 → **M1**, **F12** M4 → **M5**.
> The paragraph above and the §3 rationale rows for F11/F12 record the *previous* allocation and are kept
> as history, not as instructions. `tools/check-lane.sh`, the master table (§4), the rotation table (§7),
> [doc 13](13-PER-MEMBER-TASKS.md), [doc 14](14-COLLEAGUE-AI-AGENT-PROMPTS.md) and the four
> `TODO-Mx` files all carry the submitted assignment. Anyone reading only §3 should read this box first.

### 2.1 Editing access is not the same as ownership (recorded 23 Nov 2026)

**Two people may edit any file in the repository.** M1 (Saleh) and M3 (Tasbeeh) hold
**project-wide editing access** — every feature `F01`–`F17`, `Core/`, `StudyForgeTests/`, `docs/`,
`deliverables/`, `tools/`, `backend/`, `research/`, `.github/` and the root project files. **This
changes permissions only.** Implementation ownership above is untouched: M3 still develops F06,
F07, F13 and her half of F15; she can now also review, fix or unblock anyone else's code.

**The two are granted by different mechanisms, and that is deliberate:**

- **M1 — `OWNER_MODE=1` plus the `OWNED_DIRS` array.** His lane already owns the project level
  (`docs/`, `deliverables/`, `tools/`, `research/`, `backend/`, `.github/`, `.vscode/` and the five
  root files); the change adds `ios/StudyForge/StudyForge/` and `ios/StudyForge/StudyForgeTests/`
  to `OWNED_DIRS`. No `PROJECT_WIDE` flag is needed for him, and setting one would be misleading.
- **M3 — `PROJECT_WIDE=1` plus her `DIRS` array.** She is a *member* lane, and the matcher evaluates
  `DIRS` only when `OWNER_MODE` is 0 — so the same roots are added to `DIRS`, and the flag does the
  two things a member lane otherwise could not: it relaxes the member `FORBIDDEN_RE` (which blocks
  `docs/`, `deliverables/`, `backend/`, `tools/`, `.github/`) and it lifts the feature carve-out
  veto, both **for her alone**. `FEATURES` still prints F06/F07/F13/F15.

Two things stay exactly as they were: `.xcodeproj` and `.xcworkspace` are refused to both of them,
and `main`/`develop` remain closed to everyone but the owner with `--allow-protected`. M2, M4 and M5
keep their feature-specific lanes unchanged. **One limit survives inside the broad grant:** the
`research/sprints/` and `research/cheatsheets/` rules run *before* the directory check, so M3 may
still edit only **her own** contribution log and cheat sheet — another member's evidence stays
refused to her, as it does for everyone else. **GitHub-side rights are separate from this local
script:** neither `PROJECT_WIDE` nor `OWNER_MODE` grants a push, a review or a merge; merging into
`develop`/`main` remains Saleh's alone, and these local changes reach the team only after an
approved push and merge.

### 2.3 Approved feature groups (M-A – M-J) — **allocation effective 1 December 2026**

> **Effective date: 1 December 2026.** This is the allocation **confirmed by M3 Tasbeeh Saeed on 1 Dec 2026**
> as the intended new baseline, and it supersedes the 23 Nov 2026 grouping. **The superseded grouping is
> preserved verbatim — not rewritten — in the [1 Dec 2026 ownership transition record](25-OWNERSHIP-TRANSITION-2026-12-01.md)
> §2, which also lists every previous/current group mapping.** **This table governs** where any other
> document disagrees.
>
> **Formal-governance status — state it plainly.** This record is a **confirmation**, not an approval chain.
> It is **not** a record of unanimous team approval, of the team leader's assessment-compatibility
> confirmation, of tutor approval, or of university assessment verification. Rules [doc 24](24-PROJECT-RULES.md)
> `OWN-02` and `OWN-06` require those separately (§2.3.1), and they remain **outstanding**. No approval
> message, timestamp or exemption is invented here.
>
> **Provenance note (added 1 Dec 2026).** This table previously carried no provenance line, because the earlier
> citation — *"the submitted Prototype Submission README (page 2)"* — could **not** be verified in this
> repository and was removed rather than repeated. **It was not removed as false.** The three-page Prototype
> Submission README is the separately-supplied PDF **`Section01 - Group03(4).pdf`**, which is **not present in
> this repository and was not inspected**; M3 reports that it **does** contain allocation tables. **If that PDF
> confirms this ten-group table, the original citation was correct and should be restored, cited to the PDF.**
> Full limitation note: [doc 26 §1](26-ACADEMIC-ALLOCATION-RECONCILIATION-2026-12-01.md).
>
> **Eight of the ten labels changed meaning.** Only **M-F** (F08+F09) and **M-J** (F15) kept their contents.
> Any older sentence citing **M-A, M-B, M-C, M-D, M-E, M-G, M-H** or **M-I** refers to the *previous*
> membership. Read it against the superseded mapping in the
> [transition record §2](25-OWNERSHIP-TRANSITION-2026-12-01.md) before acting on it.

| Group | Features | Developer | Tester | Historical contributors (verified from `git log --all`, 1 Dec 2026) |
|---|---|---|---|---|
| **M-A** | **F01 + F02 + F14** | **M1** Saleh | **M3** Tasbeeh | F01 `App/`, `Features/Auth/`, `Onboarding/`, `ProfileSetup/` — **M1** (56 commits; 1 by M3); F02 `Features/Library/`, `Core/Materials/` — **M1** (21, incl. 3 by M2); F14 `Features/Notifications/` — **M1** (16; 1 by M3) |
| **M-B** | **F03 + F04** | **M2** Mohammed | **M4** Shahad | F03 `Features/Summaries/` — **M2** (129, 5 by M1); F04 `Features/Flashcards/`, `Core/Flashcards/`, `Core/Scheduling/` — **M2** (119, 15 by M1) |
| **M-C** | **F11** | **M2** Mohammed | **M3** Tasbeeh | F11 `Features/Tutor/`, `Core/Tutor/` (13 files on the branch, 41 in PR #168) — **M2** (124), **M1** (38) |
| **M-D** | **F06 + F07** | **M3** Tasbeeh | **M5** Fatema | F06 `Core/Planning/`, `Features/StudyPlan/` — **M3** (24), **M1** (18); F07 `Core/Progress/`, `Features/Progress/` — **M1** (4), **M3** (1) |
| **M-E** | **F13** | **M3** Tasbeeh | **M5** Fatema | F13 `Core/Payments/` (17 files), `Features/Subscription/` — **M1** (31); **M3 has no F13 code commit** — she owns the *responsibility*, not the authorship |
| **M-F** | **F08 + F09** | **M4** Shahad | **M1** Saleh | F08 `Core/Folders/`, `Features/Folders/` — **M1** (10); F09 `Core/Groups/`, `Features/Groups/` — **M1** (22), **M4** (12), **M5** (8) |
| **M-G** | **F10** | **M4** Shahad | **M2** Mohammed | F10 `Core/Bookmarks/`, `Features/Bookmarks/` — **M1** (17), **M4** (7) |
| **M-H** | **F05 + F17** | **M5** Fatema | **M1** Saleh | F05 `Features/Quizzes/`, `Core/Quizzes/` — **M2** (91), **M1** (17); F17 `Core/Recall/` — **M5** (1), **M1** (2); F17's 7 frames were drawn by **M3** |
| **M-I** | **F12 + F16** | **M5** Fatema | **M2** Mohammed | F12 `Core/Admin/`, `Features/Admin/` — **M1** (56); F12's frames were drawn by **M4**. F16 `Core/Groups/Moderation/` — **M5** (3), **M1** (2) |
| **M-J** | **F15** | **M3 + M2** (shared) | **M4** Shahad | Retrieval/generation layer + `Core/AI/` — **M2** (5), **M1** (25); adaptation/planning layer — **M3** (§5 split unchanged) |

**Coverage:** F01 F02 F03 F04 F05 F06 F07 F08 F09 F10 F11 F12 F13 F14 F15 F16 F17 — **17 of 17, each in exactly one group.**

**Group counts — audited, and one is short:**

| Member | Development groups | Testing groups |
|---|---|---|
| M1 Saleh | **1** — M-A | 2 — M-F, M-H |
| M2 Mohammed | **2** + shared — M-B, M-C, M-J | 2 — M-G, M-I |
| M3 Tasbeeh | **2** + shared — M-D, M-E, M-J | 2 — M-A, M-C |
| M4 Shahad | **2** — M-F, M-G | 2 — M-B, M-J |
| M5 Fatema | **2** — M-H, M-I | 2 — M-D, M-E |

> **⚠️ Disclosed discrepancy — not concealed.** The convention recorded in this section has been *"ten groups,
> two per member as developer, two as tester"*. Under the 1 Dec 2026 allocation **testing holds exactly two
> groups for every member, but development does not: M1 holds one group (M-A) while M2–M5 hold two each (M2
> and M3 additionally sharing M-J).** That is a real departure from the earlier convention. It is recorded as
> a **conflict to be raised with the tutor**, not as a satisfied requirement, and no exemption is invented.
> M1's three features as developer still meet the rubric's separate *"at least two features"* floor.

**Reassignment rationale, as supplied on 1 Dec 2026** (recorded as given — nothing is inferred):

- F02 returns to **M1**, who has substantial existing implementation experience on it.
- F04 returns to **M2**, preserving his previous implementation.
- F11 goes to **M2**, preserving all existing Mohammed and Saleh contributions.
- F05 transfers to **M5** to rebalance prospective development responsibilities.
- F12 **stays with M5**. F15 remains a **standalone shared** feature between M2 and M3.
- Ten final groups, seventeen original features, two independent testing groups per member.
- Functionally related features grouped where practical; duplicate implementation avoided.
- All historical contributions and academic evidence preserved.

> **Not claimed: that the workload is balanced.** M5 holds the largest register (F05+F12+F16+F17) and inherits
> F05 — a feature for which she has **no commit** — five days before the 5 Dec 2026 submission. M1 holds the
> smallest development register but is the only member who merges into `develop`/`main`. Both are recorded as
> **deadline risks**; neither was corrected by this administrative task.

#### 2.3.1 Outstanding governance and academic verification

| # | Requirement | Status |
|---|---|---|
| G-1 | `OWN-02` formal approval of the changed group membership | **OUTSTANDING** — the 1 Dec confirmation is M3's, not a formal team record |
| G-2 | Team-leader written confirmation that this ten-group structure (M1 holding one development group) is compatible with the assessment requirements | **OUTSTANDING** |
| G-3 | Reconciliation with the **graded Design Document §7**, which records a *different* allocation | **OUTSTANDING** — the discrepancy register is [doc 25 §10](25-OWNERSHIP-TRANSITION-2026-12-01.md) |
| G-4 | Tutor confirmation where the assessment brief requires it | **OUTSTANDING** — not requested by this task |
| G-5 | Lane/ownership-script reconciliation (`tools/check-lane.sh`) | **DELIBERATELY DEFERRED** — access control needs separate approval (§2.1, `OWN-12`) |


> **Dated note, 1 Dec 2026 — superseded, kept verbatim below.** The proposal described in the box below was
> **partially adopted** by the 1 Dec 2026 allocation in §2.3: F02 → M1 and F11 → M2 were taken; **F12 did
> *not* move to M4** (it stays with M5); and the proposal's F04/F05 treatment was replaced by a **F04 ⇄ F05
> swap between M2 and M5**. The box is left exactly as it was written — it is a **historical record of what was
> proposed**, not a statement of what is now in force. Its stated blocker (a two-developer M-B/M-H) **no longer
> applies**: under the 1 Dec allocation every group has exactly one developer except the shared M-J.

> **Proposed redistribution — recorded elsewhere, NOT applied here.** A proposal to move **F02 → M1**,
> **F11 → M2** and **F12 → M4** (with **F09 staying with M4**) is written up in
> [doc 22 · Ownership change proposal](22-OWNERSHIP-CHANGE-PROPOSAL.md). It is **PRELIMINARILY APPROVED by
> one member and not team-approved**, so **every table in this document — §2 roster, §2.3 groups, §3
> rationale, §4 master table and §7 testing rotation — remains exactly as recorded and authoritative.**
> Nothing above was renumbered, re-worded or re-attributed for it, and no frame is renamed by it: per
> [doc 03 §1](03-SCREEN-INVENTORY.md), a frame suffix records **who drew the frame**, never who owns the
> feature. If the proposal is ever approved it applies as one reviewed diff (§5 of doc 22), and **only**
> after Saleh confirms that a two-developer **M-B** and **M-H** remains compatible with the assessment
> requirements.


> **Current development responsibility does NOT transfer historical authorship or contribution credit.**
> The `Historical contributors` column names who wrote the code, verified from `git log --author`
> and the file paths. A new developer inherits *responsibility to review, extend and own* that code —
> the legitimate route in [doc 13 §0](13-PER-MEMBER-TASKS.md) — not authorship of it. Commits already
> in history stay attributed to their author, and no commit, author or `.mailmap` entry was changed
> to produce this allocation. Any attribution that could not be verified from Git is not guessed
> here; it is left to a verification pass rather than asserted.

> Why record it here rather than only in the script: a guard that grants more than the ownership
> table admits is a discrepancy a marker finds by reading both. Stated together, the two facts are
> consistent — broad *editing* access, narrow *ownership*.

**Why M5 owns exactly two, and why that is still fair.** M5 joined mid-project and both of her features are **net-new**: each one brings its own Swift module, its own security rules and its own tests, so there is no existing polished code to inherit. Counted by code she owns **two new modules** (`Core/Groups/Moderation/` and `Core/Recall/`), and by testing she carries a full **three-feature rotation** (F01, F05, F13). **The F16/F17 Figma frames are not counted to her:** the brief requires frames to be named *by developer*, and the 13 screens, their 13 dark variants and the 13 wireframes were drawn by M1 (F16) and M3 (F17), so those frames carry those two names. Effort, not feature count, is the fairness metric here, and §3 makes that auditable.

### 2.1 The fifth seat: redistributed while empty, then filled on 14 Oct

The brief's default is five members. Between **28 Sep and 14 Oct 2026** the group ran with **four**, and the fifth seat's workstream was redistributed on the principle of **adjacency**, each feature placed next to work its new owner already had, so nobody had to learn an unrelated domain:

| The empty seat's feature | Reassigned to | Why it fits | Group's frames |
|---|---|---|---|
| **F11** Tutor Content Studio | **M2** (Mohammed) | The tutor review queue is an AI-content feature, the same generation pipeline and provenance model M2 already owns in F03–F05 | Group J (10) |
| **F12** Admin Content Management | **M4** (Shahad) | Admin is moderation, permissions and taxonomy, the same permission and sharing primitives M4 already builds for F08–F09 | Group K (9) |
| **F13** Subscription & Payments | **M3** (Tasbeeh) | Payments is Cloud Functions, webhooks and server-side verification, the same server-side architecture M3 already owns | Group L (10) |

**On 14 Oct 2026 the seat was filled: M5 · Fatema Ghareeb (`202304804`).**

Two questions follow, and both have the same answer:

- **Do F11/F12/F13 move back to M5?** **No.** They were redistributed a fortnight ago, are owned and framed, and their Figma frames carry their current owners' student IDs. Reverting them would re-open settled work and churn 29 frames for no benefit. M5 owns the two features added with her.
- **So what does M5 own?** The two features the team added in the same change, **F16** and **F17** (§4, §6). Both are net-new, so M5 authors them from her first commit with no inherited code — which is exactly the evidence problem [doc 13 §9](13-PER-MEMBER-TASKS.md) exists to solve.

**Result:** five members, **3 / 4 / 3 / 4 / 2** features as developer, **48 / 41 / 25 / 27 / 13** frames, and the F15 advanced feature still shared by exactly two developers as the rubric permits. Every feature keeps a named developer **and** a named tester, and every member owns at least two features, the rubric's minimum.

> **Dated note, 1 Dec 2026 — this paragraph is history, not current state.** It records the position at
> 14 Oct 2026. The developer split from 1 Dec 2026 is **3 / 3 / 3 / 3 / 4** (§3, §2.3); the **frame counts are
> unchanged** because a frame suffix records *who drew it*, never who now owns the feature. Nothing above was
> rewritten.

---

## 3. Workload-balance proof (rubric: *"the workload should be fairly distributed"*)

Counted the way the rubric counts it:

| Handle | Member | Features as **developer** | Tests (count) | Screens authored | Figma pages | Weighted effort |
|---|---|---|---|---|---|---|
| **M1** | Saleh Abdulla | 3 | 4 | 54 | 4 (A, B, C, M) | ~3.2 |
| **M2** | Mohammed Almadhoon | **3** + F15 (co) | 3 | 41 | 4 (D, E, F, J) | ~3.3 |
| **M3** | Tasbeeh Saeed | **3** + F15 (co) | 4 | 32 | 2 (G, L) | ~3.1 |
| **M4** | Shahad Ashoor | **3** | 3 | 27 | 2 (I, K) | ~3.0 |
| **M5** | Fatema Ghareeb | **4** | 3 | 0 | 2 (N, O) — features only; the frames were drawn by M1 and M3 | ~3.1 |

> **Developer counts realigned 1 Dec 2026:** **3 / 3 / 3 / 3 / 4** features as developer (was 3 / 4 / 3 / 4 / 2).
> Test counts and the frame-authorship columns are **unchanged** — testing groups are still two per member, and
> frames still record **who drew them**, never who now owns the feature.

**Balance rationale (state this in the document, markers reward the reasoning):** feature counts run 3/4/3/4/2 and frame counts 54/41/32/27/0, counted **by who drew each frame** as the brief's naming rule requires. The spread is intentional rather than accidental:

- **M1** carries the most frames (54) because Groups A, B, C and M are the most interconnected, **plus the six F16 frames he drew**; **13 of those (Group B) are settings forms and 14 (Group M) are shared state/kit frames**, both low-complexity. Excluding them, M1's genuinely bespoke screens number ~27.
- **M2** carries the most features (4) plus a share of F15, so their frame count (41) is held moderate by keeping their individual feature groups (D, E, F, J) mid-sized, the largest of which is 10 frames. Three of those features (F03, F05, and at the time F11) shared **one** AI generation pipeline, so the marginal cost of the fourth was small. *(Written before 23 Nov 2026: F11 has since moved to M1 and F04 to M5, leaving M2 on F03, F05 and F15 — the frame-count argument above is unchanged, only the names.)*
- **M3** carries 32 frames and co-owns F15, the highest-risk workstream, and owns F13, the only feature with an external financial dependency and the only one requiring server-side payment verification; the seven F17 frames are hers.
- **M4** owns the most interaction-heavy group (I: 18 frames with realtime and permission states) plus the admin moderation surface (K).
- **M5** owns the fewest features (2) and drew none of the frames, but each feature is **net-new** — a new Swift module, new security rules and new tests — and she carries a full three-feature testing rotation. Feature *count* understates her load, and the frame column deliberately does not inflate it: the frames are credited to whoever drew them.

**The honest statement for the document:** *feature count alone is not the fairness metric.* Effort is balanced across feature count, frame count, risk ownership (F15, F13), interaction complexity and how much of the work is net-new, and the weighting column above makes that auditable rather than a claim.

**Optional rebalance if the team wants a tighter frame split:** move **Group M (14 cross-cutting state frames)** from M1 to M5, giving M1 = 40 and M5 = 14. Group M contains no feature logic, only shared states, so the swap is clean. Record the decision in [doc 09 §2](09-RISKS-OPEN-QUESTIONS.md) if taken.

**Testing rotation principle:** nobody tests a feature they developed, and every member tests at least three features owned by someone else. See the matrix in §7.



---

## 4. Master feature list (rubric deliverable table)

**Legend:** *Flow* is written as `trigger → step → … → outcome`.

| ID | Feature | Role | Main task | Flow | Dev | Tester |
|---|---|---|---|---|---|---|
| **F01** | Authentication & Role-Based Onboarding | All | Get a verified user onto the correct role-specific home screen | Launch → Splash → Onboarding (3) → Sign up email → Verify email → Profile wizard → Role home. **There is no role step**, and none may be added: `role` is server-owned, the security rules accept only `student` on create and pin it on update, and tutor/admin roles arrive as custom claims granted out of band. A10's role picker is therefore a recorded deviation rather than a shipped screen (docs/03 §A, A10; docs/09 Q13), and no self-selected privileged role is authorised. | M1 | M3 |
| **F02** | Material Upload & Course Library | Student, Tutor | Turn a PDF / photo / scan / link into a searchable, tagged, offline-available library item | Pick source → on-device compress + OCR → write metadata to Firestore (D24: the file stays on the device; Cloud Storage is bypassed) → item appears in Library → open viewer | **M1** | **M3** |
| **F03** | AI Summary & Notes Generation | Student | Produce an accurate, cited summary of a chosen material | Open material → Generate sheet → choose length / style / language → grounded generation → TL;DR + key points + glossary → provenance chips → save to folder | M2 | **M4** |
| **F04** | Flashcard Generation & Spaced Repetition | Student | Convert material into reviewable cards and have them scheduled automatically | Generate config (count / difficulty / card type) → review + edit cards → start session → flip → rate Again/Hard/Good/Easy → SM-2 writes next due date → session summary | **M2** | M4 |
| **F05** | Quiz Generation & Attempt Analytics | Student, Tutor | Test recall and expose weak topics | Configure (MCQ / true-false / short answer, count, timer) → generate → answer with immediate feedback → submit → scorecard → review explanations → attempts feed `topicMastery` | **M5** | M1 |
| **F06** | Study Plan Scheduling & Adaptive Re-planning | Student | Get a realistic, exam-aware revision calendar that fixes itself | Wizard (subjects → availability → deadlines → intensity) → AI plan → week/month calendar → session reminders → missed session → offer AI re-plan → accept | M3 | M5 |
| **F07** | Progress Tracking & Analytics | Student, Tutor | See mastery, streaks and weak areas over time | Activity events recorded → nightly aggregation → dashboard (streak, mastery %, time) → subject breakdown → weakness radar → achievements → export PDF | M3 | M5 |
| **F08** | Shared Study Folders | Study Group Member | Share resources with a study group, with real permissions | Create folder → invite by code / link / picker → assign view / comment / edit → members add materials and AI artefacts → folder activity feed | M4 | M1 |
| **F09** | Group Revision Spaces | Study Group Member | Revise together, synchronously, in real time | Join by code → shared board + pinned resources → group chat → launch live group quiz → real-time progress + leaderboard → results summary | M4 | M1 |
| **F10** | Resource Bookmarking & Collections | Student | Save anything for later and actually revisit it | Bookmark from any screen (long-press or toolbar) → choose / create collection → offline cache → collection view → resume navigation via deep link | M4 | M2 |
| **F11** | Tutor Content Studio | Tutor | Publish and manage course material for a cohort | Create course → build roster → publish material → AI content review queue → approve / edit / reject → cohort progress view → send announcement → export gradebook | **M2** | M3 |
| **F12** | Admin Content Management & Moderation | Admin | Keep content correct, safe and compliant | Admin home KPIs → user list → user detail (role change / suspend) → moderation queue → flagged reports → taxonomy manage → AI config → audit log | M5 | M2 |
| **F13** | Subscription & Payments | Student | Buy and manage a premium tier securely | Paywall → plan select → compare → order summary (BHD) → Tap card / BenefitPay → processing → server-side verification → entitlement written → receipt → manage / cancel | M3 | M5 |
| **F14** | Notifications & Reminders | All | Bring the user back at exactly the right moment | Server event or local schedule → relevance / quiet-hours filter → FCM push or local notification → tap → deep link → inbox → preferences | M1 | M3 |
| **F15** | **ADVANCED** · AI Study Companion (RAG + Adaptive Coach) | Student | Ask anything grounded in *your own* materials and receive a personalised study path | Ask → on-device embedding search over own library → grounded answer with citation chips → adjust explanation level → get recommended study path → rate the response | **M2 + M3** | M4 |
| **F16** | Admin-Moderated Group Chat | Admin, Study Group Member | Talk to a study group inside a chat that an admin moderates and is **always present in** | Open group chat → admin presence banner → post / read messages → moderator pins an announcement → any message can be hidden, deleted or flagged with a reason → member sees a tombstone → the action lands in the admin audit log | M5 | M2 |
| **F17** | Active Recall Space (Anki-style spaced repetition) | Student | Review everything due across **every** deck in one place, the way Anki does | Recall Space home → due-today counts by card state → filter by deck or tag → start session → flip → rate Again/Hard/Good/Easy with the next interval shown → learning steps graduate the card → session summary → retention, heatmap and streak update | M5 | **M1** |

---

## 5. Advanced feature declaration (rubric: *"one approved advanced feature assigned to one or two developers"*)

### F15 · AI Study Companion, Retrieval-Augmented Generation + Adaptive Coach

| Field | Value |
|---|---|
| **Feature ID** | F15 |
| **Developers** | **M2 and M3**, exactly two, as the rubric permits |
| **Screens** | `73`–`80` (8 frames, group H) |
| **Supporting screens for testing** | `41` (quota error), `76` (citation sheet), `133` (offline banner) |
| **Tutor approval** | ✅ **APPROVED in writing, 15 Oct 2026 at 2:14 pm, by email** — **Ghassan AlShajjar** (Tutor, EDICT Programming). Filed verbatim as [`research/interviews/f15-advanced-feature-approval.md`](../research/interviews/f15-advanced-feature-approval.md) and recorded in Design Document **§3.4**. **The approval carries three conditions, all met:** each developer's part named (§7.1, §8.4), **F15 separated from the core AI features** (§7.1), and the **F02/F05 dependencies noted** (§8.5). F09 was held in reserve as a substitute and was **not needed** |

**Why this qualifies as an *advanced* feature** (the brief's own examples are *"LLM integration, maps, group chats, or real-time multiplayer"*), F15 is not one technique, it is a **system of four techniques**:

1. **Retrieval-Augmented Generation over the user's own corpus.** Materials are chunked during extraction; each chunk is embedded on-device using `NLEmbedding` (NaturalLanguage framework) and stored as vectors alongside the chunk in SwiftData. A question is embedded, top-k chunks are retrieved by cosine similarity, and only those chunks are placed in the model's context window.
2. **Grounded generation with enforced citation.** The prompt contract requires every factual claim to reference a retrieved chunk ID. Claims with no supporting chunk are dropped rather than emitted, and the UI renders citation chips (`76_Coach_Citation_SourceSheet`). This is the concrete answer to the brief's accuracy question.
3. **Adaptive study path generation.** The coach reads `topicMastery` (written by F05 quiz attempts and F04 card ratings) and produces an ordered path, read → cards → quiz → review, each step with an estimated duration. This is **multi-source reasoning over the user's own behavioural data**, not a chat wrapper.
4. **Multi-tier execution with graceful degradation.** Runs on-device when Apple Intelligence is available (free, private, offline); falls back to Firebase AI Logic otherwise; shows `80_Coach_OnDeviceUnavailable_Fallback` rather than failing.

**Ownership split (deliberate, to keep two developers non-blocking):**

| Owner | Scope | Deliverables |
|---|---|---|
| **M2** | Retrieval + generation layer | Chunking, `NLEmbedding` index, cosine-similarity retrieval, prompt contract, citation enforcement, `AIProvider` routing, screens `73`, `74`, `75`, `76`, `79`, `80` |
| **M3** | Adaptation + planning layer | `topicMastery` contract with F05/F07, study-path generator, effort estimation, integration with the F06 planner, screens `77`, `78` |

**Interface contract between them** (freeze before implementation):
```swift
protocol RetrievalService {
    func index(materialID: String, chunks: [TextChunk]) async throws
    func retrieve(query: String, scope: [String], topK: Int) async throws -> [RetrievedChunk]
}

protocol CoachPlanningService {
    func studyPath(for userID: String, weakTopics: [TopicScore]) async throws -> [StudyStep]
}
```

**Fallback if F15 slips:** the app remains fully functional, the Coach tab degrades to a "coming soon" state and F15 is documented as a Phase-2 roadmap item. **This must never block the prototype**, which is why M2 and M3 own only 2–3 standard features each.

---

## 6. Expanded sub-task steps

The rubric asks for *"Sub-Tasks/Steps: Describe a brief flow or individual steps required to complete the feature."* Copy these straight into the Design Document.

| ID | Sub-tasks / steps | Edge cases & error handling | Data touched |
|---|---|---|---|
| **F01** | 1 Tap "Create account" · 2 Enter email + password (inline validation) · 3 Open the verification link sent to that inbox · 4 Choose role · 5 Complete 3-step profile wizard · 6 Land on role home | Email already registered · address mistyped so the link never arrives (A06 shows the address and offers sign-out) · user clicks the link on another device (A06 re-checks server-side; a cached token still reads unverified) · resend rate-limited by Firebase · weak password · user abandons mid-wizard (resume later) · no network | `users/{uid}`, Auth custom claims |
| **F02** | 1 Tap Upload · 2 Choose source · 3 Downscale/compress · 4 Run OCR/text extraction with page markers · 5 Write metadata doc to Firestore (D24: no Storage upload — the file stays on device) · 6 Item appears in Library | Unsupported format · file too large · scan with no detectable text · OCR partially fails · upload interrupted (resume) · duplicate file (hash match → offer replace) | `materials/{id}` (local file reference), `courses/{id}` — D24: no Storage bucket |
| **F03** | 1 Open material · 2 Choose Generate → Summary · 3 Set length/style/language · 4 Router picks AI tier · 5 Stream generation · 6 Attach provenance chips · 7 Save to folder | Quota exhausted · on-device model unavailable · generation too long (timeout) · user cancels mid-stream · material has <200 words | `summaries/{id}`, `aiCache/{hash}`, `aiUsage/{uid}/{date}` |
| **F04** | 1 Choose source + card config · 2 Generate cards · 3 Review/edit before saving · 4 Save to deck · 5 Start review session · 6 Flip + rate Again/Hard/Good/Easy · 7 SM-2 computes next due date · 8 Session summary | Zero cards generated · duplicate cards vs existing deck · user rates then closes early (partial save) · offline creation (queue for sync) | `decks/{id}`, `cards/{id}`, `cardReviews/{id}` |
| **F05** | 1 Configure quiz (type/count/timer) · 2 Generate questions · 3 Answer with immediate feedback · 4 Submit (confirm unanswered) · 5 View scorecard · 6 Review explanations · 7 Attempt writes `topicMastery` | Timer expires mid-quiz (auto-submit) · user backgrounds the app · ambiguous source text → low-confidence questions flagged · offline attempt (queue) | `quizzes/{id}`, `attempts/{id}`, `topicMastery/{uid}/{topic}` |
| **F06** | 1 Wizard: subjects · 2 availability · 3 deadlines · 4 intensity · 5 Generate plan · 6 View week/month calendar · 7 Receive session reminders · 8 Miss a session → offer AI re-plan · 9 Accept revised plan | No availability selected · deadline in the past · plan exceeds available hours (warn) · conflicting sessions · timezone change | `studyPlans/{id}`, `sessions/{id}`, `deadlines/{id}` |
| **F07** | 1 Activity events written by other features · 2 Aggregation job rolls up daily metrics · 3 Dashboard shows streak/mastery/hours · 4 Subject breakdown · 5 Weakness radar from `topicMastery` · 6 Achievements evaluated · 7 Export PDF report | No activity yet (empty state) · timezone day-boundary for streaks · stale aggregates (show last-updated) | `activityEvents/{id}`, `progress/{uid}`, `achievements/{id}` |
| **F08** | 1 Create folder · 2 Invite by code / link / member picker · 3 Set per-member permission · 4 Members add materials and AI artefacts · 5 Folder activity feed · 6 Owner revokes access | Invalid/expired invite code · inviting an existing member · permission downgrade on items already shared · owner leaves the folder (transfer ownership) | `folders/{id}`, `folderMembers/{id}`, `folderItems/{id}` |

| ID | Sub-tasks / steps | Edge cases & error handling | Data touched |
|---|---|---|---|
| **F09** | 1 Join group by code · 2 Shared board loads with pinned resources · 3 Group chat · 4 Host launches live quiz · 5 Members answer in real time · 6 Leaderboard updates live · 7 Final results + topic accuracy | Host disconnects mid-quiz · member joins late · duplicate answers (idempotency) · network drop during live quiz (reconnect + resync) | `groups/{id}`, `groupMessages/{id}`, `liveSessions/{id}`, `liveAnswers/{id}` |
| **F10** | 1 Long-press / tap bookmark on any artefact · 2 Choose or create a collection · 3 Optional "save offline" · 4 Item appears in collection · 5 Open later via deep link | Duplicate bookmark · collection deleted while referenced · offline bookmark (queues, resolves on reconnect) | `bookmarks/{id}`, `collections/{id}` |
| **F11** | 1 Create course · 2 Build roster (invite / code / import) · 3 Publish material with visibility + schedule · 4 AI content lands in review queue · 5 Approve / edit / reject with reason · 6 View cohort progress · 7 Send announcement · 8 Export gradebook | Student not enrolled · re-publishing an edited material (versioning) · bulk approve with low-confidence items (warn) · export with no data | `courses/{id}`, `enrollments/{id}`, `reviewQueue/{id}`, `announcements/{id}` |
| **F12** | 1 Admin home KPIs · 2 Search users · 3 Change role / suspend (with reason) · 4 Work the moderation queue · 5 Resolve flagged reports · 6 Manage taxonomy · 7 Configure AI routing + quotas · 8 Review audit log | Self-suspension blocked · demoting the last admin blocked · removing content that is referenced elsewhere (cascade warning) · audit log must be append-only | `users/{uid}`, `reports/{id}`, `tags/{id}`, `aiConfig/{doc}`, `auditLog/{id}` |
| **F13** | 1 Open paywall · 2 Select plan · 3 Order summary in BHD with VAT · 4 Choose method · 5 Tap Card SDK / BenefitPay redirect · 6 Processing state · 7 Server-side verification via webhook · 8 Entitlement written · 9 Receipt + unlocked features · 10 Manage / cancel | Card declined · 3-D Secure timeout · user closes app mid-payment (reconcile on next launch) · duplicate charge (idempotency key) · webhook arrives before redirect returns · refund path | `subscriptions/{uid}`, `payments/{id}`, custom claim `plan` |
| **F14** | 1 Server event or local schedule fires · 2 Relevance + quiet-hours filter · 3 FCM push or local notification delivered · 4 Tap deep-links to the exact screen · 5 Inbox lists history · 6 Preferences respected | Permission denied (in-app explanation + settings deep link) · duplicate notifications (dedupe key) · quiet hours · device offline (deliver on reconnect) | `notifications/{id}`, `deviceTokens/{id}`, `notificationPrefs/{uid}` |
| **F15** | 1 User asks a question in Coach · 2 Query embedded on-device · 3 Top-k chunks retrieved by cosine similarity · 4 Grounded prompt built with chunk IDs · 5 Router picks tier (on-device → cloud → fallback) · 6 Streamed answer with citation chips · 7 Tap citation → source sheet · 8 Adjust explanation level · 9 Request study path (reads `topicMastery`) · 10 Feedback captured | No relevant chunk found (say so, do **not** guess) · on-device model unavailable (show fallback screen) · very long answer (chunked streaming) · citation target material deleted · low-confidence response flagged | `chunks/{id}` (with vectors), `coachThreads/{id}`, `coachMessages/{id}`, `aiFeedback/{id}` |
| **F16** | 1 Open a group's chat · 2 Admin presence banner and shield badge render (the admin is **always** in the space) · 3 Post and read messages · 4 Moderator pins an announcement · 5 Long-press any message → Hide for everyone / Delete / Pin / Flag · 6 Reason sheet captured · 7 Message replaced by a "Removed by a moderator" tombstone · 8 Action written to the append-only audit log | Group owner tries to remove or demote the moderator (refused, with the reason shown) · moderator hides a message while a member is typing · member is muted or slow-mode is on · moderation action taken offline (queues, resolves on reconnect) · reporting a message that is already hidden | `groups/{id}/messages/{msgId}` (adds `hiddenAt`, `hiddenBy`, `hiddenReason`, `pinnedBy`), `groups/{id}/moderation/{actionId}`, `groups/{id}/members/{uid}` (moderator role), `auditLog/{id}` |
| **F17** | 1 Open the Recall Space · 2 Due-today queue built across **every** deck · 3 Counts shown by card state (new / learning / young / mature) · 4 Optionally filter by deck or tag · 5 Start session · 6 Reveal the answer · 7 Rate Again/Hard/Good/Easy, each showing the next interval · 8 Learning steps (1m → 10m) graduate the card before it enters the day ladder · 9 Session summary · 10 Retention, heatmap and streak update | Nothing due (show the next due time) · daily new-card or review limit reached · a learning card answered Again returns to step 1 · a card is deleted by another screen mid-session · daily limits or learning steps changed mid-session · offline | `decks/{id}/cards/{cardId}` (`sr` gains `learningStep`), `recallSettings/{uid}` |

**Design note to state in the document:** every feature above lists explicit edge cases. This is deliberate, the brief requires the prototype to include *"error and feedback states"*, and edge cases identified at design time are the cheapest possible way to satisfy that requirement.

---

## 7. Testing rotation matrix (rubric: *"Tester: another team member responsible for testing the feature"*)

| Feature | Developer | **Designated independent tester** | Group |
|---|---|---|---|
| F01 Authentication & Onboarding | M1 | **M3** | M-A |
| F02 Material Upload & Library | **M1** | **M3** | M-A |
| F03 AI Summary & Notes | M2 | **M4** | M-B |
| F04 Flashcards & Spaced Repetition | **M2** | **M4** | M-B |
| F05 Quiz Generation & Analytics | **M5** | **M1** | M-H |
| F06 Study Plan & Adaptive Re-planning | M3 | **M5** | M-D |
| F07 Progress Tracking | M3 | **M5** | M-D |
| F08 Shared Study Folders | M4 | **M1** | M-F |
| F09 Group Revision Spaces | M4 | **M1** | M-F |
| F10 Resource Bookmarking | M4 | **M2** | M-G |
| F11 Tutor Content Studio | **M2** | **M3** | M-C |
| F12 Admin Content Management | M5 | **M2** | M-I |
| F13 Subscription & Payments | M3 | **M5** | M-E |
| F14 Notifications & Reminders | M1 | **M3** | M-A |
| F15 AI Study Companion *(advanced)* | M2 + M3 | **M4** | M-J |
| F16 Admin-Moderated Group Chat | M5 | **M2** | M-I |
| F17 Active Recall Space | M5 | **M1** | M-H |

> **Column change, 1 Dec 2026.** The previous matrix carried a *"Secondary tester (cross-check)"* column. The
> 1 Dec allocation defines **exactly one designated independent tester per group**, so that column is retired
> here — its prior values are not deleted, they remain in this file's history at `40fd59d3` and in the
> superseded records, and no testing contribution or evidence file is affected. **Three tester cells changed:**
> F02 (M2 → **M3**), F03 (M1 → **M4**), F17 (M4 → **M1**). The other fourteen are unchanged.

**Coverage check:** **M1 (Saleh) tests 4** · **M2 (Mohammed) tests 3** · **M3 (Tasbeeh) tests 4** · **M4 (Shahad) tests 3** · **M5 (Fatema) tests 3** = all 17 features covered. **Nobody tests a feature they developed**, and every member tests at least three features owned by someone else.

**Why the three changes when M5 joined.** *(Historical — written 14 Oct 2026, before the submitted allocation; current testers are those in §2.3.)* M5 must test at least three features (the rotation principle below), so three primary-testerships moved to her: **F01** and **F05** from M4, and **F13** from M2. That leaves M4 on three (F04, F11, F16) and M2 on three (F06, F12, F17), so no member is left with a disproportionately large testing load, and the two features M5 developed at the time (F16, F17) are tested by M4 and M2 respectively, never by her. *(Since 23 Nov 2026 M5 develops four — F04, F12, F16, F17 — and still tests none of them.)*

**Handle → name legend for the matrix above:** M1 = Saleh Abdulla · M2 = Mohammed Almadhoon · M3 = Tasbeeh Saeed · M4 = Shahad Ashoor · M5 = Fatema Ghareeb.

**Cross-check rule (revised 1 Dec 2026):** with the secondary column retired, independence now rests on **one
designated tester per feature plus a measured authorship check**. §7.1 records that check honestly.

#### 7.1 Historical testing-independence audit (measured 1 Dec 2026)

**Ownership independence is satisfied:** no member is the designated tester of a group they develop. That is a
structural fact from §2.3, verified 17/17.

**Authorship independence is *not* satisfied for every member, and that is disclosed here rather than implied
away.** A tester is only academically independent if they did not write the code they are testing. Measured with
`git log --all` over each feature's paths:

| Tester | Feature under test | That tester's own commits in it | Independence |
|---|---|---|---|
| **M1** | F08 | **10** (sole author) | 🔴 **not independent** |
| **M1** | F09 | **22** | 🔴 **not independent** |
| **M1** | F05 | **17** | 🔴 not independent |
| **M1** | F17 | **2** | 🔴 not independent |
| **M2** | F10 / F12 / F16 | 0 / 0 / 0 | ✅ independent |
| **M3** | F01 | **1** (`Features/Auth`) | 🟡 partial |
| **M3** | F02 / F11 | 0 / 0 | ✅ independent |
| **M3** | F14 | **1** (`Features/Notifications`) | 🟡 partial |
| **M4** | F03 / F04 / F15 | 0 / 0 / 0 | ✅ independent |
| **M5** | F06 / F07 / F13 | 0 / 0 / 0 | ✅ independent |

**Root cause, stated plainly.** M1 authored **1,822 of 3,771** commits and wrote the baseline of nearly every
feature, so *any* testing assignment given to him collides with authorship somewhere. **Three of these four
collisions (F05, F08, F09) predate the 1 Dec allocation** — they existed under the 23 Nov grouping too, so they
are a **pre-existing structural condition, not a defect introduced by the reassignment**. **F17 is the only
genuinely new collision.**

**What was NOT done.** No additional independent reviewer was appointed and **no tester assignment was changed**,
because that requires separate approval (Decision 4). Whether the academic rules require a substitute reviewer
for M-F and M-H is **an open question for the tutor and the team leader** — it is not settled by this document
and no exemption is claimed.





---

## 8. Traceability matrix (feature → screen → data → rubric)

This is the table that goes in the Design Document appendix. It lets a marker follow any requirement all the way from the brief to a screen and a collection.

| Feature | Screens | Firestore collections | Design Doc section | Rubric areas served |
|---|---|---|---|---|
| **F01** Auth & Role Onboarding | A01–A10, B01–B04, M14 | `users`, `users/{uid}/private` | §7, §10 | b (roles) · c (mockups) |
| **F02** Material Upload & Library | C01–C11 | `materials`, `materials/{id}/chunks` (no Storage — D24) | §7, §9, §10 | a (accuracy) · b · c |
| **F03** AI Summary & Notes | D01–D07 | `summaries`, `aiCache`, `aiUsage` | §7, §13, §14 | a · b · c · d |
| **F04** Flashcards & Spaced Repetition | E01–E09 | `decks`, `decks/{id}/cards` | §7, §13 | a (revisit) · b · c |
| **F05** Quiz Generation & Analytics | F01–F09 | `quizzes`, `quizzes/{id}/questions`, `quizAttempts`, `topicMastery` | §7, §13 | a · b · c |
| **F06** Study Plan & Adaptive Re-planning | G01–G09 | `studyPlans`, `sessions`, `deadlines` | §7, §13 | a (planning) · b · d |
| **F07** Progress Tracking | G10–G13, B05 | `activityEvents`, `progress`, `achievements` | §7, §13 | a · b · d |
| **F08** Shared Study Folders | I01–I07 | `folders`, `folders/{id}/items`, `folders/{id}/members` | §7, §14 | a (collaboration) · b · c |
| **F09** Group Revision Spaces | I08–I14, M13 | `groups`, `groups/{id}/messages`, `liveSessions` | §7, §13, §14 | b · c · d |
| **F10** Resource Bookmarking | I15–I18, M05 | `collections`, `bookmarks` | §7 | a (organise) · b |
| **F11** Tutor Content Studio | J01–J10 | `courses`, `enrollments`, `reviewQueue`, `announcements` | §7, §16 | b (tutor role) · c |
| **F12** Admin Content Management | K01–K09 | `users`, `reports`, `tags`, `aiConfig`, `auditLog` | §7, §16 | b (admin role) · c |
| **F13** Subscription & Payments | L01–L10, B13 | `subscriptions`, `payments`, `promoCodes` | §16 | b · c · d (ethics) |
| **F14** Notifications & Reminders | M01–M04, B08, B09 | `notifications`, `deviceTokens`, `notificationPrefs` | §7 | a (revisit) · b |
| **F15** **AI Study Companion** *(advanced)* | H01–H08 | `chunks`, `coachThreads`, `coachMessages`, `aiFeedback` | §8, §13 | a (accuracy) · b (advanced) · d |
| **F16** **Admin-Moderated Group Chat** | N01–N06 (frames 142–147), I11 | `groups/{id}/messages`, `groups/{id}/moderation`, `auditLog` | §7, §14, §16 | b (admin role) · c · d (ethics, moderation) |
| **F17** **Active Recall Space** | O01–O07 (frames 148–154), E01–E09 | `decks/{id}/cards`, `recallSettings` | §7, §13 | a (revisit) · b · c |

**Reading it as a checklist:** every feature maps to at least one screen, at least one collection, one document section and at least two rubric areas. A feature that maps to only one of those is under-specified.







