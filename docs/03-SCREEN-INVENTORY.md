# 03, Screen Inventory & Figma Naming

> Rubric area **c · Mockups, 8 marks** (largest single block) and the entire **Project Prototype, 20 marks**.

**Rubric requirements this document serves:**

- *"Include multiple screens if the feature requires them."*
- *"Contain written descriptions for each screen explaining its purpose and layout."*
- *"Identify and label all UI elements, such as buttons, inputs, and labels, and explain their function."*
- *"The mockups should include all necessary screens, show clear navigation or screen flow."*
- *"All main features of the app are designed and linked based on your feature list."*
- *"Error & feedback states, user feedback, success, and error screens or messages should be included."*
- *"all frames/screens must be clearly named by developer, such as Login_Ahmed_2022XXXXX"* ← **mandatory naming rule**

---

## 1. Figma frame naming rule (non-negotiable)

The brief gives an explicit example format. We follow it **exactly**, extended with a sortable prefix:

```
NN_ScreenName_FirstName_StudentID
```

| Part | Rule | Example |
|---|---|---|
| `NN` | Two-digit sortable index, unique across the file | `03` |
| `ScreenName` | PascalCase, noun-first, from this document's inventory | `Login` |
| `FirstName` | Developer's first name, exactly as on the roster | `Saleh` |
| `StudentID` | Full student ID, no spaces | `202300540` |

**Handle → frame suffix (the roster, from [doc 02 §2](02-FEATURE-LIST-OWNERSHIP.md))**

| Handle in this doc | Member | Frame suffix to append |
|---|---|---|
| `{M1}` | Saleh Abdulla | `Saleh_202300540` |
| `{M2}` | Mohammed Almadhoon | `Mohammed_202401702` |
| `{M3}` | Tasbeeh Saeed | `Tasbeeh_202305409` |
| `{M4}` | Shahad Ashoor | `Shahad_202305767` |
| `{M5}` | Fatema Ghareeb | — no frames (the F16/F17 frames are `{M1}` and `{M3}`) |

> **The suffix is the member who drew the frame, not the feature's owner.** Where a feature has more than one contributor the frames are split accordingly: F15 (co-owned M2 + M3) is `LF_73`–`LF_76` Mohammed / `LF_77`–`LF_78` Tasbeeh, and the whole F16/F17 set — the 13 screens `142`–`154`, their 13 dark variants and the 13 wireframes — is `…_Saleh_202300540` for F16 and `…_Tasbeeh_202305409` for F17. Both features remain M5's; she drew none of the frames.

**Worked examples using the real roster**

```
03_Login_Saleh_202300540
28_MaterialUpload_Processing_OCR_Saleh_202300540
37_Summary_Result_Mohammed_202401702
47_Flashcard_Review_Back_Rate_Mohammed_202401702
65_StudyPlan_Calendar_Week_Tasbeeh_202305409
93_GroupSpace_SharedQuiz_Live_Shahad_202305767
115_Admin_AIConfig_Settings_Shahad_202305767
143_GroupChat_Message_Moderation_Menu_Saleh_202300540
150_RecallSpace_Session_Back_Rate_Tasbeeh_202305409
```

Group headings later in this document use the `{M1}` handle for brevity, expand it using the table above before creating the frame in Figma. **Every one of the 154 frames must carry a real name and student ID**, because the brief states: *"all frames/screens must be clearly named by developer, such as Login_Ahmed_2022XXXXX."*


**Figma file structure**, one **Page** per owner, so the file stays navigable and the marker can see authorship instantly:

| Figma Page | Owner | Contents |
|---|---|---|
| `0 · Cover & Legend` | M1 | Cover with app name, logo, team table, legend, navigation index |
| `1 · Design System` | M1 | Colour, type, spacing, components, icons, states |
| `2 · Flow Overview` | M3 | Full navigation map + per-feature flow diagrams |
| `3 · M1, Auth, Library & States` | M1 | Groups A, B, C, M |
| `4 · M2, AI Content & Tutor` | M2 | Groups D, E, F, J |
| `5 · M3, Plan, Progress & Payments` | M3 | Groups G, L |
| `6 · M2+M3, AI Companion` | M2, M3 | Group H (advanced feature) |
| `7 · M4, Collaboration & Admin` | M4 | Groups I, K |
| `8 · States & Prototype Wiring` | all | Error / empty / loading / success tokens, RTL proof, connection map |

**Build status, re-verified against the live file on 15 Oct 2026** by enumerating it through the Figma Plugin API (`getNodeByIdAsync` per page) rather than reading a page list off the canvas. **The file holds 7 pages**, not the 9 planned above:

| Figma Page | Node | Frames | Contents |
|---|---|---|---|
| `0 · Cover & Legend` | `0:1` | 1 | Cover with the five-member team table, legend and page index |
| `1 · Design System` | `1:2` | 2 | Design system, plus the glass-and-depth board |
| `2 · Flow Overview` | `1:3` | **23** | Navigation map · flow-diagram header · **17 feature flows (F01–F17)** · **4 system diagrams** (core learning loop, RAG pipeline, system architecture, AI-router decision tree) |
| `3 · Screens (all features)` | `1:4` | **119** | Every screen from every owner, on one page — see why below |
| `4 · States & Prototype Wiring` | `1:9` | 1 | The cross-cutting state set |
| `5 · Low-Fi Wireframes` | `54:2` | **107** | 106 low-fidelity wireframes plus the page header, each with its numbered-callout legend panel |
| `6 · Dark Mode Variants (P9-12)` | `83:2` | 106 | A dark-mode variant of every screen, for the P9-12 audit |

The page list earlier in this section is the **original 9-page plan**. It was consolidated to one page per prototype concern because **the Figma plugin API cannot create NAVIGATE links across pages**, so all screens must share a page for the prototype to work at all. Ownership is carried by the frame name and the cover table instead.

**✅ Groups N and O are drawn (15 Oct 2026).** F16 and F17's **13 frames (142–154)** are on page `3 · Screens`, taking it from **106 to 119**, and `FLOW_F16` / `FLOW_F17` are on page `2 · Flow Overview`, taking the feature flows from **15 to 17**. All 13 screen frames are named to the brief's rule — `NN_ScreenName_Saleh_202300540` for F16 and `NN_ScreenName_Tasbeeh_202305409` for F17, i.e. **by the member who drew each frame**, while both features remain M5's — and the two flow diagrams follow the same 1080-wide numbered-step idiom as `FLOW_F01–F15`, each ending in its edge case. Both flow diagrams are exported at 2× into [`deliverables/design-document/mockups/figures/`](../deliverables/design-document/mockups/figures/) as `FLOW_F16_Moderated_Group_Chat_Saleh.png` and `FLOW_F17_Active_Recall_Space_Tasbeeh.png`.

> **Still to do for full consistency:** the low-fidelity gap recorded here on 15 October 2026 was **closed on 24 October 2026** — page `5 · Low-Fi Wireframes` now carries **130 wireframes**, adding LF_142–LF_154 for groups N and O and LF_155–LF_157 / LF_172–LF_179 for the reworked F13 subscription states. Every built screen now has a low-fidelity counterpart, and the **dark variants were extended the same day to 130** on page `6`, so P9-12 holds against the 123 built screens.

Two gaps found and closed during this audit, both of which would have cost marks under *"all main features of the app are designed and linked based on your feature list"*:

- **F09 Group Revision Spaces had no screens at all.** Frames `88`–`94` are now built, matching the inventory in §3 Group I, and wired into a complete live-quiz chain (`88 → 89 → 90 → 92 → 93 → 94`).
- **`57_Quiz_Submit_Confirm` was missing.** The F05 flow in `DESIGN-DOCUMENT.md` §9 step 4 requires a confirmation before submitting with questions unanswered, but no frame existed. It is now built and wired between `54_Quiz_Take_MCQ` and `58_Quiz_Results_Scorecard`.

The P1 remainder (89 frames in this inventory) is retained as the plan but is deliberately out of scope for the build, per the cut-line protocol in [doc 01 §14](01-ROADMAP-PHASES-TODOLIST.md). **A correction, 28 October 2026:** this sentence used to say *"the exact list of unbuilt screen numbers is recorded in `deliverables/prototype/figma-link.txt` §9"* — **it is not there.** §9 holds the sharing-permission and `.fig`-export items and no screen numbers, so that cross-reference pointed at nothing. What the file actually supports is now measured and recorded in [`figma-audit.md` §Phase 5](../deliverables/prototype/figma-audit.md): **123 screens built**, and for M1's four groups (A, B, C, M) **every absent number is P1** — `19`–`23`, `32`, and `130`, `131`, `135`–`137`, `140`. Every one is a settings, state or preview variant rather than a happy path.

