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
| Each student ≥2 features | §3 workload-balance table: every member owns exactly 3 |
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

> ✅ **Group size: 5 members, the brief's own default.** The brief states *"each group should consist of 5 members only."* Between 28 Sep and 14 Oct the group ran with **four** (the tutor confirmed four was acceptable, decision D16), and the fifth seat was **empty**. On **14 Oct 2026 Fatema Ghareeb joined**, filling that seat, so the group now **matches the brief's default exactly** and the earlier four-member deviation is closed. The features that were redistributed while the seat was empty (F11→M2, F12→M4, F13→M3) **stay redistributed**; M5 owns the two features added with her, **F16** and **F17** (§2.1). **Record the tutor's approval of the fifth member here for the audit trail:** `Approved by: ____________ on ____________`.

| Handle | Name | Student ID | Role in team | Features owned | Frame suffix | Count |
|---|---|---|---|---|---|---|
| **M1** | **Saleh Abdulla** | `202300540` | Data, Auth & Admin lead | F01, F02, F14 | `Saleh_202300540` | 3 |
| **M2** | **Mohammed Almadhoon** | `202401702` | AI/ML & Tutor lead | F03, F04, F05, **F15** | `Mohammed_202401702` | 4 |
| **M3** | **Tasbeeh Saeed** | `202305409` | Architecture & Payments lead | F06, F07, **F13** | `Tasbeeh_202305409` | 3 |

> **M3's student ID — the one value to read carefully.** Her ID was recorded as `202300549` until
> **23 Oct 2026**, when two digits were found transposed and it was corrected to **`202305409`** at
> her request. Every **identity** reference and every **frame suffix** now carries `202305409`
> (renamed on 24 Oct 2026; see `deliverables/prototype/figma-content-audit.md` F3).
> **`.mailmap` is the deliberate exception:** her twelve merged commits are authored under
> `202300549@student.polytechnic.bh`, and rewriting merged history is not an option, so that address
> is kept as an **alias** so `git shortlog` still credits her. Deleting it would orphan all twelve.
| **M4** | **Shahad Ashoor** | `202305767` | UI/UX, Collaboration & Admin lead | F08, F09, F10, **F12** | `Shahad_202305767` | 4 |
| **M5** | **Fatema Ghareeb** | `202304804` | Collaboration & Recall lead | **F11**, **F16**, **F17** | — (owns all three; the F16/F17 frames were drawn by M1 and M3) | 3 |

> **Dated team decision — 14 Dec 2026 (confirmed by Tasbeeh).** **F11 Tutor Content Studio moved from M2 to M5.** **F04 stays with M2.** Developer counts are now **3 / 3 / 3 / 4 / 3**, and M5 owns **three** features — F11 inherited from M2, plus the net-new F16 and F17. The §2.1 narrative and its "Result" line below still describe the **14 Oct** state and are kept as history; the roster above and the §4 and §7 tables are current.

**How the assignment was made:** the two heaviest workstreams (the F01/F02 data foundation and the F15 advanced feature) were matched to technical fit rather than spread evenly, and the two members sharing F15 (M2 + M3) were deliberately given **disjoint** feature areas so neither can block the other. Every member owns at least two features, above the rubric's minimum, and the four feature areas map cleanly onto the four rubric roles (Student = M1, Tutor = M2, Admin = M1/M4, Study Group Member = M4/M5).

**Why M5 owns three, and why that is still fair.** M5 joined mid-project; **F16 and F17 are net-new** — each brings its own Swift module, its own security rules and its own tests — while **F11 is inherited from M2** with its code already written. Counted by code she owns **two new modules** (`Core/Groups/Moderation/` and `Core/Recall/`), and by testing she carries a **two-feature rotation** (F06, F07). **The F16/F17 Figma frames are not counted to her:** the brief requires frames to be named *by developer*, and the 13 screens, their 13 dark variants and the 13 wireframes were drawn by M1 (F16) and M3 (F17), so those frames carry those two names. Effort, not feature count, is the fairness metric here, and §3 makes that auditable.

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

