# F01 · Authentication & Role-Based Onboarding — SwiftUI developer handover

> **Developer:** M1 Saleh Abdulla (`202300540`) · **Primary tester:** **M3 Tasbeeh** (doc 02 §7 — the developer is never the tester)
> **Handover status: Handover Prepared — Visual Verification Pending.** The written specification is complete; **runtime and visual evidence is not**. Nothing in this file is a `Verified Pass`.
> **Standard:** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) · **Screen truth:** [doc 03](../03-SCREEN-INVENTORY.md) §A, §B, §M · **Index:** [README](README.md)
> **Measured at commit `c362ce5`.** Figma file: `uzTHnydXGeZSmImS5k2cLv`.
> **Design references:** [`docs/design/f01/`](../design/f01/) — 15 PNG exports, verified frame by frame.

## 1. Feature card

| | |
|---|---|
| Feature | **F01** Authentication & Role-Based Onboarding |
| Allocated screens | **15** — A01–A10, B01–B04, M14 (doc 02 §3) |
| Purpose | Get a verified user from launch to the signed-in home, then through the profile wizard |
| Code folders | `Features/Auth` (12 files) · `Features/Onboarding` (4) · `Features/ProfileSetup` (12) · `Features/Notifications/SettingsView.swift` (hosts M14) · `Features/Home/SignedInHomeView.swift` (post-auth landing) |
| Shared services | `Core/Auth` (7 files) · `Core/Profile` · `Core/State` · `Core/Localisation` |
| Tests | 20 files (§8) |
| Status summary | **Handover Prepared — Visual Verification Pending** · 12 screens implemented in source · **M14 confirmation presentation missing; sign-out functionality exists** · 5 open decisions (§13) · **30 design references (15 dark + 15 light)** — M14 located and exported · no runtime evidence |

## 2. Structure now → target

| Layer | Now | Target |
|---|---|---|
| Views | flat: `Features/Auth/{Splash,Login,SignUp,ForgotPassword,EmailVerification,AuthFlow}View.swift`; `Features/Onboarding/OnboardingView.swift`; `Features/ProfileSetup/ProfileSetup*View.swift` (5) | `Features/Auth/Views/`, `Features/Onboarding/Views/`, `Features/ProfileSetup/Views/` |
| ViewModels | flat: `Login/SignUp/ForgotPassword/EmailVerification/Onboarding/ProfileSetup{Academic,LearningStyle,StudyGoals,Complete}ViewModel` | `…/ViewModels/` |
| Services | `Core/Auth/{AuthService,FirebaseAuthService,MockAuthService,AuthStateStream}.swift`; `Features/Onboarding/OnboardingStore.swift` | `Core/Auth/*` **stays** (shared app-wide); `OnboardingStore` → `Features/Onboarding/Services/` |
| Models | `Core/Auth/{UserSession,CustomClaims,PasswordStrength}.swift`; `Features/Onboarding/OnboardingPage.swift`; `Features/ProfileSetup/{ProfileSetupAnswers,ProfileSetupStep,ProfileSetupFlowModel}.swift` | `Core/Auth/*` **stays** (`PasswordStrength` per approved decision); the rest → their `Models/` |
| `Features/Auth/Services/` | — | **not created**: every service this feature uses is shared |

**No file has been moved.** Relocation needs its own approval and a macOS build (doc 19 §13).

## 3. Views