---

## 2. Priority tiers and the realistic cut-line

154 frames across 17 features is the full inventory. **At this component's 10% weight, that is far too much to build.** The realistic target is the **coverage floor** below.

| Tier | Frames | Meaning | Commitment at 10% weight |
|---|---|---|---|
| **Coverage floor** | **~55** | Every one of the 17 features' happy path, fully linked, correctly named. The minimum that satisfies *"all main features designed and linked"* | ⛔ **Non-negotiable** |
| **P0, full happy path** | **89** | The coverage floor plus secondary paths within each feature | **Target** |
| **P1, states & kits** | **51** | Error / empty / loading / success states, permission screens, component boards, accessibility proof | Only if the app is on track |
| **P2, stretch** | **1** | Voice-quiz variant | Cut |
| | **141** | Total inventory | Retained for completeness |

**Weight reality check:** the prototype is **10%** of the course. The working iOS app is **60% and must pass** ([doc 11](11-APP-IMPLEMENTATION-VIVA.md)). Spend Figma time proportionally, the **coverage floor of ~55 fully-linked frames** is worth more than 141 half-linked ones, and every hour saved goes to the app.

**Why keep the 141-frame inventory anyway:** it demonstrates the design thinking, and it is the source material for the design document's mockups section, 8 of that document's 20 marks, i.e. **4% of the course**. The inventory is a *plan*, not a commitment to build all of it in high fidelity.

> **Rule:** a linked prototype beats a large one. The rubric rewards *"interactive links between screens"* and *"a clearly structured prototype"*, not frame count. Cut P1 before you cut a single link.


---

## 3. Screen inventory

**Notation:** in the *Frame* column, `{M1}` expands to `FirstName_StudentID` for member M1 (e.g. `Saleh_202300540`), see §1. `F` = feature ID from [doc 02](02-FEATURE-LIST-OWNERSHIP.md). Tier: **P0** full happy path · **P1** states/kits · **P2** stretch.

The *Purpose & key labelled elements* column is written to be **copy-pasted directly into the Design Document**, because the rubric requires a written description plus labelled, explained UI elements for every screen. Writing them once here saves the team weeks.

### Group A, Onboarding & Auth · owner **M1, Saleh** · F01

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| A01 | `01_Splash_Logo_{M1}` | F01 | P0 | Branded launch. Centred **logo**, **app name**, **tagline**, indeterminate **loading indicator**. Auto-advances after auth check. **Status: Partially Implemented.** **The frames carry three onboarding-style page dots and the app shows none:** `84:13` holds "Dot 4/5/6" and the light Splash `1:64` holds the same three-dot strip, continuing `84:24`'s "Dot 1/2/3". A splash is not paged, so the app shows this row's loading indicator instead. The strip needs one ruling: remove it from the frames, or explain what it is. **Pending Owner Decision — M1.** **The light appearance also differs:** `1:64` draws a 72 pt tile with r18, a three-layer drop shadow and a gradient background, while the app draws one 112 pt tile from `surfaceVariant` and `outline` with no shadow or gradient, because docs/06 §1.1 moved dark surfaces to true-black neutrals without shadow or glow. That makes the light frame **Figma Update Required**, not an archived exclusion. **Light coverage is in scope and its mapping unverified:** only the Splash (`1:64`) has a confirmed light frame, and the other light frames in the file must not be cited as belonging to a screen until that mapping is verified. |
| A02 | `02_Onboarding_ValueProp_{M1}` | F01 | P0 | Slide 1 of 3. Headline "Upload anything.", **illustration**, **page dots**, **Skip** (text button), **Next** (primary). **Status: Implemented — Testing Pending.** **The page indicators ARE built**, through the design system's `SFPageDots` component in the footer of `Features/Onboarding/OnboardingView.swift`, bound to `viewModel.index` and tappable through `onSelect`. The pager passes `indexDisplayMode: .never` deliberately: that hides `TabView`'s own indicator so the themed component is the only one shown, and it is not evidence that dots are missing. Navigation matches this row: Skip completes onboarding, the primary button advances, and only the last page's button finishes. **The outstanding work is verification, not construction** — the component's visuals and the 24 × 8 active-dot treatment still need a device pass against `84:24` in both languages, and no runtime pass has been recorded. A01's splash dot strip is a separate question and does not change this row. |
| A03 | `03_Onboarding_HowItWorks_{M1}` | F01 | P0 | Slide 2 of 3. 4-step **pipeline diagram** (upload → generate → plan → practise) with numbered labels. **Status: Implemented — Testing Pending.** **The pipeline diagram IS built**, as `SFPipelineDiagram(steps: PipelineStep.all)` in `Features/Onboarding/OnboardingView.swift`; the component's own header names this frame, and each step is one accessibility element reading "Step n of 4". It renders as a numbered vertical rail: the **light** frame `1:87` stacks the four steps vertically the same way, while the **dark** frame `84:42` arranges them horizontally, so **which appearance is the reference must be recorded** — the remaining work is that comparison, not a second diagram. |
| A04 | `04_Onboarding_AIPrivacy_{M1}` | F01 | P0 | Slide 3 of 3. Explains where AI runs (on-device vs cloud), **privacy icon**, **Get Started** primary CTA. Trust-building screen. **Status: Implemented — Testing Pending**, with one wording decision open. **The frame and the app differ:** `84:69` reads "Your data stays yours", while the app reads "Your material stays yours" and adds three explicit claims — "Runs on your device", "Cloud, only when your device cannot", "Never used to train AI models". **The screen contradicts itself:** its body paragraph says files are "never uploaded to be processed", which cannot hold together with the second claim's admission that a task may run in the cloud (`Core/AI/AIRouter.swift` tries tiers in order and can fall through to a cloud engine). This note asserts no privacy guarantee and changes no product copy. **Pending Owner Decision — M1:** once the routing policy is confirmed, correct either the body or the second claim so the screen states one policy, and settle whether the headline says "data" or "material". |
| A05 | `05_SignUp_Email_{M1}` | F01 | P0 | **Email field**, **password field** with inline validation + **strength meter**, **Create account** primary, **Continue with Apple**, **ToS/Privacy** links. **"Continue with Apple" is NOT built, and deliberately.** App Store Guideline 4.8 requires Sign in with Apple only when another third-party login is offered, and this app has none: it is email/password only (`AuthService` has no OAuth path). The capability also needs a paid Apple Developer account this project does not have (docs/09 R22), so on the free team the button would be a dead control. The frame stays in the inventory and the behaviour is recorded here, exactly as A09's and A10's deviations are. **Status: Partially Implemented.** **The Terms of Service and Privacy Policy links are NOT functional:** the sentence is one attributed string with underlined phrases and no `Link` or `openURL`, and it ends with "These documents are not yet available". A sign-up that states its own terms do not exist cannot ship, so this is **incomplete functionality rather than a recorded deferral**, and its dependency is the two documents plus their URLs. **Figma Update Required on `85:2`:** the frame labels the name field "Preferred name (optional)" although a name is required, and its third password rule reads "An uppercase letter" while the app enforces a **symbol** (`Core/Auth/PasswordStrength.swift`). The app is correct; the frame must be redrawn. |
| A06 | `06_SignUp_OTP_Verify_{M1}` | F01 | P0 | **The address the link was sent to** (a mistyped address is the commonest reason a link never arrives), "check your inbox / spam" guidance, **I've verified, continue** primary which re-checks server-side, **resend timer** label, **sign out** for a wrong address. **Built as a verification *link*, not the 6-box OTP the frame shows**, Firebase email/password has no OTP, and a real code would need either phone auth (per-SMS cost) or Cloud Functions (Blaze). The screen's purpose is unchanged: prove the user controls the address. **Status: Approved Deferral for the link flow, which is built as described; Figma Update Required for `85:27`,** which still draws six code boxes and "Code expires in 9:41" although no OTP exists in Firebase email/password. Redrawing the frame is the feature owner's task; **no OTP implementation is authorised**, and the link flow stands as approved. |
| A07 | `07_Login_{M1}` | F01 | P0 | **Email/password fields**, **Forgot password?** link, **Face ID** biometric button, **Log in** primary, **inline error banner** for wrong credentials. **The "Face ID" button is NOT built, and deliberately.** It needs `LocalAuthentication` plus a considered decision about what is stored in the Keychain, so it is deferred to P1 and recorded here rather than shipped as a dead control, so the frame and the app cannot disagree. |
| A08 | `08_ForgotPassword_Request_{M1}` | F01 | P0 | **Email input**, **Send reset link** primary, **success confirmation** state ("Check your inbox"). |
| A09 | `09_ForgotPassword_Reset_{M1}` | F01 | P1 | **New password** + **confirm password**, live **rule checklist** (8 chars, number, symbol), **Reset** primary. **NOT built in-app, and deliberately.** Firebase's email/password reset completes on the provider's **hosted page** that the emailed link opens, the new password is chosen there and never passes through this app. Bringing it in-app means reading the link's `oobCode` from a **deep link**, which needs an associated domain, and registering one needs a paid Apple Developer account this project does not have (docs/09 R22). The app **can** be signed for a device now (R22 is resolved on that point), so the obstacle is the paid account alone. **The flow's purpose survives, and the product says so**: A08 sends the link and its confirmation now names where the reset happens, so a student is not left hunting for a screen that does not exist. Same class of deviation as A06's OTP, the frame stays in the inventory, the behaviour is documented. |
| A10 | `10_RoleSelect_{M1}` | F01 | P0 | **Three tappable role cards** (Student / Tutor / Admin), each with icon, title and "what you'll get" micro-copy. Sets Firestore `role`. **NOT built, and it cannot be as designed.** `role` is **server-owned**: `firestore.rules` accepts only `role == 'student'` on create, pins it with `keeps('role')` on update, and omits it from `editableProfileFields()`, so a client cannot promote itself to tutor or admin, which is precisely the property the authorisation model rests on. Roles arrive as **custom claims** written by an `onUserCreate` Cloud Function this project cannot deploy (no Blaze, docs/09 R21/D22). **So the flow has no role step: every account is created as a free student**, and a tutor/admin role is granted by the institution out of band. Opened as docs/09 **Q13** and answered there. |

