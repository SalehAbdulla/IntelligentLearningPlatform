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
| Each student ≥2 features | §3 workload-balance table |
| One advanced feature, 1–2 developers | §5, **F15 AI Study Companion**, developed by M2 |

---

## 1. Ownership convention

Feature IDs are **stable** and referenced across every other document (`F03` → screens `D01–D07` → Firestore collections → test cases → rubric evidence). Never renumber; supersede instead.

| Prefix | Meaning |
|---|---|
| `F01…F14`, `F16…F17` | Standard feature |
| `F15` | Approved **advanced** feature |
| `M1…M5` | Team member handle (see §2) |
| `P0 / P1 / P2` | Priority tier, P0 = MVP must ship, P1 = should ship, P2 = stretch |

---

## 2. Team roster

Allocation version 3 follows the lecturer-approved `S01_G03_StudyForge_Allocation__version3_Corrected`. [approval evidence: to be attached]

| Handle | Name | Student ID | Role in team | Features owned | Frame suffix | Count |
|---|---|---|---|---|---|---|
| **M1** | **Saleh Abdulla** | `202300540` | Data, Auth & Admin lead | F01, F02, F14 | `Saleh_202300540` | 3 |
| **M2** | **Mohammed Almadhoon** | `202401702` | AI/ML & Tutor lead | F03, F05, F11, F15 | `Mohammed_202401702` | 4 |
| **M3** | **Tasbeeh Saeed** | `202305409` | Architecture & Payments lead | F06, F07, F13 | `Tasbeeh_202305409` | 3 |
| **M4** | **Shahad Ashoor** | `202305767` | UI/UX, Collaboration & Admin lead | F08, F09, F10, F12 | `Shahad_202305767` | 4 |
| **M5** | **Fatema Ghareeb** | `202304804` | Collaboration & Recall lead | F04, F16, F17 | `Fatema_202304804` | 3 |

> **M3's student ID — the one value to read carefully.** Her ID was recorded as `202300549` until
> **23 Oct 2026**, when two digits were found transposed and it was corrected to **`202305409`** at
> her request. Every **identity** reference and every **frame suffix** now carries `202305409`
> (renamed on 24 Oct 2026; see `deliverables/prototype/figma-content-audit.md` F3).
> **`.mailmap` is the deliberate exception:** her twelve merged commits are authored under
> `202300549@student.polytechnic.bh`, and rewriting merged history is not an option, so that address
> is kept as an **alias** so `git shortlog` still credits her. Deleting it would orphan all twelve.

### 2.1 Previous contributions

Fatema joined on 14 Oct 2026. The fifth seat’s F11, F12 and F13 work had been assigned to Mohammed, Shahad and Tasbeeh, respectively. Previous implementation, testing and design contributions remain credited to their authors. Saleh drew the F16 frames and Tasbeeh drew the F17 frames.

---

## 3. Workload-balance proof (rubric: *"the workload should be fairly distributed"*)

| Handle | Member | Features developed | Features tested | Development groups | Testing groups | Screens authored |
|---|---|---|---|---|---|---|
| **M1** | Saleh Abdulla | 3 | 5 | 2 | 2 | 54 |
| **M2** | Mohammed Almadhoon | 4 | 3 | 2 | 2 | 41 |
| **M3** | Tasbeeh Saeed | 3 | 3 | 2 | 2 | 32 |
| **M4** | Shahad Ashoor | 4 | 3 | 2 | 2 | 27 |
| **M5** | Fatema Ghareeb | 3 | 3 | 2 | 2 | 0 |

Each member develops two allocation groups and tests two groups developed by other members. Group sizes vary. Screen counts credit the original authors.



---

## 4. Master feature list (rubric deliverable table)

**Legend:** *Flow* is written as `trigger → step → … → outcome`.