---

## 3. Workload-balance proof (rubric: *"the workload should be fairly distributed"*)

Counted the way the rubric counts it:

| Handle | Member | Features as **developer** | Tests (count) | Screens authored | Figma pages | Weighted effort |
|---|---|---|---|---|---|---|
| **M1** | Saleh Abdulla | 3 | 3 | 54 | 4 (A, B, C, M) | ~3.2 |
| **M2** | Mohammed Almadhoon | 4 | 4 | 41 | 4 (D, E, F, J) | ~3.3 |
| **M3** | Tasbeeh Saeed | 3 | 5 | 32 | 2 (G, L) | ~3.1 |
| **M4** | Shahad Ashoor | 4 | 3 | 27 | 2 (I, K) | ~3.0 |
| **M5** | Fatema Ghareeb | 3 | 2 | 0 | 2 (N, O) — features only; the frames were drawn by M1 and M3 | ~3.1 |

**Balance rationale (state this in the document, markers reward the reasoning):** feature counts run 3/4/3/4/3 and frame counts 54/41/32/27/0, counted **by who drew each frame** as the brief's naming rule requires. The spread is intentional rather than accidental:

- **M1** carries the most frames (54) because Groups A, B, C and M are the most interconnected, **plus the six F16 frames he drew**; **13 of those (Group B) are settings forms and 14 (Group M) are shared state/kit frames**, both low-complexity. Excluding them, M1's genuinely bespoke screens number ~27.
- **M2** carries four features (F03, F04, F05, F15), so their frame count (41) is held moderate by keeping their individual feature groups (D, E, F, J) mid-sized, the largest of which is 10 frames. Two of those (F03, F05) share **one** AI generation pipeline, so the marginal cost of the fourth is small.
- **M3** carries 32 frames and owns F13, the only feature with an external financial dependency and the only one requiring server-side payment verification; the seven F17 frames are hers.
- **M4** owns the most interaction-heavy group (I: 18 frames with realtime and permission states) plus the admin moderation surface (K).
- **M5** owns three features (F11, F16, F17) and drew none of the frames; F16 and F17 are **net-new** — a new Swift module, new security rules and new tests — and F11 is inherited from M2 with its code already written. She carries a two-feature testing rotation (F06, F07), and the frame column deliberately does not inflate her load: the frames are credited to whoever drew them.

**The honest statement for the document:** *feature count alone is not the fairness metric.* Effort is balanced across feature count, frame count, risk ownership (F15, F13), interaction complexity and how much of the work is net-new, and the weighting column above makes that auditable rather than a claim.

**Optional rebalance if the team wants a tighter frame split:** move **Group M (14 cross-cutting state frames)** from M1 to M5, giving M1 = 40 and M5 = 14. Group M contains no feature logic, only shared states, so the swap is clean. Record the decision in [doc 09 §2](09-RISKS-OPEN-QUESTIONS.md) if taken.

**Testing rotation principle:** nobody tests a feature they developed; every feature is tested by a member who did not build it. See the matrix in §7.



---

## 4. Master feature list (rubric deliverable table)

**Legend:** *Flow* is written as `trigger → step → … → outcome`.