### Group B, Profile & Settings · owner **M1, Saleh** · F01, F14

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| B01 | `11_ProfileSetup_Academic_{M1}` | F01 | P0 | **University field**, **major field**, **year segmented control**, **subject chips**, **add-a-subject field**, **Continue**. **Built so a student can type their own institution and subjects, not only pick from a list.** The catalogue is a starter set, because a global product cannot enumerate every university or course, so its entries are offered as quick-picks and the student may type their own: the typed institution is stored as written, and a typed subject's **name is its stored id** (there is no institutional catalogue to key against). A name matching a known course selects that course rather than creating a near-duplicate. This supersedes the earlier "chips are the picker, no free text" decision, which assumed a single institution's enrolment data; docs/09 Q10 carries the same. |
| B02 | `12_ProfileSetup_LearningStyle_{M1}` | F03 | P0 | (**Status: Implemented — Testing Pending.** **Screen implementation, feature ownership and testing responsibility are three different things here:** the screen is developed by the F01 member, belongs to **F03**, and docs/02 §7 assigns testers **per feature, not per screen** — F03's primary tester is the same member who develops this screen, so no non-developer screen owner is recorded. Where the matrix cannot resolve a screen-level responsibility, this row records the ambiguity rather than guessing at one.) **Four selectable cards** (Visual / Verbal / Read-Write / Kinesthetic). Each shows a *sample output preview* so the choice is meaningful, not abstract. **Continue**. **Built with the preview as a written line, not a rendered sample of generated output**, a real preview would mean running the AI on this screen, which costs a generation before the student has even started and depends on a model the Simulator cannot run (tier 0). The line says what the style changes, which is what a preview is for. The four styles are the app's existing `LearningStyle` cases rather than a UI list, so the screen cannot offer a style the prompt builder does not understand, and **Continue advances to B03 (study goals)**. |
| B03 | `13_ProfileSetup_StudyGoals_{M1}` | F06 | P0 | **Weekly-hours slider**, **target-grade selector**, **exam-date date pickers**, **Finish setup**. **Built: the hours slider (1–40 h/week, starting at the documented 12) and the target grade (A–D, a marked placeholder scale, docs/09 Q12), written together in one update, then Finish setup, which ends the flow because this is the wizard's last step. The exam-date pickers are NOT built: exam dates are per-course and per-term, so they belong to the study plan F06 owns rather than to a profile document, and putting them on the profile is how a document goes stale (docs/09 Q11)**, recorded here rather than left as an omission. Both answers are stored for F06 to consume; **nothing reads them yet**, so they are captured now and used when the planner lands. **Status: Implemented — Testing Pending, with one Approved Deferral** (the exam-date pickers, docs/09 Q11). **The remaining gap is integration, not the screen:** these answers are written and nothing reads them yet, so F06's planner is the consumer that must land before the fields have any effect — the screen is complete while its consumer is not. **Ownership is deliberately split:** the screen is developed by the F01 member, belongs to **F06**, and its tester is assigned to F06 in docs/02 §7, so the developer, the feature owner and the tester are three different parties. |
| B04 | `14_ProfileSetup_Complete_{M1}` | F01 | P1 | Success celebration, **choice summary list**, **Go to dashboard** primary. **Built with the summary read from the answers the wizard itself collected**, the flow carries each step's result (`ProfileSetupAnswers`), so the screen proves the app heard the student rather than re-reading the server or re-deriving the form's defaults. **Course ids are resolved back to names through the same catalogue B01 offers**, and an id the catalogue does not know is shown as the id rather than as a guessed name. **The primary button reads "Go to dashboard" as designed but currently lands on the signed-in home**, because the dashboard (B05) is F07's screen and does not exist yet, the label is kept as designed because that is where the flow goes the moment B05 lands. **The server-backed "has this student a profile?" gate is built**: a signed-in, verified student with no complete profile is routed to this wizard instead of straight to the home screen, and the answer is read from `users/{uid}` (`ProfileService.fetchProfile` → `StoredProfile`), so it survives a reinstall and a second device, the two moments a locally-remembered answer is wrong. Completeness is **derived** from the fields all three steps write (`StoredProfile.isComplete`) rather than from a marker this screen sets, so a student who abandons the wizard partway is asked again rather than let through with a half-built profile, and they are asked again **at the step they left off**, via `ProfileSetupStep.resumePoint(for:)`, with the steps they already answered summarised on this screen (`ProfileSetupAnswers(stored:)`). The wizard remains reachable without an account in DEBUG via `-seedProfileSetup` (`-profileSetupStep N` opens a later step). |
| B05 | `15_Home_Dashboard_Student_{M1}` | F07 | P0 | **Greeting header**, **streak flame + count**, **Today's plan** card, **due-cards badge**, **quick-action tiles** (Upload, Summarise, Quiz, Plan), **bottom tab bar**. |
| B06 | `16_Profile_View_{M1}` | F01 | P1 | **Avatar**, **name/ID**, **stat row** (mastery %, streak, hours), **badge strip**, **shortcut list**. **Built: the avatar (a monogram), the name and account address, the academic document and the study plan, and a shortcut into B07, fetched from nothing, because every value is already in hand** (the session, and the `users/{uid}` document the gate read), so opening the profile costs no round trip. **The stat row and badge strip are NOT built, and the screen says so**: mastery %, streaks and earned badges are gamification values written by a Cloud Function, and this project has no Cloud Functions (D22), a row of invented zeros would be worse than an honest note. The one statistic that IS real, **weekly study time**, appears in the plan section rather than the stat row. **Courses are resolved through the same catalogue B04 uses** (`AcademicCatalogue.courseNames(for:)`), so an unknown id is shown by its id on both screens. **The "ID" is the account's email**, a student recognises it and it identifies the account; an institutional student number is not collected yet (it arrives with enrolment, F02/C01). This screen is where the design puts the route into B07, so the signed-in home now links here rather than straight to the editor. |
| B07 | `17_Profile_Edit_{M1}` | F01 | P1 | Editable name / avatar / academic fields, **Save** and **Cancel** in nav bar, **unsaved-change warning**. **Built: the name and all four academic fields, with Save and Cancel in the bar and a discard confirmation.** The name is written through `AuthService.updateDisplayName`, because `UserSession.displayName` is read from the **Auth record**, not the document, writing only `users/{uid}` would leave every screen showing the old name; the same call updates the document field so a tutor roster does not disagree. **Only what changed is written** (a rename does not rewrite the academic document, and vice versa), which is also why Save is offered only when something has changed. **The academic controls deliberately differ from B01's**: an edit screen must display a value the placeholder catalogue does not know, a real institution, a real course id, so the university menu and course chips append stored-but-unknown values and a save KEEPS them rather than replacing them with the catalogue's contents. **The avatar is deferred and says so on screen**: `avatarUrl` is allowlisted, but Cloud Storage needs Blaze and is bypassed (D24, docs/09 R21), so the screen shows a monogram derived from the name plus a note, instead of a control that cannot work. **The system back button is replaced by Cancel**, because a swipe-back cannot be intercepted and would lose an edit without asking. Reached for now from a link on the signed-in home (B05/B06/B08 do not exist yet), which is recorded rather than left implicit. |
| B08 | `18_Settings_Main_{M1}` | F14 | P1 | Grouped list rows: Account · Notifications · Accessibility · Language · AI & Data · Subscription · **Sign out** (destructive). |
| B09 | `19_Settings_Notifications_{M1}` | F14 | P1 | **Per-type toggles** (study reminders, quiz due, group activity), **quiet-hours time pickers**, **Send a test reminder**, **Save**. **The test-reminder row fires one real local notification on demand**, resolving permission through the `NotificationAuthorizer` first and delivering through the `NotificationScheduler` seam, so notifications can be demonstrated and verified in the viva without waiting for a scheduled session (docs/11 §6). Before it landed the app could ask for permission and keep an inbox but never actually post a notification. |
| B10 | `20_Settings_Accessibility_{M1}` | - | P1 | **Text-size stepper**, **dyslexia-friendly font toggle**, **reduce motion toggle**, **high-contrast toggle**, live preview card. |
| B11 | `21_Settings_Language_RTL_{M1}` | - | P1 | **EN / AR segmented switch** with **instant RTL preview** panel. Evidence for SDG 10. |
| B12 | `22_Settings_AIDataPrivacy_{M1}` | F15 | P1 | **On-device vs cloud toggle**, **data-retention explainer**, **Delete my AI data** destructive button, **confirmation dialog**. |
| B13 | `23_Settings_Subscription_{M1}` | F13 | P1 | **Current plan card**, **renewal date**, **Upgrade** / **Manage** / **Cancel** actions, billing-history link. |

### Group C, Courses & Material Library · owner **M1, Saleh** · F02

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| C01 | `24_Courses_List_{M1}` | F02 | P0 | Enrolled **course cards** with colour tag, material count, next-deadline chip, **+ Add course** button. |
| C02 | `25_Course_Detail_{M1}` | F02 | P0 | Course header, **tab bar** (Materials / Decks / Quizzes / Plans / Members), material list, **Upload** FAB. |
| C03 | `26_MaterialUpload_SourcePicker_{M1}` | F02 | P0 | **Source grid**: Files · Photos · Camera scan · Paste link · Paste text. **Recent files** strip. **Cancel**. **Built for TWO sources: pasted text and a PDF from Files.** Photos and camera scan need Vision and a camera session this build has not wired, and a pasted link needs a network fetch with failure modes of its own; the two that ship run end to end today, on the device, with no new capability. Rendered as **two radio cards rather than an icon grid**, with two sources a grid is two tiles wide, and the radio card is the control the design system already has for "pick one, and here is what it means". **The recent-files strip is not built**: it needs a file-picker history that iOS owns. **Importing a duplicate is caught before it is written**: the extracted text's hash is checked against the library, and the student chooses **Replace** or **Keep both** rather than the app silently adding a second copy (docs/02 §6, the F02 "duplicate file" edge case). |
| C04 | `27_MaterialUpload_Compress_Progress_{M1}` | F02 | P1 | Client-side **downscale + compress** progress bar with size before/after label. Cost-saving step, made visible. |
| C05 | `28_MaterialUpload_Processing_OCR_{M1}` | F02 | P0 | On-device **OCR / text-extraction** progress with page count ("Extracting page 4 of 22"), **background-safe** notice. **Built as on-device PDF text extraction inside the import sheet** (`PdfKitTextExtractor`), not as its own screen: extraction of a student's PDF is sub-second, so a progress screen would be a flash. Read **page by page** rather than through `PDFDocument.string`, so one unparseable page does not lose the rest of the document. **The page-count progress and the background-safe notice arrive with the scan path**, which is genuinely slow, and that path is **Vision OCR for images, which is NOT built**: PDFKit reads a born-digital PDF, while a photographed page needs Vision. **The Sprint-1 gate's "upload a real PDF" is covered**; "a photo of a page" is not. |
| C06 | `29_MaterialUpload_Success_{M1}` | F02 | P0 | **Success check**, extracted character count, **Generate now** primary (summary/cards/quiz), **View in library**. **Built as the sheet closing on success, with the material appearing in the library**, the destination the design's "View in library" names. **"Generate now" is not built**: generation is F03/F04, neither of which exists, so the button would lead nowhere; the shortcut arrives with them. **The extracted character count is kept on the record** (`Material.characterCount`) and has a screen to appear on when C06 becomes one. |
| C07 | `30_MaterialUpload_Error_UnsupportedFormat_{M1}` | F02 | P1 | **Error state**: unsupported format / file too large / no text found in scan. **Retry** + **Choose another file** + *why* explanation. **Built as an inline banner in the import sheet, with two failures deliberately kept apart**: `MaterialError.unreadable` (the file could not be opened) and `.noTextFound` (it opened and had no words in it), different problems, so different copy and a different next move, which is the distinction `AppError.materialUnreadable` already carried. **"Choose another file" is the sheet itself** (the source cards stay put), and **"Retry" is the button that was pressed** rather than a second control beside it. **"File too large" is not built**: that limit exists to protect an upload, and D24 means there is no upload. |
| C08 | `31_Library_Materials_List_{M1}` | F02 | P0 | All materials with **cover thumbnails**, **type icon**, **tag chips**, **offline-available cloud icon**, **sort control**. **Built: the list, the search field, and a designed empty state, read from the ON-DEVICE store.** The import path that fills it is NOT built yet (C03 source picker, C04 compression, C05 OCR), what exists is the library those screens will write into, and `-seedLibrary` (DEBUG) fills it with sample materials so the screen can be shown without importing by hand. **`MaterialStore` is where the feature's real decision lives**: Cloud Storage is bypassed (D24, docs/09 R21), so a material's text stays on the device and the store owns where, `FileMaterialStore` in the app, `InMemoryMaterialStore` in previews and tests, and no screen can tell the difference. **Search matches the title, the tags AND the extracted text**, the words inside the document, which is what "searchable" means in the brief, filtering in memory because the library is local and small. **The "offline-available cloud icon" has no counterpart, deliberately**: under D24 nothing leaves the device, so a cloud badge would promise a sync that does not exist; the empty state says where materials live instead. **Cover thumbnails and the sort control are deferred**: a thumbnail needs the source image, which arrives with the viewer (C10), and newest-first is the one order that matters before there is enough material to sort. |
| C09 | `32_Library_Search_Filter_{M1}` | F02 | P1 | **Search field** with recent queries, **filter sheet** (course, type, date, tags, has-AI-artefact), **active-filter chips**. |
| C10 | `33_Material_Detail_Viewer_{M1}` | F02 | P0 | **PDF/image viewer** with page scrubber, **highlight tool**, **bookmark**, **Generate** toolbar, **provenance jump target** for AI citations. |
| C11 | `34_Material_GenerateActionSheet_{M1}` | F02 | P0 | **Action sheet**: Summarise · Make flashcards · Make quiz · Add to study plan. Each shows estimated AI cost/time. |

### Group D, AI Summaries & Notes · owner **M2, Mohammed** · F03

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| D01 | `35_Summary_Configure_{M2}` | F03 | P0 | **Length selector** (Short / Standard / Exam-ready), **style selector** (Bullets / Narrative / Cornell notes), **language toggle** (EN/AR), **focus-topics input**, **Generate** primary. |
| D02 | `36_Summary_Generating_{M2}` | F03 | P0 | Streaming **generation skeleton** with progress dots, **cancel** button, and an honest **engine badge** ("On-device · private") explaining which AI tier is running. |
| D03 | `37_Summary_Result_{M2}` | F03 | P0 | **TL;DR card**, **Key points list**, **Glossary terms** with definitions, **confidence band** per block, **provenance chips** (`p.12`), toolbar: Edit · Save · Share · Make cards. |
| D04 | `38_Summary_Provenance_Citation_{M2}` | F03/15 | P0 | Tapping a provenance chip opens a **bottom sheet** with the source snippet highlighted, page number and a **Open in material** button. This is the accuracy story made tangible. |
| D05 | `39_Summary_Edit_Rename_{M2}` | F03 | P1 | Editable rich-text body, **title field**, **Save** / **Discard**, **"AI-drafted" watermark** toggle retaining provenance. |
| D06 | `40_Summary_SaveToFolder_{M2}` | F03/08 | P1 | **Folder picker** with search, **Create new folder** inline, **permission indicator** if the folder is shared. |
| D07 | `41_Summary_Error_QuotaExceeded_{M2}` | F03/15 | P0 | **Graceful quota failure**: "Your free AI generations reset in 3 h 12 m." Options: switch to on-device engine · upgrade plan · try later. **Never a raw error.** |

### Group E, Flashcards & Spaced Repetition · owner **M5, Fatema** · F04 *(`E` frames drawn by **M2, Mohammed** — authorship preserved)*

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| E01 | `42_Decks_List_{M2}` | F04 | P0 | Deck cards with **card count**, **due-today badge**, **mastery ring**, **last-reviewed label**; **+ New deck** button. |
| E02 | `43_Flashcards_Generate_Config_{M2}` | F04 | P0 | **Card-count stepper** (10/20/30/50), **difficulty segmented control**, **card-type selector** (Q&A · Cloze deletion · Image-occlusion · Reversible), **source-range picker** ("pages 1–40"), **Generate**. |
| E03 | `44_Flashcards_Generating_{M2}` | F04 | P0 | Streaming card-by-card progress ("12 of 30 cards"), **engine badge**, **cancel**. |
| E04 | `45_Deck_Detail_{M2}` | F04 | P0 | Deck header, **due / new / learning / mastered** counters, card list with per-card mastery dot, **Study now** primary, **Edit deck** menu. |
| E05 | `46_Flashcard_Review_Front_{M2}` | F04 | P0 | **Large question card**, **progress bar** (7/20), **reveal (tap anywhere) hint**, **bookmark card** icon, **close (with progress saved)** button. |
| E06 | `47_Flashcard_Review_Back_Rate_{M2}` | F04 | P0 | **Answer face** + explanation, **four rating buttons** (Again · Hard · Good · Easy) each showing the **next interval** (`<1m`, `2d`, `5d`, `11d`), **provenance chip**. |
| E07 | `48_Flashcard_Session_Summary_{M2}` | F04 | P0 | **Session stats** (cards reviewed, accuracy, time), **next due date**, **streak increment** animation, **Done** / **Keep going**. |
| E08 | `49_Flashcard_Manual_Create_Edit_{M2}` | F04 | P1 | **Front/back text editors**, **image attach**, **tags picker**, **deck selector**, **Save**. |
| E09 | `50_Flashcards_Offline_EmptyState_{M2}` | F04 | P1 | **Empty state**: "No cards due today." Also shows **offline mode banner** and *last synced* timestamp. |

### Group F, Quizzes · owner **M2, Mohammed** · F05

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| F01 | `51_Quizzes_List_{M2}` | F05 | P0 | Quiz history cards with **score**, **date**, **source material**, **topics missed chips**, **Retake** button. |
| F02 | `52_Quiz_Generate_Config_{M2}` | F05 | P0 | **Question-type selector** (MCQ · True/False · Short answer · Mixed), **question-count stepper**, **difficulty**, **timer toggle + minutes**, **focus-topics input**, **Generate**. |
| F03 | `53_Quiz_Generating_{M2}` | F05 | P1 | Question-by-question generation progress with **cancel**, plus **"grounded in your material"** reassurance line. |
| F04 | `54_Quiz_Take_MCQ_{M2}` | F05 | P0 | **Question counter** (3 of 10), **timer ring**, **question stem**, **four answer options**, **Skip** and **Next**, **progress bar**, **flag-question icon**. |
| F05 | `55_Quiz_Feedback_Correct_{M2}` | F05 | P0 | **Correct state**: green option fill, checkmark, **"Why" explanation panel**, **provenance chip**, **Next question** primary. |
| F06 | `56_Quiz_Feedback_Incorrect_{M2}` | F05 | P0 | **Incorrect state**: red fill on chosen option, green on the correct one, **explanation**, **provenance chip**, **Add this to my revision plan** secondary action. |
| F07 | `57_Quiz_Submit_Confirm_{M2}` | F05 | P0 | **Confirmation dialog**: unanswered-question warning, **Submit** / **Review unanswered**; timed variant warns about time remaining. |
| F08 | `58_Quiz_Results_Scorecard_{M2}` | F05 | P0 | **Big score ring** (8/10 · 80%), **time taken**, **topic performance bars**, **weak-topic callout**, **Review answers** / **Retake weak topics** primaries. |
| F09 | `59_Quiz_Review_Answers_Explanations_{M2}` | F05 | P0 | Scrollable per-question review: your answer, correct answer, explanation, **provenance chip**, **topic tag**. Feeds `topicMastery`. |

### Group G, Study Plan & Progress · owner **M3, Tasbeeh** · F06, F07

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| G01 | `60_StudyPlan_Wizard_Subjects_{M3}` | F06 | P0 | **Subject multi-select chips** with per-subject priority slider, **Continue**, **step indicator** (1 of 4). |
| G02 | `61_StudyPlan_Wizard_Availability_{M3}` | F06 | P0 | **Weekly availability grid** (days × time blocks, tap-to-toggle), **blocked-days picker**, **Continue**. |
| G03 | `62_StudyPlan_Wizard_Deadlines_{M3}` | F06 | P0 | **Exam/assignment date list** with add button, per-item **weighting field**, **Continue**. |
| G04 | `63_StudyPlan_Wizard_Intensity_{M3}` | F06 | P0 | **Intensity segmented control** (Light / Balanced / Intensive), **session-length stepper**, **reminder-time picker**, **Generate my plan**. |
| G05 | `64_StudyPlan_Generating_{M3}` | F06 | P1 | Plan-generation progress with an explanation of *what* the scheduler is optimising (spacing, deadline weighting, review load). |
| G06 | `65_StudyPlan_Calendar_Week_{M3}` | F06 | P0 | **Week grid** of colour-coded session blocks per subject, **today highlight**, **drag handle** on blocks, **+ Add session**. |
| G07 | `66_StudyPlan_Calendar_Month_{M3}` | F06 | P1 | **Month view** with session-density dots, **deadline markers**, **tap day → day detail**. |
| G08 | `67_StudyPlan_Session_Detail_{M3}` | F06 | P0 | **Session detail sheet**: subject, topic, duration, linked material, **Start now** primary, **Reschedule** / **Skip** / **Mark done**. |
| G09 | `68_StudyPlan_MissedSession_Reschedule_{M3}` | F06 | P0 | **AI re-plan prompt**: "You missed 2 sessions, rebalance the week?" Shows the **before/after diff**, **Accept new plan** primary. This is the adaptive-planner innovation made visible. |
| G10 | `69_Progress_Dashboard_{M3}` | F07 | P0 | **Stat ring row** (mastery %, streak, hours this week), **weekly activity bar chart**, **subjects-in-progress list**, **goal progress bar**. |
| G11 | `70_Progress_WeaknessRadar_{M3}` | F07 | P0 | **Radar chart** of topic mastery, **weakest-topics cards** with **Make quiz** / **Add to plan** actions. Directly closes the measure → adapt loop. |
| G12 | `71_Progress_Achievements_{M3}` | F07 | P1 | **Badge grid** (earned in colour, locked dimmed with unlock hint), **streak calendar heatmap**, **next milestone card**. |
| G13 | `72_Progress_ExportReport_{M3}` | F07 | P1 | **Export sheet**: date range picker, include-toggles, **Share as PDF** primary, **success toast**. |

### Group H, ADVANCED FEATURE · AI Study Companion (RAG + Adaptive Coach) · owners **M2, Mohammed + M3, Tasbeeh** · F15

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| H01 | `73_Coach_Home_{M2}` | F15 | P0 | **Prompt-suggestion cards** ("Explain Chapter 4 simply", "Quiz me on lecture 3"), **library-scope chip** showing which materials are searchable, **ask bar**. |
| H02 | `74_Coach_Chat_Conversation_{M2}` | F15 | P0 | **Message bubbles**, **citation chips** under AI answers, **streaming cursor**, **thumbs up/down**, **copy** and **save as note** actions. |
| H03 | `75_Coach_ExplainLevel_Toggle_{M2}` | F15 | P0 | **Segmented control**: Explain like I'm 12 · Standard · Exam-level · In Arabic. Re-renders the same answer at a different depth. |
| H04 | `76_Coach_Citation_SourceSheet_{M2}` | F15 | P0 | **Source sheet**: material title, page number, **highlighted snippet**, **relevance score**, **Open in viewer** button. The anti-hallucination guarantee, visible. |
| H05 | `77_Coach_StudyPath_Recommended_{M3}` | F15 | P0 | **Step-by-step study path** (ordered cards: read → cards → quiz → review) generated from weakness data, each with estimated time and **Add all to plan** primary. |
| H06 | `78_Coach_QuizMe_Voice_{M3}` | F15 | P2 | **Voice-mode quiz**: mic button with waveform, **live transcript**, **spoken feedback**. Accessibility + learning-style evidence. |
| H07 | `79_Coach_RateResponse_{M2}` | F15 | P1 | **Feedback sheet**: helpfulness stars, **what went wrong** chips (wrong / too long / off-topic), optional comment, **Submit**. Feeds prompt-improvement loop. |
| H08 | `80_Coach_OnDeviceUnavailable_Fallback_{M2}` | F15 | P0 | **Graceful-degradation screen**: explains that on-device Apple Intelligence is unavailable on this device/simulator, offers **Use cloud engine** (with privacy note) or **Continue offline**. Prevents a dead end. |

### Group I, Collaboration: Folders, Group Spaces, Bookmarks · owner **M4, Shahad** · F08, F09, F10

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| I01 | `81_Folder_Shared_List_{M4}` | F08 | P0 | **Shared-folder cards** with member avatar stack, item count, **role pill** (Owner/Editor/Viewer), last-activity label; **+ New folder**. |
| I02 | `82_Folder_Detail_{M4}` | F08 | P0 | Folder header with **member avatars**, **tab bar** (Items / Activity / Members), item grid, **Add item** FAB, **share** toolbar icon. |
| I03 | `83_Folder_Create_Edit_{M4}` | F08 | P0 | **Folder-name field**, **colour/icon picker**, **linked-course selector**, **initial visibility segmented control**, **Create**. |
| I04 | `84_Folder_Invite_Members_{M4}` | F08 | P0 | **Search field** for classmates, **contact list** with multi-select checkboxes, **per-invitee permission picker**, **Send invites**. |
| I05 | `85_Folder_InviteCode_Share_{M4}` | F08 | P1 | **6-character invite code** (large, tappable to copy), **share link**, **QR code**, **expiry picker**, system **share sheet** trigger. |
| I06 | `86_Folder_MemberPermissions_{M4}` | F08 | P0 | **Member rows** with avatar, name, and **permission segmented control** (View / Comment / Edit / Remove). Owner row is locked with explanation. |
| I07 | `87_Folder_EmptyState_{M4}` | F08 | P1 | **Empty state**: "No folders yet." Illustration + **Create your first folder** + **Join with a code**. |
| I08 | `88_GroupSpace_List_{M4}` | F09 | P0 | **Group cards** with cover gradient, member count, **next session countdown**, **live-now badge**, unread-chat dot. |
| I09 | `89_GroupSpace_JoinByCode_{M4}` | F09 | P0 | **Code entry** (6 boxes), **Join** primary, **error state** for invalid/expired code with retry guidance. |
| I10 | `90_GroupSpace_Detail_Board_{M4}` | F09 | P0 | **Shared board**: pinned resources, upcoming session card, member list, **Chat** and **Start group quiz** primaries, live-presence dots. |
| I11 | `91_GroupSpace_Chat_{M4}` | F09 | P1 | **Message list** with sender avatars, **shared-resource attachment cards**, **reaction row**, **input bar** with attach + send. |
| I12 | `92_GroupSpace_SharedQuiz_Lobby_{M4}` | F09 | P1 | **Lobby**: participant avatars filling in, **ready checkmarks**, **topic + question-count settings** (host only), **Start quiz** (host), **waiting** spinner (members). |
| I13 | `93_GroupSpace_SharedQuiz_Live_{M4}` | F09 | P1 | **Live quiz**: question stem, answer options, **per-player progress strip**, **live leaderboard rail**, **timer ring**, answering state vs answered state. |
| I14 | `94_GroupSpace_Quiz_Results_Leaderboard_{M4}` | F09 | P1 | **Final leaderboard** with rank medals, per-player score, **topic accuracy bars**, **Challenge rematch** / **Review answers** primaries. |
| I15 | `95_Bookmarks_Collections_{M4}` | F10 | P0 | **Collection cards** with cover mosaic, item count, **offline-available badge**; **+ New collection**. |
| I16 | `96_Bookmark_Collection_Detail_{M4}` | F10 | P0 | Bookmarked items with **source-type icon**, **saved date**, **swipe actions** (remove / move / open), **select-and-share**. |
| I17 | `97_Bookmark_Save_Sheet_{M4}` | F10 | P0 | **Save sheet** from any screen: **collection picker** with checkmarks, **Create new** inline, **also save offline** toggle, **Save** primary. |
| I18 | `98_Bookmarks_EmptyState_{M4}` | F10 | P1 | **Empty state** explaining what bookmarks do + **Browse library** CTA. Also demonstrates the **offline-first** story. |

### Group J, Tutor / Teacher Content Studio · owner **M2, Mohammed** · F11

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| J01 | `99_Home_Dashboard_Tutor__{M2}` | F11 | P0 | **Cohort KPI row** (students, active this week, avg mastery, at-risk count), **courses list**, **pending AI-review badge**, **Create course** primary. |
| J02 | `100_Tutor_Course_List__{M2}` | F11 | P1 | Course cards with **code**, **enrolment count**, **term dates**, **published-material count**, **archive** swipe action. |
| J03 | `101_Tutor_Course_Create_Edit__{M2}` | F11 | P0 | **Course name/code fields**, **term date pickers**, **cover colour picker**, **enrolment mode** (open / code / approval), **Save**. |
| J04 | `102_Tutor_Course_Roster__{M2}` | F11 | P0 | **Student table** (name, ID, mastery %, last active), **search + filter**, **invite students**, **export CSV**; row taps to progress detail. |
| J05 | `103_Tutor_Material_Publish__{M2}` | F11 | P0 | **Upload staged as a draft with visibility controls**, **publish date/time picker**, **target cohort selector**, **notify students toggle**, **Publish** primary. |
| J06 | `104_Tutor_AI_Content_ReviewQueue__{M2}` | F11 | P0 | **Review queue list** of AI-generated items awaiting approval, **pending/source/material** columns, **bulk approve** and **filter by confidence**. |
| J07 | `105_Tutor_AI_Content_EditApprove__{M2}` | F11 | P0 | Split view: **AI-drafted item on the left editable**, **source snippet on the right**, **confidence badge**, **Approve** / **Edit & approve** / **Reject with reason**. This is the human-in-the-loop ethics control. |
| J08 | `106_Tutor_StudentProgress_Detail__{M2}` | F11 | P1 | Per-student **mastery radar**, **session history**, **risk flags**, **Send encouragement** action (privacy-respecting: aggregate-first). |
| J09 | `107_Tutor_Announcement_Compose__{M2}` | F11 | P1 | **Message editor** with templates, **audience selector** (course / group / individual), **schedule send**, **Send now**. |
| J10 | `108_Tutor_Gradebook_Export__{M2}` | F11 | P1 | **Gradebook table** (quiz scores, card mastery, plan adherence), **column config**, **date range**, **Export CSV / PDF** primaries. |

### Group K, Admin Content Management · owner **M5, Fatema** · F12 *(`K` frames drawn by **M4, Shahad** — authorship preserved)*

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| K01 | `109_Home_Dashboard_Admin__{M4}` | F12 | P0 | **Platform KPI cards** (users, DAU, AI calls today vs free-tier cap, storage used vs quota), **alert banners** (quota approaching, reports open), **quick-nav grid**. |
| K02 | `110_Admin_Users_List__{M4}` | F12 | P0 | **User table** with search, **role filter chips**, **status badge** (active/suspended), **last login**, **row overflow menu**. |
| K03 | `111_Admin_User_Detail__{M4}` | F12 | P1 | User profile, **role changer** with confirmation dialog, **suspend / reactivate**, **activity log**, **support actions**. |
| K04 | `112_Admin_Moderation_Queue__{M4}` | F12 | P0 | **Queue of reported items** with **preview**, **reason chips**, **reporter**, **age**; **Approve / Remove / Escalate** actions. |
| K05 | `113_Admin_FlaggedReports__{M4}` | F12 | P1 | **Report detail**: reported content, report history, **prior-action list**, **decision panel with mandatory reason**, **audit note**. |
| K06 | `114_Admin_Taxonomy_Manage__{M4}` | F12 | P1 | **Subject / tag CRUD** list with drag-reorder, **merge duplicates** tool, **usage count** per tag. |
| K07 | `115_Admin_AIConfig_Settings__{M4}` | F12 | P0 | **Engine routing policy** (on-device-first / cloud-first / offline-only), **prompt-template editor per artefact type**, **per-user daily quota stepper**, **cost-estimate readout**. This screen *is* the cost-governor innovation made operational. |
| K08 | `116_Admin_AuditLog__{M4}` | F12 | P1 | **Filterable audit trail** (actor, action, target, timestamp), **export**, **redacted-fields indicator** for privacy compliance. |
| K09 | `117_Admin_Broadcast_Notification__{M4}` | F12 | P1 | **Broadcast composer**: audience segment builder, title/body fields, **preview as push notification**, **schedule**, **Send with confirmation**. |

### Group L, Subscription & Payments (Tap Payments) · owner **M3, Tasbeeh** · F13

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| L01 | `118_Paywall_Plans__{M3}` | F13 | P0 | **Three plan cards** (Free / Plus / Pro) with **BHD pricing**, **monthly-annual toggle with save %**, **recommended ribbon**, **Continue** primary, **restore purchases** link. |
| L02 | `119_Paywall_FeatureCompare__{M3}` | F13 | P1 | **Comparison table** of AI generations, materials, group spaces, offline export per tier, **sticky plan headers**, **Choose plan** buttons. |
| L03 | `120_Checkout_OrderSummary_BHD__{M3}` | F13 | P0 | **Order summary**: plan, term, **subtotal / VAT 10% / total in BHD**, **promo-code field**, **terms checkbox**, **Proceed to payment**. |
| L04 | `121_Payment_Method_Select__{M3}` | F13 | P0 | **Payment method cards**: Card · BenefitPay · Apple Pay · KNET, with **supported-network icons** (Visa/Mastercard), **secure-payment trust row**. |
| L05 | `122_Payment_Card_Entry__{M3}` | F13 | P0 | **Tap Card SDK** secure fields (number/expiry/CVV), **no card data ever touches our servers**; **save card** toggle, **Pay BHD 4.900** primary, **PCI-DSS note**. |
| L06 | `123_Payment_BenefitPay_Redirect__{M3}` | F13 | P1 | **Web-redirect handoff** state with a clear explanation ("You'll return to StudyForge automatically"), **cancel** action, **progress indicator**. |
| L07 | `124_Payment_Processing__{M3}` | F13 | P0 | **Processing overlay** with **never-double-charge** copy and a **Do not close** instruction. |
| L08 | `125_Payment_Success_Receipt__{M3}` | F13 | P0 | **Success check**, **receipt card** (amount, method, last 4 digits, Tap reference), **unlocked-features list**, **Done**. |
| L09 | `126_Payment_Failed_Retry__{M3}` | F13 | P0 | **Failure state** with **decline reason** (insufficient funds / 3-D Secure timeout / network), **Retry** and **Try another method** primaries. |
| L10 | `127_Subscription_Manage_Cancel__{M3}` | F13 | P1 | **Current plan panel**, renewal date, **payment-method list** with default toggle, **Cancel subscription** destructive + **retention dialog**. |

### Group M, System, Notifications & Cross-cutting States · owner **M1, Saleh** · F14

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| M01 | `128_Notifications_Inbox_{M1}` | F14 | P0 | **Notification list** grouped by day, **type icons**, **unread dots**, **swipe to mark read**, **grouped section headers**. |
| M02 | `129_Notification_Permission_Request_{M1}` | F14 | P0 | **Primer screen *before* the system prompt** explaining value ("so your plan keeps you on track"), **Enable** / **Not now**. Improves opt-in rate. |
| M03 | `130_Push_StudyReminder_{M1}` | F14 | P1 | **Push notification preview**: "Chemistry, 25 min. Your flashcards are ready." with **deep-link** open target. |
| M04 | `131_Push_QuizDue_{M1}` | F14 | P1 | **Push preview**: weekly quiz ready with one-tap **Start** action button. |
| M05 | `132_Global_Search_{M1}` | - | P0 | **Unified search** across materials, summaries, decks, quizzes, folders, bookmarks; **scope chips**, **recent searches**, **result-type tabs**. |
| M06 | `133_Error_NoInternet_OfflineBanner_{M1}` | F14 | P0 | **Offline banner** + queue indicator ("3 changes will sync"), cached-content badge. Explicitly required by the rubric's *error & feedback states*. |
| M07 | `134_Error_Server_Retry_{M1}` | - | P0 | **Server error state** with plain-language explanation, **Retry** primary, **reference id** for support. |
| M08 | `135_EmptyState_Kit_{M1}` | - | P1 | **Component board**: no-materials, no-folders, no-cards-due, no-results, no-notifications, illustration + explanation + single CTA each. |
| M09 | `136_Toast_Success_Kit_{M1}` | - | P1 | **Component board**: saved, copied, invited, synced, generated, with undo variants where destructive. |
| M10 | `137_Loading_Skeleton_Kit_{M1}` | - | P1 | **Shimmer skeleton components** for list, card, chart and reader layouts. |
| M11 | `138_Accessibility_LargeText_Example_{M1}` | - | P1 | Same screen at **AX3 text size**, proving Dynamic Type layout integrity. Direct SDG 10 evidence. |
| M12 | `139_RTL_Arabic_Example_{M1}` | - | P1 | Same screen mirrored in **Arabic RTL**, proving true bidirectional layout rather than a translated overlay. |
| M13 | `140_Home_Dashboard_Group_{M1}` | F09 | P1 | **Group-member home variant**: upcoming group sessions, group activity feed, shared-folder shortcuts, group leaderboard position. |
| M14 | `141_Logout_Confirm_{M1}` | F01 | P1 | **Confirmation dialog** with "keep offline copies?" option, preventing accidental data-loss surprises. **Status: Not Implemented.** **No confirmation dialog exists:** the Settings sign-out action calls `signOut()` directly in `Features/Notifications/SettingsView.swift`, so one tap ends the session this row exists to protect. The "keep offline copies?" requirement is **preserved as written and is not withdrawn**. **The current offline-copy capability could not be established by static inspection** — no offline-copy store was identified, but a keyword search is not proof that none exists, so whether the second control is meaningful today is unverified and must be checked against the storage layer before it is designed around. **Pending Owner Decision — M1:** build the dialog now and defer only the copies control, or defer both. **No frame is asserted:** no logout-confirmation node has been verified in the F01 frame set, and an ID must not be invented for it — the Figma reference for this screen is unverified and light-mode coverage for it is unconfirmed. |

### Group N, Admin-Moderated Group Chat · owner **M5, Fatema** · F16

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| N01 | `142_GroupChat_Moderator_Presence_Banner_{M1}` | F16 | P0 | **Persistent moderator banner** across the top of the chat: the admin's avatar with a **shield badge**, "Moderated by <name> · always in this space", and the plain-language reason the moderator cannot be removed. This is the literal *"admin always there"* requirement made visible. **Dark frame verified at `163:2`**; the *reason* itself is carried by the supplementary N01b sheet below, not by the banner. |
| N02 | `143_GroupChat_Message_Moderation_Menu_{M1}` | F16 | P0 | **Long-press action sheet** on any message: **Hide for everyone**, **Delete**, **Pin to board**, **Flag to admin**, each naming its own consequence. Rendered only for the moderator. |
| N03 | `144_GroupChat_Hidden_Message_Placeholder_{M1}` | F16 | P0 | **Tombstone**: the message body is replaced by "Removed by a moderator", with the **reason** and a **who / when** line, so the room never silently loses history. |
| N04 | `145_GroupChat_Moderation_Reason_Sheet_{M1}` | F16 | P1 | **Reason capture** before the action commits: a short reason list (spam / off-topic / unsafe / other) plus optional free text, and the **audit-log disclosure** that the action is recorded. |
| N05 | `146_GroupChat_SlowMode_Muted_Notice_{M1}` | F16 | P1 | **Member-side notice**: "Slow mode is on — you can post again in 30 s", and the muted variant. Explains the restriction rather than failing silently. |
| N06 | `147_GroupChat_Moderation_Audit_Entry_{M1}` | F16 | P1 | **The audit-log row** this action writes: moderator, target message, action, reason, timestamp. Append-only, so it can never be rewritten. |

**Supplementary frame — not one of the 31 canonical screens.** `N01b` `DARK_142b_Moderator_Info_Tasbeeh_202305409` (**`2306:11`**) is Saleh's `142` chat with an added moderator-information bottom sheet: centred `Moderator info`, trailing `Done`, and the sentence *"A platform administrator is always present to keep this group safe and moderated. This moderator cannot be removed from the group."* It carries the plain-language reason N01's row asks for, is drawn by **M3 Tasbeeh** (hence the `{M3}` suffix, not `{M1}`), and is **excluded from the canonical count** in the way 181/182 are. Its information icon and `Done` control are wired as prototype interactions and were user-verified. It is **explanatory UI only** — it does not enforce moderator permanence.

### Group O, Active Recall Space (Anki-style) · owner **M5, Fatema** · F17

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| O01 | `148_RecallSpace_Home_DueToday_{M3}` | F17 | P0 | **One queue across every deck**: due-today total, **state counters** (new / learning / young / mature), **Start** primary, and the next due time when nothing is due. |
| O02 | `149_RecallSpace_Session_Front_{M3}` | F17 | P0 | **Card front** with the **deck name** and a **state chip**, progress (7 / 20), reveal hint, and close-with-progress-saved. |
| O03 | `150_RecallSpace_Session_Back_Rate_{M3}` | F17 | P0 | **Answer face** + explanation, **four rating buttons** (Again / Hard / Good / Easy) each showing the **next interval** the SM-2 engine would write, including the sub-day **learning-step** intervals. |
| O04 | `151_RecallSpace_Daily_Limits_{M3}` | F17 | P1 | **Deck options**: new cards / day, maximum reviews / day, learning steps (1m → 10m), and the graduate interval. Anki's settings, in the app's own vocabulary. |
| O05 | `152_RecallSpace_Stats_{M3}` | F17 | P1 | **Retention and maturity**: the mature / young split, true-retention percentage, review **heatmap** and **streak**. |
| O06 | `153_RecallSpace_Filter_By_Deck_{M3}` | F17 | P1 | **Scope the queue** to one deck or tag without leaving the Recall Space, with the filtered due count shown live. |
| O07 | `154_RecallSpace_EmptyState_{M3}` | F17 | P0 | **Nothing due**: the next due time, the streak preserved, and a link to browse decks. Also demonstrates the offline-first story. |

---

## 4. Frame count by owner (prototype workload proof)

| Group | Theme | Owner | Feature(s) | Frames | P0 | P1 | P2 |
|---|---|---|---|---|---|---|---|
| A | Onboarding & Auth | M1 | F01 | 10 | 9 | 1 | 0 |
| B | Profile & Settings | M1 | F01, F14 | 13 | 4 | 9 | 0 |
| C | Courses & Material Library | M1 | F02 | 11 | 8 | 3 | 0 |
| D | AI Summaries & Notes | M2 | F03 | 7 | 5 | 2 | 0 |
| E | Flashcards & Spaced Repetition | M2 | F04 | 9 | 7 | 2 | 0 |
| F | Quizzes | M2 | F05 | 9 | 8 | 1 | 0 |
| G | Study Plan & Progress | M3 | F06, F07 | 13 | 9 | 4 | 0 |
| H | **AI Study Companion (ADVANCED)** | M2 + M3 | F15 | 8 | 6 | 1 | 1 |
| I | Collaboration | M4 | F08, F09, F10 | 18 | 11 | 7 | 0 |
| J | Tutor Content Studio | M2 | F11 | 10 | 6 | 4 | 0 |
| K | Admin Content Management | M4 | F12 | 9 | 4 | 5 | 0 |
| L | Subscription & Payments | M3 | F13 | 10 | 7 | 3 | 0 |
| M | System, Notifications & States | M1 | F14 | 14 | 5 | 9 | 0 |
| N | Admin-Moderated Group Chat | M5 | F16 | 6 | 3 | 3 | 0 |
| O | Active Recall Space (Anki-style) | M5 | F17 | 7 | 4 | 3 | 0 |
| | | | **Total** | **154** | **96** | **57** | **1** |

Per-owner totals (**154** frames across **5** members, counted by who drew each frame): **M1, Saleh = 54** · **M2, Mohammed = 41** · **M3, Tasbeeh = 32** · **M4, Shahad = 27** · **M5, Fatema = 0** — she owns F16 and F17, and the 13 N/O frames were drawn by M1 and M3.

Breakdown: M2's 41 = D(7) + E(9) + F(9) + J(10) + 6 of the 8 advanced-feature frames; M3's 25 = G(13) + L(10) + 2 of the 8 advanced-feature frames (the advanced feature is shared, so its frames split 6/2 to M2/M3). M5's 13 = N(6) + O(7), all authored by her and all new.

The groups of the **then-empty** fifth seat were distributed as: **J → M2** (fits the AI content-review workstream), **K → M4** (fits the permissions/moderation UI work), **L → M3** (fits the Cloud Functions and architecture work). Those three stay where they are; the seat was filled on 14 Oct 2026 and **M5 owns only the two groups added with her**, N and O.

Frame count is *not* the fairness metric, see the weighting rationale in [doc 02 §3](02-FEATURE-LIST-OWNERSHIP.md). M2's and M4's frames are the most interaction-heavy (realtime, permissions, admin tables). M1's higher count includes Groups B and M, which are low-complexity settings and shared-state/kit frames. M5's 13 frames are the **fewest**, but every one is net-new and hers to author, alongside two new Swift modules and a full three-feature testing rotation.

---

## 5. Navigation architecture (the "clear screen flow" requirement)

**Root:** `RootView` switches on auth state → `OnboardingFlow` or `RoleRouter(role:)`.

**Student tab bar (5 tabs)**, the persistent spine of the prototype:

| Tab | Icon | Root screen | Contains |
|---|---|---|---|
| **Home** | house | `15_Home_Dashboard_Student` | today's plan, streak, quick actions, notifications entry |
| **Library** | books | `31_Library_Materials_List` | courses, materials, search, upload FAB, folders, bookmarks |
| **Coach** | sparkles | `73_Coach_Home` | advanced AI companion (F15), study path |
| **Practise** | brain | `42_Decks_List` | decks, quizzes, due cards, review sessions |
| **Plan** | calendar | `65_StudyPlan_Calendar_Week` | calendar, sessions, progress, achievements |

**Tutor tab bar (4 tabs):** Dashboard · Courses · Review Queue · Profile
**Admin tab bar (4 tabs):** Overview · Users · Moderation · Settings
**Group variant:** adds a **Groups** entry in the Library tab plus `140_Home_Dashboard_Group`.

**Modal flows** (presented, not pushed, important for correct prototype wiring):
`MaterialUploadFlow` · `Material_GenerateActionSheet` · `Flashcard_Review_Session` · `Quiz_Take` flow · `StudyPlan_Wizard` · `Checkout` flow · `Bookmark_Save_Sheet` · `Folder_Invite_Members`.

---

## 6. Prototype wiring checklist (rubric: *"interactive links between screens"*)

Before submission, every one of these must be a real Figma connection, not a static frame:

- ⬜ Every primary button (`Next`, `Continue`, `Generate`, `Save`, `Join`, `Pay`, `Submit`) has a destination
- ⬜ Every back / close / cancel affordance returns to the correct origin screen
- ⬜ Every tab-bar icon switches tabs and preserves tab state
- ⬜ Every list row opens its detail screen
- ⬜ Every modal sheet has both a success path and a dismissal path
- ⬜ At least one **loading → success** transition per AI feature
- ⬜ At least one **error → retry → recovery** loop (use `41_Summary_Error_QuotaExceeded` and `134_Error_Server_Retry`)
- ⬜ The full **onboarding → home** chain works end to end
- ⬜ The full **upload → summary → save to folder → shared folder** chain works end to end
- ⬜ The full **generate quiz → attempt → results → weakness radar → re-plan** chain works end to end
- ⬜ The full **paywall → checkout → success → unlocked** chain works end to end
- ⬜ **Overflow behaviour** set to *Scroll* on every long screen and *Device* on every screen
- ⬜ **Smart Animate** applied to at least 5 high-impact transitions (flashcard flip, tab switch, sheet present)
- ⬜ Prototype **starting frame** set to `01_Splash_Logo_{M1}`
- ⬜ Every frame name matches the `NN_ScreenName_FirstName_StudentID` rule exactly