| ID | Feature | Role | Main task | Flow | Dev | Tester |
|---|---|---|---|---|---|---|
| **F01** | Authentication & Role-Based Onboarding | All | Get a verified user onto the correct role-specific home screen | Launch → Splash → Onboarding (3) → Sign up email → Verify email → Role select → Profile wizard → Role home | M1 | M3 |
| **F02** | Material Upload & Course Library | Student, Tutor | Turn a PDF / photo / scan / link into a searchable, tagged, offline-available library item | Pick source → on-device compress + OCR → upload to Storage → write metadata → item appears in Library → open viewer | M1 | M4 |
| **F03** | AI Summary & Notes Generation | Student | Produce an accurate, cited summary of a chosen material | Open material → Generate sheet → choose length / style / language → grounded generation → TL;DR + key points + glossary → provenance chips → save to folder | M2 | M1 |
| **F04** | Flashcard Generation & Spaced Repetition | Student | Convert material into reviewable cards and have them scheduled automatically | Generate config (count / difficulty / card type) → review + edit cards → start session → flip → rate Again/Hard/Good/Easy → SM-2 writes next due date → session summary | M5 | M4 |
| **F05** | Quiz Generation & Attempt Analytics | Student, Tutor | Test recall and expose weak topics | Configure (MCQ / true-false / short answer, count, timer) → generate → answer with immediate feedback → submit → scorecard → review explanations → attempts feed `topicMastery` | M2 | M1 |
| **F06** | Study Plan Scheduling & Adaptive Re-planning | Student | Get a realistic, exam-aware revision calendar that fixes itself | Wizard (subjects → availability → deadlines → intensity) → AI plan → week/month calendar → session reminders → missed session → offer AI re-plan → accept | M3 | M5 |
| **F07** | Progress Tracking & Analytics | Student, Tutor | See mastery, streaks and weak areas over time | Activity events recorded → nightly aggregation → dashboard (streak, mastery %, time) → subject breakdown → weakness radar → achievements → export PDF | M3 | M5 |
| **F08** | Shared Study Folders | Study Group Member | Share resources with a study group, with real permissions | Create folder → invite by code / link / picker → assign view / comment / edit → members add materials and AI artefacts → folder activity feed | M4 | M1 |
| **F09** | Group Revision Spaces | Study Group Member | Revise together, synchronously, in real time | Join by code → shared board + pinned resources → group chat → launch live group quiz → real-time progress + leaderboard → results summary | M4 | M1 |
| **F10** | Resource Bookmarking & Collections | Student | Save anything for later and actually revisit it | Bookmark from any screen (long-press or toolbar) → choose / create collection → offline cache → collection view → resume navigation via deep link | M4 | M2 |
| **F11** | Tutor Content Studio | Tutor | Publish and manage course material for a cohort | Create course → build roster → publish material → AI content review queue → approve / edit / reject → cohort progress view → send announcement → export gradebook | M2 | M3 |
| **F12** | Admin Content Management & Moderation | Admin | Keep content correct, safe and compliant | Admin home KPIs → user list → user detail (role change / suspend) → moderation queue → flagged reports → taxonomy manage → AI config → audit log | M4 | M2 |
| **F13** | Subscription & Payments | Student | Buy and manage a premium tier securely | Paywall → plan select → compare → order summary (BHD) → Tap card / BenefitPay → processing → server-side verification → entitlement written → receipt → manage / cancel | M3 | M5 |
| **F14** | Notifications & Reminders | All | Bring the user back at exactly the right moment | Server event or local schedule → relevance / quiet-hours filter → FCM push or local notification → tap → deep link → inbox → preferences | M1 | M3 |
| **F15** | **ADVANCED** · AI Study Companion (Adaptive Coach) | Student | Get adaptive explanations and a personalised study path | Ask Coach → adjust explanation level → request a recommended study path → rate the response | M2 | M1 |
| **F16** | Admin-Moderated Group Chat | Admin, Study Group Member | Talk to a study group inside a chat that an admin moderates and is **always present in** | Open group chat → admin presence banner → post / read messages → moderator pins an announcement → any message can be hidden, deleted or flagged with a reason → member sees a tombstone → the action lands in the admin audit log | M5 | M2 |
| **F17** | Active Recall Space (Anki-style spaced repetition) | Student | Review everything due across **every** deck in one place, the way Anki does | Recall Space home → due-today counts by card state → filter by deck or tag → start session → flip → rate Again/Hard/Good/Easy with the next interval shown → learning steps graduate the card → session summary → retention, heatmap and streak update | M5 | M4 |

---

## 5. Advanced feature declaration (rubric: *"one approved advanced feature assigned to one or two developers"*)

### F15 · AI Study Companion (Adaptive Coach)

