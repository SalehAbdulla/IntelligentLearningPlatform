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
| `{M5}` | Fatema Ghareeb | - no frames (the F16/F17 frames are `{M1}` and `{M3}`) |

> **The suffix is the member who drew the frame, not the feature's owner.** Where a feature has more than one contributor the frames are split accordingly: F15 (co-owned M2 + M3) is `LF_73`–`LF_76` Mohammed / `LF_77`–`LF_78` Tasbeeh, and the whole F16/F17 set - the 13 screens `142`–`154`, their 13 dark variants and the 13 wireframes - is `…_Saleh_202300540` for F16 and `…_Tasbeeh_202305409` for F17. Both features remain M5's; she drew none of the frames.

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

Group headings later in this document use the `{M1}` handle for brevity, expand it using the table above before creating the frame in Figma. **Every one of the 153 frames must carry a real name and student ID**, because the brief states: *"all frames/screens must be clearly named by developer, such as Login_Ahmed_2022XXXXX."*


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
| `8 · States & Prototype Wiring` | all | Error / empty / loading / success tokens, connection map |

**Build status, re-verified against the live file on 15 Oct 2026** by enumerating it through the Figma Plugin API (`getNodeByIdAsync` per page) rather than reading a page list off the canvas. **The file holds 7 pages**, not the 9 planned above:

| Figma Page | Node | Frames | Contents |
|---|---|---|---|
| `0 · Cover & Legend` | `0:1` | 1 | Cover with the five-member team table, legend and page index |
| `1 · Design System` | `1:2` | 2 | Design system, plus the glass-and-depth board |
| `2 · Flow Overview` | `1:3` | **23** | Navigation map · flow-diagram header · **17 feature flows (F01–F17)** · **4 system diagrams** (core learning loop, RAG pipeline, system architecture, AI-router decision tree) |
| `3 · Light screens (archived, out of scope)` | `1:4` | **134** | Archived light-mode screens, retained for reference only. Dark is the production theme. |
| `4 · States & Prototype Wiring` | `1:9` | 1 | The cross-cutting state set |
| `5 · Low-Fi Wireframes` | `54:2` | **124** | 124 `LF_` wireframes plus the page header, each with its numbered-callout legend panel |
| `6 · Screens (dark, default)` | `83:2` | **190** | The production screens. Dark mode is the only supported theme. |

The page list earlier in this section is the **original 9-page plan**. It was consolidated to one page per prototype concern because **the Figma plugin API cannot create NAVIGATE links across pages**, so all screens must share a page for the prototype to work at all. Ownership is carried by the frame name and the cover table instead.

**✅ Groups N and O are drawn (15 Oct 2026).** F16 and F17's **13 frames (142–154)** are on page `3 · Screens`, taking it from **106 to 119**, and `FLOW_F16` / `FLOW_F17` are on page `2 · Flow Overview`, taking the feature flows from **15 to 17**. All 13 screen frames are named to the brief's rule - `NN_ScreenName_Saleh_202300540` for F16 and `NN_ScreenName_Tasbeeh_202305409` for F17, i.e. **by the member who drew each frame**, while both features remain M5's - and the two flow diagrams follow the same 1080-wide numbered-step idiom as `FLOW_F01–F15`, each ending in its edge case. Both flow diagrams are exported at 2× into [`deliverables/design-document/mockups/figures/`](../deliverables/design-document/mockups/figures/) as `FLOW_F16_Moderated_Group_Chat_Saleh.png` and `FLOW_F17_Active_Recall_Space_Tasbeeh.png`.

> **Still to do for full consistency:** the low-fidelity gap recorded here on 15 October 2026 was **closed on 24 October 2026** for the screens that existed then - page `5 · Low-Fi Wireframes` gained LF_142–LF_154 for groups N and O and LF_155–LF_157 / LF_172–LF_179 for the reworked F13 subscription states. **Re-counted on 13 November 2026, because the roll-up in this paragraph had drifted:** page 5 holds **123 `LF_` frames**, not the 130 claimed here and not the 106 recorded in the table above; page `6` holds **190 dark screens** in 14 labelled feature blocks and page `3` holds **133 light screens** in 12, measured with `tools/figma-state-audit.js`. The consequence to be honest about: **"every built screen has a low-fidelity counterpart" is no longer true** - 124 wireframes against 191 dark screens means the wireframe pass is 67 screens behind, and the cover now says 124 rather than claiming 130.

Two gaps found and closed during this audit, both of which would have cost marks under *"all main features of the app are designed and linked based on your feature list"*:

- **F09 Group Revision Spaces had no screens at all.** Frames `88`–`94` are now built, matching the inventory in §3 Group I, and wired into a complete live-quiz chain (`88 → 89 → 90 → 92 → 93 → 94`).
- **`57_Quiz_Submit_Confirm` was missing.** The F05 flow in `DESIGN-DOCUMENT.md` §9 step 4 requires a confirmation before submitting with questions unanswered, but no frame existed. It is now built and wired between `54_Quiz_Take_MCQ` and `58_Quiz_Results_Scorecard`.

The P1 remainder (88 frames in this inventory) is retained as the plan but is deliberately out of scope for the build, per the cut-line protocol in [doc 01 §14](01-ROADMAP-PHASES-TODOLIST.md). **A correction, 28 October 2026:** this sentence used to say *"the exact list of unbuilt screen numbers is recorded in `deliverables/prototype/figma-link.txt` §9"* - **it is not there.** §9 holds the sharing-permission and `.fig`-export items and no screen numbers, so that cross-reference pointed at nothing. What the file actually supports is now measured and recorded in [`figma-audit.md` §Phase 5](../deliverables/prototype/figma-audit.md): **123 screens built**, and for M1's four groups (A, B, C, M) **every absent number is P1** - `19`–`23`, `32`, and `130`, `131`, `135`–`137`, `140`. Every one is a settings, state or preview variant rather than a happy path.

---

## 2. Priority tiers and the realistic cut-line