| ID | Feature | Role | Main task | Flow | Dev | Tester |
|---|---|---|---|---|---|---|
| **F01** | Authentication & Role-Based Onboarding | All | Get a verified user onto the correct role-specific home screen | Launch → Splash → Onboarding (3) → Sign up email → Verify email → Role select → Profile wizard → Role home | M1 | M3 |
| **F02** | Material Upload & Course Library | Student, Tutor | Turn a PDF / photo / scan / link into a searchable, tagged, offline-available library item | Pick source → on-device compress + OCR → upload to Storage → write metadata → item appears in Library → open viewer | M1 | M3 |
| **F03** | AI Summary & Notes Generation | Student | Produce an accurate, cited summary of a chosen material | Open material → Generate sheet → choose length / style / language → grounded generation → TL;DR + key points + glossary → provenance chips → save to folder | M2 | M1 |
| **F04** | Flashcard Generation & Spaced Repetition | Student | Convert material into reviewable cards and have them scheduled automatically | Generate config (count / difficulty / card type) → review + edit cards → start session → flip → rate Again/Hard/Good/Easy → SM-2 writes next due date → session summary | M2 | M4 |
| **F05** | Quiz Generation & Attempt Analytics | Student, Tutor | Test recall and expose weak topics | Configure (MCQ / true-false / short answer, count, timer) → generate → answer with immediate feedback → submit → scorecard → review explanations → attempts feed `topicMastery` | M2 | M4 |
| **F06** | Study Plan Scheduling & Adaptive Re-planning | Student | Get a realistic, exam-aware revision calendar that fixes itself | Wizard (subjects → availability → deadlines → intensity) → AI plan → week/month calendar → session reminders → missed session → offer AI re-plan → accept | M3 | M5 |
| **F07** | Progress Tracking & Analytics | Student, Tutor | See mastery, streaks and weak areas over time | Activity events recorded → nightly aggregation → dashboard (streak, mastery %, time) → subject breakdown → weakness radar → achievements → export PDF | M3 | M5 |
| **F08** | Shared Study Folders | Study Group Member | Share resources with a study group, with real permissions | Create folder → invite by code / link / picker → assign view / comment / edit → members add materials and AI artefacts → folder activity feed | M4 | M3 |
| **F09** | Group Revision Spaces | Study Group Member | Revise together, synchronously, in real time | Join by code → shared board + pinned resources → group chat → launch live group quiz → real-time progress + leaderboard → results summary | M4 | M3 |
| **F10** | Resource Bookmarking & Collections | Student | Save anything for later and actually revisit it | Bookmark from any screen (long-press or toolbar) → choose / create collection → offline cache → collection view → resume navigation via deep link | M4 | M2 |
| **F11** | Tutor Content Studio | Tutor | Publish and manage course material for a cohort | Create course → build roster → publish material → AI content review queue → approve / edit / reject → cohort progress view → send announcement → export gradebook | M5 | M3 |
| **F12** | Admin Content Management & Moderation | Admin | Keep content correct, safe and compliant | Admin home KPIs → user list → user detail (role change / suspend) → moderation queue → flagged reports → taxonomy manage → AI config → audit log | M4 | M2 |
| **F13** | Subscription & Payments | Student | Buy and manage a premium tier securely | Paywall → plan select → compare → order summary (BHD) → Tap card / BenefitPay → processing → server-side verification → entitlement written → receipt → manage / cancel | M3 | M1 |
| **F14** | Notifications & Reminders | All | Bring the user back at exactly the right moment | Server event or local schedule → relevance / quiet-hours filter → FCM push or local notification → tap → deep link → inbox → preferences | M1 | M4 |
| **F15** | **ADVANCED** · AI Study Companion (RAG + Adaptive Coach) | Student | Ask anything grounded in *your own* materials and receive a personalised study path | Ask → on-device embedding search over own library → grounded answer with citation chips → adjust explanation level → get recommended study path → rate the response | **M2** | M1 |
| **F16** | Admin-Moderated Group Chat | Admin, Study Group Member | Talk to a study group inside a chat that an admin moderates and is **always present in** | Open group chat → admin presence banner → post / read messages → moderator pins an announcement → any message can be hidden, deleted or flagged with a reason → member sees a tombstone → the action lands in the admin audit log | M5 | M2 |
| **F17** | Active Recall Space (Anki-style spaced repetition) | Student | Review everything due across **every** deck in one place, the way Anki does | Recall Space home → due-today counts by card state → filter by deck or tag → start session → flip → rate Again/Hard/Good/Easy with the next interval shown → learning steps graduate the card → session summary → retention, heatmap and streak update | M5 | M2 |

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
| **F02** | 1 Tap Upload · 2 Choose source · 3 Downscale/compress · 4 Run OCR/text extraction with page markers · 5 Upload file to Storage · 6 Write metadata doc · 7 Item appears in Library | Unsupported format · file too large · scan with no detectable text · OCR partially fails · upload interrupted (resume) · duplicate file (hash match → offer replace) | `materials/{id}`, `courses/{id}`, Storage `users/{uid}/materials/` |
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