| File | Responsibility |
|---|---|
| `Features/Auth/SplashView.swift` | A01: brand tile, wordmark, tagline, loading indicator; **no dots** |
| `Features/Auth/AuthFlowView.swift` | Navigation container for A01–A10 and the hand-off to the wizard |
| `Features/Auth/LoginView.swift` | A07: email/password, forgot link, inline error banner |
| `Features/Auth/SignUpView.swift` | A05: name/email/password, strength meter, legal sentence |
| `Features/Auth/ForgotPasswordView.swift` | A08: request + sent confirmation |
| `Features/Auth/EmailVerificationView.swift` | A06: link-sent status, re-check, resend countdown, switch account |
| `Features/Auth/DemoAccounts.swift` | Demo-account shortcuts used by the switcher |
| `Features/Auth/DeveloperAccountSwitcher.swift` | Injected fakes/roles for demos — **not** a student-facing screen |
| `Features/Onboarding/OnboardingView.swift` | A02–A04: three-page pager, `SFPageDots` footer, Skip, primary button, `SFPipelineDiagram` on A03, three claims on A04 |
| `Features/ProfileSetup/ProfileSetupFlowView.swift` | Wizard container and step navigation |
| `Features/ProfileSetup/ProfileSetupAcademicView.swift` | B01 |
| `Features/ProfileSetup/ProfileSetupLearningStyleView.swift` | B02 |
| `Features/ProfileSetup/ProfileSetupStudyGoalsView.swift` | B03 |
| `Features/ProfileSetup/ProfileSetupCompleteView.swift` | B04 |
| `Features/Notifications/SettingsView.swift` | M14 host — the sign-out action lives here |
| `Features/Home/SignedInHomeView.swift` | Landing after authentication (also B04's current destination) |

## 4. ViewModels

| File | Responsibility / published state |
|---|---|
| `LoginViewModel` | email + password, validation, `isSubmitting`, `error: AppError?` |
| `SignUpViewModel` | name/email/password, `PasswordStrength` evaluation, submit, error |
| `ForgotPasswordViewModel` | email, send, `didSend` confirmation, error |
| `EmailVerificationViewModel` | resend countdown, `checkNow()` re-query, `signOut()` for a wrong address |
| `OnboardingViewModel` | `index`, `pageCount`, `isOnLastPage`, `primaryTitle`, `advance()`, `skip()`, `select(_:)`, `isFinished` |
| `ProfileSetupAcademicViewModel` | institution, major, year, subjects, free-text entry |
| `ProfileSetupLearningStyleViewModel` | one `LearningStyle` choice |
| `ProfileSetupStudyGoalsViewModel` | weekly hours (1–40), target grade |
| `ProfileSetupCompleteViewModel` | summary built from `ProfileSetupAnswers` |

## 5. Services

| Type | Where | Responsibility |
|---|---|---|
| `AuthService` (protocol) | `Core/Auth/AuthService.swift` | sign up/in/out, session, verification state, reset email |
| `FirebaseAuthService` | `Core/Auth/FirebaseAuthService.swift` | production implementation |
| `MockAuthService` | `Core/Auth/MockAuthService.swift` | deterministic tests, previews, offline dev |
| `AuthStateStream` | `Core/Auth/AuthStateStream.swift` | session state the splash waits on |
| `OnboardingStore` (protocol) | `Features/Onboarding/OnboardingStore.swift` | whether the pager is complete |
| `ProfileService` | `Core/Profile/` | profile read/write and the "profile complete" gate |

## 6. Models

| Type | Where | Purpose |
|---|---|---|
| `UserSession` | `Core/Auth/` | uid, email, verification state, claims |
| `CustomClaims` | `Core/Auth/` | role claims — **read-only on the client** |
| `PasswordStrength` | `Core/Auth/` | length/class rules and strength band (stays here) |
| `OnboardingPage` | `Features/Onboarding/` | three pages: titles, bodies, `symbolName` |
| `ProfileSetupAnswers` | `Features/ProfileSetup/` | the wizard's collected answers |
| `ProfileSetupStep` | `Features/ProfileSetup/` | step enum and order |
| `ProfileSetupFlowModel` | `Features/ProfileSetup/` | step state machine |

## 7. Dependencies actually used

| Source | Types |
|---|---|
| `Core/Auth` | `AuthService`, `FirebaseAuthService`, `MockAuthService`, `AuthStateStream`, `UserSession`, `CustomClaims`, `PasswordStrength` |
| `Core/Profile` | `ProfileService`, stored-profile types |
| `Core/State` | `AppError`, `LoadState` |
| `Core/Localisation` | `L10n` (all copy) |
| `App/` | `AppContainer`, `RootView` (injection and routing) |
| `DesignSystem` | `ColorTokens`, `TypeScale`, `Spacing`, `Radius`, `Layout`; components `SFPageDots`, `SFPipelineDiagram`, `SFPrimaryButton`, `SFTextField`, `SFPasswordField`, `SFPasswordStrengthMeter`, `SFErrorBanner`, `SFErrorView`, `SFLoadingView`, `SFMonogram`, `SFChoiceChip`, `SFRadioCard`, `SFSegmentedField`, `SFSlider`, `SFChipFlow`, `SFDetailRow`, `SFEmptyStateView` |

**No new shared component is required by any F01 screen.** Every element the frames show has a component already.

## 8. Resources

| Resource | Use |
|---|---|
| `Resources/en.lproj/Localizable.strings` · `ar.lproj/…` | all F01 copy; 960 keys per language, `tools/check-strings.py` enforces parity |
| Key groups | `auth.*` (titles, fields, errors, `auth.signUp.termsUnavailable`), `onboarding.*` (`privacy.title/body/onDevice/cloud/training`, `pageIndicator`, `stepIndicator`), `profileSetup.*`, `error.*` (24 localised `AppError` keys) |
| `Resources/Assets.xcassets` | app icon, accent colour, brand mark |
| `StudyForge.storekit` | not used by F01 (F13 owns purchases) |

## 9. Tests (20 files, `ios/StudyForge/StudyForgeTests/`)

| File | Covers |
|---|---|
| `AuthServiceTests.swift` | sign up/in/out, verification, reset |
| `AuthViewModelTests.swift` | `LoginViewModel`/`SignUpViewModel` state and errors |
| `AuthInputTests.swift` | field-level validation |
| `AuthErrorMappingTests.swift` | backend errors → `AppError` |
| `AppErrorLocalizationTests.swift` | every `AppError` case localised, stable `id`, recovery action |
| `L10nTests.swift` | catalogue parity and placeholders in both languages |
| `EmailVerificationTests.swift` | A06 re-check, resend countdown |
| `PasswordEvaluatorTests.swift` | `PasswordStrength` rules and bands |
| `CustomClaimsTests.swift` | role claims parsing, no client-side escalation |
| `DeveloperAccountSwitcherTests.swift` | demo switching |
| `OnboardingTests.swift` | pager navigation, Skip/advance rules |
| `OnboardingStoreTests.swift` | completion persistence |
| `ProfileSetupAcademicTests.swift`, `…LearningStyleTests.swift`, `…StudyGoalsTests.swift`, `…CompleteTests.swift` | B01–B04 view models |
| `ProfileSetupAnswersTests.swift`, `ProfileSetupStepTests.swift`, `ProfileSetupFlowModelTests.swift` | wizard models |
| `ProfileGateTests.swift`, `StoredProfileTests.swift`, `ProfileViewModelTests.swift`, `ProfileEditTests.swift` | the profile gate and adjacent B-screens |

**Nothing here proves the UI.** No test covers `SplashView`, `OnboardingView` rendering, the `SFPageDots` visuals or M14, and **no runtime pass has been recorded for any F01 screen**.

## 10. Screen specifications — Group A

Frame links follow `https://www.figma.com/design/uzTHnydXGeZSmImS5k2cLv/?node-id=<id>` (node id with a dash, e.g. `84-13`). **Dark exports for all 15 screens are in `docs/design/f01/`, and every one of the 14 framed screens also has a light export — see §14a for the light files and §15 for the verified 18-frame mapping.** Figma titles page `1:4` *"3 · Light screens (archived, out of scope)"*, yet product direction keeps light in scope: the title is recorded, the scope decision stays open (D5).

### A01 · Splash — `84:13`
- **Frame:** `DARK_01_Splash_Logo_Saleh_202300540` · `84:13` · dark `A01-splash-dark-84-13.png` · light `A01-splash-light-archived-1-64.png`.
- **Layout:** centred column on `surface`; brand tile 112 pt, radius 28; wordmark; tagline *"Turn any material into mastery."*; indeterminate indicator + caption.
- **Tokens:** `surfaceVariant` tile, `outline` border 40 %, `textPrimary` wordmark, `textSecondary` tagline, display/body type.
- **Navigation:** no controls; waits on `AuthStateStream`, then resolves to pager, sign-in or home. Prototype link not re-tested.
- **States:** loading only.
- **RTL / AX:** lockup is one combined element; indicator labelled; identical in Arabic.
- **Existing:** **implemented** — `Features/Auth/SplashView.swift`.
- **Remaining:** none in code. The frame's three dots are not in the app (owner decision, §13 D1); the light frame's 72 pt/r18 shadowed gradient tile is deliberately not copied (`docs/06` §1.1).
- **Paths:** now `Features/Auth/SplashView.swift` → target `Features/Auth/Views/SplashView.swift`.
- **Pass:** launches, shows tile + tagline + indicator, resolves to exactly one destination.
- **Fail:** never resolves, or shows dots that page nothing.
- **Acceptance:** cold start on device, both appearances and languages, no wrong-screen flash.

### A02 · Onboarding — value prop — `84:24`
- **Frame:** `DARK_02_Onboarding_ValueProp_Saleh_202300540` · `84:24` · dark `A02-onboarding-value-prop-dark-84-24.png` · archived light reference mapped - see 14a.
- **Layout:** header with Skip trailing; hero illustration; headline; body; footer = `SFPageDots` + primary button; `Layout.screenMargin`, capped content width.
- **Tokens:** `surface`; `sfTitle` headline, `sfBody` body; `primary` button; dots `primary`/`outline`.
- **Navigation:** Skip → completes onboarding; primary → page 2; swipe → page change only.
- **States:** static; no loading or error.
- **RTL / AX:** hero hidden; heading is one `.isHeader` element; Skip has a hint; header mirrors.
- **Existing:** **implemented** — `OnboardingView` + `OnboardingViewModel` + `SFPageDots`.
- **Remaining:** **verification only** — dot count and active treatment vs the frame, and swipe-never-completes, in both languages.
- **Paths:** now `Features/Onboarding/OnboardingView.swift` → `Features/Onboarding/Views/`; VM → `ViewModels/`.
- **Pass:** three dots, active dot follows the page, Skip completes, button advances.
- **Fail:** swiping onto the last page completes onboarding; dots disagree with the frame.
- **Acceptance:** screenshot and recorded pass/fail in the sprint log.

### A03 · Onboarding — how it works — `84:42`
- **Frame:** `DARK_03_Onboarding_HowItWorks_Saleh_202300540` · `84:42` · dark `A03-onboarding-how-it-works-dark-84-42.png` · archived light reference mapped - see 14a.
- **Layout:** as A02 with the **pipeline diagram** replacing a second paragraph: four numbered steps (upload → generate → plan → practise).
- **Tokens:** as A02; rail `outline`, active node `primary`, numbers in caption type.
- **Navigation:** primary → page 3.
- **States:** static.
- **RTL / AX:** each step is one element, "Step n of 4. <title>. <body>"; rail mirrors in Arabic.
- **Existing:** **implemented** — `SFPipelineDiagram(steps: PipelineStep.all)` inside `OnboardingView`.
- **Remaining:** **fidelity verification only.** The **dark** frame `84:42` arranges the four nodes horizontally (as the component's own header states); the **light** frame `1:87` stacks them vertically as a numbered list at 44 pt nodes — so the component's vertical rail matches the light arrangement, not the dark one. Record which appearance is the reference before calling this done. **Do not build a second diagram.**
- **Paths:** `DesignSystem/Components/SFPipelineDiagram.swift` (**stays**); usage in `OnboardingView.swift` → `Views/`.
- **Pass:** four steps, correct order, legible at 390 pt and in Arabic.
- **Fail:** steps clipped, unreadable in Arabic, or a duplicate diagram added.
- **Acceptance:** a side-by-side note against `84:42` in this file.

### A04 · Onboarding — AI privacy — `84:69`
- **Frame:** `DARK_04_Onboarding_AIPrivacy_Saleh_202300540` · `84:69` · dark `A04-onboarding-ai-privacy-dark-84-69.png` · archived light reference mapped - see 14a.
- **Layout:** shield symbol, headline, body, three claim rows in a `primaryContainer` card, primary CTA.
- **Tokens:** `primaryContainer`/`onPrimaryContainer`; symbols `lock.shield.fill`, `iphone`, `cloud`, `hand.raised.fill`; callout type.
- **Navigation:** CTA "Get started" → completes onboarding.
- **States:** static.
- **RTL / AX:** each claim one combined element; symbols decorative and hidden.
- **Existing:** **implemented**, with claims *"Runs on your device"*, *"Cloud, only when your device cannot"*, *"Never used to train AI models"*.
- **Remaining:** **copy decision only (§13 D2)** — the body says files are "never uploaded to be processed" while claim 2 admits a cloud fallback, and the frame's headline ("Your data stays yours") differs from the app's ("Your material stays yours"). No code change is authorised without that decision.
- **Paths:** `Features/Onboarding/OnboardingView.swift`; strings `onboarding.privacy.*` in both catalogues.
- **Pass:** all three claims render, wrap and mirror; the screen states one privacy policy.
- **Fail:** two visible claims contradict each other.
- **Acceptance:** owner-signed copy plus screenshots in both languages.

### A05 · Sign up — `85:2`
- **Frame:** `DARK_05_SignUp_Email_Saleh_202300540` · `85:2` · dark `A05-signup-email-dark-85-2.png` · archived light reference mapped - see 14a.
- **Layout:** back affordance, title, name field, email field, password field with live rules + strength meter, primary "Create account", legal sentence.
- **Tokens:** `SFTextField`, `SFPasswordField`, `SFPasswordStrengthMeter`, `SFPrimaryButton`; `danger` for errors; callout for legal.
- **Navigation:** success → A06; back per entry point.
- **States:** idle / typing (rules tick) / submitting (busy) / error (`SFErrorBanner`) / success → A06.
- **Validation:** name required; email format; password length, number, **symbol** (`PasswordStrength`).
- **RTL / AX:** legal sentence is one attributed string so Arabic order holds; each rule announced met/not met; 44 pt targets.
- **Existing:** **implemented** — `SignUpView` + `SignUpViewModel`.
- **Remaining:** **inert legal links** (§13 T3) and **Figma Update Required** on two frame details (§12).
- **Paths:** `Features/Auth/SignUpView.swift`, `SignUpViewModel.swift`; `Core/Auth/PasswordStrength.swift` **stays**.
- **Pass:** rules tick as typed; invalid submit shows inline errors; valid submit reaches A06; links open the documents.
- **Fail:** legal text that looks tappable and is not; errors only after submit with no field marking.
- **Acceptance:** both languages and appearances, VoiceOver reads the rules, legal decision recorded.

### A06 · Verify email — `85:27`
- **Frame:** `DARK_06_SignUp_OTP_Verify_Saleh_202300540` · `85:27` · dark `A06-verify-email-dark-85-27.png` · **frame is outdated** (6 OTP boxes) · archived light reference mapped - see 14a.
- **Layout (approved):** the address the link went to, "check your inbox / spam" guidance, primary re-check, resend row with countdown, "use a different address" sign-out.
- **Tokens:** `SFDetailRow` for the address, `SFPrimaryButton`, secondary text button, `SFErrorBanner`.
- **Navigation:** re-check → profile wizard when verified; sign-out → A07.
- **States:** waiting / checking / still-unverified (with resend) / verified → wizard / error.
- **Validation:** resend disabled while the countdown runs; server-side re-query is the source of truth.
- **RTL / AX:** countdown announced politely, not as an alert; address is selectable and read as one element.
- **Existing:** **implemented as an emailed link** (approved deviation — Firebase email/password has no OTP).
- **Remaining:** **Figma Update Required** — redraw `85:27` to the link flow (§13 T5). **No OTP work is authorised.**
- **Paths:** `Features/Auth/EmailVerificationView.swift`, `EmailVerificationViewModel.swift`.
- **Pass:** re-check advances only when the server says verified; resend is rate-limited visibly; a wrong address can sign out.
- **Fail:** the screen claims verified while the token is still unverified, or the countdown can be bypassed.
- **Acceptance:** real inbox round-trip on device, both languages.

### A07 · Log in — `85:44`
- **Frame:** `DARK_07_Login_Saleh_202300540` · `85:44` · dark `A07-login-dark-85-44.png` · archived light reference mapped - see 14a.
- **Layout:** title, email + password, "Forgot password?" row, error banner slot, primary "Log in", sign-up link.
- **Tokens:** `SFTextField`, `SFPasswordField`, `SFErrorBanner`, `SFPrimaryButton`.
- **Navigation:** success → onboarding (first run) or home; forgot → A08; sign-up → A05.
- **States:** idle / submitting / error banner (wrong credentials, rate-limited, offline) / success.
- **Validation:** both fields required; credential errors appear **as a banner**, never as a field error.
- **RTL / AX:** banner is announced once; banner dismissible; 44 pt targets.
- **Existing:** **implemented** — `LoginView` + `LoginViewModel`.
- **Remaining:** none. **Face ID is an approved deferral** (`LocalAuthentication` + Keychain policy, P1) and must not be built as a dead control.
- **Paths:** now `Features/Auth/LoginView.swift` → `Features/Auth/Views/`; VM → `ViewModels/`.
- **Pass:** wrong password shows one banner; correct credentials reach the right destination; editing clears the banner.
- **Fail:** credentials error attached to a field; or double-submit fires two requests.
- **Acceptance:** error banner in both languages (relies on the localised `AppError`), screenshots recorded.

### A08 · Forgot password — request — `85:67`
- **Frame:** `DARK_08_ForgotPassword_Request_Saleh_202300540` · `85:67` · dark `A08-forgot-password-request-dark-85-67.png` · archived light reference mapped - see 14a.
- **Layout:** title, guidance, email field, primary "Send reset link", success confirmation replacing the form.
- **Tokens:** `SFTextField`, `SFPrimaryButton`, `SFEmptyStateView`-style confirmation.
- **Navigation:** success state stays on screen; back → A07.
- **States:** idle / submitting / sent / error.
- **Validation:** email format only; **the confirmation must be identical for known and unknown addresses** (no account enumeration).
- **RTL / AX:** confirmation announced as a status change; link-out guidance mentions where the reset completes.
- **Existing:** **implemented** — `ForgotPasswordView` + `ForgotPasswordViewModel`.
- **Remaining:** none. The confirmation already says the reset completes on the provider's page (A09 is not in-app).
- **Paths:** `Features/Auth/ForgotPasswordView.swift`, `ForgotPasswordViewModel.swift`.
- **Pass:** sends once, shows the same confirmation for any address, cannot be spammed.
- **Fail:** different wording reveals whether an account exists.
- **Acceptance:** verified against a real unknown address and a real account.

### A09 · Forgot password — confirm — `85:85`
- **Frame:** `DARK_09_ForgotPassword_Reset_Saleh_202300540` · `85:85` · dark `A09-forgot-password-confirm-dark-85-85.png` · **not built** · archived light reference mapped - see 14a.
- **Approved deviation:** the reset completes on Firebase's **hosted page** opened by the emailed link; the new password never passes through the app. Bringing it in-app needs `oobCode` deep linking, an associated domain and a paid Apple Developer account (docs/09 R22).
- **Existing / remaining:** absent by decision. **Nothing to build.**
- **Acceptance for this row:** the deviation stays documented and A08's confirmation keeps telling the student where the reset happens.

### A10 · Role select — `85:99`
- **Frame:** `DARK_10_RoleSelect_Saleh_202300540` · `85:99` · dark `A10-role-select-dark-85-99.png` · **not built** · archived light reference mapped - see 14a.
- **Approved deviation (docs/09 Q13):** `role` is server-owned — rules accept only `student` on create, pin it with `keeps('role')`, and roles arrive as **custom claims** — so a client cannot choose a role. Every account is created **free student**; tutor/admin roles are granted out of band.
- **Existing / remaining:** absent by decision. **No role step may be added**, and self-selected privileges are prohibited (doc 19 §16).
- **Acceptance for this row:** no path in the app writes `role`; `CustomClaims` is read-only; demo roles come from the console.

## 11. Screen specifications — Group B and Group M

**B02 belongs to F03, B03 to F06, B04's destination to F07.** Screen development is M1's; **feature ownership and testing stay with those features** (doc 02 §7). Do not reassign.

### B01 · Profile setup — academic — `85:123`
- **Frame:** `DARK_11_ProfileSetup_Academic_Saleh_202300540` · `85:123` · dark `B01-profile-setup-academic-dark-85-123.png` · archived light reference mapped - see 14a.
- **Layout:** step header with progress, institution field, major field, year segmented control, subject chips + add-a-subject row, primary Continue.
- **Tokens:** `SFTextField`, `SFSegmentedField`, `SFChoiceChip`, `SFChipFlow`, `SFPrimaryButton`.
- **Navigation:** Continue → B02; back → flow start.
- **States:** idle / partial / validation error / submitting.
- **Validation:** institution and major required; at least one subject; a typed subject's name **is** its stored id, and a name matching a known course selects that course rather than duplicating it.
- **RTL / AX:** chips wrap and mirror; segmented control reads the selected option.
- **Existing:** **implemented** — `ProfileSetupAcademicView` + view model.
- **Remaining:** none in the screen; the catalogue is a starter set by design (docs/09 Q10).
- **Paths:** now `Features/ProfileSetup/*` → target `Features/ProfileSetup/Views/`, `ViewModels/`.
- **Pass:** free-text institution and subjects save as typed; Continue enforces the minimums.
- **Fail:** a typed institution is rejected because it is not in the catalogue.
- **Acceptance:** round-trip through Firestore and back into B04's summary.

### B02 · Profile setup — learning style — `85:157`
- **Frame:** `12_ProfileSetup_LearningStyle_{M1}` · `85:157` · dark `B02-profile-setup-learning-style-dark-85-157.png` · archived light reference mapped - see 14a.
- **Layout:** four selectable cards (Visual / Verbal / Read-Write / Kinesthetic), each with a written preview line, primary Continue.
- **Tokens:** `SFRadioCard`, `SFPrimaryButton`; selected state uses border + checkmark, never colour alone.
- **Navigation:** Continue → B03.
- **States:** none selected / selected / submitting.
- **Validation:** exactly one style; Continue disabled until chosen.
- **RTL / AX:** each card is one element with its selected state announced.
- **Existing:** **implemented**, with a **written** preview rather than a rendered sample (a real preview would spend a generation and needs a model the Simulator cannot run).
- **Remaining:** none. **Feature dependency: F03** — the stored style must be the value F03's prompt builder reads; confirm with M2 before the demo.
- **Paths:** `Features/ProfileSetup/ProfileSetupLearningStyleView.swift` + view model.
- **Pass:** four cards, one choice, Continue advances, F03 receives the value.
- **Fail:** a style is offered that F03 does not understand.
- **Acceptance:** the chosen style appears in B04 and in F03's request payload.

### B03 · Profile setup — study goals — `85:185`
- **Frame:** `13_ProfileSetup_StudyGoals_{M1}` · `85:185` · dark `B03-profile-setup-study-goals-dark-85-185.png` · archived light reference mapped - see 14a.
- **Layout:** weekly-hours slider, target-grade selector, primary Finish setup.
- **Tokens:** `SFSlider`, `SFSegmentedField`, `SFPrimaryButton`.
- **Navigation:** Finish → B04 (the wizard's last step).
- **States:** default (12 h/week) / editing / submitting.
- **Validation:** hours 1–40; target grade A–D, a marked placeholder scale (docs/09 Q12).
- **RTL / AX:** slider announces value and unit; direction mirrors for Arabic.
- **Existing:** **implemented**. **Approved deferral:** the exam-date pickers (docs/09 Q11) — exam dates are per-course and belong to F06's plan.
- **Remaining:** **feature dependency, not a screen gap: F06** — both answers are stored and nothing reads them yet.
- **Paths:** `Features/ProfileSetup/ProfileSetupStudyGoalsView.swift` + view model.
- **Pass:** values persist and F06 can read them once the planner lands.
- **Fail:** the fields are captured in a shape F06 cannot consume.
- **Acceptance:** stored values agreed with M3 and recorded in F06's handover.

### B04 · Profile setup — complete — `85:214`
- **Frame:** `14_ProfileSetup_Complete_{M1}` · `85:214` · dark `B04-profile-setup-complete-dark-85-214.png` · archived light reference mapped - see 14a.
- **Layout:** success celebration, choice summary list, primary "Go to dashboard".
- **Tokens:** `SFDetailRow` rows, `SFPrimaryButton`, success accents from `ColorTokens`.
- **Navigation:** primary → **currently the signed-in home**, because B05 is F07's screen and does not exist.
- **States:** summary built from `ProfileSetupAnswers`; no loading state.
- **Validation:** none — read-only summary.
- **RTL / AX:** summary is a list; the celebration is decorative and hidden.
- **Existing:** **implemented**; course ids resolve back to names through the same catalogue B01 offers, and unknown ids show as ids rather than guessed names.
- **Remaining:** **F07 dependency** — re-point the button when B05 lands; the label stays "Go to dashboard" because that is where the flow goes.
- **Paths:** `Features/ProfileSetup/ProfileSetupCompleteView.swift` + view model.
- **Pass:** the summary matches what the student entered at every step.
- **Fail:** the summary re-derives defaults instead of echoing answers.
- **Acceptance:** all four steps' answers visible and correct in both languages.

### M14 · Logout confirmation — **frames located and exported**
- **Frame:** `DARK_141_Logout_Confirm_Saleh_202300540` - `85:2527` (dark) - `141_Logout_Confirm_Saleh_202300540` - `1:882` (archived light). References: [dark](../design/f01/M14-logout-confirm-dark-85-2527.png) - [light](../design/f01/M14-logout-confirm-light-archived-1-882.png). Design references are located and exported; sign-out functionality exists; the confirmation presentation is missing; offline retention semantics are not verified; prototype wiring and runtime verification remain untested.
- **Approved requirement (doc 03 §M):** a confirmation dialog with a "keep offline copies?" option, preventing accidental data loss.
- **Existing:** Sign-out functionality exists. `Features/Notifications/SettingsView.swift` calls `signOut()` directly, ending the session without confirmation. The missing capability is the confirmation presentation. Offline-copy retention semantics remain unverified.
- **Remaining:** the dialog in both languages, destructive-styled. The copies control ships with an offline-copy capability; whether one exists today **could not be established by inspection** (a keyword search is not proof).
- **Paths:** now `Features/Notifications/SettingsView.swift` — **F14's folder**; coordinate with F14 work. Ownership does not move.
- **Pass:** Cancel keeps the session and returns to Settings.
- **Fail:** a single tap signs out with no confirmation.
- **Acceptance:** dialog present in both languages, destructive action labelled; the copies decision recorded (§13 D4).

## 12. Design state

| Kind | Item |
|---|---|
| **Approved updates** | A06 verification is an **emailed link**, not OTP (`85:27` must be redrawn) · `85:2` the name is **required** (frame says optional) · `85:2` third password rule is a **symbol**, not an uppercase letter · A05 **"Continue with Apple" is absent** (Guideline 4.8, no paid developer account) · A07 **Face ID deferred** · A09 reset completes on the **hosted page** · A10 is **prototype-only** (docs/09 Q13) · A01 tagline *"Turn any material into mastery."* |
| **Outdated frames** | `85:27` (OTP), `85:2` (two label/rule details). Both are **Figma Update Required**; neither changes code. |
| **Rejected** | Exam Boost · Study-to-Unlock — not to be reintroduced (doc 02). |
| **Unresolved** | A01 splash dot strip · A04 privacy wording · A05 legal documents |

## 13. Outstanding tasks for Saleh

| # | Task | Pass | Fail |
|---|---|---|---|
| T1 | **Verify** A02–A04 dots (`SFPageDots`) against `84:24`: count, active treatment, tap-to-switch, swipe never completes, both languages. **Do not rebuild.** | All five hold, screenshot recorded | Dot count/order differs, or invisible in one language |
| T2 | **Verify** A03 diagram (`SFPipelineDiagram`) against `84:42`, record the vertical-rail adaptation | Side-by-side note added here | Diagram clipped or unreadable in Arabic; or a duplicate built |
| T3 | **A05 legal links** — publish Terms + Privacy, make both tappable, keep the single-sentence RTL construction | Two working links, Arabic wraps correctly | "These documents are not yet available" in a release build |
| T4 | **M14 logout dialog** in `SettingsView.swift`; decide the copies control | Cancel keeps the session; destructive label present | Immediate sign-out on tap |
| T5 | **Redraw `85:27`** to the link flow (Figma only) | Frame matches A06 | Any OTP box remains |
| T6 | **Redraw `85:2`**: drop "(optional)", third rule → "A symbol" (Figma only) | Frame matches `PasswordStrength` | Frame contradicts validation |
| T7 | **A01 splash dots** ruling — remove from frames or explain | Ruling recorded in doc 03 A01 | Silence |
| T8 | **Light-frame mapping** for the remaining F01 screens | Every screen has a verified light frame | An archived page treated as exclusion |

**Decisions**

| ID | Decision | Owner |
|---|---|---|
| D1 | A01 splash dot strip: remove from frames or keep | M1 |
| D2 | A04 privacy wording: one policy, "data" vs "material" | M1 |
| D3 | A05 legal documents: when do they exist | M1 + institution |
| D4 | M14: dialog now, copies control later — or both deferred | M1 |
| D5 | Light-mode sign-off scope for F01 | M1 |

**Evidence gaps (not absence)**

1. **M14 frames located** — page list (7 pages), the 23-frame F01 dark set, and the states page `1:9`. Later located: `DARK_141_Logout_Confirm_Saleh_202300540` `85:2527` (dark) and `141_Logout_Confirm_Saleh_202300540` `1:882` (archived light), exported to `docs/design/f01/`. That evidence supersedes the earlier 'not located' note; the dialog itself is still unimplemented.
2. **Light design references mapped** — 15 archived-light exports are mapped to their screens in sections 14a and 15. Prototype wiring, visual implementation approval and runtime correctness remain unverified.
3. **No runtime evidence anywhere** — no test covers these views and no device pass is recorded. Every "Existing" line is source inspection only; `Status` is never `Verified Pass`.

## 14. Visual export inventory (`docs/design/f01/`, 15 PNG, 4.2 MB, all exported read-only at 2×)

| Screen | File | Frame |
|---|---|---|
| A01 | `A01-splash-dark-84-13.png` | `84:13` |
| A02 | `A02-onboarding-value-prop-dark-84-24.png` | `84:24` |
| A03 | `A03-onboarding-how-it-works-dark-84-42.png` | `84:42` |
| A04 | `A04-onboarding-ai-privacy-dark-84-69.png` | `84:69` |
| A05 | `A05-signup-email-dark-85-2.png` | `85:2` |
| A06 | `A06-verify-email-dark-85-27.png` | `85:27` *(outdated design)* |
| A07 | `A07-login-dark-85-44.png` | `85:44` |
| A08 | `A08-forgot-password-request-dark-85-67.png` | `85:67` |
| A09 | `A09-forgot-password-confirm-dark-85-85.png` | `85:85` |
| A10 | `A10-role-select-dark-85-99.png` | `85:99` |
| B01 | `B01-profile-setup-academic-dark-85-123.png` | `85:123` |
| B02 | `B02-profile-setup-learning-style-dark-85-157.png` | `85:157` |
| B03 | `B03-profile-setup-study-goals-dark-85-185.png` | `85:185` |
| B04 | `B04-profile-setup-complete-dark-85-214.png` | `85:214` |
| M14 | `M14-logout-confirm-dark-85-2527.png` | `85:2527` |

Each export was produced **from the frame ID named beside it**, in the same session, and the byte size of each download matched the size reported by the export call — no substitute or re-drawn screenshot is included. **M14 is exported** (`85:2527` / `1:882`) for the reason in §16. No SVG was added: the four vector assets offered for A01/A08/A09 are the tab-bar/icon glyphs already implemented as SF Symbols in `DesignSystem/Components`, so a duplicate vector would be unused.

### 14a. Light inventory — 15 files, all 780 × 1688, all exported read-only at 2×

**Light design references:** The exported archived-light references are mapped to their screens. Design-reference mapping does not establish prototype wiring, visual implementation approval or runtime correctness. Those checks remain pending.

Each row states what the image **is**, so an outdated or archived reference cannot be mistaken for an approved implementation target.

| Screen | File | Frame | Design status of this reference |
|---|---|---|---|
| A01 | `A01-splash-light-archived-1-64.png` | `1:64` | **Archived page** (Figma titles it *"archived, out of scope"*) — reference only, pending **D5** |
| A02 | `A02-onboarding-value-prop-light-1-72.png` | `1:72` | **Approved** |
| A03 | `A03-onboarding-how-it-works-light-1-87.png` | `1:87` | **Approved** — the vertical step list the app already renders |
| A04 | `A04-onboarding-ai-privacy-light-1-111.png` | `1:111` | **Pending decision (D2)** — its body text is a third variant of the privacy claim |
| A05 | `A05-signup-email-light-1-125.png` | `1:125` | **Approved except the legal links** (D3); note this frame has **no name field** |
| A06 | `A06-verify-email-light-1-147.png` | `1:147` | **Approved and current** — the link flow; the **dark** frame is the outdated one |
| A07 | `A07-login-light-1-161.png` | `1:161` | **Approved**, with a **Face ID** control that is an approved deferral — do not build it as a dead control |
| A08 | `A08-forgot-password-request-light-1-181.png` | `1:181` | **Approved** |
| A09 | `A09-forgot-password-confirm-light-1-196.png` | `1:196` | **Approved deferral reference** — the frame is a sent-confirmation, matching the hosted-page reality |
| A10 | `A10-role-select-light-1-207.png` | `1:207` | **Approved deviation reference** (Q13) — it already reads "Continue as student" |
| B01 | `B01-profile-setup-academic-light-1-228.png` | `1:228` | **Approved** |
| B02 | `B02-profile-setup-learning-style-light-1-259.png` | `1:259` | **Approved** |
| B03 | `B03-profile-setup-study-goals-light-1-284.png` | `1:284` | **Approved in part** — it contains an **Exam dates** control that the approved decision defers (docs/09 Q11); **do not build it** |
| B04 | `B04-profile-setup-complete-light-1-310.png` | `1:310` | **Approved** |
| M14 | `M14-logout-confirm-light-archived-1-882.png` | `1:882` | — |

## 15. Light frames — verified mapping (read from page `1:4`, frame by frame)

All 18 F01 light frames are **390 × 844**, named `<NN>_<Screen>_Saleh_202300540`, and sit in one section under the `GROUP F01` label at the top of the page. Exports are 2× (780 × 1688). Identities below were read from the node metadata, not guessed. **All 14 screen frames are now exported** and listed in §14a; the `First-pass export` column only shows which were captured before the second batch, so "—" means "exported later", never "missing".

| Screen | Light frame name | Light ID | First-pass export | Note vs the dark frame |
|---|---|---|---|---|
| A01 | `01_Splash_Logo_Saleh_202300540` | **`1:64`** | ✅ `A01-splash-light-archived-1-64.png` | tile 72×72 (dark: 112), 3 blurred "blob" ellipses, 3 dots (20×8 active + 8×8) at y=780, **no indicator caption** |
| A02 | `02_Onboarding_ValueProp_Saleh_202300540` | `1:72` | — | adds **Back hit-area + chevron** (44 pt), body "PDFs, slides, or photos of your notes — we do the rest." |
| A03 | `03_Onboarding_HowItWorks_Saleh_202300540` | `1:87` | — | four steps **stacked vertically** (44 pt nodes at y=230/318/406/494) — matches the app's rail |
| A04 | `04_Onboarding_AIPrivacy_Saleh_202300540` | **`1:111`** | ✅ `A04-onboarding-ai-privacy-light-1-111.png` | headline "Your data stays yours"; body "AI runs on your iPhone first. Materials never train models, and everything works offline." — **no claim rows**, so the app's three claims exist only in the app |
| A05 | `05_SignUp_Email_Saleh_202300540` | **`1:125`** | ✅ `A05-signup-email-light-1-125.png` | **no name field at all** (Email, Password, "Strong password" bar, Create account, Continue with Apple, legal sentence) — the "(optional)" name label is a **dark-only** detail |
| A06 | `06_SignUp_OTP_Verify_Saleh_202300540` | **`1:147`** | ✅ `A06-verify-email-light-1-147.png` | **already the link flow**: "We sent a link to you@university.edu. Check your inbox and spam.", "I've verified — continue", "Resend link (0:59)", "Sign out" — **only the dark `85:27` is outdated** |
| A07 | `07_Login_Saleh_202300540` | `1:161` | — | includes the inline error banner text *and* a **Face ID** block (approved deferral) |
| A08 | `08_ForgotPassword_Request_Saleh_202300540` | `1:181` | — | success block "✓ Check your inbox · The link expires in 60 minutes." |
| A09 | `09_ForgotPassword_Confirm_Saleh_202300540` | `1:196` | — | a **sent-confirmation** screen ("Check your inbox", "Back to log in"), not an in-app reset form — closer to the approved hosted-page reality than the dark frame's title suggests |
| A10 | `10_RoleSelect_Saleh_202300540` | **`1:207`** | ✅ `A10-role-select-light-1-207.png` | body already says *"Accounts start as students; tutor/admin roles are granted by the institution."* and the CTA reads **"Continue as student"** — the light frame **agrees with docs/09 Q13**, unlike the dark one |
| B01 | `11_ProfileSetup_Academic_Saleh_202300540` | `1:228` | — | "Step 1 of 3", Bahrain Polytechnic / Information Technology, year 1–4 segmented, four course chips |
| B02 | `12_ProfileSetup_LearningStyle_Saleh_202300540` | `1:259` | — | "Step 2 of 3 · changes how content is formatted", four cards with written previews |
| B03 | `13_ProfileSetup_StudyGoals_Saleh_202300540` | `1:284` | — | slider showing "12 hours / week", grades A–D, **"Exam dates · Add exam date"** — an exam-date control the approved decision defers (docs/09 Q11) |
| B04 | `14_ProfileSetup_Complete_Saleh_202300540` | `1:310` | — | "You're all set" + summary (Study style Visual · Weekly goal 12 hours · Target grade A) + "Go to dashboard" |
| *B05* | `15_Home_Dashboard_Student_Saleh_202300540` | `1:329` | — | F07's screen; 5-tab bar (Home · Library · Study · Progress · Profile) |
| *B06* | `16_Profile_View_Saleh_202300540` | `1:375` | — | F14-adjacent |
| *B07* | `17_Profile_Edit_Saleh_202300540` | `1:426` | — | note in the frame: avatar upload needs Blaze storage, monogram shown instead |
| *B08* | `18_…` (settings, first frame after `1:426`) | `1:449` | — | F14's settings screen; name not read in this pass |

**Two corrections this mapping forces:** (1) A03's vertical rail is the **light** arrangement, so it is not a deviation at all; (2) A06's link flow is **already drawn in light**, so "the frame is outdated" applies to the **dark** frame only. A04's light body states a third, different privacy claim, which strengthens decision **D2** rather than settling it.

## 16. What remains unverified (exact limitations)

1. **M14 frames located and exported.** Dark frame `85:2527` and archived-light frame `1:882` are documented in `docs/design/f01/`. The confirmation presentation remains unimplemented, offline-copy retention semantics remain unverified, and prototype wiring and runtime behaviour remain untested.
2. **No dark/light prototype wiring was re-tested.** Frames show hit-areas (`Hit area · Skip`, `Hit area · Back`, `Hit area · Forgot password?`, `Hit area · Cancel/Save`) but the connections themselves were not exercised.
3. **No runtime evidence.** No test covers these views (see §9); no device pass exists for any F01 screen.
4. **`1:449`'s frame name was not read**, so it is listed by ID only rather than guessed.
5. **Not exported:** the four **adjacent** light frames that are not among F01's 15 allocated screens — `1:329` (B05 dashboard, F07), `1:375` (profile), `1:426` (profile edit), `1:449` (settings, F14). They are identified in §15 and can be exported on request; no F01 screen is missing a reference.










## Cline Implementation Instructions

This section is written **for Saleh's own Cline agent**. Give the agent this file plus [doc 19](../19-FEATURE-MVVM-HANDOVER.md); everything it needs is below, and nothing here asks it to reconstruct requirements from earlier conversations. The agent implements **F01 only** — F01 is M1's feature, and no other member's screens are in scope.

**Non-negotiables before any code:** do not add a role step, do not build OTP, do not build Face ID, do not build an in-app password reset, do not create `Features/F01/`, do not move or rename Swift files, do not resolve a decision marked *Pending Owner Decision*, and do not claim a screen passes without a recorded run.

### The ten steps

1. **Read the authorities, in this order.** [doc 19](../19-FEATURE-MVVM-HANDOVER.md) §1–§5 and §13 (architecture, dependency rule, migration policy) → this file §1–§9 (feature card, structure, views, view models, services, models, dependencies, resources, tests) → [doc 03](../03-SCREEN-INVENTORY.md) §A, §B, §M rows A01–A10, B01–B04, M14 → the 30 exports in [`docs/design/f01/`](../design/f01/) with §14/§14a/§15 as the map from screen to frame. Authority order when they disagree: **doc 02** for ownership, **doc 03** for what a screen must do, **doc 19** for structure, **this file** for implementation detail.

2. **Verify the ground before touching it.** Confirm `git rev-parse --show-toplevel`, `git remote -v`, `git rev-parse --abbrev-ref HEAD` — work on a feature branch only; **implementing directly on `develop` or on `main` is prohibited** — `git log --oneline -5`, `git status --short`, and that `ios/StudyForge/StudyForge/Features/{Auth,Onboarding,ProfileSetup}` exist. Confirm the screens' current state by **reading the files listed in §3–§4** — not by grepping for a filename and concluding something is absent.

3. **Compare every screen against the approved design, in both appearances.** For each of A01–A10, B01–B04 and M14, open the dark export and the light export from §14/§14a, and read the frame's status label (approved · archived · outdated · pending decision). **Dark is reviewed first; light is in scope** and is not excluded by Figma's page title. Record differences as *existing / required update / outdated design / pending decision* — four different columns, never merged.

4. **Name the exact change and the exact files.** For each screen produce: screen ID, frame ID, the files that change (from §3–§6 and the current→target map in §2), what changes inside them, and what does **not** change. If a screen needs no code change, say so explicitly — most F01 screens do not (§ below).

5. **Reuse before you build, and prove what is missing.** F01 has a verified set of components that already cover most of its screens: `SFPageDots`, `SFPipelineDiagram`, `SFPrimaryButton`, `SFTextField`, `SFPasswordField`, `SFPasswordStrengthMeter`, `SFErrorBanner`, `SFErrorView`, `SFLoadingView`, `SFMonogram`, `SFChoiceChip`, `SFRadioCard`, `SFSegmentedField`, `SFSlider`, `SFChipFlow`, `SFDetailRow`, `SFEmptyStateView`. Services exist in `Core/Auth` (`AuthService` + Firebase/Mock), `Core/Profile` and `Features/Onboarding/OnboardingStore`. **Before writing any new component, search `DesignSystem/Components` and `Core/` and record the evidence (file path and line) that an existing one does not cover the case.** The most likely truth is that a component exists and is not wired yet — that misreading already produced two false "missing" findings in this project — but the check is the evidence, not the assumption.

6. **Follow the lecturer's architecture.** New code lands in the layer it belongs to: a screen in `Features/<Feature>/Views`, its state in `…/ViewModels`, a feature-only service in `…/Services`, a feature-only type in `…/Models`; shared domain services stay in `Core/`; tokens and reusable components stay in `DesignSystem/`. One screen per view file, DI through `AppContainer`, no singletons. **Physical relocation of existing files is a separate, separately approved migration** (doc 19 §13: it edits `StudyForge.xcodeproj`, needs macOS, must not be mixed with a behaviour change, and must never move `ColorTokens/TypeScale/Spacing` or `Resources/*.lproj`). If the relocation is not approved, implement inside the current flat layout and note the target path.

7. **Implement approved requirements only.** Everything marked *Pending Owner Decision — M1* and everything labelled *outdated* or *archived* stays out of the diff. Concretely: never add A10's role picker or write `role`; never add OTP boxes to match `85:27`; never add Face ID; never implement an in-app reset; never add the Exam-dates control that `1:284` shows; never change A04's privacy copy before D2 is ruled; never remove A01's frames' dots from the app. When the agent believes a decision is obvious, it reports the decision and waits — it does not resolve it.

8. **Verify like a reviewer, not like a compiler.** For every changed screen: visual fidelity against the export (spacing, type scale, token colours, 44 pt targets), navigation in and out, every documented state (loading · empty · success · validation · error), Dark **and** Light, and Arabic RTL (mirrored layout, wrapped single-sentence legal text, no truncation). Accessibility is **two separate passes, both required**: (a) a **VoiceOver** walkthrough — reading order, one combined element per card, `.isHeader` on headings, decorative images hidden, no colour-only state, every icon-only control labelled; and (b) **Dynamic Type at AX5** — set the largest text size and confirm nothing clips, truncates or overlaps, text reflows, and controls stay reachable. Passing one does not evidence the other. Finally demonstrate the pass/fail scenario listed for that screen in §10–§11, using the screen's own wording.

9. **Run it, and quote it.** Build for the Simulator, run the relevant tests (`AuthServiceTests`, `AuthViewModelTests`, `AuthInputTests`, `AuthErrorMappingTests`, `EmailVerificationTests`, `PasswordEvaluatorTests`, `CustomClaimsTests`, `OnboardingTests`, `OnboardingStoreTests`, `ProfileSetup*Tests`, `ProfileGateTests`, `AppErrorLocalizationTests`, `L10nTests`), and paste the real output. **No test currently covers `SplashView`, `OnboardingView` rendering, the `SFPageDots` visuals or M14** — those need screenshots and a manual walkthrough. Never write "passes" without an artefact; on this project a claim without a run was already found false twice.

10. **Report, then stop.** Deliver: a per-screen table of *existing / changed / deferred*, the exact `git diff` for each changed file, the command output, the screenshots, and a **one-file-per-commit plan** with valid Conventional Commit scopes (`F01`; `docs/12` §4.1). Then **obtain explicit approval** before committing, pushing, or opening a pull request. One file per commit; never batch.

### What may change on each F01 screen

Read this before writing a line. "Verify only" means the implementation exists and the work is a recorded check, **not** a build.

| Screen | Exists in source | The agent may change | Must not do |
|---|---|---|---|
| **A01** Splash | `Features/Auth/SplashView.swift` — tile, wordmark, tagline, indicator | nothing unless a verification defect is found | add page dots to the splash (D1 open); copy the light frame's 72 pt tile, shadow or gradient (`docs/06` §1.1 forbids it) |
| **A02–A04** Onboarding | `OnboardingView` + `OnboardingViewModel`; **`SFPageDots` at line 162**, **`SFPipelineDiagram` at line 117**, three privacy claims | the **A04 copy only after D2 is ruled** | rebuild the dots or the diagram; remove `indexDisplayMode: .never` (it hides *TabView*'s duplicate, not the app's dots) |
| **A03** diagram | `SFPipelineDiagram(steps: PipelineStep.all)` | nothing, until the appearance question is answered | build a second diagram; "fix" the vertical rail (light `1:87` is vertical) |
| **A05** Sign up | `SignUpView` + `SignUpViewModel`; name/email/password, live rules, strength meter, legal sentence | **replace the inert legal sentence with real, tappable Terms/Privacy links once D3 provides the documents**; keep the single-attributed-string construction so Arabic word order holds | add Apple sign-in; rename the password rule to "uppercase" to match the dark frame; split the sentence into HStacks |
| **A06** Verify | `EmailVerificationView` + VM; countdown, re-check, sign-out | nothing but defects | build OTP; trust a client-side "verified" flag |
| **A07** Log in | `LoginView` + VM; banner | nothing but defects | add Face ID |
| **A08** Forgot request | `ForgotPasswordView` + VM; identical confirmation | nothing but defects | reveal whether an address exists; change the copy's hosted-reset guidance |
| **A09** Reset | **absent by decision** | nothing | implement an in-app reset form |
| **A10** Role select | **absent by decision** | nothing | add role cards, or any code that writes `role` |
| **B01–B04** Wizard | `ProfileSetup*View` + VMs, `ProfileSetupFlowModel`, `ProfileSetupAnswers` | defects only; B04's destination changes **only when F07 delivers B05** | add exam-date pickers (Q11); add a rendered learning-style preview; re-point B04 before B05 exists |
| **M14** Logout | **The confirmation dialog is missing; the sign-out functionality itself exists** — `SettingsView.swift` signs the user out immediately, with no dialog | **add the missing confirmation dialog**; the copies control only when D4 says so | remove or break the working sign-out; invent a frame ID for it; ship the "keep offline copies?" control with nothing behind it |

**Cross-feature integration dependencies (intended, not verified today):** B02's stored style is **intended** to be consumed by **F03** (M2) — the integration is a dependency of that feature, not behaviour proven in this repository; B03's answers are **intended** for **F06's** planner (M3), which does not read them yet; B04's destination **depends** on **F07** delivering B05, which does not exist; M14 is hosted in **F14's** `SettingsView`. Treat every one of these as an interface to agree with the owning member, not as a working pipeline — and changing the *shape* of a stored value is a cross-feature change to report to Saleh rather than make.

### Ready-to-copy starter prompt

Paste this to your Cline agent with the repository open. Nothing in it needs editing.

```text
You are implementing F01 (Authentication & Role-Based Onboarding) in the StudyForge iOS app.
Feature owner: M1 Saleh; primary tester: M3. You implement F01 only.

READ FIRST, in this order — do not skip and do not skim:
1. docs/19-FEATURE-MVVM-HANDOVER.md — the mandatory Feature-Based MVVM standard. §1–§5, §11, §13.
2. docs/handover/F01-AUTHENTICATION.md — the specification. Read §1–§9, then the screen block for
   each screen you touch, then §10–§16, then the "Cline Implementation Instructions" section at
   the end, including the "What may change on each F01 screen" table.
3. docs/03-SCREEN-INVENTORY.md — rows A01–A10, B01–B04, M14.
4. docs/design/f01/ — the verified exports. Dark and Light for each screen; the frame IDs are in
   §14/§14a/§15 of the handover.

THEN, BEFORE WRITING CODE:
- Verify the repo: git rev-parse --abbrev-ref HEAD must NOT be develop or main; git status must
  be clean apart from known untracked files; report the branch and HEAD to me.
- Read the current implementation of every screen you intend to change, in full. Do not conclude
  that something is missing because a grep found nothing — search DesignSystem/Components and
  Core/ first, and if you propose a new component, quote the file and line proving none covers the
  case. F01 already ships SFPageDots and SFPipelineDiagram; reuse verified components before
  adding anything.
- Produce a table: screen | exists | required change | deferred-and-why | files to change.
- Wait for my approval of that table. Do not implement before approval.

RULES:
- Feature-Based MVVM: Views/ViewModels/Services/Models per feature; shared services stay in Core;
  tokens and components stay in DesignSystem; DI through AppContainer; no singletons, no
  Features/F01 folder. Do NOT move or rename existing Swift files — relocation is a separate,
  separately approved migration.
- Implement only approved requirements. Do not resolve any "Pending Owner Decision" yourself:
  A01 splash dots (D1), A04 privacy wording (D2), A05 legal documents (D3), M14 offline-copies
  control (D4), light-mode sign-off (D5).
- Never: add a role picker or write `role`; build OTP to match an outdated dark frame; add Face ID;
  add an in-app password reset; add exam-date pickers; copy the light splash's 72 pt tile or
  shadow; remove the existing onboarding dots or diagram.
- Localisation: every string via L10n, both catalogues, no literals. Design tokens only, no
  literal colours/sizes/paddings.

VERIFY BEFORE REPORTING:
- Build for the Simulator; run the F01 test files listed in step 9 of the handover and paste the
  real output.
- Screenshot each changed screen in Dark and Light, in English and Arabic.
- Walk VoiceOver and state what each element reads; then separately set Dynamic Type to AX5 and
  confirm nothing clips, truncates or overlaps. Report both passes, or say which you could not run.
- Demonstrate the pass scenario AND the fail scenario from the screen's block.
- If you cannot run something, say "not run" — never imply a pass.

DELIVER: per-screen existing/changed/deferred table, exact git diff per file, command output,
screenshots, and a one-file-per-commit plan with scope `F01`. Then STOP for my approval before
committing. Do not push, do not open a PR.
```

**If the agent proposes any of these, reject it and point it back at this file:** a new `PageIndicator` component (A02's exists), a new diagram view (A03's exists), key renames in `Localizable.strings`, a `Features/Auth/Services/` folder (no unique service exists), or any diff that resolves D1–D5 without your written decision.