153 frames across 17 features is the full inventory. **At this component's 10% weight, that is far too much to build.** The realistic target is the **coverage floor** below.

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
| A01 | `01_Splash_Logo_{M1}` | F01 | P0 | Branded launch. Centred **logo**, **app name**, **tagline**, indeterminate **loading indicator**. Auto-advances after auth check. |
| A02 | `02_Onboarding_ValueProp_{M1}` | F01 | P0 | Slide 1 of 3. Headline "Upload anything.", **illustration**, **page dots**, **Skip** (text button), **Next** (primary). |
| A03 | `03_Onboarding_HowItWorks_{M1}` | F01 | P0 | Slide 2 of 3. 4-step **pipeline diagram** (upload → generate → plan → practise) with numbered labels. |
| A04 | `04_Onboarding_AIPrivacy_{M1}` | F01 | P0 | Slide 3 of 3. Explains where AI runs (on-device vs cloud), **privacy icon**, **Get Started** primary CTA. Trust-building screen. |
| A05 | `05_SignUp_Email_{M1}` | F01 | P0 | **Email field**, **password field** with inline validation + **strength meter**, **Create account** primary, **ToS/Privacy** links. The consent line is one text node with the two phrases underlined in the accent colour; since 14 Nov 2026 each phrase has a 44 pt target measured from the sentence's own type and opens its sheet as an overlay (`DARK_189` Terms, `DARK_190` Privacy), with `Close` on the scrim and the button. The checkbox beside it is a 44 pt instance of `B2 / Checkbox` that toggles between the checked and unchecked states on tap, so the consent row is interactive end to end. Before that the phrases were styled as links but were inert - a Figma reaction cannot be attached to a character range, so the targets sit over the sentence rather than in it - and the checkbox was a rectangle plus a "✓" glyph with no reaction. **"Continue with Apple" is not built, and deliberately** - and since 13 Nov 2026 the button is no longer drawn (D-6). App Store Guideline 4.8 requires Sign in with Apple only when another third-party login is offered, and this app has none: it is email/password only (`AuthService` has no OAuth path). The capability also needs a paid Apple Developer account this project does not have (docs/09 R22), so on the free team the button would be a dead control - **and that is exactly what it was.** Measured on 13 Nov 2026, it carried no reaction at all, on the one screen every new user sees. It was removed from the frame with `tools/figma-remove-apple.js` (D-6) and the legal line closed up to sit 28 px under the primary CTA, so the screen now has one clear action and nothing else. The behaviour is recorded here, exactly as A09's and A10's deviations are. |
| A06 | `06_SignUp_OTP_Verify_{M1}` | F01 | P0 | **The address the link was sent to** (a mistyped address is the commonest reason a link never arrives), "check your inbox / spam" guidance, **I've verified, continue** primary which re-checks server-side, **resend timer** label, **sign out** for a wrong address. **Built as a verification *link*, not the 6-box OTP the frame shows**, Firebase email/password has no OTP, and a real code would need either phone auth (per-SMS cost) or Cloud Functions (Blaze). The screen's purpose is unchanged: prove the user controls the address. |
**A07 as built — the expiry notice (16 Dec 2026).** A07 gained something the frame does not draw: a
one-line notice at the top when the *previous* session ended without the student asking ("Your session
expired, so we logged you out. Nothing was lost — log in again…"). It is a notice on this screen rather
than a re-authentication sheet, because a sheet's promise — "confirm it's you and you'll be back where
you were" — cannot be kept here: Firebase email/password has no silent re-auth, so the student has to
type a password either way, and the log-in screen *is* that step. A sheet would have been the same
fields behind an extra tap, plus a dismissal the student can use to get stuck.

Telling an expiry from a log-out is not something Firebase offers: both arrive as one `nil` user. The
difference is recorded by `SessionEndTracker` — the app knows when *it* called `signOut()` — and it
deliberately does **not** report an expiry for a launch whose saved token had already lapsed, because
nothing on the device distinguishes that from a first-run install. Five cases in
`SessionEndTrackerTests`, including one that a stale "user log-out" flag cannot turn the next
server-side end into another log-out.

| A07 | `07_Login_{M1}` | F01 | P0 | **Email/password fields**, **Forgot password?** link, **Face ID** biometric button, **Log in** primary, **inline error banner** for wrong credentials. **The "Face ID" button is NOT built, and deliberately.** It needs `LocalAuthentication` plus a considered decision about what is stored in the Keychain, so it is deferred to P1 and recorded here rather than shipped as a dead control, so the frame and the app cannot disagree. |
| A08 | `08_ForgotPassword_Request_{M1}` | F01 | P0 | **Email input**, **Send reset link** primary, **success confirmation** state ("Check your inbox"). |
| A09 | `09_ForgotPassword_Reset_{M1}` | F01 | P1 | **New password** + **confirm password**, live **rule checklist** (8 chars, number, symbol), **Reset** primary. **NOT built in-app, and deliberately.** Firebase's email/password reset completes on the provider's **hosted page** that the emailed link opens, the new password is chosen there and never passes through this app. Bringing it in-app means reading the link's `oobCode` from a **deep link**, which needs an associated domain, and registering one needs a paid Apple Developer account this project does not have (docs/09 R22). The app **can** be signed for a device now (R22 is resolved on that point), so the obstacle is the paid account alone. **The flow's purpose survives, and the product says so**: A08 sends the link and its confirmation now names where the reset happens, so a student is not left hunting for a screen that does not exist. Same class of deviation as A06's OTP, the frame stays in the inventory, the behaviour is documented. |
| A10 | `10_RoleSelect_{M1}` | F01 | P0 | **Three tappable role cards** (Student / Tutor / Admin), each with icon, title and "what you'll get" micro-copy. Sets Firestore `role`. **NOT built, and it cannot be as designed.** `role` is **server-owned**: `firestore.rules` accepts only `role == 'student'` on create, pins it with `keeps('role')` on update, and omits it from `editableProfileFields()`, so a client cannot promote itself to tutor or admin, which is precisely the property the authorisation model rests on. Roles arrive as **custom claims** written by an `onUserCreate` Cloud Function this project cannot deploy (no Blaze, docs/09 R21/D22). **So the flow has no role step: every account is created as a free student**, and a tutor/admin role is granted by the institution out of band. Opened as docs/09 **Q13** and answered there. |

### Group B, Profile & Settings · owner **M1, Saleh** · F01, F14

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| B01 | `11_ProfileSetup_Academic_{M1}` | F01 | P0 | **University field**, **major field**, **year segmented control**, **subject chips**, **add-a-subject field**, **Continue**. **Built so a student can type their own institution and subjects, not only pick from a list.** The catalogue is a starter set, because a global product cannot enumerate every university or course, so its entries are offered as quick-picks and the student may type their own: the typed institution is stored as written, and a typed subject's **name is its stored id** (there is no institutional catalogue to key against). A name matching a known course selects that course rather than creating a near-duplicate. This supersedes the earlier "chips are the picker, no free text" decision, which assumed a single institution's enrolment data; docs/09 Q10 carries the same. **Review pass (24 Dec 2026):** Continue **pinned to the bottom** via `safeAreaInset` and disabled until the four answers exist (`canContinue`, separate from `isSubmitEnabled`); the university is now **rows + "Other"** (Other reveals the typed field; the two are mutually exclusive); course chips appear only after **university + programme** are chosen and show a **checkmark** when selected (`SFChoiceChip(showsCheckmark:)`); a code shows with its name (`IT8108 · name`) while an internal placeholder id does not print and a code with no title stays the code (Q10); Major has a placeholder and no hint; the copy uses **"courses"** throughout; a line says all fields are required; the placeholder is brightened (`textSecondary`); the top bar is solid with padding; `scrollDismissesKeyboard(.interactively)`. Tests: `ProfileSetupAcademicTests` (+4). **Follow-up (24 Dec 2026) — the disabled button explains itself:** a disabled Continue that said nothing was reported as "it doesn't tell me where I didn't write". `missingFields` (in screen order) + `missingSummary` now drive a **"Still needed: Major or programme, Year of study"** line just above the pinned button, and each unfilled field shows its own reason **live** (`liveUniversityError` etc. — the same "Choose your university." text as at submit). The line and the field messages disappear as each answer lands; `canContinue` is `missingFields.isEmpty`. Tests: `ProfileSetupAcademicTests` (+4 more). |
| B02 | `12_ProfileSetup_LearningStyle_{M1}` | F03 | P0 | **Four selectable cards** (Visual / Verbal / Read-Write / Kinesthetic). Each shows a *sample output preview* so the choice is meaningful, not abstract. **Continue**. **Built with the preview as a written line, not a rendered sample of generated output**, a real preview would mean running the AI on this screen, which costs a generation before the student has even started and depends on a model the Simulator cannot run (tier 0). The line says what the style changes, which is what a preview is for. The four styles are the app's existing `LearningStyle` cases rather than a UI list, so the screen cannot offer a style the prompt builder does not understand, and **Continue advances to B03 (study goals)**. **Review pass (24 Dec 2026):** reframed as a **format preference**, not a "learning style" (the evidence that matching a style to a learner helps is weak — Pashler et al. 2008) — title **"How should we explain things?"**, options **"Diagrams and comparisons" · "Conversational" · "Structured notes" · "Worked examples"** instead of Visual/Verbal/Read-write/Kinesthetic. Continue is **pinned** and disabled until a card is chosen, with a "Pick a format to continue" line; the selected card shows a **filled checkmark** + `primary` border (`SFRadioCard(usesCheckmark:)`); the wizard **Back moved into the navigation toolbar** (`NavigationStack` + `.toolbar`, leaving one slim progress bar); at large AX the cards scroll under the pinned Continue. **And the answer is now used:** it was written to `users/{uid}.learningStyle` and `LearningStyle.promptDirective` but **no generator read it** (they took the `.visual` default) — `AppContainer.learningStyle` now feeds it into `SummaryFlowView`, `FlashcardGenerateView`, `QuizGenerateView` and `DeckListView`. Tests: `ProfileSetupLearningStyleTests` (+2), `LearningStyleWiringTests` (3). **The AX3 check caught a blank screen:** with Back's "Back" *label* in the toolbar, at AX3 the toolbar + progress bar + pinned Continue crushed the step's ScrollView to zero height and B02 rendered empty (90 non-background samples vs 2455 at default size). Fixed by making the toolbar Back a **chevron-only** button (the accessible name is still "Back"); at AX3 the screen renders and the cards scroll under the pinned Continue (`assets/ax3-b02-format.png`). |
| B03 | `13_ProfileSetup_StudyGoals_{M1}` | F06 | P0 | **Weekly-hours slider**, **target-grade selector**, **exam-date date pickers**, **Finish setup**. **Built: the hours slider (1–40 h/week, starting at the documented 12) and the target grade (A–D, a marked placeholder scale, docs/09 Q12), written together in one update, then Finish setup, which ends the flow because this is the wizard's last step. The exam-date pickers are NOT built: exam dates are per-course and per-term, so they belong to the study plan F06 owns rather than to a profile document, and putting them on the profile is how a document goes stale (docs/09 Q11)**, recorded here rather than left as an omission. Both answers are stored for F06 to consume. **Corrected 24 Dec 2026:** the claim above ("nothing reads them yet") was not true of weekly hours — the Progress dashboard's weekly-goal ring reads it (`ProgressCalculator` → `goalFraction`) — and is no longer true of target grade: `AppContainer.targetGrade` now feeds `AIGenerationContext.targetGrade`, and `PromptTemplates.ambitionDirective` adds an ambition line to the AI instructions (nil → no line, so students without a target get identical prompts). `TargetGrade.ambition` — documented as the value later features should read — is now actually read. Tests: `PromptAmbitionTests` (4). The note "used when the planner lands" still holds for the study planner itself: it does not consume target grade. |
| B04 | `14_ProfileSetup_Complete_{M1}` | F01 | P1 | Success celebration, **choice summary list**, **Go to dashboard** primary. **Built with the summary read from the answers the wizard itself collected**, the flow carries each step's result (`ProfileSetupAnswers`), so the screen proves the app heard the student rather than re-reading the server or re-deriving the form's defaults. **Course ids are resolved back to names through the same catalogue B01 offers**, and an id the catalogue does not know is shown as the id rather than as a guessed name. **The primary button reads "Go to dashboard" as designed but currently lands on the signed-in home**, because the dashboard (B05) is F07's screen and does not exist yet, the label is kept as designed because that is where the flow goes the moment B05 lands. **The server-backed "has this student a profile?" gate is built**: a signed-in, verified student with no complete profile is routed to this wizard instead of straight to the home screen, and the answer is read from `users/{uid}` (`ProfileService.fetchProfile` → `StoredProfile`), so it survives a reinstall and a second device, the two moments a locally-remembered answer is wrong. Completeness is **derived** from the fields all three steps write (`StoredProfile.isComplete`) rather than from a marker this screen sets, so a student who abandons the wizard partway is asked again rather than let through with a half-built profile, and they are asked again **at the step they left off**, via `ProfileSetupStep.resumePoint(for:)`, with the steps they already answered summarised on this screen (`ProfileSetupAnswers(stored:)`). The wizard remains reachable without an account in DEBUG via `-seedProfileSetup` (`-profileSetupStep N` opens a later step). |
| B05 | `15_Home_Dashboard_Student_{M1}` | F07 | P0 | **Greeting header**, **streak flame + count**, **Today's plan** card, **due-cards badge**, **quick-action tiles** (Upload, Summarise, Quiz, Plan), **bottom tab bar**. |
| B06 | `16_Profile_View_{M1}` | F01 | P1 | **Avatar**, **name/ID**, **stat row** (mastery %, streak, hours), **badge strip**, **shortcut list**. **Built: the avatar (a monogram), the name and account address, the academic document and the study plan, and a shortcut into B07, fetched from nothing, because every value is already in hand** (the session, and the `users/{uid}` document the gate read), so opening the profile costs no round trip. **The stat row and badge strip are now built, from real data** (15 Dec 2026): mastery %, streak and hours-this-week come from `ProgressCalculator` through the same `ProgressDashboardViewModel` G10 prints, so the two screens cannot disagree; badges are derived in `ProfileBadges` from that same snapshot and appear **only once their threshold is met**, so a new account shows none rather than five placeholders. The blank note that used to explain their absence is gone from the screen. **Accessibility and Language rows are still absent**: neither has a destination (the accessibility pass, and the Arabic descope D31), and the shortcut list offers Edit, Notifications, Subscription and Settings. **Courses are resolved through the same catalogue B04 uses** (`AcademicCatalogue.courseNames(for:)`), so an unknown id is shown by its id on both screens. **The "ID" is the account's email**, a student recognises it and it identifies the account; an institutional student number is not collected yet (it arrives with enrolment, F02/C01). This screen is where the design puts the route into B07, so the signed-in home now links here rather than straight to the editor. **D36 (19 Dec 2026): the plan chip and the Subscription row are student-only — a tutor is an approved provider, not a customer, and an admin has no plan; Notifications and Settings stay for every role.** |
| B07 | `17_Profile_Edit_{M1}` | F01 | P1 | Editable name / avatar / academic fields, **Save** and **Cancel** in nav bar, **unsaved-change warning**. **Built: the name and all four academic fields, with Save and Cancel in the bar and a discard confirmation.** The name is written through `AuthService.updateDisplayName`, because `UserSession.displayName` is read from the **Auth record**, not the document, writing only `users/{uid}` would leave every screen showing the old name; the same call updates the document field so a tutor roster does not disagree. **Only what changed is written** (a rename does not rewrite the academic document, and vice versa), which is also why Save is offered only when something has changed. **The academic controls deliberately differ from B01's**: an edit screen must display a value the placeholder catalogue does not know, a real institution, a real course id, so the university menu and course chips append stored-but-unknown values and a save KEEPS them rather than replacing them with the catalogue's contents. **The avatar is deferred and says so on screen**: `avatarUrl` is allowlisted, but Cloud Storage needs Blaze and is bypassed (D24, docs/09 R21), so the screen shows a monogram derived from the name plus a note, instead of a control that cannot work. **The system back button is replaced by Cancel**, because a swipe-back cannot be intercepted and would lose an edit without asking. Reached for now from a link on the signed-in home (B05/B06/B08 do not exist yet), which is recorded rather than left implicit. |
| B08 | `18_Settings_Main_{M1}` | F14 | P1 | Grouped list rows: Account · Notifications · Accessibility · Language · AI & Data · Subscription · **Sign out** (destructive). |
| B09 | `19_Settings_Notifications_{M1}` | F14 | P1 | **Per-type toggles** (study reminders, quiz due, group activity), **quiet-hours time pickers**, **Send a test reminder**, **Save**. **The test-reminder row fires one real local notification on demand**, resolving permission through the `NotificationAuthorizer` first and delivering through the `NotificationScheduler` seam, so notifications can be demonstrated and verified in the viva without waiting for a scheduled session (docs/11 §6). Before it landed the app could ask for permission and keep an inbox but never actually post a notification. |
| B10 | `20_Settings_Accessibility_{M1}` | - | P1 | **Text-size stepper**, **dyslexia-friendly font toggle**, **reduce motion toggle**, **high-contrast toggle**, live preview card. |
| B11 | `21_Settings_Language_{M1}` | - | P1 | **English selector**, **region**, **currency**, **week start**. The language control offers English only; the screen no longer previews a second layout direction. |
| B12 | `22_Settings_AIDataPrivacy_{M1}` | F15 | P1 | **On-device vs cloud toggle**, **data-retention explainer**, **Delete my AI data** destructive button, **confirmation dialog**. |
| B13 | `23_Settings_Subscription_{M1}` | F13 | P1 | **Current plan card**, **renewal date**, **Upgrade** / **Manage** / **Cancel** actions, billing-history link. |

### Group C, Courses & Material Library · owner **M1, Saleh** · F02

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| C01 | `24_Courses_List_{M1}` | F02 | P0 | Enrolled **course cards** with colour tag, material count, next-deadline chip, **+ Add course** button. **Built (15 Dec 2026) as a section of the Library, not a sixth tab** — the design's spine is five tabs and §5 measured them off the file, so Courses sits one tap inside the library beside folders, collections and groups. **The course list is DERIVED, not queried**: a student's read rule on `courses/{courseId}` is per-document (`uid() in resource.data.enrolledUids`), not a list query, so `CourseLibraryViewModel` reads the courses the student said they take (`academicProfile.courseIds`), names them from the catalogue, and adds any course that already has filed materials so nothing looks lost. An id the catalogue does not know is shown **as the id**, never a guessed name. Unfiled materials get their own list rather than disappearing. **+ Add course is "Edit profile"**: enrollment is captured by the wizard, so adding a course is editing the academic answers rather than a second, parallel picker. **Next-deadline chip is still absent** — it needs F06's plan join, not a new source. `CourseLibraryTests` (9 tests). |
| C02 | `25_Course_Detail_{M1}` | F02 | P0 | Course header, **tab bar** (Materials / Decks / Quizzes / Plans / Members), material list, **Upload** FAB. **Built as `StudentCourseDetailView`** (the tutor's own `CourseDetailView` keeps that name): header with the course colour, the id when the catalogue knows a real name, the material count, and the materials filed under it with tags and type. **Rows are statements, not links, until C10's viewer exists** — a row that opens nothing is worse than one that says what it is. **The five tabs and the Upload FAB are not built yet**: tabs need decks and quizzes stored per course, and the FAB needs the import sheet to accept a course id (Phase 2). Recorded rather than faked. |
| C03 | `26_MaterialUpload_SourcePicker_{M1}` | F02 | P0 | **Source grid**: Files · Photos · Camera scan · Paste link · Paste text. **Recent files** strip. **Cancel**. **Built for FOUR sources (16 Dec 2026): pasted text, a PDF from Files, a PHOTO read by Vision OCR on the device, and a PASTED LINK kept as a reference** (`VisionImageTextExtractor`). The photo path compresses after reading, never before, so OCR is not run on a downscaled image. Photos and camera scan need Vision and a camera session this build has not wired; a pasted link is deliberately **not fetched** — the URL becomes the material's `text`, so nothing behind a log-in or a paywall is copied, `http`/`https` only (`mailto:` and `javascript:` parse as URLs and are not study material), and the same link pasted twice is caught by the same hash check as any other import. The other three run end to end today, on the device, with no new capability. Rendered as **two radio cards rather than an icon grid**, with two sources a grid is two tiles wide, and the radio card is the control the design system already has for "pick one, and here is what it means". **The recent-files strip is not built**: it needs a file-picker history that iOS owns. **Importing a duplicate is caught before it is written**: the extracted text's hash is checked against the library, and the student chooses **Replace** or **Keep both** rather than the app silently adding a second copy (docs/02 §6, the F02 "duplicate file" edge case). |
| C04 | `27_MaterialUpload_Compress_Progress_{M1}` | F02 | P1 | Client-side **downscale + compress** progress bar with size before/after label. Cost-saving step, made visible. **Built as `ImageCompressor`, not as its own screen** (15 Dec 2026): a 4032 px photo becomes 2000 px on its longest edge and the success card reports the before/after sizes. A progress screen for a sub-second local step would be a flash. |
| C05 | `28_MaterialUpload_Processing_OCR_{M1}` | F02 | P0 | On-device **OCR / text-extraction** progress with page count ("Extracting page 4 of 22"), **background-safe** notice. **Built as on-device PDF text extraction inside the import sheet** (`PdfKitTextExtractor`), not as its own screen: extraction of a student's PDF is sub-second, so a progress screen would be a flash. Read **page by page** rather than through `PDFDocument.string`, so one unparseable page does not lose the rest of the document. **The page-count progress and the background-safe notice arrive with the scan path**, which is genuinely slow, and that path is **Vision OCR for images, which is NOT built**: PDFKit reads a born-digital PDF, while a photographed page needs Vision. **The Sprint-1 gate's "upload a real PDF" is covered**; "a photo of a page" is not. |
| C06 | `29_MaterialUpload_Success_{M1}` | F02 | P0 | **Success check**, extracted character count, **Generate now** primary (summary/cards/quiz), **View in library**. **Built as a real success STATE of the sheet (15 Dec 2026), not a dismissal**: it reports the title, how many characters were read, the photo's before/after size where there was one, and the course the material was filed into, with `Done` as the only action. The material appears in the library behind it immediately, because the library reloads as soon as the write lands rather than when the sheet closes, the destination the design's "View in library" names. **"Generate now" is now BUILT (17 Dec 2026)**: the success state carries the just-imported material and a primary `Generate now` button that closes the sheet and opens C11's `MaterialActionsSheet` for THAT material — from the library, from Home, and from C02's course detail (each passes a generate closure, so a preview with no generators keeps `Done` alone). The button appears only when a caller supplied the closure. **The extracted character count is kept on the record** (`Material.characterCount`) and has a screen to appear on when C06 becomes one. |
| C07 | `30_MaterialUpload_Error_UnsupportedFormat_{M1}` | F02 | P1 | **Error state**: unsupported format / file too large / no text found in scan. **Retry** + **Choose another file** + *why* explanation. **Built as an inline banner in the import sheet, with two failures deliberately kept apart**: `MaterialError.unreadable` (the file could not be opened) and `.noTextFound` (it opened and had no words in it), different problems, so different copy and a different next move, which is the distinction `AppError.materialUnreadable` already carried. **"Choose another file" is the sheet itself** (the source cards stay put), and **"Retry" is the button that was pressed** rather than a second control beside it. **"File too large" is not built**: that limit exists to protect an upload, and D24 means there is no upload. |
| C08 | `31_Library_Materials_List_{M1}` | F02 | P0 | All materials with **cover thumbnails**, **type icon**, **tag chips**, **offline-available cloud icon**, **sort control**. **Built: the list, the search field, and a designed empty state, read from the ON-DEVICE store.** The import path that fills it is NOT built yet (C03 source picker, C04 compression, C05 OCR), what exists is the library those screens will write into, and `-seedLibrary` (DEBUG) fills it with sample materials so the screen can be shown without importing by hand. **`MaterialStore` is where the feature's real decision lives**: Cloud Storage is bypassed (D24, docs/09 R21), so a material's text stays on the device and the store owns where, `FileMaterialStore` in the app, `InMemoryMaterialStore` in previews and tests, and no screen can tell the difference. **Search matches the title, the tags AND the extracted text**, the words inside the document, which is what "searchable" means in the brief, filtering in memory because the library is local and small. **The "offline-available cloud icon" has no counterpart, deliberately**: under D24 nothing leaves the device, so a cloud badge would promise a sync that does not exist; the empty state says where materials live instead. **The sort control is now BUILT** (15 Dec 2026): Newest (the default, from `Material.createdAt`) and Title A–Z via `localizedStandardCompare`, applied to search results as well as the whole library, with `LibrarySortTests` pinning both orders — a control that changes nothing would have been worse than none. **Cover thumbnails remain deferred**: a thumbnail needs the source image, which arrives with the viewer (C10). **Folders, bookmarks and groups are reached from this screen's overflow menu**, because §5 files them under the Library tab and they used to be rows on Home's index (now DEBUG-only). **F02-g — Recently deleted (25 Dec 2026):** deleting a material is now a **soft delete** — `Material.archivedAt` is set and the row moves to **Recently deleted** (14 days, `MaterialTrash.retentionDays`), restorable until then (`RecentlyDeletedView`: Restore · Delete now); expired items are really deleted on the next load of the library or the trash screen. The Delete action stays red/destructive; the confirmation now says it moves to Recently deleted for 14 days. `Recently deleted (N)` appears in this screen's "…" menu only when non-empty. Tests: `MaterialTrashTests` (10). |
**C08 covers as built (16 Dec 2026).** A library row now leads with a 44 pt cover instead of the type
icon, because a page image is recognisable in a way `doc.richtext` never is. The cover is a **derived**
artifact, not the original file: the app deliberately does not keep the uploaded bytes (a material is
its extracted text, D24), so the JPEG is rendered once **at import**, while those bytes are in hand and
before the file is discarded — first page via PDFKit for a PDF, downscaled photo for an image — at a
240 px long edge with renderer scale pinned to 1 (left at device scale it was 720 px and three times the
file, for a difference a 44 pt row cannot show).

Stored per account (`covers-<uid>/`) and cleared by M14's "remove offline copies" through
`CompositeOfflineClearing`, so a shared device cannot keep showing the previous student's pages. Text,
links and anything imported before covers existed fall back to the type icon, so no row is ever blank.
Six tests in `MaterialCoverTests`, two of which failed first and were real: the store's cache was keyed
by material id alone (so a second account was served the first one's cover from memory), and the
renderer's output was 3× the intended size.

**Delete is now confirmed (F02-f, 23 Dec 2026).** The row's "..." menu used to delete on a single tap —
destructive and irreversible from a menu that also holds harmless actions like Bookmark. It now arms a
`confirmationDialog` that names the material ("Delete “X”?") and offers Delete (destructive) and Cancel;
the view model's `deleteConfirmTitle(_:)` / `deleteConfirmMessage(_:)` carry the copy so it is testable
(`MaterialLibraryTests`, 2 cases). The cloud copy: **nothing is deleted on the media host** — the preset
is unsigned and upload-only, and a signed delete would need the API secret on the device (refused, D29),
so a confirmed delete removes the device copy and that is stated rather than implied.

**The library's browse state survives a relaunch (F02-e, 23 Dec 2026).** The search text, the sort and
the active filter used to reset on every launch. `LibraryBrowseStateStoring` (a `UserDefaults` store in
production, in-memory in tests) now keeps a `LibraryBrowseState`, restored on `load()` and written on
change from the view; one shared store on `AppContainer` so the Library tab, Home's library and the
staff library restore the same view. An unrecognised stored sort falls back to the default rather than
crashing (`LibraryBrowseStateTests`, 4 cases). Accessibility labels for the row remain pinned in
`MaterialLibraryTests`.

| C09 | `32_Library_Search_Filter_{M1}` | F02 | P1 | **Search field** with recent queries, **filter sheet** (course, type, date, tags, has-AI-artefact), **active-filter chips**. **Search is built** (title, tags and extracted text, in memory — a `searchable` field over the local library). **The filter is now BUILT for two facets, TYPE and TAG (17 Dec 2026)**: `MaterialFilter` narrows on top of the query (both AND together), the sheet offers only the sources and tags the library actually holds (`availableSources`, `availableTags`), a toolbar button lights when a filter is active, and the active-filter row uses `SFChoiceChip`/`SFChipFlow` — tapping a chip clears that facet. Course, date and has-AI-artefact remain unbuilt: each needs a join the filter does not have today (the enrolment catalogue, a date range, and the summary/deck/quiz stores), recorded rather than faked. Recent queries are not built: they need a query history iOS owns. |
| C10 | `33_Material_Detail_Viewer_{M1}` | F02 | P0 | **PDF/image viewer** with page scrubber, **highlight tool**, **bookmark**, **Generate** toolbar, **provenance jump target** for AI citations. **Built as `MaterialDetailView`** — it shows the EXTRACTED text split at page markers, not a PDF canvas, because the store keeps the file path to itself (D24) and every other feature reads that text. **The bookmark action is now there** (16 Dec 2026): a hollow/filled button in the toolbar raises F10's `BookmarkSaveSheet` for this material, and a dismiss re-reads the collections so the glyph reflects the save just made. `isBookmarked` is the list-wide lookup `BookmarkCollection.contains(referenceId:kind:)` on the collection list, not a per-collection one, because a save is filed under exactly one collection and the reader does not know which. Still unbuilt: the page scrubber, the highlight tool and citation jumps, each of which needs the file (scrubber) or a citation surface (jump target). **F02-c, the reader now resumes at the last-read page** (23 Dec 2026): `ReadingPositionStoring` (a `UserDefaults` store per material) remembers the `[page N]` the student was scrolled to, and the reader reopens there; a stored page the material no longer has falls back to the top rather than a dead page (`ReadingPositionTests`, 7 cases). It is stored as a PAGE, not a pixel offset, because a page number survives a different screen width or text size. |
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

### Group E, Flashcards & Spaced Repetition · owner **M2, Mohammed** · F04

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
| H03 | `75_Coach_ExplainLevel_Toggle_{M2}` | F15 | P0 | **Segmented control**: Explain like I'm 12 · Standard · Exam-level. Re-renders the same answer at a different depth. |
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

### Group K, Admin Content Management · owner **M4, Shahad** · F12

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

**All nine of these are drawn, not planned.** Enumerated on the Dark page on 13 November 2026:
`DARK_109`–`DARK_117` all exist at 390 × 844 and are filed in the F12 block, which is why this section is
counted as 9 screens rather than the 5 the feature list assumed. That measurement is what closes P7-2's
"4 Admin screens marked drawn" - the answer is that nine exist and every one has a row above.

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
| M01 | `128_Notifications_Inbox_{M1}` | F14 | P0 | **Notification list** grouped by day, **type icons**, **unread dots**, **swipe to mark read**, **grouped section headers**. **24 Dec 2026 — the inbox opened on "Nothing new" after `-seedDemo`:** the seed container passed no notifications store (so it started empty), and the reminder planner folds nothing once the demo plan's sessions (10:00/14:00/18:00 today) are in the past. Fixed: `-seedDemo` now seeds the same three notifications the Busy demo profile uses (study reminder, quiz due, achievement — 2 unread), so the inbox shows rows and the bell badge reads 2. Tests: `DemoNotificationSeedTests` (2). A signed-in student without demo data can still legitimately see the empty state until a session is upcoming. **Scale decision (24 Dec 2026) — no pagination, deliberate:** nothing in this build produces volume — the only producer is the reminder planner (capped at **10** per plan) and state events folded on load; there is no server push. `FirestoreNotificationStore.all()` reads **one 100-row page** (`.limit(to: 100)`, no cursor, no "load more"); the local stores are unbounded and never trimmed. **The one real defect that cap exposed — the bell badge counted the capped page**, topping out at 100 unread against a truthful inbox. Fixed: `NotificationStore.unreadCount()` — a server **count aggregate** in Firestore (`uid == me && isRead == false`), the default `all().filter` for local stores — and `NotificationBadgeModel.refresh()` now reads it. A "load more" page is not built; adding one is cheap when a server producer exists. Tests: `NotificationBadgeModelTests` (+2). |
| M01b | **Staff composer** (Profile → Send a notification) | F14 | P1 | **F14-g — staff announcements (24 Dec 2026):** a tutor/admin can send a notification to **a user, a group, a role or everyone** from **Profile → Send a notification** (`StaffAnnouncementComposerView`). Audience rule + tutor remit (no admins/everyone for a tutor) live in `StaffAudience.isAllowed` / `matches`. Delivery honours the write rule (a client writes only its own notification doc): announcements are stored once in a shared `staffAnnouncements` feed (`StaffAnnouncementStore`, file-backed), and each recipient's inbox folds in the ones addressed to them on load (id `staff-<id>`, idempotent; kind `.system`, not muteable). **A specific user** is picked from a **search field** (name or email, case-insensitive — `userOptions` / `userQuery`), so a long roster stays usable; quick audiences (roles, + everyone for an admin) sit above, then groups. Tests: `StaffAnnouncementTests` (11, incl. the user search). |
| M02 | `129_Notification_Permission_Request_{M1}` | F14 | P0 | **Primer screen *before* the system prompt** explaining value ("so your plan keeps you on track"), **Enable** / **Not now**. Improves opt-in rate. |
| M03 | `130_Push_StudyReminder_{M1}` | F14 | P1 | **Push notification preview**: "Chemistry, 25 min. Your flashcards are ready." with **deep-link** open target. |
| M04 | `131_Push_QuizDue_{M1}` | F14 | P1 | **Push preview**: weekly quiz ready with one-tap **Start** action button. |

**M03/M04 as built (16 Dec 2026).** Both frames are system-drawn banners, so neither is a screen this
app can render — the work behind them is delivery, not layout:

- **Foreground presentation** — `ForegroundNotificationPresenter` is installed as
  `UNUserNotificationCenter.delegate` at launch (a notification can be the reason the app launched, so
  no screen's `onAppear` is early enough). Without it iOS drops a notification entirely while the app
  is open, which is exactly when a "session in 30 minutes" reminder is most useful. The options are
  `.banner` + `.list` + `.sound` and deliberately **not** `.badge`: the app mirrors its own unread
  count onto the icon, and letting the system present a badge would put that count back under the
  notification's control.
- **Reminder list** — `1xx_Scheduled_Reminders` (Settings → Notifications) is the screen neither frame
  draws but both imply: reminders are set silently 30 minutes before a session, so without a list a
  student who cancelled a session and still got a banner has nowhere to look. It reads the system's own
  pending requests (`StudyReminderScheduler.pendingRequests()`) rather than a mirrored array, filters
  to what is still ahead, and cancels through the same seam the plan store writes through.
**F14-b — the inbox is reachable from every shell (23 Dec 2026).** Before this, only the student
Home's bell opened the inbox. The Profile's "Notifications" shortcut and the Settings row were both
*labelled* `notification.inboxTitle` but opened `NotificationPreferencesView`, and the tutor and admin
shells had no bell at all — so a tutor could change notification settings but could never open the
inbox. Three changes close it:

- **Tapping Notifications opens the inbox itself (revised 25 Dec 2026).** The hub
  (`NotificationsHubView`, removed) put **Inbox · Preferences · Scheduled reminders** behind an extra
  tap — tapping "Notifications" did not show any notifications. Now the bell on every shell, Profile's
  **Notifications** row and Settings' **Notifications** row all push `NotificationsInboxView(container:)`
  directly; the other two become their own rows on **Profile** (**Notification preferences**,
  **Scheduled reminders**). `NotificationsInboxView(container:)` is the one wiring every door uses
  (store, plan store, target resolver, shared badge, folds, staff announcements, recipient).
- **The bell on every shell** — `SFNotificationBell` (44 pt target, `SFToolbarBadge` with the unread
  count, VoiceOver value = the count) is now in the Home greeting row, the Tutor **Studio** header and
  the **Admin** header via `SFDashboardHeader.trailing`, so all three roles reach the inbox.
- **One unread count** — `NotificationBadgeModel` (on `AppContainer`) is the single `unread` value
  Home's bell, the tutor/admin bells and the inbox's mark-read / mark-all-read write through, so the
  badge cannot disagree with the inbox after a row is read. It also mirrors the count to the app icon
  (the `AppBadge` source). Tests: `NotificationBadgeModelTests` (6).

**Not built:** a tap on a banner routes nowhere specific. `NotificationTarget` is stored and the
inbox honours it, but the tab roots navigate through view-local `NavigationLink`s with no shared
path for an outside tap to append to; a `didReceive` posting a target nobody observes would look
implemented and route nothing.
| M05 | `132_Global_Search_{M1}` | - | P0 | **Unified search** across materials, summaries, decks, quizzes, folders, bookmarks; **scope chips**, **recent searches**, **result-type tabs**. |
| M06 | `133_Error_NoInternet_OfflineBanner_{M1}` | F14 | P0 | **Offline banner** + queue indicator ("3 changes will sync"), cached-content badge. Explicitly required by the rubric's *error & feedback states*. |
| M07 | `134_Error_Server_Retry_{M1}` | - | P0 | **Server error state** with plain-language explanation, **Retry** primary, **reference id** for support. |
| M08 | `135_EmptyState_Kit_{M1}` | - | P1 | **Component board**: no-materials, no-folders, no-cards-due, no-results, no-notifications, illustration + explanation + single CTA each. |
| M09 | `136_Toast_Success_Kit_{M1}` | - | P1 | **Component board**: saved, copied, invited, synced, generated, with undo variants where destructive. |
| M10 | `137_Loading_Skeleton_Kit_{M1}` | - | P1 | **Shimmer skeleton components** for list, card, chart and reader layouts. |
| M11 | `138_Accessibility_LargeText_Example_{M1}` | - | P1 | Same screen at **AX3 text size**, proving Dynamic Type layout integrity. Direct SDG 10 evidence. |
| M13 | `140_Home_Dashboard_Group_{M1}` | F09 | P1 | **Group-member home variant**: upcoming group sessions, group activity feed, shared-folder shortcuts, group leaderboard position. |
| M14 | `141_Logout_Confirm_{M1}` | F01 | P1 | **Confirmation dialog** with "keep offline copies?" option, preventing accidental data-loss surprises. The checkbox is an instance of `B2 / Checkbox` (`State=Checked`) since 14 Nov 2026 - before that it was a hand-drawn blue rectangle with no check layer, so it read as a solid blue square. |

**M14 as built (16 Dec 2026).** A confirmation dialog, not the frame's checkbox form: the choice is
presented as two named actions (*Log out* / *Log out and remove offline copies*) rather than a
checkbox beside a single confirm button, because a checkbox defaults to a state the student did not
choose and this is the one screen where a mis-tap loses their library. `SignOutCoordinator` owns the
sequence, and the order is the correctness argument — the clear runs **before** the session ends,
because the store scopes by the signed-in account and clearing afterwards would address the anonymous
shelf and leave the library in place while telling the student it was gone (four tests in
`SignOutCoordinatorTests`).

The destructive action appears only when the container exposes an `OfflineCopyClearing`
(`FileMaterialStore` does; a Firestore or preview container does not), so the app never offers to
remove copies it does not hold. **Not built:** the checkbox the frame draws — see `docs/06` for the
component; if a checkbox form is required for the submission, this dialogue is the wrong shape for it
and the reasoning above is the note to argue with.

### Group N, Admin-Moderated Group Chat · owner **M5, Fatema** · F16

| ID | Frame | F | Tier | Purpose & key labelled elements |
|---|---|---|---|---|
| N01 | `142_GroupChat_Moderator_Presence_Banner_{M1}` | F16 | P0 | **Persistent moderator banner** across the top of the chat: the admin's avatar with a **shield badge**, "Moderated by <name> · always in this space", and the plain-language reason the moderator cannot be removed. This is the literal *"admin always there"* requirement made visible. |
| N02 | `143_GroupChat_Message_Moderation_Menu_{M1}` | F16 | P0 | **Long-press action sheet** on any message: **Hide for everyone**, **Delete**, **Pin to board**, **Flag to admin**, each naming its own consequence. Rendered only for the moderator. |
| N03 | `144_GroupChat_Hidden_Message_Placeholder_{M1}` | F16 | P0 | **Tombstone**: the message body is replaced by "Removed by a moderator", with the **reason** and a **who / when** line, so the room never silently loses history. Since 14 Nov 2026 every message bubble is an instance of `Message Bubble / Inbound` or `Message Bubble / Outbound`, so the time row and the read receipts are part of the component rather than loose text. |
| N04 | `145_GroupChat_Moderation_Reason_Sheet_{M1}` | F16 | P1 | **Reason capture** before the action commits: a short reason list (spam / off-topic / unsafe / other) plus optional free text, and the **audit-log disclosure** that the action is recorded. |
| N05 | `146_GroupChat_SlowMode_Muted_Notice_{M1}` | F16 | P1 | **Member-side notice**: "Slow mode is on - you can post again in 30 s", and the muted variant. Explains the restriction rather than failing silently. Its bubbles are instances of the same two masters as `144`, so timestamps and read receipts match; the "Muted by Haetham · until 15:30" line sits inside the muted notice (it used to be the invisible label of a stray blue bar that was deleted on 14 Nov 2026). |
| N06 | `147_GroupChat_Moderation_Audit_Entry_{M1}` | F16 | P1 | **The audit-log row** this action writes: moderator, target message, action, reason, timestamp. Append-only, so it can never be rewritten. |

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
| M | System, Notifications & States | M1 | F14 | 13 | 5 | 8 | 0 |
| N | Admin-Moderated Group Chat | M5 | F16 | 6 | 3 | 3 | 0 |
| O | Active Recall Space (Anki-style) | M5 | F17 | 7 | 4 | 3 | 0 |
| | | | **Total** | **153** | **96** | **56** | **1** |

Per-owner totals (**153** frames across **5** members, counted by who drew each frame): **M1, Saleh = 53** · **M2, Mohammed = 41** · **M3, Tasbeeh = 32** · **M4, Shahad = 27** · **M5, Fatema = 0** - she owns F16 and F17, and the 13 N/O frames were drawn by M1 and M3.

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
| **Study** | sparkles | `73_Coach_Home` | advanced AI companion (F15), study path |
| **Progress** | chart | `69_Progress_Dashboard` | calendar, sessions, progress, achievements, weakness radar |
| **Profile** | person | `16_Profile_View` | account, settings, availability, sign out |

**Measured off the file on 13 Nov 2026, because this table used to disagree with it.** The five labels
above are the text on the bar, and their destinations were read from each tab's reaction:
`Study → 73_Coach_Home`, `Progress → 69_Progress_Dashboard`, `Profile → 16_Profile_View`,
`Library → 31_Library_Materials_List`. The earlier version of this table said **Coach · Practise · Plan**,
which is not what any screen shows - `42_Decks_List` and `65_StudyPlan_Calendar_Week` are reached from
the Study and Progress tabs respectively, not from tabs of their own.

The bar is on **seven screens**: `15`, `16`, `24`, `31`, `42`, `69`, `70`. Each carries five 78 × 70 zones;
the zone for the tab you are already on is inert by design (Figma rejects a NAVIGATE to the current frame).

**Changed in the UI pass (17–18 Dec 2026): four regular tabs plus a raised Study button.** The bar
now draws **Home · Library · [gap] · Progress · Profile** with a 64 pt accent-gradient circle
("sparkles") floating 12 pt above a gap in the capsule centre. Study is still a tab — same
`TabView`, same `selection` binding, same root — it is just drawn as the one control the screen
invites a thumb into; a full-screen cover was rejected because it needs a second selection state
and a close affordance, which is logic rather than a UI change. A long-press on the circle offers
*Ask a question · Quiz me · Upload material*, each routed by the shell to the tab that owns the
action (Study, Study, Library). `SFTab.allCases` is unchanged (five values, same order), so
`SFTabBarTests` and `NotificationTarget.owningTab` still hold; `SFTab.regularTabs` is the four
the bar draws. A gradient fade behind the bar dissolves scrolling content before it reaches the
labels, and the measured bar height (now including its own bottom padding) still drives the
bottom inset.

**There is no tutor tab bar and no admin tab bar in the file.** `DARK_99` (tutor home) and `DARK_109` (admin
home) contain **0 tab icons and no bottom labels**; both navigate through cards. The four-tab bars this
document used to describe - Dashboard · Courses · Review Queue · Profile, and Overview · Users ·
Moderation · Settings - are an intention from the original plan and are **not built**, which matters
because a draft chapter describes them. Either the two bars get drawn (8 screens need a home each) or the
document says tutor and admin navigation is card-based; the second is one sentence and true.

**Reversed for the tutor (19 Dec 2026, D35).** The tutor now has the same floating bar as the student — four regular tabs **Studio · Courses · Review · Profile** and a raised **Create** button that presents `CourseEditorView` (create) as a sheet. The bar is the student's `SFTabBar` generalised over `SFTabItem` (same pill, notch, lift, press, haptic; the student bar is pixel-identical). The **admin stays card-based with no tab bar** and the student spine is untouched. The reason: the tutor has courses, roster and review jobs that outgrew one dashboard (the course list sat under a hero, a carousel and a study-tools card, and the review queue was reachable only through a course). The **Review** tab carries a pending-count badge (hidden at 0, `99+` above 99); notification targets route to the owning tutor tab (`NotificationTarget.tutorTab`: flashcards/quiz → Review, plan/group → Courses, progress → Studio); `RoleShell.tutorCards` is now `.tutorTabs`. **Intentionally NOT tabbed** — the screens are not built: per-student progress (J08), gradebook (J10), announcements (J09) and assignments. **D36:** with the tutor treated as a provider, the tutor and admin Profiles show no plan chip and no Subscription row (students keep both).

**Group variant:** adds a **Groups** entry in the Library tab plus `140_Home_Dashboard_Group`.

**Pending tutor approval (15 Dec 2026).** A student who asks to teach at sign-up gets a conditional
row on B06, which now opens `TutorApprovalPendingView`: who decides, that the account works as a
student meanwhile, and that nothing done while waiting is lost. The flag is keyed on the GRANTED role
rather than on the request, so it disappears by itself the moment an administrator sets the claim — a
permanent "pending" badge on an approved account would be worse than none. `TutorPendingTests` pins
all four cases. There is deliberately **no "check again" button**: the role is a token claim the app
cannot grant or refresh from that screen, and a button that re-read a cached claim would appear to
work and then still say "pending".

**Implemented in the app (15 Dec 2026).** `RoleShellView` now routes by role rather than mounting the
student spine for everybody: a student gets the five tabs, a tutor and an admin get their own card-based
dashboard (`TutorShellView` / `AdminShellView`) as the root of one `NavigationStack`, with the account
screen in the toolbar and a **"Your study tools"** card carrying **Library · Study · Progress** — the three
roots that belong to the person rather than to the role, so removing the bar does not take a tutor's own
library with it. `RoleShellTests` pins the mapping, including an assertion that the spine has exactly one
user, and `docs/03 §C`'s statement that folders, bookmarks and groups live in the Library tab is now true
in code: they moved from Home's index (now DEBUG-only) into the library's overflow menu.

**The eleven frames added after marker feedback (13 Nov 2026).** Listed here so the page counts above are
auditable and so nobody has to guess what `180`–`188` are. Ten are 390 × 844; `188` is the declaration board.

| NN | Frame | What it settles |
|---|---|---|
| 100 | `DARK_100_Tutor_Course_List_Mohammed_202401702` | the tutor's course list, which F11 was missing |
| 108 | `DARK_108_Tutor_Gradebook_Export_Mohammed_202401702` | the rubric's "gradebook can be exported" claim, with column config and a date range |
| 180 | `DARK_180_Group_Create_Shahad_202305767` | the "New group" button that had no screen behind it |
| 181 | `DARK_181_GroupChat_ReportMessage_Fatema_202304804` | member-side reporting, four reasons, dismissible scrim |
| 182 | `DARK_182_GroupChat_MessageActions_Fatema_202304804` | edit / delete / report a message, moderator mute, slow mode |
| 183 | `DARK_183_Recall_SessionSummary_Fatema_202304804` | the end-of-session screen F17 lacked |
| 184 | `DARK_184_AI_Disclaimer_Sheet_Saleh_202300540` | "AI can make mistakes", reached from the recall summary |
| 185 | `DARK_185_ReportWrongContent_Sheet_Fatema_202304804` | the student-side entry the moderation queue never had |
| 186 | `DARK_186_Delete_Confirm_Saleh_202300540` | the rubric's "nothing can be deleted" |
| 187 | `DARK_187_Rename_Sheet_Saleh_202300540` | the rubric's "nothing can be renamed" |
| 188 | `DARK_188_DesignOnly_Legend_Tasbeeh_202305409` | **1 180 × 1 620 declaration board** - 11 feature rows, built/partial per row, the design-only items, the Figma↔code paragraph and the page index. This is the frame that makes "not built, and declared" legible; if a reader looks at one frame besides the screens, it should be this one |

Note that `188` is correctly not a phone screen, which is why the geometry audit reports it as one of the two
frames that are not 390 × 844 (`172_Checkout_ExamBoost` at 390 × 980 is the other, and that one is a fault).

**The two frames added on 14 Nov 2026.** They are the destinations behind the consent links on `DARK_05`, which
did not exist before, so the two underlined phrases had nowhere to go.

| NN | Frame | What it settles |
|---|---|---|
| 189 | `DARK_189_Terms_Sheet_Saleh_202300540` | the Terms of Service sheet behind the "Terms" link on Create your account |
| 190 | `DARK_190_Privacy_Sheet_Saleh_202300540` | the Privacy Policy sheet behind the "Privacy Policy" link on the same line |

`189` and `190` are **summaries for the prototype**, not reviewed legal text - `docs/20` §6 still flags the consent
line as awaiting legal review, and the sheets say so on their first line. `tools/figma-signup-legal-links.js`
creates them from the `DARK_184` sheet pattern and opens them as overlays, so `Close` returns to the form without
adding a history entry for the back arrow to pop into.

**Modal flows** (presented, not pushed, important for correct prototype wiring):
`MaterialUploadFlow` · `Material_GenerateActionSheet` · `Flashcard_Review_Session` · `Quiz_Take` flow · `StudyPlan_Wizard` · `Checkout` flow · `Bookmark_Save_Sheet` · `Folder_Invite_Members` · **Terms and Privacy sheets** (`DARK_189`/`DARK_190`, overlays on `DARK_05`).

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