| Feature | Developer | Primary tester |
|---|---|---|
| F01 Authentication & Onboarding | M1 | **M3** |
| F02 Material Upload & Library | M1 | **M3** |
| F03 AI Summary & Notes | M2 | **M1** |
| F04 Flashcards & Spaced Repetition | M2 | **M4** |
| F05 Quiz Generation & Analytics | M2 | **M4** |
| F06 Study Plan & Adaptive Re-planning | M3 | **M5** |
| F07 Progress Tracking | M3 | **M5** |
| F08 Shared Study Folders | M4 | **M3** |
| F09 Group Revision Spaces | M4 | **M3** |
| F10 Resource Bookmarking | M4 | **M2** |
| F11 Tutor Content Studio | M5 | **M3** |
| F12 Admin Content Management | M4 | **M2** |
| F13 Subscription & Payments | M3 | **M1** |
| F14 Notifications & Reminders | M1 | **M4** |
| F15 AI Study Companion *(advanced)* | M2 | **M1** |
| F16 Admin-Moderated Group Chat | M5 | **M2** |
| F17 Active Recall Space | M5 | **M2** |

**Coverage check:** **M1 (Saleh) tests 3** · **M2 (Mohammed) tests 4** · **M3 (Tasbeeh) tests 5** · **M4 (Shahad) tests 3** · **M5 (Fatema) tests 2** = all 17 features covered. **Nobody tests a feature they developed.**

**Why changes were made when M5 joined.** Primary-testerships moved to her at the time — **F01** and **F05** from M4, and **F13** from M2 — so the rotation could include her. The matrix above is the current list: **M5 tests two features (F06, F07)**, and the two features she develops (F16, F17) are tested by M2, never by her.

**Handle → name legend for the matrix above:** M1 = Saleh Abdulla · M2 = Mohammed Almadhoon · M3 = Tasbeeh Saeed · M4 = Shahad Ashoor · M5 = Fatema Ghareeb.

**Cross-check rule:** for every feature, the primary tester and the developer are two different people, so every feature is independently read by at least two team members before it counts as done. This is deliberate: the brief requires *"all members of the team must have a strong understanding of the entire application"*, and rotation is how that is actually achieved rather than assumed.



---

## 8. Traceability matrix (feature → screen → data → rubric)

This is the table that goes in the Design Document appendix. It lets a marker follow any requirement all the way from the brief to a screen and a collection.

| Feature | Screens | Firestore collections | Design Doc section | Rubric areas served |
|---|---|---|---|---|
| **F01** Auth & Role Onboarding | A01–A10, B01–B04, M14 | `users`, `users/{uid}/private` | §7, §10 | b (roles) · c (mockups) |
| **F02** Material Upload & Library | C01–C11 | `materials`, `materials/{id}/chunks`, Storage | §7, §9, §10 | a (accuracy) · b · c |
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

---

## 9. Proposed additions after the Final Feature List — pending approval