| Field | Value |
|---|---|
| **Feature ID** | F15 |
| **Sole developer** | Mohammed Almadhoon (M2) |
| **Tester** | Saleh Abdulla (M1), G03 |
| **Scope** | Adaptive coaching, personalised study paths and feedback. Version 3 excludes retrieval-augmented generation (RAG). |
| **Approval evidence** | [approval evidence: to be attached] |

The coach uses topic mastery to recommend a study path and integrates with the F06 planner. Previous contributions to the companion, including Mohammed’s retrieval work and Tasbeeh’s planning work, remain credited to their authors.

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
| **F15** | 1 Ask Coach a question · 2 Read the answer and adjust its explanation level · 3 Request a study path based on topic mastery · 4 Rate the response | Model unavailable · insufficient mastery data · very long response | `coachThreads/{id}`, `coachMessages/{id}`, `aiFeedback/{id}` |
| **F16** | 1 Open a group's chat · 2 Admin presence banner and shield badge render (the admin is **always** in the space) · 3 Post and read messages · 4 Moderator pins an announcement · 5 Long-press any message → Hide for everyone / Delete / Pin / Flag · 6 Reason sheet captured · 7 Message replaced by a "Removed by a moderator" tombstone · 8 Action written to the append-only audit log | Group owner tries to remove or demote the moderator (refused, with the reason shown) · moderator hides a message while a member is typing · member is muted or slow-mode is on · moderation action taken offline (queues, resolves on reconnect) · reporting a message that is already hidden | `groups/{id}/messages/{msgId}` (adds `hiddenAt`, `hiddenBy`, `hiddenReason`, `pinnedBy`), `groups/{id}/moderation/{actionId}`, `groups/{id}/members/{uid}` (moderator role), `auditLog/{id}` |
| **F17** | 1 Open the Recall Space · 2 Due-today queue built across **every** deck · 3 Counts shown by card state (new / learning / young / mature) · 4 Optionally filter by deck or tag · 5 Start session · 6 Reveal the answer · 7 Rate Again/Hard/Good/Easy, each showing the next interval · 8 Learning steps (1m → 10m) graduate the card before it enters the day ladder · 9 Session summary · 10 Retention, heatmap and streak update | Nothing due (show the next due time) · daily new-card or review limit reached · a learning card answered Again returns to step 1 · a card is deleted by another screen mid-session · daily limits or learning steps changed mid-session · offline | `decks/{id}/cards/{cardId}` (`sr` gains `learningStep`), `recallSettings/{uid}` |

**Design note to state in the document:** every feature above lists explicit edge cases. This is deliberate, the brief requires the prototype to include *"error and feedback states"*, and edge cases identified at design time are the cheapest possible way to satisfy that requirement.

---

## 7. Testing rotation matrix (rubric: *"Tester: another team member responsible for testing the feature"*)

| Allocation group | Features | Developer | Tester |
|---|---|---|---|
| G01 | F01, F14 | M1 | M3 |
| G02 | F02 | M1 | M4 |
| G03 | F03, F05, F15 | M2 | M1 |
| G04 | F11 | M2 | M3 |
| G05 | F06, F07 | M3 | M5 |
| G06 | F13 | M3 | M5 |
| G07 | F08, F09 | M4 | M1 |
| G08 | F10, F12 | M4 | M2 |
| G09 | F16 | M5 | M2 |
| G10 | F17, F04 | M5 | M4 |

The ten allocation groups cover all 17 features exactly once. Each member develops two groups and tests two groups. Developers and testers are different for every group.

**Handle → name legend** — M1 = Saleh Abdulla · M2 = Mohammed Almadhoon · M3 = Tasbeeh Saeed · M4 = Shahad Ashoor · M5 = Fatema Ghareeb.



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
| **F15** **AI Study Companion** *(advanced)* | H01–H08 | `coachThreads`, `coachMessages`, `aiFeedback` | §8, §13 | a (accuracy) · b (advanced) · d |
| **F16** **Admin-Moderated Group Chat** | N01–N06 (frames 142–147), I11 | `groups/{id}/messages`, `groups/{id}/moderation`, `auditLog` | §7, §14, §16 | b (admin role) · c · d (ethics, moderation) |
| **F17** **Active Recall Space** | O01–O07 (frames 148–154), E01–E09 | `decks/{id}/cards`, `recallSettings` | §7, §13 | a (revisit) · b · c |

**Reading it as a checklist:** every feature maps to at least one screen, at least one collection, one document section and at least two rubric areas. A feature that maps to only one of those is under-specified.