> **Status: PROPOSED, not agreed.** Everything in this section was written **after** the Final Feature
> List was signed off. **Nothing in §4–§8 was changed**: those tables (master list, sub-tasks, testing
> rotation, traceability) still describe the agreed features exactly as before, so they can still be
> read as the frozen list. Every item below is marked **Proposed (added after the Final Feature List;
> pending Dr Ghassan's approval)** and must not be presented as delivered or agreed until he approves
> it. If an item is refused, it is deleted from this section; the "code required" lists name the files
> the code lives in, so the corresponding commits can be reverted as a group.

### 9.1 F06 · Study Plan Scheduling & Adaptive Re-planning (developer **M3**, tester **M5**)

**Proposed (added after the Final Feature List; pending Dr Ghassan's approval)** — the §4 row above
describes the wizard → calendar → reminder → re-plan flow and is unchanged. These behaviours were
built on `feat/F06-plan-your-day` afterwards:

- **Missed status, derived.** A session that was never started and whose end has passed reads
  *Missed*. It is computed from the clock at read time and **never stored**, the same rule F07's
  `derivedStatus` uses, so one session cannot be "missed" on one screen and "not started" on another.
- **Planned "Ends" time.** The planned finish (`scheduledAt` + `estimatedMinutes`), derived rather
  than stored, shown in the session sheet next to *Scheduled*.
- **Live countdown ring.** A ring for a running session with a final-minute state and a time-up state,
  driven by `TimelineView` — no background timer is scheduled.
- **Finish celebration and Missed card.** Confetti on finish (a still image under Reduce Motion, one
  haptic), and a Missed card whose **Try again** moves the session to the next occurrence of its own
  time.
- **Automatic Done.** If study activity is recorded **inside the session's window** — a quiz attempt,
  the **student's own** AI coach message, a new summary, a flashcard deck update — the session is
  recorded Done silently and the sheet shows a *Recorded automatically* chip. No activity means it
  stays Missed. Only timestamps are read; no stems, answers, card fronts or coach text.
- **Session-end notifications.** "1 minute left" (end − 60 s) and "Time is up" (at end) as local
  notifications for a **started** session, through the existing F06 reminder seam. They carry their
  own id prefixes, are derived from the saved plan like the 30-minute reminders (so Finish, Mark done,
  Skip, Reschedule, Try again and the automatic Done remove them with no extra code), **F06 never
  requests notification permission**, and quiet hours deliberately do not apply to these two.
- **English only.** Every new string in this section is English only; `ar.lproj` was not extended.

**Code required to implement** (files as they exist on `feat/F06-plan-your-day`):

| File | What it carries |
|---|---|
| `Core/Planning/StudyPlan.swift` | `derivedStatus` (Missed), `end` (planned finish), `recordedAutomatically` (automatic-Done flag) |
| `Core/Planning/StudyActivitySource.swift` | the read-only seam that answers "was there activity inside this window?" |
| `Core/Planning/StoreStudyActivitySource.swift` | reads timestamps only, from the quiz, coach, summary and deck stores |
| `Features/StudyPlan/StudyPlanViewModel.swift` | `reconcileActivity` (automatic Done), finish / skip / try-again paths |
| `Features/StudyPlan/StudySessionDetailView.swift` | Ends row, countdown ring, *Recorded automatically* chip, the on-open reconcile |
| `Features/StudyPlan/StudyPlanView.swift` | the scene-active reconcile trigger |
| `Core/Planning/ReminderSyncingStudyPlanStore.swift` | the session-end notification family and prefix-scoped cancellation |
| `App/AppContainer.swift` | wiring: shared store instances plus the `studyActivity` seam |

### 9.2 F09 · Group Revision Spaces (developer **M4**, tester **M3**)

**Proposed (added after the Final Feature List; pending Dr Ghassan's approval).** This is a
**proposal for the feature owner (M4) to confirm** — it is not scheduled, not built, and the §4 row
above is unchanged:

- **A star rating for a group.** Members can rate a group with 1–5 stars. When a rating is allowed,
  whether it can be changed, and how the average is shown are for the feature owner (M4) to decide;
  none of that is specified here.
- **A member limit per group.** A join is refused once the group is full, with the limit shown before
  the student tries.
  - **Proposed limits by plan: Free 5 · Plus 15 · Pro 30.**
  - **NOT confirmed by the team.** Dr Ghassan asked how many students a group may hold; these three
    numbers are a starting proposal for him to confirm or replace, and the plan names are the existing
    F13 tiers.

**Code required to implement** — described at the level of what must exist, because nothing is built
yet. Only files that really exist are named:

| What must exist | Where it would live |
|---|---|
| Group model fields for the rating and the member limit | `Core/Groups/StudyGroup.swift` (existing) |
| A rule that **rejects a join above the limit**, and the rating write | `Core/Groups/GroupStore.swift` (existing), `Core/Groups/FileGroupStore.swift` and `Core/Groups/InMemoryGroupStore.swift` (existing) |
| A rating UI (and the "group is full" state) | `Features/Groups/GroupDetailView.swift` with `GroupDetailViewModel.swift` (existing). A dedicated rating sheet does **not** exist yet — file name **to be decided by the owner** |
| Tests | `ios/StudyForge/StudyForgeTests/` (existing directory). Test file name **to be decided by the owner** |

The plan→limit mapping would also need the F13 entitlement, which exists in `Core/Payments/`; the
owner should confirm the tier source before any of this is scheduled.

### 9.3 F14 · Notifications & Reminders (developer **M1**, tester **M4**)

**Proposed (added after the Final Feature List; pending Dr Ghassan's approval).** This is a
**proposal for the feature owner (M1) to confirm**; the §4 row above is unchanged:

- **Notification events for the study-session end** — "1 minute left" and "Time is up", raised for a
  started study session. **F06 only schedules them through the existing reminder seam and never asks
  for permission**; the permission flow and the copy stay F14's.
- **A `UNUserNotificationCenterDelegate`** so a banner is shown while the app is in the foreground
  (today the two session-end notifications are only seen when the app is backgrounded).
- **Tap routing** from a session-end notification to that session's sheet, instead of only opening
  the app.

**Code required to implement** — only files that really exist are named:

| What must exist | Where it would live |
|---|---|
| The dated schedule/cancel/query seam F06 already calls | `Core/Planning/StudyReminderScheduler.swift` (existing, F06) |
| Immediate delivery and the inbox row the two views share | `Core/Notifications/NotificationScheduler.swift`, `Core/Notifications/StudyNotification.swift`, `Core/Notifications/NotificationStore.swift` with `FileNotificationStore.swift` (existing) |
| Permission — already owned here, and **not** requested by F06 | `Core/Notifications/NotificationAuthorizer.swift` (existing) |
| Inbox + preferences surface for the new event kinds | `Features/Notifications/NotificationsInboxView.swift` and `NotificationsInboxViewModel.swift`, `Features/Notifications/NotificationPreferencesView.swift` (existing) |
| The delegate itself and the tap router | none exists yet — it belongs in `App/`; file name **to be decided by the owner** |

Until the delegate exists, the two session-end notifications are delivered by iOS only while the app
is not in the foreground, and the in-app final-minute and time-up states in the session sheet cover
the foreground case.

### 9.4 F13 · Subscription & Payments, two proposals (developer **M3**, tester **M1**)

**Proposed (added after the Final Feature List; pending Dr Ghassan's approval).** The §4 row above
describes the paywall → checkout → server-side verification → receipt flow and is unchanged. Neither
item below was in the Final Feature List: the first is built as a draft, the second is not built.

**9.4.1 Card details screen for saved test cards.**

- **What it is.** A screen, reached from *Manage subscription*, that lists the cards saved for this
  student, plus an add-card sheet that validates and saves one. One card is the default and checkout
  preselects it; the Card row in the payment screen shows that card, and Pay stays disabled while
  there is none. The list rules — at most one default, always one while the list is not empty, first
  saved card becomes the default, removing the default promotes the next — live in `SavedCardRules`,
  so the two screens cannot disagree about which card is the default.
- **Sandbox/test card only.** `SavedCard` has **no field for a card number, a CVV or an encrypted
  blob**, and it is not stored masked either: what is persisted is the brand, the **last four digits
  only**, the expiry, the holder's name and the default flag. The full number and the CVV exist only
  inside `AddCardDraft`, which is deliberately **not** `Codable`, so they cannot reach disk. The one
  number this build accepts is a test card.
- **Status.** Built as a **DRAFT in PR #205**, whose base is `feat/F13-price-vat`, not `develop`. It
  was proposed **after** the Final Feature List, so it is **pending the tutor's approval** and **has
  not been tested on a device**.
- **If declined.** Revert the Card-details commits **as a group** — `48a769a8..4f6a2ec2`, 13 commits
  on `feat/F13-design-match` — and delete this item. F01–F17 are otherwise unaffected: no other
  feature reads `SavedCard` or `SavedCardStore`. The shared files inside that range are
  `AppContainer.swift`, `L10n.swift` and `en.lproj/Localizable.strings`, and their hunks only provide
  the saved-card store and its strings.

**Code required to implement** (files as they exist on `feat/F13-design-match`):

| File | What it carries |
|---|---|
| `Core/Payments/SavedCard.swift` (new) | the saved-card value, with no field for a number or CVV, and `SavedCardRules` |
| `Core/Payments/SavedCardStore.swift` (new) | the store protocol |
| `Core/Payments/FileSavedCardStore.swift` (new) | the per-user local file store, so the list survives a relaunch |
| `Core/Payments/InMemorySavedCardStore.swift` (new) | the in-memory store the tests use |
| `Features/Subscription/SavedCardsViewModel.swift` (new) | test-card validation, default selection, removal |
| `Features/Subscription/SavedCardsView.swift` (new) | the Card details screen and the add-card sheet |
| `Features/Subscription/PaymentViewModel.swift` (existing, changed) | the default card, the disabled Pay state, the Card row summary |
| `Features/Subscription/PaymentView.swift` (existing, changed) | the Card row that opens Card details |
| `Features/Subscription/ManageSubscriptionView.swift` (existing, changed) | the way into Card details for a signed-in student |
| `App/AppContainer.swift` (shared, changed) | provides the saved-card store |
| `Core/Localisation/L10n.swift`, `Resources/en.lproj/Localizable.strings` (existing, changed) | the new strings — English only, because this branch carries `en.lproj` only |

**9.4.2 Receipt email after a payment.**

- **What it is.** Once a payment succeeds, the student would receive the receipt by email, composed
  from the payment the **server** has already verified — not from anything the app claims happened.
- **Status.** **NOT built.** It needs a **server-side Cloud Function**, and deploying functions needs
  the **Firebase Blaze plan** with a budget alert and spend cap (docs/04 §5). Whether the team takes
  that plan is **the team leader's decision**, so nothing here is scheduled and no copy is written.
- **Where the key lives.** The email-service API key must **never be in the repo**. It would be a
  Cloud Function secret — the pattern `backend/functions/.env.example` already documents
  (`firebase functions:secrets:set …`, "never commit real values").
- **App side.** **Nothing** would be sent from the app until that decision is made: the iOS app has no
  mail path today, and the existing functions already own the charge and the entitlement.
- **If declined.** Nothing to revert — delete this item.

**Code required to implement** — described at the level of what must exist, because nothing is built
yet. Only files that really exist are named:

| What must exist | Where it would live |
|---|---|
| The receipt sender: a Cloud Function that composes and sends the mail | `backend/functions/src/` (existing; the functions are exported from `index.ts`) |
| The payment facts the receipt quotes | already server-side: `createCharge` and `tapWebhook` in `backend/functions/src/index.ts`, with the price and VAT decisions in `backend/functions/src/payments.ts` (both existing) |
| The email-service API key | a Cloud Function secret (`firebase functions:secrets:set …`) — the pattern in `backend/functions/.env.example` (existing). Never in the repo, never in the app |
| The app-side trigger | none until the plan decision is made; the app has no mail path today |







